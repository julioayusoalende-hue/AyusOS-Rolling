#!/bin/bash
set -Eeuo pipefail
test "$GITHUB_ACTIONS" = true
test "$GITHUB_REF" = refs/heads/ci/audit-scheduled-52863953258-v2
previous=2a8936f6f87a46bef06d2bb79a67679a3a457ff8
current=fb8f17857c2a732a40db606edbe2a37867595fb5
repo=https://github.com/julioayusoalende-hue/AyusOS-Rolling.git
base=https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Rolling
test "$(git ls-remote "$repo" refs/heads/pacman-repo | cut -f1)" = "$current"
pub=source/branding/packages/ayusos.asc
key=6CE1E4751A400903E43BE89C57F5D9D9BB75A13D
test "$(gpg --show-keys --with-colons "$pub"|awk -F: '$1=="fpr"&&!n++{print $10}')" = "$key"
pacman-key --add "$pub"; pacman-key --lsign-key "$key"
gpg --dearmor <"$pub" >public.gpg
git init -q --bare prior.git
git -C prior.git remote add origin "$repo"
git -C prior.git config remote.origin.promisor true
git -C prior.git config remote.origin.partialclonefilter blob:none
git -C prior.git fetch --depth 1 --filter=blob:none origin "$previous" "$current"
mkdir prior current
prior_fetch(){ git -C prior.git cat-file blob "$previous:x86_64/$1" >"prior/$1"; }
live_fetch(){ curl -fsSL --retry 5 "$base/$current/x86_64/$1" >"current/$1"; }
for f in ayusos.db ayusos.db.sig ayusos.files ayusos.files.sig input.lock; do prior_fetch "$f"; live_fetch "$f"; done
for d in prior current; do
  for f in ayusos.db ayusos.files; do gpgv --keyring "$PWD/public.gpg" "$d/$f.sig" "$d/$f"; done
  python - "$d" <<'PY'
import re,tarfile,sys,json
from pathlib import Path
d=Path(sys.argv[1]); found={}
with tarfile.open(d/'ayusos.db','r:*') as archive:
    for m in archive:
        if not m.name.endswith('/desc'): continue
        rows={}
        for entry in archive.extractfile(m.name).read().decode().strip().split('\n\n'):
            x=entry.splitlines(); rows[x[0].strip('%')]='\n'.join(x[1:])
        n,v,f,h=(rows[x] for x in ('NAME','VERSION','FILENAME','SHA256SUM'))
        assert n not in found and re.fullmatch(r'[A-Za-z0-9._+-]+\.pkg\.tar\.zst',f) and re.fullmatch('[a-f0-9]{64}',h)
        found[n]=(v,f,h)
assert set(found)=={'ayusos-apps','ayusos-branding','ayusos-control-center','ayusos-icons','limine-editor','limine-snapper-sync'}
(d/'inventory.json').write_text(json.dumps(found,sort_keys=True))
(d/'six.tsv').write_text(''.join(f'{n}\t{v}\t{f}\t{h}\n' for n,(v,f,h) in sorted(found.items())))
PY
  while IFS=$'\t' read -r n v f h; do
    if [[ $d == prior ]]; then prior_fetch "$f"; prior_fetch "$f.sig"; else live_fetch "$f"; live_fetch "$f.sig"; fi
    printf '%s  %s\n' "$h" "$d/$f" | sha256sum --strict -c -
    gpgv --keyring "$PWD/public.gpg" "$d/$f.sig" "$d/$f"
  done <"$d/six.tsv"
