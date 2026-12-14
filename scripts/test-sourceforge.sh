#!/bin/bash
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export tmp PATH="$tmp:$PATH"
head -c 1024 /dev/zero > "$tmp/reference.iso"
(cd "$tmp"; sha256sum reference.iso > sum)
cat > "$tmp/curl" <<'STUB'
#!/bin/bash
set -eu
case "$*" in
    *iso.sha256*) cp "$tmp/sum" "${!#}";;
    *) cp "$tmp/reference.iso" "${!#}"
       if [[ ${BROKEN:-0} == 1 ]]; then printf X | dd of="${!#}" bs=1 seek=990 conv=notrunc status=none; fi;;
esac
STUB
chmod +x "$tmp/curl"
args=(verify v1.5 reference.iso https://example.org/reference.iso 1024 "$tmp/check")
bash sourceforge.sh "${args[@]}"
if BROKEN=1 bash sourceforge.sh "${args[@]}"; then exit 1; fi
echo 'Correcto: se rechazó una ISO del mismo tamaño con un byte distinto.'
cat > "$tmp/curl" <<'STUB'
#!/bin/bash
cat "$tmp/releases"
STUB
cat > "$tmp/releases" <<'JSON'
[{"tag_name":"v1.5","id":9,"draft":false,"prerelease":false,"assets":[
{"state":"uploaded","size":1024,"name":"ayusos-rolling-1.5-x86_64.iso","id":10},
{"state":"uploaded","size":96,"name":"ayusos-rolling-1.5-x86_64.iso.sha256","id":11}]}]
JSON
item=$(bash sourceforge.sh list | jq -e '.include[0]')
jq --argjson row "$item" '.[0].body = ("[ISO](" + $row.url + ")\\n" + $row.marker)' "$tmp/releases" > "$tmp/linked"
cp "$tmp/linked" "$tmp/releases"
bash sourceforge.sh list | jq -e '.include == []'
jq '.[0].assets[0].id = 12' "$tmp/linked" > "$tmp/releases"
bash sourceforge.sh list | jq -e '.include[0].tag == "v1.5"'
jq '.[0].prerelease = true | .[0].body = ""' "$tmp/linked" > "$tmp/releases"
bash sourceforge.sh list | jq -e '.include == []'
