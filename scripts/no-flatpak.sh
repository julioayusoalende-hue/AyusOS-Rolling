#!/bin/bash
set -euo pipefail
test -f /.dockerenv
sed -i '/^\[options\]/a DisableSandboxNetwork' /etc/pacman.conf
pacman -Syu --noconfirm --needed xorg-server-xvfb xorg-xauth xdotool ttf-dejavu qt6-svg qt6-declarative python
cd /tmp
mkdir files
cp /payload/*.pkg.tar.zst /payload/input.lock files/
cd files
sha256sum -c /manifest
gpg --batch --pinentry-mode loopback --passphrase '' --quick-gen-key 'Lab <lab@example.invalid>' ed25519 sign 1d
key=$(gpg --batch --with-colons --list-secret-keys lab@example.invalid | awk -F: '$1=="fpr"&&!n++{print $10}')
gpg --export "$key" >pub
pacman-key --add pub
pacman-key --lsign-key "$key"
for f in *.pkg.tar.zst; do gpg --batch -u "$key" --detach-sign "$f"; done
repo-add -s -k "$key" five.db.tar.gz *.pkg.tar.zst
printf '\n[five]\nSigLevel = PackageRequired DatabaseRequired TrustedOnly\nServer = file:///tmp/files\n' >> /etc/pacman.conf
pacman -Syu --noconfirm five/ayusos-apps
test ! -e /usr/bin/flatpak
pacman -Q ayusos-apps
useradd -m tester
cd /home/tester
runuser -u tester -- python3 -I - <<'PY'
import runpy
result=runpy.run_path('/usr/lib/ayusos/software-preflight.py')['flatpak_plan']()
print(result)
assert result['state']=='not_installed' and result['operations']==0
PY
runuser -u tester -- xvfb-run -a dbus-run-session -- bash -ec '
export QT_QUICK_BACKEND=software
cachyos-pi --updates >client.log 2>&1 &
pid=$!
trap "tail -25 client.log" EXIT
for i in {1..35}; do
 if xdotool search --onlyvisible --all --pid "$pid" --name "^AyusOS Software$" getwindowname | grep -i AyusOS; then sleep 4; kill -0 "$pid"; echo NO_FLATPAK_GUI_PASS; exit 0; fi
 sleep 1
done
exit 1'
