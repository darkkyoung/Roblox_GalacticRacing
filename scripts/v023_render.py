"""Optional offline lighting reference. Geometry, paint and PBR fields are exported from the playtest modules."""
import bpy,math,sys,subprocess,tempfile
from collections import defaultdict
from mathutils import Vector,Matrix
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
out=Path('v023/art').resolve()
out.mkdir(exist_ok=True)
tmp=tempfile.TemporaryDirectory()
s=bpy.context.scene
s.render.engine='CYCLES'
s.cycles.samples=48
s.cycles.use_denoising=False;s.cycles.sample_clamp_indirect=1.0
s.cycles.max_bounces=4
s.render.resolution_x=1088
s.render.resolution_y=612
s.render.resolution_percentage=100
s.render.image_settings.file_format='JPEG'
s.render.image_settings.quality=92
s.view_settings.view_transform='Standard'
s.view_settings.look='None'
def run(cmd):return subprocess.check_output(cmd,text=True).splitlines()
def vec(a):return Vector((a[0],-a[2],a[1]))
def lin(c):return tuple((min(255,x)/255)**2.2 for x in c)+(1.,)
tex={}
for row in run(['.tools/luau','scripts/v023_bake.luau']):
 k,hexstr=row.split()
 path=Path(tmp.name)/(k+'.png')
 subprocess.run(['magick','-size','96x96','-depth','8','rgba:-',str(path)],input=bytes.fromhex(hexstr),check=True)
 im=bpy.data.images.load(str(path))
 if not k.endswith('albedo'):im.colorspace_settings.name='Non-Color'
 tex[k]=im
colors={};pts={};sets=defaultdict(lambda:([],[]))
def face(k,poly):
 v,f=sets[k];n=len(v);v.extend(poly);f.append(tuple(range(n,len(v))))
for line in run(['python3','scripts/v023_fx.py','--export']):
 kind,k,*raw=line.split()
 if kind=='COLOR':
  c=int(raw[0]);colors[k]=[(c>>16)&255,(c>>8)&255,c&255]
 elif kind=='PT':pts[int(k)]=list(map(float,raw))
 elif kind=='QUAD':
  a=list(map(float,raw[1:]))
  poly=[vec(a[j:j+3]) for j in (0,3,6,9)]
  if (poly[2]-poly[3]).length<.0001:poly.pop()
  face(k,poly if raw[0] in ('cliff','lid') else poly[::-1])
 elif kind in ['BOX','PROP']:
  a=list(map(float,raw));q,r,u,b=[vec(a[j:j+3]) for j in (0,3,6,9)]
  if kind=='PROP': colors[k]=a[15:18]
  r*=a[12]/2;u*=a[13]/2;b*=a[14]/2
  corners=[q+r*i+u*j+b*l for i in (-1,1) for j in (-1,1) for l in (-1,1)]
  if k=='Obsidian':
   polys=[(0,1,3),(4,7,5),(0,4,5,1),(1,5,7,3),(0,3,7,4)]
  else:polys=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
  for idx in polys:face(k,[corners[j] for j in idx])
