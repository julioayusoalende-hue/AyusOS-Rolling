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
sample(){
    python - "$@" <<'PY' || echo "BENCHMARK_UNAVAILABLE $1"
import os,sys,time,json
from pathlib import Path
label,pid=sys.argv[1:]
proc=Path('/proc')/pid
def read():
    status=dict(line.split(':',1) for line in (proc/'status').read_text().splitlines() if ':' in line)
    ticks=(proc/'stat').read_text().rsplit(')',1)[1].split()
    try:
        pss=next(int(line.split()[1]) for line in (proc/'smaps_rollup').read_text().splitlines() if line.startswith('Pss:'))
    except (OSError,StopIteration):
        pss=None
    return int(status['VmRSS'].split()[0]),pss,int(ticks[11])+int(ticks[12])
start=time.monotonic()
first=read()
time.sleep(5)
second=read()
print("BENCHMARK",json.dumps(dict(label=label,pid=int(pid),rss_kib=second[0],pss_kib=second[1],cpu_ticks=second[2]-first[2],seconds=round(time.monotonic()-start,2),hz=os.sysconf('SC_CLK_TCK'))),flush=True)
PY
}
pid(){ systemctl show cups.service -p MainPID --value; }
helper=/usr/lib/ayusos/software-restart
before=$(pid)
test "$before" -gt 1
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
    sample old-tray "$old"
    touch ready
    for i in {1..100}; do [[ ! -f /run/upgraded ]] || break; sleep 1; done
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
    systemctl --user show arch-update.timer -p TimersMonotonic -p ActiveState -p Unit
    QT_QPA_PLATFORM=wayland cachyos-pi --updates >center.log 2>&1 &
    software_pid=$!
    sleep 7
    sample software-open "$software_pid"
    click Settings
    schedule=/usr/lib/ayusos/software-schedule
    "$schedule" read | grep '"3"'
    # Qt ComboBox closed keyboard navigation emits activated directly.
    # Require each real change to be visible in systemd. If Wayland focus
    # automation cannot drive this combo, use the same installed GUI under
    # a private Xvfb display with actual pointer clicks, not backend writes.
    step_key(){
        click Frecuencia || return 1
        ydotool key "$1:1" "$1:0" || return 1
        sleep 3
        "$schedule" read | grep "\"$2\"" || return 1
    }
    wayland_selector(){
        step_key 108 6 || return 1
        step_key 108 12 || return 1
        step_key 108 24 || return 1
        step_key 108 0 || return 1
        test "$(systemctl --user is-active arch-update.timer || :)" = inactive || return 1
        step_key 103 24 || return 1
        step_key 103 12 || return 1
        step_key 103 6 || return 1
        step_key 103 3 || return 1
        step_key 103 1 || return 1
        step_key 108 3 || return 1
        step_key 108 6 || return 1
        echo SELECTOR_WAYLAND_PASS
    }
    if ! wayland_selector; then
        echo SELECTOR_WAYLAND_INPUT_NOT_CONFIRMED
        kill "$software_pid"
        wait "$software_pid" || :
        (
            export DISPLAY=:99 AYUSOS_LAB_X11=1 QT_QPA_PLATFORM=xcb
            unset WAYLAND_DISPLAY
            auth=$(mktemp)
            xauth -f "$auth" add :99 . "$(mcookie)"
            export XAUTHORITY="$auth"
            Xvfb :99 -screen 0 1280x900x24 -nolisten tcp -auth "$auth" >xvfb.log 2>&1 &
            xvfb_pid=$!
            trap 'kill "$xvfb_pid" 2>/dev/null || :; rm -f "$auth"' EXIT
            sleep 2
            cachyos-pi --updates >center-x11.log 2>&1 &
            x11_pid=$!
            sleep 6
            xdotool search --onlyvisible --name 'AyusOS Software' windowfocus || :
            click Settings
            for selection in 'Desactivada|0' 'Cada hora|1' 'Cada 6 horas|6'; do
                IFS='|' read -r label value <<<"$selection"
                click Frecuencia
                click "$label"
                sleep 3
                "$schedule" read | grep "\"$value\""
                systemctl --user show arch-update.timer -p ActiveState -p TimersMonotonic -p Unit
                if [[ $value == 0 ]]; then
                    test "$(systemctl --user is-active arch-update.timer || :)" = inactive
                fi
            done
            kill "$x11_pid"
            wait "$x11_pid" || :
            echo SELECTOR_X11_POINTER_PASS
        )
    fi
    systemctl --user list-timers --no-pager
    echo TIMER_UI_PASS
    date -d '2 days ago' +%s >"$HOME/.local/state/arch-update/last_updates_check_time"
    /usr/bin/ayusos-software-tray --review &
    echo MIGRATION_REBOOT_REQUESTED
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
systemctl --user show arch-update.timer -p TimersMonotonic -p Unit -p ActiveState
/usr/lib/ayusos/software-schedule read | grep '"6"'
echo MIGRATION_CLEAN_BOOT
sample new-tray "$(pgrep -u "$UID" -f '^/usr/bin/ayusos-software-tray$')"
python -I - <<'PY'
import runpy
print(runpy.run_path('/usr/lib/ayusos/software-restart')['inventory']()['cups.service'])
PY
last="$HOME/.local/state/arch-update/last_updates_check_time"
for i in {1..100}; do
    if (( $(date +%s) - $(head -1 "$last") < 180 )); then break; fi
    sleep 1
