#!/bin/bash
# Stage 3: squashfs + hybrid BIOS/UEFI ISO for Lunous OS.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${ROOT:-/srv/lunous/chroot}
WORK=${WORK:-$HERE/isowork}
POOL=${POOL:-/srv/lunous/pool}
VERSION=$(. "$HERE/paquetes/lunous-base/usr/lib/os-release"; echo "$VERSION_ID")
OUT=${OUT:-$HERE/out/lunous-os-$VERSION-amd64.iso}
A="$HERE/assets"
CMD='boot=live components quiet live-config.username=lunous live-config.user-fullname=Lunous live-config.hostname=lunous live-config.locales=es_DO.UTF-8 live-config.timezone=America/Santo_Domingo'
KB_LATAM='live-config.keyboard-layouts=latam,us live-config.keyboard-options=grp:alt_shift_toggle'
KB_US='live-config.keyboard-layouts=us,latam live-config.keyboard-options=grp:alt_shift_toggle'
if [ -n "${SKIP_SQUASHFS:-}" ]; then mv "$WORK/live/filesystem.squashfs" /tmp/keep.squashfs; fi
rm -rf "$WORK"; mkdir -p "$WORK"/{live,isolinux,boot/grub/fonts,boot/grub/themes/lunous,EFI/BOOT,pool/main,dists/trixie/main/binary-amd64,.disk}
KVER=$(ls "$ROOT"/boot/vmlinuz-* | sort -V | tail -1 | sed 's#.*/vmlinuz-##')
cp "$ROOT/boot/vmlinuz-$KVER" "$WORK/live/vmlinuz"; cp "$ROOT/boot/initrd.img-$KVER" "$WORK/live/initrd.img"
echo "Lunous OS $VERSION amd64 $(date -u +%Y%m%d)" > "$WORK/.disk/info"; touch "$WORK/.lunous-id"

