#!/bin/bash
# Boot test of the Lunous OS ISO in QEMU (TCG). Monitor socket: /tmp/lunous-mon.sock
VERSION=$(. "$(dirname "$0")/paquetes/lunous-base/usr/lib/os-release"; echo "$VERSION_ID")
ISO=${ISO:-$(dirname "$0")/out/lunous-os-$VERSION-amd64.iso}
MODE=${1:-bios}
EXTRA=""
[ "$MODE" = uefi ] && EXTRA="-drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd -drive if=pflash,format=raw,file=/tmp/lunous-vars.fd"; [ "$MODE" = uefi ] && cp /usr/share/OVMF/OVMF_VARS_4M.fd /tmp/lunous-vars.fd
[ -n "$DISK" ] && EXTRA="$EXTRA -drive file=$DISK,if=virtio,format=qcow2"
rm -f /tmp/lunous-mon.sock
exec qemu-system-x86_64 -machine ${MACHINE:-pc} -accel tcg,thread=multi -cpu Nehalem -smp 2 -m 2048 \
  -cdrom "$ISO" -boot d -vga std -display none \
  -monitor unix:/tmp/lunous-mon.sock,server,nowait -serial file:/tmp/lunous-serial.log \
  -nic user,model=e1000 -usb -device usb-tablet $EXTRA
