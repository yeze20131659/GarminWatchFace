#!/usr/bin/env python3
"""Pre-render the static layer + metallic time digits as PNG images.

v37 wake-performance: the gold sectors (128 slice glyphs), fixed
dividers (3 fade lines x 40 segments) and metallic time digits
(4 digits x 36 clip slices) used to be redrawn piece by piece on
every wake. They are now baked into bitmap resources and pasted
in one drawBitmap each:

  resources/drawables/static_top.png     134x56  at (160, 0)
      top gold sector, seam-anchored gradient (v29 formula)
  resources/drawables/static_bottom.png  262x64  at (96, 390)
      bottom gold plaque + FENIX PRO lettering + flank ticks
  resources/drawables/div_status.png     58x44   at (198, 40)
      status-icon vertical fade dividers x=201/253, y42..82
  resources/drawables/div_rows.png       374x58  at (40, 298)
      row rule y=302 x44..410 + row-2 divider x=227 y312..352
  resources/drawables/metal_digit_<pos>_<digit>.png   40 files
      4 positions (centres x=85/167/287/369) x 10 digits, each
      cell 92x72, vertical metallic ramp over the Plan B base
      colour of that position; drawn with plain drawBitmap at
      (centre-46, 146). v39: do NOT merge into one atlas cropped
      via drawBitmap2 -- that rendered as giant misplaced digits
      on the real device (2026-12-28) despite a correct atlas.

To change the static artwork: edit the geometry/colours here,
re-run `python3 make_static.py`, then ./build.sh. No Monkey C
change needed unless origins/sizes change (they are mirrored in
MinimalRingView.mc drawOuterRing/drawLogoSector/drawStatusIcons/
drawDataRows/drawTime).

Colours replicate the Monkey C formulas exactly (lerpColor,
ringSeamColor, sectorGradientColor, timeGradientColor and the
drawMetalDigit ramp), rendered at 8x and downscaled for AA edges, with ordered
Bayer dithering on gradient areas to break up 8-bit banding (v38).
The bitmaps are declared packingFormat="png" automaticPalette=
"false" in drawables.xml so gradients are not palette-quantized.
Non-gold Customize colours fall back to the old slice drawing.
"""
from PIL import Image, ImageDraw, ImageFont
import math, os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "resources", "drawables")
SS = 8  # v38: 8x supersample (was 4x) + Bayer dither
CX = CY = 227

GOLD = (232, 195, 80)
DEEP = (150, 110, 30)
BRIGHT = (255, 226, 130)


def lerp(c1, c2, t):
    return tuple(round(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))


def lerp_f(c1, c2, t):
    return tuple(c1[i] + (c2[i] - c1[i]) * t for i in range(3))


_BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def dither(img):
    """Ordered Bayer dither +-0.5 LSB on opaque pixels (v38).

    Breaks visible banding steps in the gold gradients on the
    AMOLED panel without changing average colour. Edge pixels
    (alpha < 200) are left alone to avoid speckle.
    """
    px = img.load()
    w, h = img.size
    for j in range(h):
        for i in range(w):
            r, g, b, a = px[i, j]
            if a < 200:
                continue
            off = (_BAYER[j % 4][i % 4] + 0.5) / 16.0 - 0.5
            px[i, j] = (max(0, min(255, round(r + off))),
                        max(0, min(255, round(g + off))),
                        max(0, min(255, round(b + off))), a)
    return img


def ring_seam_color(deg):
    traveled = 80.0 - deg
    while traveled < 0.0:
        traveled += 360.0
    t = min(traveled / 340.0, 1.0)
    return lerp_f(DEEP, BRIGHT, t)


