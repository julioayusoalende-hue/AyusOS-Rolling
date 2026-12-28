#!/usr/bin/env bash
set -euo pipefail

packages=$(realpath "${1:?Indica los paquetes verificados}")
destination=$(realpath -m "${2:?Indica el directorio de publicación}")
public_key=${3:?Indica la clave pública de AyusOS}
fingerprint=6CE1E4751A400903E43BE89C57F5D9D9BB75A13D
# Separate public-only validation of the previously published repository.
# The production fingerprint is pinned and cannot be supplied by a caller.
validator=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/verify-repo-inputs.sh
env -u AYUSOS_SIGNING_SUBKEY -u AYUSOS_SIGNING_PASSPHRASE bash "$validator" "$packages" "$destination" "$public_key" "$fingerprint"
export GNUPGHOME
GNUPGHOME=$(mktemp -d)
trap 'gpgconf --kill gpg-agent >/dev/null 2>&1 || true; rm -rf -- "$GNUPGHOME"' EXIT
chmod 700 "$GNUPGHOME"

printf '%s\n' "${AYUSOS_SIGNING_SUBKEY:?Falta la subclave de publicación}" | gpg --batch --import
unset AYUSOS_SIGNING_SUBKEY
install -d "$destination"
install -m644 "$public_key" "$destination/ayusos.asc"
candidate=$(mktemp -d "$GNUPGHOME/repo.XXXXXX")

sign() {
    local file=$1 signature=$2
    gpg --batch --no-tty --pinentry-mode loopback --passphrase-fd 3 \
        --local-user "$fingerprint" --output "$signature" --detach-sign "$file" \
        3<<< "${AYUSOS_SIGNING_PASSPHRASE:?Falta la contraseña de firma}"
    gpg --batch --verify "$signature" "$file"
}

shopt -s nullglob
expected=(ayusos-apps ayusos-branding limine-editor limine-snapper-sync ayusos-control-center)
icons=("$packages"/ayusos-icons-*.pkg.tar.zst)
if [[ ${#icons[@]} -gt 0 ]]; then expected+=(ayusos-icons); fi
for name in "${expected[@]}"; do
    matches=("$packages/$name-"*.pkg.tar.zst)
    [[ ${#matches[@]} == 1 && -f "${matches[0]}" ]]
    archive="$candidate/${matches[0]##*/}"
    install -m644 "${matches[0]}" "$archive"
    if [[ -f "$destination/${archive##*/}" ]]; then
        # Already authenticated by the preflight; keep exact signature bytes too.
        install -m644 "$destination/${archive##*/}.sig" "$archive.sig"
    else
        sign "$archive" "$archive.sig"
    fi
done

repo-add "$candidate/ayusos.db.tar.gz" "$candidate/"*.pkg.tar.zst
for database in ayusos.db ayusos.files; do
    cp -L "$candidate/$database" "$destination/$database"
    rm -f -- "$destination/$database.sig"
    sign "$destination/$database" "$destination/$database.sig"
done
install -m644 -t "$destination" "$candidate/"*.pkg.tar.zst{,.sig}