# offline pool for Calamares' bootloader step (deb [trusted=yes] file:/run/live/medium trixie main)
cp "$POOL"/*.deb "$WORK/pool/main/"
( cd "$WORK" && apt-ftparchive packages pool/main > dists/trixie/main/binary-amd64/Packages && gzip -9k dists/trixie/main/binary-amd64/Packages \
  && apt-ftparchive -o APT::FTPArchive::Release::Suite=trixie -o APT::FTPArchive::Release::Codename=trixie -o APT::FTPArchive::Release::Architectures=amd64 -o APT::FTPArchive::Release::Components=main release dists/trixie > /tmp/Release && mv /tmp/Release dists/trixie/Release )

# squashfs
if [ -n "${SKIP_SQUASHFS:-}" ]; then mv /tmp/keep.squashfs "$WORK/live/filesystem.squashfs"; else
mksquashfs "$ROOT" "$WORK/live/filesystem.squashfs" -comp zstd -Xcompression-level 6 -b 1M -noappend -no-progress \
  -wildcards -e 'proc/*' 'sys/*' 'dev/*' 'run/*' 'tmp/*' 'var/cache/apt/archives/*.deb'
fi
du -sb "$ROOT" | cut -f1 > "$WORK/live/filesystem.size"

# --- BIOS: isolinux ---
cp /usr/lib/ISOLINUX/isolinux.bin "$WORK/isolinux/"
for m in ldlinux.c32 libcom32.c32 libutil.c32 vesamenu.c32; do cp /usr/lib/syslinux/modules/bios/$m "$WORK/isolinux/"; done
cp "$A/splash.png" "$WORK/isolinux/splash.png"
cat > "$WORK/isolinux/isolinux.cfg" <<CFG
UI vesamenu.c32
PROMPT 0
TIMEOUT 50
MENU TITLE Lunous OS $VERSION
MENU BACKGROUND splash.png
MENU RESOLUTION 640 480
MENU VSHIFT 13
MENU ROWS 6
MENU MARGIN 10
MENU TABMSGROW 14
MENU CMDLINEROW 14
MENU TIMEOUTROW 15
MENU HELPMSGROW 16
MENU COLOR screen       37;40 #00000000 #00000000 none
MENU COLOR border       30;44 #00000000 #00000000 none
MENU COLOR title        1;36;44 #ffd6dbea #00000000 none
MENU COLOR unsel        37;44 #ffd6dbea #00000000 none
MENU COLOR sel          7;37;40 #ff0d1124 #ff967cf6 none
MENU COLOR hotkey       1;37;44 #ffb8a7ff #00000000 none
MENU COLOR hotsel       1;7;37;40 #ff0d1124 #ff967cf6 none
MENU COLOR tabmsg       31;40 #806c7399 #00000000 none
MENU COLOR timeout_msg  37;40 #806c7399 #00000000 none
MENU COLOR timeout      1;37;40 #ffb8a7ff #00000000 none
MENU AUTOBOOT Iniciando en # s
MENU TABMSG [Tab] editar opciones
DEFAULT live
LABEL live
  MENU LABEL Lunous OS (en vivo)
  KERNEL /live/vmlinuz
  APPEND initrd=/live/initrd.img $CMD $KB_LATAM
LABEL liveus
  MENU LABEL Lunous OS (en vivo, teclado US)
  KERNEL /live/vmlinuz
  APPEND initrd=/live/initrd.img $CMD $KB_US
LABEL toram
  MENU LABEL Lunous OS (cargar en RAM)
  KERNEL /live/vmlinuz
  APPEND initrd=/live/initrd.img $CMD $KB_LATAM toram
LABEL safe
  MENU LABEL Lunous OS (modo seguro de video)
  KERNEL /live/vmlinuz
  APPEND initrd=/live/initrd.img $CMD $KB_LATAM nomodeset
CFG

# --- GRUB (UEFI, and theme) ---
GM="$ROOT/usr/lib/grub/x86_64-efi"
grub-mkfont -s 18 -o "$WORK/boot/grub/fonts/dejavu18.pf2" /usr/share/fonts/truetype/dejavu/DejaVuSans.ttf
grub-mkfont -s 26 -o "$WORK/boot/grub/fonts/dejavu26.pf2" /usr/share/fonts/truetype/dejavu/DejaVuSans.ttf
cp "$A/grub-bg.png" "$WORK/boot/grub/themes/lunous/background.png"
cat > "$WORK/boot/grub/themes/lunous/theme.txt" <<'THM'
title-text: ""
desktop-image: "background.png"
desktop-color: "#0d0a16"
terminal-font: "DejaVu Sans Regular 18"
+ boot_menu {
  left = 25%
  top = 55%
  width = 50%
  height = 30%
  item_font = "DejaVu Sans Regular 18"
  item_color = "#ece6ff"
  selected_item_color = "#ffffff"
  item_height = 34
  item_spacing = 6
  item_padding = 10
  selected_item_pixmap_style = "select_*.png"
}
+ label {
  left = 0
  top = 92%
  width = 100%
  align = "center"
  id = "__timeout__"
  text = "Iniciando en %d s"
  color = "#8f86ad"
  font = "DejaVu Sans Regular 18"
}
THM
# selection highlight (violet) for the theme
convert -size 8x34 xc:'#b98cff' "$WORK/boot/grub/themes/lunous/select_c.png"
for p in w e n s nw ne sw se; do convert -size 1x1 xc:'#b98cff' "$WORK/boot/grub/themes/lunous/select_$p.png"; done
cat > "$WORK/boot/grub/grub.cfg" <<CFG
set default=0
set timeout=5
insmod all_video
insmod gfxterm
insmod png
loadfont /boot/grub/fonts/dejavu18.pf2
loadfont /boot/grub/fonts/dejavu26.pf2
set gfxmode=1024x768,auto
terminal_output gfxterm
set theme=/boot/grub/themes/lunous/theme.txt
menuentry "Lunous OS (en vivo)" { linux /live/vmlinuz $CMD $KB_LATAM; initrd /live/initrd.img; }
menuentry "Lunous OS (en vivo, teclado US)" { linux /live/vmlinuz $CMD $KB_US; initrd /live/initrd.img; }
menuentry "Lunous OS (cargar en RAM)" { linux /live/vmlinuz $CMD $KB_LATAM toram; initrd /live/initrd.img; }
menuentry "Lunous OS (modo seguro de video)" { linux /live/vmlinuz $CMD $KB_LATAM nomodeset; initrd /live/initrd.img; }
CFG
cat > /tmp/lunous-early.cfg <<'CFG'
search --no-floppy --set=root --file /.lunous-id
set prefix=($root)/boot/grub
configfile ($root)/boot/grub/grub.cfg
CFG
grub-mkimage -O x86_64-efi -d "$GM" -p /boot/grub -c /tmp/lunous-early.cfg -o "$WORK/EFI/BOOT/BOOTX64.EFI" \
  part_gpt part_msdos iso9660 fat search search_fs_file configfile normal linux echo all_video gfxterm gfxmenu png font test ls cat efi_gop efi_uga video_bochs video_cirrus reboot halt
# EFI system partition image
EFIIMG="$WORK/boot/grub/efi.img"; rm -f "$EFIIMG"
mkfs.msdos -C "$EFIIMG" 4096 >/dev/null
mmd -i "$EFIIMG" ::/EFI ::/EFI/BOOT; mcopy -i "$EFIIMG" "$WORK/EFI/BOOT/BOOTX64.EFI" ::/EFI/BOOT/

# --- hybrid ISO ---
mkdir -p "$(dirname "$OUT")"; rm -f "$OUT"
xorriso -as mkisofs -iso-level 3 -full-iso9660-filenames -joliet -joliet-long -rational-rock \
  -volid "LUNOUS_OS_${VERSION//./_}" -appid "Lunous OS $VERSION" -publisher "Lunous OS" \
  -isohybrid-mbr /usr/lib/ISOLINUX/isohdpfx.bin \
  -eltorito-boot isolinux/isolinux.bin -eltorito-catalog isolinux/boot.cat -no-emul-boot -boot-load-size 4 -boot-info-table \
  -eltorito-alt-boot -e boot/grub/efi.img -no-emul-boot -isohybrid-gpt-basdat \
  -output "$OUT" "$WORK"
( cd "$(dirname "$OUT")" && sha256sum "$(basename "$OUT")" > "$(basename "$OUT").sha256" )
ls -l "$OUT"; cat "$OUT.sha256"
echo "ISO OK"
