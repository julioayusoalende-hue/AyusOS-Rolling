"""Publish complete stable AyusOS images to Internet Archive."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time

REPO = "julioayusoalende-hue/AyusOS-Rolling"
API = f"repos/{REPO}/releases"
BASE = f"https://github.com/{REPO}/releases/download"
BEGIN = "<!-- ayusos-archive -->"
END = "<!-- /ayusos-archive -->"


def gh(*args, data=None):
    cmd = ["gh", "api", *args]
    if data:
        cmd += ["--method", "PATCH", "--input", "-"]
    return json.loads(subprocess.check_output(cmd, input=json.dumps(data).encode() if data else None))


def eligible(r):
    tag = r["tag_name"]
    return (not r["draft"] and not r["prerelease"] and
            re.fullmatch(r"v[0-9]+\.[0-9]+(?:\.[0-9]+)?", tag) and
            tuple(map(int, tag[1:].split("."))) >= (1, 5))


def plan(r):
    if not eligible(r):
        raise ValueError("Not a stable release")
    tag = r["tag_name"]
    iso = f"ayusos-rolling-{tag[1:]}-x86_64.iso"
    assets = {x["name"]: x for x in r["assets"] if x["state"] == "uploaded"}
    names = [iso] if iso in assets else sorted(x for x in assets if re.fullmatch(re.escape(iso) + r"\.part-[0-9]+", x))
    if not names or (iso not in assets and names != [f"{iso}.part-{n:02}" for n in range(1, len(names)+1)]):
        raise ValueError("Missing or nonconsecutive parts")
    revision = ".".join(str(assets[x]["id"]) for x in names + [iso + ".sha256"])
    return iso, names, sum(assets[x]["size"] for x in names), revision


def download(url, path, limit):
    subprocess.run(["curl", "-fsSL", "--proto", "=https", "--proto-redir", "=https",
                    "--max-filesize", str(limit), "--retry", "3", "--max-time", "1800",
                    url, "-o", str(path)], check=True)


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def assemble(r, folder):
    iso, names, size, revision = plan(r)
    base = f"{BASE}/{r['tag_name']}/"
    target = folder / iso
    checksum = folder / (iso + ".sha256")
    download(base + checksum.name, checksum, 512)
    sha, filename = checksum.read_text().split()
    if filename != iso or not re.fullmatch("[a-f0-9]{64}", sha):
        raise ValueError("Bad checksum format")
    part = folder / "part"
    with target.open("xb") as out:
        for name in names:
            download(base + name, part, size)
            with part.open("rb") as source:
                while chunk := source.read(1024 * 1024):
                    out.write(chunk)
            part.unlink()
    if target.stat().st_size != size or digest(target) != sha:
        raise ValueError("ISO size or SHA-256 mismatch")
    print("Verified", iso, size, sha, flush=True)
    return target, checksum, sha


def upload(identifier, path, version):
    key, secret = os.environ["IA_ACCESS_KEY"], os.environ["IA_SECRET_KEY"]
    if any(c.isspace() for c in key + secret):
        raise ValueError("Invalid key format")
    headers = [f"Authorization: LOW {key}:{secret}", "x-archive-auto-make-bucket:1",
               "x-archive-meta-mediatype:software", "x-archive-meta-collection:open_source_software",
               f"x-archive-meta-title:AyusOS Rolling {version} x86_64",
               "x-archive-meta-creator:AyusOS", f"x-archive-meta-description:AyusOS Rolling {version} KDE Plasma. https://github.com/{REPO}/releases/tag/v{version}",
               f"x-archive-size-hint:{path.stat().st_size}"]
    response = subprocess.run(["curl", "-fsS", "--max-time", "3600", "--retry", "12" if path.suffix == ".sha256" else "3",
                    "--retry-max-time", "1200", "--header", "@-",
                    "--upload-file", str(path), "--output", "/dev/null", "--write-out", "%{response_code}",
                    f"https://s3.us.archive.org/{identifier}/{path.name}"],
                   input=("\n".join(headers)+"\n").encode(), stdout=subprocess.PIPE, check=True)
    if not response.stdout.startswith(b"2"):
        raise RuntimeError("Upload not accepted")


def verify_archive(url, size, sha, block=32 * 1024 * 1024):
    """Hash every byte in order. Only retry failed ranges."""
    from concurrent.futures import ThreadPoolExecutor

    def fetch(start):
        end = min(start + block, size) - 1
        length = end - start + 1
        for attempt in range(5):
            result = subprocess.run([
                "curl", "-fsSL", "--proto", "=https", "--proto-redir", "=https",
                "--connect-timeout", "20", "--max-time", "600", "--range", f"{start}-{end}",
                "--max-filesize", str(length), url], stdout=subprocess.PIPE)
            if result.returncode == 0 and len(result.stdout) == length:
                return result.stdout
            time.sleep(2 ** attempt)
        raise RuntimeError(f"No se pudo descargar el tramo {start}-{end}")

    digest = hashlib.sha256()
    with ThreadPoolExecutor(max_workers=6) as pool:
        # Keep at most six chunks in memory, even with a slow first request.
        for start in range(0, size, block * 6):
            stop = min(size, start + block * 6)
            for data in pool.map(fetch, range(start, stop, block)):
                digest.update(data)
            print("Verificados", stop, "de", size, flush=True)
    if digest.hexdigest() != sha:
        raise ValueError("Archive download mismatch")


def publish(r, folder, dry):
    tag = r["tag_name"]
    iso, _, size, revision = plan(r)
    body = r["body"] or ""
    marker = f"<!-- ia-revision:{revision} -->"
    if marker in body and not dry:
        return
    target, checksum, sha = assemble(r, folder)
    if dry:
        return
    identifier = f"ayusos-rolling-{tag[1:]}-{sha[:12]}"
    url = f"https://archive.org/download/{identifier}/{iso}"
    endpoint = API + "/" + str(r["id"])
    if plan(gh(endpoint)) != plan(r):
        raise ValueError("Release changed during preparation")
    # Consultar el inventario antes de reintentar una publicación interrumpida.
    metadata = folder / "metadata.json"
    download(f"https://archive.org/metadata/{identifier}", metadata, 4 * 1024 * 1024)
    files = {f["name"]: f for f in json.loads(metadata.read_text()).get("files", [])}
    if iso not in files:
        upload(identifier, target, tag[1:])
    elif int(files[iso]["size"]) != size:
        raise ValueError("Existing public ISO differs in size")
    target.unlink()
    if checksum.name not in files:
        upload(identifier, checksum, tag[1:])
    for attempt in range(30):
        try:
            download(url+".sha256", folder/"sum", 512)
            if (folder/"sum").read_bytes() == checksum.read_bytes():
                break
        except subprocess.CalledProcessError:
            pass
        time.sleep(30)
    else:
        raise RuntimeError("Checksum not public yet")
    verify_archive(url, size, sha)
    current = gh(endpoint)
    if plan(current) != plan(r):
        raise ValueError("Release changed during upload")
    notes = re.sub(re.escape(BEGIN)+".*?"+re.escape(END), "", current["body"] or "", flags=re.S).rstrip()
    block = f"{BEGIN}\n## Descarga en Internet Archive\n\n[ISO completa]({url}) · [SHA-256]({url}.sha256)\n\n{marker}\n{END}"
    gh(endpoint, data={"body": notes+"\n\n"+block+"\n"})
    if block not in gh(endpoint)["body"]:
        raise RuntimeError("Link not confirmed")
    print("Verified public download", url)


if __name__ == "__main__":
    dry = "--check" in sys.argv
    releases = gh("--paginate", "--slurp", API+"?per_page=100")
    for page in releases:
        for release in page:
            if eligible(release) and (not dry or release["tag_name"] == "v1.5"):
                with tempfile.TemporaryDirectory() as tmp:
                    publish(release, Path(tmp), dry)
