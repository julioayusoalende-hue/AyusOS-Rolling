#!/bin/bash
set -Eeuo pipefail
test "$GITHUB_ACTIONS" = true
test "$GITHUB_REF" = refs/heads/ci/verify-quietud-52606270253
previous=0bed82323f492e464bf5ce012dbe03baad0f0716
current=8f6d32eb4ca5023be0de23a4e04624217e62de5a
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
names=(ayusos-apps ayusos-branding ayusos-control-center limine-editor limine-snapper-sync ayusos-icons)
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
assert found["ayusos-control-center"]==("1.0.0-12.526062702530001","ayusos-control-center-1.0.0-12.526062702530001-x86_64.pkg.tar.zst","d4fc2eba81191686bc824bd0527fb2ec3c07b2861d380ad1b28468cfd1cd6858")
assert found["ayusos-branding"]==("2026.12.29.1-1.526062702530001","ayusos-branding-2026.12.29.1-1.526062702530001-x86_64.pkg.tar.zst","de039c2db8fbd7808f57a4f6c3474848e6a203a729e5c97abff540a43ff1fbfb")
assert found["ayusos-icons"]==("0.1.1-1","ayusos-icons-0.1.1-1-any.pkg.tar.zst","e1c8f4676b7103f24b72a389d3674558c2b230214a6d999122166808c3458b0a")
Path("verified/six.sha256").write_text("".join(f"{h}  {f}\n" for v,f,h in found.values()))
PY
while read -r hash f; do
    [[ "$f" =~ ^[A-Za-z0-9._+-]+$ ]]
    curl -fsSL --retry 5 "$base/$current/x86_64/$f" >"verified/$f"
    echo "$hash  verified/$f" | sha256sum -c
    if [[ "$f" = *.pkg.tar.zst ]]; then
        curl -fsSL --retry 5 "$base/$current/x86_64/$f.sig" >"verified/$f.sig"
        gpgv --keyring "$PWD/public.gpg" "verified/$f.sig" "verified/$f"
    fi
done < verified/six.sha256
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
    if [[ $name != ayusos-control-center-* && $name != ayusos-branding-* ]]; then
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
test "$(head -1 verified/input.lock)" = 774127e8af3f1b24081927507d95a695781bdd1a
# checkout@v4 may export a tarball before Git is installed; prove identity via a fresh Git object fetch.
git init -q --bare source-identity.git
git -C source-identity.git remote add origin https://github.com/julioayusoalende-hue/AyusOS-Linux.git
git -C source-identity.git config remote.origin.promisor true
git -C source-identity.git config remote.origin.partialclonefilter blob:none
git -C source-identity.git fetch --depth 2 --filter=blob:none origin 774127e8af3f1b24081927507d95a695781bdd1a
test "$(git -C source-identity.git rev-parse FETCH_HEAD)" = 774127e8af3f1b24081927507d95a695781bdd1a
test "$(git -C source-identity.git rev-parse FETCH_HEAD^)" = 42406a2db8dbb835fdef226868de2506b46bc1e4
test "$(git -C source-identity.git rev-parse FETCH_HEAD^{tree})" = b303dd5aed84559ca287a7d3cdf189e68ed2b2e0
test "$(git -C source-identity.git rev-parse FETCH_HEAD^1^{tree})" = b303dd5aed84559ca287a7d3cdf189e68ed2b2e0
fetch_prior input.lock
diff -u <(tail -n +2 prior/input.lock) <(tail -n +2 verified/input.lock)
# Real Pacman update from official signed prior exact packages; the new
# transaction uses the actual public stable HTTPS repository.
sed -i '/^\[cachyos\]$/i[ayusos]\nSigLevel = PackageRequired DatabaseRequired TrustedOnly\nServer = file://'"$PWD"'/prior\n' /etc/pacman.conf
retry(){ for i in 1 2 3; do "$@" && return 0; sleep 8; done; return 1; }
retry pacman -Syu --noconfirm "${names[@]/#/ayusos/}"
pacman -Q "${names[@]}" | tee original
test "$(wc -l < original)" = 6
grep -Fx 'ayusos-icons 0.1.1-1' original
mkdir -p /etc/skel/.config
printf '[Icons]\nTheme=AyusOS\n' >/etc/skel/.config/kdeglobals
mkdir -p /etc/skel/.config/{gtk-3.0,gtk-4.0,xsettingsd,kdedefaults}
printf '[Settings]\ngtk-icon-theme-name=AyusOS\n' >/etc/skel/.config/gtk-3.0/settings.ini
cp /etc/skel/.config/gtk-3.0/settings.ini /etc/skel/.config/gtk-4.0/settings.ini
printf 'Net/IconThemeName "AyusOS"\n' >/etc/skel/.config/xsettingsd/xsettingsd.conf
cp /etc/skel/.config/kdeglobals /etc/skel/.config/kdedefaults/kdeglobals
useradd -m iconsproofold
runuser -u iconsproofold -- kwriteconfig6 --file /home/iconsproofold/.config/kdeglobals --group Icons --key Theme Papirus-Dark
useradd -m iconsproofoptin
runuser -u iconsproofoptin -- kwriteconfig6 --file /home/iconsproofoptin/.config/kdeglobals --group Icons --key Theme AyusOS-Icons
sha256sum /home/iconsproofold/.config/kdeglobals /home/iconsproofoptin/.config/kdeglobals >/tmp/theme-before
sed -i "s@file://$PWD/prior@$base/pacman-repo/x86_64@" /etc/pacman.conf
retry pacman -Syu --noconfirm
pacman -Q "${names[@]}" | tee upgraded
grep -Fx 'ayusos-control-center 1.0.0-12.526062702530001' upgraded
grep -Fx 'ayusos-branding 2026.12.29.1-1.526062702530001' upgraded
grep -Fx 'ayusos-icons 0.1.1-1' upgraded
diff -u <(grep -Ev '^ayusos-(control-center|branding) ' original) <(grep -Ev '^ayusos-(control-center|branding) ' upgraded)
grep -E 'ayusos-(control-center|branding)-' verified/six.sha256 | (cd /var/cache/pacman/pkg && sha256sum -c -)
LC_ALL=C pacman -Qkk ayusos-branding | tee integrity
grep -E 'total files, 0 altered files' integrity
LC_ALL=C pacman -Qkk ayusos-icons | tee icon-integrity
grep -E 'total files, 0 altered files' icon-integrity
sha256sum -c /tmp/theme-before
grep -Fx 'Theme=AyusOS' /etc/xdg/kdeglobals
grep -Fx 'Theme=AyusOS' /etc/skel/.config/kdeglobals
grep -Fx 'Theme=AyusOS' /etc/skel/.config/kdedefaults/kdeglobals
grep -Fx 'gtk-icon-theme-name=AyusOS' /etc/skel/.config/gtk-3.0/settings.ini
grep -Fx 'gtk-icon-theme-name=AyusOS' /etc/skel/.config/gtk-4.0/settings.ini
grep -Fx 'Net/IconThemeName "AyusOS"' /etc/skel/.config/xsettingsd/xsettingsd.conf
grep -Fx 'Theme=AyusOS' /usr/share/plasma/look-and-feel/org.ayusos.rolling.desktop/contents/defaults
grep -Fx 'Name=AyusOS · Papirus Teal' /usr/local/share/icons/AyusOS/index.theme
for variant in AyusOS-Icons AyusOS-Icons-Light; do
    test -f "/usr/share/icons/$variant/index.theme"
    for name in firefox thunderbird com.mitchellh.ghostty gimp ktorrent htop btop org.gnome.DiskUtility libreoffice-writer; do
        test -f "/usr/share/icons/$variant/scalable/apps/$name.svg"
    done
    test -f "/usr/share/icons/$variant/scalable/places/inode-directory.svg"
    for name in ayusos-software cachyos-pi; do test -f "/usr/share/icons/$variant/scalable/apps/$name.svg"; done
    for name in preferences-system preferences-desktop preferences-system-privacy applications-games; do
        test -z "$(find "/usr/share/icons/$variant" -name "$name.svg" -o -name "$name.png")"
    done
