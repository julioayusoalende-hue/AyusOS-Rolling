#!/bin/bash
# This test is exclusively for disposable GitHub runners.
set -euo pipefail
export LC_ALL=C
test ! -e /etc/snapper/configs/ayusostest
tmp=$(mktemp -d)
vol=$tmp/volume
cleanup() {
    if mountpoint -q "$vol"; then
        snapper --no-dbus -c ayusostest delete-config || true
        umount "$vol" || return 1
    fi
    rm -rf -- "$tmp"
}
trap cleanup EXIT
mkdir "$vol"
truncate -s 1G "$tmp/test.img"
mkfs.btrfs -q "$tmp/test.img"
mount -o loop "$tmp/test.img" "$vol"
test "$(findmnt -no FSTYPE --target "$vol")" = btrfs
snapper --no-dbus -c ayusostest create-config "$vol"
snap=(snapper --no-dbus -c ayusostest)
mkdir "$vol/etc"
echo original > "$vol/etc/modificado"
echo recuperado > "$vol/etc/borrado"
chmod 640 "$vol/etc/modificado"
cp -a "$vol/etc" "$tmp/expected"
# Use the actual AyusOS snapshot command, redirecting only the profile.
sed -n '/^snapper --no-dbus -c root create /,$p' source/branding/packages/prepare-snapper | sed 's/-c root /-c ayusostest /' > "$tmp/create"
number=$(bash "$tmp/create")
[[ $number =~ ^[1-9][0-9]*$ ]]
btrfs property get "$vol/.snapshots/$number/snapshot" ro | grep -Fx ro=true
echo modificado > "$vol/etc/modificado"
chmod 600 "$vol/etc/modificado"
unlink "$vol/etc/borrado"
echo extra > "$vol/etc/nuevo"
"${snap[@]}" status "$number..0"
"${snap[@]}" undochange "$number..0"
diff -r "$tmp/expected" "$vol/etc"
test "$(stat -c %a "$vol/etc/modificado")" = 640
echo 'Restauración verificada con Snapper en Btrfs'
