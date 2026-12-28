# Minimal Ring — Fenix 9 Pro 47mm watch face (v43)

v43: medium brushed-metal texture baked into the pre-rendered
images (user picked the middle of three preview strengths:
fine/medium/coarse). Applied to the metallic time digits, the
101 ring images and the top/bottom plaque backgrounds
(static_top/static_bottom; FENIX PRO lettering and dividers
stay smooth). Horizontal row noise +-10 plus per-pixel noise
+-5 (8-bit channels) added at final resolution over the
unchanged gradient base, opaque pixels only so edges stay
clean. Noise is a deterministic function of global face
coordinates (make_static.py brush_offset), so the texture is
identical across all 101 ring percentages (no shimmer as
battery drains) and rows line up across digit cells/plaques.
Regenerated all images with `python3 make_static.py`; divider
PNGs byte-identical. Noise hurts PNG compression: ring PNGs
1,454,221 -> 1,618,894 bytes, .prg 1,660,396 -> 1,990,236
bytes. Not yet device-verified: brushing visibility/strength
on the AMOLED panel, any moire with the pixel grid.

v42: last segmented fade dividers pre-rendered as strips
(make_static.py dividers). Row-1 verticals: one fixed div_v.png
9x60 (52px fade line y242..294) pasted at the module-gap x.
Date side lines: length follows the date text width, so
div_h_060..div_h_130.png, one (len+8)x9 image per length,
cached by length, pasted at (x1-4,100). Same fade geometry /
colours as drawFadeLine, 8x supersample + Bayer dither, plain
drawBitmap only. Non-gold Customize, load failure and
out-of-range length fall back to the retained 48-segment
drawFadeLine (div_status/div_rows bitmaps now gold-gated too).
Segmented divider ops per full update 192 (4 lines x 48) -> 4
pastes; total draw ops roughly ~240 -> ~50. Strip PNGs total
~52KB; .prg 1,574,476 -> 1,660,396 bytes. Not yet
device-verified: strip alignment/edges on device, wake speed.

v41: outer battery ring pre-rendered as 101 PNGs (user asked
for per-percent images, size no object). make_static.py
make_rings() (or `python3 make_static.py ring`, ~25s) writes
resources/drawables/ring_000..ring_100.png, each 446x446
transparent at origin (4,4), replicating drawRingArc gold
exactly: centre (227,227) r=220 pen 3, feather bands at half
colour, start 80deg clockwise 340deg x pct, solid deep->bright,
last 28deg fading bright->black. 8x supersample, premultiplied
BOX downscale (area-average AA, no LANCZOS ringing on the thin
band), Bayer dither. Code rounds battery to whole percent,
caches the loaded bitmap, reloads only on percent change, one
plain drawBitmap per wake (never drawBitmap2, v39). Non-gold
Customize, low-battery red and load failure fall back to the
retained drawRingArc segment drawing. AOD dim arc unchanged.
Draw ops per full update ~550 -> ~130 (ring ~426 -> 1). PNGs
total 1,454,221 bytes; .prg 182,460 -> 1,574,476 bytes.
Offline pixel check (ring_086): start (151,111,31), solid end
bright (255,226,130), tail fades to ~black, nothing past tail.
Not yet device-verified: decoded 446x446 bitmap graphics-pool
memory (~0.8MB if RGBA; load failure falls back safely, but
watch whether metal digits still load), ring/sector seam and
edge fidelity, wake speed.

v40: fix hollow-box weather icon on clear days. The sun-rays
glyph "I" existed in the IconFont atlas (make_icons.py CUSTOM)
and was drawn by drawConditionIcon for clear/fair/mostly-clear
daytime, but was missing from the IconFont filter in fonts.xml,
so the compiler dropped it and the watch rendered the missing-
glyph box (first clear morning since v30 introduced the glyph
layers; night crescent K/L were unaffected). Added "I" to the
filter. Audited every bitmap font (Audio24/30/34/98, LogoFont,
IconFont, SectorFontTop/Bottom): atlas glyphs vs filter now
match exactly for all. Added check_fonts.py, run by build.sh
before compiling, which fails the build on any atlas/filter
mismatch so this class of bug cannot ship again.

