"""Swap the four verified 2.0 downloads, retaining the originals until verification."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys

repo = os.environ["GH_REPO"]
tag = "v2.0"
base = f"repos/{repo}/releases"
iso = "ayusos-rolling-2.0-x86_64.iso"
names = [iso + suffix for suffix in (".part-01", ".part-02", ".parts.sha256", ".sha256")]
previous = {898534840, 898534838, 898534846, 898534839}


def api(path, method="GET", **data):
    command = ["gh", "api", base + path, "-X", method]
    if data:
        command.extend(["--input", "-"])
    output = subprocess.check_output(command, input=json.dumps(data).encode() if data else None)
    return json.loads(output) if output else None


def release():
    current = api("/tags/" + tag)
    if current["id"] != 487211176 or current["draft"] or current["prerelease"]:
        raise RuntimeError("Unexpected release")
    return current


def rename(asset, name):
    changed = api(f"/assets/{asset['id']}", "PATCH", name=name)
    if changed["name"] != name or changed["digest"] != asset["digest"]:
        raise RuntimeError(name)


def main():
    before = release()
    old = {a["name"]: a for a in before["assets"] if a["name"] in names}
    if set(old) != set(names) or {a["id"] for a in old.values()} != previous:
        raise RuntimeError("The published files changed. Stopping.")
    staged = {}
    prefix = "rc-" + os.environ["GITHUB_RUN_ID"] + "-" + os.environ["GITHUB_RUN_ATTEMPT"] + "-"
    notes = Path(sys.argv[1]).read_text()
    for name in names:
        with open(name, "rb") as f:
            digest = "sha256:" + hashlib.file_digest(f, "sha256").hexdigest()
        alias = prefix + name
        os.link(name, alias)
        subprocess.run(["gh", "release", "upload", tag, alias], check=True)
        item = next(a for a in release()["assets"] if a["name"] == alias)
        if item["digest"] != digest or item["state"] != "uploaded":
            raise RuntimeError(alias)
        staged[name] = item
    if release()["body"] != before["body"]:
        raise RuntimeError("Release notes changed during upload")
    try:
        for name in names:
            rename(old[name], "previous-" + prefix + name)
            rename(staged[name], name)
        api("/487211176", "PATCH", body=notes)
        after = release()
        files = {a["name"]: a for a in after["assets"]}
        for name in names:
            if files[name]["id"] != staged[name]["id"] or files[name]["digest"] != staged[name]["digest"]:
                raise RuntimeError(name)
        if after["body"].strip() != notes.strip():
            raise RuntimeError("Notes changed")
    except Exception:
        current = {a["id"]: a for a in release()["assets"]}
        for name in reversed(names):
            if current[staged[name]["id"]]["name"] == name:
                rename(staged[name], prefix + name)
            if current[old[name]["id"]]["name"] != name:
                rename(old[name], name)
        api("/487211176", "PATCH", body=before["body"])
        raise
    for item in old.values():
        api(f"/assets/{item['id']}", "DELETE")


if __name__ == "__main__":
    main()
