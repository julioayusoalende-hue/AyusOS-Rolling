import runpy
from pathlib import Path

module = runpy.run_path(str(Path(__file__).with_name("check-matrix.py")))
check = module["check"]
jobs = [dict(name=name, conclusion="success") for name in sorted(module["EXPECTED"])]
check(jobs)
for broken in ([], jobs[:-1], jobs[:-1]+jobs[:1], jobs+jobs[:1],
               *([dict(jobs[0], conclusion=c)] + jobs[1:] for c in ("failure", "skipped", "cancelled", None))):
    try:
        check(broken)
    except ValueError:
        continue
    raise SystemExit("Se aceptó una matriz defectuosa")
print("OK: una matriz válida y ocho negativas")