v39: emergency fix. On the real device (2026-12-28 00:05 photo)
the v37/v38 metallic digits rendered as giant misplaced "0"s
scattered diagonally, while date/data/static sectors were fine.
Root cause isolated to the single 920x288 metal_digits.png atlas
cropped at draw time via drawBitmap2 :bitmapX/:bitmapY source
rect: the atlas PNG itself is correct (verified cell ink boxes)
and the option keys match the SDK doc, but the device does not
honour the crop for this bitmap. Fix: split the atlas into 40
individual 92x72 cell PNGs (metal_digit_<pos>_<digit>.png, exact
same pixels) drawn with plain drawBitmap at the same origins;
the four displayed cells are cached and reloaded only when a
digit changes. Layout/colours unchanged. Do not re-merge into
an atlas. Awaiting device verification.

v38: finer gradients (user does not care about size). Static
PNGs re-rendered at 8x supersample (was 4x) with float gradient
interpolation + ordered Bayer dithering (+-0.5 LSB, opaque
pixels only) against 8-bit banding; metallic digit ramp dithered
the same way; static divider fade 80 -> 160 segments. Ring arc
steps 10deg -> 3deg (cap 114), fade tail 10 -> 28 steps (~1deg),
dynamic fade dividers 20 -> 48 segments, sector polygon fallback
0.5deg -> 0.25deg slices, metal-digit fallback 36x2px -> 72x1px.
Colours/layout identical to v37 (offline check: metal atlas max
channel diff 1, mean 0.61; bottom plaque mean 0.75, tick edges
sharper). Not yet device-verified (banding on AMOLED, ring draw
cost at 3deg steps).

v37: wake-performance. The static layer and metallic time digits
are pre-rendered PNG images (make_static.py), pasted in one
drawBitmap/drawBitmap2 each instead of redrawn piece by piece on
every wake: top gold sector (static_top.png at 160,0), bottom
plaque + FENIX PRO + flank ticks (static_bottom.png at 96,390),
fixed dividers (div_status.png, div_rows.png), and metallic
digits 0-9 per position (metal_digits.png atlas, cell 92x72,
row = digit position for the Plan B base colour). Colours
replicate the v29 seam-anchored sector gradient and the metallic
ramp formulas exactly; bitmaps use packingFormat="png" +
automaticPalette="false" so gradients are not palette-quantized.
Non-gold Customize colours (and low-battery red top sector) and
any bitmap-load failure fall back to the v36 slice drawing, which
is retained. Dynamic fade lines (date sides, row-1 dividers) drop
40 -> 20 segments; ring arc segments 7deg -> 10deg steps.
Weather/night/moon-phase/complications are cached and refreshed
once a minute, on wake, or on complication callbacks; digit/date
text widths cached. Estimated draw operations per full update
~910 -> ~240. To change static artwork: edit make_static.py,
re-run it, ./build.sh (origins/sizes mirrored in
MinimalRingView.mc). .prg grows 47,724 -> 148,508 bytes (baked
images); not yet device-verified (bitmap colour/alpha fidelity,
graphics-pool memory, wake speed).

v36: top battery restyled to match the bottom plaque — gold
gradient sector fill (black inset removed), iOS-flat battery
icon (black AA outline glyph G redrawn 26x14 + nub, green fill
by %, yellow <30, red <15) and black number, centred as one
group at y=20. Icon shrunk from 30x16 so its top-left corner
clears the sector outer arc (user photo: it pressed on the
arc); even at 100 (groupX=177, corner y13 vs arc edge y~10.7)
there is ~2px clearance, more at 2 digits.

v35: recovery icon redrawn — the arrowhead triangle overlapped
the arc. Now a 270° arc with the gap on the right and the
arrowhead at the top pointing right, base clear of the arc end
(offline enlarged render checked, no overlap). Same cell, size
and gold colour; only IconFont glyph R changed.

