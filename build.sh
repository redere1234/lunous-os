#!/bin/bash
# Lunous OS full rebuild: packages -> bootstrap -> customize -> ISO. Run as root.
# Build host: Debian 13 (any arch; non-amd64 uses qemu-user binfmt).
# Host deps: mmdebstrap qemu-user-binfmt (non-amd64 only) xorriso squashfs-tools isolinux syslinux-common
#            grub-common mtools dosfstools imagemagick apt-utils dpkg-dev fonts-dejavu-core gnupg xz-utils
# Env: ROOT (chroot dir), POOL (offline grub pool), OUT (ISO path), DEBS_DIR (prebuilt .debs)
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
export DEBS_DIR=${DEBS_DIR:-$HERE/dist}
ls "$DEBS_DIR"/lunous-*.deb >/dev/null 2>&1 || "$HERE/herramientas/construir-debs.sh" "$DEBS_DIR"
"$HERE/01-bootstrap.sh"
"$HERE/02-customize.sh"
"$HERE/03-iso.sh"
