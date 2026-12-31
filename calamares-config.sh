# Sourced by 02-customize.sh: configure Calamares (Debian settings, Lunous branding).
C="$ROOT/etc/calamares"
for f in "$C"/settings.conf.dpkg-new "$C"/modules/*.dpkg-new; do [ -e "$f" ] && mv -f "$f" "${f%.dpkg-new}"; done
sed -i 's/^branding: .*/branding: lunous/' "$C/settings.conf"
# run Lunous cleanup in the target right after package removal
grep -q 'shellprocess@lunous' "$C/settings.conf" || sed -i 's/^  - packages$/  - packages\n  - shellprocess@lunous/' "$C/settings.conf"
grep -q '^instances:' "$C/settings.conf" || cat >> "$C/settings.conf" <<'EOT'
instances:
- id: lunous
  module: shellprocess
  config: shellprocess_lunous.conf
EOT
cat > "$C/modules/shellprocess_lunous.conf" <<'EOT'
---
dontChroot: false
timeout: 120
script:
  - command: "/usr/local/sbin/lunous-postinstall"
EOT
# no cracklib dictionary is shipped (no Recommends): libpwquality would reject EVERY password
# with "error loading dictionary" and block the Users page -> disable the dictionary check
grep -q 'dictcheck=0' "$C/modules/users.conf" || sed -i 's/^\( *\)- minclass=0$/\1- minclass=0\n\1- dictcheck=0/' "$C/modules/users.conf"
# partitioning: "erase disk" preselected, ext4 only (only e2fsprogs/dosfstools are shipped), no swap partition (zram)
cat > "$C/modules/partition.conf" <<'EOT'
---
efiSystemPartition: "/boot/efi"
efi:
    recommendedSize: 300MiB
    minimumSize: 32MiB
userSwapChoices:
    - none
    - file
initialSwapChoice: none
drawNestedPartitions: false
alwaysShowPartitionLabels: true
initialPartitioningChoice: erase
defaultPartitionTableType: ""
defaultFileSystemType: "ext4"
availableFileSystemTypes: ["ext4"]
EOT
sed -i 's/requiredStorage:.*/requiredStorage:    8/' "$C/modules/welcome.conf"
sed -i 's/requiredRam:.*/requiredRam:        1.0/' "$C/modules/welcome.conf"
cat > "$C/modules/displaymanager.conf" <<'EOT'
---
displaymanagers:
  - lightdm
defaultDesktopEnvironment:
    executable: "openbox-session"
    desktopFile: "openbox"
basicSetup: false
sysconfigSetup: false
EOT
cat > "$C/modules/locale.conf" <<'EOT'
---
region: "America"
zone: "Santo_Domingo"
localeGenPath: "/etc/locale.gen"
EOT
cat > "$C/modules/keyboard.conf" <<'EOT'
---
xOrgConfFileName: "/etc/X11/xorg.conf.d/00-keyboard.conf"
convertedKeymapPath: "/lib/kbd/keymaps/xkb"
writeEtcDefaultKeyboard: true
# keep the live session layout (latam) instead of guessing "es" from the es_DO locale
guessLayout: false
EOT
# packages to purge from the installed system: only names that are really installed
# (apt-get aborts the whole remove on an unknown name, and the live rootfs ships no apt lists)
cat > "$C/modules/packages.conf" <<'EOT'
---
backend: apt
skip_if_no_internet: false
update_db: false
update_system: false
operations:
  - remove:
      - live-boot
      - live-boot-initramfs-tools
      - live-config
      - live-config-systemd
      - user-setup
      - calamares-settings-debian
      - calamares
EOT
# desktop/menu entry for Debian's installer launcher -> hide (we ship our own)
for n in install-debian calamares calamares-install-debian tint2conf tint2 picom rofi rofi-theme-selector python3.13 pcmanfm-desktop-pref ktelnetservice6 org.kde.kded6 org.kde.kiod6 org.kde.kwalletd6; do d="$ROOT/usr/share/applications/$n.desktop";
  [ -e "$d" ] && { grep -q '^NoDisplay' "$d" || echo 'NoDisplay=true' >> "$d"; }
done
true
