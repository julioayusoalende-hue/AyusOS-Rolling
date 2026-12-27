#!/bin/bash
# Disposable guest only. Sign two versions with a fresh, guest-only key.
set -Eeuox pipefail
lab_pacman(){
    local attempt
    for attempt in 1 2 3; do
        if pacman "$@" 2>&1 | tee /tmp/lab-pacman.log; then return 0; fi
        if [[ $attempt == 3 ]] || ! grep -Eq 'failed retrieving file.*(503|502|504|timed out|Could not resolve)' /tmp/lab-pacman.log; then return 1; fi
        sleep $((attempt * 8))
    done
    return 1
}
grep -q 'labfs=' /proc/cmdline
systemd-detect-virt --vm
test "$(cat /etc/hostname)" = ayus-lab
mkdir -p /probe
tar -C /probe -xf /dev/vdb
cd /probe
install -d -o tester -g tester /home/tester/probe
if [[ ! -f /root/migration ]]; then
gpg --batch --pinentry-mode loopback --passphrase '' --quick-gen-key 'Guest test <test@example.invalid>' ed25519 sign 1d
key=$(gpg --batch --with-colons --list-keys test@example.invalid | awk -F: '$1=="fpr"&&!n++{print $10}')
gpg --export "$key" >public.gpg
pacman-key --add public.gpg
pacman-key --lsign-key "$key"
sha256sum -c SHA256SUMS
for pkg in *.zst; do gpg --batch --detach-sign "$pkg"; done
repo-add -s -k "$key" migration.db.tar.gz *.zst
runuser -u tester -- bash -ec 'cd "$HOME"; mkdir -p .config/arch-update Documents .local/state/arch-update; printf "%s\n" NoAUR NoNotification "UpdateCheckTimeout = 120" > .config/arch-update/arch-update.conf; echo saved > Documents/user-file; echo before > .local/state/arch-update/historial; sha256sum Documents/user-file .config/arch-update/arch-update.conf .local/state/arch-update/historial > original'
pacman -Q ayusos-apps ayusos-control-center ayusos-branding limine-editor limine-snapper-sync > /root/stable
test "$(grep -c '517604663610001$' /root/stable)" = 5
sha256sum /usr/lib/arch-update/arch-update-tray /usr/bin/cachyos-pi > /root/previous-software
test -f /etc/snapper/configs/root || snapper -c root create-config /
snapper create --print-number --description stable > /boot/stable-id
sed -i '/^Include = \/etc\/pacman.d\/ayusos.conf$/i[migration]\nSigLevel = PackageRequired DatabaseRequired TrustedOnly\nServer = file:///probe' /etc/pacman.conf
exit 0
fi
test ! -e /run/ayusos-software-migrated
key=$(gpg --batch --with-colons --list-keys test@example.invalid | awk -F: '$1=="fpr"&&!n++{print $10}')
mkdir /etc/systemd/system/cups.service.d
cat >/etc/systemd/system/cups.service.d/lab.conf <<'OVERRIDE'
[Service]
ExecStart=
ExecStart=/usr/bin/lab-cupsd -l
OVERRIDE
systemctl daemon-reload
cat >>/etc/pacman.conf <<'CONF'

[probe]
SigLevel = PackageRequired DatabaseRequired TrustedOnly
Server = file:///probe
CONF
# New Arch CUPS ships cupsd non-readable by ordinary users. Copy the
# already installed binary as root into this disposable test build directory,
# not changing the original service executable or its permissions.
install -m755 -o tester -g tester /usr/bin/cupsd /home/tester/probe/lab-cupsd-source
for version in 1 2; do
    cat >/home/tester/probe/PKGBUILD <<PKG
pkgname=ayusos-software-probe
pkgver=$version
pkgrel=1
arch=(any)
license=(MIT)
package() {
    install -Dm755 "\$startdir/lab-cupsd-source" "\$pkgdir/usr/bin/lab-cupsd"
    echo '$version' >>"\$pkgdir/usr/bin/lab-cupsd"
    install -d "\$pkgdir/opt/ayusos-test"
    echo '$version' >"\$pkgdir/opt/ayusos-test/value"
}
PKG
    (cd /home/tester/probe; runuser -u tester -- env HOME=/home/tester makepkg --cleanbuild --noconfirm)
    archive=ayusos-software-probe-$version-1-any.pkg.tar.zst
    cp /home/tester/probe/"$archive" .
    gpg --batch --detach-sign "$archive"
    repo-add -s -k "$key" probe.db.tar.gz "$archive"
    if [[ $version == 1 ]]; then lab_pacman -Syu --noconfirm ayusos-software-probe; fi
done
test "$(cat /opt/ayusos-test/value)" = 1
runuser -u tester -- /usr/bin/ayusos-software-plan >/tmp/proposal
token=$(python - <<'PY'
import json
r=json.load(open('/tmp/proposal'))
assert r["state"]=="ready" and [x[0] for x in r["plan"][3]]==["ayusos-software-probe"], r.get('reason')
print(r["id"])
PY
)
echo 'REAL_SIGNED_PROBE_PREVIEW'
touch /run/reboot-required
