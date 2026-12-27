#!/bin/bash
set -Eeuo pipefail
cd /run/desktop
exec >output 2>&1
trap 'touch done' EXIT
trap 'echo "FAIL $LINENO"; cat "$HOME"/.local/state/arch-update/reinicios.json || :; tail -25 center.log' ERR
test "$XDG_SESSION_TYPE" = wayland
export YDOTOOL_SOCKET=/run/lab-input
click(){ python center.py "$@"; sleep 1; }
touch center.log
helper=/usr/lib/ayusos/software-restart
boot=$(cat /proc/sys/kernel/random/boot_id)
if [[ -f /usr/share/arch-update/lib/check_updates.sh ]]; then
    for i in {1..45}; do
        old=$(pgrep -u "$UID" -x arch-update-tra || :)
        [[ -z "$old" ]] || break
        sleep 1
    done
    ps -u "$UID" -o pid,comm,args | grep -E 'tray|arch-update' | head
    test -n "$old"
    systemctl --user is-active arch-update.timer
    for i in {1..10}; do if /usr/lib/ayusos-control-center/doctor.py check; then break; fi; sleep 5; done
    konsole --separate -e /usr/bin/python /run/desktop/terminal95.py >center.log 2>&1
    tail -c 5400 terminal.log
    test -f terminal-done
    for i in {1..40}; do test ! -f /run/upgraded || break; sleep 1; done
    test -f /run/upgraded
    systemctl --user status ayusos-migration.service --no-pager || :
    click 'Más tarde'
    kill -0 "$old"
    echo OLD_TRAY_PRESERVED "$old"
    test "$boot" = "$(cat /proc/sys/kernel/random/boot_id)"
    test "$("$helper" pending)" = migration
    (cd "$HOME"; sha256sum -c original)
    if pgrep -u "$UID" -fa '^/usr/bin/ayusos-software-tray$'; then exit 1; fi
    systemctl --user list-timers --no-pager
    echo MIGRATION_DEFER_PASS
    touch deferred
    sleep 3
    if [[ $(cat /probe/mode) = published ]]; then exit 0; fi
    /usr/bin/ayusos-software-tray --review &
    python center.py 'Reiniciar ahora'
    sleep 40
    exit 1
fi
(cd "$HOME"; sha256sum -c original)
test ! -e /run/ayusos-software-migrated
test -z "$("$helper" pending)"
for i in {1..25}; do
    if [[ $(pgrep -u "$UID" -fc '^/usr/bin/ayusos-software-tray$' || :) == 1 ]]; then break; fi
    sleep 1
done
test "$(pgrep -u "$UID" -fc '^/usr/bin/ayusos-software-tray$')" = 1
systemctl --user is-active arch-update.timer
if [[ $(cat /probe/mode) == current ]]; then
    pacman -Q ayusos-apps paru flatpak
    pacman -Sl migration | tee packages.txt
    test "$(wc -l < packages.txt)" = 5
    /usr/bin/ayusos-flatpak-plan >fp.json
    python -c 'import json; d=json.load(open("fp.json")); assert d["state"]=="ready" and {s["scope"] for s in d["scopes"]}=={"user","system:default"}; print("FLATPAK_SCOPES_PASS")'
    if timeout 35 paru --color never -Qua >aur.out 2>aur.err; then rc=0; else rc=$?; fi
    cat aur.err
    if [[ ! -s aur.err && ( $rc == 0 || ( $rc == 1 && ! -s aur.out ) ) ]]; then echo AUR_QUERY_PASS; else echo "AUR_QUERY_UNVERIFIED $rc"; fi
    kscreen-doctor -o | head -20 || :
    LANG=es_ES.UTF-8 LC_ALL=es_ES.UTF-8 LANGUAGE=es QT_QPA_PLATFORM=wayland cachyos-pi >center.log 2>&1 &
    pid=$!
    sleep 14
    kill -0 "$pid"
    echo SCREEN_READY
    sleep 12
    tail -15 center.log
fi
echo NEW_TRAY
