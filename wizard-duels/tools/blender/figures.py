"""The wizards of the duels, second generation: storybook figures with real faces, layered cloth and hair.
Faces are smooth blends of simple shapes; all looks are our own and not based on actors.
The people are described in looks.py; the three first ones have their own function here.
python tools/blender/figures.py <out dir> [name] [pose] [samples]   (needs `pip install bpy`)"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from kit import *

GOLD = (0.93, 0.7, 0.3)
SILVER = (0.8, 0.82, 0.86)
FRONT = -math.pi / 2
# blink = idle with closed eyes; ready = the spell is being drawn; dodge = stepping to another lane
POSES = ["idle", "blink", "ready", "cast", "hurt", "dodge", "win", "lose"]
SHUT = {"hurt": 22, "blink": 58, "lose": 24, "win": 8}      # how far the eyelids close, in degrees
NOD = {"hurt": (-0.12, 0.13), "lose": (0.3, 0.07), "win": (-0.1, -0.07), "dodge": (0.06, -0.12), "ready": (0.05, 0.05)}   # head: forward, sideways


# --- materials ---

def _nodes(m):
    return m.node_tree.nodes, m.node_tree.links, m.node_tree.nodes["Principled BSDF"]


def cloth(color, deep=0.55, sheen=0.6, weave=70.0):
    """Cloth: soft shine at the edges, a little worn, darker towards the floor."""
    m = bpy.data.materials.new("cloth")
    m.use_nodes = True
    n, l, b = _nodes(m)
    lin = [c ** 2.2 for c in color]
    pos = n.new("ShaderNodeNewGeometry")
    split = n.new("ShaderNodeSeparateXYZ")
    l.new(pos.outputs["Position"], split.inputs[0])
    height = n.new("ShaderNodeMapRange")
    height.inputs["From Max"].default_value = 1.3
    height.inputs["To Min"].default_value = deep
    l.new(split.outputs["Z"], height.inputs["Value"])
    blotch = n.new("ShaderNodeTexNoise")
    blotch.inputs["Scale"].default_value = 3.5
    wear = n.new("ShaderNodeMapRange")
    wear.inputs["From Min"].default_value, wear.inputs["From Max"].default_value = 0.3, 0.7
    wear.inputs["To Min"].default_value, wear.inputs["To Max"].default_value = 0.82, 1.16
    l.new(blotch.outputs["Fac"], wear.inputs["Value"])
    both = n.new("ShaderNodeMath")
    both.operation = "MULTIPLY"
    l.new(height.outputs[0], both.inputs[0])
    l.new(wear.outputs[0], both.inputs[1])
    tint = n.new("ShaderNodeVectorMath")
    tint.operation = "SCALE"
    tint.inputs[0].default_value = lin
    l.new(both.outputs[0], tint.inputs["Scale"])
    l.new(tint.outputs[0], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.82
    b.inputs["Sheen Weight"].default_value = sheen
    b.inputs["Sheen Tint"].default_value = (*[min(1, c * 1.5 + 0.12) for c in lin], 1)
    grain = n.new("ShaderNodeTexNoise")
    grain.inputs["Scale"].default_value = weave
    bump = n.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.14
    bump.inputs["Distance"].default_value = 0.02
    l.new(grain.outputs["Fac"], bump.inputs["Height"])
    l.new(bump.outputs[0], b.inputs["Normal"])
    return m


def skin_mat(color):
    m = bpy.data.materials.new("skin")
    m.use_nodes = True
    n, l, b = _nodes(m)
    b.inputs["Base Color"].default_value = (*[c ** 2.2 for c in color], 1)
    b.inputs["Roughness"].default_value = 0.52
    b.inputs["Subsurface Weight"].default_value = 0.22
    b.inputs["Subsurface Radius"].default_value = (0.08, 0.03, 0.015)
    return m


def metal(color, rough=0.28):
    return mat(color, rough, 0, 0.9)


# --- shapes ---

def blend(parts, material, voxel=0.011, smooth=6, parent=None):
    """Melts balls and tubes together into one soft shape."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        for mod in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=mod.name)
        o.parent = None
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    o = bpy.context.object
    r = o.modifiers.new("r", "REMESH")
    r.mode, r.voxel_size, r.use_smooth_shade = "VOXEL", voxel, True
    k = o.modifiers.new("k", "SMOOTH")
    k.factor, k.iterations = 0.6, smooth
    o.data.materials.clear()
    o.data.materials.append(material)
    o.parent = parent
    return o


def drape(profile, material, parent, folds=0.05, count=9, seed=0, gap=None, hem=0.03, sides=144, rows=26, thick=0.018, shift=(0, 0)):
    """Hanging cloth around the body. profile = (height, width, depth) from the top down. Folds grow towards the hem.
    gap = opening at the front in radians, (at the top, at the hem)."""
    g = random.Random(seed)
    waves = [(count + g.randint(-2, 3), g.uniform(0, math.tau), g.uniform(0.5, 1)) for _ in range(3)]
    verts, faces = [], []
    for i in range(rows):
        t = i / (rows - 1)
        k = t * (len(profile) - 1)
        a = min(int(k), len(profile) - 2)
        f = k - a
        f = f * f * (3 - 2 * f) * 0.5 + f * 0.5
        z, rx, ry = [profile[a][j] * (1 - f) + profile[a + 1][j] * f for j in range(3)]
        for s in range(sides + (1 if gap else 0)):
            u = s / sides
            open_now = (gap[0] * (1 - t) + gap[1] * t) if gap else 0
            ang = FRONT + open_now / 2 + u * (math.tau - open_now)
            wave = sum(w * math.cos(ang * c + ph + t * 0.6) for c, ph, w in waves) / 2.2
            r = 1 + folds * (0.15 + t) * wave
            drop = hem * t * wave
            verts.append((shift[0] * t + math.cos(ang) * rx * r, shift[1] * t + math.sin(ang) * ry * r, z + drop))
    row = sides + (1 if gap else 0)
    for i in range(rows - 1):
        for s in range(sides):
            q = (s + 1) % row
            faces.append((i * row + s, (i + 1) * row + s, (i + 1) * row + q, i * row + q))
    o = mesh("drape", verts, faces, material, True, parent)
    m = o.modifiers.new("t", "SOLIDIFY")
    m.thickness, m.offset = thick, 0
    m = o.modifiers.new("s", "SUBSURF")
    m.levels = m.render_levels = 1
    return o


