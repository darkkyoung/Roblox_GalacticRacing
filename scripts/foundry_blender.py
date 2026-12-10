"""blender -b -t 2 -P scripts/foundry_blender.py (run from repo). One Blender unit per stud."""
import bpy, math, subprocess, struct, json, sys
from pathlib import Path
from mathutils import Vector
root=Path.cwd(); dst=root/'art';dst.mkdir(exist_ok=True)
raw=subprocess.check_output([str(root/'.tools/luau'),'scripts/artdump.luau'],text=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
groups={};props=[];materials={}
for l in raw.splitlines():
 r=l.split()
 if r[0]=='OBJECT': g=groups[r[1]]=[[],[]]
 elif r[0]=='v':
  x,y,z=map(float,r[1:]);g[0].append((x,-z,y))
 elif r[0]=='f':g[1].append(([int(v)-1 for v in r[1:4]],r[4]))
 elif r[0]=='PROP':props.append(r[1:])
 elif r[0]=='MAT':
  m=bpy.data.materials.new(r[1]);m.use_nodes=True;node=m.node_tree.nodes.get("Principled BSDF")
  col=[(int(v)/255)**2.2 for v in r[2:]]+[1];m.diffuse_color=col;node.inputs['Base Color'].default_value=col
  node.inputs['Metallic'].default_value=.66 if r[1] in ['metal','gold','glass'] else .15;node.inputs['Roughness'].default_value=.22 if r[1]=='glass' else .58
  if r[1]=='lamp':node.inputs['Emission Color'].default_value=col;node.inputs['Emission Strength'].default_value=3.5
  materials[r[1]]=m
# Original periodic micrograin, packed into the editable project and basecolor-multiplied via vertex-free shader; roughness map in GLB.
tex=bpy.data.images.new("Brushed roughness",width=64,height=64);vals=[]
for y in range(64):
 for x in range(64):
  v=.45+.085*math.cos(y*2*math.pi/8)+.035*math.sin((x+3*y)*2*math.pi/16);vals.extend([v,v,v,1])
tex.pixels[:]=vals;tex.filepath_raw=str(dst/'brushed-roughness.png');tex.file_format='PNG';tex.save();tex.colorspace_settings.name='Non-Color';tex.pack()
for key in ['metal','gold']:
 m=materials[key];t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=tex;m.node_tree.links.new(t.outputs['Color'],m.node_tree.nodes.get('Principled BSDF').inputs['Roughness'])
def export(name,obs):
 bpy.ops.object.select_all(action='DESELECT')
 for o in obs:o.select_set(True)
 bpy.context.view_layer.objects.active=obs[0]
 bpy.ops.export_scene.gltf(filepath=str(dst/(name+'.glb')),use_selection=True,export_format='GLB',export_yup=True,export_texcoords=True)
def make(name,verts,faces):
 me=bpy.data.meshes.new(name);me.from_pydata(verts,[],[f for f,m in faces]);me.update()
 o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);mats=list(materials)
 for mat in mats: me.materials.append(materials[mat])
 uv=me.uv_layers.new(name='UV0')
 for p,(face,mat) in zip(me.polygons,faces):
  p.material_index=mats.index(mat)
  for j in p.loop_indices:
   co=me.vertices[me.loops[j].vertex_index].co
   if name.startswith('KilnRibbon'):
    idx=me.loops[j].vertex_index;u=(idx%11)/10;v=(idx//11)/(len(verts)//11)
    if any(k<11 for k in face) and any(k>=len(verts)-11 for k in face) and idx<11:v=1
    uv.data[j].uv=(u,v*32)
   else:
    n=p.normal;axis=max(range(3),key=lambda k:abs(n[k]));uv.data[j].uv=(co[(axis+1)%3]/5,co[(axis+2)%3]/5)
 return o
seen={}
for name,(v,f) in groups.items():
 o=make(name,v,f);seen[name]=o;export(name,[o])
 if name in ['Sable','Tern','Iris']:o.location=(30*(list(groups).index(name)-2),0,22)
 if 'LOD1' in name:o.hide_render=True;o.hide_set(True)
scenery=[]
for l in props:
 name=l[0];x,y,z,sx,sy,sz=map(float,l[1:7]);mat=l[7];a=float(l[8]);kind=l[9]
 if kind=='tank':bpy.ops.mesh.primitive_cylinder_add(vertices=14,radius=.5,depth=1)
 elif kind=='crag':bpy.ops.mesh.primitive_cone_add(vertices=6,radius1=.57,radius2=.37,depth=1)
 else:bpy.ops.mesh.primitive_cube_add(size=1)
 o=bpy.context.object;o.name=name;o.location=(x,-z,y);o.scale=(sx,sz,sy);o.rotation_euler.z=a;o.data.materials.append(materials[mat]);scenery.append(o)
export('OrbitalFoundry',[seen['Basin'],seen['KilnRibbon']]+scenery)
# A separate collision ribbon for DCC tools; the Roblox server uses precise continuous disk sweeps, not this visual proxy.
v,f=groups['KilnRibbon_LOD1'];m=make('COL_Road',v,[(face,mat) for face,mat in f if mat=='asphalt']);export('COL_Road',[m]);m.hide_set(True);m.hide_render=True
bpy.ops.object.select_all(action='DESELECT');bpy.context.scene.render.engine='CYCLES';bpy.context.scene.cycles.samples=12;bpy.context.scene.cycles.use_denoising=False
world=bpy.data.worlds.new('Dust');world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.40,.49,.59,1);world.node_tree.nodes['Background'].inputs[1].default_value=.75;bpy.context.scene.world=world
bpy.ops.object.light_add(type='SUN',rotation=(.48,-.6,-.4));bpy.context.object.data.energy=3
bpy.ops.object.camera_add();cam=bpy.context.object;bpy.context.scene.camera=cam
def camera(loc,target,lens):
 cam.location=loc;cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=lens;cam.data.clip_end=5000
camera((520,-645,480),(0,-25,4),32)
scene=bpy.context.scene;scene.render.resolution_x=900;scene.render.resolution_y=540;scene.render.resolution_percentage=100;scene.render.filepath=str(dst/'Foundry-preview.jpg');scene.render.image_settings.file_format='JPEG'
bpy.context.preferences.filepaths.save_version=0;bpy.ops.wm.save_as_mainfile(filepath=str(dst/'OrbitalFoundry.blend'),compress=True)
bpy.ops.render.render(write_still=True)
print('ORIGINAL ASSET GEOMETRY',[(k,len(v),len(f)) for k,(v,f) in groups.items()]);print('SCENERY',len(scenery))

for o in bpy.context.scene.objects:
 if o.type=='MESH':o.hide_render=o!=seen['Sable']
ship=seen['Sable'];v=ship.location;camera(v+Vector((10.5,-12,6)),v+Vector((0,0,0)),52);scene.render.filepath=str(dst/'Sable-preview.jpg');bpy.ops.render.render(write_still=True)
