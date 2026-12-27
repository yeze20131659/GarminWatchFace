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
    # circular arrow (v35): 270deg arc with the gap on the right,
    # arrowhead at the top pointing right, clear of the arc end
    # (the old triangle overlapped the arc). Arc end at top is
    # x~19.4; triangle base starts x=21, leaving a visible gap.
    import math as _math
    pts = [(CX + 10 * _math.cos(_math.radians(a)),
            CY + 10 * _math.sin(_math.radians(a)))
           for a in range(20, 291, 3)]
    d.line([(x * S, y * S) for x, y in pts], fill=255,
           width=int(3.5 * S), joint="curve")
    for x, y in (pts[0], pts[-1]):
        d.ellipse([(x - 1.75) * S, (y - 1.75) * S,
                   (x + 1.75) * S, (y + 1.75) * S], fill=255)
    d.polygon([(30 * S, 13 * S), (21 * S, 9 * S),
               (22 * S, 17 * S)], fill=255)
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


# ---- v30 custom-size glyphs: battery frame + weather layers ----
# Code-drawn Dc shapes have no AA; weather icons and the battery
# frame stair-stepped. Each colour layer is one glyph, drawn with
# setColor at (cx-32, cy-28) for weather (64x56 cell, centre
# 32,28; 64 wide so wide clouds are not clipped) and at (groupX-1, 12) for the battery frame (32x18).
import math

def canvas_wh(w, h):
    img = Image.new("L", (w * S, h * S), 0)
    return img, ImageDraw.Draw(img)

def line_wh(d, pts, width):
    d.line([(x * S, y * S) for x, y in pts], fill=255,
           width=int(width * S), joint="curve")
    r = width / 2
    for x, y in pts:
        d.ellipse([(x - r) * S, (y - r) * S,
                   (x + r) * S, (y + r) * S], fill=255)

def battery_frame():
    # v36 iOS-flat: 26x14 frame + nub, drawn black on the gold
    # sector; smaller than v30 so the top-left corner clears the
    # sector's outer arc even with a 3-digit number.
    img, d = canvas_wh(32, 18)
    d.rounded_rectangle([1 * S, 1 * S, 27 * S, 15 * S],
                        radius=4 * S, outline=255, width=2 * S)
    d.rounded_rectangle([28 * S, 5 * S, 31 * S, 11 * S],
                        radius=1 * S, fill=255)
    return img

WC = 32  # weather cell centre x (cell 64x56)
WY = 28  # weather cell centre y

def cloud_shape(d, cx, cy, s):
    # same geometry as code drawCloud()
    d.ellipse([(cx - 23 * s - 19 * s) * S, (cy + 8 * s - 12 * s) * S,
               (cx - 23 * s + 19 * s) * S, (cy + 8 * s + 12 * s) * S], fill=255)
    d.ellipse([(cx + 2 * s - 20 * s) * S, (cy + 1 * s - 19 * s) * S,
               (cx + 2 * s + 20 * s) * S, (cy + 1 * s + 19 * s) * S], fill=255)
    d.ellipse([(cx + 26 * s - 16 * s) * S, (cy + 7 * s - 13 * s) * S,
               (cx + 26 * s + 16 * s) * S, (cy + 7 * s + 13 * s) * S], fill=255)
    d.rounded_rectangle([(cx - 42 * s) * S, (cy + 2 * s) * S,
                         (cx + 42 * s) * S, (cy + 20 * s) * S],
                        radius=int(9 * s * S) - 1, fill=255)

def w_cloud(cxo, cyo, s):
    img, d = canvas_wh(64, 56)
    cloud_shape(d, WC + cxo, WY + cyo, s)
    return img

def w_sun_rays():
    img, d = canvas_wh(64, 56)
    for i in range(8):
        a = i * math.pi / 4
        line_wh(d, [(WC + 15 * math.cos(a), WY + 15 * math.sin(a)),
                    (WC + 19 * math.cos(a), WY + 19 * math.sin(a))], 4)
    return img

def w_sun_disc():
    img, d = canvas_wh(64, 56)
    d.ellipse([(WC - 11) * S, (WY - 11) * S,
               (WC + 11) * S, (WY + 11) * S], fill=255)
    return img

def w_moon():
    img, d = canvas_wh(64, 56)
    d.ellipse([(WC - 16) * S, (WY - 16) * S,
               (WC + 14) * S, (WY + 16) * S], fill=255)
    # cut the crescent with a shifted disc (drawn as erase)
    cut = Image.new("L", (64 * S, 56 * S), 0)
    cd = ImageDraw.Draw(cut)
    cd.ellipse([(WC - 4) * S, (WY - 19) * S,
                (WC + 20) * S, (WY + 13) * S], fill=255)
    from PIL import ImageChops
    return ImageChops.subtract(img, cut)