v34: FENIX PRO flank ticks re-angled parallel to the arc tangent
at their position (centre r=207, 33.4° from horizontal; the old
24° predated the v31 plaque widening).

v33: EMERGENCY revert of v32 sector glyphs. On device v32 was
completely broken: top/bottom gold sectors gone (only outline
boxes), FENIX lettering invisible (only PRO showed). Cropped
glyphs + PUA ids + offsets do not work on device (fonts.xml
filter also still listed only the v31 glyphs). Back to the v31
mechanism that worked: whole 196x56 canvas glyphs, ordinary
printable-ASCII ids, xoffset/yoffset 0, fixed origin (129,0) /
(129,398). Only densification kept: 64 slices/sector, split
across two fonts sharing one character set (SectorFontTop =
64 top slices + 16 black inset slices, SectorFontBottom = 64
bottom slices) because 144 glyphs exceed one printable-ASCII
set. fonts.xml filters list exactly the glyphs used. Offline
composite bboxes match v31 (top x163..290, bottom x129..324).

v32 (BROKEN on device, superseded by v33): sector gradient
slices densified 16 -> 64 per sector
(user: bottom plaque gradient looked like colour blocks patched
together, time gradient fine). 16 flat setColor slices stepped
~3.25 deg / ~12px per colour on the 52-degree plaque; 64 slices
are ~0.8 deg / ~3px with <= ~3/255 colour steps, below visible
banding. Top sector densified likewise; black inset stays 16
(solid, no gradient). Glyphs cropped to ink bbox with offsets
(PUA ids U+E000 top / U+E100 bottom, make_sectors.py) so the
atlas stays small -- .prg actually shrank 44,796 -> 41,948
bytes. Customize colours + v29 seam-anchored gradient kept.
Draw cost: 144 tiny glyph draws per full update (1/min), nil.

v31: bottom gold plaque widened 251..289 -> 244..296 deg
(7 deg each side, user: F and O of FENIX PRO too tight against
the frame edges; bottom is pure decoration). SectorFont
regenerated for the new geometry (canvas 128x44 -> 196x56,
origins (129,0) top / (129,398) bottom; bottom ink x129..325
vs lettering x140..314), seam-anchored gradient kept, flanking
ticks moved outward clear of the plaque. Top sector unchanged.

v30: full-component resolution / jagged-edge audit (user: logo
frame and battery gold frame have burrs, is resolution low?).
Root cause is NOT resolution: the panel is 454x454 and every
bitmap font atlas already carries true anti-aliased coverage
(251-256 distinct coverage levels, RGBA all channels,
antialias="true", 4x fonts / 8x icons+logo). The burrs were
code-drawn Dc shapes, which have NO anti-aliasing in Connect IQ.

| component | was AA? | v30 fix |
|---|---|---|
| top/bottom gold sectors | no (fillPolygon slices) | SectorFont: 16 pre-rendered coverage slices/sector (make_sectors.py, 8x), setColor per slice keeps Customize + v29 seam-anchored gradient |
| black battery inset | no (2deg polygons) | SectorFont coverage slices, same geometry |
| outer ring arc | no (drawArc pen3) | 1px feather arcs r+-2 in segment colour blended 50% to black |
| battery icon frame | no (rounded rect) | IconFont glyph G coverage outline+nub; fill stays code rect (straight edges inside frame) |
| dividers | axis-aligned, 24 colour steps | 40 steps, smoother fade |
| time digits | yes (Audio98 4x) | metallic slices 18x4px -> 36x2px, less banding |
| date digits / kanji | yes / system font | unchanged (verified) |
| data numbers | yes (Audio34 4x) | unchanged (verified) |
| status/steps/heart/recovery/person-battery icons | yes (IconFont 8x) | unchanged (verified); BB fill rect straight-edged inside AA frame |
| weather icons | no (ellipses/capsules/polygons) | IconFont coverage layers I-X (64x56 cell), same geometry/colours |
| moon phase | no (disc/ellipse/polygon) | 1px mid-gold feather outline r and r+1 |
| FENIX PRO lettering | yes (LogoFont 8x) | unchanged; flanking ticks feathered (dark under-stroke + gold centre) |
| AOD time/date | system fonts | unchanged |

