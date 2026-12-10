"""Candidate only, called after the original frozen Phase 1A regressions."""
from pathlib import Path as P
import subprocess as sp,json,xml.etree.ElementTree as E,tempfile,csv,io,hashlib,zipfile,struct
def run(*args,capture=False):
 print('$',*args,flush=True)
 return sp.run(list(map(str,args)),check=True,text=True,stdout=sp.PIPE if capture else None).stdout
def tool(x):return P('.tools')/x
scripts=list(sorted(P('candidate').rglob('*.luau')))
extras=[P('tests/foundry.luau'),P('scripts/motion_trials.luau'),P('scripts/artdump.luau')]
run(tool('stylua'),'--check','--syntax','Luau','candidate',*extras)
run(tool('luau-analyze'),*scripts,*extras)
for f in scripts+extras:
 with open('/dev/null','w') as sink:sp.run([tool('luau-compile'),f],stdout=sink,check=True)
run(tool('luau'),'tests/foundry.luau');run('python3','scripts/session_fixture.py')
samples=run(tool('luau'),'scripts/motion_trials.luau',capture=True);rows=list(csv.DictReader(io.StringIO(samples)));assert len(rows)==36
for r in rows:
 if r['course']=='Foundry':
  assert float(r['new_display_vel_error'])<.16*float(r['old_display_vel_error']),r
  assert float(r['peak_local_correction'])<1.5,r
  if r['scenario']=='drift':assert int(r['drift_ticks'])>=40
P('evidence/foundry-motion.csv').write_text(samples)
run('python3','scripts/make_candidate.py')
for ext in ['rbxl','rbxlx']:run(tool('rojo'),'build','foundry.project.json','-o','build/GalacticRacing-Foundry.'+ext)
xml=P('build/GalacticRacing-Foundry.rbxlx');rows={}
def walk(node,path=''):
 for item in node.findall('Item'):
  props={v.attrib['name']:v for v in item.find('Properties')};key=path+('.' if path else '')+props['Name'].text
  assert key not in rows,key
  if item.get('class') in ('Part','WedgePart'):assert 'CFrame' in props and len(props['CFrame'])==12
  src=props.get('Source');rows[key]=(item.get('class'),src.text if src is not None else None);walk(item,key)
walk(E.parse(xml).getroot())
with tempfile.TemporaryDirectory(dir='build') as td:
 out=P(td)/'decoded.json';run(tool('rbxmk'),'run','scripts/readplace.lua','build/GalacticRacing-Foundry.rbxl',out)
 binary={v['path']:(v['kind'],v.get('source')) for v in json.loads(out.read_text())}
 assert rows==binary
assert sorted(source for _,source in rows.values() if source is not None)==sorted(p.read_text() for p in scripts+list(P('src/shared').glob('*.luau')))
assert [v[0] for v in rows.values()].count('Script')==1 and [v[0] for v in rows.values()].count('LocalScript')==1
assert sum(k.endswith('.CandidateOnly') for k in rows)==2
print('PASS unique executable entry points, editor CFrames, binary and XML source parity;',len(rows),'instances')
with zipfile.ZipFile('art/Foundry-exports.zip') as z:
 assert z.testzip() is None
 for name in z.namelist():
  if not name.endswith('.glb'):continue
  data=z.read(name);magic,version,size,chunk,tag=struct.unpack_from('<5I',data)
  assert magic==0x46546c67 and version==2 and size==len(data) and tag==0x4e4f534a
  desc=json.loads(data[20:20+chunk]);assert desc['meshes'] and all('uri' not in b for b in desc['buffers'])
  assert all('POSITION' in p['attributes'] and 'NORMAL' in p['attributes'] and 'TEXCOORD_0' in p['attributes'] for m in desc['meshes'] for p in m['primitives'])
print('PASS self-contained GLB meshes, normals and UVs; Studio import not executed')
print('BLOCKED Studio F5, networked clients/devices, actual GPU performance, live Rojo sentinel and DataStore. No publish or purchase.')

# The existing push/PR workflow also gates the successor while preserving the historical checks above.
run("python3","scripts/check_meridian.py")
