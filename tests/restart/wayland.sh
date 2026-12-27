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
    python /run/desktop/diagnose.py
    echo TIMER_DIAG_COMPLETE
    exit 0
fi
