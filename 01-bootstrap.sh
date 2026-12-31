#!/bin/bash
# Stage 1: bootstrap the Lunous OS amd64 rootfs (Debian 13 trixie) with mmdebstrap.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${ROOT:-/srv/lunous/chroot}
MIRROR=${MIRROR:-http://deb.debian.org/debian}
# foreign-arch execution via binfmt (aarch64 build host)
if [ "$(uname -m)" != x86_64 ]; then
  mountpoint -q /proc/sys/fs/binfmt_misc || mount -t binfmt_misc binfmt_misc /proc/sys/fs/binfmt_misc
  [ -e /proc/sys/fs/binfmt_misc/qemu-x86_64 ] || cat /usr/lib/binfmt.d/qemu-x86_64.conf > /proc/sys/fs/binfmt_misc/register
fi
PKGS=$(grep -v '^#' "$HERE/packages.list" | tr -s ' \n' ',' | sed 's/^,//;s/,$//')
rm -rf "$ROOT"; mkdir -p "$(dirname "$ROOT")"
cat > /tmp/lunous-sources.list <<SRC
deb $MIRROR trixie main contrib non-free-firmware
deb $MIRROR trixie-updates main contrib non-free-firmware
deb http://security.debian.org/debian-security trixie-security main contrib non-free-firmware
SRC
mmdebstrap --arch=amd64 --variant=minbase --mode=root \
  --aptopt='APT::Install-Recommends "false"' \
  --dpkgopt='path-exclude=/usr/share/man/*' \
  --dpkgopt='path-exclude=/usr/share/doc/*' \
  --dpkgopt='path-include=/usr/share/doc/*/copyright' \
  --dpkgopt='path-exclude=/usr/share/info/*' \
  --dpkgopt='path-exclude=/usr/share/locale/*' \
  --dpkgopt='path-include=/usr/share/locale/es*' \
  --dpkgopt='path-include=/usr/share/locale/en*' \
  --dpkgopt='path-include=/usr/share/locale/locale.alias' \
  --include="$PKGS" \
  --essential-hook='echo "keyboard-configuration keyboard-configuration/layoutcode string latam" | chroot "$1" debconf-set-selections' \
  trixie "$ROOT" /tmp/lunous-sources.list
echo "BOOTSTRAP OK"; du -sh "$ROOT"
