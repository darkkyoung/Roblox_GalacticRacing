"""Build Zenith Station. Local coordinates in studs, +Y up, -Z toward the ring.

One deterministic, script-free Model. Build only into the isolated Zenith place.
Run with --check to compare against the checked-in JSON without rewriting it.
"""

import json
import sys
from collections import Counter
from math import atan2, ceil, cos, degrees, dist, hypot, pi, radians, sin
from pathlib import Path

OX = 16000
OUT = Path("zenith/editor/FlightDeck.model.json")
parts = []
serial = Counter()
# Ceramic armor, anodized body, runway, access colors.
night, dark, steel, grey, shell = "101c2b", "203448", "3a5265", "627b8b", "c6d7da"
white, mint, amber, orange, ice = "eef9fb", "39efdb", "ffb441", "f07834", "76cafa"
glass, brass, blue = "548ba7", "b46a45", "1b91b0"


def color(rgb):
    return [round(v / 255, 6) for v in bytes.fromhex(rgb)]


def matrix(yaw=0, pitch=0, roll=0):
    # Roblox CFrame.fromEulerAnglesYXZ, row-major in the Rojo model.
    a, b, c = map(radians, (yaw, pitch, roll))
    ca, cb, cc = cos(a), cos(b), cos(c)
    sa, sb, sc = sin(a), sin(b), sin(c)
    return [
        ca * cc + sa * sb * sc,
        sa * sb * cc - ca * sc,
        sa * cb,
        cb * sc,
        cb * cc,
        -sb,
        ca * sb * sc - sa * cc,
        sa * sc + ca * sb * cc,
        ca * cb,
    ]


def part(
    name,
    x,
    y,
    z,
    w,
    h,
    d,
    col,
    material="Metal",
    *,
    yaw=0,
    pitch=0,
    roll=0,
    solid=False,
    alpha=0,
    shape=None,
    kind="Part",
    children=None,
):
    if name.endswith("_"):
        serial[name] += 1
        name += str(serial[name])
    frame = [x + OX, y, z, *matrix(yaw, pitch, roll)]
    p = dict(
        Anchored=True,
        CanCollide=solid,
        CanTouch=solid,
        CanQuery=solid,
        Size=[round(k, 4) for k in [w, h, d]],
        CFrame=[round(k, 7) for k in frame],
        Color=color(col),
        Material=material,
    )
    if material == "Neon" or alpha:
        p["CastShadow"] = False
    if shape:
        p["Shape"] = shape
    if alpha:
        p["Transparency"] = alpha
    if kind == "SpawnLocation":
        p.update(Neutral=True, Duration=0)
    o = dict(Name=name, ClassName=kind, Properties=p)
    if children:
        o["Children"] = children
    parts.append(o)
    return o


def line(name, x1, z1, x2, z2, y, w, col, mat="SmoothPlastic", h=0.045, **kw):
    part(
        name + "_",
        (x1 + x2) / 2,
        y,
        (z1 + z2) / 2,
        w,
        h,
        hypot(x2 - x1, z2 - z1),
        col,
        mat,
        yaw=degrees(atan2(x2 - x1, z2 - z1)),
        **kw,
    )


def disk(name, x, y, z, r, h, col, mat="Metal", **kw):
    part(name, x, y, z, h, r * 2, r * 2, col, mat, roll=90, shape="Cylinder", **kw)


def screen(w, h, text, col=white, face="Back"):
    size = {"UDim2": [[0.96, 0], [0.88, 0]]}
    pos = {"UDim2": [[0.02, 0], [0.06, 0]]}
    label = dict(
        Name="Lettering",
        ClassName="TextLabel",
        Properties=dict(
            Size=size,
            Position=pos,
            Text=text,
            TextScaled=True,
            Font="GothamBold",
            TextColor3=color(col),
            BackgroundTransparency=1,
        ),
    )
    return dict(
        Name=face + "Display",
        ClassName="SurfaceGui",
        Children=[label],
        Properties=dict(
            Face=face,
            CanvasSize=[round(36 * w), round(36 * h)],
            LightInfluence=0,
            MaxDistance=185,
            SizingMode="FixedSize",
        ),
    )


def sign(name, x, y, z, w, h, text, col, yaw=0, two=False):
    gui = [screen(w, h, text, col)]
    if two:
        gui.append(screen(w, h, text, col, "Front"))
    part(name, x, y, z, w, h, 0.65, night, yaw=yaw, children=gui)


def prompt(key, text):
    return dict(
        Name=key,
        ClassName="ProximityPrompt",
        Properties=dict(
            ActionText="열기", ObjectText=text, MaxActivationDistance=11, RequiresLineOfSight=False, HoldDuration=0
        ),
    )


