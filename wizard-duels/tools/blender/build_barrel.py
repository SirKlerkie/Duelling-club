"""The barrel of the transformation spell. python tools/blender/build_barrel.py <out dir>"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

s = reset(480, 600, 48)
s.render.film_transparent = True
world((0.33, 0.33, 0.62), 0.75)
wood, iron = mat((0.62, 0.38, 0.2), 0.7), mat((0.45, 0.45, 0.58), 0.35, 0, 0.6)
tube([(0, 0, z) for z in (0, 0.03, 0.3, 0.65, 1.0, 1.27, 1.3)], [0.42, 0.46, 0.57, 0.62, 0.57, 0.46, 0.42], wood, None, 32, 1, 2)
for z, r in ((0.2, 0.545), (0.48, 0.615), (0.82, 0.615), (1.1, 0.545)):
    tube([(0, 0, z - 0.05), (0, 0, z - 0.04), (0, 0, z + 0.04), (0, 0, z + 0.05)], [r - 0.03, r + 0.02, r + 0.02, r - 0.03], iron, None, 40, 1, 1)
for x in (-1, 1):
    ball((x * 0.17, -0.6, 0.72), (0.06, 0.035, 0.08), mat((0.1, 0.07, 0.16), 0.2))
    ball((x * 0.17 + 0.02, -0.633, 0.75), 0.018, mat((1, 1, 1), 0.3, 1.0))
hat = mat((0.45, 0.3, 0.75))
tube([(0, 0, 1.3), (0, 0, 1.33), (0, 0, 1.37)], [0.5, 0.53, 0.3], hat, None, 40, 1, 2)
tube([(0, 0, 1.33), (0, 0, 1.55), (0.1, 0, 1.8), (0.3, 0, 1.95)], [0.31, 0.22, 0.11, 0.02], hat)
light("AREA", (-2.6, -4, 5), (0, 0, 0.8), 330, (1.0, 0.86, 0.68), 2.5)
light("AREA", (3.2, 2.6, 3.4), (0, 0, 0.8), 330, (0.55, 0.62, 1.0), 1.5)
camera((0, -9, 5.2), (0, 0, 1.42), ortho=3.7)
render(os.path.join(os.path.abspath(sys.argv[1]), "barrel.png"))
