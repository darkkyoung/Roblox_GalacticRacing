"""Bake transparent portraits from the exact runtime vertices with warm hangar lights."""
from pathlib import Path
import bpy,math,subprocess
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
out=Path('v022/art').resolve()
scene.render.engine='CYCLES'
scene.render.resolution_x=768
scene.render.resolution_y=384
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.render.image_settings.color_mode='RGBA'
scene.render.film_transparent=True
scene.cycles.samples=36
scene.cycles.use_denoising=False
scene.cycles.max_bounces=3
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.view_settings.exposure=.2
w=bpy.data.worlds.new('Chamber')
scene.world=w;w.use_nodes=True
w.node_tree.nodes['Background'].inputs[0].default_value=(.38,.41,.49,1)
w.node_tree.nodes['Background'].inputs[1].default_value=.36
def aim(obj,loc,target):
 obj.location=loc;obj.rotation_euler=(Vector(target)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
def light(pos,color,energy,width):
 bpy.ops.object.light_add(type='AREA');o=bpy.context.object;o.data.energy=energy;o.data.color=color;o.data.shape='RECTANGLE';o.data.size=width;o.data.size_y=width*.27
 aim(o,pos,(0,0,0))
light((2,3,9),(1,.83,.69),1100,7)
light((-7,-2,4),(1,.47,.16),1850,8)
light((5,-6,3),(.65,.79,1),560,4)
light((3,3,-4),(.14,.62,.94),160,3)
bpy.ops.object.camera_add()
cam=bpy.context.object;scene.camera=cam
cam.data.type='ORTHO'
aim(cam,(9,9,4.95),(0,0,0))
tex=bpy.data.images.load(str(out/'tile3.png'))
def mat(k,c):
 m=bpy.data.materials.new(k);m.use_nodes=True
 nt=m.node_tree;n=nt.nodes.get('Principled BSDF')
 base=tuple((float(x)/255)**2.2 for x in c)+(1,)
 n.inputs['Base Color'].default_value=base
 n.inputs['Roughness'].default_value=.22 if k in ('glass','rim','gold') else .42
 n.inputs['Metallic'].default_value=.59 if k in ('alloy','silver','carbon','rim') else .21
 if k in ('lamp','hot','tail'):
  n.inputs['Emission Color'].default_value=base;n.inputs['Emission Strength'].default_value=5
 if k in ('carbon','alloy','ceramic','enamel'):
  tx=nt.nodes.new('ShaderNodeTexImage');tx.image=tex;tx.projection='BOX';tx.projection_blend=.12
  tc=nt.nodes.new('ShaderNodeTexCoord');scale=nt.nodes.new('ShaderNodeVectorMath');scale.operation='SCALE';scale.inputs[3].default_value=.28
  nt.links.new(tc.outputs['Object'],scale.inputs[0]);nt.links.new(scale.outputs[0],tx.inputs[0])
  mix=nt.nodes.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=.17 if k in ('ceramic','enamel') else .47;mix.inputs[1].default_value=base
  nt.links.new(tx.outputs[0],mix.inputs[2]);nt.links.new(mix.outputs[0],n.inputs[0])
  bump=nt.nodes.new('ShaderNodeBump');bump.inputs['Distance'].default_value=.018;bump.inputs['Strength'].default_value=.32;nt.links.new(tx.outputs[0],bump.inputs['Height']);nt.links.new(bump.outputs[0],n.inputs['Normal'])
 return m
lines=subprocess.check_output(['.tools/luau','scripts/v022_fleet.luau'],text=True)
for chunk in lines.split('SHIP\t')[1:]:
 name,*rows=chunk.splitlines();v=[];faces=[];colors={};names=[]
 for row in rows:
  key,a,b,c,*more=row.split()
  if key=='V':v.append((float(a),-float(c),float(b)))
  elif key=='F':faces.append((int(a)-1,int(b)-1,int(c)-1));names.append(more[0])
  else:colors[a]=mat(a,[b,c,more[0]])
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(v,[],faces);mesh.update()
 model=bpy.data.objects.new(name,mesh);scene.collection.objects.link(model)
 for m in colors.values():mesh.materials.append(m)
 for p,k in zip(mesh.polygons,names):p.material_index=list(colors).index(k)
 rot=cam.rotation_euler.to_matrix()
 pts=[rot.inverted()@Vector(p) for p in v]
 lo=[min(x[i] for x in pts) for i in (0,1)];hi=[max(x[i] for x in pts) for i in (0,1)]
 cam.location=rot@Vector(((lo[0]+hi[0])/2,(lo[1]+hi[1])/2,16))
 cam.data.ortho_scale=max(hi[0]-lo[0],2*(hi[1]-lo[1]))*1.059
 scene.render.filepath=str(out/(name+'.png'));bpy.ops.render.render(write_still=True)
 bpy.data.objects.remove(model,do_unlink=True)
