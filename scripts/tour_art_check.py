"""Read exported GLBs, embedded data and geometry, independently of the exporter."""
import struct,json,zipfile
from pathlib import Path
for k in ['Loop','Metro','Fjord']:
 d=Path('production/art')/k
 with zipfile.ZipFile(d/'Import.zip') as z:
  assert z.testzip() is None and set(z.namelist())=={k+'.glb','COL_Field.glb','Sable.glb','Iris.glb','Tern.glb','Manta.glb','Vector.glb','Anvil.glb','brushed-roughness.png'}
  hulls=set();out={}
  for n in sorted(z.namelist()):
   if n.endswith('png'):continue
   b=z.read(n);magic,v,size,l,tag=struct.unpack_from('<5I',b)
   assert magic==0x46546c67 and v==2 and size==len(b) and tag==0x4e4f534a
   a=json.loads(b[20:20+l]);assert all('uri' not in buf for buf in a['buffers'])
   total=0
   for m in a['meshes']:
    for p in m['primitives']:
     assert {'NORMAL','POSITION','TEXCOORD_0'}<=set(p['attributes']);total+=a['accessors'][p['indices']]['count']//3
   assert 0<total<48000;out[n]=total
   if n not in (k+'.glb','COL_Field.glb'):hulls.add(b[20+l:])
  assert len(hulls)==6
  print(k,'GLB triangles',out)
 # 15 x 11 terrain tiles; verify the worst number of visible terrain triangles across all observer buckets.
peak=max(sum(2*(8 if (d:=max(abs(x-cx),abs(z-cz)))<=1 else 4 if d<=2 else 2 if d<=4 else 1)**2 for x in range(15) for z in range(11)) for cx in range(15) for cz in range(11))
print('Steady LOD maximum terrain triangles',peak,'tiles',165)