Polygon/code fallbacks kept if a font resource fails to load.


v29: sector/ring joins softened (user: seam too hard). Sector
gradient endpoints are anchored to the ring gradient colour at
each seam angle (position along the 340-degree sweep from the
80-degree start), and inside a smooth multi-stop blend
(seam -> bright at 30% -> mid at 50% -> deep at 70% -> seam,
smoothstep between stops, 0.5-degree slices) keeps the v28
bright-left / deep-right halves while widening the transition
into each seam. Bottom sector ends now meet the ring's mid-gold
instead of jumping from full bright/deep. Ring unchanged.

v28: top/bottom sector gradients now spread deep->bright evenly
over each sector's own angle range (dark and bright halves,
transition at the sector midpoint) instead of mapping by
full-ring angle, which left the battery frame almost all bright
with a dark sliver at the right edge (user feedback). Direction
unchanged: top deep right -> bright left (matching ring start /
tail colours at the seams), bottom bright left -> deep right.
Ring gradient itself unchanged. Sectors drawn in 1-degree slices.

v27: full centre-alignment audit (user: time/data rows looked
off-centre, bluetooth glued to battery frame). Time digits now
sit in equal 80px tabular cells symmetric about x=227, so the
colon and the time grid both centre at any digit combination
(hug-the-colon centred only the colon; whole time drifted by
half the HH/MM width difference). Status row lowered y=54->62
(icon ink tops ~y=46, >=10px clear of battery sector bottom
y=33), date y=104, time centre y=182, data rows y=268/334.
Row 2 module centres derived from text widths so inner edges
sit 42px either side of x=227 (gap centre exact at any digit
count). Recovery icon ink centre corrected -1px (glyph R ink
centre is cell x=17, not 16).

Alignment audit (ink centres, x=227 axis; glyph ink measured
from font atlases, advances = ink for Audiowide digits):

| element | centre x | notes |
|---|---|---|
| battery icon+number group | 227 +-0.5 | group width 40+text, integer rounding |
| alarm icon | 227 | glyph A ink centre = cell 16; bell 175, bluetooth 279.5 |
| date (ink) | 227 | paren bearings trimmed (v26) |
| time colon | 227 | colon cell centred; dots shifted up 9px to digit ink centre |
| time grid | 227 | cells 85/167/287/369; ink span 00:00 x40-414, 11:11 x68-386; ink centre varies <=14px with outer-digit width (digit-shape asymmetry, grid exact) |
| HR module | 227 | steps/recovery centres 104/350, equidistant 123 |
| row1 dividers | gap midpoints | photo values x=177/279; extremes 12.3k/175/100h x=174/279, gaps >=8px |
| row2 gap | 227 exact | inner edges 185/269 at 0%/--, 20%/90, 100%/100; divider x=227 |
| moon | 227 | centre (227,382) r20 |
| FENIX PRO | 227 | LogoFont ink x20-154 in 174 cell, drawn x=140 |

Vertical: battery sector bottom y=33, status ink ~46-75,
date y=104, time ink ~147-217, row1 y=268, rule y=302,
row2 y=334, moon 362-402, logo sector from y~400.

