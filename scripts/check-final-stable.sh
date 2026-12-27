#!/bin/bash
set -Eeuo pipefail
test "$GITHUB_ACTIONS" = true
test "$GITHUB_REF" = refs/heads/ci/verify-stable-52045968193
previous=d288ef652cc3366b7dbb261fc476dd9435b7fce8
current=$(cat scripts/final-stable-commit)
[[ $current =~ ^[0-9a-f]{40}$ ]]
repo=https://github.com/julioayusoalende-hue/AyusOS-Rolling.git
base=https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Rolling
test "$(git ls-remote "$repo" refs/heads/pacman-repo | cut -f1)" = "$current"
pub=source/branding/packages/ayusos.asc
key=6CE1E4751A400903E43BE89C57F5D9D9BB75A13D
test "$(gpg --show-keys --with-colons "$pub" | awk -F: '$1=="fpr"&&!n++{print $10}')" = "$key"
pacman-key --add "$pub"
pacman-key --lsign-key "$key"
gpg --dearmor < "$pub" >public.gpg
names=(ayusos-apps ayusos-branding ayusos-control-center limine-editor limine-snapper-sync)
# Fetch public exact bytes and check detached official signatures independently.
mkdir verified
for f in ayusos.db ayusos.files; do
    curl -fsSL --retry 5 "$base/$current/x86_64/$f" >"verified/$f"
    curl -fsSL --retry 5 "$base/$current/x86_64/$f.sig" >"verified/$f.sig"
    gpgv --keyring "$PWD/public.gpg" "verified/$f.sig" "verified/$f"
done
while read -r hash f; do
    [[ "$f" =~ ^[A-Za-z0-9._+-]+$ ]]
    curl -fsSL --retry 5 "$base/$current/x86_64/$f" >"verified/$f"
    echo "$hash  verified/$f" | sha256sum -c
    if [[ "$f" = *.pkg.tar.zst ]]; then
        curl -fsSL --retry 5 "$base/$current/x86_64/$f.sig" >"verified/$f.sig"
        gpgv --keyring "$PWD/public.gpg" "verified/$f.sig" "verified/$f"
    fi
done < scripts/final-five-52045968193.sha256
# GitHub Raw was returning repeated HTTP 503 for historical signatures.
# Compare the immutable Git object IDs for all unchanged public signed
# files; their current exact bytes and official signatures were checked
# above. Export the old signed snapshot from Git objects for the
# initial installation, then update from the real public HTTPS channel.
git init -q --bare prior.git
git -C prior.git remote add origin "$repo"
git -C prior.git config remote.origin.promisor true
git -C prior.git config remote.origin.partialclonefilter blob:none
git -C prior.git fetch --depth 1 --filter=blob:none origin "$previous" "$current"
mkdir prior
for f in verified/*.pkg.tar.zst; do
    name=${f##*/}
    if [[ $name != ayusos-apps-* ]]; then
        for suffix in "" ".sig"; do
            old=$(git -C prior.git rev-parse "$previous:x86_64/$name$suffix")
            new=$(git -C prior.git rev-parse "$current:x86_64/$name$suffix")
            test "$old" = "$new"
        done
    fi
done
fetch_prior(){ git -C prior.git cat-file blob "$previous:x86_64/$1" >"prior/$1"; }
for f in ayusos.db ayusos.db.sig ayusos.files ayusos.files.sig; do fetch_prior "$f"; done
for f in ayusos.db ayusos.files; do gpgv --keyring "$PWD/public.gpg" "prior/$f.sig" "prior/$f"; done
for f in $(bsdtar -xOf prior/ayusos.db '*/desc' | awk '/^%FILENAME%$/{getline;print}'); do
    [[ $f =~ ^[A-Za-z0-9._+-]+\.pkg\.tar\.zst$ ]]
    fetch_prior "$f"
    fetch_prior "$f.sig"
    gpgv --keyring "$PWD/public.gpg" "prior/$f.sig" "prior/$f"
