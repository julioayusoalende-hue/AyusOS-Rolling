#!/bin/bash
set -euo pipefail
test -f /.dockerenv
sed -i '/^\[options\]/a DisableSandboxNetwork' /etc/pacman.conf
pacman -Syu --needed --noconfirm base-devel python
useradd -m builder
cd /home/builder
mkdir -p stage/apps
bsdtar -C stage/apps -xf /published/ayusos-apps-*.pkg.tar.zst
unlink stage/apps/usr/share/arch-update/lib/review.py
cp stage/apps/.PKGINFO original
mv stage/apps/.INSTALL ayusos-apps.install
python - <<'PY'
from pathlib import Path
import re
root=Path("stage/apps")
info=(root/".PKGINFO").read_text().splitlines()
for key,field in [('depend','depends'),('optdepend','optdepends'),('provides','provides'),('replaces','replaces')]:
    vals=[l.split(' = ',1)[1] for l in info if l.startswith(key+' = ')]
    if key=='depend':
        for v in ('ayusos-branding','ayusos-control-center>=1.0.0-9','libnotify'):
            vals.remove(v)
    Path('stage/apps.'+field).write_text(''.join(v+'\n' for v in vals))
for name in ('.PKGINFO','.BUILDINFO','.MTREE'):
    (root/name).unlink()
recipe=Path('/source/branding/packages/PKGBUILD').read_text().split('package_ayusos-branding()')[0]
recipe=recipe.replace('pkgname=(ayusos-apps ayusos-branding)','pkgname=ayusos-apps').replace('package_ayusos-apps()', 'package()').replace('pkgrel=1','pkgrel=1.'+__import__('os').environ['SUFFIX'])
Path('PKGBUILD').write_text(recipe)
PY
chown -R builder /home/builder /out
runuser -u builder -- env AYUSOS_PACKAGE_VERSION=2026.12.27.5 AYUSOS_PACKAGE_STAGE="$PWD/stage" PKGDEST=/out makepkg --nodeps --noconfirm
mkdir check
bsdtar -C check -xf /out/ayusos-apps*.zst
bash /source/tests/legacy-review.sh check
diff -ru --no-dereference --exclude=arch-update stage/apps/usr check/usr
python - <<'PY'
from pathlib import Path
from hashlib import sha256
def manifest(root):
    return {str(f.relative_to(root)): (f.readlink() if f.is_symlink() else sha256(f.read_bytes()).digest())
            for n in ['usr','etc'] for f in (root/n).rglob('*') if f.is_symlink() or f.is_file()}
a,b=map(manifest,map(Path,['stage/apps','check']))
assert b.pop('usr/share/arch-update/lib/review.py')==Path('../../../lib/ayusos/software-review.py')
for script in ("transition","orphan_packages","flatpak_unused_packages","packages_cache","pacnew_files","kernel_reboot","restart_services"):
    b.pop("usr/share/arch-update/lib/"+script+".sh")
assert a==b
for key in ("depend","optdepend","provides","replaces","conflict"):
    def meta(p): return sorted(l for l in Path(p).read_text().splitlines() if l.startswith(key+" = "))
    assert meta("original")==meta("check/.PKGINFO"), key
assert Path('ayusos-apps.install').read_bytes()==Path('check/.INSTALL').read_bytes()
print('ONLY_TRANSITION_BRIDGE_ADDED')
PY
