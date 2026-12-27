#!/usr/bin/env python3
"""Pre-render top/bottom gold sectors + black battery inset as
anti-aliased bitmap-FONT glyphs (v30). Code-drawn fillPolygon
sectors have no anti-aliasing: inner/outer arc edges and radial
sides stair-stepped visibly on device (user photo feedback).

Each sector is split into 16 angular slices; every slice is one
glyph (coverage in all RGBA channels, 8x supersampled), drawn
with Dc.setColor so Customize colours and the v29 seam-anchored
gradient are preserved -- code picks the gradient colour at each
slice centre exactly as before, only the edges become smooth.

Glyph map (canvas 196x56, drawn at the origins below):
  a-p : top sector slices,    74..106 deg, r194..222, origin (129,0)
  A-P : bottom sector slices, 244..296 deg, r194..222, origin (129,398)
  q-z,0-5 : black inset slices, 76..104 deg, r198..218, origin (129,0)
v31: bottom sector widened 251..289 -> 244..296 deg (7 deg each
side) so FENIX PRO lettering clears the plaque edges; canvas
grew from 128x44 to fit the wider bottom sector.
Angles are Garmin convention (0=3 o'clock, 90=12 o'clock),
slice i covers deg0 + i*span/16 .. deg0 + (i+1)*span/16.
"""
from PIL import Image, ImageDraw
import math, os

S = 8
W, H = 196, 56
CX, CY = 227, 227
HERE = os.path.dirname(os.path.abspath(__file__))

SETS = [
    ("abcdefghijklmnop", 74, 106, 194, 222, 129, 0),
    ("ABCDEFGHIJKLMNOP", 244, 296, 194, 222, 129, 398),
    ("qrstuvwxyz012345", 76, 104, 198, 218, 129, 0),
]


def slice_glyph(deg0, deg1, r_in, r_out, ox, oy):
    img = Image.new("L", (W * S, H * S), 0)
    d = ImageDraw.Draw(img)
    pts = []
    steps = 24
    for i in range(steps + 1):
        a = math.radians(deg0 + (deg1 - deg0) * i / steps)
        pts.append(((CX + r_out * math.cos(a) - ox) * S,
                    (CY - r_out * math.sin(a) - oy) * S))
    for i in range(steps, -1, -1):
        a = math.radians(deg0 + (deg1 - deg0) * i / steps)
        pts.append(((CX + r_in * math.cos(a) - ox) * S,
                    (CY - r_in * math.sin(a) - oy) * S))
    d.polygon(pts, fill=255)
    return img.resize((W, H), Image.LANCZOS)


glyphs = []
for chars, d0, d1, r_in, r_out, ox, oy in SETS:
    span = (d1 - d0) / 16.0
    for i, ch in enumerate(chars):
        glyphs.append((ch, slice_glyph(d0 + i * span,
                                       d0 + (i + 1) * span,
                                       r_in, r_out, ox, oy)))

COLS = 6
rows = (len(glyphs) + COLS - 1) // COLS
atlas = Image.new("RGBA", (COLS * (W + 2) - 2, rows * (H + 2) - 2),
                  (0, 0, 0, 0))
placed = []
for i, (ch, ink) in enumerate(glyphs):
    gx = (i % COLS) * (W + 2)
    gy = (i // COLS) * (H + 2)
    atlas.paste(Image.merge("RGBA", (ink, ink, ink, ink)), (gx, gy))
    placed.append((ch, gx, gy))

out_dir = os.path.join(HERE, "resources", "fonts")
atlas.save(os.path.join(out_dir, "SectorFont.png"))
lines = [
    f'info face="Sectors" size={H} bold=0 italic=0 charset="" '
    'unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 '
    'spacing=1,1 outline=0',
    f'common lineHeight={H} base={H} scaleW={atlas.width} '
    f'scaleH={atlas.height} pages=1 packed=0 alphaChnl=1 '
    f'redChnl=0 greenChnl=0 blueChnl=0',
    'page id=0 file="SectorFont.png"',
    f'chars count={len(placed)}',
]
for ch, gx, gy in placed:
    lines.append(
        f'char id={ord(ch)} x={gx} y={gy} width={W} height={H} '
        f'xoffset=0 yoffset=0 xadvance={W} page=0 chnl=15')
with open(os.path.join(out_dir, "SectorFont.fnt"), "w") as fh:
    fh.write("\n".join(lines) + "\n")
print("SectorFont atlas", atlas.size, len(placed), "glyphs")
