#!/usr/bin/env python3
"""MinimalRing v4 preview: classic gold rings.
Outer battery ring w/ embedded label, steps+HR row, bottom two gold rings:
rain probability (weather below) and Body Battery (bolt below)."""
from PIL import Image, ImageDraw, ImageFont
import glob

S = 3
W = 454 * S
img = Image.new("RGB", (W, W), (0, 0, 0))
d = ImageDraw.Draw(img)
WHITE = (255, 255, 255)
GREY = (190, 190, 190)
DGREY = (158, 158, 158)
GOLD = (212, 175, 55)  # #D4AF37
TRACK = (58, 58, 58)

def font(size, bold=False, cjk=False):
    if cjk:
        hits = glob.glob("/usr/share/fonts/**/NotoSansCJK*.ttc", recursive=True)
        if hits:
            return ImageFont.truetype(hits[0], size * S)
    import os
    ff = os.environ.get("FONTFILE")
    if ff:
        return ImageFont.truetype(ff, size * S)
    name = "NotoSansDisplay-CondensedBold.ttf" if bold else "NotoSansDisplay-CondensedMedium.ttf"
    hits = glob.glob(f"/usr/share/fonts/**/{name}", recursive=True)
    return ImageFont.truetype(hits[0], size * S)

def text(x, y, s, f, fill=WHITE, anchor="mm"):
    d.text((x * S, y * S), s, font=f, fill=fill, anchor=anchor)

def tw(s, f):
    return d.textlength(s, font=f) / S