v26: device-photo fixes. Date centred by ink width (fullwidth
paren side bearings ~30% em trimmed, 6px gap) on x=227. Dividers
3px and longer (status 34-74, data rows near full row height,
horizontal rules extended), gradient fade kept, positions still
from module bounds. Battery black background is now a concentric
annular sector inset (76-104 deg, r198-218) inside the gold
74-106 / r194-222 sector -- same shape as its frame, uniform gold
rim, icon+number centred inside.
v25: device-photo fixes. All dividers (status, date sides, data
rows) are 2px gold gradient-fade lines (bright centre, fading to
black at both ends, 24 segments) replacing thin dark 1px rules;
data-row divider x positions are computed from the actual module
bounds each update, so they never cross an icon/digit (checked
12.3k / 175 / 100h / 100% extremes). Top sector widened to
74-106 deg with a black rounded battery slot (x178-276, y7-31);
battery icon (outline+fill+nub, green/yellow<30/red<15) and white
number centred as one group inside it. Font atlases regenerated
at 4x supersampling; steps/heart icons are now anti-aliased
IconFont glyphs (F/H); metallic time uses 18 thin slices with a
gentler highlight (no white blow-out).
v24: black-gold refinement matching the user's reference image.
All digits Audiowide (Audio98 time / Audio34 data / Audio30 date /
Audio24 battery; slashed zero kept). Status row (bell/alarm/
bluetooth) above the date (y=54, gold hairline dividers), date
y=96 with hairlines either side, time centre y=178 with metallic
sliced vertical gold ramp over the left-right Plan B gradient
(10 clip slices per digit; colon breathing, forced 24h). Top
sector: battery icon (green outline+fill, yellow <30, red <15)
left of white number. Bottom sector FENIX PRO with flanking gold
ticks. Row 1 steps/HR/recovery (HR centred x=227, steps/recovery
equidistant 104/350, hairline dividers; recovery = gold circular
arrow IconFont glyph R + hours from Recovery Time complication).
Row 2 weather precipitation / Body Battery with centre divider,
horizontal hairline between rows. Moon phase retained, no
recovery arc. Outer ring thinner (pen 3, r=220), length = battery %.

Custom Connect IQ watch face matching `preview-minimalring-v19d.png`
(render script: `render_v19d.py`, 454x454 layout coordinates).
v20: top/bottom gold sectors are gradient-filled by fixed angle
mapping of the ring gradient (deep 150,110,30 at the ring start,
Garmin 80 deg, brightening clockwise over the 340 deg sweep to
bright 255,226,130 at the tail; independent of battery %; top
sector deep right -> bright left, bottom bright left -> deeper
right, continuous with the ring; Customize colours use derived
deep/bright). Top sector holds a hollow battery slot
(x194-260, y11-27, dark bed 20,30,20): fill width by battery %
(green 60,210,90, yellow <30%, red <15%), white Comfort16 number
centred with thin black outline, bolt removed. Bell logic
unchanged (notificationCount>0, no badge).
v19: Body Battery icon is a person-battery (round head + rounded
battery body; fill height maps BB 5-100, empty when null) instead
of the arms-up figure, which was too small to read. Status icons
(bell/alarm/bluetooth + inactive slash) and the person-battery
frame are anti-aliased bitmap-font glyphs (IconFont,
`make_icons.py`: B/A/T/S/E, cell 32x48, drawn via setColor white
active / grey inactive / blue BB) instead of code-drawn shapes,
whose edges were jagged on device. Steps/heart/weather icons are
still code-drawn.
v18: all golds brightened (gradient deep 150,110,30 -> sector/mid
232,195,80 -> bright 255,226,130; Customize Gold palette value is
now 232,195,80); moon dark side lightened to 120,95,45 so it no
longer blends into the black background. Time digits hug the colon
with equal ~10px gaps (tabular cells removed; colon still x=227,
breathing), forced 24-hour regardless of the system setting, time
centre moved up to y=150. Three fixed status icons under the time
(y=222, spacing 40, alarm at x=227): bell (notificationCount>0),
alarm clock (alarmCount>0), bluetooth (phoneConnected) — always
drawn, white when active, grey (90,90,90) with a slash when not.
Data rows compacted (steps/HR y=264, precipitation/Body Battery
y=326, spacing 62) with a fixed centre divide: left module number
right-aligns ending x=209, right module starts x=245, so the
inter-module gap centres on x=227 aligned with colon, middle
status icon and moon; left icon follows its number width. Night
weather crescent+stars kept inside the icon slot (stars end by
iconCx+18, number at iconCx+28).
v17: bottom small rings removed — two icon+number data rows instead
(Comfortaa 40, numbers tinted to their icon colour: steps light
green, heart red, precipitation light blue, Body Battery blue).
Time is a strong-contrast gold gradient, bright left -> mid gold
centre -> deep gold right, applied per digit (Monkey C text is
single-colour; colon takes the centre gold and breathes to the
deep gold). The outer battery ring uses the same gradient family:
deep clockwise brightening to bright, last ~28 deg fading into
black. No grey track, no gauge ticks, no hairline.
Gold moon phase above the logo (centre 227,382, r=20; lit
255,226,130, dark 120,95,45), computed from date on each update
(synodic month 29.53059 d from new moon 2000-01-06 18:14 UTC;
waxing lit right, waning lit left; not drawn in AOD).
v15: rounded Comfortaa Bold font everywhere (tabular-cell time so
the colon and the whole HH:MM group are both dead center, colon ink
shifted up 17px), white date, gold annular-sector extensions that
are one piece with the outer ring (outer arc = ring outer edge
r=222, inner arc concentric, radial sides; sampled fillPolygon):
top sector (20 deg, inner r=194) engraved with the battery number
+ a small bolt directly on the gold (no battery box, no % sign;
group centered for any digit count), bottom sector (38 deg, inner
r=194) engraved with FENIX PRO arc lettering in Michroma
(stroke-boldened, PRO bolder; FENIX black, PRO white). Since
Monkey C cannot rotate text, `make_logo.py` pre-renders the
lettering as an anti-aliased bitmap FONT (glyph F = FENIX part,
P = PRO part) drawn via setColor. Sectors follow the Customize ring color (top also
follows low-battery red); engraved glyphs stay black/white.
Flat vivid iOS-rounded weather icons (wide flat clouds, capsule
rain/fog/sun-ray lines, big snowflake for snow; moon at night when
clear, rain icon at night when raining). No seconds digits;
HH:MM is truly centered. Pure black background.

