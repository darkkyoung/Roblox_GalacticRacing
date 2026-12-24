"""From the repository root, repeat for Metro and Fjord.

blender -b -t 4 --python-exit-code 1 -P scripts/zenith_views.py -- Loop

Exports the seven world layers, then stages real fleet meshes for a Blender
illustration. Positions and lighting are illustrative, not a capture of Studio.
"""

import math
import subprocess
import sys
import zipfile
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1 :]
key = args[0]
out = Path.cwd() / "zenith" / "art"
out.mkdir(exist_ok=True, parents=True)
scout = len(args) > 1
colors = {
    # light tint, environment, distance haze, zenith, shadow angle, exposure
    "Loop": ((1.0, 0.67, 0.38), (0.49, 0.61, 0.90), (1.64, 0.91, 0.59), (0.025, 0.19, 0.49), 0.33, 0.1),
    "Metro": ((0.99, 0.61, 0.46), (0.38, 0.41, 0.78), (0.66, 0.54, 0.92), (0.018, 0.025, 0.165), 0.41, -0.3),
    "Fjord": ((1.0, 0.79, 0.56), (0.38, 0.62, 0.95), (0.67, 1.14, 1.53), (0.03, 0.21, 0.52), 0.36, -0.06),
}
sun_tint, sky_light, fog, zenith, angle, ev = colors[key]
views = {
    # sector, arc percent, side step, height above road, distance behind ship, lens, hero craft
    "Loop": (12, 82, -4.75, 6.65, 15.0, 19.2, "Sable"),
    "Metro": (7, 65, 4.75, 7.5, 15.0, 20.0, "Manta"),
    "Fjord": (3, 31, -5.5, 10.0, 17.0, 21.0, "Vector"),
}
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
raw = subprocess.check_output([".tools/luau", "scripts/zenith_export.luau", "-a", key], text=True)


def v(values):
    x, y, z = map(float, values)
    return Vector((x, -z, y))


