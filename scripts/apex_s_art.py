"""Blender 4.3, no external geometry. Build editable models, GLBs and contact views."""
from pathlib import Path
from math import pi,cos,sin
from mathutils import Matrix,Vector
import bpy,subprocess,json,zipfile,sys,collections,itertools
bpy.ops.wm.read_factory_settings(use_empty=True)
out=Path('apex_s/art').resolve()
s=bpy.context.scene
quick='quick' in sys.argv
def obj(k,data):
 o=bpy.data.objects.new(k,data)
 col.objects.link(o)
 return o
def mat(k,c,e=0):
 m=bpy.data.materials.new(k)
 m.use_nodes=True
 base=m.node_tree.nodes.get('Principled BSDF')
 m.diffuse_color=tuple(max(.001,x)**2.2 for x in c)+(1,)
 base.inputs['Base Color'].default_value=m.diffuse_color
 base.inputs['Roughness'].default_value=.39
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
 f.append(tuple(range(len(v),len(v)+len(pts))))
 v.extend(pts)
def xyz(p):return (p[0],-p[2],p[1])
def solid(g,c,origin,size,m,kind=None):
 def point(x,y,z):
  return xyz(origin+m@Vector((x*size[0]/2,y*size[1]/2,z*size[2]/2)))
 if kind:
  n=32 if g=='Cabin' else 12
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
start('Cabin')
for o in json.load(open('apex_s/editor/Cabin.model.json'))['Children']:
 v=o['Properties']
 if 'Transparency' in v:continue
 k=tuple(v['Color'])+(v['Material'],)
 if k not in mats:mats[k]=mat(o['Name'],k[:3],3 if k[-1]=='Neon' else .35 if o['Name'].startswith(('Planet','Satellite')) else 0)
 a=v['CFrame']
 solid('Cabin',k,Vector((a[0]-16000,a[1],a[2])),v['Size'],Matrix((a[3:6],a[6:9],a[9:])),v.get('Shape'))
for o in json.load(open('apex_s/editor/Cabin.model.json'))['Children']:
 for display in o.get('Children',[]):
  if display['ClassName']!='SurfaceGui':continue
  v=o['Properties']
  x,y,z=v['CFrame'][:3]
  f=bpy.data.curves.new('Type','FONT')
  f.body=display['Children'][0]['Properties']['Text']
  f.align_x='CENTER'; f.align_y='CENTER'
  f.font=bpy.data.fonts.load('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf')
  obj0=obj(o['Name']+' title',f)
  obj0.rotation_euler=(pi/2,0,0)
  obj0.location=(x-16000,-z-v['Size'][2]/2-.03,y)
  obj0.data.materials.append(mat('Display',(.87,.98,1),2))
  bpy.context.view_layer.update()
  f.size*=v['Size'][0]*.78/obj0.dimensions.x
  bpy.ops.object.select_all(action='DESELECT')
  obj0.select_set(True)
  bpy.context.view_layer.objects.active=obj0
  bpy.ops.object.convert(target='MESH')
cols=[finish()]
raw=subprocess.check_output(['.tools/luau','scripts/apex_s_export.luau'],text=True)
tracks=[]
for line in raw.splitlines():
 r=line.split()
 tag,c=r[:2]
 if tag=='TRACK':
  if tracks:cols.append(finish())
  start(r[2])
  tracks.append([])
 elif tag=='COLOR':
  x=int(r[2])
  mats[c]=mat(c,[(x>>i&255)/255 for i in (16,8,0)],2.4 if c in ('sign','glow','lamp') else 0)
 elif tag=='POINT':tracks[-1].append(list(map(float,r[1:])))
 elif tag=='BOX':
  x,y,z,w,h,d,a,b=map(float,r[2:])
  solid('Structure',c,Vector((x,y,z)),(w,h,d),Matrix.Rotation(a,3,'Y')@Matrix.Rotation(b,3,'Z'))
 elif tag=='QUAD':
  p=list(map(float,r[3:]))
  face(r[2],c,[xyz(p[j:j+3]) for j in ([0,3,6,9] if r[2] in ('cliff','lid') else [9,6,3,0])])