- Outer ring (r=219): watch battery, gold arc clockwise from the
  top sector's right end, length = battery % of the remaining
  340 deg. Matching sector at 6 o'clock: FENIX PRO, gold moon
  phase just above it.
- Date `MM/DD（曜）` with hardcoded Japanese weekday kanji
  (日月火水木金土). Digits/slash in the custom font, kanji in the
  system font.
- Huge HH:MM, digits hugging the centred colon with equal gaps,
  forced 24-hour, gold gradient (fixed; Customize dataColor no
  longer affects the time or the tinted data numbers). The colon
  breathes while awake. Status icons (bell/alarm/bluetooth) sit
  under the time, white active / grey+slash inactive.
- Data rows: steps (k format: 8432 -> 8.4k) / heart rate;
  precipitation % with weather condition icon / Body Battery with
  blue person-battery icon (fill height = BB value). No
  temperature text anywhere.

Font: Comfortaa Bold (OFL, `fonts/Comfortaa.ttf`, variable font
instanced at weight 700 in the generator) embedded as Connect IQ
bitmap fonts for digits/symbols at sizes 128/40/30/22.
Regenerate with `python3 make_fonts.py` (writes `resources/fonts/`),
`python3 make_logo.py` (arc lettering font) and
`python3 make_icons.py` (status / person-battery icon font). Font atlases are
RGBA with coverage in all four channels, rendered 2x and
downscaled; `fonts.xml` sets antialias="true" on every font --
without it the resource compiler quantizes glyphs to 1-bit and
edges are jagged on device (SDK Resources doc; v15 bug).

## Install (Windows)
1. Download `MinimalRing.prg`.
2. Connect the watch by USB. Open This PC -> Fenix -> Internal Storage
   -> GARMIN -> APPS.
3. Copy `MinimalRing.prg` directly into APPS (no subfolder).
4. Safely disconnect. On the watch: hold UP (middle-left) -> Watch Face
   -> select "Minimal Ring". The .prg may disappear from APPS after
   install; that is normal.

