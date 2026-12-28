#!/bin/bash
set -Eeuo pipefail
test "$GITHUB_ACTIONS" = true
test "$GITHUB_REF" = refs/heads/ci/verify-icons-52234801784
previous=d374f4ecf30855dea8c12e17710e51b337dd52bd
current=$(cat scripts/icons-stable-commit)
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
python3 - <<'PY'
import re,tarfile
from pathlib import Path
found={}
for m in tarfile.open("verified/ayusos.db","r:*"):
    if not m.name.endswith("/desc"):continue
    with tarfile.open("verified/ayusos.db","r:*") as archive:
        rows={}
        for entry in archive.extractfile(m.name).read().decode().strip().split("\n\n"):
            x=entry.splitlines();rows[x[0].strip("%")]="\n".join(x[1:])
    n,v,f,h=(rows[x] for x in ("NAME","VERSION","FILENAME","SHA256SUM"))
    assert n not in found and re.fullmatch(r"[A-Za-z0-9._+-]+\.pkg\.tar\.zst",f) and re.fullmatch("[0-9a-f]{64}",h)
    found[n]=(v,f,h)
assert set(found)=={"ayusos-apps","ayusos-branding","ayusos-control-center","limine-editor","limine-snapper-sync","ayusos-icons"}
assert found["ayusos-branding"]==("2026.12.28.2-1.522348017840001","ayusos-branding-2026.12.28.2-1.522348017840001-x86_64.pkg.tar.zst","346896aae9d6a34e90f73c51b6b2ac64d4a48fc899c26b1f5c38081fe688aa19")
assert found["ayusos-icons"]==("0.1.0-1","ayusos-icons-0.1.0-1-any.pkg.tar.zst","b7c93cc11f91e5d28bfb9a525d58664ab0a34da95c5ef3195982f0169a0a0dd3")
Path("scripts/icons-six.sha256").write_text("".join(f"{h}  {f}\n" for v,f,h in found.values()))
PY
while read -r hash f; do
    [[ "$f" =~ ^[A-Za-z0-9._+-]+$ ]]
    curl -fsSL --retry 5 "$base/$current/x86_64/$f" >"verified/$f"
    echo "$hash  verified/$f" | sha256sum -c
    if [[ "$f" = *.pkg.tar.zst ]]; then
        curl -fsSL --retry 5 "$base/$current/x86_64/$f.sig" >"verified/$f.sig"
        gpgv --keyring "$PWD/public.gpg" "verified/$f.sig" "verified/$f"
    fi
done < scripts/icons-six.sha256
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
    if [[ $name != ayusos-branding-* && $name != ayusos-icons-* ]]; then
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
test "$(head -1 verified/input.lock)" = a124b4f744e0cf86d04dbe5400e4ae4a46c6f533
grep -Fq '|e9eb65c3049824561e7068f96cd9f4db06a423bf' verified/input.lock
# Real Pacman update from official signed prior exact packages; the new
# transaction uses the actual public stable HTTPS repository.
sed -i '/^\[cachyos\]$/i[ayusos]\nSigLevel = PackageRequired DatabaseRequired TrustedOnly\nServer = file://'"$PWD"'/prior\n' /etc/pacman.conf
retry(){ for i in 1 2 3; do "$@" && return 0; sleep 8; done; return 1; }
retry pacman -Syu --noconfirm "${names[@]/#/ayusos/}"
pacman -Q "${names[@]}" | tee original
test "$(wc -l < original)" = 5
grep -Fx 'ayusos-apps 2026.12.27.5-1.520459681930001' original
grep -Fx 'ayusos-branding 2026.12.28.1-1.522299591200001' original
if pacman -Q ayusos-icons 2>/dev/null; then exit 1; fi
mkdir -p /etc/skel/.config
printf '[Icons]\nTheme=AyusOS\n' >/etc/skel/.config/kdeglobals
useradd -m iconsproofold
runuser -u iconsproofold -- kwriteconfig6 --file /home/iconsproofold/.config/kdeglobals --group Icons --key Theme Papirus-Dark
sha256sum /home/iconsproofold/.config/kdeglobals >/tmp/theme-before
sed -i "s@file://$PWD/prior@$base/pacman-repo/x86_64@" /etc/pacman.conf
retry pacman -Syu --noconfirm
pacman -Q "${names[@]}" ayusos-icons | tee upgraded
grep -Fx 'ayusos-branding 2026.12.28.2-1.522348017840001' upgraded
grep -Fx 'ayusos-icons 0.1.0-1' upgraded
diff -u <(grep -v '^ayusos-branding ' original) <(grep -vE '^(ayusos-branding|ayusos-icons) ' upgraded)
grep -E 'ayusos-(branding|icons)-' scripts/icons-six.sha256 | (cd /var/cache/pacman/pkg && sha256sum -c -)
LC_ALL=C pacman -Qkk ayusos-branding | tee integrity
grep -E 'total files, 0 altered files' integrity
LC_ALL=C pacman -Qkk ayusos-icons | tee icon-integrity
grep -E 'total files, 0 altered files' icon-integrity
sha256sum -c /tmp/theme-before
grep -Fx 'Theme=AyusOS-Icons' /etc/xdg/kdeglobals
grep -Fx 'Theme=AyusOS-Icons' /etc/skel/.config/kdeglobals
for variant in AyusOS-Icons AyusOS-Icons-Light; do
    test -f "/usr/share/icons/$variant/index.theme"
    for name in firefox thunderbird com.mitchellh.ghostty gimp ktorrent htop btop org.gnome.DiskUtility libreoffice-writer; do
        test -f "/usr/share/icons/$variant/scalable/apps/$name.svg"
    done
    test -f "/usr/share/icons/$variant/scalable/places/inode-directory.svg"
done
test -f /usr/share/icons/Papirus/index.theme
if pacman -R --noconfirm ayusos-icons; then exit 1; fi
echo '6dc510fb95a2e9ced4d7985ffb01c9e000f3434e689b84fc023fbefabb2d6c3c  /etc/skel/.face' | sha256sum -c -
cmp /etc/skel/.face /usr/share/ayusos/avatars/default.png
cmp /etc/skel/.face '/usr/share/plasma/avatars/ayusos/AyusOS Rolling.png'
cmp source/branding/packages/avatar.png '/usr/share/plasma/avatars/ayusos/AyusOS Hacker.png'
echo 'a2c44618c6ddfe27644b4d386a0c88aa6f23e72bfc1a8d529fa86265849f8601  /usr/share/plasma/avatars/ayusos/AyusOS Blason.png' | sha256sum -c -
test -x /usr/lib/ayusos/register-avatar
test -f /etc/xdg/autostart/ayusos-avatar.desktop
test "$(cat /etc/skel/.config/ayusos/avatar-default.pending)" = ayusos-avatar-v1
useradd -m avatarproof
cmp /home/avatarproof/.face /etc/skel/.face
test "$(stat -c %U /home/avatarproof/.face)" = avatarproof
grep -Fx 'Theme=AyusOS-Icons' /home/avatarproof/.config/kdeglobals
test -x /usr/lib/ayusos-control-center/upkeep.py
test -x /usr/lib/ayusos-control-center/pending.py
 test -f /usr/lib/ayusos-control-center/repair.py
test -f /usr/lib/systemd/system/ayusos-maintenance-full.service
test ! -e /etc/ayusos-maintenance-owner
grep -Fxq 'Persistent=yes' /usr/lib/systemd/system/ayusos-maintenance.timer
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
echo PUBLIC_STABLE_ICONS_PASS
