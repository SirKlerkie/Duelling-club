"""Who the wizards of Wizard Duels are: one description each, dressed by dressed(). See figures.py for how to run it.
All looks are our own; nobody is modelled after an actor. Members of the site get member1 to member10."""
from figures import *

BROWN, BLACK, GREY, WHITE, RED, BLOND = (0.36, 0.2, 0.1), (0.1, 0.09, 0.12), (0.62, 0.62, 0.66), (0.9, 0.91, 0.95), (0.72, 0.27, 0.1), (0.93, 0.72, 0.34)
PALE, FAIR, TAN, DEEP = (0.96, 0.79, 0.69), (0.95, 0.73, 0.59), (0.78, 0.53, 0.36), (0.45, 0.28, 0.19)

LOOKS = {
    # --- the ladder ---
    # Neville, Herbology: kind round face, garden colours, a sprig on the hat
    "pip": dict(skin=FAIR, hair=BROWN, style="short", main=(0.5, 0.36, 0.2), under=(0.42, 0.5, 0.24), trim=(0.75, 0.62, 0.3), cut="coat", cuff=0.05, stout=1.08,
                face=dict(wide=0.262, long=0.27, jaw=0.185, chin=0.085, cheeks=0.098, iris=(0.45, 0.3, 0.15), brow=(0.019, -0.09), mouth="smile", nose=(0.044, 0.055, 0.025), eye=0.068),
                scarf=((0.72, 0.42, 0.16), (0.5, 0.58, 0.26)), hat=dict(brim=0.46, tall=0.58, lean=(-0.3, 0.12), crumple=1.9, seed=3), band=(0.42, 0.5, 0.24), deco="sprig", magic=(0.6, 1.0, 0.5)),
    # Hooch, flying lessons: short spiky grey hair, yellow eyes, goggles, no hat
    "dash": dict(skin=FAIR, hair=(0.72, 0.73, 0.77), style="spiky", main=(0.17, 0.18, 0.22), under=(0.86, 0.84, 0.8), trim=(0.9, 0.74, 0.25), cut="coat", cuff=0.02, collar="high",
                 face=dict(wide=0.232, long=0.285, jaw=0.155, chin=0.07, cheeks=0.075, iris=(0.98, 0.72, 0.12), brow=(0.0155, 0.08), mouth="smile", nose=(0.033, 0.07, 0.02), eye=0.067, lashes=True, lips=((0.68, 0.32, 0.3), 0.05)),
                 goggles=True, belt=(0.42, 0.25, 0.14), whistle=True, magic=(1.0, 0.9, 0.4)),
    # Sinistra, Astronomy: midnight robes full of silver stars, long black braid
    "morwen": dict(skin=DEEP, hair=BLACK, style="braid", main=(0.1, 0.2, 0.42), under=(0.32, 0.36, 0.62), trim=SILVER, cut="coat", cuff=0.12, stars=SILVER,
                   face=dict(wide=0.235, long=0.285, jaw=0.15, chin=0.066, cheeks=0.082, iris=(0.5, 0.36, 0.2), brow=(0.0145, 0.0), mouth="calm", nose=(0.038, 0.05, 0.02), eye=0.07, lashes=True, lips=((0.6, 0.18, 0.24), 0.05)),
                   hat=dict(brim=0.46, tall=0.84, lean=(0.1, 0.1), crumple=0.5, seed=7), band=SILVER, deco="moon", magic=(0.7, 0.85, 1.0)),
    # Lockhart: golden waves, forget-me-not blue, a smile that fills the hall
    "fenn": dict(skin=FAIR, hair=BLOND, style="waves", main=(0.38, 0.6, 0.9), under=(0.95, 0.9, 0.8), trim=GOLD, cut="coat", cuff=0.09, diamonds=True, ruffle=True, cape=(0.62, 0.5, 0.86),
                 face=dict(wide=0.24, long=0.285, jaw=0.17, chin=0.08, cheeks=0.082, iris=(0.2, 0.55, 0.95), brow=(0.0175, -0.02), mouth="grin", nose=(0.036, 0.06, 0.02), eye=0.07, lips=((0.72, 0.34, 0.32), 0.07)),
                 magic=(1.0, 0.7, 0.9)),
    # Matilda Weasley: red hair pinned up, wine-red velvet, hat with a feather
    "sylla": dict(skin=PALE, hair=RED, style="bun", main=(0.5, 0.13, 0.2), under=(0.24, 0.2, 0.22), trim=GOLD, cut="robe", cuff=0.045, cape=(0.36, 0.09, 0.15), buttons=True, belt=(0.24, 0.12, 0.1),
                  face=dict(wide=0.238, long=0.285, jaw=0.155, chin=0.07, cheeks=0.085, iris=(0.35, 0.55, 0.35), brow=(0.0145, 0.02), mouth="smile", nose=(0.034, 0.055, 0.015), eye=0.069, lashes=True, lips=((0.74, 0.26, 0.26), 0.05)),
                  hat=dict(brim=0.5, tall=0.55, lean=(0.3, 0.1), crumple=0.9, seed=2, wavy=0.03), band=GOLD, deco="feather", magic=(1.0, 0.75, 0.5)),
    # Gryffindor: a mane and beard like a lion, crimson and gold, a circlet
    "ember": dict(skin=FAIR, hair=(0.78, 0.38, 0.12), style="mane", beard="full", main=(0.66, 0.1, 0.1), under=(0.85, 0.6, 0.22), trim=GOLD, cut="coat", cuff=0.09, fur=(0.72, 0.5, 0.28), belt=(0.36, 0.2, 0.1), stout=1.16, diamonds=True,
                  face=dict(wide=0.252, long=0.29, jaw=0.19, chin=0.09, cheeks=0.086, iris=(0.4, 0.6, 0.25), brow=(0.027, 0.08), mouth="none", nose=(0.046, 0.075, 0.03), eye=0.064),
                  circlet=True, magic=(1.0, 0.6, 0.25)),
    # Voldemort: bone white, red eyes, no nose, smoke-black robes
    "dark": dict(skin=(0.74, 0.77, 0.75), hair=None, style="bald", main=(0.09, 0.1, 0.11), under=(0.05, 0.13, 0.1), trim=(0.2, 0.42, 0.33), cut="coat", cuff=0.17, collar="high", hem=0.07, wood=(0.86, 0.82, 0.7),
                 face=dict(wide=0.226, long=0.3, jaw=0.14, chin=0.062, cheeks=0.07, iris=(0.95, 0.08, 0.06), brow=(0.012, 0.16), mouth="stern", nose=None, eye=0.064, lid_top=26, lid_tilt=0.25, lips=((0.55, 0.42, 0.44), 0.06)),
                 magic=(0.35, 1.0, 0.45)),
    # Thorne, the champion when the game uses our own names
    "thorne": dict(skin=PALE, hair=BLACK, streak=WHITE, style="long", beard="goatee", main=(0.2, 0.1, 0.26), under=(0.5, 0.1, 0.16), trim=(0.75, 0.2, 0.25), cut="coat", cuff=0.13, collar="high", stars=(0.75, 0.2, 0.25),
                   face=dict(wide=0.232, long=0.3, jaw=0.15, chin=0.066, cheeks=0.074, iris=(0.7, 0.25, 0.6), brow=(0.02, 0.13), mouth="stern", nose=(0.036, 0.09, 0.05), eye=0.06, lid_top=32),
                   hat=dict(brim=0.5, tall=0.86, lean=(0.3, 0.12), crumple=1.4, seed=9), band=(0.75, 0.2, 0.25), magic=(1.0, 0.35, 0.45)),
    # --- members of the site ---
    "member1": dict(skin=TAN, hair=BLACK, style="curls", main=(0.12, 0.46, 0.5), under=(0.93, 0.78, 0.5), trim=GOLD, cut="coat", cuff=0.08, scarf=((0.93, 0.6, 0.2), (0.12, 0.35, 0.4)),
                    face=dict(iris=(0.35, 0.22, 0.12), lashes=True, mouth="smile", eye=0.071, brow=(0.0155, 0.0), jaw=0.155, chin=0.07, nose=(0.038, 0.045, 0.01), lips=((0.72, 0.28, 0.28), 0.052)),
                    hat=dict(brim=0.45, tall=0.7, lean=(-0.25, 0.1), seed=6), band=GOLD, magic=(0.5, 1.0, 0.95)),
    "member2": dict(skin=FAIR, hair=RED, style="short", beard="full", main=(0.24, 0.42, 0.2), under=(0.5, 0.33, 0.18), trim=(0.8, 0.62, 0.3), cut="robe", cuff=0.05, belt=(0.4, 0.24, 0.13), stout=1.12, cape=(0.17, 0.3, 0.15),
                    face=dict(wide=0.25, jaw=0.185, iris=(0.3, 0.5, 0.75), brow=(0.024, 0.0), mouth="none", nose=(0.05, 0.065, 0.02)),
                    hat=dict(brim=0.46, tall=0.6, lean=(0.28, 0.1), crumple=1.7, seed=4), band=(0.5, 0.33, 0.18), deco="feather", magic=(0.7, 1.0, 0.5)),
    "member3": dict(skin=PALE, hair=(0.95, 0.86, 0.66), style="long", main=(0.72, 0.42, 0.6), under=(0.95, 0.88, 0.9), trim=SILVER, cut="robe", cuff=0.13, belt=(0.55, 0.28, 0.45), stars=SILVER,
                    face=dict(iris=(0.45, 0.65, 0.9), lashes=True, mouth="calm", eye=0.074, brow=(0.0125, -0.03), jaw=0.15, chin=0.065, lips=((0.82, 0.38, 0.44), 0.045), nose=(0.032, 0.045, 0.01)),
                    hat=dict(brim=0.48, tall=0.85, lean=(0.15, 0.1), crumple=0.7, seed=5), band=SILVER, deco="flowers", magic=(1.0, 0.75, 0.95)),
    "member4": dict(skin=DEEP, hair=BLACK, style="crop", main=(0.8, 0.45, 0.12), under=(0.32, 0.16, 0.22), trim=GOLD, cut="coat", cuff=0.07, collar="high", belt=(0.3, 0.16, 0.1), glasses=GOLD,
                    face=dict(iris=(0.35, 0.2, 0.1), mouth="smile", brow=(0.021, 0.02), nose=(0.048, 0.055, 0.015), eye=0.067),
                    hat=dict(brim=0.4, tall=0.5, lean=(0.06, 0.03), wavy=0.01, stovepipe=True, seed=1), band=GOLD, magic=(1.0, 0.8, 0.35)),
    "member5": dict(skin=FAIR, hair=BROWN, style="braid", main=(0.45, 0.17, 0.2), under=(0.9, 0.82, 0.7), trim=GOLD, cut="robe", cuff=0.04, belt=(0.3, 0.18, 0.1), cape=(0.3, 0.22, 0.2), buttons=True, glasses=(0.5, 0.3, 0.16),
                    face=dict(iris=(0.5, 0.33, 0.15), lashes=True, mouth="smile", eye=0.073, brow=(0.016, 0.02), jaw=0.155, chin=0.07, lips=((0.72, 0.3, 0.3), 0.052), nose=(0.034, 0.05, 0.012)),
                    beret=(0.45, 0.17, 0.2), magic=(1.0, 0.65, 0.45)),
    "member6": dict(skin=PALE, hair=BLACK, style="waves", main=(0.16, 0.18, 0.3), under=(0.62, 0.65, 0.75), trim=SILVER, cut="coat", cuff=0.06, collar="high", fur=(0.45, 0.47, 0.54), buttons=True,
                    face=dict(wide=0.236, jaw=0.16, iris=(0.45, 0.65, 0.75), mouth="calm", brow=(0.021, 0.06), nose=(0.036, 0.07, 0.03), eye=0.062, lid_top=34),
                    magic=(0.6, 0.8, 1.0)),
    "member7": dict(skin=TAN, hair=(0.24, 0.13, 0.08), style="bob", main=(0.33, 0.5, 0.24), under=(0.95, 0.85, 0.55), trim=(0.92, 0.75, 0.3), cut="robe", cuff=0.08, belt=(0.5, 0.32, 0.16), diamonds=True,
                    face=dict(iris=(0.3, 0.45, 0.2), lashes=True, mouth="smile", eye=0.073, brow=(0.0155, -0.03), jaw=0.16, chin=0.07, lips=((0.75, 0.32, 0.3), 0.055), nose=(0.036, 0.045, 0.012)),
                    hat=dict(brim=0.5, tall=0.6, lean=(-0.28, 0.12), crumple=1.4, seed=8), band=(0.92, 0.75, 0.3), deco="flowers", magic=(0.85, 1.0, 0.5)),
    "member8": dict(skin=TAN, hair=GREY, style="short", beard="long", main=(0.45, 0.27, 0.18), under=(0.2, 0.36, 0.42), trim=(0.85, 0.6, 0.3), cut="coat", cuff=0.1, stars=(0.85, 0.6, 0.3), belt=(0.25, 0.14, 0.08),
                    face=dict(iris=(0.4, 0.28, 0.15), brow=(0.026, -0.04), mouth="none", nose=(0.046, 0.085, 0.04), eye=0.062),
                    hat=dict(brim=0.48, tall=0.72, lean=(0.32, 0.14), crumple=1.9, seed=12), band=(0.2, 0.36, 0.42), magic=(1.0, 0.7, 0.4)),
    "member9": dict(skin=DEEP, hair=(0.2, 0.12, 0.1), style="curls", main=(0.55, 0.32, 0.72), under=(0.98, 0.75, 0.35), trim=GOLD, cut="robe", cuff=0.12, belt=(0.93, 0.7, 0.3), stars=GOLD,
                    face=dict(iris=(0.4, 0.25, 0.12), lashes=True, mouth="smile", eye=0.073, brow=(0.016, 0.0), jaw=0.155, chin=0.068, lips=((0.65, 0.16, 0.3), 0.054), nose=(0.042, 0.045, 0.012)),
                    circlet=True, magic=(0.9, 0.6, 1.0)),
    "member10": dict(skin=PALE, hair=BLOND, style="short", main=(0.2, 0.36, 0.62), under=(0.9, 0.88, 0.84), trim=(0.85, 0.85, 0.9), cut="robe", cuff=0.04, belt=(0.4, 0.24, 0.13), scarf=((0.2, 0.36, 0.62), (0.9, 0.88, 0.84)),
                     face=dict(iris=(0.25, 0.55, 0.5), mouth="grin", brow=(0.018, 0.0), eye=0.069, nose=(0.038, 0.05, 0.012)),
                     hat=dict(brim=0.44, tall=0.75, lean=(-0.2, 0.1), crumple=1.2, seed=10), band=(0.85, 0.85, 0.9), magic=(0.55, 0.8, 1.0)),
}


