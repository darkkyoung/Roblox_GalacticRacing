"""Reproduce the live Luau environment as editable Blender models and GLBs.

Run blender -b -t 8 --python-exit-code 1 -P scripts/v016_art.py -- final
from the repository root. Requires Blender 4.3, ImageMagick convert,
DejaVu Sans Bold, the existing ship library and .tools/luau.
Other modes: assets (geometry only), quick (proofs), launch (HUD background).
"""
from pathlib import Path
from math import pi,cos,sin
from mathutils import Matrix,Vector
import tempfile
import bpy,subprocess,json,zipfile,sys,collections,itertools
bpy.ops.wm.read_factory_settings(use_empty=True)
out=Path('v016/art').resolve()
out.mkdir(exist_ok=True,parents=True)
s=bpy.context.scene
launch='launch' in sys.argv
quick='quick' in sys.argv or launch
review=out.parent.parent.parent/'v016_review'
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

def sky_window(panes):
 # The exact same Luau pixel generator runs in Studio. This is a lossless
 # container conversion only, with no downloaded art or uploaded texture IDs.
 with tempfile.TemporaryDirectory() as temp:
  path=Path(temp)/'OrbitalPanorama.png'
  stream=subprocess.check_output(['.tools/luau','scripts/v016_sky.luau'])
  subprocess.run(['convert','ppm:-',str(path)],input=stream,check=True)
  image=bpy.data.images.load(str(path))
  image.pack()
  image.filepath='//OrbitalPanorama.png'
 quad=bpy.data.meshes.new('Hangar | Atmospheric window')
 coords,faces,uvs=[],[],[]
 for i,v in enumerate(panes):
  a=v['CFrame']
  pos=Vector((a[0]-16000,a[1],a[2]))
  m=Matrix((a[3:6],a[6:9],a[9:]))
  w,h,d=v['Size']
  for u,t in [(0,0),(1,0),(1,1),(0,1)]:
   coords.append(xyz(pos+m@Vector(((u-.5)*w,(t-.5)*h,d/2))))
   id=v['face']
   uvs.append(((id%8+.004+u*.992)/8,1-(id//8+.008+(1-t)*.984)/16))
  faces.append(tuple(range(i*4,i*4+4)))
 quad.from_pydata(coords,[],faces)
 uv=quad.uv_layers.new()
 for i,p in enumerate(uvs):uv.data[i].uv=p
 quad.update()
 window=obj(quad.name,quad)
 surface=mat('Nebula',(.001,.001,.001),1.45)
 nodes=surface.node_tree.nodes
 bsdf=nodes['Principled BSDF']
 bsdf.inputs['Roughness'].default_value=1
 bsdf.inputs['Specular IOR Level'].default_value=0
 sky=nodes.new('ShaderNodeTexImage')
 sky.image=image
 sky.location=(-440,50)
 surface.node_tree.links.new(sky.outputs['Color'],bsdf.inputs['Emission Color'])
 window.data.materials.append(surface)

def label(o,display):
 v=o['Properties']
 x,y,z=v['CFrame'][:3]
 f=bpy.data.curves.new('Type','FONT')
 f.body=display['Children'][0]['Properties']['Text']
 f.align_x='CENTER'; f.align_y='CENTER'
 f.font=font
 title=obj(o['Name']+' title',f)
 front=display['Properties']['Face']=='Front'
 title.rotation_euler=(pi/2,0,pi if front else 0)
 title.location=(x-16000,-z+(1 if front else -1)*(v['Size'][2]/2+.03),y)
 title.data.materials.append(mat('Display',(.87,.98,1),2))
 bpy.context.view_layer.update()
 f.size*=min(v['Size'][0]*.84/title.dimensions.x,v['Size'][1]*.66/max(.1,title.dimensions.y))
 bpy.ops.object.select_all(action='DESELECT')
 title.select_set(True)
 bpy.context.view_layer.objects.active=title
 bpy.ops.object.convert(target='MESH')

start('Hangar')
font=bpy.data.fonts.load('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf')
panes=[]
for o in json.load(open('v016/editor/Hangar.model.json'))['Children']:
 v=o['Properties']
 if o['Name'].startswith('Galaxy'):
  v['face']=int(o['Name'][-3:]); panes.append(v)
  continue
 if o['Name'].startswith('Sketch_') or v.get('Transparency',0)>=1:continue
 k=tuple(v['Color'])+(v['Material'],v.get('Transparency',0))
 if k not in mats:
  m=mat(o['Name'],k[:3],3 if k[3]=='Neon' else 0)
  bs=m.node_tree.nodes['Principled BSDF']
  if k[3]=='Metal':bs.inputs['Metallic'].default_value=.38
  if k[4]>0:bs.inputs['Alpha'].default_value=1-k[4]
  mats[k]=m
 a=v['CFrame']
 solid('Hangar',k,Vector((a[0]-16000,a[1],a[2])),v['Size'],Matrix((a[3:6],a[6:9],a[9:])),v.get('Shape'))
 for display in o.get('Children',[]):
  if display['ClassName']=='SurfaceGui':label(o,display)
assert len(panes)==112
sky_window(panes)
cols=[finish()]
raw=subprocess.check_output(['.tools/luau','scripts/v016_export.luau'],text=True)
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
 elif tag=='MOVER':
  x,y,z,radius=map(float,r[1:])
  for color,offset,height,rim in [('sill',4.9,11.8,radius),('hazard',3.4,2.4,radius+.12),('sign',7.8,.65,radius+.11),(['cargo','boost','ice'][len(tracks)-1],9.6,1.4,radius+.15),('steel',13.5,5.5,1.1)]:
   solid('Structure',color,Vector((x,y+offset,z)),(height,2*rim,2*rim),Matrix.Rotation(pi/2,3,'Z'),'Cylinder')
 elif tag=='BOX':
  x,y,z,w,h,d,a,b=map(float,r[2:])
  solid('Structure',c,Vector((x,y,z)),(w,h,d),Matrix.Rotation(a,3,'Y')@Matrix.Rotation(b,3,'Z'))
 elif tag=='QUAD':
  p=list(map(float,r[3:]))
  face(r[2],c,[xyz(p[j:j+3]) for j in (0,3,6,9)])
cols.append(finish())
assert len(stands)==6
if not quick:
 with zipfile.ZipFile(out/'GalacticRacing-v0.16-GLB.zip','w',zipfile.ZIP_DEFLATED) as z:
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
   a.spaces.active.region_3d.view_distance=100
   a.spaces.active.shading.color_type='MATERIAL'
 bpy.context.preferences.filepaths.save_version=0
 bpy.ops.wm.save_as_mainfile(filepath=str(out/'GalacticRacing-v0.16.blend'),compress=True)
 for i,co in enumerate(cols):
  for o in co.objects:o.location.x-=i*6200

# Presentation only: six existing ships, exhaust sheaths, a film camera and lights.
# The exported meshes above remain free of cameras, test traffic and VFX.
start('Exhibition')
s.render.engine='CYCLES'
s.cycles.max_bounces=1
s.cycles.use_denoising=False
s.cycles.sample_clamp_indirect=1.4
s.render.resolution_x=1600
s.render.resolution_y=900
s.render.resolution_percentage=48 if quick and not launch else 90
s.render.image_settings.file_format='JPEG'
s.render.image_settings.quality=94
s.view_settings.view_transform='AgX'
s.view_settings.look='AgX - Medium High Contrast'
s.world=bpy.data.worlds.new('Horizon')
s.world.use_nodes=True
s.world.cycles.sampling_method='MANUAL'
s.world.cycles.sample_map_resolution=128
env=s.world.node_tree
horizon=env.nodes.new('ShaderNodeMixRGB')
height=env.nodes.new('ShaderNodeSeparateXYZ')
span=env.nodes.new('ShaderNodeMath')
span.operation='MULTIPLY'
span.inputs[1].default_value=1.65
span.use_clamp=True
env.links.new(env.nodes.new('ShaderNodeTexCoord').outputs['Normal'],height.inputs[0])
env.links.new(height.outputs[2],span.inputs[0])
env.links.new(span.outputs[0],horizon.inputs[0])
env.links.new(horizon.outputs[0],env.nodes['Background'].inputs[0])

s.use_nodes=True
comp=s.node_tree
comp.nodes.clear()
picture=comp.nodes.new('CompositorNodeRLayers')
s.view_layers[0].use_pass_mist=True
s.world.mist_settings.start=45
s.world.mist_settings.depth=530
s.world.mist_settings.falloff='LINEAR'
fog=comp.nodes.new('CompositorNodeMath')
fog.operation='MULTIPLY'
comp.links.new(picture.outputs['Mist'],fog.inputs[0])
mix=comp.nodes.new('CompositorNodeMixRGB')
comp.links.new(fog.outputs[0],mix.inputs[0])
comp.links.new(picture.outputs['Image'],mix.inputs[1])
bloom=comp.nodes.new('CompositorNodeGlare')
bloom.glare_type='FOG_GLOW'
bloom.threshold=1.85
bloom.quality='HIGH'
bloom.size=6 if quick else 7
bloom.mix=-.25
# Filter subpixel variation in the glossy deck, preserving the bright edge cues.
blur=comp.nodes.new('CompositorNodeBlur')
blur.filter_type='GAUSS'
blur.size_x=2
blur.size_y=2
comp.links.new(mix.outputs[0],blur.inputs[0])
combine=comp.nodes.new('CompositorNodeMixRGB')
combine.inputs[0].default_value=.6
comp.links.new(mix.outputs[0],combine.inputs[1])
comp.links.new(blur.outputs[0],combine.inputs[2])
comp.links.new(combine.outputs[0],bloom.inputs[0])
comp.links.new(bloom.outputs[0],comp.nodes.new('CompositorNodeComposite').inputs[0])
cam=obj('Camera',bpy.data.cameras.new('Prime'))
s.camera=cam
cam.data.clip_end=25000

def aim(o,p,q,roll=0):
 o.location=p
 m=(Vector(q)-Vector(p)).to_track_quat('-Z','Y').to_matrix()
 o.rotation_euler=(m @ Matrix.Rotation(roll,3,'Z')).to_euler()

def light(p,t,e,color,focus=(0,0,0),size=14):
 l=obj('Light',bpy.data.lights.new('Light',t))
 l.data.energy=e
 l.data.color=color
 if t=='AREA':l.data.shape='DISK';l.data.size=size
 aim(l,p,focus)
 return l

key=light((9,-8,16),'SUN',3.4,(1,.88,.74))
key.data.angle=.11
fill=light((0,-15,17),'AREA',2100,(.72,.91,1),size=16)
fill.hide_render=True
fixtures=[]
for x in (-26,26):
 for y in (-16,13,42):
  fixtures.append(light((x,y,36),'AREA',17300,(.7,.87,1),(x*.9,y,1),23))
  fixtures.append(light((x*.7,y,8),'AREA',1450,(1,.66,.39),(x*1.2,y,1),16))
fixtures.extend([
 light((0,-24,23),'AREA',17400,(.85,.94,1),size=28),
 light((0,61,15),'AREA',22400,(.46,.83,1),(0,18,1),size=35),
])

order=['Sable','Iris','Tern','Manta','Vector','Anvil']
with bpy.data.libraries.load(str(Path('airframes/art/Airframes.blend').resolve()),link=False) as (src,dst):
 dst.collections=order.copy()
ships=dst.collections
for cc in ships:s.collection.children.link(cc)
roots=[next(o for o in cc.objects if not o.parent) for cc in ships]

def flame(socket,c,length,r):
 m=mat('Plasma',c,10)
 curve=bpy.data.curves.new('Wake','CURVE')
 curve.dimensions='3D'
 curve.bevel_depth=r
 curve.bevel_resolution=3
 path=curve.splines.new('POLY')
 rings=[(0,.78),(.12,1),(.21,.68),(.35,.64),(.45,.47),(.73,.22),(1,.01)]
 path.points.add(len(rings)-1)
 for p,(d,rad) in zip(path.points,rings):
  p.co=(0,-length*d,0,1)
  p.radius=rad
 curve.materials.append(m)
 plume=obj('Plume',curve)
 plume.parent=socket.parent
 plume.location=socket.location
 plume.visible_shadow=False
 return plume

plumes=[]
for j,cc in enumerate(ships):
 for port in cc.objects:
  if '.Jet.' not in port.name:continue
  dye=[(.19,.8,1),(1,.45,.19),(.22,.66,1),(.12,1,.66),(.68,1,.2),(1,.33,.1)][j]
  plumes.append((j,flame(port,dye,10.3 if j==0 else 4.1,.43 if j==0 else .32)))

# Ship placement uses exact stations and deck banking. Cameras are expository.
def pose(k,d,side):
 if d<0:
  x,y,z,a,b,grade,roll,half=tracks[k][0]
  x+=d*a
  z+=d*b
 else:
  x,y,z,a,b,grade,roll,half=tracks[k][d]
 for lip,lane,width,gap,length,rise in features[k]:
  if abs(side-lane)>width/2:continue
  if lip-length<=d<=lip:
   f=(d-lip+length)/length
   y+=rise*f*f
   grade+=rise*2*f/length
  elif lip<d<lip+gap:
   t=(d-lip)/gap
   y+=rise*(1-t)+35*t*(1-t)
   grade+=(35*(1-2*t)-rise)/gap
 location=Vector((x-side*b,-z-side*a,y+roll*side+2.4))
 tangent=Vector((a,-b,grade)).normalized()
 right=Vector((-b,-a,roll))
 up=right.cross(tangent).normalized()
 return location,Matrix((tangent.cross(up),tangent,up)).transposed()

def preview(index,d,side,relative,back=19,lift=7,offset=0,pitch=0,bank=0,lens=25):
 colors=[
  ((.99,.52,.31),(.1,.28,.5),(1,.85,.71)),
  ((.17,.25,.47),(.024,.033,.15),(.98,.62,.43)),
  ((.48,.78,1.1),(.03,.16,.43),(.9,.96,1)),
 ]
 low,sky,sun=colors[index]
 horizon.inputs[1].default_value=(*low,1)
 horizon.inputs[2].default_value=(*sky,1)
 fog.inputs[1].default_value=.27
 mix.inputs[2].default_value=(*low,1)
 key.data.color=sun
 key.data.energy=[7.65,3.25,5.7][index]
 for l in fixtures:l.hide_render=True
 for cc in ships:cc.hide_render=True
 for j,dist,lateral in [(0,0,side)]+relative:
  ships[j].hide_render=False
  x,r=pose(index,d+dist,lateral)
  roots[j].matrix_world=Matrix.Translation(x)@r.to_4x4()
 for j,plume in plumes:plume.hide_render=ships[j].hide_render
 x,r=pose(index,d,side)
 cam.data.lens=lens
 p=x+r@Vector((offset,-back,lift))
 q=x+r@Vector((0,24,pitch))
 aim(cam,p,q,bank)
 keypos=r@Vector((-10,-8,13))
 fill.hide_render=False
 fill.data.energy=1750 if index==1 else 700
 aim(fill,x+r@Vector((4,-8,12)),x)
 aim(key,keypos,(0,0,0))

def lobby():
 for b in fixtures:b.hide_render=False
 for j,p in plumes:p.hide_render=True
 key.data.energy=0
 fill.hide_render=True
 horizon.inputs[1].default_value=(.09,.13,.22,1)
 horizon.inputs[2].default_value=(.09,.13,.22,1)
 fog.inputs[1].default_value=0
 for j,(x,y,z,yaw,scale) in enumerate(stands):
  ships[j].hide_render=False
  roots[j].matrix_world=Matrix.Translation((x-16000,-z,y))@Matrix.Rotation(yaw,4,'Z')@Matrix.Scale(scale,4)
 cam.data.lens=14
 aim(cam,(0,-43,10),(0,34,13))

def render(i,name):
 for j,cc in enumerate(cols):cc.hide_render=i!=j
 s.cycles.samples=18 if launch else 5 if quick else (28 if i==0 else 21)
 s.render.filepath=str((review if quick else out)/(name+'.jpg' if quick else name+'-v0.16.jpg'))
 bpy.ops.render.render(write_still=True)



# Playable viewpoints. The grid and garage plate are optional HUD backgrounds.
def jumpview(index):
 preview(index,100,0,[])
 a,y,z,dx,dz,grade=links[index]
 x=Vector((a,-z,y+2.6))
 tangent=Vector((dx,-dz,grade)).normalized()
 right=Vector((-dz,-dx,0))
 up=right.cross(tangent).normalized()
 r=Matrix((tangent.cross(up),tangent,up)).transposed()
 roots[0].matrix_world=Matrix.Translation(x)@r.to_4x4()
 cam.data.lens=21
 aim(cam,x+r@Vector((-6,-22,6)),x+r@Vector((4,38,-7)),.075)
 aim(fill,x+r@Vector((7,2,10)),x)
 aim(key,r@Vector((-12,-12,15)),(0,0,0))
 render(index+1,'SkyLink')

if 'assets' not in sys.argv:
 if 'lobby' not in sys.argv:
  preview(0,334,-6,[(3,34,4)],20,6,2,0,0,21)
  render(1,'Excavator')
  preview(1,2780,-15,[(3,32,3)],24,9,1,1,.015,21)
  render(2,'Junction')
  preview(2,7370,0,[(3,36,-1)],20,5,0,-1,.02,21)
  render(3,'Reactor')
  jumpview(2)
 if 'tracks' not in sys.argv:
  lobby()
  cam.data.lens=11
  aim(cam,(-15,80,7),(4,143,30))
  render(0,'Observatory')
  cam.data.lens=11
  aim(cam,(9,99,7),(-6,127,60))
  render(0,'Zenith')