def sector_color(u, seam_bright, seam_deep):
    mid = lerp_f(DEEP, BRIGHT, 0.5)
    if u < 0.3:
        c1, c2, t = seam_bright, BRIGHT, u / 0.3
    elif u < 0.5:
        c1, c2, t = BRIGHT, mid, (u - 0.3) / 0.2
    elif u < 0.7:
        c1, c2, t = mid, DEEP, (u - 0.5) / 0.2
    else:
        c1, c2, t = DEEP, seam_deep, (u - 0.7) / 0.3
    t = t * t * (3.0 - 2.0 * t)
    return lerp_f(c1, c2, t)


def sector_image(ox, oy, w, h, deg0, deg1):
    """Annular sector r194..222, Garmin angles, gradient per v29."""
    img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    px = img.load()
    seam_bright = ring_seam_color(deg1 if deg0 < 180 else deg0)
    seam_deep = ring_seam_color(deg0 if deg0 < 180 else deg1)
    for j in range(h * SS):
        y = oy + (j + 0.5) / SS
        for i in range(w * SS):
            x = ox + (i + 0.5) / SS
            dx, dy = x - CX, CY - y
            r = math.hypot(dx, dy)
            if r < 194 or r > 222:
                continue
            deg = math.degrees(math.atan2(dy, dx)) % 360.0
            if deg < deg0 or deg > deg1:
                continue
            f = (deg - deg0) / (deg1 - deg0)
            u = 1.0 - f if deg0 < 180 else f
            c = sector_color(u, seam_bright, seam_deep)
            px[i, j] = (round(c[0]), round(c[1]), round(c[2]), 255)
    return img.resize((w, h), Image.LANCZOS)


def fade_line(d, x1, y1, x2, y2, ox, oy):
    """3px gold line, brightest centre fading to black ends (v25)."""
    segs = 160  # v38
    for i in range(segs):
        t0, t1 = i / segs, (i + 1) / segs
        mid = (t0 + t1) / 2.0
        glow = 1.0 - abs(mid - 0.5) * 2.0
        col = lerp((0, 0, 0), GOLD, glow * glow) + (255,)
        d.line([((x1 + (x2 - x1) * t0) - ox) * SS,
                ((y1 + (y2 - y1) * t0) - oy) * SS,
                ((x1 + (x2 - x1) * t1) - ox) * SS,
                ((y1 + (y2 - y1) * t1) - oy) * SS],
               fill=col, width=3 * SS)


def make_top():
    img = dither(sector_image(160, 0, 134, 56, 74, 106))
    img.save(os.path.join(OUT, "static_top.png"))
    print("static_top", img.size, "at (160,0)")


def make_bottom():
    ox, oy, w, h = 96, 390, 262, 64
    img = sector_image(ox, oy, w, h, 244, 296)
    big = img.resize((w * SS, h * SS), Image.NEAREST)
    d = ImageDraw.Draw(big)
    # Flank ticks (v34 tangent angle), feathered under-stroke + centre.
    for pts, width, col in [
            ([(105, 394), (121, 406)], 4, lerp(GOLD, (0, 0, 0), 0.55)),
            ([(349, 394), (333, 406)], 4, lerp(GOLD, (0, 0, 0), 0.55)),
            ([(105, 394), (121, 406)], 2, GOLD),
            ([(349, 394), (333, 406)], 2, GOLD)]:
        d.line([((x - ox) * SS, (y - oy) * SS) for x, y in pts],
               fill=col + (255,), width=width * SS)
    img = dither(big.resize((w, h), Image.LANCZOS))
    # FENIX PRO lettering from the LogoFont coverage atlas:
    # F glyph black, P glyph white, drawn at (140,400) on device.
    logo = Image.open(os.path.join(HERE, "resources", "fonts",
                                   "LogoFont.png")).convert("RGBA")
    for gx, col in [(0, (0, 0, 0)), (176, (255, 255, 255))]:
        cov = logo.crop((gx, 0, gx + 174, 54)).split()[3]
        layer = Image.new("RGBA", (174, 54), col + (255,))
        layer.putalpha(cov)
        img.alpha_composite(layer, (140 - ox, 400 - oy))
    img.save(os.path.join(OUT, "static_bottom.png"))
    print("static_bottom", img.size, "at (96,390)")