def lid(pos, r, a0, a1, material, parent, tilt=0.0):
    """Part of a ball around the eye, from angle a0 to a1 around the sideways axis (0 = straight ahead, 90 = up)."""
    verts, faces = [], []
    n, k = 18, 10
    for i in range(k + 1):
        a = math.radians(a0 + (a1 - a0) * i / k)
        for s in range(n + 1):
            e = math.pi * s / n
            verts.append((r * math.cos(e), -r * math.sin(e) * math.cos(a), r * math.sin(e) * math.sin(a)))
    for i in range(k):
        for s in range(n):
            faces.append((i * (n + 1) + s, i * (n + 1) + s + 1, (i + 1) * (n + 1) + s + 1, (i + 1) * (n + 1) + s))
    o = mesh("lid", verts, faces, material, True, parent)
    o.location = pos
    o.rotation_euler = (0, tilt, 0)
    m = o.modifiers.new("t", "SOLIDIFY")
    m.thickness, m.offset = 0.008, 1
    return o


def lock(points, thick, material, parent, flat=0.6):
    """A lock of hair: thin at both ends."""
    n = len(points)
    radii = [thick * (0.35 + 0.65 * math.sin(math.pi * min(1, (i + 0.6) / n) ** 0.8)) for i in range(n - 1)] + [thick * 0.08]
    return tube(points, radii, material, parent, 12, flat, 2)


def star(pos, normal, size, material, parent, points=5):
    pts = []
    for i in range(points * 2):
        r = size if i % 2 == 0 else size * 0.42
        a = math.pi / 2 + math.pi * i / points
        pts.append((math.cos(a) * r, math.sin(a) * r, 0.0))
    o = mesh("star", pts, [tuple(range(len(pts)))], material, False, parent)
    o.location = pos
    o.rotation_euler = Vector(normal).to_track_quat("Z", "Y").to_euler()
    m = o.modifiers.new("t", "SOLIDIFY")
    m.thickness = 0.008
    return o


# --- parts of a wizard ---

class Face:
    """Sizes of a head around its middle; the face looks towards -y."""
    def __init__(self, **k):
        self.wide, self.long, self.jaw, self.chin = 0.255, 0.29, 0.17, 0.09
        self.nose = (0.05, 0.075, 0.05)      # width, length forward, drop
        self.eye, self.apart = 0.062, 0.112
        self.lid_top, self.lid_low = 38, -42
        self.lid_tilt = 0.0
        self.iris = (0.3, 0.45, 0.25)
        self.brow = (0.02, 0.0)              # thickness, tilt (positive = stern)
        self.mouth = "calm"
        self.cheeks = 0.085
        self.lashes = False
        self.soft = False                    # fuller, younger cheeks
        self.lips = ((0.66, 0.3, 0.27), 0.066)
        self.__dict__.update(k)


def big_head(root, hz, pose="idle", k=1.16):
    """Everything on this parent is drawn larger from the neck up, a storybook head, and nods with the pose."""
    neck = bpy.data.objects.new("neck", None)
    top = bpy.data.objects.new("big", None)
    for o in (neck, top):
        bpy.context.scene.collection.objects.link(o)
    nod = NOD.get(pose, (0, 0))
    neck.parent, neck.location, neck.scale = root, (0, 0, hz - 0.33), (k, k, k)
    neck.rotation_euler = (nod[0], nod[1], 0)
    top.parent, top.location = neck, (0, 0, 0.33 - hz)
    return top


