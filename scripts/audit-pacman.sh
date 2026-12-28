#!/usr/bin/env bash
# Read-only audit against the exact endpoints used by installed systems.
set -euo pipefail
src=$(realpath "${1:?source checkout}")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
export GNUPGHOME=$tmp
key=$src/branding/packages/ayusos.asc
fp=$(gpg --batch --show-keys --with-colons "$key" | awk -F: '$1=="pub"{nextkey=1} $1=="fpr" && nextkey {print $10; nextkey=0}')
test "$fp" = 6CE1E4751A400903E43BE89C57F5D9D9BB75A13D
gpg --dearmor < "$key" > key.gpg
base=https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Rolling/pacman-repo/x86_64
download() {
    local file=$1
    for part in "$file" "$file.sig"; do
        curl --proto '=https' --proto-redir '=https' -fsSL --retry 3 "$base/$part" -o "$part"
    done
    gpgv --keyring "$tmp/key.gpg" "$file.sig" "$file"
}
download ayusos.db
packages=(ayusos-branding ayusos-apps limine-editor limine-snapper-sync ayusos-control-center)
if bsdtar -xOf ayusos.db 'ayusos-icons-*/desc' > /dev/null 2>&1; then
    packages+=(ayusos-icons)
fi
if [[ -f "$src/branding/icon-theme/PKGBUILD" ]]; then
    [[ ${#packages[@]} == 6 ]]
fi
for name in "${packages[@]}"; do
    bsdtar -xOf ayusos.db "$name-*/desc" > desc
    field() { awk -v key="%$1%" '$0==key {getline; print}' desc; }
    test "$(field NAME)" = "$name"
    file=$(field FILENAME)
    [[ $file =~ ^[a-zA-Z0-9._+-]+\.pkg\.tar\.zst$ ]]
    download "$file"
    echo "$(field SHA256SUM)  $file" | sha256sum --strict -c
    bsdtar -xOf "$file" .PKGINFO > info
    grep -Fxq "pkgname = $name" info
    grep -Fxq "pkgver = $(field VERSION)" info
    bsdtar tf "$file" > files
    case $name in
        ayusos-apps)
            grep -Fxq 'depend = ayusos-branding' info
            grep -Fxq "depend = ayusos-control-center" info
            grep -Fxq usr/bin/cachyos-hello files ;;
        ayusos-branding)
            if [[ ${#packages[@]} == 6 ]]; then grep -Eq '^depend = ayusos-icons([<>=].*)?            if [[ ${CHECK_UPGRADE:-0} == 1 ]]; then
                grep -Fxq usr/lib/ayusos/audit-branding files
                bsdtar -xOf "$file" usr/lib/ayusos/audit-branding | cmp - "$src/branding/packages/audit-branding"
                bsdtar -xOf "$file" usr/share/libalpm/hooks/zzz-ayusos-audit.hook | cmp - "$src/branding/packages/zzz-ayusos-audit.hook"
                grep -Fxq usr/share/libalpm/hooks/zzz-ayusos-audit.hook files
                docker run --rm -v "$src:/source:ro" -v "$tmp/$file:/candidate.pkg.tar.zst:ro" \
                    archlinux:base-devel bash /source/tests/upgrade.sh /candidate.pkg.tar.zst
            fi
            grep -Fxq usr/share/libalpm/hooks/zz-ayusos-profile.hook files
            grep -Fxq usr/lib/ayusos/protect-profile files
            grep -Fxq usr/share/ayusos-profile/etc/skel/.config/ghostty/config.ghostty files
            bsdtar xf "$file" usr/share/ayusos-profile/usr/local/share/wallpapers
            for pair in "$src"/branding/wallpapers/*/; do
                id=$(basename "$pair")
                dir=usr/share/ayusos-profile/usr/local/share/wallpapers/org.ayusos.wallpaper.$id
                test -s "$dir/metadata.json"
                for variant in claro:images oscuro:images_dark; do
                    original="$pair/${variant%:*}.jpg"
                    image="$dir/contents/${variant#*:}/2560x1440.jpg"
                    test "$(identify -format "%wx%h" "$image")" = 2560x1440
                    if [[ $(identify -format "%wx%h" "$original") == 2560x1440 ]]; then cmp "$original" "$image"; fi
                done
            done ;;
        ayusos-control-center)
            grep -Fxq usr/bin/ayusos-control-center files
            grep -Fxq usr/share/applications/org.ayusos.controlcenter.desktop files ;;
        ayusos-icons)
            grep -Fxq usr/share/icons/AyusOS-Icons/index.theme files
            grep -Fxq usr/share/icons/AyusOS-Icons-Light/index.theme files
            grep -Fxq usr/share/icons/AyusOS-Icons/scalable/apps/firefox.svg files ;;
        limine-editor) grep -Fq 'limine-editor.desktop' files ;;
    esac
done
 info; fi
            if [[ ${CHECK_UPGRADE:-0} == 1 ]]; then
                grep -Fxq usr/lib/ayusos/audit-branding files
                bsdtar -xOf "$file" usr/lib/ayusos/audit-branding | cmp - "$src/branding/packages/audit-branding"
                bsdtar -xOf "$file" usr/share/libalpm/hooks/zzz-ayusos-audit.hook | cmp - "$src/branding/packages/zzz-ayusos-audit.hook"
                grep -Fxq usr/share/libalpm/hooks/zzz-ayusos-audit.hook files
                docker run --rm -v "$src:/source:ro" -v "$tmp/$file:/candidate.pkg.tar.zst:ro" \
                    archlinux:base-devel bash /source/tests/upgrade.sh /candidate.pkg.tar.zst
            fi
            grep -Fxq usr/share/libalpm/hooks/zz-ayusos-profile.hook files
            grep -Fxq usr/lib/ayusos/protect-profile files
            grep -Fxq usr/share/ayusos-profile/etc/skel/.config/ghostty/config.ghostty files
            bsdtar xf "$file" usr/share/ayusos-profile/usr/local/share/wallpapers
            for pair in "$src"/branding/wallpapers/*/; do
                id=$(basename "$pair")
                dir=usr/share/ayusos-profile/usr/local/share/wallpapers/org.ayusos.wallpaper.$id
                test -s "$dir/metadata.json"
                for variant in claro:images oscuro:images_dark; do
                    original="$pair/${variant%:*}.jpg"
                    image="$dir/contents/${variant#*:}/2560x1440.jpg"
                    test "$(identify -format "%wx%h" "$image")" = 2560x1440
                    if [[ $(identify -format "%wx%h" "$original") == 2560x1440 ]]; then cmp "$original" "$image"; fi
                done
            done ;;
        ayusos-control-center)
            grep -Fxq usr/bin/ayusos-control-center files
            grep -Fxq usr/share/applications/org.ayusos.controlcenter.desktop files ;;
        limine-editor) grep -Fq 'limine-editor.desktop' files ;;
    esac
done
