#!/usr/bin/env python3
"""Fail the build if any bitmap-font glyph is missing from the
fonts.xml filter (the compiler silently drops unlisted glyphs and
the watch renders a hollow box instead — v40 sun-rays bug) or if
the filter lists glyphs the atlas does not contain."""
import re
import sys
from pathlib import Path

root = Path(__file__).parent
xml = (root / "resources/fonts/fonts.xml").read_text()
fonts = re.findall(r'id="(\w+)" filename="([^"]+)" filter="([^"]*)"', xml)
bad = False
for name, filename, filt in fonts:
    fnt = (root / "resources/fonts" / filename).read_text()
    atlas = "".join(chr(int(i)) for i in re.findall(r"^char id=(\d+)", fnt, re.M))
    missing = "".join(c for c in atlas if c not in filt)
    extra = "".join(c for c in filt if c not in atlas)
    if missing or extra:
        bad = True
        print(f"{name}: glyphs in atlas but not filter: {missing!r}; "
              f"in filter but not atlas: {extra!r}", file=sys.stderr)
if bad:
    sys.exit(1)
print(f"font glyph check OK ({len(fonts)} fonts)")
