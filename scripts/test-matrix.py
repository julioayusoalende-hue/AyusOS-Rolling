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

verified = module["verified_image"]
proof = dict(name="Installed desktop verified " + "a"*64, conclusion="success")
complete = [dict(j, steps=[proof]) for j in jobs]
if verified(complete) != "a"*64:
    raise SystemExit("SHA-256 incorrecto")
for steps in ([], [proof, proof], [dict(proof, conclusion="skipped")],
              [dict(proof, conclusion="failure")], [dict(proof, name=proof["name"][:-1])],
              [dict(proof, name=proof["name"][:-1]+"b")]):
    try:
        verified([dict(complete[0], steps=steps)] + complete[1:])
    except ValueError:
        continue
    raise SystemExit("Se aceptó una ISO sin evidencia de arranque consistente")
print("OK: 20 arranques vinculados a una ISO y seis casos negativos")
