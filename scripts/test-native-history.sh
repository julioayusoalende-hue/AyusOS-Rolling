#!/usr/bin/env bash
# Read only. Run on a local copy of the exact already signed x86_64 directory.
set -euo pipefail
guard=$(realpath "$(dirname "$0")/verify-repo-inputs.sh")
repo=$(realpath "${1:?}")
key=$(realpath "${2:?}")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
mkdir previous next
cp "$repo"/ayusos.{db,files}{,.sig} previous/
for f in $(bsdtar -xOf previous/ayusos.db '*/desc' | awk '/^%FILENAME%$/{getline;print}'); do
    [[ $f =~ ^[A-Za-z0-9._+-]+\.pkg\.tar\.zst$ ]]
    cp "$repo/$f" "$repo/$f.sig" previous/
    cp "$repo/$f" next/
done
gate() { bash "$guard" next previous "$key" 6CE1E4751A400903E43BE89C57F5D9D9BB75A13D; }
deny() {
    if gate >out 2>&1; then exit 1; fi
    grep -F "$1" out
}
gate
for archive in previous/ayusos-apps-*.pkg.tar.zst; do zstd -dc "$archive" | zstd -1 > "next/${archive##*/}"; done
deny 'refusing to overwrite'
cp previous/ayusos-apps-*.pkg.tar.zst next/
mv previous/ayusos.db previous/original
ln -s original previous/ayusos.db
deny 'previous index missing or invalid'
mv -Tf previous/original previous/ayusos.db
printf x >>previous/ayusos.files
deny 'previous files index missing or invalid'
cp "$repo/ayusos.files" previous/
printf x >>previous/ayusos-apps-*.pkg.tar.zst
deny 'signature missing/invalid'