def material(k,col):
 m=bpy.data.materials.new(k);m.use_nodes=True
 nt=m.node_tree;nodes=nt.nodes;link=nt.links.new
 n=nodes.get('Principled BSDF')
 n.inputs['Base Color'].default_value=lin(col)
 n.inputs['Roughness'].default_value=.68
 if k in ('glow','lamp','hot','energy','boost','FordLamp','jump','tail','hazard','jet'):
  n.inputs['Emission Color'].default_value=lin(col)
  n.inputs['Emission Strength'].default_value=6 if k!='jet' else 16
 if k=='water':
  n.inputs['Transmission Weight'].default_value=.85
  n.inputs['Roughness'].default_value=.04
  n.inputs['IOR'].default_value=1.335
  n.inputs['Base Color'].default_value=(.52,.84,.86,1)
 if k=='Silk':
  n.inputs['Subsurface Weight'].default_value=.63
  n.inputs['Subsurface Scale'].default_value=.34
  n.inputs['Emission Color'].default_value=lin(col)
  n.inputs['Emission Strength'].default_value=.45
 if k=='Obsidian':
  f=nodes.new('ShaderNodeFresnel')
  n.inputs['Emission Color'].default_value=(.95,.29,.045,1)
  link(f.outputs[0],n.inputs['Emission Strength'])
 if k in ('glass','enamel','carbon','rim','ceramic','gold'):
  n.inputs['Metallic'].default_value=.48
  n.inputs['Roughness'].default_value=.24
 group=next((g for g,items in [('stone','clay oxide rock shale crown RiverStone'),('sand','sand dust ridge field path duneDark duneLight'),('alloy','steel hull panel alloy')] if k in items.split()),None)
 if group:
  co=nodes.new('ShaderNodeTexCoord')
  scale=nodes.new('ShaderNodeVectorMath');scale.operation='SCALE'
  scale.inputs['Scale'].default_value=1/(24 if group=='stone' else 12)
  link(co.outputs['Object'],scale.inputs[0])
  def image(suffix):
   tx=nodes.new('ShaderNodeTexImage');tx.image=tex[suffix];tx.projection='BOX';tx.projection_blend=.18
   link(scale.outputs[0],tx.inputs[0]);return tx
  tint=nodes.new('ShaderNodeMixRGB');tint.blend_type='MULTIPLY';tint.inputs[0].default_value=.39
  tint.inputs[2].default_value=lin(col)
  link(image(group+'albedo').outputs[0],tint.inputs[1]);link(tint.outputs[0],n.inputs['Base Color'])
  link(image(group+'rough').outputs[0],n.inputs['Roughness'])
  link(image(group+'metal').outputs[0],n.inputs['Metallic'])
  normal=nodes.new('ShaderNodeNormalMap');normal.inputs['Strength'].default_value=.88
  link(image(group+'normal').outputs[0],normal.inputs['Color']);link(normal.outputs[0],n.inputs['Normal'])
  if k=='RiverStone':
   n.inputs['Emission Color'].default_value=(.19,.95,1,1)
   link(image('causticalbedo').outputs['Alpha'],n.inputs['Emission Strength'])
 return m
def mesh(k,vs,fs,m):
 data=bpy.data.meshes.new(k);data.from_pydata(vs,[],fs);data.update()
 obj=bpy.data.objects.new(k,data);s.collection.objects.link(obj)
 if m:data.materials.append(m)
 uv=data.uv_layers.new()
 for p in data.polygons:
  axis=max(range(3),key=lambda i:abs(p.normal[i]))
  for j in p.loop_indices:
   v=data.vertices[data.loops[j].vertex_index].co
   uv.data[j].uv=(v[(axis+1)%3]/18,v[(axis+2)%3]/18)
 return obj
for k,(verts,fs) in sets.items():mesh(k,verts,fs,material(k,colors[k]))
def axis(d):
 a=pts[d];p=vec(a);f=vec((a[3],0,a[4]));r=vec((-a[4],0,a[3]));z=Vector((0,0,1))
 return p,f,r,z
p,f,r,z=axis(1500)
mesh('Bed',[p+f*i+r*j-9*z for i,j in [(-182,-48),(-182,48),(182,48),(182,-48)]],[(0,1,2,3)],material('slate',[41,87,85]))
vs=[];faces=[];mats={};names=[]
for row in run(['.tools/luau','scripts/v022_fleet.luau']):
 item,*a=row.split()
 if item=='SHIP' and a[0]!='Sable':break
 if item=='C':mats[a[0]]=material(a[0],list(map(int,a[1:])))
 if item=='V':vs.append(vec(list(map(float,a))))
 if item=='F':faces.append(tuple(int(k)-1 for k in a[:3]));names.append(a[3])
