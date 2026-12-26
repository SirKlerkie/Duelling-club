"""Small modelling kit for the storybook style: everything is a tube of rings or a ball."""
import bpy, math
from mathutils import Vector


def reset(width, height, samples=40):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = samples
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 4
    s.render.resolution_x, s.render.resolution_y = width, height
    s.view_settings.view_transform = "Standard"
    s.render.image_settings.file_format = "PNG"
    w = bpy.data.worlds.new("w")
    s.world = w
    w.use_nodes = True
    return s


def world(color, strength):
    bg = bpy.context.scene.world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (*color, 1)
    bg.inputs[1].default_value = strength


_mats = {}


def mat(color, rough=0.65, glow=0.0, metal=0.0):
    key = (tuple(color), rough, glow, metal)
    m = _mats.get(key)
    try:
        if m and m.name:
            return m
    except ReferenceError:
        pass
    m = bpy.data.materials.new("m")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    lin = [c ** 2.2 for c in color]
    b.inputs["Base Color"].default_value = (*lin, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if glow:
        b.inputs["Emission Color"].default_value = (*lin, 1)
        b.inputs["Emission Strength"].default_value = glow
    _mats[key] = m
    return m


def mesh(name, verts, faces, material, smooth=True, parent=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.materials.append(material)
    for p in me.polygons:
        p.use_smooth = smooth
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    o.parent = parent
    return o


def tube(points, radii, material, parent=None, sides=28, flat=1.0, sub=2, folds=0.0, name="tube"):
    """Rings along a path. flat squashes the rings in depth, folds makes cloth waves."""
    pts = [Vector(p) for p in points]
    verts, faces = [], []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        side = Vector((1, 0, 0)) if abs(d.x) < 0.9 else Vector((0, 1, 0))
        u = (side - d * side.dot(d)).normalized()
        v = d.cross(u)
        k = 1 - i / max(1, len(pts) - 1)
        for s in range(sides):
            a = math.tau * s / sides
            r = radii[i] * (1 + folds * k * math.cos(a * 7))
            verts.append(p + u * math.cos(a) * r + v * math.sin(a) * r * flat)
    n = len(pts)
    for i in range(n - 1):
        for s in range(sides):
            t = (s + 1) % sides
            faces.append((i * sides + s, i * sides + t, (i + 1) * sides + t, (i + 1) * sides + s))
    faces.append(tuple(reversed(range(sides))))
    faces.append(tuple(range((n - 1) * sides, n * sides)))
    o = mesh(name, verts, faces, material, True, parent)
    if sub:
        m = o.modifiers.new("s", "SUBSURF")
        m.levels = m.render_levels = sub
    return o


def ball(pos, size, material, parent=None, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=20, location=pos, rotation=rot)
    o = bpy.context.object
    o.scale = size if hasattr(size, "__len__") else (size,) * 3
    o.data.materials.append(material)
    bpy.ops.object.shade_smooth()
    o.parent = parent
    return o


def box(pos, size, material, rot=(0, 0, 0), bevel=0.04, parent=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos, rotation=rot)
    o = bpy.context.object
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(material)
    if bevel:
        m = o.modifiers.new("b", "BEVEL")
        m.width, m.segments = bevel, 3
    o.parent = parent
    return o


def light(kind, pos, target, energy, color, size=2.0):
    d = bpy.data.lights.new("l", kind)
    d.energy, d.color = energy, color
    if kind == "AREA":
        d.size = size
    elif kind == "POINT":
        d.shadow_soft_size = size
    o = bpy.data.objects.new("l", d)
    o.location = pos
    o.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)
    return o


def camera(pos, target, lens=50, ortho=None):
    c = bpy.data.cameras.new("c")
    c.lens = lens
    if ortho:
        c.type, c.ortho_scale = "ORTHO", ortho
    o = bpy.data.objects.new("c", c)
    o.location = pos
    o.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)
    bpy.context.scene.camera = o
    return o


def render(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