## Colors (adjustable on the watch, no rebuild needed)
Hold UP -> Watch Face -> Minimal Ring -> Customize:
- Ring color: tap to cycle White / Light grey / Green / Blue / Cyan /
  Yellow / Orange / Red / Gold (default Gold on first install)
- Data color: same palette (default White)
- Red ring under 20%: toggle (default off; applies to the outer ring)
Sideloaded faces have no phone settings screen; Customize on the watch
is the settings route. Choices persist on the watch, so if v1 was
installed and colors were changed there, the stored choice carries over.

## Notes / limitations
- Weather comes from Toybox.Weather cached data (Garmin Connect/phone
  sync): `CurrentConditions.precipitationChance` + `condition`, with
  today's `DailyForecast` as fallback. No data -> `--%`, cloud icon.
  Freshness follows the phone sync.
- Night is determined from `Weather.getSunrise/getSunset` at the
  weather observation location when available, else hour < 6 or >= 18.
- Body Battery and heart rate come from the Complications API
  (heart-rate fallback: activity info only).
  Null Body Battery -> `--`.
- Low-power/AOD: dim time + date shifted each minute for burn-in
  protection, plus a very dim static gold battery arc (width 3).
  No ticks/small rings; colon steady. No seconds digits anywhere
  (removed in v12; a stored showSeconds property from older installs
  is simply ignored).
- Ring gradient derives from the Customize ring color (deep =
  scaled down 55% to black, bright = scaled up 45% to white; gold
  uses exact deep (150,110,30) / bright (255,226,130));
  tip fades into black. Time gradient is fixed gold regardless of
  Customize colours. Arc is segmented (<=48 solid + 12 fade).
- Built with Connect IQ SDK 9.3.1 + a reconstructed fenix9pro47mm
  device profile (part number 006-B4953-00, CIQ 6.0.3) because official
  device profiles require a Garmin developer login. Compile verified
  (release build + typecheck level 2, warnings only on guarded
  null checks); simulator/real-device rendering not verified.
- Rebuild: ./build.sh (uses ./toolchain JDK + SDK, developer_key.der).
  Output goes to ~/workspace/your_files/fenix-faceit/MinimalRing.prg.

## Debug notes (2026-12-25, first on-device install showed IQ!)

- Most likely cause found in audit: the manifest declared the
  `SensorHistory` permission, which the SDK permission table does not
  allow for watch faces (widget/app/data-field only), and the code
  imported Toybox.SensorHistory for the heart-rate fallback. Removed
  both the permission and the SensorHistory usage.
- Also hardened: manifest languages reduced to eng only (no jpn/zhs
  string resources existed); each bitmap font loads in its own
  try/catch with system-font fallback in draw code; onUpdate has a
  top-level try/catch that falls back to a plain system-font time
  instead of the IQ! screen; weekday index guarded.
- Checked and cleared: product id fenix9pro47mm / part number
  006-B4953-00 / CIQ 6.0.3 match official SDK values; minApiLevel
  4.2.0 matches Complications API; Weather.getSunrise/getSunset and
  precipitationChance signatures correct and null-guarded; memory
  (128KB heap, fonts in 3MiB graphics pool) is ample for this face.
- Diagnostic build: diag/ -> MinimalRingDiag.prg (system fonts, no
  permissions, no weather/complications). If Diag loads but the full
  face does not, fault is in full-face features (fonts/complications/
  weather); if Diag also shows IQ!, fault is device/profile/install
  level (wrong product target, corrupt copy, firmware issue).
- Still not verified on a real device or simulator.

### CIQ_LOG analysis (2026-12-25 14:30-14:32Z crashes) — actual root cause

- Log: Unexpected Type Error / Failed invoking <symbol>, stack PCs
  0x10001c63 / 0x10001c0b / 0x10001b77, firmware 8.26, CIQ 6.0.4.
  Mapped via release-build debug.xml (monkeyc -r -g): the PCs land in
  Settings.colorIndex (Application.Properties.getValue call) <-
  Settings.dataColor <- drawFace. Same PCs in all 4 crashes = same
  build (v12; the SensorHistory fix alone would not have cured this).
