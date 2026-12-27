import runpy,subprocess
from pathlib import Path
def module(path):
    m=runpy.run_path(path)
    ns=m['change'].__globals__
    original=ns['ctl']
    def trace(*a):
        print('TIMER_DIAG_CMD',a,flush=True)
        try:
            v=original(*a)
            print('TIMER_DIAG_RETURN',v,flush=True)
            return v
        except subprocess.CalledProcessError as e:
            print('TIMER_DIAG_ERROR',e.returncode,repr(e.stderr),repr(e.stdout),flush=True)
            raise
    ns['ctl']=trace
    return m
original=module('/usr/lib/ayusos/software-schedule')
original['change']('24')
assert original['state']()=='24'
try:
    original['change']('0')
    print('ORIGINAL_OFF_STATE',original['state'](),flush=True)
except Exception as e:
    print('ORIGINAL_OFF_EXCEPTION',type(e).__name__,repr(e),flush=True)
print('ORIGINAL_REMAINING_STATE',original['state'](),flush=True)
fixed=module('/run/desktop/fixed_schedule.py')
fixed['change']('24')
assert fixed['state']()=='24'
fixed['change']('0')
assert fixed['state']()=='0'
assert Path(fixed['MASK']).is_symlink() and Path(fixed['MASK']).readlink()==Path('/dev/null')
subprocess.run(['/usr/bin/systemctl','--user','daemon-reload'],check=True)
assert fixed['state']()=='0'
fixed['change']('1')
assert fixed['state']()=='1'
fixed['change']('6')
assert fixed['state']()=='6'
print('PROPOSED_REAL_TIMER_FIX_PASS',flush=True)
