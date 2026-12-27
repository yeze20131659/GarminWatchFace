#!/usr/bin/env python3
"""Pre-render top/bottom gold sectors + black battery inset as
anti-aliased bitmap-FONT glyphs (v30, refined v32). Code-drawn
fillPolygon sectors have no anti-aliasing: inner/outer arc edges
and radial sides stair-stepped visibly on device.

v32: user feedback -- bottom plaque gradient looked like colour
blocks patched together (time gradient fine). Root cause: only
16 slices/sector, each one flat setColor, so the 52-degree plaque
stepped ~3.25 deg / ~12px per colour. Now 64 slices/sector
(~0.8 deg, ~3px, colour step <= ~3/255 per channel in the
steepest part), below visible banding. Customize colours and the
v29 seam-anchored gradient are preserved: code still picks the
gradient colour at each slice centre.

Glyphs are cropped to their ink bbox (+1px pad) with xoffset/
yoffset carrying the position inside the 196x56 canvas, so the
64-slice atlas stays small (full-canvas glyphs would grow the
.prg by hundreds of KB). Glyph ids are Private Use Area
codepoints; code builds them with Number.toChar().

Glyph map (canvas 196x56, drawn at the origins below):
  U+E000..E03F : top sector,    74..106 deg, r194..222,
                 origin (129,0), 64 slices
  U+E100..E13F : bottom sector, 244..296 deg, r194..222,
                 origin (129,398), 64 slices
  q-z,0-5      : black inset,   76..104 deg, r198..218,
                 origin (129,0), 16 slices (solid black, no
                 gradient, no need to densify)
Angles are Garmin convention (0=3 o'clock, 90=12 o'clock),
slice i covers deg0 + i*span/N .. deg0 + (i+1)*span/N.
"""
from PIL import Image, ImageDraw
import math, os

S = 8
W, H = 196, 56
CX, CY = 227, 227
HERE = os.path.dirname(os.path.abspath(__file__))

# (first codepoint or char string, deg0, deg1, r_in, r_out, ox, oy, N)
SETS = [
    (0xE000, 74, 106, 194, 222, 129, 0, 64),
    (0xE100, 244, 296, 194, 222, 129, 398, 64),
    ("qrstuvwxyz012345", 76, 104, 198, 218, 129, 0, 16),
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


glyphs = []  # (codepoint, cropped ink, xoffset, yoffset)
for base, d0, d1, r_in, r_out, ox, oy, n in SETS:
    span = (d1 - d0) / float(n)
    for i in range(n):
        code = ord(base[i]) if isinstance(base, str) else base + i
        ink = slice_glyph(d0 + i * span, d0 + (i + 1) * span,
                          r_in, r_out, ox, oy)
        bbox = ink.getbbox()
        if bbox is None:
            glyphs.append((code, Image.new("L", (1, 1), 0), 0, 0))
            continue
        x0 = max(0, bbox[0] - 1)
        y0 = max(0, bbox[1] - 1)
        x1 = min(W, bbox[2] + 1)
        y1 = min(H, bbox[3] + 1)
        glyphs.append((code, ink.crop((x0, y0, x1, y1)), x0, y0))

ATLAS_W = 512
PAD = 2
x = y = PAD
row_h = 0
placed = []
for code, ink, xo, yo in glyphs:
    if x + ink.width + PAD > ATLAS_W:
        x = PAD
        y += row_h + PAD
        row_h = 0
    placed.append((code, ink, xo, yo, x, y))
    x += ink.width + PAD
    row_h = max(row_h, ink.height)
atlas_h = y + row_h + PAD
atlas = Image.new("RGBA", (ATLAS_W, atlas_h), (0, 0, 0, 0))
for code, ink, xo, yo, gx, gy in placed:
    atlas.paste(Image.merge("RGBA", (ink, ink, ink, ink)), (gx, gy))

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
for code, ink, xo, yo, gx, gy in placed:
    lines.append(
        f'char id={code} x={gx} y={gy} width={ink.width} '
        f'height={ink.height} xoffset={xo} yoffset={yo} '
        f'xadvance={ink.width} page=0 chnl=15')
with open(os.path.join(out_dir, "SectorFont.fnt"), "w") as fh:
    fh.write("\n".join(lines) + "\n")
print("SectorFont atlas", atlas.size, len(placed), "glyphs")
