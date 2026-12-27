#!/usr/bin/env python3
"""Pre-render top/bottom gold sectors + black battery inset as
anti-aliased bitmap-FONT glyphs.

v33: emergency revert of v32. v32 used cropped glyphs with PUA
ids and offsets; on device the sectors vanished (only outline
boxes, FENIX lettering invisible). Back to the v31 mechanism
that worked on device: every slice is a whole 196x56 canvas
glyph, ordinary printable-ASCII character ids, xoffset/yoffset
0, drawn at a fixed origin. Only change from v31: slices per
sector 16 -> 64 so the gradient does not band.

64 slices/sector do not fit one font's printable-ASCII ids
together with the 16 inset slices, so two fonts share the same
character set:
  SectorFontTop:    chars[0:64] top sector 74..106 deg r194..222
                    chars[64:80] black inset 76..104 deg r198..218
                    origin (129,0)
  SectorFontBottom: chars[0:64] bottom sector 244..296 deg
                    r194..222, origin (129,398)
chars = printable ASCII minus " & < backslash (XML/Monkey C
string safety), 90 chars. fonts.xml filter must list exactly
the glyphs used or the compiler drops them.
Angles are Garmin convention (0=3 o'clock, 90=12 o'clock).
"""
from PIL import Image, ImageDraw
import math, os

S = 8
W, H = 196, 56
CX, CY = 227, 227
HERE = os.path.dirname(os.path.abspath(__file__))
CHARS = "".join(chr(c) for c in range(33, 127)
                if chr(c) not in '"&<\\')
assert len(CHARS) == 90

FONTS = [
    ("SectorFontTop", [
        (CHARS[0:64], 74, 106, 194, 222, 129, 0),
        (CHARS[64:80], 76, 104, 198, 218, 129, 0),
    ]),
    ("SectorFontBottom", [
        (CHARS[0:64], 244, 296, 194, 222, 129, 398),
    ]),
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


def build(name, sets):
    glyphs = []
    for chars, d0, d1, r_in, r_out, ox, oy in sets:
        n = len(chars)
        span = (d1 - d0) / float(n)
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
    atlas.save(os.path.join(out_dir, name + ".png"))
    lines = [
        f'info face="{name}" size={H} bold=0 italic=0 charset="" '
        'unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 '
        'spacing=1,1 outline=0',
        f'common lineHeight={H} base={H} scaleW={atlas.width} '
        f'scaleH={atlas.height} pages=1 packed=0 alphaChnl=1 '
        f'redChnl=0 greenChnl=0 blueChnl=0',
        f'page id=0 file="{name}.png"',
        f'chars count={len(placed)}',
    ]
    for ch, gx, gy in placed:
        lines.append(
            f'char id={ord(ch)} x={gx} y={gy} width={W} height={H} '
            f'xoffset=0 yoffset=0 xadvance={W} page=0 chnl=15')
    with open(os.path.join(out_dir, name + ".fnt"), "w") as fh:
        fh.write("\n".join(lines) + "\n")
    print(name, "atlas", atlas.size, len(placed), "glyphs")
    return glyphs


all_glyphs = {}
for name, sets in FONTS:
    all_glyphs[name] = build(name, sets)

# Offline geometry check: composite ink bbox per set must match v31
# (top x163..291 approx incl. AA, bottom x129..325, y401..450).
def bbox(glyphs, lo, hi, ox, oy):
    comp = Image.new("L", (W, H), 0)
    for ch, ink in glyphs[lo:hi]:
        comp = Image.composite(
            Image.new("L", (W, H), 255), comp,
            ink.point(lambda v: 255 if v > 0 else 0))
    b = comp.getbbox()
    return (b[0] + ox, b[1] + oy, b[2] - 1 + ox, b[3] - 1 + oy)

print("top sector bbox", bbox(all_glyphs["SectorFontTop"], 0, 64, 129, 0))
print("inset bbox", bbox(all_glyphs["SectorFontTop"], 64, 80, 129, 0))
print("bottom sector bbox",
      bbox(all_glyphs["SectorFontBottom"], 0, 64, 129, 398))
