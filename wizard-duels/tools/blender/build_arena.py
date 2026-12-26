"""Renders the duel hall (art/sprites/arena.png) and prints where the lanes are in the picture.
python tools/blender/build_arena.py <out dir> [samples]"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from kit import *
from bpy_extras.object_utils import world_to_camera_view

W, H = 960, 1680
LANES = (-1.75, 0.0, 1.75)
PLAYER_Y, FOE_Y = -3.6, 4.6


def ring(x, y, r, material, thick=0.035):
    bpy.ops.mesh.primitive_torus_add(location=(x, y, 0.03), major_radius=r, minor_radius=thick, major_segments=64)
    bpy.context.object.data.materials.append(material)


def arch(x, y, half, bottom, spring, material, depth=0.12):
    """A pointed gothic window: straight sides, then two arcs that meet in a tip."""
    side = []
    for i in range(17):
        a = math.radians(60 * i / 16)
        side.append((-half + 2 * half * math.cos(a), spring + 2 * half * math.sin(a)))
    outline = [(half, bottom)] + side + [(-px, pz) for px, pz in reversed(side[:-1])] + [(-half, bottom)]
    n = len(outline)
    verts = [(x + px, y - depth / 2, pz) for px, pz in outline] + [(x + px, y + depth / 2, pz) for px, pz in outline]
    faces = [tuple(range(n)), tuple(reversed(range(n, 2 * n)))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    mesh = bpy.data.meshes.new("arch")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(material)
    bpy.context.collection.objects.link(bpy.data.objects.new("arch", mesh))


def main(out, samples):
    random.seed(4)
    s = reset(W, H, samples)
    world((0.09, 0.1, 0.2), 0.8)
    stones = [mat(c, 0.8) for c in ((0.3, 0.27, 0.27), (0.26, 0.24, 0.25), (0.34, 0.3, 0.28))]
    wall, trim = mat((0.24, 0.21, 0.22), 0.85), mat((0.4, 0.33, 0.27), 0.75)
    gold = mat((0.95, 0.72, 0.28), 0.35, 0, 0.6)
    # floor tiles
    for ix in range(-6, 7):
        for iy in range(-12, 11):
            box((ix * 1.15, iy * 1.15, -0.15 + random.uniform(-0.012, 0.012)), (1.11, 1.11, 0.3), random.choice(stones), bevel=0.035)
    # three carpets with a magic circle at both ends
    carpet = mat((0.3, 0.05, 0.08), 0.95)
    for x in LANES:
        box((x, 0.5, 0.012), (1.3, 11.4, 0.03), carpet, bevel=0.01)
        for side in (-1, 1):
            box((x + side * 0.6, 0.5, 0.02), (0.05, 11.4, 0.03), gold, bevel=0.005)
        ring(x, PLAYER_Y, 0.56, mat((0.55, 0.6, 1.0), 0.4, 1.3))
        ring(x, PLAYER_Y, 0.43, mat((0.55, 0.6, 1.0), 0.4, 0.8), 0.015)
        ring(x, FOE_Y, 0.56, mat((1.0, 0.5, 0.55), 0.4, 1.3))
        ring(x, FOE_Y, 0.43, mat((1.0, 0.5, 0.55), 0.4, 0.8), 0.015)
    # back wall with three moonlit windows
    back = 9.2
    box((0, back + 0.4, 4), (16, 0.8, 9), wall, bevel=0)
    box((0, back - 0.1, 0.25), (16, 0.35, 0.5), trim)
    # leaded glass: small panes in a few night colours
    glass = [mat(c, 0.4, 1.1) for c in ((0.2, 0.36, 0.75), (0.26, 0.45, 0.8), (0.16, 0.3, 0.62), (0.3, 0.42, 0.62))]
    amber = mat((1.0, 0.62, 0.22), 0.4, 1.3)
    for x, half, spring in ((-2.9, 0.72, 2.5), (0, 0.86, 2.9), (2.9, 0.72, 2.5)):
        arch(x, back - 0.1, half + 0.2, 0.75, spring, trim)
        arch(x, back - 0.2, half, 0.95, spring, glass[0])
        step = half * 2 / 4
        for i in range(4):
            for k in range(5):
                if (i * 7 + k * 5 + int(x * 3)) % 3:
                    box((x - half + step * (i + 0.5), back - 0.27, 0.95 + (spring - 0.95) * (k + 0.5) / 5), (step - 0.05, 0.02, (spring - 0.95) / 5 - 0.05), glass[(i + 2 * k) % 4], bevel=0)
        for i in range(1, 4):
            box((x - half + step * i, back - 0.3, (0.95 + spring) / 2 + 0.15), (0.07 if i == 2 else 0.035, 0.06, spring - 0.65), trim, bevel=0.01)
        for k in range(1, 6):
            box((x, back - 0.3, 0.95 + (spring - 0.95) * k / 5), (half * 2, 0.06, 0.035), trim, bevel=0)
        ball((x, back - 0.28, spring + half * 0.62), (half * 0.4, 0.03, half * 0.4), amber)
        ball((x, back - 0.3, spring + half * 0.62), (half * 0.2, 0.04, half * 0.2), glass[1])
    # pillars with floating candles and banners
    for side in (-1, 1):
        for i, y in enumerate((-5.4, -0.6, 4.2, 8.4)):
            x = side * 4.35
            box((x, y, 0.3), (1.15, 1.15, 0.6), trim, bevel=0.08)
            tube([(x, y, z) for z in (0.5, 0.8, 1.2, 6.5)], [0.52, 0.42, 0.38, 0.38], wall, None, 24, 1, 1)
            if y > -5:
                bx = x - side * 0.44
                box((bx, y, 2.5), (0.05, 0.62, 1.7), mat((0.4, 0.07, 0.1) if i % 2 else (0.07, 0.16, 0.34), 0.9), bevel=0.01)
                ball((bx - side * 0.03, y, 2.6), (0.03, 0.16, 0.16), gold)
    for i in range(26):
        x = random.choice((-1, 1)) * random.uniform(2.7, 3.7)
        y, z = random.uniform(-3, 8), random.uniform(1.9, 3.7)
        tube([(x, y, z), (x, y, z + 0.32)], [0.055, 0.055], mat((0.97, 0.92, 0.8), 0.6), None, 14)
        ball((x, y, z + 0.42), (0.04, 0.04, 0.085), mat((1, 0.68, 0.25), 0.5, 2.5))
        if i % 4 == 0:
            light("POINT", (x, y, z + 0.5), (x, y, 0), 46, (1, 0.6, 0.28), 0.2)
    light("AREA", (0, 8.6, 6.8), (0, 0, 0), 700, (0.45, 0.6, 1.0), 4)
    light("AREA", (-3, -8, 9), (0, 1, 0), 760, (1.0, 0.82, 0.62), 5)
    cam = camera((0, -15.2, 11.6), (0, 1.0, 0.35), lens=54)
    bpy.context.view_layer.update()
    for label, y in (("player", PLAYER_Y), ("foe", FOE_Y)):
        for x in LANES:
            v = world_to_camera_view(s, cam, Vector((x, y, 0)))
            print("LANE", label, x, round(v.x * W), round((1 - v.y) * H))
        a = world_to_camera_view(s, cam, Vector((0, y, 0)))
        b = world_to_camera_view(s, cam, Vector((1, y, 0)))
        print("SCALE", label, "1 m =", round((b.x - a.x) * W, 1), "px")
    render(os.path.join(out, "arena.png"))


if __name__ == "__main__":
    main(os.path.abspath(sys.argv[1]), int(sys.argv[2]) if len(sys.argv) > 2 else 48)