def head(F, hz, skin, brow_mat, root, pose):
    parts = [
        ball((0, 0.01, hz + 0.05), (F.wide, 0.25, F.long * 0.85)  , skin),
        ball((0, -0.05, hz - 0.1), (F.jaw * 1.12, 0.18, F.long * 0.62), skin),
        ball((0, -0.12, hz - F.long * 0.93), (F.chin, 0.075, 0.062), skin),
    ]
    if F.soft:
        parts.append(ball((0, -0.045, hz - 0.115), (F.wide * 0.9, 0.19, 0.17), skin))
        parts.append(ball((0, -0.075, hz - 0.19), (F.wide * 0.68, 0.16, 0.12), skin))
    for s in (-1, 1):
        parts.append(ball((s * F.wide * (0.46 if F.soft else 0.52), -0.155, hz - (0.1 if F.soft else 0.085)), (F.cheeks, 0.058 if F.soft else 0.066, 0.075), skin))
        parts.append(ball((s * F.apart, -0.185, hz + 0.105), (0.085, 0.05, 0.035), skin))
        parts.append(ball((s * F.wide * 1.0, 0.02, hz - 0.02), (0.035, 0.055, 0.08), skin))
    w, forward, drop = F.nose or (0.02, 0.0, 0.0)
    parts.append(tube([(0, -0.2, hz + 0.05), (0, -0.235 - forward * 0.45, hz - 0.01), (0, -0.24 - forward, hz - 0.035 - drop)], [w * 0.55, w * 0.62, w * 0.8], skin, None, 14, 1, 1))
    if F.nose:
        parts.append(ball((0, -0.24 - forward * 0.85, hz - 0.045 - drop), (w, w * 0.9, w * 0.78), skin))
    parts.append(tube([(0, 0.03, hz - 0.45), (0, 0.02, hz - 0.15)], [0.1, 0.11], skin, None, 16, 1, 1))
    blend(parts, skin, 0.011, 16, root)
    white, ink = mat((0.97, 0.96, 0.93), 0.25), mat((0.05, 0.04, 0.05), 0.15)
    if not F.nose:
        for s in (-1, 1):
            ball((s * 0.014, -0.262, hz - 0.045), (0.006, 0.012, 0.02), ink, root, (0, s * 0.35, 0))
    shut = SHUT.get(pose, 0)
    for s in (-1, 1):
        at = Vector((s * F.apart, -0.183, hz + 0.022))
        ball(at, F.eye, white, root)
        look = Vector((-s * 0.06, -1, -0.04)).normalized()
        iris = ball(at + look * F.eye * 0.72, (F.eye * 0.62, F.eye * 0.34, F.eye * 0.66), mat(F.iris, 0.2), root)
        ball(at + look * F.eye * 0.93, (F.eye * 0.33, F.eye * 0.16, F.eye * 0.36), ink, root)
        ball(at + look * F.eye * 1.05 + Vector((-0.016, 0, 0.018)), 0.0105, mat((1, 1, 1), 0.2, 2.0), root)
        lid(at, F.eye * 1.1, F.lid_top - shut, 125, skin, root, s * F.lid_tilt)
        lid(at, F.eye * 1.08, F.lid_low + shut * 0.8, -120, skin, root)
        if F.lashes:
            a = math.radians(F.lid_top - shut)
            line = [at + Vector((math.cos(e) * F.eye * 1.16 * s, -math.sin(e) * F.eye * 1.16 * math.cos(a) - 0.004, math.sin(e) * F.eye * 1.16 * math.sin(a) + 0.012 * max(0, math.cos(e)) ** 2)) for e in [math.pi * i / 12 for i in range(13)]]
            tube(line, [0.004 + 0.008 * (1 - i / 12) for i in range(13)], ink, root, 8, 1, 1)
        thick, tilt = F.brow
        lift = {"cast": 0.02, "ready": 0.012, "win": 0.024}.get(pose, 0)
        if pose == "lose":
            tilt = -0.12
        inner = (s * (F.apart - 0.065), -0.265, hz + 0.115 - tilt * 0.35 + lift)
        mid = (s * (F.apart + 0.01), -0.262, hz + 0.138 + tilt * 0.15 + lift)
        outer = (s * (F.apart + 0.082), -0.215, hz + 0.112 + tilt * 0.2 + lift)
        tube([inner, mid, outer], [thick, thick * 1.05, thick * 0.3], brow_mat, root, 12, 0.8, 2)
    lips, lw = mat(F.lips[0], 0.5), F.lips[1]
    my, mz, back = (-0.243, hz - 0.175, 0.01) if F.soft else (-0.232, hz - 0.178, 0.024)
    if F.mouth != "none":
        if pose == "hurt":
            ball((0, my - 0.005, mz), (0.036, 0.02, 0.03), mat((0.3, 0.08, 0.08)), root)
        else:
            up = {"calm": 0.006, "smile": 0.022, "stern": -0.006, "grin": 0.03}[{"win": "smile", "lose": "stern"}.get(pose, F.mouth)] - (0.012 if pose == "lose" else 0)
            if F.mouth == "grin" and pose != "lose":
                ball((0, my + 0.012, mz + 0.002), (lw * 0.84, 0.02, 0.024), white, root)
                for low in (0.016, -0.024):
                    tube([(-lw, my + back, mz + up), (0, my - (0.01 if low > 0 else 0.026), mz + low), (lw, my + back, mz + up)], [0.006, 0.0095, 0.006], lips, root, 10, 1, 2)
            else:
                tube([(-lw, my + back, mz + up), (0, my - 0.004, mz - 0.004), (lw, my + back, mz + up)], [0.006, 0.0125, 0.006], lips, root, 10, 1, 2)


def hand(at, towards, grip, skin, root, side):
    """Palm with fingers. grip = round a wand."""
    d = Vector(towards).normalized()
    across = d.cross(Vector((0, 0, 1))).normalized()
    up = across.cross(d).normalized()
    at = Vector(at)
    parts = [ball(at + d * 0.035, (0.052, 0.052, 0.05), skin), tube([at - d * 0.09, at + d * 0.02], [0.034, 0.042], skin, None, 12, 1, 1)]
    for i in range(4):
        base = at + d * 0.055 + across * (i - 1.5) * 0.027 * side
        if grip:
            parts.append(tube([base + up * 0.02, base + d * 0.045 + up * 0.012, base + d * 0.04 - up * 0.035, base + d * 0.005 - up * 0.042], [0.0175, 0.018, 0.0165, 0.013], skin, None, 10, 1, 1))
        else:
            parts.append(tube([base, base + d * 0.055 - up * 0.012, base + d * (0.1 - abs(i - 1.3) * 0.012) - up * 0.04], [0.0185, 0.017, 0.011], skin, None, 10, 1, 1))
    parts.append(tube([at + d * 0.01 - across * 0.035 * side, at + d * 0.05 - across * 0.062 * side, at + d * 0.09 - across * 0.05 * side], [0.021, 0.019, 0.012], skin, None, 10, 1, 1))
    return blend(parts, skin, 0.008, 3, root)


