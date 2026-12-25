#!/usr/bin/env python3
"""Render a preview approximating MinimalRingView.mc layout (454x454, x3)."""
from PIL import Image, ImageDraw, ImageFont
import glob, math

S = 3
W = 454 * S
img = Image.new("RGB", (W, W), (0, 0, 0))
d = ImageDraw.Draw(img)

def font(size, bold=False, cjk=False):
    if cjk:
        pats = ["/usr/share/fonts/**/NotoSansCJK*.ttc",
                "/usr/share/fonts/**/NotoSansJP*.otf",
                "/usr/share/fonts/**/NotoSansSC*.otf"]
        for p in pats:
            hits = glob.glob(p, recursive=True)
            if hits:
                return ImageFont.truetype(hits[0], size * S)
    name = "NotoSans-Bold.ttf" if bold else "NotoSans-Regular.ttf"
    hits = glob.glob(f"/usr/share/fonts/**/{name}", recursive=True)
    if not hits:
        hits = glob.glob("/usr/share/fonts/**/DejaVuSans*.ttf", recursive=True)
    return ImageFont.truetype(hits[0], size * S)

WHITE = (255, 255, 255)
GREY = (190, 190, 190)
DGREY = (158, 158, 158)

def text(x, y, s, f, fill=WHITE, anchor="mm"):
    d.text((x * S, y * S), s, font=f, fill=fill, anchor=anchor)

def tw(s, f):
    return d.textlength(s, font=f) / S

# battery ring with label embedded at 12 o'clock: label occupies ~30deg,
# remaining arc = 86% of the rest, starting right of the label clockwise.
r = 219
label_deg = 30
avail = 360 - label_deg
start = -90 + label_deg / 2
d.arc([(227 - r) * S, (227 - r) * S, (227 + r) * S, (227 + r) * S],
      start=start, end=start + avail * 0.86, fill=WHITE, width=5 * S)

# battery icon + % straddling the ring at top (y=20), black cutout behind
f_small = font(26)
pct = "86%"
total = 30 + 8 + tw(pct, f_small)
x = 227 - total / 2
d.rectangle([(x - 8) * S, 2 * S, (227 + total / 2 + 8) * S, 38 * S],
            fill=(0, 0, 0))
d.rounded_rectangle([x * S, 11 * S, (x + 26) * S, 29 * S], radius=3 * S,
                    outline=WHITE, width=2 * S)
d.rectangle([(x + 28) * S, 16 * S, (x + 31) * S, 24 * S], fill=WHITE)
d.rectangle([(x + 3) * S, 14 * S, (x + 3 + 17) * S, 26 * S], fill=WHITE)
text(x + 38, 20, pct, f_small, anchor="lm")

# date y=72 (moved up, battery no longer takes a row)
text(227, 72, "12月25日 周五", font(30, cjk=True), fill=GREY)

# time cy=178, FONT_NUMBER_HOT ~ 110px tall
f_time = font(118, bold=True)
t = "22:26"
f_sec = font(44, bold=True)
sec_w = tw("05", f_sec)
total = tw(t, f_time) + 10 + sec_w
x = (454 - total) / 2
text(x, 178, t, f_time, anchor="lm")
text(x + tw(t, f_time) + 10, 178 + 34, "05", f_sec, fill=DGREY, anchor="lm")

# weather y=282: cloud icon + 8°  ↑11° ↓3°  雨 20%
f_med = font(38, cjk=True)
f_wsmall = font(30, cjk=True)
parts = [("体感 5°", f_med, WHITE), ("雨 20%", f_wsmall, GREY)]
widths = [tw(s, f) for s, f, _ in parts]
total = 44 + 8 + widths[0] + 26 + widths[1]
x = (454 - total) / 2
cx, cy = x + 22, 282
# cloud outline approx
d.arc([(cx - 19) * S, (cy - 9) * S, (cx + 3) * S, (cy + 13) * S],
      90, 270, fill=WHITE, width=3 * S)
d.arc([(cx - 11) * S, (cy - 17) * S, (cx + 15) * S, (cy + 9) * S],
      180, 360, fill=WHITE, width=3 * S)
d.arc([(cx + 3) * S, (cy - 6) * S, (cx + 21) * S, (cy + 12) * S],
      270, 90, fill=WHITE, width=3 * S)
d.line([(cx - 19) * S, (cy + 13) * S, (cx + 21) * S, (cy + 13) * S],
       fill=WHITE, width=3 * S)
x += 52
for (s, f, c), w in zip(parts, widths):
    text(x, 282, s, f, fill=c, anchor="lm")
    x += w + 26

# bottom row y=350 values, icons y=386
cols = [113, 227, 340]
for cx, v in zip(cols, ["8,432", "72", "78"]):
    text(cx, 350, v, f_med)
# steps icon
cx, cy = cols[0], 386
for dx, dy in [(-7, -4), (7, 2)]:
    d.ellipse([(cx + dx - 5) * S, (cy + dy - 9) * S,
               (cx + dx + 5) * S, (cy + dy + 9) * S], fill=GREY)
    d.ellipse([(cx + dx - 4) * S, (cy + dy + 13) * S,
               (cx + dx + 4) * S, (cy + dy + 21) * S], fill=GREY)
# heart icon
cx, cy = cols[1], 386
for dx in (-6, 6):
    d.ellipse([(cx + dx - 7) * S, (cy - 11) * S,
               (cx + dx + 7) * S, (cy + 3) * S], fill=GREY)
d.polygon([((cx - 12) * S, (cy - 1) * S), ((cx + 12) * S, (cy - 1) * S),
           (cx * S, (cy + 14) * S)], fill=GREY)
# bolt icon
cx, cy = cols[2], 386
pts = [(4, -14), (-8, 3), (-1, 3), (-4, 15), (9, -4), (1, -4)]
d.polygon([((cx + px) * S, (cy + py) * S) for px, py in pts], fill=GREY)

out = "/home/hatch/workspace/your_files/fenix-faceit/preview-minimalring-v2.png"
img.save(out)
print(out)
