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
  resources/drawables/div_v.png          9x60, pasted at (x-4, 238)
      row-1 vertical divider, 52px fade line y242..294 (v42);
      x follows the module gap, the image itself is fixed
  resources/drawables/div_h_<len>.png    (len+8)x9, len 60..130
      date side fade lines (v42); length varies with the date
      text width, so one image per length, pasted at (x1-4, 100)
  resources/drawables/ring_<pct>.png     101 files, 446x446 at (4, 4)
      outer battery ring per whole percent (v41), transparent,
      deep->bright gradient + 28deg fade tail + feathered edges,
      replicating drawRingArc; one plain drawBitmap per wake
      instead of ~114 solid + 28 fade segments (x3 with feather)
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

v43: medium brushed-metal texture (user picked the middle of
three preview strengths) baked into the time digits, the 101
ring images and the top/bottom plaque backgrounds. Horizontal
row noise +-10 plus per-pixel noise +-5 (8-bit channels) added
at final resolution on top of the unchanged gradient base;
dividers stay smooth. Noise is a deterministic function of
global face coordinates, so the texture is identical across
all 101 ring percentages and lines up between pieces.
"""
from PIL import Image, ImageDraw, ImageFont
import math, os, random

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


_ROW_NOISE = [random.Random(1000 + y).randint(-10, 10)
              for y in range(454)]


def brush_offset(gx, gy):
    """v43 medium brushing: row noise +-10 + pixel noise +-5,
    deterministic in global face coordinates."""
    return _ROW_NOISE[gy % 454] + random.Random(
        gy * 454 + gx).randint(-5, 5)


def brush(img, ox, oy):
    """Add brushed texture to opaque pixels of a final-res image
    whose top-left sits at global (ox, oy). Edge pixels
    (alpha < 200) stay clean, like dither()."""
    px = img.load()
    w, h = img.size
    for j in range(h):
        for i in range(w):
            r, g, b, a = px[i, j]
            if a < 200:
                continue
            n = brush_offset(ox + i, oy + j)
            px[i, j] = (max(0, min(255, r + n)),
                        max(0, min(255, g + n)),
                        max(0, min(255, b + n)), a)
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
    img = brush(dither(sector_image(160, 0, 134, 56, 74, 106)), 160, 0)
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
    # Brush plaque + ticks at final res; lettering stays clean.
    img = brush(dither(big.resize((w, h), Image.LANCZOS)), ox, oy)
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


def make_divider_strips():
    # v42: the last segmented fade lines (date sides, row-1
    # verticals) as paste-able strips. Same fade_line geometry /
    # colours as the code drawing, 8x supersample + dither.
    img = Image.new("RGBA", (9 * SS, 60 * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    fade_line(d, 4, 242, 4, 294, 0, 238)
    dither(img.resize((9, 60), Image.LANCZOS)).save(
        os.path.join(OUT, "div_v.png"))
    print("div_v", (9, 60), "paste at (x-4,238)")
    total = 0
    for length in range(60, 131):
        w = length + 8
        img = Image.new("RGBA", (w * SS, 9 * SS), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        fade_line(d, 44, 104, 44 + length, 104, 40, 100)
        path = os.path.join(OUT, "div_h_%03d.png" % length)
        dither(img.resize((w, 9), Image.LANCZOS)).save(path)
        total += os.path.getsize(path)
    print("div_h_060..div_h_130, each (len+8)x9, total %d bytes"
          % total)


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
    make_divider_strips()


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
                        # Bayer dither (v38) + v43 brushing,
                        # global coords so rows line up across
                        # the four digit cells; clean edges.
                        off = (_BAYER[j % 4][i % 4] + 0.5) / 16.0 - 0.5
                        if cov[i, j] >= 200:
                            off += brush_offset(cx - 46 + i, 146 + j)
                        px[i, j] = (max(0, min(255, round(col[0] + off))),
                                    max(0, min(255, round(col[1] + off))),
                                    max(0, min(255, round(col[2] + off))),
                                    cov[i, j])
            cell.save(os.path.join(
                OUT, "metal_digit_%d_%d.png" % (row, digit)))
    print("metal_digit cells 4x10, each 92x72")


def make_rings():
    """101 ring images, one per battery percent (v41).

    Replicates drawRingArc (gold): centre (227,227), r=220, pen 3
    (band |r-220| <= 1.5), feather bands 1.5 < |r-220| <= 2.5 at
    half colour, start Garmin 80deg clockwise over 340deg x pct,
    solid part deep->bright, last min(28, total) degrees fading
    bright->black. Rendered premultiplied at 8x, BOX-downscaled
    (true area-average AA for the thin band; LANCZOS would ring),
    then unpremultiplied and Bayer-dithered like the other
    statics. Canvas 446x446 at origin (4,4) covers r <= 222.5.
    Only band pixels are computed (numpy), so 101 images take
    well under a minute.
    """
    import numpy as np
    ox = oy = 4
    w = h = 446
    # Band pixel coordinates on the SS grid, in row chunks.
    idx_list, trav_list, cov_list = [], [], []
    for j0 in range(0, h * SS, 512):
        j1 = min(j0 + 512, h * SS)
        ys = oy + (np.arange(j0, j1) + 0.5) / SS
        xs = ox + (np.arange(w * SS) + 0.5) / SS
        dx = xs[None, :] - CX
        dy = CY - ys[:, None]
        r = np.hypot(dx, dy)
        band = np.abs(r - 220.0) <= 2.5
        jj, ii = np.nonzero(band)
        deg = np.degrees(np.arctan2(dy[jj, 0], dx[0, ii])) % 360.0
        idx_list.append((jj + j0) * (w * SS) + ii)
        trav_list.append((80.0 - deg) % 360.0)
        cov_list.append(np.where(np.abs(r[jj, ii] - 220.0) <= 1.5,
                                 1.0, 0.5))
    idx = np.concatenate(idx_list)
    trav = np.concatenate(trav_list)
    cov = np.concatenate(cov_list)
    global _RING_BRUSH
    _RING_BRUSH = np.array(
        [[brush_offset(ox + i, oy + j) for i in range(w)]
         for j in range(h)], dtype=np.int16)
    deep = np.array(DEEP, dtype=np.float64)
    bright = np.array(BRIGHT, dtype=np.float64)
    total_bytes = 0
    for pct in range(101):
        total = 340.0 * pct / 100.0
        fade = min(28.0, total)
        solid = total - fade
        col = np.zeros((len(idx), 3))
        if total > 0:
            in_solid = trav <= solid
            if solid > 0:
                t = np.clip(trav[in_solid] / solid, 0.0, 1.0)
                col[in_solid] = deep + (bright - deep) * t[:, None]
            in_fade = (trav > solid) & (trav <= total)
            if fade > 0:
                t = np.clip((trav[in_fade] - solid) / fade, 0.0, 1.0)
                col[in_fade] = bright * (1.0 - t[:, None])
            live = trav <= total
        else:
            live = np.zeros(len(idx), dtype=bool)
        # Premultiplied SS canvas: rgb = colour x coverage,
        # alpha = coverage, so BOX downscale averages correctly.
        canvas = np.zeros((h * SS, w * SS, 4), dtype=np.uint8)
        flat = canvas.reshape(-1, 4)
        pm = np.clip(col[live] * cov[live, None], 0, 255)
        flat[idx[live], :3] = np.round(pm).astype(np.uint8)
        flat[idx[live], 3] = np.round(255.0 * cov[live]).astype(np.uint8)
        img = Image.fromarray(canvas, "RGBA").resize((w, h), Image.BOX)
        arr = np.asarray(img).astype(np.float64)
        alpha = arr[:, :, 3]
        out = np.zeros_like(arr)
        nz = alpha >= 8
        out[nz, :3] = np.clip(arr[nz, :3] * 255.0 / alpha[nz, None],
                              0, 255)
        out[:, :, 3] = np.where(nz, alpha, 0)
        img = dither(Image.fromarray(np.round(out).astype(np.uint8),
                                     "RGBA").copy())
        arr = np.asarray(img).astype(np.int16)
        opaque = arr[:, :, 3] >= 200
        arr[:, :, :3] = np.clip(
            arr[:, :, :3] + np.where(opaque, _RING_BRUSH, 0)[:, :, None],
            0, 255)
        img = Image.fromarray(arr.astype(np.uint8), "RGBA")
        path = os.path.join(OUT, "ring_%03d.png" % pct)
        img.save(path, optimize=True)
        total_bytes += os.path.getsize(path)
    print("ring_000..ring_100, each 446x446 at (4,4), "
          "total %d bytes" % total_bytes)


if __name__ == "__main__":
    import sys
    os.makedirs(OUT, exist_ok=True)
    if len(sys.argv) > 1 and sys.argv[1] == "ring":
        make_rings()
    elif len(sys.argv) > 1 and sys.argv[1] == "dividers":
        make_dividers()
    else:
        make_top()
        make_bottom()
        make_dividers()
        make_metal_digits()
        make_rings()
