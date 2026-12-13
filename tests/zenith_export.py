"""Check archived track models against Luau triangle counts and Blender's importer."""

import subprocess
import tempfile
import zipfile
from pathlib import Path

import bpy

for key in ("Loop", "Metro", "Fjord"):
    rows = subprocess.check_output([".tools/luau", "scripts/zenith_export.luau", "-a", key], text=True)
    expected = {}
    for line in rows.splitlines():
        if line.startswith("OBJECT"):
            name = line.split()[1]
            if name == "Sable":
                break
            expected[name] = 0
        elif line.startswith("f "):
            expected[name] += 1
    # Opposite windings of the same structure face share a double-sided material.
    expected["Structures"] //= 2
    assert len(expected) == 7
    with zipfile.ZipFile(f"zenith/art/{key}.zip") as archive, tempfile.TemporaryDirectory() as scratch:
        path = Path(scratch) / f"{key}.glb"
        assert archive.namelist() == [path.name]
        path.write_bytes(archive.read(path.name))
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(path))
        objects = list(bpy.context.scene.objects)
        actual = {obj.name: len(obj.data.polygons) for obj in objects}
        assert actual == expected, (actual, expected)
        assert all(not obj.data.validate() for obj in objects)
        assert all(not mat.use_backface_culling for mat in bpy.data.materials)
        print("PASS", key, len(objects), "objects", sum(actual.values()), "triangles")