- Root cause: properties.xml and settings.xml used a `<resources>`
  root element. The compiler silently ignores them (correct roots are
  `<properties>` / `<settings>`, per SDK watchface/settings template),
  so the app shipped with ZERO defined properties. Per Garmin forum
  bug reports, Properties.getValue() on an app with no properties
  defined throws an uncatchable "Unexpected Type Error / Failed
  invoking <symbol>" VM crash — try/catch does not help. Evidence:
  old .prg contained each property key string once (code literal
  only); fixed .prg contains them 3x (code + properties + settings).
- Fix: correct root elements; properties.xml moved to
  resources/properties/properties.xml. Also hardened all system-API
  value handling (complications, weather fields, steps, heart rate,
  Gregorian fields) through a numOrNull() Number/Float/Double check
  instead of blind `as` casts; SettingsMenu id type guard;
  onPartialUpdate wrapped in try/catch; ring color defaults to gold
  even if a property read fails.
- Rebuilt MinimalRing.prg 31,884 bytes, BUILD SUCCESSFUL, typecheck 2
  warnings only. Compile-verified only; on-device result pending.

### Body Battery "--" on device (2026-12-25)

- Face works on device (fw 8.26) after properties fix; precipitation
  % shows, Body Battery ring showed "--".
- Audit: code path is correct per SDK 9.3.1 docs —
  COMPLICATION_TYPE_BODY_BATTERY (23, API 4.2.0), value documented as
  Number or null, ComplicationSubscriber permission present,
  subscribeToUpdates + change callback registered in onShow,
  getComplication + numOrNull handling. HR uses the same pattern.
- Most likely explanation: fresh watch (bought same day) has no Body
  Battery value yet — Garmin needs wear/HRV data and typically a
  night of sleep before Body Battery populates; the complication
  legitimately returns null until then. Check the watch's own Body
  Battery glance: if it also shows "--", it is a data issue, not the
  face.
- Hardening applied anyway: refreshComplications() now also runs on
  every onUpdate (not only onShow/callback) so a value appearing
  later cannot stay stuck at "--"; numOrNull also accepts numeric
  strings. Rebuilt 31,916 bytes, BUILD SUCCESSFUL.

### Date kanji size + outer tick weight (2026-12-25)

- On device the weekday kanji （金） rendered much larger than the
  Chakra30 date digits (21px ink height): it used FONT_SMALL.
  drawDate now picks the kanji system font adaptively
  (FONT_XTINY/FONT_TINY/FONT_SMALL) by measured getFontHeight,
  estimating CJK ink at ~0.75 x font height and penalizing oversize,
  so the kanji ends up the same size as or slightly smaller than the
  digits; both segments stay center-aligned on y=70 and centered as
  one unit. Fallback (no bitmap font) and AOD date use FONT_TINY
  (AOD date is a single system font, so digits/kanji already match).
- Outer battery-ring gauge ticks were too thin vs the small-ring
  ticks: now pen width 3, r209..216 (length 7, was width 2,
  r211..216), color brightened 0x5A5A5A -> 0x6E6E6E to match the
  small ticks. Small-ring ticks unchanged (width 2, r38..42).
- Rebuilt MinimalRing.prg 32,108 bytes, BUILD SUCCESSFUL,
  typecheck 2 warnings only (pre-existing guarded-null class).
  Compile-verified only; on-device result pending.

### Solid filled icons (2026-12-25)

- On device the outline footprint/heart icons looked washed out.
  All icons are now solid grey fill (same grey, same geometry):
  footprint, heart, Body Battery bolt, and weather icons (cloud body
  as a clipped union of discs with flat base, sun disc, crescent moon
  as a grey disc with black offset cutout, thunderstorm bolt and snow
  dots filled; rain lines, fog lines and sun rays remain strokes).
- Rebuilt MinimalRing.prg 31,980 bytes, BUILD SUCCESSFUL.
  Compile-verified only; on-device result pending.