done
cat current/six.tsv
echo PUBLIC_SIX_SIGNED_SNAPSHOTS_PASS
python - <<'PY'
from pathlib import Path
a=Path('prior/input.lock').read_text().splitlines(); b=Path('current/input.lock').read_text().splitlines()
assert a[0]==b[0]=='6c9e2ec3ee5244c2d2100cb2e6826c6f50d44dee'
assert [x for x in a if not x.startswith('glibc ')]==[x for x in b if not x.startswith('glibc ')]
assert 'glibc 2.44+r95+ga19add984c22-1' in a and 'glibc 2.44+r118+gac9a357efef1-1' in b
assert any(x.endswith('|834321c7cf70277efcacb801f5830805a9855132') for x in b)
PY
echo LOCK_ONLY_GLIBC_CHANGED_PASS
# Exact scope of automatic publication, no history deletion.
python - <<'PY'
import json
from pathlib import Path
d=json.load(open('current/inventory.json'))
files=['x86_64/'+f for _,f,_ in d.values()]+['x86_64/'+f+'.sig' for _,f,_ in d.values()]+['x86_64/'+x for x in ['ayusos.db','ayusos.db.sig','ayusos.files','ayusos.files.sig','input.lock']]
Path('expected-paths').write_text('\n'.join(sorted(files))+'\n')
PY
git -C prior.git diff-tree --no-commit-id --name-only -r "$previous" "$current" | sort | diff -u expected-paths -
test "$(git -C prior.git diff-tree -r --diff-filter=D --name-only "$previous" "$current"|wc -l)" = 0
echo EXACT_SEVENTEEN_PATHS_PASS
mkdir unpack-prior unpack-current
while IFS=$'\t' read -r n v f h; do
  old=$(awk -F '\t' -v n="$n" '$1==n{print $2}' prior/six.tsv)
  oldfile=$(awk -F '\t' -v n="$n" '$1==n{print $3}' prior/six.tsv)
  test "$(vercmp "$v" "$old")" = 1
  echo "MONOTONIC $n $old -> $v"
  mkdir "unpack-prior/$n" "unpack-current/$n"
  bsdtar -xf "prior/$oldfile" -C "unpack-prior/$n"
  bsdtar -xf "current/$f" -C "unpack-current/$n"
done < current/six.tsv
python - <<'PY'
import os,stat,hashlib,collections,zipfile
from pathlib import Path
def pkginfo(p):
    d=collections.defaultdict(list)
    for line in p.read_text().splitlines():
        if ' = ' in line and not line.startswith('#'):
            k,v=line.split(' = ',1);d[k].append(v)
    return d
def files(root):
    d={}
    for path in root.rglob('*'):
        rel=str(path.relative_to(root))
        if rel in ('.PKGINFO','.BUILDINFO','.MTREE'):continue
        s=path.lstat();mode=stat.S_IMODE(s.st_mode)
        if path.is_symlink(): d[rel]=('link',mode,os.readlink(path),'link')
        elif path.is_file():
            h=hashlib.sha256(path.read_bytes()).hexdigest()
            with path.open('rb') as f: magic=f.read(4)
            d[rel]=('file',mode,h,'ELF' if magic==b'\x7fELF' else 'ZIP' if magic[:2]==b'PK' else 'DATA')
        elif path.is_dir(): d[rel]=('dir',mode,'','dir')
        else: raise AssertionError(rel)
    return d
a,b=Path('unpack-prior'),Path('unpack-current')
for old in sorted(a.iterdir()):
    new=b/old.name; x,y=pkginfo(old/'.PKGINFO'),pkginfo(new/'.PKGINFO')
    for k in sorted(set(x)|set(y)):
        if k not in ('pkgver','builddate','size','packager'):
            assert x[k]==y[k],(old.name,k,x[k],y[k])
    f,g=files(old),files(new)
    assert f.keys()==g.keys(),(old.name,sorted(f.keys()-g.keys()),sorted(g.keys()-f.keys()))
    changed=[]
    for p in f:
        assert f[p][:2]==g[p][:2],(old.name,p,f[p],g[p])
        if f[p]!=g[p]:
            changed.append(p); print('PAYLOAD_CHANGED',old.name,g[p][3],p,flush=True)
            if g[p][3]=='ZIP':
                try:
                    with zipfile.ZipFile(old/p) as l,zipfile.ZipFile(new/p) as r:
                        names_l=set(l.namelist());names_r=set(r.namelist())
                        print('ZIP_ENTRY_DIFF',old.name,p,'added',sorted(names_r-names_l),'removed',sorted(names_l-names_r),'changed',[n for n in sorted(names_l&names_r) if l.read(n)!=r.read(n)],flush=True)
                except zipfile.BadZipFile: pass
    print('PAYLOAD_SUMMARY',old.name,len(f),'paths',len(changed),'changed',flush=True)
    # Runtime mirror repair helpers and UI QML must remain exact if nonbinary:
    if old.name in ('ayusos-apps','ayusos-control-center'):
        for p in f:
            if f[p][-1]=='DATA' and (p.endswith('.py') or p.endswith('.qml') or 'software-check' in p or 'resolve-config' in p or '/build/version.tsv' in p):
                assert f[p]==g[p],(old.name,p,'runtime source drift')