def light(tint, intensity=1, reach=13):
    return dict(
        Name="Recessed",
        ClassName="PointLight",
        Properties=dict(Color=color(tint), Range=reach, Brightness=intensity, Shadows=False),
    )


# Flat lower apron. A single continuous collision surface sits below the flush inlays.
part("Apron", 0, -2.5, 0, 272, 5, 192, steel, solid=True)
part("ReactorHull", 0, -9, 0, 259, 8, 176, dark)
part("Arrival", 0, 0.055, 37, 34, 0.11, 16, grey, solid=True, kind="SpawnLocation")
for x in range(-120, 121, 24):
    line("ExpansionX", x, -95, x, 95, 0.002, 0.19, dark)
for z in range(-84, 85, 24):
    line("ExpansionZ", -135, z, 135, z, 0.003, 0.19, dark)
for s in (-1, 1):
    line("Spine", s * 20, 62, s * 20, -96, 0.01, 2.6, dark, h=0.06)
    line("SpineCap", s * 20.8, 62, s * 20.8, -96, 0.03, 0.24, shell, h=0.06)
    for z in range(-82, 58, 12):
        line("Marker", s * 19.45, z, s * 19.45, z + 5.5, 0.07, 0.44, white, "Neon")
    # Ember and tidal stripes lead directly from spawn to the two consoles.
    c = amber if s < 0 else mint
    for offset in (0, 3):
        x = s * (32 + offset)
        line("Vector", s * (6 + offset), 29, x, 6, 0.102, 1.2 if not offset else 0.32, c)
        line("VectorEnd", x, 6.5, x, -2, 0.103, 1.2 if not offset else 0.32, c)
    for j in range(3):
        line("Arrow", s * (14 + 5 * j), 25 - 4.5 * j, s * (14 + 5 * j), 21 - 4.5 * j, 0.126, 0.6, c, "Neon")
        line("Arrow", s * (14 + 5 * j), 21 - 4.5 * j, s * (10 + 5 * j), 21 - 4.5 * j, 0.126, 0.6, c, "Neon")
    # Fuel conduits and outer continuous glass parapet. Slotted bright hand rail.
    for axis in ("X", "Z"):
        if axis == "X":
            x, z, w, d, span = s * 135, 0, 1.1, 192, 96
        else:
            x, z, w, d, span = 0, s * 95, 270, 1.1, 135
        part("Kick_", x, 0.5, z, w, 1, d, dark, solid=True)
        part("Shield_", x, 2.8, z, w, 3.6, d, glass, "SmoothPlastic", alpha=0.69, solid=True)
        part("Handrail_", x, 4.73, z, w, 0.29, d, shell, solid=True)
        # Safety glass returns above the handrail to prevent an ordinary jump over the edge.
        part("SafetyGlass_", x, 6.42, z, w, 3.12, d, glass, "SmoothPlastic", alpha=0.92, solid=True)
        part("Guidelight_", x, -2, z, w * 1.02, 0.46, d * 1.02, ice, "Neon")
        for i in range(-span + 6, span, 18):
            part("Stanchion_", x or i, 2.4, z or i, 1.4, 4.8, 1.4, dark)
    # Side struts and diagonal mounting braces anchor the platform.
    for z in (-76, -12, 52):
        part("Spur_", s * 136, -6, z, 8, 13, 14, grey)
        part("Strut_", s * 121, -20, z, 42, 6, 12, dark, roll=35 * s)
        part("Mooring_", s * 140.3, -6, z, 0.78, 2, 10, orange, "Neon")
    # Baffles either side of the public observation point.
    for x in (41, 122):
        part("Lighthouse_", x * s, 12, -92, 3, 26, 3, dark, solid=True)
        part("Beacon_", x * s, 26, -92, 1.3, 2, 1.3, amber, "Neon")
        part("Shutter_", x * s, 16, -90.3, 0.6, 16, 0.46, ice, "Neon")

