"""Generate the editable Saffron terrain and previews directly from Luau.
blender -b -t 8 --python-exit-code 1 -P scripts/v020_art.py
"""
from pathlib import Path
from math import pi,cos,sin
from mathutils import Matrix,Vector
import tempfile
import bpy,subprocess,json,zipfile,sys,collections,itertools
bpy.ops.wm.read_factory_settings(use_empty=True)
out=Path('v020/art').resolve()
out.mkdir(exist_ok=True,parents=True)
s=bpy.context.scene
launch='launch' in sys.argv
quick='quick' in sys.argv or launch
review=out.parent.parent.parent/'v020_review'
if quick:review.mkdir(exist_ok=True)
def obj(k,data):
 o=bpy.data.objects.new(k,data)
 col.objects.link(o)
 return o
def mat(k,c,e=0):
 m=bpy.data.materials.new(k)
 m.use_nodes=True
 m.use_backface_culling=False
 base=m.node_tree.nodes.get('Principled BSDF')
 m.diffuse_color=tuple(max(.001,x)**2.2 for x in c)+(1,)
 base.inputs['Base Color'].default_value=m.diffuse_color
 base.inputs['Roughness'].default_value=.54 if k in ('rock','sand','crown') else .36
 if k in ('tarmac','sill','steel'):base.inputs['Metallic'].default_value=.26
 if e:
  base.inputs['Emission Color'].default_value=m.diffuse_color
  base.inputs['Emission Strength'].default_value=e
 return m
def start(name):
 global col,groups,mats
 col=bpy.data.collections.new(name)
 s.collection.children.link(col)
 groups=collections.defaultdict(lambda:[[],[]])
 mats={}
def face(g,c,points):
 v,f=groups[(g,c)]
 pts=list(dict.fromkeys([tuple(p) for p in points]))
 if len(pts)<3:return
 # Use the exact diagonal of the two runtime triangles on banked surfaces.
 if len(pts)==4 and g not in ('Structure','Hangar'):
  i=len(v)
  f.extend([(i+2,i+1,i),(i+3,i+2,i)] if g not in ('lid','cliff') else [(i,i+1,i+2),(i,i+2,i+3)])
 else:
  indices=tuple(range(len(v),len(v)+len(pts)))
  f.append(indices if g in ('Structure','Hangar','cliff','lid') else indices[::-1])
 v.extend(pts)
def xyz(p):return (p[0],-p[2],p[1])
def solid(g,c,origin,size,m,kind=None):
 def point(x,y,z):
  return xyz(origin+m@Vector((x*size[0]/2,y*size[1]/2,z*size[2]/2)))
 if kind:
  n=32 if g=='Hangar' else 12
  layers=16 if kind=='Ball' else 1
  def uv(i,j):
   a=j*pi*2/n
   b=i*pi/layers
   r=sin(b) if layers>1 else 1
   if layers>1 and i in (0,layers):r=0
   return point(cos(b),r*cos(a),r*sin(a))
  for j in range(n):
   for i in range(layers): face(g,c,[uv(i,j),uv(i+1,j),uv(i+1,j+1),uv(i,j+1)])
   if layers==1:
    face(g,c,[point(1,0,0),uv(0,j),uv(0,j+1)])
    face(g,c,[point(-1,0,0),uv(1,j+1),uv(1,j)])
 else:
  v=[point(*p) for p in itertools.product((-1,1),repeat=3)]
  for ix in ((0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)):face(g,c,[v[j] for j in ix])
def finish():
 for (g,c),(v,f) in groups.items():
  me=bpy.data.meshes.new(col.name+' | '+g+' | '+str(c))
  me.from_pydata(v,[],f)
  me.update()
  assert not me.validate()
  b=obj(me.name,me)
  me.materials.append(mats[c])
 if not quick:
  bpy.ops.object.select_all(action='DESELECT')
  for o in col.objects:o.select_set(True)
  bpy.ops.export_scene.gltf(filepath=str(out/(col.name+'.glb')),use_selection=True,export_format='GLB',export_yup=True,export_animations=False)
 print(col.name,len(groups),sum(len(x[1]) for x in groups.values()),flush=True)
 return col

