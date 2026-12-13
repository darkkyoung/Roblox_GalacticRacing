"""Verify standalone GLBs against the Luau source without requiring Blender in CI."""
from collections import Counter, defaultdict
import json
from pathlib import Path
import struct
import subprocess
import zipfile


def triangle(a, b, c):
    # GLB positions are IEEE float32. Ignore the triangle's cyclical starting index.
    return min((a, b, c), (c, a, b), (b, c, a))


def geometry():
    courses = {}
    export = subprocess.check_output([".tools/luau", "scripts/v016_export.luau"], text=True)
    for line in export.splitlines():
        tag, key, *data = line.split()
        if tag == "TRACK":
            name = data[0]
            groups = courses[name] = defaultdict(Counter)
        if tag == "QUAD":
            faces = groups[f"{name} | {data[0]} | {key}"]
            coords = list(map(float, data[1:]))
            pts = list(dict.fromkeys(
                struct.unpack("<3f", struct.pack("<3f", *coords[i:i+3]))
                for i in range(0, 12, 3)
            ))
            if len(pts) < 3:
                continue
            ordinary = data[0] in ("lid", "cliff")
            for i in range(1, len(pts)-1):
                a, b, c = pts[0], pts[i], pts[i+1]
                faces[triangle(a, b, c) if ordinary else triangle(c, b, a)] += 1
    return courses


def accessor(data, slot):
    a = doc["accessors"][slot]
    v = doc["bufferViews"][a["bufferView"]]
    assert v["buffer"] == 0
    fmt = {5121: "<B", 5123: "<H", 5125: "<I", 5126: "<3f"}[a["componentType"]]
    stride = v.get("byteStride", struct.calcsize(fmt))
    start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return [struct.unpack_from(fmt, data, start+i*stride) for i in range(a["count"])]


courses = geometry()
directory = Path("v016/art")
assert (directory / "GalacticRacing-v0.16.blend").stat().st_size > 100_000
with zipfile.ZipFile(directory / "GalacticRacing-v0.16-GLB.zip") as archive:
    assert archive.testzip() is None
    assert set(archive.namelist()) == {k+".glb" for k in ("Hangar", "Copper", "Metro", "Fjord")}
    for path in archive.namelist():
        payload = archive.read(path)
        name = Path(path).stem
        magic, version, size, n, tag = struct.unpack_from("<4sIII4s", payload)
        assert (magic, version, size, tag) == (b"glTF", 2, len(payload), b"JSON")
        doc = json.loads(payload[20:20+n])
        data = memoryview(payload)[28+n:]
        assert not any("uri" in s for s in doc["buffers"] + doc.get("images", []))
        assert len(doc["meshes"]) >= 20
        if name == "Hangar":
            pic = doc["images"][0]
            assert pic["mimeType"] == "image/png"
            view = doc["bufferViews"][pic["bufferView"]]
            p = view.get("byteOffset", 0)
            assert data[p:p+8] == b"\x89PNG\r\n\x1a\n"
            assert struct.unpack_from(">II", data, p+16) == (1024, 1024)
            assert any("emissiveTexture" in m for m in doc["materials"])
            print("PASS Hangar GLB with embedded 1024 x 1024 hemisphere atlas")
            continue
        groups = courses[name]
        count = 0
        for mesh in doc["meshes"]:
            key = mesh["name"]
            if " | Structure | " in key:
                continue
            faces = Counter()
            for part in mesh["primitives"]:
                assert part.get("mode", 4) == 4
                pts = accessor(data, part["attributes"]["POSITION"])
                indices = [v[0] for v in accessor(data, part["indices"])]
                assert len(indices) % 3 == 0
                for j in range(0, len(indices), 3):
                    faces[triangle(*(pts[k] for k in indices[j:j+3]))] += 1
            wanted = groups.pop(key)
            assert faces == wanted, (key, sum(faces.values()), sum(wanted.values()))
            count += sum(faces.values())
        assert not groups
        print(f"PASS {name} GLB, {count} triangles match Luau panel positions and winding")
