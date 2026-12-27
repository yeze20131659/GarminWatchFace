#!/usr/bin/env python3
"""Pre-render status / Body Battery icons as an anti-aliased bitmap
FONT, same technique as make_logo.py: code-drawn Dc shapes have no
anti-aliasing and the bell/alarm/bluetooth edges looked jagged on
device (v18 user feedback). Bitmap fonts alpha-blend (with
antialias="true" in fonts.xml), so each glyph is drawn with
Dc.setColor (white active / grey inactive / blue Body Battery).

Glyphs (all cells 32x48, icon centre at cell (16,24); drawn at
(cx-16, cy-24) with TEXT_JUSTIFY_LEFT):
  B = notification bell      A = alarm clock
  T = bluetooth              S = inactive slash (drawn over B/A/T
                               in light grey when inactive)
  E = person-battery frame+head for Body Battery; the charge fill
      is a code-drawn rounded rectangle inside the frame (straight
      edges, no AA issue) whose height follows the BB value.
Geometry matches render_v18f.py (_bell/_alarm/_bt, slash +-13) and
preview-figure-abstract.png (person-battery: head r~5.5, body
22 wide x 33 tall, outline ~3.5). Coverage is written to all four
RGBA channels (monkeyc reads colour, not alpha alone).
Rendered 8x and downscaled for smooth edges.
"""
from PIL import Image, ImageDraw
import os

S = 8
W, H = 32, 48
CX, CY = 16, 24  # icon centre inside the cell
HERE = os.path.dirname(os.path.abspath(__file__))


def canvas():
    img = Image.new("L", (W * S, H * S), 0)
    return img, ImageDraw.Draw(img)


def line(d, pts, width):
    """Polyline with round caps/joints (PIL lines are square)."""
    d.line([(x * S, y * S) for x, y in pts], fill=255,
           width=int(width * S), joint="curve")
    r = width / 2
    for x, y in pts:
        d.ellipse([(x - r) * S, (y - r) * S,
                   (x + r) * S, (y + r) * S], fill=255)


def bell():
    img, d = canvas()
    # dome: upper half of ellipse cx+-8, cy-9..cy+7
    d.pieslice([(CX - 8) * S, (CY - 9) * S,
                (CX + 8) * S, (CY + 7) * S],
               start=180, end=360, fill=255)
    d.rectangle([(CX - 8) * S, (CY - 1) * S,
                 (CX + 8) * S, (CY + 6) * S], fill=255)
    # clapper + knob
    d.ellipse([(CX - 3) * S, (CY + 7) * S,
               (CX + 3) * S, (CY + 12) * S], fill=255)
    d.ellipse([(CX - 2) * S, (CY - 12) * S,
               (CX + 2) * S, (CY - 8) * S], fill=255)
    return img


def alarm():
    img, d = canvas()
    d.ellipse([(CX - 9) * S, (CY - 8) * S,
               (CX + 9) * S, (CY + 10) * S],
              outline=255, width=3 * S)
    line(d, [(CX, CY + 1), (CX, CY - 6)], 3)
    line(d, [(CX, CY + 1), (CX + 5, CY + 3)], 3)
    line(d, [(CX - 11, CY - 12), (CX - 6, CY - 8)], 3)
    line(d, [(CX + 11, CY - 12), (CX + 6, CY - 8)], 3)
    return img


def bluetooth():
    img, d = canvas()
    line(d, [(CX, CY - 11), (CX + 7, CY - 4), (CX, CY + 2),
             (CX + 7, CY + 8), (CX, CY + 11), (CX, CY - 11)], 3)
    line(d, [(CX - 6, CY - 5), (CX + 6, CY + 7)], 3)
    line(d, [(CX - 6, CY + 7), (CX + 6, CY - 5)], 3)
    return img


def slash():
    img, d = canvas()
    line(d, [(CX - 13, CY + 13), (CX + 13, CY - 13)], 3)
    return img


