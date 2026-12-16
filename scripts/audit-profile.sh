#!/bin/bash
set -euo pipefail
cd "${1:?checkout}"
root=archiso/airootfs
bad=0
for app in ghostty thunderbird okular gimp btop htop ktorrent libreoffice-still libreoffice-still-es gnome-disk-utility; do
    grep -Fxq "$app" "$root/usr/local/share/ayusos/default-apps.list" || { echo "Falta $app"; bad=1; }
done
if grep -Ex 'qbittorrent|alacritty|shelly' "$root/usr/local/share/ayusos/default-apps.list"; then bad=1; fi
for f in usr/local/bin/ayusos-{preflight,calamares-quiet-umount,verify-desktop} \
    etc/skel/.config/ghostty/config.ghostty usr/share/ayusos/plasma-panel.ini \
    usr/share/plasma/look-and-feel/org.ayusos.rolling.desktop/metadata.json; do
    test -s "$root/$f" || { echo "Falta $f"; bad=1; }
done
grep -Fq 'shellprocess@ayusos_preflight' "$root/usr/local/bin/ayusos-configure-calamares" || bad=1
grep -Fxq 'SigLevel = PackageRequired DatabaseRequired TrustedOnly' branding/packages/ayusos.conf || bad=1
grep -Fq 'test_installed_limine_editor' testcases/cachyos/dailylive/test_install_calamares || bad=1
exit "$bad"
