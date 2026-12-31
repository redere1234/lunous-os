#!/bin/bash
# Stage 2: brand and configure the Lunous OS rootfs.
#   - pulls the latest Debian (security) updates into the image
#   - installs the Lunous packages (lunous-base, -themes, -tuning, -update) from $DEBS_DIR
#   - copies overlay/ (live-only bits: installer launcher, Calamares branding, keyboard/locale defaults)
# Re-runnable on an existing rootfs (used to refresh an unpacked squashfs).
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${ROOT:-/srv/lunous/chroot}
POOL=${POOL:-/srv/lunous/pool}
DEBS_DIR=${DEBS_DIR:-$HERE/dist}
EXTRA_PKGS="xwallpaper xcape psmisc user-setup util-linux-extra e2fsprogs dosfstools squashfs-tools qml6-module-qtquick qml6-module-qtquick-window qml6-module-qtqml-workerscript"
if [ "$(uname -m)" != x86_64 ]; then
  mountpoint -q /proc/sys/fs/binfmt_misc || mount -t binfmt_misc binfmt_misc /proc/sys/fs/binfmt_misc
  [ -e /proc/sys/fs/binfmt_misc/qemu-x86_64 ] || cat /usr/lib/binfmt.d/qemu-x86_64.conf > /proc/sys/fs/binfmt_misc/register
fi
ls "$DEBS_DIR"/lunous-*.deb >/dev/null 2>&1 || { echo "No hay paquetes Lunous en $DEBS_DIR (ejecuta herramientas/construir-debs.sh)"; exit 1; }
mnt() { for d in proc sys dev dev/pts run; do mkdir -p "$ROOT/$d"; done
  mount -t proc proc "$ROOT/proc"; mount -t sysfs sys "$ROOT/sys"; mount --bind /dev "$ROOT/dev"; mount -t devpts devpts "$ROOT/dev/pts"; mount -t tmpfs tmpfs "$ROOT/run"; }
umnt() { for d in run dev/pts dev sys proc; do umount -l "$ROOT/$d" 2>/dev/null || true; done; }
trap umnt EXIT
rm -f "$ROOT/etc/resolv.conf"; cp /etc/resolv.conf "$ROOT/etc/resolv.conf"
mnt
inch() { chroot "$ROOT" env DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8 PATH=/usr/sbin:/usr/bin:/sbin:/bin "$@"; }
APTOPTS="-o Dpkg::Options::=--force-confnew"

# Debian sources as one deb822 file (replaces mmdebstrap's list)
rm -f "$ROOT/etc/apt/sources.list.d/0000lunous-sources.list"
cat > "$ROOT/etc/apt/sources.list.d/debian.sources" <<'SRC'
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie trixie-updates
Components: main contrib non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg

Types: deb
URIs: http://security.debian.org/debian-security
Suites: trixie-security
Components: main contrib non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
SRC

inch apt-get update
# latest Debian updates (security fixes included) go into every rebuild
inch apt-get -y $APTOPTS full-upgrade
inch apt-get install -y --no-install-recommends $EXTRA_PKGS