def over_head(hz, az, polar, puff=0.0):
    """A point just above the skull: az 0 = above the nose, going round; polar 0 = the crown, in degrees."""
    a, p = math.radians(az), math.radians(polar)
    return (math.sin(a) * math.sin(p) * (0.268 + puff), 0.045 - math.cos(a) * math.sin(p) * (0.262 + puff), hz + 0.04 + math.cos(p) * (0.29 + puff))


def crown(hz, H, main, extra, g, ends, thick=0.05, count=22, puff=0.0, wave=0.0, part=25):
    """Hair combed from the parting over the whole head. ends(az) = how far down, in degrees."""
    for layer in range(2):
        for i in range(count):
            az = -180 + 360 * (i + layer * 0.5) / count + g.uniform(-4, 4)
            stop = ends(az) * (1 - 0.18 * layer) + g.uniform(-5, 5)
            pts = []
            for k in range(6):
                t = k / 5
                pts.append(over_head(hz, part * (1 - t) ** 2 * (1 if abs(az) < 120 else 0) + az * (0.55 + 0.45 * t) if abs(az) < 120 else az + wave * 60 * math.sin(t * 5 + i),
                                     6 + (stop - 6) * t, puff * math.sin(math.pi * min(1, t * 1.1)) + 0.012 * layer + wave * 0.1 * math.sin(t * 6 + i)))
            lock(pts, thick, extra if g.random() < 0.3 else main, H)