PY
echo PACKAGE_CONTENT_STRUCTURE_AND_RUNTIME_SOURCE_PASS
# Nonbinary generated GRUB image must have exact decoded pixel content.
python - <<'PY'
from pathlib import Path
from PIL import Image,ImageChops
p="ayusos-branding/usr/share/ayusos-profile/usr/share/grub/themes/AyusOS/selected_c.png"
with Image.open(Path("unpack-prior")/p) as a, Image.open(Path("unpack-current")/p) as b:
    assert a.size==b.size,(a.size,b.size)
    x,y=a.convert("RGBA"),b.convert("RGBA")
    if x.tobytes()!=y.tobytes():
        d=ImageChops.difference(x,y)
        print("GRUB_PIXEL_DIFFERENCE",d.getbbox(),d.getextrema(),flush=True)
        raise AssertionError("generated GRUB image pixels changed")
    print("GRUB_GENERATED_IMAGE_EXACT_PIXELS_PASS",x.size,a.mode,b.mode,flush=True)
PY
# Verify actual ordinary update from old official signed snapshot via public HTTPS.
names=(ayusos-apps ayusos-branding ayusos-control-center ayusos-icons limine-editor limine-snapper-sync)
# Same known disposable Arch container adjustment as native publisher: test all documentation files.
sed -Ei '\@^[[:space:]]*NoExtract[[:space:]]*=.*usr/share/(doc|man)@d' /etc/pacman.conf
sed -i '/^\[cachyos\]$/i[ayusos]\nSigLevel = PackageRequired DatabaseRequired TrustedOnly\nServer = file://'"$PWD"'/prior\n' /etc/pacman.conf
pacman -Syu --noconfirm "${names[@]/#/ayusos/}"
pacman -Q "${names[@]}" | tee prior-installed
grep -Fxq 'ayusos-software|0.1.4' /usr/share/ayusos-software/build/version.tsv
sed -i "s@file://$PWD/prior@$base/pacman-repo/x86_64@" /etc/pacman.conf
test "$(git ls-remote "$repo" refs/heads/pacman-repo | cut -f1)" = "$current"
pacman -Syu --noconfirm
pacman -Q "${names[@]}" | tee installed
while IFS=$'\t' read -r n v f h;do grep -Fxq "$n $v" installed; printf '%s  %s\n' "$h" "/var/cache/pacman/pkg/$f"|sha256sum --strict -c -; done <current/six.tsv
grep -Fxq 'ayusos-software|0.1.4' /usr/share/ayusos-software/build/version.tsv
pacman -T 'ayusos-control-center>=1.0.0-13'
for name in "${names[@]}";do LC_ALL=C pacman -Qkk "$name" | tee integrity;grep -Eq 'total files, 0 altered files' integrity;done
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software timeout 20 ayusos-control-center --repair-official-mirrors --self-test
pacman -Dk
echo PUBLIC_ORDINARY_SIX_PACKAGE_UPGRADE_PASS
# Re-test actual installed revised local inventory / signed exact transaction regression.
id ayus-test >/dev/null 2>&1 || useradd -m ayus-test
mkdir -p alpm-evidence
chmod 755 alpm-evidence
doctor=/usr/lib/ayusos-control-center/doctor.py
held=$(mktemp -d)
mv "$doctor" "$held/doctor.py"
restore(){ mv -f "$held/doctor.py" "$doctor";rmdir "$held"; }
trap restore EXIT
bash test-only/tests/ayus_plan_real_lab.sh "$PWD/alpm-evidence" | tee alpm-evidence/console.log
for marker in AYUSOS_MISSING_SYSTEM_SYNC_DB_FRESH_SIGNED_PREVIEW_PASS AYUSOS_RESOLVED_CUSTOM_DB_AND_LOCAL_READ_FAILURE_PASS AYUSOS_POST_HOOK_PARTIAL_REPORTED AYUSOS_SAME_SIGNED_PLAN_MIRROR_RECOVERY_PASS AYUSOS_MIRRORS_EXHAUSTED_PRETRANSACTION_REPORTED;do grep -Fxq "$marker" alpm-evidence/console.log;done
test "$(git ls-remote "$repo" refs/heads/pacman-repo | cut -f1)" = "$current"
echo PUBLIC_SCHEDULED_ABI_REBUILD_AUDIT_PASS
