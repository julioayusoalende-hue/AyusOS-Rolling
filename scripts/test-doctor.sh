#!/bin/bash
# Run only in the disposable package build container, after the candidate upgrade.
set -euo pipefail
lib=/usr/lib/ayusos-control-center
test -x "$lib/doctor.py"
test -x "$lib/desktop_backup.py"
cmp source/branding/control-center/03-ayusos-kernel.hook /usr/share/libalpm/hooks/03-ayusos-kernel.hook
cmp source/branding/control-center/ayusos-maintenance.timer /usr/lib/systemd/system/ayusos-maintenance.timer
cmp source/branding/control-center/ayusos-maintenance.service /usr/lib/systemd/system/ayusos-maintenance.service
# The compatibility launcher no longer performs transactions. The native
# preflight and executor must both reject a failed Doctor check.
grep -Fq 'exec /usr/bin/cachyos-pi --updates' /usr/bin/arch-update
python3 -I - <<'PY'
import runpy
from types import SimpleNamespace
pre=runpy.run_path('/usr/lib/ayusos/software-preflight.py')
exe=runpy.run_path('/usr/lib/ayusos/software-execute.py')
calls=[]
def query(args):
    calls.append(args)
    return SimpleNamespace(returncode=1, stderr='unsafe', stdout='')
assert pre['doctor_check'](query)['state']=='failed'
assert calls==[['/usr/bin/python3','-I','/usr/lib/ayusos-control-center/doctor.py','check']]
try:
    exe['stages'](['-','-','-','-'], {'doctor':{'state':'failed'},'cache':{'state':'clear'},'repository_plan':{'state':'clear'}})
except ValueError as exc:
    assert str(exc)=='preflight'
else:
    raise AssertionError('Executor accepted a failed Doctor preflight')
print('NATIVE_DOCTOR_FAIL_CLOSED_PASS')
PY
bash -n /usr/bin/arch-update
test ! -e /etc/systemd/system/timers.target.wants/ayusos-maintenance.timer
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
install -d "$tmp/config" "$tmp/share"
echo 'desktop' > "$tmp/config/kdeglobals"
echo 'personal' > "$tmp/config/secret"
chown -R builder:builder "$tmp"
backup=(runuser -u builder -- env XDG_DATA_HOME="$tmp/share" XDG_CONFIG_HOME="$tmp/config" "$lib/desktop_backup.py")
"${backup[@]}" save
id=$("${backup[@]}" list | cut -d'"' -f2)
echo 'edited' > "$tmp/config/kdeglobals"
"${backup[@]}" restore "$id"
grep -Fxq desktop "$tmp/config/kdeglobals"
grep -Fxq personal "$tmp/config/secret"
test "$(find "$tmp/share/ayusos/backups" -name '*.json' | wc -l)" = 2
# The maintenance test never points at the runner's real cache.
mkdir "$tmp/cache"
for n in {1..5}; do touch "$tmp/cache/demo-$n-1-any.pkg.tar.zst"; done
python3 -I - "$lib" "$tmp/cache" <<'PY'
import sys
from pathlib import Path
from unittest.mock import patch
sys.path.insert(0,sys.argv[1])
import maintenance as m
m.CACHE=Path(sys.argv[2])
command=m.command
def query(args,*rest):
    if args[-1]=='CacheDir':
        return [sys.argv[2]]
    if args[-1]=='-Q':
        return ['demo 1-1']
    return command(args,*rest)
with patch.object(m,'command',query):
    plan=m.execute(['scan'])
    assert [r['name'] for r in plan['rows']]==['demo-2-1-any.pkg.tar.zst']
    m.execute(['clean',plan['token']])
    assert len(list(m.CACHE.iterdir()))==4
    assert not m.execute(['scan'])['token']
PY
