"""Validate the exact revision and every installation, including retries."""
import json
import os
import subprocess
import sys

EXPECTED = {f"Testing ({boot} / {fs})"
            for boot in ("limine", "grub", "systemd-boot", "refind")
            for fs in ("btrfs", "xfs", "ext4", "f2fs", "zfs")}


def check(jobs):
    tests = [j for j in jobs if j["name"].startswith("Testing (")]
    names = {j["name"] for j in tests}
    failed = [j["name"] for j in tests if j["conclusion"] != "success"]
    if len(tests) != len(EXPECTED) or names != EXPECTED or failed:
        raise ValueError(f"Matriz inválida ({len(tests)}). Diferencias: {sorted(EXPECTED ^ names)}. Fallos: {failed}")


def api(path):
    return json.loads(subprocess.check_output(["gh", "api", "repos/julioayusoalende-hue/AyusOS-Linux/" + path]))


def main(branch):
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
    check(data["jobs"])
    if run["conclusion"] != "success" or run["status"] != "completed":
        sys.exit("Ejecución sin éxito")
    if "GITHUB_OUTPUT" in os.environ:
        with open(os.environ["GITHUB_OUTPUT"], "a") as out:
            print(f"run_id={run['id']}", f"sha={sha}", sep="\n", file=out)
    print("20/20 instalaciones correctas")


if __name__ == "__main__":
    main(sys.argv[1])
