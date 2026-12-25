#!/usr/bin/env bash
# Retrieve the exact historical signed artifacts used by tests/upgrade.sh.
set -euo pipefail
out=$(realpath -m "${1:?Indica caché de pruebas}")
key=${2:?Indica clave pública}
repo=https://github.com/julioayusoalende-hue/AyusOS-Rolling.git
raw=https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Rolling
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export GNUPGHOME="$tmp/gnupg"
install -d -m700 "$GNUPGHOME"
gpg --batch --import "$key" >/dev/null 2>&1
git init -q "$tmp/git"
git -C "$tmp/git" remote add origin "$repo"
git -C "$tmp/git" config remote.origin.promisor true
git -C "$tmp/git" config remote.origin.partialclonefilter blob:none
install -d "$out"
fetch_fixture() {
    local rev=$1 name=$2 path
    path="$tmp/$name"
    if ! curl --proto '=https' --proto-redir '=https' --connect-timeout 15 --max-time 120 \
        --retry 4 --retry-max-time 180 -fsSL "$raw/$rev/x86_64/$name" -o "$path"; then
        rm -f -- "$path"
        printf 'Raw no disponible; recuperando el mismo objeto del commit %s\n' "$rev" >&2
        timeout 180 git -C "$tmp/git" fetch --quiet --depth 1 --filter=blob:none origin "$rev"
        [[ $(git -C "$tmp/git" rev-parse FETCH_HEAD) == "$rev" ]]
        timeout 180 git -C "$tmp/git" show "$rev:x86_64/$name" > "$path"
    fi
    [[ -s $path ]]
}
for version in 2026.12.15.41 2026.12.18.57 2026.12.21.71 2026.12.21.72; do
    case $version in
        *.71) rev=ae5b1653b9a2dcbb354f26953382ecb228088209 ;;
        *.72) rev=6039791e7f69d5836ad4926701c6dd3dae02e122 ;;
        *) rev=2c10b1f46b4f3316599e1e8ee6c6bbe6f522cfde ;;
    esac
    name=ayusos-branding-$version-1-x86_64.pkg.tar.zst
    fetch_fixture "$rev" "$name"
    fetch_fixture "$rev" "$name.sig"
    status=$(gpg --batch --status-fd 1 --verify "$tmp/$name.sig" "$tmp/$name" 2>/dev/null)
    grep -Eq '^\[GNUPG:\] VALIDSIG .* 6CE1E4751A400903E43BE89C57F5D9D9BB75A13D$' <<<"$status"
    install -m644 "$tmp/$name" "$tmp/$name.sig" "$out/"
    printf 'Historical fixture authenticated: %s\n' "$version"
done