def sleeve(a, elbow, wrist, cuff, material, trim, root, lining=None, start=0.12):
    """From shoulder to wrist; a wide cuff hangs down like in old drawings."""
    a, elbow, wrist = Vector(a), Vector(elbow), Vector(wrist)
    pts, n = [], 12
    for i in range(n):
        t = i / (n - 1)
        pts.append((1 - t) ** 2 * a + 2 * t * (1 - t) * elbow + t * t * wrist)
    verts, faces, sides = [], [], 40
    for i, p in enumerate(pts):
        t = i / (n - 1)
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        u = d.cross(Vector((0, 0, 1))).normalized()
        v = u.cross(d).normalized()
        r = start * (1 - t) + 0.075 * t + cuff * t ** 3
        for s in range(sides):
            ang = math.tau * s / sides
            hang = max(0.0, -math.sin(ang)) * cuff * 1.5 * t ** 3
            wrinkle = 1 + 0.05 * math.sin(t * 23 + 2 * math.cos(ang)) * math.sin(math.pi * t)
            verts.append(p + u * math.cos(ang) * r * wrinkle + v * (math.sin(ang) * r * wrinkle) + Vector((0, 0, -hang)))
    for i in range(n - 1):
        for s in range(sides):
            q = (s + 1) % sides
            faces.append((i * sides + s, i * sides + q, (i + 1) * sides + q, (i + 1) * sides + s))
    o = mesh("sleeve", verts, faces, material, True, root)
    m = o.modifiers.new("t", "SOLIDIFY")
    m.thickness, m.offset = 0.02, 0
    m = o.modifiers.new("s", "SUBSURF")
    m.levels = m.render_levels = 2
    ring = [verts[(n - 1) * sides + s] for s in range(sides)]
    braid(ring + ring[:1], 0.016, trim, root)
    ball(a, start * 1.05, material, root)


def braid(points, thick, material, root):
    """A round trim along any line."""
    c = bpy.data.curves.new("braid", "CURVE")
    c.dimensions, c.bevel_depth, c.bevel_resolution = "3D", thick, 3
    sp = c.splines.new("POLY")
    sp.points.add(len(points) - 1)
    for i, p in enumerate(points):
        sp.points[i].co = (*p, 1)
    c.materials.append(material)
    o = bpy.data.objects.new("braid", c)
    bpy.context.scene.collection.objects.link(o)
    o.parent = root
    return o


def hem_braid(drape_obj, sides_row, thick, material, root, open_front=False):
    """Trim along the lowest row of a drape (and up the front when it is open)."""
    v = [x.co.copy() for x in drape_obj.data.vertices]
    last = v[-sides_row:]
    if open_front:
        rows = len(v) // sides_row
        line = [v[i * sides_row] for i in range(rows)] + last[1:-1] + [v[(i + 1) * sides_row - 1] for i in range(rows - 1, -1, -1)]
        braid(line, thick, material, root)
    else:
        braid(last + last[:1], thick, material, root)


