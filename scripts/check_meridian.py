"""Meridian release gates, no engine emulation claim. Run from repository root."""
from pathlib import Path as P
import csv,io,json,struct,subprocess as sp,tempfile,zipfile,xml.etree.ElementTree as E,hashlib,math
def run(*cmd,capture=False):
 print('$',*map(str,cmd),flush=True)
 return sp.run(list(map(str,cmd)),check=True,text=True,stdout=sp.PIPE if capture else None).stdout
def tool(k):return P('.tools')/k
scripts=sorted(P('expanse').rglob('*.luau'))
xtra=sorted(P('scripts').glob('meridian*.luau'))+[P('tests/meridian.luau'),P('tests/chase_camera.luau'),P('tests/production.luau'),P('scripts/series_artdump.luau')]
run(tool('stylua'),'--check','--syntax','Luau','expanse',*xtra)
run(tool('luau-analyze'),*scripts,*xtra)
for p in scripts+xtra:sp.run([tool('luau-compile'),p],check=True,stdout=sp.DEVNULL)
run('sha256sum','-c','evidence/meridian-sha256.txt') # Retain the owner's previous trial.
run('sha256sum','-c','evidence/chase-camera-sha256.txt')
production=run(tool('luau'),'tests/production.luau',capture=True);print(production);P('evidence/grand-tour-replay.txt').write_text(production)
camera=run(tool('luau'),'tests/chase_camera.luau',capture=True)
camera+=run('python3','scripts/camera_fx_fixture.py',capture=True)
print(camera);P('evidence/chase-camera.txt').write_text(camera)
out=run(tool('luau'),'tests/meridian.luau',capture=True)+run(tool('luau'),'scripts/meridian_replay.luau',capture=True)+run('python3','scripts/meridian_room_fixture.py',capture=True)
print(out);assert P('evidence/meridian-runs.txt').read_text()==out, 'gameplay replay changed'
samples=run(tool('luau'),'scripts/meridian_motion.luau',capture=True);assert P('evidence/meridian-motion.csv').read_text()==samples, 'motion baseline changed'
rows=list(csv.DictReader(io.StringIO(samples)));assert len(rows)==36
current=[r for r in rows if r['course']=='Meridian'];assert len(current)==18
for r in current:
 assert float(r['new_display_vel_error'])<.16*float(r['old_display_vel_error']) and float(r['peak_local_correction'])<1.5,r
 if r['scenario']=='wall':assert int(r['wall_ticks'])>0
 if r['scenario']=='drift':assert int(r['drift_ticks'])>35
for ext in ['rbxl','rbxlx']:run(tool('rojo'),'build','series.project.json','-o','build/GalacticRacing-GrandTour.'+ext)
xml=P('build/GalacticRacing-GrandTour.rbxlx')
manifest={};poses={}
def visit(node,path=''):
 for item in node.findall('Item'):
  props={v.get('name'):v for v in item.find('Properties')};name=props['Name'].text
  key='.'.join(filter(None,[path,name]));assert key not in manifest
  if item.get('class') in ['Part','WedgePart','SpawnLocation']:
   cf=props['CFrame'];assert len(cf)==12 and 'Position' not in props
   poses[name]=[float(n.text) for n in cf]
  src=props.get('Source');manifest[key]=(item.get('class'),src.text if src is not None else None);visit(item,key)
visit(E.parse(xml).getroot());garage=json.loads(P('expanse/editor/TourGarage.model.json').read_text())
assert len(poses)==len(garage['Children'])
for o in garage['Children']:assert all(math.isclose(a,b,abs_tol=.0006) for a,b in zip(poses[o['Name']],o['Properties']['CFrame']))
with tempfile.TemporaryDirectory(dir='build') as td:
 f=P(td)/'check.json';run(tool('rbxmk'),'run','scripts/readplace.lua','build/GalacticRacing-GrandTour.rbxl',f)
 binary={r['path']:(r['kind'],r.get('source')) for r in json.loads(f.read_text())};assert manifest==binary
expected=scripts+list(P('src/shared').glob('*.luau'))+[P('candidate/shared')/(n+'.luau') for n in ['Fleet','DevStore','Predict','Presentation']]+[P('candidate/server/PrivateProfiles.luau')]
assert sorted(v[1] for v in manifest.values() if v[1])==sorted(p.read_text() for p in expected)
assert sum(k=='Script' for k,v in manifest.values())==sum(k=='LocalScript' for k,v in manifest.values())==1
with zipfile.ZipFile('expanse/art/Meridian-import.zip') as z:
 assert z.testzip() is None;assert set(z.namelist())=={'CopperMeridian.glb','Sable.glb','Tern.glb','Iris.glb','COL_Field.glb','brushed-roughness.png'}
 for n in z.namelist():
  if not n.endswith('.glb'):continue
  b=z.read(n);magic,version,size,chunk,tag=struct.unpack_from('<5I',b);assert magic==0x46546c67 and size==len(b) and version==2
  g=json.loads(b[20:20+chunk]);assert all('uri' not in v for v in g['buffers'])
  tris=0
  for m in g['meshes']:
   for prim in m['primitives']:
    assert {'POSITION','NORMAL','TEXCOORD_0'}.issubset(prim['attributes']);tris+=g['accessors'][prim['indices']]['count']//3
  assert 0<tris<45000;print('GLB triangles',n,tris)
arts=run('python3','scripts/tour_soundcheck.py',capture=True)+run('python3','scripts/tour_art_check.py',capture=True)+run('python3','scripts/tour_scene_fixture.py',capture=True)+run('python3','scripts/tour_fx_fixture.py',capture=True);print(arts);P('evidence/grand-tour-visuals.txt').write_text(arts)
print('PASS',len(expected),'source modules/scripts;',len(poses),'serialized garage transforms;',len(manifest),'matching binary/XML instances; 36 telemetry rows; Studio F5/multi/GPU/online services BLOCKED.')