def hair(L, H, F, hz, main, extra, g, hatted):
    style = L["style"]
    if style == "bald":
        return
    if style != "spiky":
        blend([ball((0, 0.075, hz + 0.05), (0.254, 0.225, 0.268), main)], main, 0.015, 3, H)
    if style == "crop":
        for i in range(150):
            u, v = i / 150, i * 2.39996
            p = over_head(hz, math.degrees(v) % 360, 8 + 95 * math.sqrt(u), 0.0)
            if p[1] > -0.13 or p[2] > hz + 0.2:
                ball(p, 0.034, main, H)
        return
    down = {"short": 100, "waves": 105, "bun": 90, "braid": 95, "bob": 95, "long": 95, "mane": 95, "curls": 90, "spiky": 90}[style]
    if not hatted:
        crown(hz, H, main, extra, g, lambda az: 52 if abs(az) < 45 else (down if abs(az) > 80 else 52 + (abs(az) - 45) / 35 * (down - 52)), 0.055,
              puff={"waves": 0.05, "mane": 0.05}.get(style, 0.01), wave={"waves": 0.22, "mane": 0.15}.get(style, 0.0))
    if style == "spiky":
        blend([ball((0, 0.065, hz + 0.06), (0.252, 0.232, 0.268), main)], main, 0.015, 3, H)
        for i in range(110):
            az, pol = math.degrees(i * 2.39996) % 360, 12 + 100 * math.sqrt(i / 110)
            if (az < 62 or az > 298) and pol > 56:
                continue
            j = g.uniform(-9, 9)
            lock([over_head(hz, az, pol, -0.05), over_head(hz, az + j, pol + 10, 0.02), over_head(hz, az + j * 2, pol + 17, g.uniform(0.055, 0.105))], 0.05, extra if g.random() < 0.3 else main, H)
    elif style in ("short", "waves"):
        for i in range(34):
            az = 72 + 216 * (i % 17) / 16
            low = 10 if i < 17 else 26
            j, q = g.uniform(-9, 9), g.uniform(-4, 8)
            curl = 0.055 if style == "waves" else 0.018
            lock([over_head(hz, az, 62 + low, -0.02), over_head(hz, az, 82 + low, 0.012), over_head(hz, az + j, 100 + low, curl * 0.4), over_head(hz, az + j * 1.6, 112 + low + q, curl + 0.012)], 0.05, extra if g.random() < 0.35 else main, H)
        if hatted:
            for i in range(7):
                az = -48 + 16 * i
                lock([over_head(hz, az * 0.6, 30, 0.0), over_head(hz, az * 0.8 + 8, 48, 0.022), over_head(hz, az + 16, 66 - 5 * (i % 2), 0.012)], 0.042, extra if i % 3 == 1 else main, H)
    elif style in ("long", "mane", "bob"):
        n = 26
        for i in range(n):
            az = 70 + 220 * i / (n - 1)
            x, y = math.sin(math.radians(az)), -math.cos(math.radians(az))
            j = g.uniform(-0.03, 0.03)
            w = {"long": 0.02, "mane": 0.06, "bob": 0.0}[style]
            end = {"long": 0.8, "mane": 0.6, "bob": 0.33}[style]
            out = {"long": 0.31, "mane": 0.4, "bob": 0.3}[style]
            pts = [(x * 0.235, 0.045 + y * 0.2, hz + 0.16)]
            for k in range(1, 6):
                t = k / 5
                r = 0.285 + (out - 0.285) * math.sin(t * 2.2) + w * math.sin(t * 9 + i * 1.7)
                if style == "bob" and k == 5:
                    r = 0.225
                pts.append((x * r + j * t, 0.045 + y * r * 0.95, hz + 0.16 - (end + 0.12) * t + (j if k == 5 else 0)))
            lock(pts, 0.062 if style == "mane" else 0.054, extra if i % 4 == 1 else main, H)
        if hatted or style == "mane":
            for s in (-1, 1):
                for i in range(3):
                    lock([over_head(hz, s * (6 + 8 * i), 34, 0.0), over_head(hz, s * (34 + 9 * i), 54, 0.018), over_head(hz, s * (62 + 8 * i), 78, 0.018), over_head(hz, s * (80 + 5 * i), 98, 0.012)], 0.042, extra if i == 1 else main, H)
    elif style == "curls":
        for i in range(120):
            az, pol = math.degrees(i * 2.39996) % 360, 10 + 122 * math.sqrt(i / 120)
            front = az < 66 or az > 294
            if (front and pol > 58) or (hatted and pol < 66):
                continue
            c = Vector(over_head(hz, az, pol, 0.035 + 0.02 * (i % 3)))
            size, ph = g.uniform(0.045, 0.06), g.uniform(0, 6)
            out = Vector(over_head(hz, az, pol, 0.2)) - c
            q = out.to_track_quat("Z", "Y")
            tube([c + q @ Vector((math.cos(ph + k * 0.9) * size * (1 - k * 0.09), math.sin(ph + k * 0.9) * size * (1 - k * 0.09), k * 0.009)) for k in range(9)],
                 [0.012] + [0.027 - 0.0012 * k for k in range(7)] + [0.008], extra if i % 4 == 0 else main, H, 8, 1, 1)
    else:                      # combed back: a bun or a braid
        for i in range(15):
            a = math.radians(-105 + i * 15)
            x, up = math.sin(a), math.cos(a)
            lock([(x * 0.13, -0.225, hz + 0.19 + up * 0.03), (x * 0.262, -0.12 + 0.03 * abs(x), hz + 0.06 + up * 0.16), (x * 0.275, 0.05, hz + up * 0.225), (x * 0.18, 0.24, hz + 0.02 + up * 0.12), (0, 0.3, hz)], 0.047, extra if i % 4 == 2 else main, H)
        if style == "bun":
            ball((0.0, 0.33, hz - 0.03), (0.13, 0.1, 0.13), main, H)
            for s in (-1, 1):
                lock([(s * 0.225, -0.13, hz + 0.1), (s * 0.262, -0.15, hz - 0.03), (s * 0.235, -0.17, hz - 0.13), (s * 0.255, -0.18, hz - 0.2)], 0.024, main, H)
        else:
            lock([(0.05, 0.27, hz - 0.05), (0.25, 0.17, hz - 0.18), (0.29, -0.04, hz - 0.3)], 0.085, main, H)
            for k in range(9):
                r = 0.062 - 0.0035 * k
                ball((0.275 - 0.008 * k + (0.022 if k % 2 else -0.022), -0.08 - 0.03 * min(k, 4), hz - 0.31 - 0.063 * k), (r, r * 0.85, r * 1.05), extra if k % 3 == 1 else main, H, (0, 0.5 if k % 2 else -0.5, 0))
            tie = hz - 0.31 - 0.063 * 9
            ball((0.2, -0.2, tie + 0.012), (0.034, 0.034, 0.022), metal(L["trim"]), H)
            lock([(0.2, -0.2, tie), (0.2, -0.21, tie - 0.05), (0.19, -0.2, tie - 0.12)], 0.036, main, H)


