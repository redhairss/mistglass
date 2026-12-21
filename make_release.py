"""Gets a release ready: files.json (what the updater reads) and the zip. usage: make_release.py [--check]
The version comes from mistglass.lua, the notes from that version's lines in CHANGELOG.md.
A release needs the tag v<version> on the pushed commit, and BOTH files in dist/ attached."""
import hashlib,json,re,sys,zipfile
from pathlib import Path
here=Path(__file__).parent;root=here/'addon/mistglass'
version=re.search(r"addon\.version = '([\d.]+)'",(root/'mistglass.lua').read_text()).group(1)
part=re.search(r'^## '+re.escape(version)+r'\b.*?\n(.*?)(?=^## |\Z)',(here/'CHANGELOG.md').read_text(),re.S|re.M)
assert part,f'CHANGELOG.md has nothing about {version}'
for r in (here/'README.md',root/'README.md'):assert f'mistglass-{version}.zip' in r.read_text(),f'{r} names another version'
files={}
for p in sorted(root.rglob('*')):
    n=p.relative_to(root).as_posix()
    if p.is_dir() or n=='files.json':continue
    assert re.fullmatch(r'\w[\w./-]*',n,re.A) and '..' not in n,f'the updater refuses this name: {n}'
    b=p.read_bytes();files[n]=[len(b),hashlib.sha256(b).hexdigest()]
text=json.dumps({'version':version,'notes':re.findall(r'^- (.+)',part.group(1),re.M)[:5],'files':files},indent=0)+'\n'
if '--check' in sys.argv:
    assert (root/'files.json').read_text()==text,'files.json is out of date: run make_release.py';print('files.json is right');sys.exit()
(root/'files.json').write_text(text);dist=here/'dist';dist.mkdir(exist_ok=True);(dist/'files.json').write_text(text)
with zipfile.ZipFile(dist/f'mistglass-{version}.zip','w',zipfile.ZIP_DEFLATED) as z:
    for n in sorted([*files,'files.json']):z.write(root/n,'mistglass/'+n)
print(version,len(files),'files')