def paint(name, color, strength=0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = False
    node = mat.node_tree.nodes.get("Principled BSDF")
    mat.cycles.emission_sampling = "NONE"
    mat.diffuse_color = tuple(color) + (1,)
    node.inputs["Base Color"].default_value = mat.diffuse_color
    node.inputs["Roughness"].default_value = 0.22 if name in ("glass", "gold") else 0.55
    node.inputs["Metallic"].default_value = 0.47 if name in ("metal", "glass", "gold", "blue") else 0.07
    if strength:
        node.inputs["Emission Color"].default_value = mat.diffuse_color
        node.inputs["Emission Strength"].default_value = strength
    return mat


layers, materials, rows = {}, {}, {}
for line in raw.splitlines():
    tag, *data = line.split()
    if tag == "MAT":
        name = data[0]
        materials[name] = paint(
            name,
            [(float(c) / 255.0) ** 2.2 for c in data[1:]],
            {"lamp": 5.0, "reflector": 1.5, "sunlit": 2.5, "amber": 2.5}.get(name, 0.0),
        )
    elif tag == "OBJECT":
        layers[data[0]] = points, triangles, names = [], [], []
    elif tag == "v":
        points.append(v(data))
    elif tag == "f":
        triangles.append(tuple(int(i) - 1 for i in data[:3]))
        names.append(data[3])
    elif tag == "ROW":
        rows[int(data[0]), int(data[1])] = (v(data[2:5]), v(data[5:8]).normalized())
    else:
        raise ValueError(line)
del raw


def model(name, mesh):
    points, faces, tags = mesh
    # The game stores both windings on the same structure vertices. glTF
    # supports a double-sided material directly and Blender flags duplicates.
    if name == "Structures":
        unique = {}
        for face, tag in zip(faces, tags):
            unique.setdefault(tuple(sorted(face)), (face, tag))
        faces, tags = zip(*unique.values())
    data = bpy.data.meshes.new(name)
    data.from_pydata(points, [], faces)
    used = {tag: i for i, tag in enumerate(sorted(set(tags)))}
    for tag in used:
        data.materials.append(materials[tag])
    data.polygons.foreach_set("material_index", [used[tag] for tag in tags])
    data.update()
    ob = bpy.data.objects.new(name, data)
    scene.collection.objects.link(ob)
    ob.visible_diffuse = ob.visible_glossy = False
    return ob


for name in ("Pavement", "Structures", "Markings", "Terrain", "Outcrops", "Landmarks", "Parallax"):
    model(name, layers[name])
    print("WORLD", name, len(layers[name][0]), len(layers[name][1]), flush=True)
if not scout:
    bpy.ops.export_scene.gltf(
        filepath=str(out / (key + ".glb")), export_format="GLB", export_yup=True, export_normals=True
    )
    glb = out / (key + ".glb")
    with zipfile.ZipFile(glb.with_suffix(".zip"), "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        entry = zipfile.ZipInfo(glb.name)
        z.writestr(entry, glb.read_bytes(), compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)

# The optional display models below never enter the editable track file.
nozzles = {
    "Manta": (2.72, 3.4),
    "Vector": (0.98, 3.4),
    "Anvil": (1.90, 3.4),
    "Sable": (1.95, 3.62),
    "Iris": (0.96, 4.52),
    "Tern": (2.7, 3.16),
}
materials["Pulse"] = paint("Pulse", (0.08, 0.7, 1.0), 12.0)
materials["Thrust"] = paint("Thrust", (1.0, 0.28, 0.04), 9.0)


def craft(name, amber):
    obj = model(name, layers[name])
    x, d = nozzles[name]
    # The twin nozzles follow Flux's extended pulse / sustained propulsion poses.
    for side in (-1, 1):
        tail = 6.98 if amber else 4.98
        bpy.ops.mesh.primitive_cone_add(
            vertices=12,
            radius1=0.34,
            radius2=0.0125,
            depth=tail,
            location=(side * x, -d - tail * 0.5, -0.12),
            rotation=(math.pi * 0.5, 0, 0),
        )
        beam = bpy.context.object
        beam.visible_diffuse = beam.visible_glossy = beam.visible_shadow = False
        beam.data.materials.append(materials["Thrust" if amber else "Pulse"])
        beam.parent = obj
    return obj


# A low-sample diffuse ambient term to keep the caustics out of engineering renders.
for mat in materials.values():
    tree = mat.node_tree
    b = tree.nodes.get("Principled BSDF")
    if mat.name in ("lamp", "reflector", "sunlit", "amber", "Pulse", "Thrust"):
        continue
    ambient = tree.nodes.new("ShaderNodeAmbientOcclusion")
    ambient.samples = 4
    ambient.inputs["Distance"].default_value = 17.0
    ambient.inputs["Color"].default_value = tuple(a * b for a, b in zip(mat.diffuse_color, sky_light)) + (
        1.0,
    )
    tree.links.new(ambient.outputs["Color"], b.inputs["Emission Color"])
    mat.cycles.emission_sampling = "NONE"
    b.inputs["Emission Strength"].default_value = 0.61
    # Keep broad facets smooth under low-resolution preview sampling.
    if mat.name not in ("glass", "metal", "blue", "ceramic", "gold"):
        b.inputs["Specular IOR Level"].default_value = 0.1
hero = craft(views[key][-1], False)
rival = craft("Anvil", True)
lead = craft("Tern", False)
scene.cycles.samples = 5 if scout else 18
scene.cycles.use_light_tree = False
scene.cycles.sample_clamp_direct = 5.0
scene.cycles.max_bounces = 0
scene.cycles.sample_clamp_indirect = 1
scene.cycles.use_denoising = False
scene.render.resolution_x = 400 if scout else 1600
scene.render.resolution_y = 225 if scout else 900
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 95
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Medium High Contrast"
scene.view_settings.exposure = ev
# A gradient visible only to the camera keeps bright skies from flattening shadows.
world = bpy.data.worlds.new("Sky")
world.use_nodes = True
scene.world = world
world.cycles.sampling_method = "NONE"
tree = world.node_tree
node = tree.nodes.new
link = tree.links.new
split = node("ShaderNodeSeparateXYZ")
link(node("ShaderNodeTexCoord").outputs["Normal"], split.inputs[0])
scale = node("ShaderNodeMath")
scale.operation = "MULTIPLY"
scale.inputs[1].default_value = -2.96
link(split.outputs["Z"], scale.inputs[0])
gradient = node("ShaderNodeValToRGB")
gradient.color_ramp.interpolation = "EASE"
gradient.color_ramp.elements[0].color = fog + (1,)
gradient.color_ramp.elements[1].color = zenith + (1,)
link(scale.outputs[0], gradient.inputs[0])
mix = node("ShaderNodeMixRGB")
mix.inputs[1].default_value = (0, 0, 0, 1)
link(gradient.outputs[0], mix.inputs[2])
link(node("ShaderNodeLightPath").outputs["Is Camera Ray"], mix.inputs[0])
link(mix.outputs[0], tree.nodes["Background"].inputs[0])
bpy.ops.object.light_add(type="SUN")
sun = bpy.context.object
sun.data.color = sun_tint
sun.data.angle = 0.045
sun.data.energy = 6.5
bpy.ops.object.camera_add()
cam = scene.camera = bpy.context.object
cam.data.clip_end = 30000
cam.data.clip_start = 0.15

# Depth haze restricted to geometry. Keep the sky gradient visible.
scene.use_nodes = True
scene.view_layers[0].use_pass_z = True
tree = scene.node_tree
node = tree.nodes.new
link = tree.links.new
source = tree.nodes.get("Render Layers")
ramp = node("CompositorNodeMapRange")
ramp.use_clamp = True
ramp.inputs[1].default_value = 35
ramp.inputs[2].default_value = 3450
ramp.inputs[4].default_value = 0.86
link(source.outputs["Depth"], ramp.inputs[0])
mask = node("CompositorNodeMath")
mask.operation = "LESS_THAN"
mask.inputs[1].default_value = 30000
link(source.outputs["Depth"], mask.inputs[0])
weight = node("CompositorNodeMath")
weight.operation = "MULTIPLY"
link(mask.outputs[0], weight.inputs[0])
link(ramp.outputs[0], weight.inputs[1])
blend = node("CompositorNodeMixRGB")
link(weight.outputs[0], blend.inputs[0])
link(source.outputs["Image"], blend.inputs[1])
blend.inputs[2].default_value = fog + (1,)
glow = node("CompositorNodeGlare")
glow.glare_type = "FOG_GLOW"
glow.quality = "HIGH"
glow.threshold = 1.9
glow.size = 7
glow.mix = -0.37
link(blend.outputs[0], glow.inputs[0])
link(glow.outputs[0], tree.nodes["Composite"].inputs[0])


def render(sector, sample, side, height, back, lens, _ship):
    origin, forward = rows[sector, sample]
    up = Vector((0, 0, 1))
    right = forward.cross(up).normalized()
    sense = 1 if side < 0 else -1
    for ship, rel, lateral, bank in [
        (hero, 0.0, 0.0, -0.15 * sense),
        (rival, 14.0, -9.0 * sense, 0.2),
        (lead, 44.0, 15.0 * sense, -0.18),
    ]:
        ship.location = origin + forward * rel + right * lateral + up * 2.4
        ship.rotation_euler = (
            forward.to_track_quat("Y", "Z").to_matrix() @ Matrix.Rotation(bank, 3, "Y")
        ).to_euler()
    cam.location = origin - forward * back + up * height + right * side
    target = (
        origin + forward * 31 + right * (side * 0.55) + up * ({"Loop": 2.3, "Metro": 2.5, "Fjord": -3.5}[key])
    )
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.rotation_euler.rotate_axis("Z", sense * 0.046)
    cam.data.lens = lens
    sun.rotation_euler = (right * 0.8 - forward * 0.42 - up * angle).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = (
        f"/tmp/{key}_{sector:02d}_{sample:02d}.jpg" if scout else str(out / (key + ".jpg"))
    )
    bpy.ops.render.render(write_still=True)


if scout:
    for choice in args[1:]:
        i, pct = map(int, choice.split(","))
        render(i, pct, *views[key][2:])
else:
    render(*views[key])
