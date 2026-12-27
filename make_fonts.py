#!/usr/bin/env python3
"""Generate Connect IQ bitmap fonts (.fnt + .png atlas) from
fonts/Comfortaa.ttf (Comfortaa Bold, OFL) for the glyphs the face
uses. BMFont text format, matching the SDK Analog sample.

Atlas PNGs are RGBA with glyph coverage in ALL four channels
(R=G=B=A=coverage), rendered at 2x and downscaled. Per SDK docs
the font converter defaults to 1-bit fonts; fonts.xml must set
antialias="true" or edges are jagged on device (v15 bug). Coverage
only in alpha is also ignored by monkeyc (reads colour channels).

Metrics are normalized so lineHeight == digit (cap) height and
base == lineHeight: TEXT_JUSTIFY_VCENTER then centers the digits
themselves, matching the v8 preview coordinates.
"""
from PIL import Image, ImageDraw, ImageFont
import os

CHARS = "0123456789:%k.-/"
SIZES = {128: "Comfort128", 40: "Comfort40",
         30: "Comfort30", 22: "Comfort22", 16: "Comfort16"}
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                   "resources", "fonts")
TTF = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                   "fonts", "Comfortaa.ttf")
PAD = 2


SS = 2  # supersampling factor


def render_glyph(font, font_ss, ch):
    """Return (ink_image, xoffset, yoffset, xadvance) with yoffset
    measured from the digit top. Ink rendered at SSx, downscaled."""
    probe = ImageDraw.Draw(Image.new("L", (8, 8)))
    digit_top = probe.textbbox((0, 0), "8", font=font, anchor="ls")[1]
    box = probe.textbbox((0, 0), ch, font=font, anchor="ls")
    w = max(1, box[2] - box[0])
    h = max(1, box[3] - box[1])
    box_ss = probe.textbbox((0, 0), ch, font=font_ss, anchor="ls")
    img = Image.new("L", ((w + 2 * PAD) * SS, (h + 2 * PAD) * SS), 0)
    d = ImageDraw.Draw(img)
    d.text(((PAD - box[0]) * SS, (PAD - box[1]) * SS), ch,
           font=font_ss, fill=255, anchor="ls")
    ink = img.crop((PAD * SS, PAD * SS, (PAD + w) * SS, (PAD + h) * SS))
    ink = ink.resize((w, h), Image.LANCZOS)
    return ink, box[0], box[1] - digit_top, round(font.getlength(ch))


def make_font(size, name):
    font = ImageFont.truetype(TTF, size)
    font.set_variation_by_axes([700])  # Comfortaa Bold
    probe = ImageDraw.Draw(Image.new("L", (8, 8)))
    line_height = -probe.textbbox((0, 0), "8", font=font, anchor="ls")[1]
    font_ss = ImageFont.truetype(TTF, size * SS)
    font_ss.set_variation_by_axes([700])
    glyphs = [(ch, render_glyph(font, font_ss, ch)) for ch in CHARS]

    atlas_w = 512 if size > 60 else 256
    x = y = PAD
    row_h = 0
    placed = []
    for ch, (ink, xo, yo, adv) in glyphs:
        if x + ink.width + PAD > atlas_w:
            x = PAD
            y += row_h + PAD
            row_h = 0
        placed.append((ch, ink, xo, yo, adv, x, y))
        x += ink.width + PAD
        row_h = max(row_h, ink.height)
    atlas_h = y + row_h + PAD

    atlas = Image.new("RGBA", (atlas_w, atlas_h), (0, 0, 0, 0))
    for ch, ink, xo, yo, adv, gx, gy in placed:
        rgba = Image.merge("RGBA", (ink, ink, ink, ink))
        atlas.paste(rgba, (gx, gy))
    atlas.save(os.path.join(OUT, name + ".png"))

    lines = [
        f'info face="Comfortaa" size={size} bold=1 italic=0 charset="" '
        f'unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 '
        f'spacing=1,1 outline=0',
        f'common lineHeight={line_height} base={line_height} '
        f'scaleW={atlas_w} scaleH={atlas_h} pages=1 packed=0 '
        f'alphaChnl=1 redChnl=0 greenChnl=0 blueChnl=0',
        f'page id=0 file="{name}.png"',
        f'chars count={len(placed)}',
    ]
    for ch, ink, xo, yo, adv, gx, gy in placed:
        lines.append(
            f'char id={ord(ch)} x={gx} y={gy} width={ink.width} '
            f'height={ink.height} xoffset={xo} yoffset={yo} '
            f'xadvance={adv} page=0 chnl=15')
    with open(os.path.join(OUT, name + ".fnt"), "w") as fh:
        fh.write("\n".join(lines) + "\n")
    print(name, "size", size, "lineHeight", line_height,
          "atlas", atlas_w, "x", atlas_h)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for size, name in SIZES.items():
        make_font(size, name)
