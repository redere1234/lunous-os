#!/bin/bash
# Boot test of the Lunous OS ISO in QEMU (TCG). Monitor socket: /tmp/lunous-mon.sock
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
VERSION=$(. "$HERE/paquetes/lunous-base/usr/lib/os-release"; echo "$VERSION_ID")
ISO=${ISO:-"$HERE/out/lunous-os-$VERSION-amd64.iso"}
[[ -f "$ISO" ]] || { echo "No existe la ISO: $ISO" >&2; exit 1; }
MODE=${1:-bios}
EXTRA=()
if [ "$MODE" = uefi ]; then
  UEFI_CODE=/usr/share/OVMF/OVMF_CODE_4M.fd
  UEFI_VARS=/usr/share/OVMF/OVMF_VARS_4M.fd
  [ -r "$UEFI_CODE" ] && [ -r "$UEFI_VARS" ] || { echo "Faltan las imágenes OVMF UEFI" >&2; exit 1; }
  cp "$UEFI_VARS" /tmp/lunous-vars.fd
  EXTRA+=(-drive "if=pflash,format=raw,readonly=on,file=$UEFI_CODE"
          -drive "if=pflash,format=raw,file=/tmp/lunous-vars.fd")
elif [ "$MODE" != bios ]; then
  echo "Modo inválido: $MODE (usa bios o uefi)" >&2
  exit 2
fi
if [ -n "${DISK:-}" ]; then
  EXTRA+=(-drive "file=$DISK,if=virtio,format=qcow2")
fi
rm -f /tmp/lunous-mon.sock
exec qemu-system-x86_64 -machine "${MACHINE:-pc}" -accel tcg,thread=multi -cpu Nehalem -smp 2 -m 2048 \
  -cdrom "$ISO" -boot d -vga std -display none \
  -monitor unix:/tmp/lunous-mon.sock,server,nowait -serial file:/tmp/lunous-serial.log \
  -nic user,model=e1000 -usb -device usb-tablet "${EXTRA[@]}"
