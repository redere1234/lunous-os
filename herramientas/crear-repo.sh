#!/bin/bash
# crear-repo.sh DIR_SITIO paquete.deb...  -> adds the packages to the apt repository in DIR_SITIO
# (GitHub Pages tree) and re-signs it (InRelease + Release.gpg). A version that is already
# published is never replaced, so clients never see two different files with the same version.
# LUNOUS_RELEASE (e.g. 1.2.0-20270104) is written as the Release «Version»: lunous-update only
# installs from the repository once a GitHub release with that version (or newer) is public.
# Indexes are also served by hash (Acquire-By-Hash), so a half-refreshed CDN never mixes files.
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
[ "${1:-}" ] || { echo "Uso: crear-repo.sh DIR_SITIO paquete.deb..." >&2; exit 2; }
SITE=$(realpath -m "$1"); shift
[ "$#" -gt 0 ] || { echo "Indica al menos un paquete .deb" >&2; exit 2; }
. "$HERE/herramientas/firma.sh"; lunous_firma_preparar
SUITE=trixie; COMP=main
mkdir -p "$SITE/pool/$COMP" "$SITE/dists/$SUITE/$COMP/binary-amd64"
NUEVOS=0
for deb in "$@"; do
  [ -f "$deb" ] || { echo "ERROR: no existe el paquete $deb" >&2; exit 2; }
  n=$(dpkg-deb -f "$deb" Package); v=$(dpkg-deb -f "$deb" Version); a=$(dpkg-deb -f "$deb" Architecture)
  [ -n "$n" ] && [ -n "$v" ] && [ -n "$a" ] || { echo "ERROR: metadatos incompletos en $deb" >&2; exit 2; }
  dst="$SITE/pool/$COMP/${n:0:1}/$n/${n}_${v}_${a}.deb"
  if [ -e "$dst" ]; then
    cmp -s "$deb" "$dst" || echo "AVISO: $n $v ya está publicado; se conserva el archivo publicado (sube la versión para cambiarlo)."
    continue
  fi
  mkdir -p "$(dirname "$dst")"; cp "$deb" "$dst"; echo "publicado: $n $v"; NUEVOS=$((NUEVOS+1))
done
if [ "$NUEVOS" = 0 ] && [ -f "$SITE/dists/$SUITE/InRelease" ] && [ -z "${LUNOUS_FORZAR:-}" ]; then
  echo "sin paquetes nuevos: el repositorio no cambia (LUNOUS_FORZAR=1 para volver a firmarlo)"; exit 0
fi
cd "$SITE"
apt-ftparchive packages "pool/$COMP" > "dists/$SUITE/$COMP/binary-amd64/Packages"
gzip -9nkf "dists/$SUITE/$COMP/binary-amd64/Packages"; xz -9kf "dists/$SUITE/$COMP/binary-amd64/Packages"
# by-hash copies (kept for older indexes too, so clients mid-update still find what they asked for)
for f in Packages Packages.gz Packages.xz; do
  for alg in SHA256:sha256sum MD5Sum:md5sum; do
    d="dists/$SUITE/$COMP/binary-amd64/by-hash/${alg%%:*}"; mkdir -p "$d"
    h=$(${alg##*:} "dists/$SUITE/$COMP/binary-amd64/$f" | cut -d' ' -f1); cp -f "dists/$SUITE/$COMP/binary-amd64/$f" "$d/$h"
  done
done
release_file=$(mktemp /tmp/lunous-Release.XXXXXX)
apt-ftparchive \
  -o APT::FTPArchive::Release::Origin="Lunous OS" -o APT::FTPArchive::Release::Label="Lunous OS" \
  -o APT::FTPArchive::Release::Suite=$SUITE -o APT::FTPArchive::Release::Codename=$SUITE \
  -o APT::FTPArchive::Release::Architectures="amd64 all" -o APT::FTPArchive::Release::Components=$COMP \
  -o APT::FTPArchive::Release::Description="Paquetes de Lunous OS" \
  ${LUNOUS_RELEASE:+-o APT::FTPArchive::Release::Version="$LUNOUS_RELEASE"} \
  -o APT::FTPArchive::Release::Acquire-By-Hash=yes \
  release "dists/$SUITE" > "$release_file"
[ -s "$release_file" ] || { rm -f "$release_file"; echo "ERROR: no se pudo generar Release" >&2; exit 1; }
mv "$release_file" "dists/$SUITE/Release"
rm -f "dists/$SUITE/InRelease" "dists/$SUITE/Release.gpg"
lunous_gpg --clearsign -o "dists/$SUITE/InRelease" "dists/$SUITE/Release"
lunous_gpg --armor --detach-sign -o "dists/$SUITE/Release.gpg" "dists/$SUITE/Release"
gpg --export "$LUNOUS_FPR" > lunous-archive-keyring.gpg; gpg --armor --export "$LUNOUS_FPR" > lunous-archive-keyring.asc
touch .nojekyll
cp "$HERE/herramientas/index.html" index.html 2>/dev/null || true
echo "repositorio listo en $SITE ($(find pool -name '*.deb' | wc -l) paquetes)"
