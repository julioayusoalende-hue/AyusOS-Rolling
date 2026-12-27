"""Drive the shipped Terminal=true entry from Konsole, never invoke Pacman ourselves."""
import os,pexpect,sys,shlex
from pathlib import Path
os.chdir('/run/desktop')
os.environ.update(LC_ALL='C.UTF-8',LANGUAGE='en',LANG='C.UTF-8')
entry=Path('/usr/share/applications/arch-update.desktop').read_text().splitlines()
assert 'Terminal=true' in entry and 'Exec=arch-update' in entry
cmd=shlex.split(next(x[5:] for x in entry if x.startswith('Exec=')))
advanced=Path("/probe/mode").read_text().strip()=="advanced"
if advanced: cmd.append("--avanzado")
with open('terminal.log','w',buffering=1) as log:
    for cancel in ((False,) if advanced else (True,False)):
        for attempt in range(5):
            offset=log.tell()
            interacted=False
            child=pexpect.spawn(cmd[0],cmd[1:],encoding='utf-8',codec_errors='replace',timeout=130,dimensions=(40,150))
            child.logfile_read=log
            while True:
                event=child.expect([r'Proceed with update\?',r'Has revisado las noticias',r'\[sudo\] password for tester:',r'(?:Proceed with installation|Replace zlib with cachyos/zlib-ng-compat)\?',r'Resolver archivos de configuración',r'Intro para aplazar',r'Reiniciar el equipo ahora',r'Press "enter" to quit',pexpect.EOF,r"to proceed with update:"])
                if event==8: break
                interacted=True
                if event==9: child.sendline(""); continue
                if event==2:
                    assert child.waitnoecho(timeout=3)
                    child.sendline(Path('credential').read_text().strip())
                else:
                    child.sendline(['n' if cancel else 'y','s','','y','n','','n',''][event])
            child.close()
            print('LEGACY_EXIT',child.exitstatus,file=log)
            if interacted or child.exitstatus!=1 or b"no se pudo descargar ayusos.db" not in Path("terminal.log").read_bytes()[offset:]:
                break
            __import__("time").sleep(5)
        if advanced: break
        if cancel:
            assert child.exitstatus==4 and Path('/usr/share/arch-update/lib/check_updates.sh').exists()
            print('CANCEL_PASS',file=log)
        else:
            expected=5 if Path('/probe/mode').read_text().strip()=='published' else 0
            assert child.exitstatus==expected
Path('terminal-done').touch()
