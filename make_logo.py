#!/usr/bin/env python3
"""Pre-render FENIX PRO arc lettering as an anti-aliased bitmap
FONT (two glyphs: 'F' = FENIX part, 'P' = PRO part), not a bitmap
drawable: CIQ bitmaps are palette-quantized with a single
transparent colour, which made the logo edges jagged on device.
Bitmap fonts alpha-blend (with antialias="true" in fonts.xml), so
each part is drawn with Dc.setColor (black / white).

Geometry matches render_preview_v15.py: Michroma 15, letter
spacing 2, radius 208 around (227,227), letter centers offset
-2px vertically. FENIX stroke ~0.9px, PRO stroke ~1.4px (bolder).
Canvas covers x=140..314, y=400..454; glyphs are 174x54, drawn
at (140, 400) with TEXT_JUSTIFY_LEFT. Coverage is written to all
four RGBA channels (monkeyc reads colour, not alpha alone).
Rendered 8x and downscaled for smooth edges.
"""
from PIL import Image, ImageDraw, ImageFont
import math, os

S = 8
OX, OY, W, H = 140, 400, 174, 54
HERE = os.path.dirname(os.path.abspath(__file__))
font = ImageFont.truetype(os.path.join(HERE, "fonts", "Michroma.ttf"),
                          15 * S)
word = "FENIX PRO"
sp = 2
probe = ImageDraw.Draw(Image.new("L", (8, 8)))
widths = [probe.textlength(c, font=font) / S for c in word]
total = sum(widths) + sp * (len(word) - 1)

parts = {"F": Image.new("L", (W * S, H * S), 0),
         "P": Image.new("L", (W * S, H * S), 0)}
a = -(total / 208) / 2
for idx, (c, w) in enumerate(zip(word, widths)):
    mid = a + (w / 2) / 208
    if c != " ":
        x = 227 + 208 * math.sin(mid)
        y = 227 + 208 * math.cos(mid) - 2
        t = Image.new("L", (60 * S, 60 * S), 0)
        td = ImageDraw.Draw(t)
        stroke = 1.4 if idx >= 6 else 0.9  # PRO bolder
        td.text((30 * S, 30 * S), c, font=font, fill=255,
                anchor="mm", stroke_width=int(stroke * S),
                stroke_fill=255)
        t = t.rotate(math.degrees(mid), resample=Image.BICUBIC,
                     center=(30 * S, 30 * S))
        parts["P" if idx >= 6 else "F"].paste(
            t, (int((x - OX - 30) * S), int((y - OY - 30) * S)),
            t)
    a += (w + sp) / 208

atlas = Image.new("RGBA", (W * 2 + 4, H), (0, 0, 0, 0))
placed = []
for i, key in enumerate(["F", "P"]):
    ink = parts[key].resize((W, H), Image.LANCZOS)
    rgba = Image.merge("RGBA", (ink, ink, ink, ink))
    gx = i * (W + 2)
    atlas.paste(rgba, (gx, 0))
    placed.append((key, gx))

out_dir = os.path.join(HERE, "resources", "fonts")
atlas.save(os.path.join(out_dir, "LogoFont.png"))
lines = [
    'info face="Michroma" size=15 bold=1 italic=0 charset="" '
    'unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 '
    'spacing=1,1 outline=0',
    f'common lineHeight={H} base={H} scaleW={W * 2 + 4} '
    f'scaleH={H} pages=1 packed=0 alphaChnl=1 redChnl=0 '
    f'greenChnl=0 blueChnl=0',
    'page id=0 file="LogoFont.png"',
    f'chars count={len(placed)}',
]
for key, gx in placed:
    lines.append(
        f'char id={ord(key)} x={gx} y=0 width={W} height={H} '
        f'xoffset=0 yoffset=0 xadvance={W} page=0 chnl=15')
with open(os.path.join(out_dir, "LogoFont.fnt"), "w") as fh:
    fh.write("\n".join(lines) + "\n")
print("LogoFont atlas", atlas.size)