def arc(cx, cy, r, frac, width=4, start=-90, track_frac=1.0, fade_deg=28):
    # dark grey track, gold arc, tip fades gold -> track grey
    d.arc([(cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S],
          start=start, end=start + 360 * track_frac, fill=TRACK, width=width * S)
    total = 360 * frac
    fade = min(fade_deg, total)
    solid = total - fade
    DEEP = (140, 106, 31)
    steps = 90
    for i in range(steps):
        a0 = start + solid * i / steps
        a1 = start + solid * (i + 1) / steps + 0.6
        t = i / steps
        col = tuple(int(DEEP[c] + (GOLD[c] - DEEP[c]) * t) for c in range(3))
        d.arc([(cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S],
              start=a0, end=a1, fill=col, width=width * S)
    steps = 40
    for i in range(steps):
        t = i / steps
        col = tuple(int(GOLD[c] + (TRACK[c] - GOLD[c]) * t) for c in range(3))
        a0 = start + solid + fade * i / steps
        a1 = start + solid + fade * (i + 1) / steps + 0.6
        d.arc([(cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S],
              start=a0, end=a1, fill=col, width=width * S)

# --- outer battery ring, label embedded at 12 o'clock ---
r = 219
label_deg = 30
start = -90 + label_deg / 2
arc(227, 227, r, 0.86 * (360 - label_deg) / 360, width=5, start=start,
    track_frac=(360 - label_deg) / 360)
f_small = font(26)
pct = "86%"
total = 30 + 8 + tw(pct, f_small)
x = 227 - total / 2
d.rectangle([(x - 8) * S, 2 * S, (227 + total / 2 + 8) * S, 38 * S], fill=(0, 0, 0))
d.rounded_rectangle([x * S, 11 * S, (x + 26) * S, 29 * S], radius=3 * S,
                    outline=WHITE, width=2 * S)
d.rectangle([(x + 28) * S, 16 * S, (x + 31) * S, 24 * S], fill=WHITE)
d.rectangle([(x + 3) * S, 14 * S, (x + 20) * S, 26 * S], fill=WHITE)
text(x + 38, 20, pct, f_small, anchor="lm")

# --- texture: inner hairline + gauge ticks ---
import math
d.arc([(227-206)*S,(227-206)*S,(227+206)*S,(227+206)*S], start=-72, end=252, fill=(34,34,34), width=1*S)
for k in range(10):
    ang = math.radians(-90 + 15 + k * 33)  # along available arc
    x0 = 227 + 211 * math.cos(ang); y0 = 227 + 211 * math.sin(ang)
    x1 = 227 + 216 * math.cos(ang); y1 = 227 + 216 * math.sin(ang)
    d.line([x0*S,y0*S,x1*S,y1*S], fill=(90,90,90), width=2*S)

# --- date ---
text(227, 70, "12/25（金）", font(30, cjk=True), fill=GREY)

# --- time ---
f_time = font(118, bold=True)
f_sec = font(44, bold=True)
t = "22:26"
total = tw(t, f_time) + 10 + tw("05", f_sec)
x = (454 - total) / 2
text(x, 160, t, f_time, anchor="lm")
text(x + tw(t, f_time) + 10, 194, "05", f_sec, fill=DGREY, anchor="lm")

# --- steps + heart rate row (where rain used to be) ---
f_med = font(36)
y = 262
# steps group centered at 150, heart group at 304
def steps_icon(cx, cy):
    for dx, dy in [(-7, -4), (7, 2)]:
        d.ellipse([(cx + dx - 5) * S, (cy + dy - 9) * S,
                   (cx + dx + 5) * S, (cy + dy + 9) * S], outline=GREY, width=2*S)
        d.ellipse([(cx + dx - 4) * S, (cy + dy + 13) * S,
                   (cx + dx + 4) * S, (cy + dy + 21) * S], outline=GREY, width=2*S)

def heart_icon(cx, cy):
    d.arc([(cx - 13) * S, (cy - 12) * S, (cx + 1) * S, (cy + 2) * S], 180, 360, fill=GREY, width=2*S)
    d.arc([(cx - 1) * S, (cy - 12) * S, (cx + 13) * S, (cy + 2) * S], 180, 360, fill=GREY, width=2*S)
    d.line([(cx - 13) * S, (cy - 5) * S, cx * S, (cy + 14) * S], fill=GREY, width=2*S)
    d.line([(cx + 13) * S, (cy - 5) * S, cx * S, (cy + 14) * S], fill=GREY, width=2*S)

sw = 30 + 8 + tw("8.4k", f_med)
steps_icon(158 - sw / 2 + 15, y - 6)
text(158 - sw / 2 + 38, y, "8.4k", f_med, anchor="lm")
hw = 26 + 8 + tw("72", f_med)
heart_icon(296 - hw / 2 + 13, y)
text(296 - hw / 2 + 34, y, "72", f_med, anchor="lm")

# --- bottom two gold rings ---
ring_y, ring_r = 336, 44
rain_cx, bb_cx = 158, 296
arc(rain_cx, ring_y, ring_r, 0.20)
arc(bb_cx, ring_y, ring_r, 0.78)
f_ring = font(34, bold=True)
text(rain_cx, ring_y, "20%", f_ring)
text(bb_cx, ring_y, "78", f_ring)
for ccx in (rain_cx, bb_cx):
    d.ellipse([(ccx-4)*S,(ring_y-ring_r-4)*S,(ccx+4)*S,(ring_y-ring_r+4)*S], fill=GOLD)
for ccx in (rain_cx, bb_cx):
    for deg in (0, 90, 180, 270):
        ang = math.radians(deg - 90)
        x0 = ccx + 38 * math.cos(ang); y0 = ring_y + 38 * math.sin(ang)
        x1 = ccx + 42 * math.cos(ang); y1 = ring_y + 42 * math.sin(ang)
        d.line([x0*S,y0*S,x1*S,y1*S], fill=(110,110,110), width=2*S)

# below rain ring: today's weather (cloud icon + feels-like)
def cloud_icon(cx, cy, scale=1.0):
    s = scale
    d.arc([(cx - 19 * s) * S, (cy - 9 * s) * S, (cx + 3 * s) * S, (cy + 13 * s) * S],
          90, 270, fill=GREY, width=max(2, int(3 * s)) * S)
    d.arc([(cx - 11 * s) * S, (cy - 17 * s) * S, (cx + 15 * s) * S, (cy + 9 * s) * S],
          180, 360, fill=GREY, width=max(2, int(3 * s)) * S)
    d.arc([(cx + 3 * s) * S, (cy - 6 * s) * S, (cx + 21 * s) * S, (cy + 12 * s) * S],
          270, 90, fill=GREY, width=max(2, int(3 * s)) * S)
    d.line([(cx - 19 * s) * S, (cy + 13 * s) * S, (cx + 21 * s) * S, (cy + 13 * s) * S],
           fill=GREY, width=max(2, int(3 * s)) * S)

cloud_icon(rain_cx, 402, scale=0.95)

# below BB ring: bolt icon
pts = [(4, -14), (-8, 3), (-1, 3), (-4, 15), (9, -4), (1, -4)]
d.polygon([((bb_cx + px) * S, (402 + py) * S) for px, py in pts], outline=GREY, width=2*S)

import os
out = os.environ.get("OUT", "/home/hatch/workspace/your_files/fenix-faceit/preview-minimalring-v11.png")
img.save(out)
print(out)
