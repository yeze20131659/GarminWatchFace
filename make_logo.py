#!/usr/bin/env python3
"""Pre-render the FENIX PRO arc lettering (transparent) for the
bottom gold sector. Monkey C cannot rotate text, so each letter is
rotated to the arc tangent here, matching render_preview_v15.py:
Michroma 15 with ~0.7px stroke boldening, letter spacing 2, radius
208 around (227,227), letter centers offset -2px vertically as in
the preview. FENIX black, PRO white.
Canvas covers x=140..314, y=400..454 of the 454x454 face; draw at
(140, 400). Rendered 4x and downscaled for smooth edges.
"""
from PIL import Image, ImageDraw, ImageFont
import math, os

S = 4
OX, OY, W, H = 140, 400, 174, 54
img = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
font = ImageFont.truetype(
    os.path.join(os.path.dirname(os.path.abspath(__file__)),
                 "fonts", "Michroma.ttf"), 15 * S)
word = "FENIX PRO"
sp = 2
widths = [d.textlength(c, font=font) / S for c in word]
total = sum(widths) + sp * (len(word) - 1)
a = -(total / 208) / 2
for idx, (c, w) in enumerate(zip(word, widths)):
    mid = a + (w / 2) / 208
    if c != " ":
        x = 227 + 208 * math.sin(mid)
        y = 227 + 208 * math.cos(mid) - 2
        t = Image.new("RGBA", (60 * S, 60 * S), (0, 0, 0, 0))
        td = ImageDraw.Draw(t)
        col = (255, 255, 255, 255) if idx >= 6 else (0, 0, 0, 255)
        td.text((30 * S, 30 * S), c, font=font, fill=col,
                anchor="mm", stroke_width=int(0.7 * S),
                stroke_fill=col)
        t = t.rotate(math.degrees(mid), resample=Image.BICUBIC,
                     center=(30 * S, 30 * S))
        img.paste(t, (int((x - OX - 30) * S), int((y - OY - 30) * S)), t)
    a += (w + sp) / 208
img = img.resize((W, H), Image.LANCZOS)
out = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                   "resources", "drawables", "logo_fenix_pro.png")
img.save(out)
print(out, img.size)