# Lunous packages. Files they now own may exist unowned from an older image: remove those first,
# so dpkg installs the packaged conffiles without questions.
rm -rf "$ROOT/tmp/lunous-debs"; mkdir -p "$ROOT/tmp/lunous-debs"; cp "$DEBS_DIR"/lunous-*.deb "$ROOT/tmp/lunous-debs/"
for d in "$ROOT"/tmp/lunous-debs/*.deb; do
  dpkg-deb --fsys-tarfile "$d" | tar -t | sed -n 's#^\./#/#p' | grep -v '/$' | while read -r f; do
    if [ -e "$ROOT$f" ] || [ -L "$ROOT$f" ]; then inch dpkg -S "$f" >/dev/null 2>&1 || rm -f "$ROOT$f"; fi
  done || true   # a metapackage (lunous-utilidades) has no files: grep finds nothing and fails under pipefail
done
rm -f "$ROOT"/usr/local/bin/lunous-{session,panel,launcher,power,volume}
inch sh -c 'apt-get install -y --no-install-recommends '"$APTOPTS"' /tmp/lunous-debs/*.deb'
rm -rf "$ROOT/tmp/lunous-debs"

# overlay: live-only pieces
cp -r --preserve=mode,timestamps,links --no-preserve=ownership "$HERE/overlay/." "$ROOT/"; (cd "$HERE/overlay" && find . -print0 | (cd "$ROOT" && xargs -0 chown -h root:root)) || true
grep -q "^# Lunous OS" "$ROOT/etc/skel/.bashrc" || cat "$ROOT/etc/skel/.bashrc.lunous" >> "$ROOT/etc/skel/.bashrc"; rm -f "$ROOT/etc/skel/.bashrc.lunous"
chmod 755 "$ROOT"/usr/local/bin/lunous-* "$ROOT"/usr/local/sbin/lunous-*

# locale / time / host
sed -i -E 's/^# *(es_DO.UTF-8|es_ES.UTF-8|en_US.UTF-8)/\1/' "$ROOT/etc/locale.gen"
inch locale-gen
ln -sf /usr/share/zoneinfo/America/Santo_Domingo "$ROOT/etc/localtime"; echo America/Santo_Domingo > "$ROOT/etc/timezone"
echo lunous > "$ROOT/etc/hostname"; printf '127.0.0.1\tlocalhost\n127.0.1.1\tlunous\n::1\tlocalhost ip6-localhost ip6-loopback\n' > "$ROOT/etc/hosts"
# unused Papirus variants (lunous-tuning keeps them out on later upgrades)
rm -rf "$ROOT/usr/share/icons/Papirus-Light" "$ROOT/usr/share/icons/ePapirus" "$ROOT/usr/share/icons/ePapirus-Dark"
for t in Papirus Papirus-Dark hicolor; do inch gtk-update-icon-cache -f -q /usr/share/icons/$t || true; done

# Calamares: Debian settings rebranded
. "$HERE/calamares-config.sh"

# services (lean boot: lunous-tuning handles timers/zram/earlyoom)
inch systemctl set-default graphical.target

# offline package pool for the installer (grub for BIOS/UEFI, LUKS helpers)
rm -rf "$ROOT/tmp/pool"; mkdir -p "$ROOT/tmp/pool/partial"
for set in "grub-pc" "grub-efi grub-efi-amd64" "cryptsetup-initramfs keyutils"; do
  inch apt-get install -y --download-only --no-install-recommends -o Dir::Cache::archives=/tmp/pool $set
done
rm -rf "$POOL"; mkdir -p "$POOL"; mv "$ROOT"/tmp/pool/*.deb "$POOL/"; ls "$POOL"

# initramfs (live-boot hooks) and cleanup
KVER=$(ls "$ROOT"/boot/vmlinuz-* | sort -V | tail -1 | sed 's#.*/vmlinuz-##')
inch bash -o pipefail -c "lsinitramfs /boot/initrd.img-$KVER | grep 'scripts/live' >/dev/null" || inch update-initramfs -u -k "$KVER"
# keep only the newest kernel
for k in $(ls "$ROOT"/boot/vmlinuz-* | sed 's#.*/vmlinuz-##' | grep -vx "$KVER"); do inch apt-get purge -y "linux-image-$k" || true; done
inch apt-get clean
rm -rf "$ROOT"/var/lib/apt/lists/* "$ROOT"/var/cache/apt/*.bin "$ROOT"/tmp/* "$ROOT"/var/tmp/* "$ROOT"/var/log/*.log "$ROOT"/var/log/apt/* "$ROOT"/root/.bash_history
rm -f "$ROOT"/var/lib/lunous-update/pendientes "$ROOT"/var/lib/lunous-update/ultima-busqueda
find "$ROOT/usr/share/doc" -type f ! -name copyright -delete 2>/dev/null || true
: > "$ROOT/etc/machine-id"; rm -f "$ROOT/var/lib/dbus/machine-id"
rm -f "$ROOT/etc/resolv.conf"
umnt; echo "CUSTOMIZE OK"; du -shx "$ROOT" || true
