"""Blender -b production/art/Loop/Loop.blend --python-exit-code 1 -P scripts/fleet_portraits.py"""
import bpy,math
from pathlib import Path
from mathutils import Vector
root=Path.cwd()/'production/art/Fleet';root.mkdir(exist_ok=True)
s=bpy.context.scene;cam=s.camera;s.render.resolution_x=420;s.render.resolution_y=245;s.render.resolution_percentage=100;s.cycles.samples=12
for o in s.objects:
 if o.type=='MESH':o.hide_render=True
for name in ['Sable','Iris','Tern','Manta','Vector','Anvil']:
 o=bpy.data.objects[name];o.hide_render=False;o.location=(0,0,0)
 cam.location=(9,12,7);cam.rotation_euler=(-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=14
 s.render.filepath=str(root/(name+'.jpg'));bpy.ops.render.render(write_still=True);o.hide_render=True
