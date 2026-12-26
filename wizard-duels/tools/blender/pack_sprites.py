"""Turns the pictures of figures.py into small webp files for the game.
python tools/blender/pack_sprites.py <folder with png> art/sprites   (needs pillow)"""
import glob
import os
import sys

from PIL import Image

SIZE = (600, 750)

for path in sorted(glob.glob(os.path.join(sys.argv[1], "*.png"))):
    name = os.path.splitext(os.path.basename(path))[0]
    out = os.path.join(sys.argv[2], name + ".webp")
    Image.open(path).convert("RGBA").resize(SIZE, Image.LANCZOS).save(out, quality=88, alpha_quality=95, method=6)
