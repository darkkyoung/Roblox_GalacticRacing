"""Check exported road decks against the builder without requiring Blender on CI."""
import struct,zipfile,json,math,subprocess
from pathlib import Path
raw=subprocess.check_output(['.tools/luau','scripts/apex_s_export.luau'],text=True)
floors={}
for line in raw.splitlines():
 r=line.split()
 if r[0]=='TRACK': floor=floors[r[2]]=[]
 elif r[:3]==['QUAD','tarmac','floor']:
  v=list(map(float,r[3:]))
  floor.extend([tuple(v[k:k+3]) for k in (0,3,6,9)])
with zipfile.ZipFile('apex_s/art/ApexS-GLB.zip') as z:
 assert set(z.namelist())=={k+'.glb' for k in ('Cabin',*floors)} and z.testzip() is None
 for f in z.namelist():
  name=Path(f).stem
  a=z.read(f)
  magic,ver,sz,n,tag=struct.unpack_from('<5I',a)
  assert magic==0x46546c67 and ver==2 and sz==len(a)
  g=json.loads(a[20:20+n])
  assert not any('uri' in s for s in g['buffers'])
  assert not g.get('images')
  assert len(g['meshes'])>=12 and len(g['nodes'])>=12
  if name=='Cabin':continue
  deck=next(m for m in g['meshes'] if '| floor |' in m['name'])
  prim=deck['primitives'][0]
  p=g['accessors'][prim['attributes']['POSITION']]
  assert p['componentType']==5126
  v=g['bufferViews'][p['bufferView']]
  base=28+n+v.get('byteOffset',0)+p.get('byteOffset',0)
  assert g['accessors'][prim['indices']]['count']==len(floors[name])*3//2
  points=[struct.unpack_from('<3f',a,base+i*v.get('byteStride',12)) for i in range(p['count'])]
  assert all(any(math.dist(pt,v)<.001 for v in points) for pt in set(floors[name]))
  print('GLB',name,len(points),'surface vertices match the runtime deck within 0.001 stud')
assert Path('apex_s/art/ApexS.blend').stat().st_size>100000
