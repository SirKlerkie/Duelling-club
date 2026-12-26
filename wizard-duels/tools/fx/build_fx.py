"""Draws the pictures for the spell effects: one sheet of 4 x 4 cells (art/fx/effects.png), so the game
can draw a whole duel full of effects in a few steps. White with transparency; the game adds the colours.
python tools/fx/build_fx.py art/fx/effects.png     (needs numpy and pillow; the order is SpellFx.Cell)"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N = 256
rng = np.random.default_rng(7)
y, x = np.mgrid[0:N, 0:N]
x = (x + 0.5) / N * 2 - 1
y = (y + 0.5) / N * 2 - 1
r = np.hypot(x, y)
a = np.arctan2(y, x)


def smooth(e0, e1, v):
    t = np.clip((v - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def noise(scale, seed, octaves=4):
    g = np.random.default_rng(seed)
    out, power = np.zeros((N, N)), 1.0
    for o in range(octaves):
        n = scale * 2 ** o
        small = Image.fromarray((g.random((n + 1, n + 1)) * 255).astype(np.uint8))
        out += np.asarray(small.resize((N, N), Image.BICUBIC), float) / 255 * power
        power *= 0.5
    return (out - out.min()) / (out.max() - out.min())


def strokes(draw_it, blur=0.0, glow=0.0):
    """Lines drawn four times too large, so they come out smooth. draw_it gets a pen and a function for coordinates."""
    big = Image.new("L", (N * 4, N * 4))
    draw_it(ImageDraw.Draw(big), lambda px, py: ((px + 1) / 2 * N * 4, (py + 1) / 2 * N * 4))
    pic = big.resize((N, N), Image.LANCZOS)
    if blur:
        pic = pic.filter(ImageFilter.GaussianBlur(blur))
    v = np.asarray(pic, float) / 255
    if glow:
        v = v + 1.5 * np.asarray(pic.filter(ImageFilter.GaussianBlur(glow)), float) / 255
    return np.clip(v, 0, 1)


def bolt_line(seed):
    g = np.random.default_rng(seed)

    def path(px, py, qx, qy, wild, depth):
        if depth == 0:
            return [(px, py)]
        mx, my = (px + qx) / 2 + g.uniform(-wild, wild), (py + qy) / 2 + g.uniform(-wild, wild) * 0.3
        return path(px, py, mx, my, wild * 0.55, depth - 1) + path(mx, my, qx, qy, wild * 0.55, depth - 1)

    def draw_it(d, at):
        main = path(0, -0.93, 0, 0.93, 0.34, 5) + [(0, 0.93)]
        d.line([at(*p) for p in main], fill=255, width=22, joint="curve")
        for start in (9, 17, 24):
            px, py = main[start]
            side = g.choice((-1, 1))
            twig = path(px, py, np.clip(px + side * 0.5, -0.85, 0.85), py + 0.36, 0.12, 3)
            d.line([at(*p) for p in twig], fill=190, width=10, joint="curve")
    return strokes(draw_it, 0.6, 7)


def star(points, inner, outer=0.95):
    k = np.abs(np.cos(a * points / 2)) ** 14
    return np.clip(smooth(outer, 0, r / np.maximum(inner + k * (1 - inner), 1e-3)) ** 2 * 1.3, 0, 1)


def magic_circle():
    def draw_it(d, at):
        def ring(radius, width):
            d.ellipse([*at(-radius, -radius), *at(radius, radius)], outline=255, width=width)
        ring(0.94, 14)
        ring(0.86, 6)
        ring(0.6, 8)
        for start in (0, np.pi / 4):   # two squares make an eight-pointed star
            pts = [at(0.6 * np.cos(start + k * np.pi / 2), 0.6 * np.sin(start + k * np.pi / 2)) for k in range(5)]
            d.line(pts, fill=230, width=7, joint="curve")
        ring(0.25, 7)
        g = np.random.default_rng(12)
        for k in range(16):            # made-up letters between the rings
            t = k * np.pi / 8
            c, s = np.cos(t), np.sin(t)
            marks = [(g.uniform(0.65, 0.81), g.uniform(-0.07, 0.07)) for _ in range(4)]
            d.line([at(u * c - v * s, u * s + v * c) for u, v in marks], fill=255, width=9, joint="curve")
    return strokes(draw_it, 0, 5)


def flame():
    n = noise(5, 3)
    h = (1 - y) / 2                      # 0 at the bottom, 1 at the tip
    bend = (n - 0.5) * 0.7 * h
    width = 0.62 * np.sqrt(np.clip(h * 5, 0, 1)) * (1 - h) ** 0.75
    body = smooth(1.0, 0.15, np.abs(x + bend) / np.maximum(width, 1e-3))
    return np.clip(body * (0.55 + 0.75 * noise(8, 5)) * smooth(0, 0.1, h) * smooth(1, 0.85, h), 0, 1)


def shard():
    def draw_it(d, at):
        d.polygon([at(0, -0.93), at(0.27, 0.12), at(0, 0.93), at(-0.27, 0.12)], fill=120)
        d.polygon([at(0, -0.93), at(0.05, 0.2), at(0, 0.93), at(-0.27, 0.12)], fill=235)
        d.line([at(0, -0.93), at(0.27, 0.12), at(0, 0.93), at(-0.27, 0.12), at(0, -0.93)], fill=255, width=12, joint="curve")
    return strokes(draw_it, 0.5)


def frost():
    def draw_it(d, at):
        for k in range(6):
            t = k * np.pi / 3
            c, s = np.cos(t), np.sin(t)
            d.line([at(0, 0), at(0.9 * c, 0.9 * s)], fill=255, width=20)
            for u in (0.38, 0.62):
                for v in (-1, 1):
                    q = t + v * np.pi / 4
                    d.line([at(u * c, u * s), at(u * c + 0.24 * np.cos(q), u * s + 0.24 * np.sin(q))], fill=255, width=14)
    return strokes(draw_it, 0, 6)


def dome():
    hexes = strokes(lambda d, at: [d.line([at(cx + 0.13 * np.cos(k * np.pi / 3), cy + 0.13 * np.sin(k * np.pi / 3)) for k in range(7)], fill=255, width=7)
                                   for i in range(-6, 7) for j in range(-6, 7) for cx, cy in [(i * 0.195, (j + (i % 2) / 2) * 0.225)]])
    edge = smooth(0.35, 0.95, r)
    return np.clip(hexes * (0.12 + 0.5 * edge) + edge ** 2 * 0.55 + smooth(0.05, 0, np.abs(r - 0.93)) * 0.9, 0, 1) * smooth(0.985, 0.95, r)


def swirl():
    arm = np.cos(2 * a - 9 * np.sqrt(r) ** 1.0 * 1.5)
    return np.clip(smooth(0.1, 1, arm) * smooth(0.98, 0.45, r) * smooth(0.02, 0.2, r) * (0.6 + 0.6 * noise(6, 9)) + 0.6 * smooth(0.25, 0, r), 0, 1)


crescent_r = np.hypot(x, y - 0.42)
soft = np.clip(1 - r, 0, 1)
cells = [
    soft ** 2.2,                                                                         # GLOW
    np.clip(soft ** 1.1 * 1.9 - 0.45, 0, 1) ** 1.2,                                      # CORE
    smooth(0.17, 0, np.abs(r - 0.78)) ** 2 + 0.25 * smooth(0.3, 0.78, r) * (r < 0.78),   # RING
    flame(),                                                                             # FLAME
    np.clip(smooth(1, 0.15, r + (noise(4, 21) - 0.5) * 0.9) * (0.35 + 0.75 * noise(6, 22)), 0, 1) * smooth(0.98, 0.7, r),  # MIST
    np.clip(star(4, 0.05) + 0.8 * soft ** 6, 0, 1),                                      # STAR
    np.clip(smooth(1, 0, np.abs(x) / (0.05 + 0.3 * (1 - y) / 2)) * ((1 - y) / 2) ** 1.6 * smooth(-1, -0.86, y), 0, 1),     # STREAK, head at the top
    shard(),                                                                             # SHARD
    frost(),                                                                             # FROST
    magic_circle(),                                                                      # CIRCLE
    bolt_line(4),                                                                        # LIGHTNING
    bolt_line(11),                                                                       # LIGHTNING2
    np.clip(soft * 3 - 1.2, 0, 1) + 0.4 * soft ** 3,                                     # EMBER
    np.clip(smooth(0.98, 0.9, r + 0.02) * smooth(0.8, 1.32, crescent_r) * 1.2 * smooth(0.3, -0.5, y), 0, 1),               # CRESCENT, points up
    dome(),                                                                              # DOME
    swirl(),                                                                             # SWIRL
]
sheet = np.zeros((N * 4, N * 4, 4), np.uint8)
sheet[..., :3] = 255
rim = smooth(1.0, 0.97, np.maximum(np.abs(x), np.abs(y)))   # nothing may leak into the next cell
for i, cell in enumerate(cells):
    sheet[i // 4 * N:(i // 4 + 1) * N, i % 4 * N:(i % 4 + 1) * N, 3] = np.clip(cell * rim, 0, 1) * 255
Image.fromarray(sheet).save(sys.argv[1])