cols=[]
raw=subprocess.check_output(['.tools/luau','scripts/v020_export.luau'],text=True)
stands=[]
tracks=[]
links=[]
features=[]
for line in raw.splitlines():
 r=line.split()
 tag,c=r[:2]
 if tag=='STAND':
  stands.append(list(map(float,r[1:])))
 elif tag=='TRACK':
  if tracks:cols.append(finish())
  start(r[2])
  tracks.append({})
  features.append([])
 elif tag=='COLOR':
  x=int(r[2])
  emission={'sign':2,'glow':2.8,'lamp':2.5,'boost':3.8,'hazard':2.6,'jump':2.2,'energy':2.8}
  mats[c]=mat(c,[(x>>i&255)/255 for i in (16,8,0)],emission.get(c,0))
 elif tag=='POINT':tracks[-1][int(c)]=list(map(float,r[2:10]))
 elif tag=='JUMP':features[-1].append(list(map(float,r[2:])))
 elif tag=='LINK':links.append(list(map(float,r[1:])))
 elif tag in ('BOX','BALL'):
  x,y,z,w,h,d,a,b=map(float,r[2:])
  solid('Structure',c,Vector((x,y,z)),(w,h,d),Matrix.Rotation(a,3,'Y')@Matrix.Rotation(b,3,'Z'),'Ball' if tag=='BALL' else None)
 elif tag=='QUAD':
  p=list(map(float,r[3:]))
  face(r[2],c,[xyz(p[j:j+3]) for j in (0,3,6,9)])
cols.append(finish())

with zipfile.ZipFile(out/'SaffronRift-v0.20-GLB.zip','w',zipfile.ZIP_DEFLATED) as z:
 glb=out/'Saffron.glb'
 z.write(glb,glb.name)
 glb.unlink()
for a in bpy.context.screen.areas:
 if a.type=='VIEW_3D':
  a.spaces.active.clip_end=50000
  a.spaces.active.region_3d.view_distance=2450
  a.spaces.active.shading.color_type='MATERIAL'
world=bpy.data.worlds.new("Dune haze")
s.world=world
world.use_nodes=True
world.node_tree.nodes['Background'].inputs[0].default_value=(.56,.72,.91,1)
world.node_tree.nodes['Background'].inputs[1].default_value=.77
bpy.ops.object.light_add(type="SUN",location=(80,60,1300))
sun=bpy.context.object
sun.data.energy=3.5
sun.data.color=(1.0,0.83,0.66)
sun.data.angle=.08
sun.rotation_euler=(.67,-.67,-.42)
s.render.engine='CYCLES'
s.cycles.samples=32
s.cycles.max_bounces=3
s.cycles.use_denoising=False
s.render.resolution_x=1120
s.render.resolution_y=630
s.render.resolution_percentage=100
s.render.image_settings.file_format='JPEG'
s.render.image_settings.quality=91
s.view_settings.look='AgX - Medium High Contrast'
def shot(name,p,q,lens):
 bpy.ops.object.camera_add(location=p)
 c=bpy.context.object
 s.camera=c
 c.name=name
 c.data.lens=lens
 c.data.clip_end=20000
 c.rotation_euler=(Vector(q)-Vector(p)).to_track_quat('-Z','Y').to_euler()
 s.render.filepath=str(out/(name+'-v0.20.jpg'))
 bpy.ops.render.render(write_still=True)
for d,look,alt,title in [(3410,3680,26,'Solar'),(6600,6900,42,'Vault'),(4350,4600,26,'Spillway'),(8290,240,19,'Port'),(740,960,9,'Transit'),(1160,1460,18,'Salt'),(2260,2470,16,'Rift')]:
 a=tracks[0][d]
 b=tracks[0][look]
 shot(title,xyz([a[0],a[1]+alt,a[2]]),xyz([b[0],b[1]+6,b[2]]),22)
shot('SaffronRift',(500,2480,3130),(-80,70,150),25)
s.render.filepath='//SaffronRift-v0.20.jpg'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'SaffronRift-v0.20.blend'),compress=True)
