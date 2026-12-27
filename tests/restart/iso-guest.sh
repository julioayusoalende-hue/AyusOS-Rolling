#!/bin/bash
set -Eeuo pipefail
trap 'echo "GUEST_ERROR $LINENO"; tail -10 /run/input-log || :; journalctl -b -u polkit --no-pager | tail -15; tail -3 /home/tester/.local/state/arch-update/historial; tail -60 /run/desktop/output || true; journalctl -b -u getty@tty1 --no-pager | tail -25' ERR
test "$(cat /etc/hostname)" = ayus-lab
grep -q labfs=btrfs /proc/cmdline
test -d /sys/firmware/efi
echo "BOOT_ID $(cat /proc/sys/kernel/random/boot_id)"
user() { runuser -u tester -- env HOME=/home/tester "$@"; }
if test -f /boot/restored; then
    test ! -f /root/migration
    test ! -e /opt/ayusos-test/value
    sha256sum -c /root/previous-software
    pacman -Q ayusos-apps ayusos-control-center ayusos-branding limine-editor limine-snapper-sync | diff - /root/stable
    pacman -Dk
    user bash -ec 'cd "$HOME"; sha256sum -c original'
    echo FINAL_ROLLBACK_PASS
    exit 0
fi
if [[ ! -f /root/migration ]]; then
    test ! -e /run/ayusos-software-migrated
