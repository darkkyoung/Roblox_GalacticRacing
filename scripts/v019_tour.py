"""Saffron Rift v0.19 visual tour from the actual exported playable model.
Run blender -b v019/art/SaffronRift-v0.19.blend -t 8 --python-exit-code 1 -P scripts/v019_tour.py
"""
from pathlib import Path
import subprocess
import bpy
from mathutils import Vector

out = Path("v019/art/tour")
out.mkdir(parents=True, exist_ok=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 18
scene.cycles.use_denoising = False
scene.cycles.max_bounces = 3
scene.render.resolution_x = 960
scene.render.resolution_y = 540
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 90
rows = {}
for line in subprocess.check_output([".tools/luau", "scripts/v019_export.luau"], text=True).splitlines():
    r = line.split()
    if r[0] == "POINT":
        rows[int(r[1])] = list(map(float, r[2:10]))
def point(d):
    x, y, z, dx, dz, *_ = rows[int((d % 8399) / 2) * 2]
    return Vector((x, -z, y)), Vector((dx, -dz, 0))
def shot(name, position, target, lens=25):
    cam = scene.camera
    cam.data.type = "PERSP"
    cam.data.lens = lens
    cam.data.clip_end = 20000
    cam.location = position
    cam.rotation_euler = (Vector(target) - Vector(position)).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(out / (name + "-v0.19.jpg"))
    bpy.ops.render.render(write_still=True)
# The cameras are on or close above the centreline, looking ahead, at
# representative stations in the eight numbered design districts.
for name, d, height, look, lens in [
    ("01-Port", 48, 20, 135, 24),
    ("02-Salt", 1250, 22, 145, 23),
    ("03-Rock", 2140, 21, 120, 24),
    ("04-Solar", 3440, 25, 135, 23),
    ("05-Spillway", 4410, 20, 135, 24),
    ("06-DryLake", 5750, 22, 155, 23),
    ("07-Canyon", 6680, 25, 160, 24),
    ("08-Return", 8010, 23, 135, 24),
]:
    a, tangent = point(d)
    b, _ = point(d + look)
    shot(name, a + Vector((0, 0, height)), b + Vector((0,0,8)), lens)
# Whole circuit with no foreshortening of the route.
scene.render.resolution_x = 1360
scene.render.resolution_y = 1000
cam = scene.camera
cam.data.type = "ORTHO"
cam.data.ortho_scale = 3450
cam.location = (0, 0, 4200)
cam.rotation_euler = (0, 0, 0)
scene.render.filepath = str(out / "00-Overhead-v0.19.jpg")
bpy.ops.render.render(write_still=True)