ship=mesh('Sable',vs,faces,None)
for mat in mats.values():ship.data.materials.append(mat)
for p,name in zip(ship.data.polygons,names):p.material_index=list(mats).index(name)
for i in [-1,1]:
 bpy.ops.mesh.primitive_cone_add(vertices=20,radius1=.035,radius2=.42,depth=3.7,location=(1.91*i,-5.65,-.12),rotation=(-math.pi/2,0,0))
 jet=bpy.context.object;jet.parent=ship;jet.data.materials.append(material('jet',[52,192,255]))
w=bpy.data.worlds.new('Sunset');s.world=w;w.use_nodes=True
nt=w.node_tree;link=nt.links.new
bg=nt.nodes.get('Background')
sky=nt.nodes.new('ShaderNodeTexSky');sky.sky_type='NISHITA';sky.sun_elevation=.22;sky.sun_rotation=2.2;sky.sun_disc=False;sky.dust_density=3.2
link(sky.outputs[0],bg.inputs[0]);bg.inputs[1].default_value=.28
sun=bpy.data.lights.new('Sun','SUN');sun.energy=3.4;sun.color=(1,.76,.48);sun.angle=.098
o=bpy.data.objects.new('Sun',sun);s.collection.objects.link(o);o.rotation_euler=Vector((.38,-.79,-.67)).to_track_quat('-Z','Y').to_euler()
# Low aerial scattering. The Blender pass uses mist depth and a Beer-style distance ramp.
s.view_layers[0].use_pass_mist=True;w.mist_settings.start=22;w.mist_settings.depth=920;w.mist_settings.falloff='LINEAR'
s.use_nodes=True
nt=s.node_tree;nodes=nt.nodes;link=nt.links.new
nodes.clear()
rl=nodes.new('CompositorNodeRLayers')
haze=nodes.new('CompositorNodeMixRGB')
haze.inputs[2].default_value=(.55,.317,.19,1)
link(rl.outputs['Mist'],haze.inputs[0]);link(rl.outputs[0],haze.inputs[1])
g=nodes.new('CompositorNodeGlare');g.glare_type='FOG_GLOW';g.threshold=3.6;g.size=6;g.mix=-.62
link(haze.outputs[0],g.inputs[0])
# Full output filmic fit in the offline compositor only.
sep=nodes.new('CompositorNodeSepRGBA');link(g.outputs[0],sep.inputs[0])
comb=nodes.new('CompositorNodeCombRGBA')
def op(kind,a,b):
 n=nodes.new('CompositorNodeMath');n.operation=kind
 link(a,n.inputs[0])
 if isinstance(b,float):n.inputs[1].default_value=b
 else:link(b,n.inputs[1])
 return n.outputs[0]
for i in range(3):
 x=op('MULTIPLY',sep.outputs[i],.83)
 num=op('MULTIPLY',x,op('ADD',op('MULTIPLY',x,2.51),.03))
 den=op('ADD',op('MULTIPLY',x,op('ADD',op('MULTIPLY',x,2.43),.59)),.14)
 link(op('DIVIDE',num,den),comb.inputs[i])
link(comb.outputs[0],nodes.new('CompositorNodeComposite').inputs[0])
bpy.ops.object.camera_add()
cam=bpy.context.object;s.camera=cam;cam.data.clip_end=7000;cam.data.clip_start=.2
for name,d,x,y,height,lens in [('Gorge',780,-6,22,7,30),('Ford',1478,-9,22,4.9,32),('Dive',6798,12,30,15,28)]:
 p,f,r,z=axis(d)
 m=Matrix((r,f,z)).transposed().to_4x4();m.translation=p+z*2.54
 ship.matrix_world=m
 cam.location=p+r*x-f*y+z*height
 target=p+f*10+z*4.6
 cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=lens
 s.render.filepath=str(out/(name+'-v0.23.jpg'))
 bpy.ops.render.render(write_still=True)