fi
bash /root/fixture.sh
if [[ ! -e /root/migration && $(cat /probe/mode) = current ]]; then
    pacman -Q ayusos-apps | grep -Fx 'ayusos-apps 2026.12.27.1-1.520312642450001'
    pacman -Syu --noconfirm
    for f in /probe/*.zst; do test "$(pacman -Qp "$f")" = "$(pacman -Q "$(pacman -Qpq "$f")")"; done
    pacman -Dk
    test ! -e /run/ayusos-software-migrated
    touch /root/current
fi
user mkdir -p /home/tester/.config/autostart /home/tester/.local/state/arch-update
    cat >/home/tester/.config/autostart/lab.desktop <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Desktop checks
Exec=/run/desktop/wayland.sh
DESKTOP
    cat > /home/tester/.bash_profile <<'LOGIN'
if [[ $(tty) == /dev/tty1 ]]; then
    export XDG_SESSION_TYPE=wayland LIBGL_ALWAYS_SOFTWARE=1 QT_QUICK_BACKEND=software QT_LINUX_ACCESSIBILITY_ALWAYS_ON=1
    exec /usr/bin/startplasma-wayland >>/run/desktop/plasma.log 2>&1
fi
LOGIN
systemctl --global enable arch-update.timer
systemctl is-enabled --global arch-update.timer || :
install -d -o tester -g tester /run/desktop
if ! systemctl restart cups.service; then
    journalctl -b -u cups.service --no-pager -n 50
    exit 1
fi
systemctl show cups.service -p Names -p ExecStart
modprobe uinput
ydotoold --socket-path=/run/lab-input --socket-own="$(id -u tester):$(id -g tester)" --socket-perm=0600 >/run/input-log 2>&1 &
install -m600 -o tester /dev/null /run/desktop/credential
openssl rand -hex 18 | tr -d "\n" >/run/desktop/credential
{ printf "tester:"; cat /run/desktop/credential; echo; } | chpasswd
install -m755 /root/{center.py,wayland.sh,terminal95.py} /run/desktop
mkdir -p /run/systemd/system/getty@tty1.service.d
cat >/run/systemd/system/getty@tty1.service.d/test.conf <<'UNIT'
[Service]
ExecStart=
ExecStart=-/usr/bin/agetty --autologin tester --noclear %I linux
Restart=no
UNIT
systemctl daemon-reload
systemctl stop "user@$(id -u tester).service"

touch /run/desktop/output
chown tester:tester /run/desktop/output
systemctl restart getty@tty1
tail -n +1 -F /run/desktop/output &
if [[ -f /root/current ]]; then
    for i in {1..100}; do test ! -e /run/desktop/done || break; sleep 1; done
    cat /run/desktop/output
    grep -Fx NEW_TRAY /run/desktop/output
    grep -Fx SCREEN_READY /run/desktop/output
    echo CURRENT_PASS
    exit 0
fi
if [[ ! -f /root/migration ]]; then
    for i in {1..350}; do
        if [[ -f /run/desktop/done || -f /run/desktop/terminal-done ]]; then break; fi
        sleep 1
    done
    tail -c 3600 /run/desktop/terminal.log || :
    test -f /run/desktop/terminal-done
    mode=$(cat /probe/mode)
    state=/home/tester/.local/state/arch-update
    cat "$state/historial"
    if [[ $mode == advanced ]]; then
        grep -F "LEGACY_EXIT 0" /run/desktop/terminal.log
        ! grep -F "No such file" /run/desktop/terminal.log || exit 1
        grep -F "Centro de Control → Revisiones" "$state/historial"
        grep -F "/etc/pacman.conf.pacnew" "$state/pendientes.json"
        sha256sum -c /root/config-before
        for f in /probe/*.zst; do test "$(pacman -Qp "$f")" = "$(pacman -Q "$(pacman -Qpq "$f")")"; done
        echo ADVANCED_RECORDED; exit 0
    fi
    grep -Fx before "$state/historial"
    grep -F 'El proceso de actualización ha terminado sin errores.' "$state/historial"
    grep -F CANCEL_PASS /run/desktop/terminal.log
    sha256sum -c /root/config-before
    if [[ $mode == published ]]; then
        grep -F "can't open file '/usr/share/arch-update/lib/review.py'" /run/desktop/terminal.log
        grep -F 'No se pudo revisar la configuración' "$state/historial"
    else
        test /usr/share/arch-update/lib/review.py -ef /usr/lib/ayusos/software-review.py
        grep -F '/etc/pacman.conf.pacnew' "$state/pendientes.json"
        test ! -e "$state/revision.incompleta"
        if grep -E "can't open file|No se pudo revisar la configuración|No such file or directory" /run/desktop/terminal.log; then exit 1; fi
        user python3 -I /usr/share/arch-update/lib/review.py "$state" --show
        test "$(find "$state/archivo" -name 'pacman.conf.pacnew-*' | wc -l)" = 1
        test -x /usr/lib/ayusos/resolve-config.py
        if user python3 -I /usr/share/arch-update/lib/review.py /root/not-allowed; then exit 1; fi
        echo REVIEW_PENDING_AND_ERRORS_PASS
    fi
    test -e /run/ayusos-software-migrated
    test ! -e /usr/share/arch-update/lib/check_updates.sh
    test "$(readlink -f /usr/lib/arch-update/arch-update-tray)" = /usr/bin/ayusos-software-tray
    for package in /probe/*.pkg.tar.zst; do
        test "$(pacman -Qp "$package")" = "$(pacman -Q "$(pacman -Qpq "$package")")"
    done
    echo EXACT_FIVE_INSTALLED
    journalctl -b --no-pager -u user@1000.service | grep -i migration || :
    systemctl --user -M 1000@.host status ayusos-migration.service --no-pager || :
    cat /proc/sys/kernel/random/boot_id >/root/migration
    touch /run/upgraded
    for i in {1..100}; do
        if test -e /run/desktop/deferred; then echo "LEGACY95_DONE $mode"; break; fi
        test ! -e /run/desktop/done
        sleep 1
    done
    test -e /run/desktop/deferred
    if [[ $mode == published ]]; then exit 0; fi
    sleep 60
    exit 1
fi
test "$(cat /root/migration)" != "$(cat /proc/sys/kernel/random/boot_id)"
for i in {1..90}; do test ! -e /run/desktop/done || break; sleep 1; done
cat /run/desktop/output
grep -Fxq NEW_TRAY /run/desktop/output
pacman -Dk
grep -F '/etc/pacman.conf.pacnew' /home/tester/.local/state/arch-update/pendientes.json
echo SINGLE_NEW_TRAY_PASS