done
test -f /usr/share/icons/Papirus/index.theme
if pacman -R --noconfirm ayusos-icons; then exit 1; fi
echo '6dc510fb95a2e9ced4d7985ffb01c9e000f3434e689b84fc023fbefabb2d6c3c  /etc/skel/.face' | sha256sum -c -
cmp /etc/skel/.face /usr/share/ayusos/avatars/default.png
cmp /etc/skel/.face '/usr/share/plasma/avatars/ayusos/AyusOS Rolling.png'
cmp source/branding/packages/avatar.png '/usr/share/plasma/avatars/ayusos/AyusOS Hacker.png'
# Preserve the prior avatar's decoded pixels even if PNG encoding changes.
bsdtar -xOf prior/ayusos-branding-*.pkg.tar.zst 'usr/share/plasma/avatars/ayusos/AyusOS Blason.png' > blason.previous.png
python3 - <<'PY'
from PIL import Image
with Image.open('blason.previous.png') as old, Image.open('/usr/share/plasma/avatars/ayusos/AyusOS Blason.png') as new:
    assert old.size == new.size and old.convert('RGBA').tobytes() == new.convert('RGBA').tobytes()
print('BLASON_EXACT_PIXELS_PRESERVED_PASS')
PY
test -x /usr/lib/ayusos/register-avatar
test -f /etc/xdg/autostart/ayusos-avatar.desktop
test "$(cat /etc/skel/.config/ayusos/avatar-default.pending)" = ayusos-avatar-v1
useradd -m avatarproof
cmp /home/avatarproof/.face /etc/skel/.face
test "$(stat -c %U /home/avatarproof/.face)" = avatarproof
grep -Fx 'Theme=AyusOS' /home/avatarproof/.config/kdeglobals
grep -Fx 'ayusos-software|0.1.2' /usr/share/ayusos-software/build/version.tsv
pacman -Qi ayusos-apps | grep -F 'ayusos-control-center>=1.0.0-12'
pacman -T 'ayusos-control-center>=1.0.0-12'
cmp /usr/share/icons/hicolor/scalable/apps/ayusos-software.svg /usr/share/icons/AyusOS-Icons/scalable/apps/ayusos-software.svg
cmp /usr/local/share/icons/AyusOS/128x128/apps/ayusos-software.png /usr/local/share/icons/AyusOS/128x128/apps/cachyos-pi.png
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
bash source/tests/quietud-wallpapers.sh /usr/local/share/wallpapers
test "$(find /usr/local/share/wallpapers -name metadata.json | wc -l)" = 13
grep -Fxq 'Image=org.ayusos.wallpaper.quietud-de-jade' /usr/share/plasma/look-and-feel/org.ayusos.rolling.desktop/contents/defaults
grep -Fq '/usr/local/share/wallpapers/org.ayusos.wallpaper.quietud-de-jade' /usr/lib/ayusos-control-center/appearance.py
cmp source/archiso/airootfs/usr/local/bin/ayusos-wallpaper /usr/local/bin/ayusos-wallpaper
LC_ALL=C pacman -Qkk ayusos-control-center | tee cc-integrity
grep -E 'total files, 0 altered files' cc-integrity
test "$(git ls-remote "$repo" refs/heads/pacman-repo | cut -f1)" = "$current"
echo PUBLIC_STABLE_QUIETUD_PASS