cols.append(finish())
if not quick:
 with zipfile.ZipFile(out/'ApexS-GLB.zip','w',zipfile.ZIP_DEFLATED) as z:
  for co in cols:
   p=out/(co.name+'.glb')
   z.write(p,p.name)
   p.unlink()
 bpy.ops.object.select_all(action='DESELECT')
 for i,co in enumerate(cols):
  for o in co.objects:o.location.x+=i*6200
 for a in bpy.context.screen.areas:
  if a.type=='VIEW_3D':
   a.spaces.active.clip_end=50000
   a.spaces.active.region_3d.view_distance=67
   a.spaces.active.shading.color_type='MATERIAL'
 bpy.context.preferences.filepaths.save_version=0
 bpy.ops.wm.save_as_mainfile(filepath=str(out/'ApexS.blend'),compress=True)
 for i,co in enumerate(cols):
  for o in co.objects:o.location.x-=i*6200
start('Exhibition')
s.render.engine='CYCLES'
s.cycles.samples=4 if quick else 36
s.cycles.max_bounces=2
s.cycles.use_denoising=False
s.render.resolution_x=1600
s.render.resolution_y=900
s.render.resolution_percentage=45 if quick else 100
s.render.image_settings.file_format='JPEG'
s.render.image_settings.quality=93
s.world=bpy.data.worlds.new('Ambient')
s.world.color=(.55,.65,.88)
cam=obj('Camera',bpy.data.cameras.new('Prime'))
s.camera=cam
cam.data.clip_end=25000
def aim(o,p,q):
 o.location=p
 o.rotation_euler=(Vector(q)-Vector(p)).to_track_quat('-Z','Y').to_euler()
def light(p,t,e,color):
 l=obj('Studio',bpy.data.lights.new('Lamp',t))
 l.data.energy=e
 l.data.color=color
 if t=='AREA':l.data.shape='DISK';l.data.size=14
 aim(l,p,(0,0,0))
 return l
key=light((9,-8,16),'SUN',3.4,(1,.88,.74))
key.data.angle=.13
a=light((-17,-1,19),'AREA',6300,(.42,.91,1))
b=light((17,-1,19),'AREA',6400,(1,.68,.37))
f=light((0,-17,16),'AREA',6800,(.9,1,1))
with bpy.data.libraries.load(str(Path('airframes/art/Airframes.blend').resolve()),link=False) as (src,dst):
 dst.collections=['Sable','Iris','Manta','Anvil']
ships=dst.collections
for cc in ships:s.collection.children.link(cc)
def ship(j,x,y,z,rot,scale):
 root=next(o for o in ships[j].objects if not o.parent)
 root.location=(x,y,z)
 root.rotation_euler.z=rot
 root.scale=(scale,scale,scale)
for i,co in enumerate(cols):
 for cc in cols:cc.hide_render=cc!=co
 if i==0:
  s.cycles.samples=4 if quick else 48
  ship(0,-19,9,4.4,2.65,1.47)
  ship(1,19,9,4.6,3.8,1.48)
  ships[2].hide_render=ships[3].hide_render=True
  cam.data.lens=16
  aim(cam,(0,-24,9),(0,7.5,9))
 else:
  for l in (a,b,f):l.hide_render=True
  s.cycles.samples=4 if quick else 24
  cam.data.lens=25
  key.data.energy=4.8
  p=tracks[i-1][[0,13,104,164][i]]
  x,y,z,dx,dz=p
  for j,delta in enumerate((0,0,1,2)):
   ships[j].hide_render=False
   X,Y,Z,A,B=tracks[i-1][[0,13,104,164][i]+delta]
   e=[0,8,-7,5][j]
   if j==1: X+=A*8;Z+=B*8;Y+=.4
   ship(j,X-e*B,-Z-e*A,Y+2.4,__import__('math').atan2(-A,-B),1)
  aim(cam,(x-dx*15,-z+dz*15,y+9),(x+dx*24,-z-dz*24,y+1))
 s.render.filepath=str((out.parent.parent.parent if quick else out)/(co.name+'.jpg'))
 bpy.ops.render.render(write_still=True)
