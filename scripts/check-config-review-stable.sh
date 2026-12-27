#!/bin/bash
set -Eeuo pipefail
test "$GITHUB_ACTIONS" = true
test "$GITHUB_REF" = refs/heads/ci/verify-config-repair-52086787096
previous=a5da43e50a1d5e4e8a7685ed564bfcb35490d1c7
current=$(cat scripts/config-review-stable-commit)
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
assert set(found)=={"ayusos-apps","ayusos-branding","ayusos-control-center","limine-editor","limine-snapper-sync"}
assert found["ayusos-control-center"]==("1.0.0-12.520867870960001","ayusos-control-center-1.0.0-12.520867870960001-x86_64.pkg.tar.zst","a88fbeb77ea12c230a51d2abcdbf865ec47bbfdf016bd2fc7b68d70ad3c3a47c")
Path("scripts/config-review-five.sha256").write_text("".join(f"{h}  {f}\n" for v,f,h in found.values()))
PY
while read -r hash f; do
    [[ "$f" =~ ^[A-Za-z0-9._+-]+$ ]]
    curl -fsSL --retry 5 "$base/$current/x86_64/$f" >"verified/$f"
    echo "$hash  verified/$f" | sha256sum -c
    if [[ "$f" = *.pkg.tar.zst ]]; then
        curl -fsSL --retry 5 "$base/$current/x86_64/$f.sig" >"verified/$f.sig"
        gpgv --keyring "$PWD/public.gpg" "verified/$f.sig" "verified/$f"
    fi
done < scripts/config-review-five.sha256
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
    if [[ $name != ayusos-control-center-* ]]; then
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
test "$(head -1 verified/input.lock)" = 7b34108f71d59c95ee39390639f1634ba2f1dcf0
grep -Fq '|e9eb65c3049824561e7068f96cd9f4db06a423bf' verified/input.lock
# Real Pacman update from official signed prior exact packages; the new
# transaction uses the actual public stable HTTPS repository.
sed -i '/^\[cachyos\]$/i[ayusos]\nSigLevel = PackageRequired DatabaseRequired TrustedOnly\nServer = file://'"$PWD"'/prior\n' /etc/pacman.conf
retry(){ for i in 1 2 3; do "$@" && return 0; sleep 8; done; return 1; }
retry pacman -Syu --noconfirm "${names[@]/#/ayusos/}"
pacman -Q "${names[@]}" | tee original
test "$(wc -l < original)" = 5
grep -Fx 'ayusos-apps 2026.12.27.5-1.520459681930001' original
grep -Fx 'ayusos-control-center 1.0.0-11.520803905790001' original
sed -i "s@file://$PWD/prior@$base/pacman-repo/x86_64@" /etc/pacman.conf
retry pacman -Syu --noconfirm
pacman -Q "${names[@]}" | tee upgraded
grep -Fx 'ayusos-control-center 1.0.0-12.520867870960001' upgraded
diff -u <(grep -v '^ayusos-control-center ' original) <(grep -v '^ayusos-control-center ' upgraded)
grep 'ayusos-control-center-' scripts/config-review-five.sha256 | (cd /var/cache/pacman/pkg && sha256sum -c -)
LC_ALL=C pacman -Qkk ayusos-control-center | tee integrity
grep -F '41 total files, 0 altered files' integrity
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
echo PUBLIC_STABLE_CONFIG_REPAIR_PASS
