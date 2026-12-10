"""Render actual bridge and tunnel approaches from editable venue scenes, not Roblox images.
blender -b -t 2 -P scripts/passage_views.py -- Loop   (repeat for Metro, Fjord)
"""
import bpy,subprocess,sys
from pathlib import Path
from mathutils import Vector
key=sys.argv[-1];d=Path.cwd()/'passage/art'/key
raw=subprocess.check_output(['.tools/luau','scripts/passage_landmarks.luau','-a',key],text=True)
bpy.ops.wm.open_mainfile(filepath=str(d/(key+'.blend')))
s=bpy.context.scene;c=s.camera;c.data.lens=23;c.data.clip_end=22000
for l in raw.splitlines():
 name,*coords=l.split();x,y,z,xx,yy,zz=map(float,coords)
 c.location=(x,-z,y);c.rotation_euler=(Vector((xx,-zz,yy))-c.location).to_track_quat('-Z','Y').to_euler()
 s.render.resolution_x=900;s.render.resolution_y=506;s.render.filepath=str(d/(name+'.jpg'));bpy.ops.render.render(write_still=True)
