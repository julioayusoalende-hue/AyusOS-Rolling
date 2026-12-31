#!/bin/bash
set -Eeuo pipefail
test "$GITHUB_ACTIONS" = true
test "$GITHUB_REF" = refs/heads/ci/verify-restart-review-015-53015106245
previous=66d1c2e53e9cd8251a3db5c287ffa9223ce24382
current=a3d936d4fbec5f402c71c7dead36a39e68dc4bab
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
assert found["ayusos-apps"]==("2026.12.31.2-1.530151062450001","ayusos-apps-2026.12.31.2-1.530151062450001-x86_64.pkg.tar.zst","c4b091c623ad6ded12aba621717aecd1b3da626e27a77d3a5fe42a2590a391ca")
assert found["ayusos-control-center"]==("1.0.0-13.528639532580001","ayusos-control-center-1.0.0-13.528639532580001-x86_64.pkg.tar.zst","888150bde77e6abbfc0797d4001c73b4583c4ff43935f1c226ef25571c03ec34")
assert found["ayusos-branding"]==("2026.12.30.113-1.528639532580001","ayusos-branding-2026.12.30.113-1.528639532580001-x86_64.pkg.tar.zst","b39112827a44de34eae6753571420bd1d4b6490a9a3315e248cdf8b976b05658")
assert found["ayusos-icons"]==("0.1.1-1.528639532580001","ayusos-icons-0.1.1-1.528639532580001-any.pkg.tar.zst","492813ce134f4f13ba0dcf2eb9e4264c2eaf73efb6d4b852ede8e1f83a9738ad")
assert found["limine-editor"]==("0.1.12-1.528639532580001","limine-editor-0.1.12-1.528639532580001-any.pkg.tar.zst","c9536c9bb3fd8f8cfcb3b6acf237410a9f8fdb8791506ff253b2914126685c1b")
assert found["limine-snapper-sync"]==("1.33.3-1.528639532580001","limine-snapper-sync-1.33.3-1.528639532580001-x86_64.pkg.tar.zst","87fdd4dbe8fd450454a89ba772f49178c07db4659b641cbcc65a7d372cd1263d")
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
printf '%s\n' x86_64/ayusos-apps-2026.12.31.2-1.530151062450001-x86_64.pkg.tar.zst x86_64/ayusos-apps-2026.12.31.2-1.530151062450001-x86_64.pkg.tar.zst.sig x86_64/ayusos.db x86_64/ayusos.db.sig x86_64/ayusos.files x86_64/ayusos.files.sig x86_64/input.lock | sort > expected-paths
git -C prior.git diff-tree --no-commit-id --name-only -r "$previous" "$current" | sort | diff -u expected-paths -
test "$(git -C prior.git diff-tree --no-commit-id --diff-filter=D -r --name-only "$previous" "$current" | wc -l)" = 0
echo PUBLIC_EXACT_SEVEN_PATHS_PASS
cat verified/six.sha256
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
test "$(head -1 verified/input.lock)" = c9ab8511cbf7a74d50296dac0240f51230b4a438
# checkout@v4 may export a tarball before Git is installed; prove identity via a fresh Git object fetch.
git init -q --bare source-identity.git
git -C source-identity.git remote add origin https://github.com/julioayusoalende-hue/AyusOS-Linux.git
git -C source-identity.git config remote.origin.promisor true
git -C source-identity.git config remote.origin.partialclonefilter blob:none
git -C source-identity.git fetch --depth 2 --filter=blob:none origin c9ab8511cbf7a74d50296dac0240f51230b4a438
test "$(git -C source-identity.git rev-parse FETCH_HEAD)" = c9ab8511cbf7a74d50296dac0240f51230b4a438
test "$(git -C source-identity.git rev-parse FETCH_HEAD^)" = 99ab1c488fbd7c3c291e306d97f3dbcdc4a4213c
test "$(git -C source-identity.git rev-parse FETCH_HEAD^{tree})" = 5f4491c1339d505d6850e6100b72fb1e00928f8f
test "$(git -C source-identity.git rev-parse FETCH_HEAD^1^{tree})" = 5f4491c1339d505d6850e6100b72fb1e00928f8f
fetch_prior input.lock
diff -u <(tail -n +2 prior/input.lock | grep -v '^software|') <(tail -n +2 verified/input.lock | grep -v '^software|')
grep -Fxq 'software|cachyos-packageinstaller|2.1.0-1|https://github.com/julioayusoalende-hue/AyusOS-Software.git|ebe14e3681a672ed9440ea39f7a98df0ad777fee' verified/input.lock
# Real Pacman update from official signed prior exact packages; the new
# transaction uses the actual public stable HTTPS repository.
sed -i '/^\[cachyos\]$/i[ayusos]\nSigLevel = PackageRequired DatabaseRequired TrustedOnly\nServer = file://'"$PWD"'/prior\n' /etc/pacman.conf
pacman -Syu --noconfirm "${names[@]/#/ayusos/}"
pacman -Q "${names[@]}" | tee original
pacman -Qq | sort > before-inventory
grep -Fxq 'ayusos-apps 2026.12.31.1-1.529521103080001' original
test "$(wc -l < original)" = 6
grep -Fx 'ayusos-icons 0.1.1-1.528639532580001' original
grep -Fxq 'ayusos-software|0.1.4' /usr/share/ayusos-software/build/version.tsv
sed -i "s@file://$PWD/prior@$base/pacman-repo/x86_64@" /etc/pacman.conf
pacman -Syu --noconfirm
pacman -Q "${names[@]}" | tee upgraded
pacman -Qq | sort > after-inventory
test -z "$(comm -23 before-inventory after-inventory)"
echo PUBLIC_NO_PACKAGE_REMOVALS_PASS
grep -Fxq 'ayusos-apps 2026.12.31.2-1.530151062450001' upgraded
grep -Fxq 'ayusos-software|0.1.5' /usr/share/ayusos-software/build/version.tsv
grep -Fxq 'ayusos-control-center 1.0.0-13.528639532580001' upgraded
diff -u <(grep -Ev '^ayusos-apps ' original) <(grep -Ev '^ayusos-apps ' upgraded)
grep -E ' ayusos-apps-' verified/six.sha256 | (cd /var/cache/pacman/pkg && sha256sum -c -)
echo 'e23e8bc45aa6e56b9be16d9b878b2b53e28a9e199e18a93ce5f6a16ab6f46886  /usr/lib/ayusos/software-commit' | sha256sum --strict -c -
echo PUBLIC_EXACT_015_HELPER_PASS
echo '1e34c154321e964c6ad595ca341be464284e4265e5b6a73be3743635e06ccf8c  /usr/bin/ayusos-software-tray' | sha256sum --strict -c -
bsdtar -xOf /var/cache/pacman/pkg/ayusos-apps-2026.12.31.2-1.530151062450001-x86_64.pkg.tar.zst .PKGINFO | grep -Fx 'size = 45892032'
echo PUBLIC_EXACT_015_TRAY_AND_RELEASE_SIZE_PASS
LC_ALL=C pacman -Qkk ayusos-apps | tee integrity
grep -E 'total files, 0 altered files' integrity
LC_ALL=C pacman -Qkk ayusos-control-center | tee cc-integrity
grep -E 'total files, 0 altered files' cc-integrity
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software timeout 20 ayusos-control-center --repair-official-mirrors --self-test
pacman -Dk
pacman -T 'ayusos-control-center>=1.0.0-13'
test "$(pacman -Qoq /usr/bin/cachyos-pi /usr/lib/ayusos/software-commit /usr/bin/ayusos-software-plan /usr/bin/ayusos-software-tray | sort -u)" = ayusos-apps
for bin in /usr/bin/cachyos-pi /usr/lib/ayusos/software-commit /usr/bin/ayusos-software-plan /usr/bin/ayusos-software-tray; do
    ! ldd "$bin" | grep -F 'not found'
done
test "$(readlink -f /usr/lib/arch-update/arch-update-tray)" = /usr/bin/ayusos-software-tray
test "$(readlink /usr/lib/systemd/user/ayusos-software-check.timer)" = arch-update.timer
grep -Fxq 'ExecStart=/usr/lib/ayusos/software-schedule automatic' /usr/lib/systemd/user/arch-update.service
test -f /usr/share/libalpm/hooks/00-ayusos-software.hook
test "$(git ls-remote "$repo" refs/heads/pacman-repo | cut -f1)" = "$current"
echo PUBLIC_STABLE_RESTART_REVIEW_015_EXACT_PASS