def beard(kind, H, F, hz, main, extra, g):
    if kind == "goatee":
        for x in (-0.03, 0, 0.03):
            lock([(x, -0.225, hz - 0.215), (x * 1.1, -0.235, hz - 0.29), (x * 0.3, -0.22, hz - 0.4)], 0.03, extra if x == 0 else main, H)
        for s in (-1, 1):
            lock([(0, -0.262, hz - 0.13), (s * 0.05, -0.258, hz - 0.137), (s * 0.095, -0.225, hz - 0.185), (s * 0.1, -0.215, hz - 0.23)], 0.016, main, H)
        return
    drop = {"full": 0.42, "long": 0.75}[kind]
    blend([ball((0, -0.16, hz - 0.21), (F.jaw * 1.02, 0.1, 0.1), main), ball((0, -0.2, hz - 0.3), (0.12, 0.08, 0.1), main)], main, 0.015, 4, H)
    for i in range(17):
        x = (i - 8) / 8
        j = g.uniform(-0.03, 0.03)
        y = -0.24 * math.sqrt(1 - 0.62 * x * x)
        lock([(x * F.wide * 0.94, y + 0.03, hz - 0.1 + 0.05 * x * x), (x * F.wide * 0.98 + j * 0.4, y - 0.03, hz - 0.1 - drop * 0.35), (x * F.wide * 0.68 + j, y - 0.05, hz - 0.1 - drop * 0.7), (x * F.wide * 0.3 + j, y * 0.95, hz - 0.1 - drop + 0.12 * abs(x) + j)], 0.044, extra if i % 3 == 1 else main, H)
    for s in (-1, 1):
        lock([(0.0, -0.285, hz - 0.115), (s * 0.075, -0.292, hz - 0.13), (s * 0.145, -0.262, hz - 0.19), (s * 0.18, -0.25, hz - 0.27)], 0.032, main, H)


