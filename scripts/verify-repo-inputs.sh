#!/usr/bin/env bash
# Read-only gate. Check the trusted prior index and historical filename collisions
# before accessing the publication key or modifying the destination.
set -euo pipefail
candidate=${1:?}
published=${2:?}
key=${3:?}
fingerprint=${4:?}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export GNUPGHOME="$tmp"
chmod 700 "$tmp"
gpg --batch --import "$key" >/dev/null 2>&1
verify() {
    local file=$1 status
    [[ -f $file && ! -L $file && -f $file.sig && ! -L $file.sig ]]
    status=$(gpg --batch --status-fd 1 --verify "$file.sig" "$file" 2>/dev/null) || return 1
    grep -Eq "^\\[GNUPG:\\] VALIDSIG .* $fingerprint$" <<<"$status"
}
die() { printf 'Publication guard: %s\n' "$*" >&2; exit 1; }
declare -A previous_version previous_filename previous_digest
if [[ -d $published ]]; then
    # This project has an existing signed index. A missing index is not
    # permission to bootstrap a fresh repository.
    verify "$published/ayusos.db" || die 'previous index missing or invalid'
    verify "$published/ayusos.files" || die 'previous files index missing or invalid'
    python3 - "$published/ayusos.db" > "$tmp/prior.tsv" <<'PY'
import re,sys,tarfile
with tarfile.open(sys.argv[1],'r:*') as archive:
    seen=set()
    for member in archive:
        if not member.name.endswith('/desc'): continue
        fields={}
        for entry in archive.extractfile(member).read().decode().strip().split('\n\n'):
            lines=entry.splitlines()
            fields[lines[0].strip('%')]='\n'.join(lines[1:])
        name,version,filename,digest=(fields[x] for x in ('NAME','VERSION','FILENAME','SHA256SUM'))
        if not re.fullmatch(r'[A-Za-z0-9._+\-]+\.pkg\.tar\.zst', filename): raise ValueError(filename)
        if not re.fullmatch(r'[0-9a-f]{64}', digest): raise ValueError(digest)
        if not re.fullmatch(r'[a-z0-9-]+',name) or '\t' in version or '\n' in version or name in seen: raise ValueError(name)
        seen.add(name)
        print(name,version,filename,digest,sep='\t')
    core={'ayusos-apps','ayusos-branding','limine-editor','limine-snapper-sync','ayusos-control-center'}
    assert seen in (core,core|{'ayusos-icons'}),seen
PY
    while IFS=$'\t' read -r name version filename digest; do
        previous_version[$name]=$version
        previous_filename[$name]=$filename
        previous_digest[$name]=$digest
        verify "$published/$filename" || die "previous package $filename signature missing/invalid"
        [[ $(sha256sum "$published/$filename" | cut -d' ' -f1) == "$digest" ]] || die "previous package $filename differs from signed index"
    done < "$tmp/prior.tsv"
else
    die 'existing signed repository is mandatory; bootstrap requires a separate reviewed workflow'
fi
shopt -s nullglob
expected=(ayusos-apps ayusos-branding limine-editor limine-snapper-sync ayusos-control-center)
icons=("$candidate"/ayusos-icons-*.pkg.tar.zst)
if [[ -v previous_version[ayusos-icons] || ${#icons[@]} -gt 0 ]]; then
    expected+=(ayusos-icons)
fi
archives=("$candidate"/*.pkg.tar.zst)
[[ ${#archives[@]} == ${#expected[@]} ]] || die 'unexpected/missing candidate archive'
for name in "${expected[@]}"; do
    matches=("$candidate/$name-"*.pkg.tar.zst)
    [[ ${#matches[@]} == 1 && -f ${matches[0]} && ! -L ${matches[0]} ]] || die "expected one candidate $name"
    archive=${matches[0]}
    read -r pkg version <<<"$(pacman -Qp "$archive")"
    [[ $pkg == "$name" && -n $version ]] || die "unexpected candidate metadata: $archive"
    if [[ -v previous_version[$name] ]]; then
        [[ $(vercmp "$version" "${previous_version[$name]}") -ge 0 ]] || die "downgrade: $name $version"
    else
        [[ $name == ayusos-icons ]] || die "unexpected new package: $name"
    fi
    filename=${archive##*/}
    arch=$(bsdtar -xOf "$archive" .PKGINFO | sed -n 's/^arch = //p')
    [[ $arch == any || $arch == x86_64 ]] || die "unexpected candidate arch: $arch"
    [[ $filename == "$name-${version#*:}-$arch.pkg.tar.zst" ]] || die "candidate filename does not match package metadata"
    if [[ -v previous_version[$name] && $(vercmp "$version" "${previous_version[$name]}") == 0 ]]; then
        [[ $filename == "${previous_filename[$name]}" ]] || die "changed filename at same version: $name"
    fi
    if [[ -e "$published/$filename" || -L "$published/$filename" || -e "$published/$filename.sig" || -L "$published/$filename.sig" ]]; then
        verify "$published/$filename" || die "existing archive signature missing or invalid: $filename"
        cmp -s "$archive" "$published/$filename" || die "refusing to overwrite published version: $filename"
    fi
    if [[ $name == ayusos-branding ]]; then
        icon_dep=$(bsdtar -xOf "$archive" .PKGINFO | grep -Ec '^depend = ayusos-icons([<>=].*)?$' || true)
        if [[ ${#expected[@]} == 6 ]]; then
            [[ $icon_dep == 1 ]] || die 'branding must depend on ayusos-icons'
        else
            [[ $icon_dep == 0 ]] || die 'branding depends on missing icon package'
        fi
    fi
done
printf 'PUBLICATION_IMMUTABILITY_GATE_PASS\n'