# Swept ceramic arches around the main hall. The roof is open to the planet.
for s in (-1, 1):
    for z in (-64, -15, 35, 78):
        part("Pylon_", 56 * s, 3, z, 7, 6, 9, dark, solid=True)
        part("Spindle_", 54 * s, 14, z, 4, 24, 7, grey, roll=9 * s, solid=True)
        part("SpindleFlank_", 51.9 * s, 14, z, 0.5, 21, 4, shell, roll=9 * s)
        part("Strip_", 51.5 * s, 14, z, 0.32, 14, 1.3, mint if s > 0 else amber, "Neon", roll=9 * s)
        part("Roof_", 42 * s, 29, z, 25, 4, 6, shell, roll=-27 * s)
        part("Truss_", 41 * s, 26.6, z, 23, 1.8, 4, dark, roll=-27 * s)
        part("Rooflight_", 41 * s, 25.6, z, 19, 0.5, 1.6, white, "Neon", roll=-27 * s)
    part("Skyrail_", s * 32, 34, 5, 4, 4, 156, dark)
    part("SkyrailCap_", s * 32, 36.3, 5, 4, 0.66, 156, shell)
    part("SkyrailLight_", s * 29.8, 34, 5, 0.5, 0.8, 151, ice, "Neon")
    part("Skyglass_", s * 42, 31.4, 5, 21, 0.48, 150, glass, "Glass", alpha=0.6, roll=-27 * s)
    # Hanging wayfinding fins, visible from either end.
    sign("Flag_", s * 48, 18.8, 35, 6.5, 10.8, "G" if s < 0 else "P", amber if s < 0 else mint, two=True)
    part("FlagBase_", s * 48, 13, 35, 6.5, 0.6, 0.72, amber if s < 0 else mint, "Neon")

# Cyan turbine bearing frames the primary show craft. Its bottom is buried in the podium.
for i in range(28):
    a = i * 2 * pi / 28
    for r, thick, w, z, col, mat in [
        (17.5, 1.65, 4.05, -31, dark, "Metal"),
        (16.54, 0.33, 3.68, -29.75, mint if i % 7 else amber, "Neon"),
        (18.7, 1.18, 3.94, -31, shell if i % 7 else brass, "Metal"),
    ]:
        part("Bearing_", -r * sin(a), 15 + r * cos(a), z, w, thick, 3, col, mat, roll=degrees(a))
    if i % 7 == 0:
        part("Latch_", -19.4 * sin(a), 15 + 19.4 * cos(a), -31, 4, 1.7, 5, brass, roll=degrees(a))
part("Crown", 0, 32, -27, 38, 5.6, 1, dark)
sign("Summit", 0, 32, -26.12, 36.8, 5.1, "Z E N I T H", white)
part("CrownAccent", 0, 28.94, -27, 22, 0.4, 1.3, amber, "Neon")
disk("Plinth", 0, 1.35, -27, 15, 2.7, dark, solid=True)
disk("Projector", 0, 2.84, -27, 13, 0.38, mint, "Neon", children=[light(mint, 1.75, 18)])
disk("Dais", 0, 3.25, -27, 12.45, 0.6, grey, solid=True)
disk("Iris", 0, 3.6, -27, 10.65, 0.16, night)
sign("Racing", 0, 2.3, -11.66, 19, 3.95, "GALACTIC RACING", white)
for i in range(20):
    a = i * 2 * pi / 20
    part("Compass_", 17 * sin(a), 0.034, -27 + 17 * cos(a), 3.8, 0.065, 0.42, shell, yaw=degrees(a))


