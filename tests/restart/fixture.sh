#!/bin/bash
set -Eeuo pipefail
grep -q 'labfs=btrfs' /proc/cmdline
systemd-detect-virt --vm
test "$(cat /etc/hostname)" = ayus-lab
test ! -f /root/migration || exit 0
mkdir /probe
cd /probe
tar -xf /dev/vdb
mode=$(cat mode)
echo "CASE $mode"
pacman -Q ayusos-apps ayusos-control-center ayusos-branding limine-editor limine-snapper-sync >/root/stable
suffix=517604663610001; if [[ $mode == current ]]; then suffix=520312642450001; fi
test "$(grep -c "$suffix$" /root/stable)" = 5
test -f /etc/snapper/configs/root || snapper -c root create-config /
for f in published/*.zst; do pacman-key --verify "$f.sig" "$f"; done
if [[ $mode != published ]]; then
    (cd out; sha256sum -c SHA256SUMS)
    gpg --batch --pinentry-mode loopback --passphrase '' --quick-gen-key 'Guest test <test@example.invalid>' ed25519 sign 1d
    key=$(gpg --batch --with-colons --list-keys test@example.invalid | awk -F: '$1=="fpr"&&!n++{print $10}')
    gpg --export "$key" >public.gpg
    pacman-key --add public.gpg
    pacman-key --lsign-key "$key"
    for pkg in out/*.zst; do gpg --batch --detach-sign "$pkg"; done
    cp out/*.zst* .
    for f in published/*.zst; do [[ $f = published/ayusos-apps-* ]] || cp "$f" "$f.sig" .; done
    repo-add -s -k "$key" migration.db.tar.gz *.zst
else
    cp published/*.zst* .
    cp published/ayusos.db migration.db
    cp published/ayusos.db.sig migration.db.sig
fi
# Doctor uses the canonical public index and verifies its signature. The first
# repo pins the five packages under test, with signatures required throughout.
sed -i '/^\[ayusos\]/,+2c[migration]\nSigLevel = PackageRequired DatabaseRequired TrustedOnly\nServer = file:///probe\nInclude = /etc/pacman.d/ayusos.conf' /etc/pacman.conf
runuser -u tester -- bash -ec 'cd "$HOME"; mkdir -p .config/arch-update Documents .local/state/arch-update; printf "%s\n" NoAUR NoFlatpak NoNotification "UpdateCheckTimeout = 120" >.config/arch-update/arch-update.conf; echo saved >Documents/user-file; echo before >.local/state/arch-update/historial; sha256sum Documents/user-file .config/arch-update/arch-update.conf >original'
echo '%wheel ALL=(ALL:ALL) ALL' >/etc/sudoers.d/tester
chmod 440 /etc/sudoers.d/tester
cp /etc/pacman.conf /etc/pacman.conf.pacnew
sed -i '/\[options\]/a CheckSpace' /etc/pacman.conf.pacnew
sha256sum /etc/pacman.conf /etc/pacman.conf.pacnew >/root/config-before