done
journalctl --user -u ayusos-software-resume.service -u ayusos-software-check.service --no-pager | tail -16
(( $(date +%s) - $(head -1 "$last") < 180 ))
stamp=$(head -1 "$last")
/usr/lib/ayusos/software-schedule missed
/usr/lib/ayusos/software-schedule automatic
test "$stamp" = "$(head -1 "$last")"
echo OVERDUE_ONCE
# Verify that the exact product correctly refuses the offline mirror as an
# official HTTPS repository. Its real full GUI transaction is covered by
# native CI and signed plan/commit fixtures; do not disable its safety gate.
python -I /usr/lib/ayusos/software-preflight.py >report
python - <<'PY'
import json
r=json.load(open('report'))
print("OFFLINE_FIXTURE_PREFLIGHT", {k:(v.get("state"),v.get("reason",v.get("message",""))) for k,v in r.items() if isinstance(v,dict)},flush=True)
assert r["doctor"]["state"] != "clear", r
assert r["repository_plan"]["state"] == "not_checked", r
PY
# Now independently test the real post-transaction restart interface
# against an actual signed Pacman update of the CUPS fixture, not mocked data.
python -I - <<'PY'
import json,runpy
from pathlib import Path
mod=runpy.run_path("/usr/lib/ayusos/software-restart")
with mod["guard"]():
    Path("before-service.json").write_text(json.dumps(mod["inventory"]()))
PY
/usr/bin/ayusos-software-plan >probe-plan.json
python - <<'PY'
import json
r=json.load(open("probe-plan.json"))
assert r["state"]=="ready" and [v[0] for v in r["plan"][3]]==["ayusos-software-probe"],r
PY
touch /run/desktop/request-signed-probe-update
for i in {1..100}; do test -f /run/desktop/signed-probe-updated && break; sleep 1; done
test -f /run/desktop/signed-probe-updated
test "$before" = "$(pid)"
python -I - <<'PY'
import json,os,runpy
from pathlib import Path
mod=runpy.run_path("/usr/lib/ayusos/software-restart")
with mod["guard"]():
    directory=Path(os.environ.get("XDG_STATE_HOME") or Path.home()/".local/state")/"arch-update"
    assert mod["recommendations"](directory,json.loads(Path("before-service.json").read_text()))
PY
echo POSTFLIGHT_ACTUAL_SERVICE_RECOMMENDED
/usr/bin/ayusos-software-tray --after-update &
click 'Más tarde'
test "$before" = "$(pid)"
test "$boot" = "$(cat /proc/sys/kernel/random/boot_id)"
echo CANCEL_PASS "$before"
"$helper" pending | tee pending
grep -Fx recommended pending
action=$(grep '^cups.service:' pending)
flock "$HOME/.local/state/arch-update/operation.lock" bash -c '"$1" "$2"; test $? = 17' _ "$helper" "$action"
echo CONCURRENT_DENIED
/usr/bin/ayusos-software-tray --review &
review=$!
click 'Reiniciar servicio'
click auth
wait "$review"
test "$before" != "$(pid)"
test "$boot" = "$(cat /proc/sys/kernel/random/boot_id)"
systemctl is-active cups.service
test "$("$helper" pending)" = recommended
echo SERVICE_OK "$before" "$(pid)"
echo UI_DONE