def w_stars():
    img, d = canvas_wh(64, 56)
    for sx, sy in [(12, -11), (15, 2), (9, 12)]:
        line_wh(d, [(WC + sx - 3, WY + sy), (WC + sx + 3, WY + sy)], 2)
        line_wh(d, [(WC + sx, WY + sy - 3), (WC + sx, WY + sy + 3)], 2)
    return img

def w_rain_drops():
    img, d = canvas_wh(64, 56)
    for dx in (-12, 0, 12):
        line_wh(d, [(WC + dx, WY + 8), (WC + dx - 5, WY + 19)], 4)
    return img

def w_snow():
    img, d = canvas_wh(64, 56)
    r = 19.0
    for k in range(6):
        a = k * math.pi / 3
        line_wh(d, [(WC, WY), (WC + r * math.cos(a),
                               WY + r * math.sin(a))], 4)
        for t in (0.55, 0.8):
            bx = WC + r * t * math.cos(a)
            by = WY + r * t * math.sin(a)
            for da in (0.7, -0.7):
                line_wh(d, [(bx, by),
                            (bx + 7 * math.cos(a + da),
                             by + 7 * math.sin(a + da))], 3)
    return img

def w_bolt():
    img, d = canvas_wh(64, 56)
    pts = [(3, 1), (-6, 17), (-1, 17), (-3, 27), (7, 11), (1, 11)]
    d.polygon([((WC + x) * S, (WY + y) * S) for x, y in pts], fill=255)
    return img

def w_storm_rain():
    img, d = canvas_wh(64, 56)
    line_wh(d, [(WC - 14, WY + 8), (WC - 19, WY + 18)], 4)
    line_wh(d, [(WC + 14, WY + 8), (WC + 9, WY + 18)], 4)
    return img

def w_fog():
    img, d = canvas_wh(64, 56)
    for dy, w in zip((-13, -4, 4, 13), (19, 14, 19, 14)):
        line_wh(d, [(WC - w, WY + dy), (WC + w, WY + dy)], 4)
    return img

CUSTOM = [
    ("G", battery_frame, 32, 18),
    ("I", w_sun_rays, 64, 56), ("J", w_sun_disc, 64, 56),
    ("K", w_moon, 64, 56), ("L", w_stars, 64, 56),
    ("M", lambda: w_cloud(6, -5, 0.48), 64, 56),
    ("N", lambda: w_cloud(-6, 6, 0.45), 64, 56),
    ("O", lambda: w_cloud(0, -12, 0.62), 64, 56),
    ("P", w_rain_drops, 64, 56), ("Q", w_snow, 64, 56),
    ("U", lambda: w_cloud(0, -12, 0.58), 64, 56),
    ("V", w_bolt, 64, 56), ("W", w_storm_rain, 64, 56),
    ("X", w_fog, 64, 56),
]

_atlas_w = len(GLYPHS) * (W + 2) + sum(cw + 2 for _, _, cw, _ in CUSTOM)
atlas = Image.new("RGBA", (_atlas_w, 56), (0, 0, 0, 0))
placed = []
for i, (key, make) in enumerate(GLYPHS):
    ink = make().resize((W, H), Image.LANCZOS)
    rgba = Image.merge("RGBA", (ink, ink, ink, ink))
    gx = i * (W + 2)
    atlas.paste(rgba, (gx, 0))
    placed.append((key, gx, W, H))

_gx = len(GLYPHS) * (W + 2)
for key, make, cw, ch in CUSTOM:
    ink = make().resize((cw, ch), Image.LANCZOS)
    rgba = Image.merge("RGBA", (ink, ink, ink, ink))
    atlas.paste(rgba, (_gx, 0))
    placed.append((key, _gx, cw, ch))
    _gx += cw + 2

out_dir = os.path.join(HERE, "resources", "fonts")
atlas.save(os.path.join(out_dir, "IconFont.png"))
lines = [
    'info face="Icons" size=48 bold=0 italic=0 charset="" '
    'unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 '
    'spacing=1,1 outline=0',
    f'common lineHeight={H} base={H} scaleW={atlas.width} '
    f'scaleH={atlas.height} pages=1 packed=0 alphaChnl=1 redChnl=0 '
    f'greenChnl=0 blueChnl=0',
    'page id=0 file="IconFont.png"',
    f'chars count={len(placed)}',
]
for key, gx, gw, gh in placed:
    lines.append(
        f'char id={ord(key)} x={gx} y=0 width={gw} height={gh} '
        f'xoffset=0 yoffset=0 xadvance={gw} page=0 chnl=15')
with open(os.path.join(out_dir, "IconFont.fnt"), "w") as fh:
    fh.write("\n".join(lines) + "\n")
print("IconFont atlas", atlas.size)