def dressed(root, pose, L):
    k = L.get("stout", 1.0)
    skin, main, under, trim = skin_mat(L["skin"]), cloth(L["main"]), cloth(L["under"]), metal(L["trim"])
    g = random.Random(len(str(L)))
    hem = L.get("hem", 0.035)
    boots(0.13, mat((0.2, 0.13, 0.1), 0.4), mat((0.08, 0.05, 0.04)), root)
    if L["cut"] == "coat":
        drape([(1.5, 0.12 * k, 0.11), (1.32, 0.22 * k, 0.17 * k), (1.0, 0.195 * k, 0.16 * k), (0.68, 0.27 * k, 0.235 * k), (0.35, 0.37 * k, 0.32 * k), (0.06, 0.45 * k, 0.39 * k)], under, root, 0.07, 12, 3)
        body = drape([(1.57, 0.13, 0.12), (1.47, 0.28 * k, 0.185 * k), (1.22, 0.275 * k, 0.215 * k), (0.95, 0.265 * k, 0.22 * k), (0.6, 0.365 * k, 0.32 * k), (0.14, 0.53 * k, 0.46 * k)], main, root, 0.12, 10, L.get("hat", {}).get("seed", 4), (0.33, 0.9), hem)
        hem_braid(body, 145, 0.0145, trim, root, True)
    else:
        body = drape([(1.57, 0.13, 0.12), (1.47, 0.275 * k, 0.185 * k), (1.22, 0.265 * k, 0.21 * k), (0.97, 0.23 * k, 0.195 * k), (0.6, 0.36 * k, 0.315 * k), (0.08, 0.53 * k, 0.46 * k)], main, root, 0.12, 11, L.get("hat", {}).get("seed", 4), None, hem)
        hem_braid(body, 144, 0.0165, trim, root)
        drape([(1.46, 0.1, 0.02), (1.0, 0.075, 0.02), (0.6, 0.1, 0.02), (0.13, 0.15, 0.02)], under, root, 0.0, 4, 1, hem=0, shift=(0, -0.29 * k)).location = (0, -0.19 * k, 0)
    if L.get("belt"):
        z = 0.965
        r = 0.212 if L["cut"] == "coat" else 0.24
        tube([(0, 0, z + a) for a in (-0.045, -0.035, 0.035, 0.045)], [r * k, (r + 0.022) * k, (r + 0.022) * k, r * k], mat(L["belt"], 0.5), root, 48, 0.84, 1)
        braid([(x, -(r + 0.03) * k * 0.86, z + y) for x, y in ((-0.045, -0.04), (0.045, -0.04), (0.045, 0.04), (-0.045, 0.04), (-0.045, -0.04))], 0.0095, trim, root)
    if L.get("stars"):
        spots, gold = [], metal(L["stars"])
        for p in sorted(body.data.polygons, key=lambda q: g.random()):
            c, n = p.center, p.normal
            if 0.2 < c.z < 1.3 and all((c - q).length > 0.2 for q in spots):
                spots.append(c.copy())
                n = n if n.dot(Vector((c.x, c.y, 0))) > 0 else -n
                star(c + n * 0.014, n, g.choice((0.024, 0.034, 0.046)), gold, root, g.choice((4, 5)))
    if L.get("diamonds"):
        row = 145 if L["cut"] == "coat" else 144
        v = body.data.vertices
        for s in range(5, 142, 8):
            c = v[23 * row + s].co.lerp(v[22 * row + s].co, 0.4)
            out = Vector((c.x, c.y, 0.12)).normalized()
            star(c + out * 0.02, out, 0.032, trim, root, 4)
    if L.get("buttons"):
        for i in range(5):
            z = 1.36 - i * 0.085
            y = -0.2 * k - 0.012 * min(i, 2) if L["cut"] == "robe" else -0.178
            ball((0, y - (0.03 if L["cut"] == "robe" else 0), z), (0.018, 0.012, 0.018), trim, root)
    if L.get("cape"):
        c = drape([(1.585, 0.13, 0.125), (1.5, 0.285 * k, 0.2 * k), (1.36, 0.39 * k, 0.25 * k), (1.16, 0.43 * k, 0.285 * k)], cloth(L["cape"]), root, 0.09, 9, 5, (0.4, 1.25), 0.02, rows=14)
        hem_braid(c, 145, 0.0135, trim, root, True)
    if L.get("collar") == "high":
        drape([(1.75, 0.25, 0.215), (1.64, 0.195, 0.165), (1.52, 0.17, 0.14)], main, root, 0.0, 9, 1, (1.9, 0.7), 0, rows=10)
    if L.get("fur"):
        fur = cloth(L["fur"], 0.9, 0.9, 40)
        for i in range(64):
            a = FRONT + 0.32 + (math.tau - 0.64) * (i % 32) / 31
            r = 0.19 + 0.075 * (i // 32)
            p = Vector((math.cos(a) * r * 1.22, math.sin(a) * r * 0.9, 1.56 - 0.05 * (i // 32)))
            out = Vector((math.cos(a), math.sin(a), 0))
            lock([p, p + out * 0.06 + Vector((g.uniform(-0.02, 0.02), 0, 0.012)), p + out * 0.115 + Vector((g.uniform(-0.03, 0.03), 0, -0.05))], 0.052, fur, root, 0.8)
    if L.get("scarf"):
        a, b = [cloth(c, 0.9, 0.8, 50) for c in L["scarf"]]
        tube([(0.17 * math.cos(q), 0.155 * math.sin(q) - 0.01, 1.575 + 0.012 * math.sin(q * 2)) for q in [math.tau * i / 24 for i in range(25)]], [0.066] * 25, a, root, 16, 0.9, 2)
        for i in range(6):
            z = 1.5 - 0.072 * i
            tube([(0.085 + 0.004 * i, -0.21 - 0.012 * min(i, 4), z), (0.089 + 0.004 * i, -0.222 - 0.012 * min(i, 4), z - 0.075)], [0.062, 0.062], b if i % 2 else a, root, 16, 0.38, 0)
    if L.get("ruffle"):
        for i in range(5):
            ball((0, -0.205 - 0.012 * (i % 2), 1.51 - 0.055 * i), (0.075 - 0.006 * i, 0.034, 0.034), mat((0.96, 0.95, 0.92), 0.7), root)
        ball((0, -0.245, 1.52), (0.026, 0.018, 0.026), trim, root)
    if L.get("whistle"):
        braid([(-0.13, -0.13, 1.54), (-0.07, -0.205, 1.4), (0, -0.23, 1.27), (0.07, -0.205, 1.4), (0.13, -0.13, 1.54)], 0.006, mat((0.7, 0.15, 0.15)), root)
        ball((0, -0.242, 1.245), (0.032, 0.022, 0.024), metal(SILVER), root)
        ball((0.035, -0.245, 1.255), (0.025, 0.014, 0.011), metal(SILVER), root)

    # a soft collar around the neck
    tube([(0.135 * math.cos(q), 0.125 * math.sin(q), 1.575 + 0.012 * math.sin(q)) for q in [math.tau * i / 24 for i in range(25)]], [0.034] * 25, under, root, 12, 1, 1)

    F = Face(**{"soft": L["face"].get("nose", 1) is not None and not L.get("beard"), **L["face"]})
    hz = 1.94
    H = big_head(root, hz, pose)
    color = L["hair"] or (0.7, 0.7, 0.7)
    strands = mat(color, 0.5)
    extra = mat(L.get("streak") or [min(1, c * 1.22 + 0.03) for c in color], 0.5)
    head(F, hz, skin, mat([c * 0.8 for c in color], 0.6), H, pose)
    hatted = "hat" in L or "beret" in L
    hair(L, H, F, hz, strands, extra, g, hatted)
    if L.get("beard"):
        beard(L["beard"], H, F, hz, strands, extra, g)
    if L.get("glasses"):
        rim = metal(L["glasses"])
        for s in (-1, 1):
            braid([(s * F.apart + 0.079 * math.cos(q), -0.272, hz + 0.012 + 0.074 * math.sin(q)) for q in [math.tau * i / 28 for i in range(29)]], 0.0078, rim, H)
            braid([(s * (F.apart + 0.078), -0.272, hz + 0.02), (s * 0.25, -0.02, hz - 0.01)], 0.006, rim, H)
        braid([(-F.apart + 0.079, -0.272, hz + 0.02), (0, -0.288, hz + 0.028), (F.apart - 0.079, -0.272, hz + 0.02)], 0.0065, rim, H)
    if L.get("goggles"):
        strap = mat((0.35, 0.2, 0.12), 0.6)
        ring = [over_head(hz, az, 62 if abs(az) < 90 else 62 + (abs(az) - 90) * 0.2, 0.012) for az in range(-180, 181, 12)]
        tube(ring, [0.02] * len(ring), strap, H, 10, 1.0, 1)
        for s in (-1, 1):
            c = Vector((s * 0.082, -0.262, hz + 0.19))
            q = Vector((s * 0.12, -1, 0.42)).to_track_quat("Z", "Y")
            braid([c + q @ Vector((0.066 * math.cos(a), 0.058 * math.sin(a), 0)) for a in [math.tau * i / 24 for i in range(25)]], 0.0155, metal(GOLD), H)
            o = ball(c, (0.06, 0.052, 0.018), mat((0.45, 0.75, 0.95), 0.08), H)
            o.rotation_euler = q.to_euler()
    if L.get("circlet"):
        band = [over_head(hz, az, 57 + 8 * (1 - math.cos(math.radians(az))) / 2, 0.035) for az in range(-180, 181, 10)]
        tube(band, [0.017] * len(band), trim, H, 10, 1.0, 1)
        p = Vector(over_head(hz, 0, 58, 0.05))
        ball(p, (0.03, 0.02, 0.038), mat((0.75, 0.05, 0.08), 0.1), H)
        for s in (-1, 1):
            ball(over_head(hz, s * 17, 57, 0.045), 0.018, trim, H)
    if "beret" in L:
        cap = cloth(L["beret"])
        blend([ball((0.05, 0.05, hz + 0.265), (0.315, 0.29, 0.095), cap), ball((0.0, 0.03, hz + 0.21), (0.262, 0.25, 0.07), cap)], cap, 0.014, 8, H).rotation_euler = (0, 0, 0)
        tube([(0.05, 0.05, hz + 0.34), (0.06, 0.05, hz + 0.395)], [0.013, 0.01], cap, H, 8, 1, 1)
        star((-0.13, -0.235, hz + 0.235), (-0.3, -1, 0.35), 0.045, trim, H)
    if "hat" in L:
        o = dict(L["hat"])
        wide = o.pop("wide", 0.27)
        top = hat((0, 0.055, hz + 0.225), main, [metal(L["band"]) if L["band"] in (GOLD, SILVER) else cloth(L["band"])], H, wide=wide, **o)
        decorate(L.get("deco"), top, wide, trim, g)
    if L["skin"] == DEEP or L["face"].get("lashes"):
        for s in (-1, 1):
            ball((s * (F.wide + 0.01), -0.02, hz - 0.115), (0.013, 0.013, 0.02), trim, H)
    put_arms(pose, 1.42, 0.24 * k, main, trim, skin, L["cuff"], mat(L.get("wood", (0.34, 0.2, 0.11)), 0.4), L["magic"], root, under)


def decorate(kind, top, wide, trim, g):
    if kind == "sprig":
        leaf = mat((0.35, 0.62, 0.2), 0.5)
        for a, b in ((0.1, 0.2), (0.16, 0.12), (0.05, 0.28)):
            lock([(-0.17, -0.235, 0.07), (-0.2 - a, -0.27, 0.12 + b * 0.6), (-0.21 - a * 1.6, -0.25, 0.1 + b)], 0.04, leaf, top, 0.35)
        ball((-0.17, -0.25, 0.075), 0.03, mat((0.85, 0.2, 0.2), 0.3), top)
    elif kind == "moon":
        pts = []
        for i in range(21):
            a = math.radians(50 + 260 * i / 20)
            fat = 0.042 * math.sin(math.pi * i / 20)
            pts += [(0.078 * math.cos(a), 0.078 * math.sin(a), 0), ((0.078 - fat) * math.cos(a), (0.078 - fat) * math.sin(a), 0)]
        o = mesh("moon", pts, [(i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1) for i in range(20)], trim, False, top)
        o.location, o.rotation_euler = (0.0, -0.225, 0.26), Vector((0, -1, 0.3)).to_track_quat("Z", "Y").to_euler()
        o.modifiers.new("t", "SOLIDIFY").thickness = 0.02
        for a, z in ((-0.7, 0.4), (-2.3, 0.46), (-0.4, 0.2)):
            r = wide * (1 - z / 0.84) ** 0.92 * 1.05 + 0.02
            star((math.cos(a) * r, math.sin(a) * r, z), (math.cos(a), math.sin(a), 0.3), 0.032, trim, top)
    elif kind == "feather":
        col, light_ = mat((0.93, 0.88, 0.76), 0.7), mat((0.98, 0.96, 0.9), 0.7)
        line = [Vector((0.2, -0.2, 0.06)), Vector((0.31, -0.2, 0.16)), Vector((0.4, -0.12, 0.31)), Vector((0.41, 0.0, 0.46)), Vector((0.34, 0.08, 0.57))]
        lock(line, 0.012, light_, top, 1)
        for i in range(22):
            t = 0.12 + 0.86 * i / 21
            u = t * 4
            n = min(3, int(u))
            p = line[n].lerp(line[n + 1], u - n)
            d = (line[n + 1] - line[n]).normalized()
            for s in (-1, 1):
                side = d.cross(Vector((0.1, -1, 0.1))).normalized() * s
                size = 0.1 * math.sin(math.pi * (0.15 + 0.8 * t)) + 0.02
                lock([p, p + side * size * 0.6 + d * size * 0.45, p + side * size + d * size * 1.0], 0.016, col, top, 0.4)
    elif kind == "flowers":
        for a, c in ((-2.45, (0.95, 0.55, 0.7)), (-2.05, (0.98, 0.9, 0.6)), (-1.65, (0.75, 0.6, 0.95)), (-2.25, (0.98, 0.95, 0.95))):
            p = Vector((math.cos(a) * wide * 1.08, math.sin(a) * wide * 1.04, 0.07 + (0.055 if a == -2.25 else 0)))
            out = Vector((math.cos(a), math.sin(a), 0.25))
            q = out.to_track_quat("Z", "Y")
            m = mat(c, 0.6)
            for i in range(5):
                b = math.tau * i / 5
                ball(p + q @ Vector((0.03 * math.cos(b), 0.03 * math.sin(b), 0)), 0.0235, m, top)
            ball(p + q @ Vector((0, 0, 0.018)), 0.017, mat((0.95, 0.7, 0.2), 0.5), top)