done
curl -fsSL --retry 5 "$base/$current/x86_64/input.lock" > verified/input.lock
test "$(head -1 verified/input.lock)" = a0f8d898fcd78eaa2eb502c6fb35869f92799181
grep -Fq '|e9eb65c3049824561e7068f96cd9f4db06a423bf' verified/input.lock
# Real Pacman update from official signed prior exact packages; the new
# transaction uses the actual public stable HTTPS repository.
sed -i '/^\[cachyos\]$/i[ayusos]\nSigLevel = PackageRequired DatabaseRequired TrustedOnly\nServer = file://'"$PWD"'/prior\n' /etc/pacman.conf
retry(){ for i in 1 2 3; do "$@" && return 0; sleep 8; done; return 1; }
retry pacman -Syu --noconfirm "${names[@]/#/ayusos/}"
pacman -Q "${names[@]}" | tee original
test "$(grep -c '520312642450001
sed -i "s@file://$PWD/prior@$base/pacman-repo/x86_64@" /etc/pacman.conf
retry pacman -Syu --noconfirm
pacman -Q "${names[@]}" | tee upgraded
test "$(grep -c '520312642450001
grep 'pkg.tar.zst$' scripts/final-five-52045968193.sha256 | (cd /var/cache/pacman/pkg && sha256sum -c -)
pacman -Dk
grep -Fxq 'NoDisplay=true' /usr/share/applications/arch-update.desktop
test "$(readlink -f /usr/lib/arch-update/arch-update-tray)" = /usr/bin/ayusos-software-tray
test "$(readlink /usr/lib/systemd/user/ayusos-software-check.timer)" = arch-update.timer
grep -Fxq 'ExecStart=/usr/lib/ayusos/software-schedule automatic' /usr/lib/systemd/user/arch-update.service
test -f /usr/share/libalpm/hooks/00-ayusos-software.hook
test "$(git ls-remote "$repo" refs/heads/pacman-repo | cut -f1)" = "$current"
test "$(readlink -f /usr/share/arch-update/lib/review.py)" = /usr/lib/ayusos/software-review.py
for step in orphan_packages flatpak_unused_packages packages_cache pacnew_files kernel_reboot restart_services; do
    test "$(readlink -f "/usr/share/arch-update/lib/$step.sh")" = /usr/share/arch-update/lib/transition.sh
done
echo PUBLIC_STABLE_SOFTWARE_011_PASS
 original)" = 5
sed -i "s@$base/$previous/x86_64@$base/pacman-repo/x86_64@" /etc/pacman.conf
retry pacman -Syu --noconfirm
pacman -Q "${names[@]}" | tee upgraded
test "$(grep -c '520312642450001$' upgraded)" = 5
grep 'pkg.tar.zst$' scripts/final-five-52045968193.sha256 | (cd /var/cache/pacman/pkg && sha256sum -c -)
pacman -Dk
grep -Fxq 'NoDisplay=true' /usr/share/applications/arch-update.desktop
test "$(readlink -f /usr/lib/arch-update/arch-update-tray)" = /usr/bin/ayusos-software-tray
test "$(readlink /usr/lib/systemd/user/ayusos-software-check.timer)" = arch-update.timer
grep -Fxq 'ExecStart=/usr/lib/ayusos/software-schedule automatic' /usr/lib/systemd/user/arch-update.service
test -f /usr/share/libalpm/hooks/00-ayusos-software.hook
test "$(git ls-remote "$repo" refs/heads/pacman-repo | cut -f1)" = "$current"
echo PUBLIC_STABLE_EXACT_FIVE_PASS
 upgraded)" = 4
 grep -Fx 'ayusos-apps 2026.12.27.5-1.520459681930001' upgraded
 diff -u <(grep -v '^ayusos-apps ' original) <(grep -v '^ayusos-apps ' upgraded)
grep 'pkg.tar.zst$' scripts/final-five-52045968193.sha256 | (cd /var/cache/pacman/pkg && sha256sum -c -)
pacman -Dk
grep -Fxq 'NoDisplay=true' /usr/share/applications/arch-update.desktop
test "$(readlink -f /usr/lib/arch-update/arch-update-tray)" = /usr/bin/ayusos-software-tray
test "$(readlink /usr/lib/systemd/user/ayusos-software-check.timer)" = arch-update.timer
grep -Fxq 'ExecStart=/usr/lib/ayusos/software-schedule automatic' /usr/lib/systemd/user/arch-update.service
test -f /usr/share/libalpm/hooks/00-ayusos-software.hook
test "$(git ls-remote "$repo" refs/heads/pacman-repo | cut -f1)" = "$current"
echo PUBLIC_STABLE_EXACT_FIVE_PASS
 original)" = 5
sed -i "s@$base/$previous/x86_64@$base/pacman-repo/x86_64@" /etc/pacman.conf
retry pacman -Syu --noconfirm
pacman -Q "${names[@]}" | tee upgraded
test "$(grep -c '520312642450001$' upgraded)" = 5
grep 'pkg.tar.zst$' scripts/final-five-52045968193.sha256 | (cd /var/cache/pacman/pkg && sha256sum -c -)
pacman -Dk
grep -Fxq 'NoDisplay=true' /usr/share/applications/arch-update.desktop
test "$(readlink -f /usr/lib/arch-update/arch-update-tray)" = /usr/bin/ayusos-software-tray
test "$(readlink /usr/lib/systemd/user/ayusos-software-check.timer)" = arch-update.timer
grep -Fxq 'ExecStart=/usr/lib/ayusos/software-schedule automatic' /usr/lib/systemd/user/arch-update.service
test -f /usr/share/libalpm/hooks/00-ayusos-software.hook
test "$(git ls-remote "$repo" refs/heads/pacman-repo | cut -f1)" = "$current"
echo PUBLIC_STABLE_EXACT_FIVE_PASS
