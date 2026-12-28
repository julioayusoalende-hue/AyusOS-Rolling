#!/usr/bin/env bash
set -euo pipefail
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
export GNUPGHOME="$tmp/test-key"
install -d -m700 "$GNUPGHOME"
gpg --batch --pinentry-mode loopback --passphrase ephemeral-test --quick-generate-key 'Publisher fixture <fixture@example.invalid>' ed25519 sign 1d
fingerprint=$(gpg --batch --with-colons --list-secret-keys | awk -F: '$1=="fpr"{print $10;exit}')
gpg --armor --export "$fingerprint" > public.asc
export AYUSOS_SIGNING_SUBKEY=$(gpg --batch --pinentry-mode loopback --passphrase ephemeral-test --armor --export-secret-keys "$fingerprint")
export AYUSOS_SIGNING_PASSPHRASE=ephemeral-test
# Only a disposable copy changes the literal fingerprint; production always pins AyusOS.
mkdir policy
cp "$here/verify-repo-inputs.sh" policy/
sed "s/6CE1E4751A400903E43BE89C57F5D9D9BB75A13D/$fingerprint/" "$here/sign-protected.sh" > policy/sign-protected.sh
mkdir old candidate
mkpkg() {
    local dir=$1 name=$2 version=$3 body=$4 dep=${5:-} staging
    staging=$(mktemp -d)
    cat > "$staging/.PKGINFO" <<PKG
pkgname = $name
pkgbase = $name
pkgver = $version
pkgdesc = fixture
url = https://example.invalid
builddate = 1700000000
packager = Fixture
size = 1
arch = any
license = MIT
PKG
    if [[ -n $dep ]]; then printf 'depend = %s\n' "$dep" >> "$staging/.PKGINFO"; fi
    mkdir -p "$staging/usr/share/$name"
    printf '%s' "$body" > "$staging/usr/share/$name/content"
    bsdtar --zstd -cf "$dir/$name-$version-any.pkg.tar.zst" -C "$staging" .PKGINFO usr
    rm -rf "$staging"
}
for name in ayusos-apps ayusos-branding limine-editor limine-snapper-sync ayusos-control-center; do
    mkpkg old "$name" 1.0-1 old
done
for file in old/*.pkg.tar.zst; do
    gpg --batch --pinentry-mode loopback --passphrase ephemeral-test --detach-sign "$file"
done
repo-add old/ayusos.db.tar.gz old/*.pkg.tar.zst
for db in old/ayusos.db old/ayusos.files; do
    # Match the deployed repository structure (regular DBs rather than links).
    cp -L "$db" "$db.tmp"; mv -f "$db.tmp" "$db"
    gpg --batch --pinentry-mode loopback --passphrase ephemeral-test --detach-sign "$db"
done
cp old/*.pkg.tar.zst candidate/
run_gate() { bash policy/verify-repo-inputs.sh candidate old public.asc "$fingerprint"; }
reject() { if run_gate; then echo 'Gate unexpectedly accepted a bad candidate' >&2; exit 1; fi; }
test "$(vercmp 1.33.3-1.516794617740001 1.33.3-1.1)" = 1
test "$(vercmp 1.0-7.516794617740002 1.0-7.516794617740001)" = 1
test "$(vercmp 1.0-7.516794617740001 1.0-7)" = 1
run_gate
echo SAME_BYTES_PASS
mv old/ayusos.files.sig files-signature
reject
cp files-signature old/ayusos.files.sig
printf garbage > old/ayusos.files.sig
reject
mv files-signature old/ayusos.files.sig
echo FILES_INDEX_SIGNATURE_BLOCKED
archive=limine-editor-1.0-1-any.pkg.tar.zst
mkpkg candidate limine-editor 1.0-1 changed
reject
cp "old/$archive" candidate/
echo COLLISION_BLOCKED
mv "old/$archive.sig" signature
reject
cp signature "old/$archive.sig"
printf 'garbage' > "old/$archive.sig"
reject
mv signature "old/$archive.sig"
echo BAD_SIGNATURE_BLOCKED
rm "candidate/$archive"
mkpkg candidate limine-editor 1.0-0 downgrade
reject
rm candidate/limine-editor-1.0-0-any.pkg.tar.zst
echo DOWNGRADE_BLOCKED
mkpkg candidate limine-editor 1.0-1.516794617740001 changed
run_gate
before=$(sha256sum old/ayusos-apps-1.0-1-any.pkg.tar.zst.sig)
bash policy/sign-protected.sh candidate old public.asc
[[ "$before" == "$(sha256sum old/ayusos-apps-1.0-1-any.pkg.tar.zst.sig)" ]]
gpg --batch --verify old/limine-editor-1.0-1.516794617740001-any.pkg.tar.zst.sig old/limine-editor-1.0-1.516794617740001-any.pkg.tar.zst
run_gate
echo REAL_SIGN_AND_IMMUTABILITY_PASS

# A narrow and one-way transition to exactly six known packages.
mkpkg candidate unexpected 1.0-1 rogue
reject
rm candidate/unexpected-1.0-1-any.pkg.tar.zst
mkpkg candidate ayusos-icons 0.1.0-1 teal
reject
rm candidate/ayusos-branding-1.0-1-any.pkg.tar.zst
mkpkg candidate ayusos-branding 1.1-1 new 'ayusos-icons>=0.1.0'
run_gate
sha256sum old/ayusos-apps-*.pkg.tar.zst{,.sig} old/ayusos-control-center-*.pkg.tar.zst{,.sig} old/limine-editor-*.pkg.tar.zst{,.sig} old/limine-snapper-sync-*.pkg.tar.zst{,.sig} > preserved
bash policy/sign-protected.sh candidate old public.asc
sha256sum -c preserved
run_gate
gpg --batch --verify old/ayusos-icons-0.1.0-1-any.pkg.tar.zst.sig old/ayusos-icons-0.1.0-1-any.pkg.tar.zst
rm candidate/ayusos-icons-0.1.0-1-any.pkg.tar.zst
reject
mkpkg candidate ayusos-icons 0.1.0-0 downgrade
reject
rm candidate/ayusos-icons-0.1.0-0-any.pkg.tar.zst
mkpkg candidate ayusos-icons 0.1.0-1 changed
reject
cp old/ayusos-icons-0.1.0-1-any.pkg.tar.zst candidate/
run_gate
echo SIX_PACKAGE_TRANSITION_AND_IMMUTABILITY_PASS