def person_battery():
    img, d = canvas()
    # head: filled circle r5.5, centre cy-18.5 (top at cell edge)
    d.ellipse([(CX - 5.5) * S, (CY - 24) * S,
               (CX + 5.5) * S, (CY - 13) * S], fill=255)
    # body: rounded-rect outline 22x33 (cy-10..cy+23), width 3.5.
    # PIL outline width grows inward from the bbox edge.
    d.rounded_rectangle([(CX - 11) * S, (CY - 10) * S,
                         (CX + 11) * S, (CY + 23) * S],
                        radius=5 * S, outline=255,
                        width=int(3.5 * S))
    return img


def recovery():
    img, d = canvas()
    # circular arrow: open arc + arrowhead at upper right
    d.arc([(CX - 11) * S, (CY - 11) * S, (CX + 11) * S,
           (CY + 11) * S], start=300, end=210, fill=255,
          width=int(3.5 * S))
    d.polygon([((CX + 13) * S, (CY - 13) * S),
               ((CX + 3) * S, (CY - 12) * S),
               ((CX + 11) * S, (CY - 3) * S)], fill=255)
    return img


def steps():
    img, d = canvas()
    # two shoe prints, same geometry as old code-drawn icon
    d.ellipse([(CX - 12) * S, (CY - 17) * S, (CX - 2) * S, (CY + 1) * S], fill=255)
    d.ellipse([(CX - 11) * S, (CY + 5) * S, (CX - 3) * S, (CY + 13) * S], fill=255)
    d.ellipse([(CX + 2) * S, (CY - 11) * S, (CX + 12) * S, (CY + 7) * S], fill=255)
    d.ellipse([(CX + 3) * S, (CY + 11) * S, (CX + 11) * S, (CY + 19) * S], fill=255)
    return img


def heart():
    img, d = canvas()
    d.ellipse([(CX - 13) * S, (CY - 11) * S, (CX + 1) * S, (CY + 3) * S], fill=255)
    d.ellipse([(CX - 1) * S, (CY - 11) * S, (CX + 13) * S, (CY + 3) * S], fill=255)
    d.polygon([((CX - 12) * S, (CY - 2) * S), ((CX + 12) * S, (CY - 2) * S),
               (CX * S, (CY + 14) * S)], fill=255)
    return img


GLYPHS = [("B", bell), ("A", alarm), ("T", bluetooth),
          ("S", slash), ("E", person_battery), ("R", recovery),
          ("F", steps), ("H", heart)]

atlas = Image.new("RGBA", (len(GLYPHS) * (W + 2) - 2, H), (0, 0, 0, 0))
placed = []
for i, (key, make) in enumerate(GLYPHS):
    ink = make().resize((W, H), Image.LANCZOS)
    rgba = Image.merge("RGBA", (ink, ink, ink, ink))
    gx = i * (W + 2)
    atlas.paste(rgba, (gx, 0))
    placed.append((key, gx))

out_dir = os.path.join(HERE, "resources", "fonts")
atlas.save(os.path.join(out_dir, "IconFont.png"))
lines = [
    'info face="Icons" size=48 bold=0 italic=0 charset="" '
    'unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 '
    'spacing=1,1 outline=0',
    f'common lineHeight={H} base={H} scaleW={atlas.width} '
    f'scaleH={H} pages=1 packed=0 alphaChnl=1 redChnl=0 '
    f'greenChnl=0 blueChnl=0',
    'page id=0 file="IconFont.png"',
    f'chars count={len(placed)}',
]
for key, gx in placed:
    lines.append(
        f'char id={ord(key)} x={gx} y=0 width={W} height={H} '
        f'xoffset=0 yoffset=0 xadvance={W} page=0 chnl=15')
with open(os.path.join(out_dir, "IconFont.fnt"), "w") as fh:
    fh.write("\n".join(lines) + "\n")
print("IconFont atlas", atlas.size)
