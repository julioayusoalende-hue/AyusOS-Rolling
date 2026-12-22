"""Validate the exact revision and every installation, including retries."""
import json
import os
import re
import subprocess
import sys

ONLINE = {f"Testing ({boot} / {fs})"
            for boot in ("limine", "grub", "systemd-boot", "refind")
            for fs in ("btrfs", "xfs", "ext4", "f2fs", "zfs")}


OFFLINE = {"Offline (grub / btrfs)", "Offline (grub / ext4)"}
EXPECTED = ONLINE | OFFLINE


def check(jobs, expected=EXPECTED):
    tests = [j for j in jobs if j["name"].startswith(("Testing (", "Offline ("))]
    names = {j["name"] for j in tests}
    failed = [j["name"] for j in tests if j["conclusion"] != "success"]
    if len(tests) != len(expected) or names != expected or failed:
        raise ValueError(f"Matriz inválida ({len(tests)}). Diferencias: {sorted(expected ^ names)}. Fallos: {failed}")


def verified_image(jobs):
    check(jobs)
    digests = set()
    for job in jobs:
        if job["name"] not in EXPECTED:
            continue
        proofs = [step for step in job.get("steps", [])
                  if step["name"].startswith("Installed desktop verified ")]
        if len(proofs) != 1 or proofs[0]["conclusion"] != "success":
            raise ValueError("Sin arranque verificado en " + job["name"])
        match = re.fullmatch(r"Installed desktop verified ([a-f0-9]{64})", proofs[0]["name"])
        if not match:
            raise ValueError("SHA-256 inválido")
        digests.add(match[1])
    if len(digests) != 1:
        raise ValueError("Se probaron imágenes distintas")
    return digests.pop()


def api(path):
    return json.loads(subprocess.check_output(["gh", "api", "repos/julioayusoalende-hue/AyusOS-Linux/" + path]))


def main(branch, release=False):
    sha = api("git/ref/heads/" + branch)["object"]["sha"]
    runs = api("actions/workflows/build.yml/runs?branch=" + branch + "&head_sha=" + sha + "&per_page=1")
    if not runs["workflow_runs"]:
        sys.exit("Sin ejecución para " + sha)
    run = runs["workflow_runs"][0]
    print(run["html_url"], sha, run["conclusion"])
    if run["head_sha"] != sha or run["head_branch"] != branch or run["event"] not in ("push", "workflow_dispatch", "schedule"):
        sys.exit("Origen inesperado")
    data = api(f"actions/runs/{run['id']}/jobs?per_page=100")
    if data["total_count"] != len(data["jobs"]):
        sys.exit("Resultados incompletos")
    expected = ONLINE if branch == "release/rolling-1.5.1" and not release else EXPECTED
    check(data["jobs"], expected)
    if run["conclusion"] != "success" or run["status"] != "completed":
        sys.exit("Ejecución sin éxito")
    digest = None
    if release or branch == "feature/ayusos-cachyos-kde":
        digest = verified_image(data["jobs"])
        print(f"{len(expected)} arranques verificados", digest)
    if "GITHUB_OUTPUT" in os.environ:
        with open(os.environ["GITHUB_OUTPUT"], "a") as out:
            if digest:
                print(f"iso_sha={digest}", file=out)
            print(f"run_id={run['id']}", f"sha={sha}", sep="\n", file=out)
    print(f"{len(expected)}/{len(expected)} instalaciones correctas")


if __name__ == "__main__":
    main(sys.argv[1], "--release" in sys.argv)