def craft(x, y, z, size, angle, c, paint, glow):
    """Original staggered twin nacelle courier, nose in local +Z."""
    a = radians(angle)

    def piece(tag, u, v, w, width, height, depth, tint, m="Metal", twist=0, **kw):
        part(
            tag + "_",
            x + (u * cos(a) + w * sin(a)) * size,
            y + v * size,
            z + (-u * sin(a) + w * cos(a)) * size,
            width * size,
            height * size,
            depth * size,
            tint,
            m,
            yaw=angle + twist,
            **kw,
        )

    wedge = {"kind": "WedgePart"}
    piece("Keel", 0, 0, -0.5, 4.6, 1.65, 11, dark)
    piece("Nose", 0, 0.29, 6, 4.64, 1.18, 7, paint, twist=180, **wedge)
    piece("Load", 0, 0.5, -2.5, 5.1, 1.4, 10.1, paint)
    piece("Cockpit", 0, 1.36, -1.8, 3.57, 2.2, 4.1, night)
    piece("Windshield", 0, 1.58, 1.58, 3.54, 1.81, 3.25, glass, "Glass", twist=180, **wedge)
    piece("Shroud", 0, 1.7, -5.45, 3.5, 1.44, 3.2, c, **wedge)
    piece("Intake", 0, 1.58, -7.3, 2.72, 0.67, 2, night)
    piece("Belly", 0, -0.94, -0.7, 1.78, 0.38, 9.4, glow, "Neon")
    for s in (-1, 1):
        piece("Cheek", s * 2.2, 0.46, 4.4, 0.54, 0.91, 7.4, c, twist=180, **wedge)
        piece("Wing", s * 4.6, 0.13, -1.53, 7, 0.6, 4.3, paint, twist=26 * s)
        piece("Sweep", s * 4.8, 0.49, -1.79, 6.4, 0.21, 0.95, c, twist=26 * s)
        piece("Nacelle", s * 6.4, 0.08, -3.33, 6.3, 2.84, 2.84, dark, twist=90, shape="Cylinder")
        piece("Cowling", s * 6.4, 0.08, -2.4, 3.57, 3.16, 3.16, c, twist=90, shape="Cylinder")
        piece("Inlet", s * 6.4, 0.08, -0.44, 0.45, 2.9, 2.9, grey, twist=90, shape="Cylinder")
        piece("Spinner", s * 6.4, 0.08, -0.19, 0.12, 2.38, 2.38, night, twist=90, shape="Cylinder")
        piece("Rotor", s * 6.4, 0.08, -0.08, 0.16, 1.1, 1.1, glow, "Neon", twist=90, shape="Cylinder")
        piece("Port", s * 6.4, 0.08, -6.6, 0.41, 2.15, 2.15, glow, "Neon", twist=90, shape="Cylinder")
        piece("Fin", s * 6.9, 2.09, -4.91, 0.45, 4.3, 4.5, paint, twist=180, roll=-s * 16, **wedge)
        piece("Foil", s * 8.34, -0.16, -3.99, 4.55, 0.52, 2.21, paint, twist=s * 19)
        piece("Beacon", s * 10.56, -0.16, -4.8, 0.46, 0.53, 1.6, glow, "Neon")
        piece("Ski", s * 3.16, -0.5, 2.01, 1.1, 1.1, 10.5, grey)
        piece("Lamp", s * 3.16, -0.44, 7.44, 1.1, 0.74, 0.43, white, "Neon")


craft(0, 11, -25.7, 1.15, 31, orange, shell, mint)
for name, s, c, caption, sub in [
    ("Play", 1, mint, "출격   /   P", "01    DEPARTURES"),
    ("Garage", -1, amber, "차고   /   G", "02    GARAGE"),
    ("Rooms", 1, ice, "대기방", "03    OBSERVATORY"),
]:
    x, y, z = (103, 8, -46) if name == "Rooms" else (32 * s, 0, -5)
    disk(name + "Apron", x, y + 0.064, z - 3, 12.1, 0.128, dark)
    disk(name + "Lip", x, y + 0.15, z - 3, 10, 0.12, c, "Neon")
    disk(name + "Field", x, y + 0.23, z - 3, 9.5, 0.1, steel)
    for q in (-1, 1):
        part("Gate_", x + q * 10, y + 6.3, z - 5, 1.7, 12.6, 2.4, grey, solid=True)
        part("GateFlash_", x + q * 10, y + 6.4, z - 3.72, 0.46, 10.8, 0.29, c, "Neon")
    sign(name + "Board", x, y + 10, z - 5, 19.6, 5, caption, c, two=True)
    sign(name + "Subtitle", x, y + 6.3, z - 5, 19, 2.26, sub, shell, two=True)
    part(name + "Lintel", x, y + 12.9, z - 5, 22.3, 0.79, 3.15, shell)
    part(name + "Console", x, y + 1.6, z, 9, 3.2, 3, dark, solid=True, children=[prompt(name, caption)])
    part(name + "Key", x, y + 3.38, z, 9.24, 0.3, 3.28, c, "Neon", children=[light(c)])
    part(name + "Panel", x, y + 3.6, z, 8, 0.22, 2.5, night, pitch=8)
    for k in range(3):
        part("Keyline_", x + (k - 1) * 1.75, y + 3.81, z, 1.45, 0.13, 1.4, c, "Neon", pitch=8)

# West service apron, visible overhead repair crane and spare components.
for z, c, yaw in [(-47, mint, 23), (15, amber, 123)]:
    disk("Cradle_", -99, 0.6, z, 22, 1.2, dark, solid=True)
    disk("Contact_", -99, 1.28, z, 19.8, 0.25, c, "Neon")
    disk("Track_", -99, 1.5, z, 19.4, 0.32, grey, solid=True)
    craft(-99, 6.4, z, 1.48, yaw, blue if z < 0 else orange, shell, c)
    for s in (-1, 1):
        part("Lift_", -99 + s * 8, 2.8, z, 2.8, 3, 6, steel)
        part("Crane_", -99 + 25 * s, 13, z, 3, 26, 5, brass, solid=True)
        part("Brace_", -99 + 25 * s, 5, z, 5, 10, 7, grey, solid=True)
    # Bound the two low maintenance vessels, without making thin fins individually collidable.
    a = radians(yaw)
    for offset in (-9.5, 0, 9.5):
        part(
            "VesselVolume_",
            -99 + offset * cos(a) - 4.6 * sin(a),
            6.4,
            z - offset * sin(a) - 4.6 * cos(a),
            4.4 if offset else 7.5,
            4,
            9.2 if offset else 21,
            night,
            alpha=1,
            solid=True,
            yaw=yaw,
        )
    part("Hoist_", -99, 26, z, 57, 2.4, 6, dark)
    part("Gantry_", -87, 24, z, 10, 2, 6.5, orange)
    part("Lock_", -87, 21, z, 1.8, 4, 2.2, grey)
    part("Tip_", -87, 18.7, z, 3, 1, 3, c, "Neon")