def make_dividers():
    ox, oy, w, h = 198, 40, 58, 44
    img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    fade_line(d, 201, 42, 201, 82, ox, oy)
    fade_line(d, 253, 42, 253, 82, ox, oy)
    dither(img.resize((w, h), Image.LANCZOS)).save(
        os.path.join(OUT, "div_status.png"))
    print("div_status", (w, h), "at (198,40)")

    ox, oy, w, h = 40, 298, 374, 58
    img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    fade_line(d, 44, 302, 410, 302, ox, oy)
    fade_line(d, 227, 312, 227, 352, ox, oy)
    dither(img.resize((w, h), Image.LANCZOS)).save(
        os.path.join(OUT, "div_rows.png"))
    print("div_rows", (w, h), "at (40,298)")


def time_gradient_color(x):
    t = x / 454.0
    if t < 0.5:
        return lerp(BRIGHT, GOLD, t * 2.0)
    return lerp(GOLD, DEEP, (t - 0.5) * 2.0)


def metal_ramp(base, t):
    if t < 0.35:
        return lerp_f(lerp_f(base, (255, 243, 196), 0.35),
                      lerp_f(base, (255, 255, 255), 0.08), t / 0.35)
    if t < 0.6:
        return lerp_f(lerp_f(base, (255, 255, 255), 0.08),
                      base, (t - 0.35) / 0.25)
    return lerp_f(base, (110, 78, 18), (t - 0.6) / 0.4)


def make_metal_digits():
    cell_w, cell_h = 92, 72
    centers = [85, 167, 287, 369]
    font = ImageFont.truetype(os.path.join(HERE, "fonts",
                                           "Audiowide.ttf"), 98)
    font_ss = ImageFont.truetype(os.path.join(HERE, "fonts",
                                              "Audiowide.ttf"), 98 * SS)
    probe = ImageDraw.Draw(Image.new("L", (8, 8)))
    digit_top = probe.textbbox((0, 0), "8", font=font, anchor="ls")[1]
    for row, cx in enumerate(centers):
        base = time_gradient_color(cx)
        for digit in range(10):
            ch = str(digit)
            adv = round(font.getlength(ch))
            box = probe.textbbox((0, 0), ch, font=font, anchor="ls")
            # Ink at SSx, positioned as drawText CENTER/VCENTER at
            # (cx,182) with cell origin (cx-46,146): advance centred
            # horizontally, digit ink (69px) centred vertically.
            ink = Image.new("L", (cell_w * SS, cell_h * SS), 0)
            d = ImageDraw.Draw(ink)
            x0 = (cell_w - adv) / 2.0
            y0 = (cell_h - 69) / 2.0 - (box[1] - digit_top)
            d.text(((x0 - box[0]) * SS, (y0 - box[1]) * SS), ch,
                   font=font_ss, fill=255, anchor="ls")
            ink = ink.resize((cell_w, cell_h), Image.LANCZOS)
            cell = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
            px = cell.load()
            cov = ink.load()
            for j in range(cell_h):
                col = metal_ramp(base, j / (cell_h - 1.0))
                for i in range(cell_w):
                    if cov[i, j]:
                        # Bayer dither on the ramp (v38 anti-banding)
                        off = (_BAYER[j % 4][i % 4] + 0.5) / 16.0 - 0.5
                        px[i, j] = (max(0, min(255, round(col[0] + off))),
                                    max(0, min(255, round(col[1] + off))),
                                    max(0, min(255, round(col[2] + off))),
                                    cov[i, j])
            cell.save(os.path.join(
                OUT, "metal_digit_%d_%d.png" % (row, digit)))
    print("metal_digit cells 4x10, each 92x72")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    make_top()
    make_bottom()
    make_dividers()
    make_metal_digits()
