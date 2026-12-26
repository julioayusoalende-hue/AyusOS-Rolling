#!/bin/bash
set -euo pipefail
base=https://raw.githubusercontent.com/julioayusoalende-hue
curl -fsSL --retry 4 "$base/AyusOS-Linux/5977fa3a26f925934825c30a5ad8dc99d75a69e1/branding/packages/ayusos.asc" >key.asc
key=6CE1E4751A400903E43BE89C57F5D9D9BB75A13D
test "$(gpg --show-keys --with-colons key.asc | awk -F: '$1=="fpr"&&!n++{print $10}')" = "$key"
pacman-key --add key.asc
pacman-key --lsign-key "$key"
names=(ayusos-apps ayusos-branding ayusos-control-center limine-editor limine-snapper-sync)
repo() {
    printf '[%s]\nSigLevel = PackageRequired DatabaseRequired TrustedOnly\nServer = %s/AyusOS-Rolling/%s/$arch\n' "$1" "$base" "$2"
}
repo ayusos pacman-repo >>/etc/pacman.conf
retry() { for i in 1 2 3; do "$@" && return 0; sleep 8; done; return 1; }
retry pacman -Syu --noconfirm "${names[@]/#/ayusos/}"
pacman -Q "${names[@]}" | tee original
test "$(grep -c '517604663610001$' original)" = 5
pacman -Sl ayusos | head -10
test -z "$(pacman -Sup --print-format '%n')"
cp /etc/pacman.conf stable.conf
repo ayusos-testing pacman-testing >/etc/pacman.d/testing.conf
sed -i '/^\[cachyos\]$/iInclude = /etc/pacman.d/testing.conf' /etc/pacman.conf
retry pacman -Sy
pacman -Sup --print-format '%r/%n' | sort | tee plan
printf 'ayusos-testing/%s\n' "${names[@]}" | sort | diff - plan
retry pacman -Syu --noconfirm
pacman -Q "${names[@]}" | tee upgraded
test "$(grep -c '519526620440001$' upgraded)" = 5
grep 'pkg.tar.zst$' scripts/five.sha256 | (cd /var/cache/pacman/pkg && sha256sum -c -)
pacman -Dk
cp stable.conf /etc/pacman.conf
pacman -Syu --noconfirm
pacman -Q "${names[@]}" | diff - upgraded
pacman -Syu --noconfirm "${names[@]/#/ayusos/}"
pacman -Q "${names[@]}" | diff - original
pacman -Dk
echo PUBLIC_TESTING_AND_ROLLBACK_PASS
