#!/bin/bash
set -Eeuo pipefail
test "$GITHUB_ACTIONS" = true
test "$GITHUB_REF" = refs/heads/ci/verify-mirror-recovery-013-52809384799
previous=8f6d32eb4ca5023be0de23a4e04624217e62de5a
current=9674dd7d468390f3c7905466029a34a84a52a1cf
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
assert found["ayusos-apps"]==("2026.12.30.2-1.528093847990001","ayusos-apps-2026.12.30.2-1.528093847990001-x86_64.pkg.tar.zst","5a653d1130bdac7b676827e9248e5f2136067127e898b36f8238b763077f9b06")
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
test "$(head -1 verified/input.lock)" = 0bf2d3923327f1e46941672eb1a38e14e67e7e27
# checkout@v4 may export a tarball before Git is installed; prove identity via a fresh Git object fetch.
git init -q --bare source-identity.git
git -C source-identity.git remote add origin https://github.com/julioayusoalende-hue/AyusOS-Linux.git
git -C source-identity.git config remote.origin.promisor true
git -C source-identity.git config remote.origin.partialclonefilter blob:none
git -C source-identity.git fetch --depth 2 --filter=blob:none origin 0bf2d3923327f1e46941672eb1a38e14e67e7e27
test "$(git -C source-identity.git rev-parse FETCH_HEAD)" = 0bf2d3923327f1e46941672eb1a38e14e67e7e27
test "$(git -C source-identity.git rev-parse FETCH_HEAD^)" = a94a4016013f2c768e1ee426cd381f0b44641908
test "$(git -C source-identity.git rev-parse FETCH_HEAD^{tree})" = d20a864b6c351b04cb3c3130409cabe0345546b1
test "$(git -C source-identity.git rev-parse FETCH_HEAD^1^{tree})" = d20a864b6c351b04cb3c3130409cabe0345546b1
fetch_prior input.lock
diff -u <(tail -n +2 prior/input.lock | grep -v '^software|') <(tail -n +2 verified/input.lock | grep -v '^software|')
grep -Fxq 'software|cachyos-packageinstaller|2.1.0-1|https://github.com/julioayusoalende-hue/AyusOS-Software.git|7d20d7de319b412c0a629ffb8e2ca93646e175b6' verified/input.lock
# Real Pacman update from official signed prior exact packages; the new
# transaction uses the actual public stable HTTPS repository.
sed -i '/^\[cachyos\]$/i[ayusos]\nSigLevel = PackageRequired DatabaseRequired TrustedOnly\nServer = file://'"$PWD"'/prior\n' /etc/pacman.conf
retry(){ for i in 1 2 3; do "$@" && return 0; sleep 8; done; return 1; }
retry pacman -Syu --noconfirm "${names[@]/#/ayusos/}"
pacman -Q "${names[@]}" | tee original
test "$(wc -l < original)" = 6
grep -Fx 'ayusos-icons 0.1.1-1' original
grep -Fxq 'ayusos-software|0.1.2' /usr/share/ayusos-software/build/version.tsv
sed -i "s@file://$PWD/prior@$base/pacman-repo/x86_64@" /etc/pacman.conf
retry pacman -Syu --noconfirm
pacman -Q "${names[@]}" | tee upgraded
grep -Fxq 'ayusos-apps 2026.12.30.2-1.528093847990001' upgraded
grep -Fxq 'ayusos-software|0.1.3' /usr/share/ayusos-software/build/version.tsv
diff -u <(grep -v '^ayusos-apps ' original) <(grep -v '^ayusos-apps ' upgraded)
grep '^' verified/six.sha256 | grep ' ayusos-apps-' | (cd /var/cache/pacman/pkg && sha256sum -c -)
LC_ALL=C pacman -Qkk ayusos-apps | tee integrity
grep -E 'total files, 0 altered files' integrity
pacman -Dk
pacman -T 'ayusos-control-center>=1.0.0-12'
test "$(pacman -Qoq /usr/bin/cachyos-pi /usr/lib/ayusos/software-commit /usr/bin/ayusos-software-plan /usr/bin/ayusos-software-tray | sort -u)" = ayusos-apps
for bin in /usr/bin/cachyos-pi /usr/lib/ayusos/software-commit /usr/bin/ayusos-software-plan /usr/bin/ayusos-software-tray; do
    ! ldd "$bin" | grep -F 'not found'
done
test "$(readlink -f /usr/lib/arch-update/arch-update-tray)" = /usr/bin/ayusos-software-tray
test "$(readlink /usr/lib/systemd/user/ayusos-software-check.timer)" = arch-update.timer
grep -Fxq 'ExecStart=/usr/lib/ayusos/software-schedule automatic' /usr/lib/systemd/user/arch-update.service
test -f /usr/share/libalpm/hooks/00-ayusos-software.hook
test "$(git ls-remote "$repo" refs/heads/pacman-repo | cut -f1)" = "$current"
echo PUBLIC_STABLE_MIRROR_013_PASS
