#!/usr/bin/env bash
set -euo pipefail

github_repo=julioayusoalende-hue/AyusOS-Rolling
sourceforge=https://downloads.sourceforge.net/project/ayusos-linux/rolling

# Emit a matrix of unlinked public releases with complete ISO assets.
list_releases() {
    local requested=${1:-} page=1 response
    while :; do
        response=$(curl -fsSL --retry 3 "https://api.github.com/repos/$github_repo/releases?per_page=100&page=$page")
        jq -c --arg requested "$requested" --arg mirror "$sourceforge" '
          .[] | select(.draft == false) | . as $release
          | .tag_name as $tag
          | select($tag | test("^v[0-9]+\\.[0-9]+(\\.[0-9]+)?(-[0-9A-Za-z]+([.-][0-9A-Za-z]+)*)?$"))
          | select($requested == "" or $requested == $tag)
          | ($tag | ltrimstr("v")) as $version
          | "ayusos-rolling-\($version)-x86_64.iso" as $iso
          | "\($mirror)/\($version)/\($iso)" as $url
          | select($requested != "" or (($release.body // "") | contains("](\($url))") | not))
          | ([$release.assets[] | select(.state == "uploaded") | {key: .name, value: .size}] | from_entries) as $assets
          | select($assets[$iso + ".sha256"] > 0)
          | if $assets[$iso] > 0 then {size: $assets[$iso], split: false}
            elif $assets[$iso + ".part-01"] > 0 and $assets[$iso + ".part-02"] > 0
            then {size: ($assets[$iso + ".part-01"] + $assets[$iso + ".part-02"]), split: true}
            else empty end
          | . + {tag: $tag, iso: $iso, url: $url, id: $release.id}
        ' <<< "$response"
        if [[ $(jq length <<< "$response") -lt 100 ]]; then break; fi
        ((page+=1))
    done
}

verify_mirror() {
    local tag=$1 iso=$2 url=$3 size=$4 directory=$5 hash filename
    mkdir -p "$directory"
    curl -fsSL --max-time 20 --max-filesize 512 \
        "https://github.com/$github_repo/releases/download/$tag/$iso.sha256" -o "$directory/github.sha256" &&
    read -r hash filename < "$directory/github.sha256" &&
    [[ "$hash" =~ ^[0-9a-f]{64}$ && "$filename" == "$iso" && "$size" =~ ^[0-9]+$ ]] &&
    curl -fsSL --max-time 20 --max-filesize 512 "$url.sha256" -o "$directory/sourceforge.sha256" &&
    cmp -s "$directory/github.sha256" "$directory/sourceforge.sha256" &&
    curl -fsSL --max-time 20 --max-filesize 64 --range 0-63 \
        -D "$directory/headers" "$url" -o "$directory/first-bytes" &&
    [[ $(stat -c %s "$directory/first-bytes") == 64 ]] &&
    tr -d '\r' < "$directory/headers" | grep -Fxi "content-range: bytes 0-63/$size" >/dev/null
}

case ${1:-} in
    list) list_releases "${2:-}" | jq -sc '{include: .}';;
    verify) shift; verify_mirror "$@";;
    *) printf 'Uso: %s list [etiqueta] | verify etiqueta iso url tamaño directorio\n' "$0" >&2; exit 2;;
esac