sign("Service", -99, 23, 35, 34, 5, "SERVICE   /   02", amber, two=True)
part("ServiceArm", -124, 23, 25, 1.5, 2, 21, grey)
part("ServiceTie", -119, 23, 35, 7, 2, 1.5, grey)
for i in range(8):
    x, z = -121 + i % 4 * 9, 56 + 9 * (i // 4)
    h = 6 if i % 3 else 11
    part("Case_", x, h / 2, z, 8, h, 7, grey if i % 2 else brass, solid=True)
    for s in (-1, 1):
        part("Band_", x + 2.6 * s, h / 2, z, 0.83, h + 0.3, 7.3, dark)
    part("Decal_", x + 4.06, h * 0.78, z, 0.14, 0.81, 4.2, amber)

# East upper gallery, two continuous inclined approaches without jumps.
part("Observatory", 103, 4, -36, 66, 8, 120, steel, solid=True)
slope = degrees(atan2(8, 32))
for name, x, z, yaw in [("Rising", 54, -46, 0), ("Return", 104, 40, 90)]:
    part(name + "Ramp", x, 4 - 0.5 / cos(radians(slope)), z, hypot(32, 8), 1, 18, grey, solid=True, roll=slope, yaw=yaw)
    for side in (-1, 1):
        dx = side * 8.2 if yaw else 0
        dz = 0 if yaw else side * 8.2
        part("Ribbon_", x + dx, 4.04, z + dz, hypot(32, 8), 0.08, 0.57, ice, "Neon", roll=slope, yaw=yaw)
        part(
            "Guide_",
            x + dx * 1.1,
            5.5,
            z + dz * 1.1,
            hypot(32, 8),
            3,
            0.5,
            glass,
            "SmoothPlastic",
            alpha=0.61,
            solid=True,
            roll=slope,
            yaw=yaw,
        )
        part("GuideCap_", x + dx * 1.1, 7.08, z + dz * 1.1, hypot(32, 8), 0.3, 0.67, shell, roll=slope, yaw=yaw)
for x, z, w, d in [
    (70, -75, 1, 40),
    (70, -6, 1, 56),
    (82, 23, 24, 1),
    (124, 23, 22, 1),
    (103, -95, 66, 1),
    (135, -36, 1, 120),
]:
    part("Balustrade_", x, 10.3, z, w, 4.6, d, glass, "SmoothPlastic", solid=True, alpha=0.65)
    part("GalleryRail_", x, 12.67, z, w, 0.32, d, shell)
    part("GalleryStripe_", x, 8.48, z, w * 1.015, 0.6, d * 1.015, ice, "Neon")
    if x == 135 or z == -95:
        part("GalleryGlass_", x, 15, z, w, 4.4, d, glass, "SmoothPlastic", alpha=0.92, solid=True)
for z in (-77, -20, 6):
    for x in (81, 124):
        part("Bench_", x, 9, z, 10, 2, 3.8, dark, solid=True)
        part("Cushion_", x, 10.15, z, 10, 0.32, 3.8, grey)
        part("SeatLight_", x, 8.73, z + 1.93, 8, 0.28, 0.22, ice, "Neon")

# South promenade. Three boarding counters select actual routes via Concourse.
for i, (key, title, level, c) in enumerate(
    [
        ("Loop", "적동 자오선", "쉬움", amber),
        ("Metro", "청람 환승구", "보통", mint),
        ("Fjord", "유리빙하 협만", "어려움", "b49bff"),
    ]
):
    x = (1 - i) * 32
    part(key + "Gate", x, 7, 81, 30, 14, 3, dark, solid=True)
    part(key + "Trim", x, 14.5, 81, 30, 1, 4, shell)
    part(key + "Accent", x, 13.4, 79.42, 27, 0.38, 0.5, c, "Neon")
    sign(key + "Route", x, 10, 79, 27, 4.4, title, white, 180)
    sign(key + "Level", x, 6.1, 79, 27, 2.9, f"0{i + 1}   /   {level}", c, 180)
    part(key + "Desk", x, 1.7, 75, 14, 3.4, 3, grey, solid=True, children=[prompt("Course_" + key, title)])
    part(key + "Light", x, 3.5, 75, 14.5, 0.36, 3.2, c, "Neon")
    for side in (-1, 1):
        line("Way", x + side * 12, 78, x + side * 12, 55, 0.065, 0.75, c)
    for side in (-1, 1):
        part("CounterBand_", x + side * 6, 1.7, 73.44, 0.28, 3.3, 0.16, dark)
        part("PanelTrim_", x + side * 14, 6.5, 79.26, 0.46, 13, 0.62, grey)
    part("Reader_", x, 3.75, 75, 8, 0.18, 3.15, night)
    part("Scan_", x, 3.87, 75, 7, 0.09, 0.37, c, "Neon")
part("DeparturesSpine", 0, 18, 81, 99, 5, 3, steel)
sign("Dock", 0, 11, 82.91, 56, 5, "Z E N I T H    /   03", shell)
sign("Promenade", 0, 18, 79.15, 46, 4.7, "항로 선택   /   DESTINATIONS", white, 180)
for s in (-1, 1):
    part("Support_", s * 47, 9, 81, 2.4, 18, 4, shell, solid=True)

# Observation catwalk, guide lamps, viewing seats and an armillary display.
for k in (-1, 1):
    for ax in (1, 2):
        line("GuideLane", k * (31 + 2 * ax), -21, k * (31 + 2 * ax), -61, 0.095, 0.46, shell if ax == 1 else grey)
    line("StepLight", k * 31, -61, k * 18, -74, 0.084, 0.58, ice)
    x = k * 27
    part("ApronSeat_", x, 0.85, -79, 11, 1.7, 3.2, dark, solid=True)
    part("SeatTop_", x, 1.85, -79, 11, 0.3, 3.2, grey)
    part("SeatBack_", x, 2.2, -77.4, 11, 2, 0.67, grey, solid=True)
    part("SeatEnd_", x, 2.84, -77, 9, 0.26, 0.2, ice, "Neon")
    for j in range(5):
        part("DockStripe_", k * (9 + 5 * j), 0.062, -89, 0.85, 0.1, 4, shell, yaw=32)
    for z in (-78, -69, -60, -32, -23, -14, -5, 4, 13):
        part("Inlay_", 103 + k * 12.5, 8.023, z, 0.55, 0.052, 6, ice)
    line("BalconyEdge", 103 + k * 14, -84, 103 + k * 14, 21, 8.03, 0.51, dark)
    line("Direction", 104 + k * 8.2, 56, 104 + k * 8.2, 70, 0.085, 0.47, ice)
    for j in (-1, 1):
        x, z = 47 * k, 23 * j
        part("Plaque_", x, 0.028, z, 5, 0.06, 7, dark)
        for i in (-1, 0, 1):
            part("Plate_", x, 0.07, z + i * 1.8, 4, 0.05, 0.68, grey, yaw=12)
for k in range(3):
    y = 4.4 + k * 1.25
    part("GuideBar_", 47, y, 52.55, 2.3, 0.31, 0.62, ice, "Neon")
part("DirectionPole", 47, 4.75, 52, 3, 9.5, 1, dark, solid=True)
sign("DirectionRoom", 47, 11, 52, 23, 3.6, "전망대  /  대기방   >", ice)
sign("DirectionRoomBack", 47, 11, 51.29, 23, 3.6, "<   전망대  /  대기방", ice, yaw=180)
part("DirectionLamp", 47, 12.98, 52, 23, 0.4, 0.94, ice, "Neon")
disk("ArmillaryBase", 74, 1.14, 69, 12.4, 2.28, dark, solid=True)
disk("ArmillaryBand", 74, 2.42, 69, 12, 0.26, ice, "Neon")
disk("ArmillaryIris", 74, 2.79, 69, 11.5, 0.56, steel, solid=True)
part("Miniature", 74, 11.5, 69, 8, 8, 8, brass, "SmoothPlastic", shape="Ball", children=[light(amber)])
for i in range(24):
    a = i * 2 * pi / 24
    part("Orbit_", 74 + 8.6 * sin(a), 11.5, 69 + 8.6 * cos(a), 2.12, 0.15, 0.44, ice, "Neon", yaw=degrees(a))
    if i % 8 == 0:
        part("Satellite_", 74 + 8.6 * sin(a), 11.5, 69 + 8.6 * cos(a), 1.35, 1.35, 1.35, mint, "Neon", shape="Ball")
sign("OrbitalMap", 74, 1.93, 56.4, 16, 3.4, "ASTER  /  03", ice, yaw=180)
for side in (-1, 1):
    # Flexible service hoses on the crane cradles.
    for j in range(4):
        x = -104 + j * 3.6
        part("Tube_", x, 0.23, -16 + side * 1.75, 2.9, 0.31, 0.85, grey)
    part("Supply_", -99 + side * 18, 0.42, -16, 0.8, 0.84, 19, dark)
    part("Feed_", -99 + side * 18, 0.89, -16, 0.51, 0.14, 19, amber)
    line("Yard", -70 + side * 1.1, -84, -70 + side * 1.1, 68, 0.052, 0.57, amber)
    for n in range(10):
        part("BayStripe_", -70 + side * 3.1, 0.04, -75 + n * 15, 1.6, 0.073, 7, shell)

# Distant gas giant, pale tilted ring and an icy satellite. No skybox or asset IDs.
px, py, pz = 329, 160, -594
part("Aster", px, py, pz, 402, 402, 402, "c48053", "SmoothPlastic", shape="Ball")["Properties"]["CastShadow"] = False
part("Luna", -302, 147, -640, 114, 114, 114, "9fbac8", "SmoothPlastic", shape="Ball")["Properties"]["CastShadow"] = (
    False
)
for r, thickness, c in [(274, 26, "eee1bc"), (304, 13, "b29071")]:
    for i in range(36):
        a = radians(10 * i)
        t = radians(17)
        v = part(
            "Dust_",
            px + r * sin(a) * cos(t),
            py + r * sin(a) * sin(t),
            pz + r * cos(a),
            r * 0.176,
            2,
            thickness,
            c,
            "SmoothPlastic",
            yaw=degrees(a),
        )
        # Tilt the orbital plane about global Z after arranging each chord.
        co, si = cos(t), sin(t)
        frame = v["Properties"]["CFrame"]
        frame[3:9] = [round(u, 7) for u in [co * cos(a), -si, co * sin(a), si * cos(a), co, si * sin(a)]]
        v["Properties"]["CastShadow"] = False

for i, (x, z) in enumerate([(-245, -261), (285, 97), (-216, 213), (84, 349)]):
    # Distant docking pylons and two station-keeping courier ships.
    base = 12 + 17 * i
    part("Tether_", x, base - 112, z, 18, 220, 18, dark)
    for dy, r, h, c in [(0, 40, 12, steel), (7, 38, 2, ice), (11, 32, 6, shell), (-14, 26, 16, grey)]:
        disk("Collar_", x, base + dy, z, r, h, c, "Neon" if c == ice else "Metal")
    part("Mast_", x, base + 37, z, 5, 47, 5, grey)
    part("Strobe_", x, base + 61, z, 3.8, 3.8, 3.8, amber, "Neon")
    for s in (-1, 1):
        part("Solar_", x + s * 33, base + 43, z, 56, 18, 2, blue, pitch=25)
        part("SolarTruss_", x + s * 33, base + 43, z, 65, 2, 3, shell)
    if i < 2:
        craft(x + 21, base + 22, z - 9, 2.3, 129 - 85 * i, brass, shell, mint)


def verify_access(entries, prompts):
    # Conservative axis-aligned hulls around non-floor solids. Walk the designated
    # approaches with a 3.6 x 5.8 stud avatar envelope. This checks geometry only.
    bounds = []
    for name, p in entries.items():
        if not p["CanCollide"] or name in ("RisingRamp", "ReturnRamp", "Observatory"):
            continue
        x, y, z, *r = p["CFrame"]
        dx, dy, dz = [sum(abs(a) * b * 0.5 for a, b in zip(r[i : i + 3], p["Size"])) for i in (0, 3, 6)]
        bounds.append((name, x - OX, y, z, dx + 1.8, dy, dz + 1.8))

    def clear(x, z, ground):
        for name, cx, cy, cz, dx, dy, dz in bounds:
            if abs(cx - x) < dx and abs(cz - z) < dz and cy + dy > ground + 0.3 and cy - dy < ground + 5.8:
                raise AssertionError(f"{name} blocks passage near ({x:.1f}, {z:.1f})")

    assert entries["Apron"]["Size"] == [272, 5, 192]
    assert entries["Apron"]["CanCollide"] and entries["Apron"]["CFrame"][1] == -2.5
    assert entries["Observatory"]["CFrame"][:3] == [OX + 103, 4, -36]
    assert entries["Observatory"]["CanCollide"] and entries["Observatory"]["Size"] == [66, 8, 120]
    spawn = entries["Arrival"]
    assert spawn["CanCollide"] and spawn["CFrame"][1] + spawn["Size"][1] * 0.5 == 0.11
    for i in range(-17, 18):
        for j in range(29, 46):
            clear(i, j, 0.11)
    routes = [
        ("Play", [(32, 1)]),
        ("Garage", [(-32, 1)]),
        ("Course_Loop", [(32, 69)]),
        ("Course_Metro", [(0, 69)]),
        ("Course_Fjord", [(-32, 69)]),
        ("Rooms", [(18, 16), (18, -14), (23, -20), (23, -46), (38, -46), (70, -46), (90, -46), (90, -40), (103, -40)]),
        ("Rooms", [(33, 46), (58, 46), (92, 46), (92, 61), (104, 61), (104, 56), (104, 24), (104, -40)]),
    ]
    for key, route in routes:
        px, pz = 0, 37
        for x, z in route:
            steps = ceil(hypot(x - px, z - pz) * 2)
            for i in range(steps + 1):
                ax, az = px + (x - px) * i / steps, pz + (z - pz) * i / steps
                if ax >= 70 and az <= 24:
                    ground = 8
                elif 38 <= ax <= 70 and abs(az + 46) < 9:
                    ground = (ax - 38) / 4
                elif 24 <= az <= 56 and abs(ax - 104) < 9:
                    ground = (56 - az) / 4
                else:
                    ground = 0
                assert abs(ax) < 132 and abs(az) < 92
                clear(ax, az, ground)
            px, pz = x, z
        assert dist([px + OX, ground + 3, pz], prompts[key]) < 11, key
    print("Station geometry: clear spawn grid and 7 approach lines to 6 prompts, including both ramps.")


def validate():
    entries = {o["Name"]: o["Properties"] for o in parts}
    assert len(entries) == len(parts) < 1100
    assert entries["Arrival"]["Neutral"] and entries["Arrival"]["CFrame"][:3] == [OX, 0.055, 37]
    prompts = {}
    for o in parts:
        p = o["Properties"]
        assert p["Anchored"] and min(p["Size"]) > 0
        t = p["CFrame"][3:]
        assert all(
            abs(sum(t[3 * i + k] * t[3 * j + k] for k in range(3)) - (i == j)) < 1e-6
            for i in range(3)
            for j in range(3)
        )
        if o["Name"].startswith(("Aster", "Luna", "Dust_")):
            assert not p["CastShadow"] and not p["CanCollide"]
        for c in o.get("Children", []):
            if c["ClassName"] == "ProximityPrompt":
                assert c["Name"] not in prompts and c["Properties"]["MaxActivationDistance"] == 11
                prompts[c["Name"]] = p["CFrame"][:3]
    assert set(prompts) == {"Garage", "Play", "Rooms", "Course_Loop", "Course_Metro", "Course_Fjord"}
    assert min(dist(a, b) for a in prompts.values() for b in prompts.values() if a != b) > 22
    for key, center, run in [("RisingRamp", (54, -46), (32, 8, 0)), ("ReturnRamp", (104, 40), (0, 8, -32))]:
        p = entries[key]
        cf = p["CFrame"]
        assert (cf[0] - OX, cf[2]) == center
        assert dist([cf[k] * p["Size"][0] for k in (3, 6, 9)], run) < 0.001
        # Height of the top plane at either end. Account for body center offset.
        assert p["CanCollide"] and abs(p["Size"][0] - hypot(32, 8)) < 0.001
        assert abs(p["CFrame"][1] + p["Size"][1] / (2 * p["CFrame"][7]) - 4) < 0.001
    verify_access(entries, prompts)
    print(
        f"Zenith station: {len(parts)} anchored pieces, {sum(v['CanCollide'] for v in entries.values())} solids, "
        f"{len(prompts)} separate interaction zones, 272 x 192 apron, two 1:4 ramps."
    )


if __name__ == "__main__":
    validate()
    body = (
        '{"ClassName":"Model","Children":[\n'
        + ",\n".join(json.dumps(v, separators=(",", ":"), ensure_ascii=False) for v in parts)
        + "\n]}\n"
    )
    if "--check" in sys.argv:
        assert OUT.read_text(encoding="utf-8") == body, "Regenerate with python3 scripts/zenith_station.py"
    else:
        OUT.parent.mkdir(parents=True, exist_ok=True)
        OUT.write_text(body, encoding="utf-8")
