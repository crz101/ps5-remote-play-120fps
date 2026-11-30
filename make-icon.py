# -*- coding: utf-8 -*-
"""GTA6-style shortcut icon: vice pink/purple gradient, extra-large VI, 120 badge.
Generates gta6_icon.ico (16-256px) next to this script. Requires Pillow + matplotlib fonts."""
from PIL import Image, ImageDraw, ImageFont
import os

S = 256
img = Image.new("RGBA", (S, S))
px = img.load()
c0 = (48, 10, 80)
c1 = (255, 43, 138)
for y in range(S):
    for x in range(0, S, 4):
        t = (x + y) / (2 * S)
        r = int(c0[0] + (c1[0] - c0[0]) * t)
        g = int(c0[1] + (c1[1] - c0[1]) * t)
        b = int(c0[2] + (c1[2] - c0[2]) * t)
        for dx in range(4):
            if x + dx < S:
                px[x + dx, y] = (r, g, b, 255)

mask = Image.new("L", (S, S), 0)
md = ImageDraw.Draw(mask)
md.rounded_rectangle([0, 0, S - 1, S - 1], radius=44, fill=255)
img.putalpha(mask)

d = ImageDraw.Draw(img)
import matplotlib
font_path = os.path.join(os.path.dirname(matplotlib.__file__), "mpl-data", "fonts", "ttf", "DejaVuSans-Bold.ttf")

f_vi = ImageFont.truetype(font_path, 250)

txt = "VI"
bb = d.textbbox((0, 0), txt, font=f_vi)
tw, th = bb[2] - bb[0], bb[3] - bb[1]
d.text(((S - tw) / 2 - bb[0], (S - th) / 2 - bb[1] - 8), txt, font=f_vi, fill=(255, 255, 255, 255))

# 120 pill badge, bottom-right corner
badge = "120"
fb = ImageFont.truetype(font_path, 42)
bb2 = d.textbbox((0, 0), badge, font=fb)
tw2, th2 = bb2[2] - bb2[0], bb2[3] - bb2[1]
bx0, by0 = S - tw2 - 36, S - th2 - 36
d.rounded_rectangle([bx0 - 12, by0 - 6, S - 12, S - 12], radius=18, fill=(20, 20, 28, 220))
d.text((bx0 - 12 + (S - 12 - (bx0 - 12) - tw2) / 2, by0 - 6 + (S - 12 - (by0 - 6) - th2) / 2 - bb2[1]), badge, font=fb, fill=(255, 214, 64, 255))

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "gta6_icon")
img.save(out + ".ico", sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
img.save(out + "_preview.png")
print("saved ico + preview:", out)
