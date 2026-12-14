#!/usr/bin/env bash
# AyusOS Rolling 1.5: recuperación para instalaciones sin el repositorio.
set -euo pipefail
export LC_ALL=C
if ! grep -Fxq 'PRETTY_NAME="AyusOS Rolling Release"' /etc/os-release || [[ -d /run/archiso ]]; then
    echo 'Ejecuta esta herramienta en AyusOS Rolling instalado, fuera de la sesión Live.' >&2
    exit 1
fi
if ((EUID != 0)); then exec sudo bash "$0"; fi
umask 077
dir=$(mktemp -d)
trap 'rm -rf -- "$dir"' EXIT
cd "$dir"
if ! pacman-conf --repo-list | grep -Fxq ayusos; then
    src=https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/ddc0a359242f8abd284738250bde9778515f47ca/branding/packages
    for file in enable-repository.sh ayusos.asc ayusos.conf; do
        curl --proto '=https' --proto-redir '=https' -fsSL --retry 3 "$src/$file" -o "$file"
    done
    sha256sum --strict -c - <<'SUM'
b4fb86fecebd399d788fc4d9801bb896639cb75fbd5546305e657d6865401201  enable-repository.sh
5b78e8393133da18eb20f007c6b2c56570fb152f520da3be9e94c4bad333fb47  ayusos.asc
1cbc930e5796b9467590c5035efffd6b932023be6222608236fde61865cfc082  ayusos.conf
SUM
    for file in ayusos.db ayusos.db.sig; do
        curl -fsSL --retry 3 "https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Rolling/pacman-repo/x86_64/$file" -o "$file"
    done
    gpg --batch --dearmor <ayusos.asc >trusted.gpg
    gpgv --keyring "$dir/trusted.gpg" ayusos.db.sig ayusos.db
    backup=$(mktemp /etc/pacman.conf.ayusos.XXXXXX)
    cp -p /etc/pacman.conf "$backup"
    echo "Copia de la configuración: $backup"
    umask 022
    if ! bash ./enable-repository.sh || ! pacman-conf --repo ayusos Server; then
        cp -p "$backup" /etc/pacman.conf
        exit 1
    fi
fi
umask 022
pacman -Syu --needed ayusos-apps ayusos-branding limine-editor
pacman -Q ayusos-apps ayusos-branding limine-editor
echo 'Actualización terminada. Los ajustes de usuario se comprobarán en el siguiente inicio de sesión.'
