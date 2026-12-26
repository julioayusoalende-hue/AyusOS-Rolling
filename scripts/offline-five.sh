#!/bin/bash
set -euo pipefail
[[ $GITHUB_REF == refs/heads/ci/software-testing-31b0c5b && $GITHUB_ACTIONS == true ]]
root=$(mktemp -d)
chmod 755 "$root"
stable=$root/stable
mkdir "$stable" "$root/new"
git init -q "$root/git"
git -C "$root/git" remote add origin https://github.com/julioayusoalende-hue/AyusOS-Rolling.git
git -C "$root/git" config remote.origin.promisor true
git -C "$root/git" config remote.origin.partialclonefilter blob:none
git -C "$root/git" fetch --depth=1 --filter=blob:none origin 910ca02ade84789579da90ae65d36c302a6de2f4
fetch() { git -C "$root/git" show "FETCH_HEAD:x86_64/$1" >"$stable/$1"; }
pub=source/branding/packages/ayusos.asc
gpg --dearmor <"$pub" >"$root/key.gpg"
for f in ayusos.db ayusos.files; do
    fetch "$f"
    fetch "$f.sig"
    gpgv --keyring "$root/key.gpg" "$stable/$f.sig" "$stable/$f"
done
for f in $(bsdtar -xOf "$stable/ayusos.db" '*/desc' | awk '/^%FILENAME%$/{getline;print}'); do
    [[ $f =~ ^[A-Za-z0-9._+-]+\.pkg\.tar\.zst$ ]]
    fetch "$f"
    fetch "$f.sig"
done
(cd "$stable"; sha256sum * >../prior)
bash controls/scripts/test-native-history.sh "$stable" "$pub"
guard=controls/scripts/verify-repo-inputs.sh
official=6CE1E4751A400903E43BE89C57F5D9D9BB75A13D
bash "$guard" candidate "$stable" "$pub" "$official"
pacman-key --add "$pub"
pacman-key --lsign-key "$official"
ln -s stable "$root/current"
sed -i '/^\[cachyos\]$/i[ayusos]\nSigLevel = PackageRequired DatabaseRequired TrustedOnly\nServer = file://'"$root"'/current\n' /etc/pacman.conf
names=(ayusos-apps ayusos-branding ayusos-control-center limine-editor limine-snapper-sync)
pacman -Syu --noconfirm "${names[@]/#/ayusos/}"
pacman -Q "${names[@]}"
test "$(pacman -Q ayusos-apps)" = 'ayusos-apps 2026.12.25.95-1.517604663610001'
for f in candidate/*.pkg.tar.zst; do
    read -r n v < <(pacman -Qp "$f")
    test "$(vercmp "$v" "$(pacman -Q "$n" | cut -d' ' -f2)")" = 1
done
mkdir -p /home/builder/.config/arch-update
printf 'NoAUR\nNoNotification\n' >/home/builder/.config/arch-update/arch-update.conf
sha256sum /home/builder/.config/arch-update/arch-update.conf >"$root/prefs"
export GNUPGHOME="$root/ephemeral"
mkdir -m700 "$GNUPGHOME"
gpg --batch --pinentry-mode loopback --passphrase '' --quick-gen-key 'Offline Five <five@example.invalid>' ed25519 sign 1d
key=$(gpg --batch --with-colons --list-secret-keys | awk -F: '$1=="fpr"{print $10}')
gpg --export "$key" >"$root/test.gpg"
cp candidate/*.pkg.tar.zst "$root/new/"
(
 cd "$root/new"
 for f in *.pkg.tar.zst; do gpg --batch --detach-sign "$f"; done
 repo-add ayusos.db.tar.gz *.pkg.tar.zst
 for f in ayusos.db ayusos.files; do cp -L "$f" "$f.new"; mv -T "$f.new" "$f"; gpg --batch --detach-sign "$f"; done
)
bash "$guard" candidate "$root/new" "$root/test.gpg" "$key"
unset GNUPGHOME
pacman-key --add "$root/test.gpg"
pacman-key --lsign-key "$key"
ln -s new "$root/next"
mv -T "$root/next" "$root/current"
pacman -Syu --noconfirm
pacman -Dk
for f in candidate/*.pkg.tar.zst; do test "$(pacman -Qp "$f")" = "$(pacman -Q "$(pacman -Qpq "$f")")"; done
pacman -Q "${names[@]}"
sha256sum -c "$root/prefs"
(cd "$stable"; sha256sum -c ../prior)
bsdtar -xOf candidate/ayusos-apps-*.pkg.tar.zst .PKGINFO > candidate/apps.info
grep -Fx 'depend = ayusos-control-center>=1.0.0-8' candidate/apps.info
grep -Fx 'provides = cachyos-packageinstaller=2.1.0-1' candidate/apps.info
grep -F 'optdepend = flatpak:' candidate/apps.info
if grep -E '^(depend|provides) = (arch-update|cachy-update|flatpak)([= >]|$)' candidate/apps.info; then exit 1; fi
echo FIVE_SIGNED_UPGRADE_PASS
