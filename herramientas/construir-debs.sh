#!/bin/bash
# construir-debs.sh [SALIDA] [paquete...]  -> builds paquetes/<name>/ into SALIDA/<name>_<ver>_all.deb
# Reproducible: fixed file times (SOURCE_DATE_EPOCH or the last git commit), root ownership,
# every file under etc/ is a conffile.
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
OUT=$(realpath -m "${1:-$HERE/dist}"); shift || true
mkdir -p "$OUT"
EPOCH=${SOURCE_DATE_EPOCH:-$(git -C "$HERE" log -1 --format=%ct 2>/dev/null || date +%s)}
TEMP_DIRS=()
cleanup() { ((${#TEMP_DIRS[@]})) && rm -rf -- "${TEMP_DIRS[@]}"; }
trap cleanup EXIT HUP INT TERM
PKGS=("$@")
if [ ${#PKGS[@]} -eq 0 ]; then
  mapfile -t PKGS < <(find "$HERE/paquetes" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort)
fi
for p in "${PKGS[@]}"; do
  src="$HERE/paquetes/$p"; [ -f "$src/DEBIAN/control" ] || { echo "no es un paquete: $p" >&2; exit 1; }
  t=$(mktemp -d)
  TEMP_DIRS+=("$t")
  cp -a "$src/." "$t/"
  # permissions: dirs 755, files 644, scripts/binaries 755
  find "$t" -type d -exec chmod 755 {} +; find "$t" -type f -exec chmod 644 {} +
  for d in usr/bin usr/sbin usr/libexec; do [ -d "$t/$d" ] && find "$t/$d" -type f -exec chmod 755 {} +; done
  [ -d "$t/etc/NetworkManager/dispatcher.d" ] && find "$t/etc/NetworkManager/dispatcher.d" -type f -exec chmod 755 {} +
  for s in preinst postinst prerm postrm config; do [ -f "$t/DEBIAN/$s" ] && chmod 755 "$t/DEBIAN/$s"; done
  # conffiles: everything under /etc
  if [ -d "$t/etc" ]; then (cd "$t" && find etc -type f | sort | sed 's#^#/#') > "$t/DEBIAN/conffiles"; else rm -f "$t/DEBIAN/conffiles"; fi
  [ -s "$t/DEBIAN/conffiles" ] || rm -f "$t/DEBIAN/conffiles"
  size=$(du -sk --exclude=DEBIAN "$t" | cut -f1)
  sed -i '/^Installed-Size:/d' "$t/DEBIAN/control"; sed -i "/^Architecture:/a Installed-Size: $size" "$t/DEBIAN/control"
  find "$t" -exec touch -h -d "@$EPOCH" {} +
  name=$(sed -n 's/^Package: //p' "$t/DEBIAN/control"); ver=$(sed -n 's/^Version: //p' "$t/DEBIAN/control"); arch=$(sed -n 's/^Architecture: //p' "$t/DEBIAN/control")
  [ -n "$name" ] && [ -n "$ver" ] && [ -n "$arch" ] || { echo "control incompleto: $src/DEBIAN/control" >&2; exit 1; }
  SOURCE_DATE_EPOCH=$EPOCH dpkg-deb --root-owner-group -Zxz --build "$t" "$OUT/${name}_${ver}_${arch}.deb" >/dev/null
  rm -rf -- "$t"
  echo "$OUT/${name}_${ver}_${arch}.deb"
done