def hat(at, material, band, root, brim=0.5, tall=0.95, lean=(0.2, 0.1), wide=0.285, tilt=-0.16, crumple=1.0, wavy=0.05, seed=1, tip=None, stovepipe=False):
    """A soft pointed hat; the brim lifts at the front so the face stays visible from above."""
    g = random.Random(seed)
    top = bpy.data.objects.new("hat", None)
    bpy.context.scene.collection.objects.link(top)
    top.parent, top.location, top.rotation_euler = root, at, (tilt, 0, 0)
    verts, faces, sides = [], [], 96
    rings = [0.86, 1.0, 1.0 + (brim / wide - 1) * 0.35, 1.0 + (brim / wide - 1) * 0.72, brim / wide]
    ph = g.uniform(0, 6)
    for i, k in enumerate(rings):
        out = max(0.0, (k - 1) / (brim / wide - 1))
        for s in range(sides):
            a = math.tau * s / sides
            front = max(0.0, -math.sin(a))
            z = out * (0.05 * front + wavy * math.sin(3 * a + ph)) - 0.05 * out ** 2 * abs(math.cos(a)) - (0.03 if i == 0 else 0)
            shrink = 1 - 0.16 * front * out
            verts.append((math.cos(a) * wide * k * shrink, math.sin(a) * wide * 0.95 * k * shrink, z))
    for i in range(len(rings) - 1):
        for s in range(sides):
            q = (s + 1) % sides
            faces.append((i * sides + s, (i + 1) * sides + s, (i + 1) * sides + q, i * sides + q))
    o = mesh("brim", verts, faces, material, True, top)
    m = o.modifiers.new("t", "SOLIDIFY")
    m.thickness, m.offset = 0.028, 0
    m = o.modifiers.new("s", "SUBSURF")
    m.levels = m.render_levels = 2
    rim = verts[-sides:]
    braid(rim + rim[:1], 0.017, material, top)
    n = 15
    pts, radii = [], []
    for i in range(n):
        t = i / (n - 1)
        bend = t ** 2.4
        kink = 0.035 * crumple * math.sin(t * 13 + seed) * math.sin(math.pi * t)
        pts.append((lean[0] * bend + kink, lean[1] * bend + kink * 0.6, tall * t - 0.25 * abs(lean[0]) * bend))
        radii.append(wide * (1 - t) ** 0.92 * (1 + 0.075 * crumple * math.sin(t * 19 + seed * 2) * (t > 0.12)) + 0.012)
    if stovepipe:
        pts = [(lean[0] * z / tall, lean[1] * z / tall, z) for z in (0, tall * 0.33, tall * 0.66, tall * 0.97, tall, tall)]
        radii = [wide, wide * 0.93, wide * 0.97, wide * 1.08, wide * 1.04, wide * 0.02]
    tube(pts, radii, material, top, 48, 0.95, 2)
    low = [Vector(pts[0]) + Vector((0, 0, z)) for z in (0.02, 0.035, 0.105, 0.12)]
    b = tube(low, [wide * 0.985, wide * 1.03, wide * 0.985, wide * 0.93], band[0], top, 48, 0.95, 0)
    if len(band) > 1:            # tartan: squares in turn, with thin lines over them
        for m in band[1:]:
            b.data.materials.append(m)
        for p in b.data.polygons:
            if len(p.vertices) == 4:
                p.material_index = (p.index % 48 // 3) % 2
        for z, m in ((0.05, band[2]), (0.088, band[2]), (0.069, band[3])):
            braid([(math.cos(a) * wide * 1.022, math.sin(a) * wide * 0.975, z) for a in [math.tau * i / 48 for i in range(49)]], 0.0045, m, top)
    if tip:
        ball(pts[-1], 0.045, tip, top)
    return top


def wand(at, towards, wood, magic, root, pose):
    d = Vector(towards).normalized()
    at = Vector(at)
    tube([at - d * 0.1, at - d * 0.085, at - d * 0.02, at + d * 0.05, at + d * 0.07, at + d * 0.09, at + d * 0.42],
         [0.02, 0.032, 0.025, 0.03, 0.035, 0.022, 0.013], wood, root, 14, 1, 1)
    end = at + d * 0.43
    ball(end, 0.034 if pose != "cast" else 0.05, mat(magic, 0.4, 2.0 if pose != "cast" else 5.0), root)


def boots(x, material, sole, root, y=-0.12):
    for s in (-1, 1):
        parts = [ball((s * x, y - 0.06, 0.055), (0.075, 0.13, 0.055), material), tube([(s * x, y + 0.04, 0.05), (s * x, y + 0.05, 0.3)], [0.068, 0.07], material, None, 14, 1, 1)]
        blend(parts, material, 0.013, 4, root)
        ball((s * x, y - 0.055, 0.014), (0.083, 0.14, 0.018), sole, root)


# --- the wizards ---

def arms(pose, sh, wide):
    """Shoulder, elbow, wrist and direction of the hand for the wand arm and the other arm (wand on the left of the picture)."""
    s = -1
    if pose == "cast":
        w = ((s * wide, 0, sh), (s * (wide + 0.2), -0.16, sh - 0.1), (s * 0.42, -0.5, sh + 0.2), (0.12, -0.75, 0.55))
        o = ((-s * wide, 0, sh), (-s * (wide + 0.26), 0.05, sh - 0.22), (-s * 0.62, -0.12, sh - 0.42), (0.35, -0.5, -0.35))
    elif pose == "hurt":
        w = ((s * wide, 0, sh), (s * (wide + 0.25), 0.02, sh - 0.1), (s * 0.72, -0.18, sh + 0.12), (-0.5, -0.3, 0.6))
        o = ((-s * wide, 0, sh), (-s * (wide + 0.25), 0.0, sh - 0.12), (-s * 0.7, -0.25, sh + 0.04), (0.4, -0.5, 0.5))
    elif pose == "ready":
        w = ((s * wide, 0, sh), (s * (wide + 0.34), 0.06, sh - 0.12), (s * 0.66, -0.12, sh + 0.24), (0.3, -0.15, 0.85))
        o = ((-s * wide, 0, sh), (-s * (wide + 0.24), 0.0, sh - 0.3), (-s * 0.4, -0.42, sh - 0.3), (0.25, -0.7, 0.35))
    elif pose == "dodge":
        w = ((s * wide, 0, sh), (s * (wide + 0.26), 0.02, sh - 0.2), (s * 0.72, -0.16, sh - 0.28), (-0.45, -0.4, 0.5))
        o = ((-s * wide, 0, sh), (-s * (wide + 0.26), 0.05, sh - 0.1), (-s * 0.76, -0.05, sh - 0.12), (0.8, -0.2, 0.1))
    elif pose == "win":
        w = ((s * wide, 0, sh), (s * (wide + 0.32), 0.03, sh + 0.02), (s * 0.68, -0.08, sh + 0.46), (0.0, -0.05, 1.0))
        o = ((-s * wide, 0, sh), (-s * (wide + 0.48), 0.06, sh - 0.3), (-s * 0.4, -0.2, sh - 0.52), (-0.7, -0.35, -0.3))
    elif pose == "lose":
        w = ((s * wide, 0, sh - 0.04), (s * (wide + 0.13), 0.02, sh - 0.42), (s * 0.39, -0.24, sh - 0.74), (0.05, -0.55, -0.8))
        o = ((-s * wide, 0, sh - 0.04), (-s * (wide + 0.13), 0.02, sh - 0.42), (-s * 0.39, -0.2, sh - 0.74), (-0.05, -0.3, -0.9))
    else:
        w = ((s * wide, 0, sh), (s * (wide + 0.2), 0.03, sh - 0.4), (s * 0.44, -0.42, sh - 0.36), (-0.12, -0.62, 0.7))
        o = ((-s * wide, 0, sh), (-s * (wide + 0.2), 0.05, sh - 0.35), (-s * 0.47, -0.16, sh - 0.68), (0.15, -0.35, -0.75))
    return w, o


def put_arms(pose, sh, wide, cloth_mat, trim, skin, cuff, wood, magic, root, under=None, start=0.12):
    for i, (a, e, h, d) in enumerate(arms(pose, sh, wide)):
        d = Vector(d).normalized()
        h = Vector(h)
        sleeve(a, e, h, cuff, cloth_mat, trim, root, start=start)
        if under:
            tube([h - d * 0.1, h + d * 0.035], [0.055, 0.05], under, root, 16, 1, 1)
        hand(h + d * 0.09, d, i == 0, skin, root, 1 if i == 0 else -1)
        if i == 0:
            up = (d.cross(Vector((0, 0, 1))).normalized()).cross(d).normalized()
            wand(h + d * 0.165 - up * 0.008, d + up * 0.55, wood, magic, root, pose)


def mcgonagall(root, pose):
    skin = skin_mat((0.94, 0.74, 0.63))
    green, deep, black = cloth((0.1, 0.42, 0.3)), cloth((0.06, 0.25, 0.2)), cloth((0.13, 0.13, 0.16))
    silver, grey = metal(SILVER), mat((0.3, 0.29, 0.31), 0.5)
    streak = mat((0.66, 0.66, 0.69), 0.45)
    boots(0.13, mat((0.12, 0.09, 0.09), 0.35), mat((0.06, 0.04, 0.04)), root)
    drape([(1.5, 0.12, 0.11), (1.32, 0.22, 0.17), (1.0, 0.185, 0.155), (0.7, 0.27, 0.23), (0.35, 0.37, 0.32), (0.06, 0.45, 0.39)], deep, root, 0.07, 12, 3)
    coat = drape([(1.56, 0.13, 0.12), (1.47, 0.27, 0.18), (1.25, 0.265, 0.205), (0.98, 0.235, 0.195), (0.62, 0.35, 0.31), (0.17, 0.52, 0.45)], green, root, 0.13, 10, 5, (0.35, 1.0), 0.035)
    hem_braid(coat, 145, 0.0125, silver, root, True)
    # high collar
    drape([(1.76, 0.235, 0.2), (1.64, 0.185, 0.155), (1.52, 0.17, 0.14)], green, root, 0.0, 9, 1, (1.9, 0.7), 0, rows=10)
    tube([(0, 0.0, 1.5), (0, 0.0, 1.62)], [0.115, 0.108], black, root, 24, 1, 1)
    # thistle brooch
    ball((0, -0.205, 1.46), (0.034, 0.022, 0.034), silver, root)
    for a in (-0.5, 0, 0.5):
        lock([(0, -0.21, 1.48), (math.sin(a) * 0.05, -0.215, 1.545)], 0.013, mat((0.65, 0.4, 0.85), 0.4), root)
    F = Face(wide=0.232, long=0.29, jaw=0.145, chin=0.06, nose=(0.03, 0.06, 0.03), cheeks=0.08, iris=(0.25, 0.6, 0.4), lashes=True, lips=((0.72, 0.22, 0.25), 0.045),
             brow=(0.0125, 0.05), mouth="stern", lid_top=42, lid_tilt=0.12, eye=0.071, apart=0.103)
    hz = 1.95
    H = big_head(root, hz, pose)
    head(F, hz, skin, grey, H, pose)
    # hair combed back into a bun, with a silver streak
    blend([ball((0, 0.075, hz + 0.05), (0.25, 0.225, 0.27), grey)], grey, 0.015, 3, H)
    for i in range(15):
        a = math.radians(-105 + i * 15)
        x, up = math.sin(a), math.cos(a)
        lock([(x * 0.13, -0.225, hz + 0.19 + up * 0.03), (x * 0.262, -0.12 + 0.03 * abs(x), hz + 0.06 + up * 0.16), (x * 0.275, 0.05, hz + 0.0 + up * 0.225), (x * 0.18, 0.24, hz + 0.02 + up * 0.12), (0, 0.3, hz)], 0.047, streak if i in (2, 11) else grey, H)
    ball((0.0, 0.33, hz - 0.03), (0.13, 0.1, 0.13), grey, H)
    for s in (-1, 1):
        ball((s * 0.238, -0.02, hz - 0.115), (0.014, 0.014, 0.022), silver, H)
        x, z, w, h = s * 0.104, hz + 0.004, 0.079, 0.06
        k = 0.018
        braid([(x - w + k, -0.272, z - h), (x + w - k, -0.272, z - h), (x + w, -0.272, z - h + k), (x + w, -0.272, z + h - k), (x + w - k, -0.272, z + h), (x - w + k, -0.272, z + h), (x - w, -0.272, z + h - k), (x - w, -0.272, z - h + k), (x - w + k, -0.272, z - h)], 0.0068, silver, H)
        braid([(s * 0.183, -0.272, z + 0.02), (s * 0.245, -0.02, z - 0.02)], 0.006, silver, H)
    braid([(-0.026, -0.272, hz + 0.01), (0, -0.285, hz + 0.018), (0.026, -0.272, hz + 0.01)], 0.006, silver, H)
    hat((0, 0.06, hz + 0.235), green, [mat((0.09, 0.2, 0.16)), mat((0.13, 0.13, 0.3)), mat((0.8, 0.16, 0.14)), mat((0.93, 0.78, 0.35))], H, 0.47, 0.76, (0.22, 0.12), 0.255, seed=2)
    put_arms(pose, 1.42, 0.235, green, silver, skin, 0.075, mat((0.3, 0.17, 0.09), 0.4), (0.6, 1.0, 0.75), root, black)


def dumbledore(root, pose):
    skin = skin_mat((0.95, 0.76, 0.65))
    night, plum, white = cloth((0.24, 0.25, 0.58)), cloth((0.42, 0.24, 0.55)), mat((0.9, 0.91, 0.95), 0.5)
    shade = mat((0.74, 0.76, 0.84), 0.5)
    gold = metal(GOLD)
    boots(0.13, mat((0.36, 0.2, 0.32), 0.4), mat((0.12, 0.07, 0.07)), root)
    drape([(1.52, 0.12, 0.11), (1.32, 0.23, 0.18), (0.98, 0.215, 0.18), (0.6, 0.3, 0.27), (0.05, 0.45, 0.4)], plum, root, 0.075, 12, 4)
    prof = [(1.6, 0.13, 0.12), (1.5, 0.285, 0.19), (1.25, 0.3, 0.23), (0.9, 0.315, 0.265), (0.5, 0.41, 0.36), (0.1, 0.55, 0.47)]
    coat = drape(prof, night, root, 0.13, 10, 8, (0.3, 0.75), 0.035)
    hem_braid(coat, 145, 0.016, gold, root, True)
    # golden stars and moons on the cloth
    g = random.Random(6)
    me = coat.data
    spots = []
    for p in sorted(me.polygons, key=lambda q: g.random()):
        c, n = p.center, p.normal
        if 0.2 < c.z < 1.35 and all((c - q).length > 0.17 for q in spots):
            spots.append(c.copy())
            out = Vector((c.x, c.y, 0)).normalized()
            n = n if n.dot(out) > 0 else -n
            star(c + n * 0.014, n, g.choice((0.028, 0.038, 0.05)), gold, root, g.choice((4, 5)))
    # wide belt
    tube([(0, 0, z) for z in (0.93, 0.95, 1.03, 1.05)], [0.25, 0.268, 0.266, 0.245], cloth((0.5, 0.3, 0.2)), root, 48, 0.84, 1)
    F = Face(wide=0.235, long=0.31, jaw=0.15, chin=0.07, nose=(0.042, 0.1, 0.055), cheeks=0.076, iris=(0.3, 0.6, 0.9), brow=(0.024, -0.05), mouth="none", eye=0.068, apart=0.102, lid_top=40, lid_low=-34)
    hz = 1.98
    H = big_head(root, hz, pose)
    head(F, hz, skin, white, H, pose)
    # long hair
    blend([ball((0, 0.08, hz + 0.05), (0.25, 0.225, 0.26), white)], white, 0.015, 3, H)
    for i in range(26):
        a = math.pi * i / 25
        x, y = math.cos(a), math.sin(a)
        j = g.uniform(-0.03, 0.03)
        front = 1 - y
        lock([(x * 0.22, 0.02 + y * 0.2 - 0.07 * front, hz + 0.14), (x * 0.285, 0.04 + y * 0.23 - 0.06 * front, hz - 0.14), (x * 0.33 + j, 0.02 + y * 0.27 - 0.09 * front, hz - 0.45), (x * 0.29 + j * 2, y * 0.29 - 0.1 * front, hz - 0.78 + j * 2)], 0.056, shade if i % 4 == 1 else white, H)
    # the famous beard, tucked into the belt
    blend([ball((0, -0.17, hz - 0.2), (0.15, 0.09, 0.1), white), tube([(0, -0.19, hz - 0.2), (0, -0.265, hz - 0.45), (0, -0.29, hz - 0.72), (0, -0.28, hz - 0.95)], [0.165, 0.17, 0.12, 0.05], white, None, 24, 0.5, 1)], white, 0.015, 3, H)
    for i in range(15):
        x = (i - 7) / 7
        j = g.uniform(-0.025, 0.025)
        lock([(x * 0.175, -0.16 - 0.06 * (1 - x * x), hz - 0.13 + 0.05 * x * x), (x * 0.18 + j, -0.245 - 0.075 * (1 - x * x), hz - 0.38), (x * 0.12 - j, -0.29 - 0.075 * (1 - x * x), hz - 0.68), (x * 0.045 + j, -0.3 - 0.05 * (1 - x * x), hz - 0.96 + 0.1 * abs(x))], 0.036, shade if i % 3 == 1 else white, H)
    for s in (-1, 1):
        lock([(0.0, -0.295, hz - 0.115), (s * 0.075, -0.3, hz - 0.13), (s * 0.15, -0.265, hz - 0.2), (s * 0.19, -0.26, hz - 0.33)], 0.032, white, H)
    # half-moon glasses
    for s in (-1, 1):
        x, z = s * 0.102, hz - 0.002
        arc = [(x + 0.066 * math.cos(a), -0.272, z + 0.058 * math.sin(a)) for a in [math.pi + math.pi * i / 14 for i in range(15)]]
        braid(arc + arc[:1], 0.0068, gold, H)
        braid([(s * 0.168, -0.272, z), (s * 0.24, -0.02, z + 0.03)], 0.006, gold, H)
    braid([(-0.036, -0.272, hz), (0, -0.295, hz + 0.008), (0.036, -0.272, hz)], 0.006, gold, H)
    top = hat((0, 0.06, hz + 0.23), night, [gold], H, 0.42, 0.72, (-0.3, 0.16), 0.268, crumple=1.5, seed=5, tip=gold)
    for a, z, k in ((-1.9, 0.26, 0.04), (-1.15, 0.38, 0.03), (-1.65, 0.5, 0.026), (-0.7, 0.24, 0.034), (-2.5, 0.36, 0.03)):
        r = 0.268 * (1 - z / 0.72) ** 0.92 * 1.06 + 0.02
        star((math.cos(a) * r, math.sin(a) * r * 0.95, z), (math.cos(a), math.sin(a), 0.35), k, gold, top)
    put_arms(pose, 1.45, 0.25, night, gold, skin, 0.13, mat((0.5, 0.36, 0.22), 0.4), (1.0, 0.85, 0.5), root, plum)


def player(root, pose):
    skin = skin_mat((0.95, 0.73, 0.59))
    violet, plum, shirt = cloth((0.36, 0.28, 0.74), 0.6), cloth((0.24, 0.17, 0.46)), cloth((0.85, 0.82, 0.76))
    lining, leather, brown = cloth((0.72, 0.25, 0.3)), mat((0.42, 0.25, 0.14), 0.5), mat((0.34, 0.18, 0.09), 0.5)
    light_brown = mat((0.46, 0.26, 0.13), 0.5)
    gold = metal(GOLD)
    boots(0.13, leather, mat((0.13, 0.08, 0.05)), root)
    for s in (-1, 1):
        tube([(s * 0.12, -0.05, 0.25), (s * 0.12, -0.02, 0.85)], [0.095, 0.12], plum, root, 20, 1, 1)
    drape([(1.5, 0.12, 0.11), (1.36, 0.24, 0.17), (1.05, 0.21, 0.165), (0.78, 0.26, 0.21)], plum, root, 0.02, 9, 2, rows=16)
    tube([(0, 0, z) for z in (0.92, 0.935, 0.99, 1.005)], [0.215, 0.235, 0.235, 0.215], leather, root, 40, 0.83, 1)
    # travelling cloak, blown a little to one side
    prof = [(1.56, 0.15, 0.135), (1.47, 0.29, 0.2), (1.2, 0.32, 0.26), (0.8, 0.39, 0.35), (0.42, 0.48, 0.43), (0.12, 0.58, 0.51)]
    cape = drape(prof, violet, root, 0.17, 9, 11, (1.0, 1.9), 0.04, shift=(0.03, 0.04))
    hem_braid(cape, 145, 0.017, gold, root, True)
    # golden border pattern: small diamonds above the hem
    v = cape.data.vertices
    for s in range(6, 140, 8):
        a, b = v[23 * 145 + s].co, v[22 * 145 + s].co
        c = a.lerp(b, 0.4)
        out = Vector((c.x, c.y, 0.12)).normalized()
        star(c + out * 0.02, out, 0.032, gold, root, 4)
    # hood on the back and a clasp
    hood = [ball((s * 0.13, 0.17, 1.5), (0.13, 0.1, 0.075), violet) for s in (-1, 1)] + [ball((0, 0.235, 1.46), (0.17, 0.1, 0.09), violet), ball((0, 0.255, 1.35), (0.125, 0.075, 0.12), violet), ball((0, 0.265, 1.24), (0.06, 0.05, 0.1), violet)]
    blend(hood, violet, 0.012, 14, root)
    tube([(0, 0.32, 1.17), (0, 0.33, 1.08)], [0.012, 0.028], gold, root, 12, 1, 1)
    ball((0, -0.2, 1.5), (0.045, 0.025, 0.045), gold, root)
    F = Face(wide=0.245, long=0.285, jaw=0.165, chin=0.08, nose=(0.036, 0.055, 0.03), iris=(0.45, 0.28, 0.14), brow=(0.02, 0.03), mouth="smile", eye=0.066, apart=0.108, lid_top=44)
    hz = 1.92
    H = big_head(root, hz, pose)
    head(F, hz, skin, brown, H, pose)
    # messy hair
    g = random.Random(3)
    blend([ball((0, 0.07, hz + 0.05), (0.262, 0.235, 0.265), brown)], brown, 0.015, 3, H)
    for i in range(34):
        a = math.radians(-20 + 220 * (i % 17) / 16)
        x, y = math.cos(a), math.sin(a)
        low = 0.0 if i < 17 else 0.1
        j, q = g.uniform(-0.05, 0.05), g.uniform(-0.04, 0.05)
        lock([(x * 0.21, 0.04 + y * 0.18, hz + 0.16 - low), (x * 0.285, 0.05 + y * 0.245, hz + 0.02 - low), (x * 0.29 + j, 0.05 + y * 0.27, hz - 0.11 - low), (x * 0.3 + j * 1.8, 0.05 + y * 0.31, hz - 0.19 - low + q)], 0.05, light_brown if g.random() < 0.35 else brown, H)
    hat((0, 0.045, hz + 0.19), violet, [gold], H, 0.47, 0.8, (0.3, 0.16), 0.275, crumple=1.2, seed=4, tip=gold)
    put_arms(pose, 1.41, 0.24, violet, gold, skin, 0.06, brown, (0.8, 0.68, 1.0), root, shirt)


FIGURES = {"mirra": mcgonagall, "oswin": dumbledore, "player": player}


def shoot(out, name, pose, samples=48):
    s = reset(720, 900, samples)
    s.render.film_transparent = True
    world((0.3, 0.31, 0.45), 0.7)
    root = bpy.data.objects.new("root", None)
    bpy.context.scene.collection.objects.link(root)
    if name in FIGURES:
        FIGURES[name](root, pose)
    else:
        from looks import LOOKS, dressed
        dressed(root, pose, LOOKS[name])
    lean = {"hurt": -0.17, "cast": 0.07, "ready": -0.05, "lose": 0.06, "win": -0.03}.get(pose, 0)
    if name == "player":
        root.rotation_euler = (0, 0, math.pi)     # seen from behind, wand on the right of the picture
        lean = -lean
    root.rotation_euler[0] = lean
    light("AREA", (-2.8, -4.2, 4.6), (0, 0, 1.3), 330, (1.0, 0.83, 0.62), 2.2)    # candles
    light("AREA", (3.0, 2.8, 3.6), (0, 0, 1.5), 420, (0.5, 0.65, 1.0), 1.5)       # moon through the windows
    light("AREA", (-3.2, 2.4, 2.6), (0, 0, 1.3), 190, (1.0, 0.62, 0.35), 1.5)
    light("AREA", (3.4, -4, 2.2), (0, 0, 1.2), 90, (0.75, 0.78, 1.0), 3)
    camera((0, -9, 5.2), (0, 0, 1.42), ortho=3.7)
    render(os.path.join(out, "%s_%s.png" % (name, pose)))


if __name__ == "__main__":
    from looks import LOOKS
    folder = os.path.abspath(sys.argv[1])
    want = sys.argv[2].split(",") if len(sys.argv) > 2 and sys.argv[2] != "all" else list(FIGURES) + list(LOOKS)
    for n in want:
        for p in (sys.argv[3].split(",") if len(sys.argv) > 3 and sys.argv[3] != "all" else POSES):
            if n != "player" or p != "blink":
                shoot(folder, n, p, int(sys.argv[4]) if len(sys.argv) > 4 else 48)
