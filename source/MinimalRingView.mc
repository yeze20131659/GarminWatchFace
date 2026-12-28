import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;
import Toybox.Weather;

// MinimalRing v42: last segmented fade dividers (date side
// lines, row-1 verticals) pre-rendered as strips (make_static.py
// dividers): div_v.png fixed 52px vertical pasted at the module-
// gap x, div_h_<len>.png per length 60..130 for the date lines
// (length follows date text width), cached by length. Plain
// drawBitmap; non-gold Customize and load failure fall back to
// drawFadeLine segment drawing (also for div_status/div_rows).
// v41: outer battery ring pre-rendered as 101 PNGs
// (ring_000..ring_100, make_static.py), one plain drawBitmap per
// wake instead of ~114 solid + 28 fade arc segments x3 with
// feather strokes. Gold only; non-gold Customize, low-battery
// red and bitmap-load failure fall back to drawRingArc.
// v40: sun-rays glyph I added to IconFont filter (hollow box).
// v39: emergency fix -- metallic digits split from
// one 920x288 atlas (drawBitmap2 source-rect crop, which rendered
// as giant misplaced digits on the real device, 2026-12-28 photo)
// into 40 individual 92x72 cell bitmaps drawn with plain
// drawBitmap, same pixels/positions/colours as v38. The four
// current cells are cached and reloaded only when a digit changes.
// v38: finer gradients everywhere -- static PNGs
// re-rendered at 8x supersample with Bayer dithering against
// banding, ring arc steps 10deg -> 3deg, fade tail 10 -> 28
// steps, dynamic dividers 20 -> 48 segments, sector/metal
// fallbacks densified. Colours/layout unchanged from v37.
// v37: wake-performance. Static layer (gold sectors,
// logo plaque+ticks, fixed dividers) and metallic time digits are
// pre-rendered PNGs (make_static.py) pasted in one drawBitmap /
// drawBitmap2 each, replacing 128 sector slices + 3x40 divider
// segments + 4x36 metal clip slices per wake. Non-gold Customize
// colours and bitmap-load failure fall back to the v36 drawing.
// Weather/night/moon/complications cached, refreshed per minute.
// v36: top battery on gold-filled sector (black
// inset removed, like bottom plaque), iOS-flat black-outline
// icon + black number, icon shrunk clear of the outer arc.
// v35: recovery icon arrowhead clear of arc. v34: logo flank
// ticks parallel to arc tangent
// (33.4 deg at r=207, was stale 24 deg after v31 plaque widening).
// v33: emergency revert of v32 sector glyphs.
// v32 cropped/PUA/offset glyphs vanished on device (sectors
// gone, outline boxes, FENIX invisible). Back to v31 whole-
// canvas glyphs, ordinary ASCII ids, fixed origin; only the
// slice count stays densified 16 -> 64/sector (two fonts,
// SectorFontTop/Bottom, sharing one character set).
// v31: bottom gold plaque widened
// 251..289 -> 244..296 deg so FENIX PRO clears the edges
// (SectorFont regenerated, canvas 196x56); ticks moved out.
// v30: full-component AA audit -- sectors/black
// inset/battery frame/weather as pre-rendered coverage glyphs,
// ring+moon feathered edges, finer divider/metal steps.
// v29: sector gradient endpoints anchored to the ring
// colour at each seam, smooth multi-stop blend inside (deep/bright
// halves kept), so sector/ring joins have no hard colour step.
// v28: sector gradients span each sector's own angle range. v27:
// full centre-alignment audit (see README table):
// tabular time cells so colon AND whole time centre on x=227,
// status row lowered clear of the battery sector, row-2 gap
// centred by construction. v25: device-photo fixes -- gradient-fade 2px gold
// dividers positioned from actual module bounds (v24 fixed lines
// were thin, dark and one crossed the recovery icon), black
// rounded battery slot in a widened top sector with icon+number
// centred inside, 4x-supersampled font atlases, steps/heart as
// anti-aliased IconFont glyphs, finer metallic time slices.
// v24: black-gold refinement matching the user
// reference image: Audiowide digits everywhere, status row above
// the date, hairline dividers, metallic sliced-gradient time,
// battery icon+number in the top sector, steps/HR/recovery row
// with HR centred, moon retained, no recovery arc.
// v20: pure-black minimalist face for Fenix 9 Pro 47mm
// (454x454). Layout follows render_v17c.py (moon) / render_v17b.py.
// v20: top/bottom gold sectors are gradient-filled by fixed angle
// mapping (deep at ring start clockwise to bright at ring tail,
// independent of battery %); top sector holds a hollow battery
// slot (green fill by %, yellow <30, red <15, white number with
// black outline, bolt removed). Layout follows render_v19d.py.
// v19: Body Battery icon is a person-battery (round head + rounded
// battery body, fill height follows the BB value); status icons
// and the person-battery frame are anti-aliased bitmap-font glyphs
// (IconFont, make_icons.py) instead of code-drawn shapes, whose
// edges were jagged on device.
// v18: all golds brightened (deep 150,110,30 / sector+mid 232,195,80
// / bright 255,226,130), moon dark side lightened (120,95,45) so it
// no longer blends into the black background. Time digits hug the
// colon with equal gaps (no tabular cells), forced 24-hour. Three
// fixed status icons under the time (bell/alarm/bluetooth, white
// when active, grey + slash when not). Data rows compacted
// (y=264/326) with a fixed centre divide: left module ends x=209,
// right module starts x=245, gap centre x=227 aligned with colon,
// middle status icon and moon. Night weather crescent+stars kept
// inside the icon slot. Layout follows render_v18f.py.
// v17: bottom small rings removed; two icon+number data rows
// (numbers tinted to their icon colour). Time is a strong-contrast
// gold gradient, bright left -> dark right (Plan B); the outer
// battery ring uses the same gradient family (deep clockwise to
// bright, tip fading into black). No grey track, no gauge ticks,
// no hairline. Gold annular-sector extensions top (battery number
// + bolt engraved) and bottom (FENIX PRO arc lettering) are one
// piece with the ring. Gold moon phase above the logo. Comfortaa
// Bold, white date, breathing colon, flat vivid iOS-rounded
// weather icons.
class MinimalRingView extends WatchUi.WatchFace {

    const GOLD = 0xE8C350; // (232,195,80) v18 brightened sector/mid gold
    const GREY = 0xBEBEBE;
    const WHITE = 0xFFFFFF;
    // v14 flat vivid icon colors (preview-vivid-icons.png).
    const STEP_GREEN = 0x96E6A0; // (150,230,160)
    const HEART_RED = 0xEB3C46;  // (235,60,70)
    const BOLT_YELLOW = 0xFACD32; // (250,205,50)
    const RAIN_BLUE = 0x50A0FF;  // (80,160,255)
    const CLOUD_WHITE = 0xF0F4F8; // (240,244,248)
    const CLOUD_GREY = 0xB9C6D7;  // (185,198,215)
    const STORM_GREY = 0xAFBCCD;  // (175,188,205)
    const SNOW_BLUE = 0xDCF0FF;   // (220,240,255)
    const FOG_GREY = 0xB4C8DC;    // (180,200,220)
    const RAIN_TINT = 0x96C8FF;   // (150,200,255) precipitation number
    const BB_BLUE = 0x5AAAFF;     // (90,170,255) Body Battery
    const MOON_LIT = 0xFFE282;    // (255,226,130)
    const MOON_DARK = 0x785F2D;   // (120,95,45)

    hidden var _sleep as Boolean = false;
    hidden var _bbId as Complications.Id or Null = null;
    hidden var _hrId as Complications.Id or Null = null;
    hidden var _recoveryId as Complications.Id or Null = null;
    hidden var _recoveryMinutes as Number or Null = null;
    hidden var _bodyBattery as Number or Null = null;
    hidden var _heartRate as Number or Null = null;

    // Custom Audiowide bitmap fonts (see make_fonts.py).
    hidden var _fontTime as Graphics.FontType or Null = null;
    hidden var _fontData as Graphics.FontType or Null = null;
    hidden var _fontDate as Graphics.FontType or Null = null;
    hidden var _fontBatt as Graphics.FontType or Null = null;
    hidden var _logo as Graphics.FontType or Null = null;
    hidden var _iconFont as Graphics.FontType or Null = null;
    hidden var _sectorTop as Graphics.FontType or Null = null;
    hidden var _sectorBottom as Graphics.FontType or Null = null;

    // v37 pre-rendered static layer + metallic digits (make_static.py).
    hidden var _staticTop as WatchUi.BitmapResource or Null = null;
    hidden var _staticBottom as WatchUi.BitmapResource or Null = null;
    hidden var _divStatus as WatchUi.BitmapResource or Null = null;
    hidden var _divRows as WatchUi.BitmapResource or Null = null;
    // v42 divider strips: fixed vertical + date-line per length.
    hidden var _divV as WatchUi.BitmapResource or Null = null;
    hidden var _divHIds as Array or Null = null;
    hidden var _divHCache as WatchUi.BitmapResource or Null = null;
    hidden var _divHCacheLen as Number = -1;
    // v39: metallic digit cells, [position][digit] resource ids,
    // plus a 4-slot cache of the currently displayed cells.
    hidden var _metalDigitIds as Array or Null = null;
    hidden var _metalCache as Array = [null, null, null, null];
    hidden var _metalCacheDigit as Array = [-1, -1, -1, -1];
    // v41: ring bitmap per percent, cached; reloaded only when
    // the rounded percent changes. A failed load leaves null
    // (fallback arc drawing) until the percent changes.
    hidden var _ringIds as Array or Null = null;
    hidden var _ringCache as WatchUi.BitmapResource or Null = null;
    hidden var _ringCachePct as Number = -1;

    // v37 caches: refreshed once a minute (or on wake/callback),
    // not recomputed on every full update.
    hidden var _cacheMinute as Number = -1;
    hidden var _forceRefresh as Boolean = true;
    hidden var _weatherCache as Array or Null = null;
    hidden var _nightCache as Boolean or Null = null;
    hidden var _moonDay as Number = -1;
    hidden var _moonPhase as Float = 0.0;
    hidden var _digitWidths as Array or Null = null;
    hidden var _colonWidth as Number = 0;
    hidden var _kanjiFontCache as Graphics.FontType or Null = null;
    hidden var _battTextCache as String = "";
    hidden var _battWidthCache as Number = 0;

    // Colon clip region for the breathing-colon partial update.
    hidden var _colonX as Number = 0;
    hidden var _colonY as Number = 0;
    hidden var _colonW as Number = 0;
    hidden var _colonH as Number = 0;

    function initialize() {
        WatchFace.initialize();
        try {
            _bbId = new Complications.Id(
                Complications.COMPLICATION_TYPE_BODY_BATTERY);
        } catch (e) {
            _bbId = null;
        }
        try {
            _hrId = new Complications.Id(
                Complications.COMPLICATION_TYPE_HEART_RATE);
        } catch (e) {
            _hrId = null;
        }
        try {
            _recoveryId = new Complications.Id(
                Complications.COMPLICATION_TYPE_RECOVERY_TIME);
        } catch (e) {
            _recoveryId = null;
        }
    }

    function onLayout(dc as Graphics.Dc) as Void {
        // Each font loads independently; a failure leaves null and the
        // draw code falls back to system fonts instead of crashing.
        try {
            _fontTime = WatchUi.loadResource($.Rez.Fonts.Audio98)
                as FontResource;
        } catch (e) { _fontTime = null; }
        try {
            _fontData = WatchUi.loadResource($.Rez.Fonts.Audio34)
                as FontResource;
        } catch (e) { _fontData = null; }
        try {
            _fontDate = WatchUi.loadResource($.Rez.Fonts.Audio30)
                as FontResource;
        } catch (e) { _fontDate = null; }
        try {
            _fontBatt = WatchUi.loadResource($.Rez.Fonts.Audio24)
                as FontResource;
        } catch (e) { _fontBatt = null; }
        try {
            _logo = WatchUi.loadResource($.Rez.Fonts.LogoFont)
                as FontResource;
        } catch (e) { _logo = null; }
        try {
            _iconFont = WatchUi.loadResource($.Rez.Fonts.IconFont)
                as FontResource;
        } catch (e) { _iconFont = null; }
        try {
            _sectorTop = WatchUi.loadResource($.Rez.Fonts.SectorFontTop)
                as FontResource;
        } catch (e) { _sectorTop = null; }
        try {
            _sectorBottom = WatchUi.loadResource(
                $.Rez.Fonts.SectorFontBottom) as FontResource;
        } catch (e) { _sectorBottom = null; }
        // Static-layer bitmaps load independently too; any failure
        // leaves null and that piece falls back to code drawing.
        try {
            _staticTop = WatchUi.loadResource($.Rez.Drawables.StaticTop)
                as BitmapResource;
        } catch (e) { _staticTop = null; }
        try {
            _staticBottom = WatchUi.loadResource(
                $.Rez.Drawables.StaticBottom) as BitmapResource;
        } catch (e) { _staticBottom = null; }
        try {
            _divStatus = WatchUi.loadResource($.Rez.Drawables.DivStatus)
                as BitmapResource;
        } catch (e) { _divStatus = null; }
        try {
            _divRows = WatchUi.loadResource($.Rez.Drawables.DivRows)
                as BitmapResource;
        } catch (e) { _divRows = null; }
        try {
            _divV = WatchUi.loadResource($.Rez.Drawables.DivV)
                as BitmapResource;
        } catch (e) { _divV = null; }
    }

    hidden function fontOr(font as Graphics.FontType or Null,
                           fallback as Graphics.FontType)
            as Graphics.FontType {
        return (font != null) ? font : fallback;
    }

    // Numeric-or-null coercion for values coming from system APIs
    // (complications, weather, activity), whose runtime types vary.
    hidden function numOrNull(v as Lang.Object or Null)
            as Number or Null {
        if (v instanceof Lang.Number) {
            return v as Lang.Number;
        }
        if (v instanceof Lang.Float || v instanceof Lang.Double) {
            return (v as Lang.Float).toNumber();
        }
        if (v instanceof Lang.String) {
            // Some complications deliver numeric strings; toNumber()
            // returns null when the string is not a number.
            return (v as Lang.String).toNumber();
        }
        return null;
    }

    function onShow() as Void {
        try {
            Complications.registerComplicationChangeCallback(
                method(:onComplicationChange));
            if (_bbId != null) {
                Complications.subscribeToUpdates(_bbId);
            }
            if (_hrId != null) {
                Complications.subscribeToUpdates(_hrId);
            }
            if (_recoveryId != null) {
                Complications.subscribeToUpdates(_recoveryId);
            }
        } catch (e) {
        }
        refreshComplications();
    }

    function onHide() as Void {
        try {
            Complications.unsubscribeFromAllUpdates();
        } catch (e) {
        }
    }

    function onComplicationChange(id as Complications.Id) as Void {
        refreshComplications();
        WatchUi.requestUpdate();
    }

    hidden function refreshComplications() as Void {
        _bodyBattery = complicationValue(_bbId);
        _heartRate = complicationValue(_hrId);
        // Garmin Recovery Time complication is reported in minutes.
        _recoveryMinutes = complicationValue(_recoveryId);
    }

    hidden function complicationValue(id as Complications.Id or Null)
            as Number or Null {
        if (id == null) {
            return null;
        }
        try {
            var c = Complications.getComplication(id);
            if (c != null) {
                return numOrNull(c.value);
            }
        } catch (e) {
        }
        return null;
    }

    function onEnterSleep() as Void {
        _sleep = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _sleep = false;
        _forceRefresh = true;
        refreshComplications();
        WatchUi.requestUpdate();
    }

    // Per-second partial update: breathing colon in its own small clip.
    // (No seconds digits since v12; HH:MM is truly centered.)
    function onPartialUpdate(dc as Graphics.Dc) as Void {
        if (_sleep) {
            return;
        }
        try {
            if (_colonW > 0) {
                dc.setClip(_colonX, _colonY, _colonW, _colonH);
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
                dc.clear();
                drawColon(dc);
                dc.clearClip();
            }
        } catch (e) {
            try { dc.clearClip(); } catch (e2) { }
        }
    }

    // Colon brightness alternates each second: mid gold (gradient
    // centre) on even seconds, dark bronze on odd.
    hidden function drawColon(dc as Graphics.Dc) as Void {
        var sec = System.getClockTime().sec;
        dc.setColor((sec % 2 == 0) ? GOLD : 0x966E1E,
                    Graphics.COLOR_TRANSPARENT);
        // Audiowide colon ink sits ~9px below the digit ink centre
        // (measured glyph boxes); shift up so the dots straddle it.
        dc.drawText(_colonX + 2, 173,
                    fontOr(_fontTime, Graphics.FONT_NUMBER_HOT), ":",
                    Graphics.TEXT_JUSTIFY_LEFT |
                    Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        try {
            // Complications/weather refresh once a minute, on wake
            // (onExitSleep sets _forceRefresh) and on change
            // callbacks -- not on every full update. A missed
            // callback still self-heals within a minute, and a
            // Body Battery that appears after onShow is picked up.
            var minute = System.getClockTime().min;
            if (_forceRefresh || minute != _cacheMinute) {
                _cacheMinute = minute;
                _forceRefresh = false;
                _weatherCache = null;
                _nightCache = null;
                refreshComplications();
            }
            drawFace(dc);
        } catch (e) {
            // Last-resort fallback: never show the IQ! error screen.
            try {
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
                dc.clear();
                dc.setColor(Graphics.COLOR_WHITE,
                            Graphics.COLOR_TRANSPARENT);
                dc.drawText(dc.getWidth() / 2, dc.getHeight() / 2,
                            Graphics.FONT_NUMBER_HOT,
                            timeString(System.getClockTime()),
                            Graphics.TEXT_JUSTIFY_CENTER |
                            Graphics.TEXT_JUSTIFY_VCENTER);
            } catch (e2) {
            }
        }
    }

    hidden function drawFace(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var clock = System.getClockTime();
        if (_sleep) {
            drawLowPower(dc, w, h, clock);
            return;
        }

        var battery = System.getSystemStats().battery; // Float 0..100

        drawOuterRing(dc, w, h, battery);
        drawStatusIcons(dc);
        drawDate(dc, w);
        drawTime(dc, w, clock);
        drawDataRows(dc);
        drawMoon(dc);
        drawLogoSector(dc);
    }

    // ---- rings ------------------------------------------------------------

    hidden function lerpColor(c1 as Number, c2 as Number,
                              t as Float) as Number {
        var r = ((c1 >> 16) & 0xFF).toFloat();
        var g = ((c1 >> 8) & 0xFF).toFloat();
        var b = (c1 & 0xFF).toFloat();
        r += (((c2 >> 16) & 0xFF).toFloat() - r) * t;
        g += (((c2 >> 8) & 0xFF).toFloat() - g) * t;
        b += ((c2 & 0xFF).toFloat() - b) * t;
        return (r.toNumber() << 16) | (g.toNumber() << 8) | b.toNumber();
    }

    // Gradient-fade divider (v25/v26, reference image): 3px gold line
    // brightest at its centre, fading to black at both ends,
    // drawn in short segments. Replaces the thin dark 1px rules
    // that read as scratches on device.
    hidden function drawFadeLine(dc as Graphics.Dc, x1 as Number,
                                 y1 as Number, x2 as Number,
                                 y2 as Number) as Void {
        var segs = 48; // v38: finer fade (was 20); fixed lines are bitmaps
        dc.setPenWidth(3);
        for (var i = 0; i < segs; i++) {
            var t0 = i.toFloat() / segs;
            var t1 = (i + 1).toFloat() / segs;
            var mid = (t0 + t1) / 2.0;
            var glow = 1.0 - ((mid < 0.5) ? (0.5 - mid) : (mid - 0.5)) * 2.0;
            dc.setColor(lerpColor(0x000000, GOLD, glow * glow),
                        Graphics.COLOR_TRANSPARENT);
            dc.drawLine((x1 + (x2 - x1) * t0).toNumber(),
                        (y1 + (y2 - y1) * t0).toNumber(),
                        (x1 + (x2 - x1) * t1).toNumber(),
                        (y1 + (y2 - y1) * t1).toNumber());
        }
        dc.setPenWidth(1);
    }

    // v42: paste a pre-rendered divider strip instead of 48
    // segments (gold only; non-gold Customize / load failure /
    // out-of-range length fall back to drawFadeLine above, same
    // geometry and colours). Plain drawBitmap, never drawBitmap2.
    hidden function drawDividerV(dc as Graphics.Dc, x as Number,
                                 y1 as Number, y2 as Number) as Void {
        if (y2 - y1 == 52 && Settings.ringColor() == GOLD
                && _divV != null) {
            dc.drawBitmap(x - 4, y1 - 4, _divV);
        } else {
            drawFadeLine(dc, x, y1, x, y2);
        }
    }

    hidden function drawDividerH(dc as Graphics.Dc, x1 as Number,
                                 x2 as Number, y as Number) as Void {
        var len = x2 - x1;
        if (len < 60 || len > 130 || Settings.ringColor() != GOLD) {
            drawFadeLine(dc, x1, y, x2, y);
            return;
        }
        if (_divHCacheLen != len) {
            _divHCacheLen = len;
            _divHCache = null;
            if (_divHIds == null) {
                _divHIds = [
                $.Rez.Drawables.DivH060, $.Rez.Drawables.DivH061, $.Rez.Drawables.DivH062, $.Rez.Drawables.DivH063, $.Rez.Drawables.DivH064, $.Rez.Drawables.DivH065,
                $.Rez.Drawables.DivH066, $.Rez.Drawables.DivH067, $.Rez.Drawables.DivH068, $.Rez.Drawables.DivH069, $.Rez.Drawables.DivH070, $.Rez.Drawables.DivH071,
                $.Rez.Drawables.DivH072, $.Rez.Drawables.DivH073, $.Rez.Drawables.DivH074, $.Rez.Drawables.DivH075, $.Rez.Drawables.DivH076, $.Rez.Drawables.DivH077,
                $.Rez.Drawables.DivH078, $.Rez.Drawables.DivH079, $.Rez.Drawables.DivH080, $.Rez.Drawables.DivH081, $.Rez.Drawables.DivH082, $.Rez.Drawables.DivH083,
                $.Rez.Drawables.DivH084, $.Rez.Drawables.DivH085, $.Rez.Drawables.DivH086, $.Rez.Drawables.DivH087, $.Rez.Drawables.DivH088, $.Rez.Drawables.DivH089,
                $.Rez.Drawables.DivH090, $.Rez.Drawables.DivH091, $.Rez.Drawables.DivH092, $.Rez.Drawables.DivH093, $.Rez.Drawables.DivH094, $.Rez.Drawables.DivH095,
                $.Rez.Drawables.DivH096, $.Rez.Drawables.DivH097, $.Rez.Drawables.DivH098, $.Rez.Drawables.DivH099, $.Rez.Drawables.DivH100, $.Rez.Drawables.DivH101,
                $.Rez.Drawables.DivH102, $.Rez.Drawables.DivH103, $.Rez.Drawables.DivH104, $.Rez.Drawables.DivH105, $.Rez.Drawables.DivH106, $.Rez.Drawables.DivH107,
                $.Rez.Drawables.DivH108, $.Rez.Drawables.DivH109, $.Rez.Drawables.DivH110, $.Rez.Drawables.DivH111, $.Rez.Drawables.DivH112, $.Rez.Drawables.DivH113,
                $.Rez.Drawables.DivH114, $.Rez.Drawables.DivH115, $.Rez.Drawables.DivH116, $.Rez.Drawables.DivH117, $.Rez.Drawables.DivH118, $.Rez.Drawables.DivH119,
                $.Rez.Drawables.DivH120, $.Rez.Drawables.DivH121, $.Rez.Drawables.DivH122, $.Rez.Drawables.DivH123, $.Rez.Drawables.DivH124, $.Rez.Drawables.DivH125,
                $.Rez.Drawables.DivH126, $.Rez.Drawables.DivH127, $.Rez.Drawables.DivH128, $.Rez.Drawables.DivH129, $.Rez.Drawables.DivH130
                ];
            }
            try {
                _divHCache = WatchUi.loadResource(_divHIds[len - 60])
                    as BitmapResource;
            } catch (e) { _divHCache = null; }
        }
        if (_divHCache != null) {
            dc.drawBitmap(x1 - 4, y - 4, _divHCache);
        } else {
            drawFadeLine(dc, x1, y, x2, y);
        }
    }

    // Strong-contrast gradient endpoints derived from the ring colour.
    // Gold uses the preview's exact deep / bright gold; other
    // Customize colours (incl. low-battery red) scale down / up.
    hidden function deepColor(color as Number) as Number {
        if (color == GOLD) {
            return 0x966E1E; // (150,110,30)
        }
        return lerpColor(color, 0x000000, 0.55);
    }

    hidden function brightColor(color as Number) as Number {
        if (color == GOLD) {
            return 0xFFE282; // (255,226,130)
        }
        return lerpColor(color, 0xFFFFFF, 0.45);
    }

    // Strong-contrast gradient arc (frac 0..1 of the given sweep), no
    // track underneath: deep colour at the start brightening to the
    // bright colour, last ~28 degrees fading into black at the tip.
    // Angles: 0 deg = 3 o'clock, 90 deg = 12 o'clock, clockwise sweep.
    // Segmented drawing: <=48 solid + 12 fade segments per ring.
    // Pseudo-AA for the code-drawn ring arc (v30): Dc shapes have
    // no anti-aliasing, so the 3px arc's inner/outer edges stair-
    // stepped. 1px arcs just outside/inside in the segment colour
    // blended halfway to black soften both edges.
    hidden function drawArcFeather(dc as Graphics.Dc, cx as Number,
                                   cy as Number, r as Number,
                                   a0 as Float, a1 as Float,
                                   col as Number) as Void {
        dc.setPenWidth(1);
        dc.setColor(lerpColor(col, 0x000000, 0.5),
                    Graphics.COLOR_TRANSPARENT);
        dc.drawArc(cx, cy, r + 2, Graphics.ARC_CLOCKWISE,
                   a0.toNumber(), a1.toNumber());
        dc.drawArc(cx, cy, r - 2, Graphics.ARC_CLOCKWISE,
                   a0.toNumber(), a1.toNumber());
        dc.setPenWidth(3);
    }

    hidden function drawRingArc(dc as Graphics.Dc, cx as Number,
                                cy as Number, r as Number,
                                penWidth as Number, startDeg as Number,
                                sweepDeg as Float, frac as Float,
                                color as Number) as Void {
        dc.setPenWidth(penWidth);
        var totalDeg = sweepDeg * frac;
        if (totalDeg > 0.5) {
            var fadeDeg = (totalDeg < 28.0) ? totalDeg : 28.0;
            var solidDeg = totalDeg - fadeDeg;
            var deep = deepColor(color);
            var bright = brightColor(color);
            if (solidDeg > 0.5) {
                var steps = (solidDeg / 3.0).toNumber();
                if (steps < 4) { steps = 4; }
                if (steps > 114) { steps = 114; }
                for (var i = 0; i < steps; i++) {
                    var a0 = startDeg - solidDeg * i / steps;
                    var a1 = startDeg - solidDeg * (i + 1) / steps - 0.3;
                    var segCol = lerpColor(deep, bright,
                                           i.toFloat() / steps);
                    dc.setColor(segCol, Graphics.COLOR_TRANSPARENT);
                    dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE,
                               a0.toNumber(), a1.toNumber());
                    drawArcFeather(dc, cx, cy, r, a0, a1, segCol);
                }
            }
            var fadeSteps = 28; // v38: ~1deg/step tail
            var fadeStart = startDeg - solidDeg;
            for (var i = 0; i < fadeSteps; i++) {
                var a0 = fadeStart - fadeDeg * i / fadeSteps;
                var a1 = fadeStart - fadeDeg * (i + 1) / fadeSteps - 0.3;
                var fadeCol = lerpColor(bright, 0x000000,
                                        i.toFloat() / fadeSteps);
                dc.setColor(fadeCol, Graphics.COLOR_TRANSPARENT);
                dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE,
                           a0.toNumber(), a1.toNumber());
                drawArcFeather(dc, cx, cy, r, a0, a1, fadeCol);
            }
        }
        dc.setPenWidth(1);
    }

    hidden function ringColor(battery as Float) as Number {
        if (Settings.boolValue("lowBatteryRed", false) && battery < 20.0) {
            return 0xFF1744;
        }
        return Settings.ringColor();
    }

    // Ring gradient colour at a given angle: position along the
    // 340-degree sweep from the 80-degree start, deep -> bright.
    // Used to anchor sector gradient endpoints to the adjacent
    // ring colour at each seam (v29).
    hidden function ringSeamColor(deg as Number,
                                  color as Number) as Number {
        var traveled = 80.0 - deg;
        while (traveled < 0.0) { traveled += 360.0; }
        var t = traveled / 340.0;
        if (t > 1.0) { t = 1.0; }
        return lerpColor(deepColor(color), brightColor(color), t);
    }

    // Smooth multi-stop sector gradient (v29): u 0 = bright side,
    // 1 = deep side. Stops: seam colour at both ends (matches the
    // ring, no hard step), bright at u=0.3, mid at 0.5, deep at
    // 0.7; smoothstep between stops widens the transition so the
    // blend into each seam is gradual, halves stay bright/deep.
    hidden function sectorGradientColor(u as Float,
                                        seamBright as Number,
                                        bright as Number,
                                        mid as Number,
                                        deep as Number,
                                        seamDeep as Number) as Number {
        var c1;
        var c2;
        var t;
        if (u < 0.3) {
            c1 = seamBright; c2 = bright; t = u / 0.3;
        } else if (u < 0.5) {
            c1 = bright; c2 = mid; t = (u - 0.3) / 0.2;
        } else if (u < 0.7) {
            c1 = mid; c2 = deep; t = (u - 0.5) / 0.2;
        } else {
            c1 = deep; c2 = seamDeep; t = (u - 0.7) / 0.3;
        }
        t = t * t * (3.0 - 2.0 * t);
        return lerpColor(c1, c2, t);
    }

    // Annular sector extension of the outer ring (v15, user sketch):
    // one circle with an inward extension -- outer arc is the ring's
    // outer edge (r=222), inner arc concentric, radial sides. Sampled
    // polygon (every 2 deg), NOT a thick drawArc (whose end caps would
    // stick out past the ring). Angles are Garmin convention
    // (0 = 3 o'clock, 90 = 12 o'clock); preview PIL angles convert as
    // garmin = 360 - pil. Top sector PIL 260..280 = Garmin 80..100;
    // bottom PIL 71..109 = Garmin 251..289 (v31: 244..296).
    hidden function drawSector(dc as Graphics.Dc, cx as Number,
                               cy as Number, rOuter as Number,
                               rInner as Number, deg0 as Number,
                               deg1 as Number,
                               color as Number) as Void {
        // Gradient fill (v29): endpoints anchored to the ring
        // colour at each seam (ring gradient position at that
        // angle), so the sector/ring join has no hard colour
        // step; inside, a smooth multi-stop blend still reaches
        // bright over the left half and deep over the right half
        // (v28 halves), transition widened across the middle.
        // Top sector: deep right (ring start) to bright left
        // (ring tail). Bottom: bright left to deep right.
        // Independent of battery %.
        var deep = deepColor(color);
        var bright = brightColor(color);
        var mid = lerpColor(deep, bright, 0.5);
        // Seam colours: bright-side edge and deep-side edge.
        var seamBright = ringSeamColor(
            (deg0 < 180) ? deg1 : deg0, color);
        var seamDeep = ringSeamColor(
            (deg0 < 180) ? deg0 : deg1, color);
        var sectorFont = (deg0 < 180) ? _sectorTop : _sectorBottom;
        if (sectorFont != null) {
            // v31 mechanism (whole-canvas AA coverage slices,
            // ordinary ASCII ids, fixed origin), densified to
            // 64 slices/sector in v33. Same gradient colour per
            // slice centre. Character set shared by both fonts
            // (make_sectors.py); fonts.xml filter lists exactly
            // these glyphs.
            var chars = "!#$%'()*+,-./0123456789:;=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[]^_`abcd";
            var oy = (deg0 < 180) ? 0 : 398;
            for (var i = 0; i < 64; i++) {
                var f = (i + 0.5) / 64.0;
                var u = (deg0 < 180) ? 1.0 - f : f;
                dc.setColor(sectorGradientColor(u, seamBright, bright,
                                                mid, deep, seamDeep),
                            Graphics.COLOR_TRANSPARENT);
                dc.drawText(129, oy, sectorFont,
                            chars.substring(i, i + 1),
                            Graphics.TEXT_JUSTIFY_LEFT);
            }
            return;
        }
        var steps = (deg1 - deg0) * 4; // v38: 0.25deg fallback slices
        for (var i = 0; i < steps; i++) {
            var d0 = deg0 + i * 0.25;
            var d1 = d0 + 0.25;
            var f = (i + 0.5) / steps;
            var u = (deg0 < 180) ? 1.0 - f : f;
            var pts = [];
            var angs = [d0, d1];
            for (var k = 0; k < 2; k++) {
                var a = angs[k] * 3.14159 / 180.0;
                pts.add([cx + (rOuter * Math.cos(a)).toNumber(),
                         cy - (rOuter * Math.sin(a)).toNumber()]);
            }
            for (var k = 1; k >= 0; k--) {
                var a = angs[k] * 3.14159 / 180.0;
                pts.add([cx + (rInner * Math.cos(a)).toNumber(),
                         cy - (rInner * Math.sin(a)).toNumber()]);
            }
            dc.setColor(sectorGradientColor(u, seamBright, bright, mid, deep, seamDeep),
                        Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(pts);
        }
    }

    // v41 pre-rendered ring bitmap for a whole percent (gold
    // only; caller checks colour). Plain drawBitmap of the whole
    // 446x446 image at (4,4) -- never drawBitmap2 crop (v39).
    hidden function ringBitmap(pct as Number)
            as WatchUi.BitmapResource or Null {
        if (_ringCachePct != pct) {
            _ringCachePct = pct;
            _ringCache = null;
            if (_ringIds == null) {
                _ringIds = [
                $.Rez.Drawables.Ring000, $.Rez.Drawables.Ring001, $.Rez.Drawables.Ring002, $.Rez.Drawables.Ring003, $.Rez.Drawables.Ring004, $.Rez.Drawables.Ring005,
                $.Rez.Drawables.Ring006, $.Rez.Drawables.Ring007, $.Rez.Drawables.Ring008, $.Rez.Drawables.Ring009, $.Rez.Drawables.Ring010, $.Rez.Drawables.Ring011,
                $.Rez.Drawables.Ring012, $.Rez.Drawables.Ring013, $.Rez.Drawables.Ring014, $.Rez.Drawables.Ring015, $.Rez.Drawables.Ring016, $.Rez.Drawables.Ring017,
                $.Rez.Drawables.Ring018, $.Rez.Drawables.Ring019, $.Rez.Drawables.Ring020, $.Rez.Drawables.Ring021, $.Rez.Drawables.Ring022, $.Rez.Drawables.Ring023,
                $.Rez.Drawables.Ring024, $.Rez.Drawables.Ring025, $.Rez.Drawables.Ring026, $.Rez.Drawables.Ring027, $.Rez.Drawables.Ring028, $.Rez.Drawables.Ring029,
                $.Rez.Drawables.Ring030, $.Rez.Drawables.Ring031, $.Rez.Drawables.Ring032, $.Rez.Drawables.Ring033, $.Rez.Drawables.Ring034, $.Rez.Drawables.Ring035,
                $.Rez.Drawables.Ring036, $.Rez.Drawables.Ring037, $.Rez.Drawables.Ring038, $.Rez.Drawables.Ring039, $.Rez.Drawables.Ring040, $.Rez.Drawables.Ring041,
                $.Rez.Drawables.Ring042, $.Rez.Drawables.Ring043, $.Rez.Drawables.Ring044, $.Rez.Drawables.Ring045, $.Rez.Drawables.Ring046, $.Rez.Drawables.Ring047,
                $.Rez.Drawables.Ring048, $.Rez.Drawables.Ring049, $.Rez.Drawables.Ring050, $.Rez.Drawables.Ring051, $.Rez.Drawables.Ring052, $.Rez.Drawables.Ring053,
                $.Rez.Drawables.Ring054, $.Rez.Drawables.Ring055, $.Rez.Drawables.Ring056, $.Rez.Drawables.Ring057, $.Rez.Drawables.Ring058, $.Rez.Drawables.Ring059,
                $.Rez.Drawables.Ring060, $.Rez.Drawables.Ring061, $.Rez.Drawables.Ring062, $.Rez.Drawables.Ring063, $.Rez.Drawables.Ring064, $.Rez.Drawables.Ring065,
                $.Rez.Drawables.Ring066, $.Rez.Drawables.Ring067, $.Rez.Drawables.Ring068, $.Rez.Drawables.Ring069, $.Rez.Drawables.Ring070, $.Rez.Drawables.Ring071,
                $.Rez.Drawables.Ring072, $.Rez.Drawables.Ring073, $.Rez.Drawables.Ring074, $.Rez.Drawables.Ring075, $.Rez.Drawables.Ring076, $.Rez.Drawables.Ring077,
                $.Rez.Drawables.Ring078, $.Rez.Drawables.Ring079, $.Rez.Drawables.Ring080, $.Rez.Drawables.Ring081, $.Rez.Drawables.Ring082, $.Rez.Drawables.Ring083,
                $.Rez.Drawables.Ring084, $.Rez.Drawables.Ring085, $.Rez.Drawables.Ring086, $.Rez.Drawables.Ring087, $.Rez.Drawables.Ring088, $.Rez.Drawables.Ring089,
                $.Rez.Drawables.Ring090, $.Rez.Drawables.Ring091, $.Rez.Drawables.Ring092, $.Rez.Drawables.Ring093, $.Rez.Drawables.Ring094, $.Rez.Drawables.Ring095,
                $.Rez.Drawables.Ring096, $.Rez.Drawables.Ring097, $.Rez.Drawables.Ring098, $.Rez.Drawables.Ring099, $.Rez.Drawables.Ring100
                ];
            }
            try {
                _ringCache = WatchUi.loadResource(_ringIds[pct])
                    as BitmapResource;
            } catch (e) { _ringCache = null; }
        }
        return _ringCache;
    }

    // Outer battery ring r=219; top sector (20 deg) holds the battery.
    // Gold arc starts at the sector's right end (Garmin 80 deg) and
    // runs clockwise, length = battery % of the remaining 340 deg.
    hidden function drawOuterRing(dc as Graphics.Dc, w as Number,
                                  h as Number, battery as Float) as Void {
        var cx = w / 2;
        var cy = h / 2;
        var frac = battery / 100.0;
        if (frac < 0.0) { frac = 0.0; }
        if (frac > 1.0) { frac = 1.0; }
        var color = ringColor(battery);
        var ringBmp = null;
        if (color == GOLD && w == 454 && h == 454) {
            var pct = (battery + 0.5).toNumber();
            if (pct < 0) { pct = 0; }
            if (pct > 100) { pct = 100; }
            ringBmp = ringBitmap(pct);
        }
        if (ringBmp != null) {
            dc.drawBitmap(4, 4, ringBmp);
        } else {
            drawRingArc(dc, cx, cy, 220, 3, 80, 340.0, frac, color);
        }

        // Top gold sector (inner r=194), gradient-filled like
        // the bottom plaque (v36: gold fill, black inset gone).
        // iOS-flat battery icon (black outline + nub, green fill
        // by %, yellow <30, red <15) and black number centred as
        // one group. Icon shrunk to 26x14 and group centre y=20
        // so the icon's top-left corner clears the sector outer
        // arc (user photo: it pressed on the arc) even at 100:
        // groupX=177, corner (177,13), arc edge there y~10.7.
        if (color == GOLD && _staticTop != null) {
            dc.drawBitmap(160, 0, _staticTop);
        } else {
            drawSector(dc, cx, cy, 222, 194, 74, 106, color);
        }
        var fillColor = 0x2EE66B;
        if (battery < 15.0) {
            fillColor = 0xEB3C46;
        } else if (battery < 30.0) {
            fillColor = 0xFACD32;
        }
        var battFont = fontOr(_fontBatt, Graphics.FONT_XTINY);
        var battText = battery.toNumber().toString();
        if (!battText.equals(_battTextCache)) {
            _battTextCache = battText;
            _battWidthCache = dc.getTextWidthInPixels(battText, battFont);
        }
        var battTw = _battWidthCache;
        // Group: icon 26 + nub 3 + gap 5 + number; centred x=227.
        var groupX = 227 - (34 + battTw) / 2;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        if (_iconFont != null) {
            // v36 AA battery-frame glyph (make_icons.py "G",
            // 32x18), drawn at groupX-1,12 so the frame sits at
            // groupX..groupX+26, y13..27.
            dc.drawText(groupX - 1, 12, _iconFont, "G",
                        Graphics.TEXT_JUSTIFY_LEFT);
        } else {
            dc.setPenWidth(2);
            dc.drawRoundedRectangle(groupX, 13, 26, 14, 4);
            dc.fillRectangle(groupX + 27, 17, 3, 6);
            dc.setPenWidth(1);
        }
        dc.setColor(fillColor, Graphics.COLOR_TRANSPARENT);
        var fillW = (22.0 * frac).toNumber();
        if (fillW > 0) {
            dc.fillRoundedRectangle(groupX + 2, 15, fillW, 10, 3);
        }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(groupX + 34, 20, battFont, battText,
                    Graphics.TEXT_JUSTIFY_LEFT |
                    Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Bottom gold sector (inner r=194) with FENIX PRO arc lettering
    // (anti-aliased bitmap font, see make_logo.py; F=FENIX drawn
    // black, P=PRO drawn white). Drawn last so it covers the
    // bottom gauge tick, as in the preview.
    hidden function drawLogoSector(dc as Graphics.Dc) as Void {
        if (Settings.ringColor() == GOLD && _staticBottom != null) {
            // Plaque + FENIX PRO + flank ticks in one paste.
            dc.drawBitmap(96, 390, _staticBottom);
            return;
        }
        drawSector(dc, 227, 227, 222, 194, 244, 296,
                   Settings.ringColor());
        // Small gold ticks flanking the bottom sector (reference),
        // moved outward in v31 clear of the widened plaque.
        // v34: tick angle = arc tangent at its position. Centre
        // (113,400) is r=207 from (227,227), 33.4 deg left of
        // bottom, so the tangent tilts 33.4 deg from horizontal
        // (was 24 deg, stale from the pre-v31 narrower plaque);
        // 20px long, mirrored right.
        // Feathered ticks (v30): wide dark-gold under-stroke +
        // gold centre softens the diagonal edges (no Dc AA).
        dc.setColor(lerpColor(GOLD, 0x000000, 0.55),
                    Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(4);
        dc.drawLine(105, 394, 121, 406);
        dc.drawLine(349, 394, 333, 406);
        dc.setColor(GOLD, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(105, 394, 121, 406);
        dc.drawLine(349, 394, 333, 406);
        dc.setPenWidth(1);
        if (_logo != null) {
            dc.setColor(Graphics.COLOR_BLACK,
                        Graphics.COLOR_TRANSPARENT);
            dc.drawText(140, 400, _logo, "F",
                        Graphics.TEXT_JUSTIFY_LEFT);
            dc.setColor(Graphics.COLOR_WHITE,
                        Graphics.COLOR_TRANSPARENT);
            dc.drawText(140, 400, _logo, "P",
                        Graphics.TEXT_JUSTIFY_LEFT);
        }
    }

    // ---- date / time ------------------------------------------------------

    hidden function dateParts() as Array {
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        // info.day_of_week: 1 = Sunday .. 7 = Saturday. Japanese weekday
        // kanji hardcoded; the watch runs a Japanese system.
        var dow = ["日", "月", "火", "水", "木", "金", "土"];
        var monthN = numOrNull(info.month);
        var dayN = numOrNull(info.day);
        var dowN = numOrNull(info.day_of_week);
        var md = ((monthN != null) ? monthN : 1).format("%02d") + "/" +
                 ((dayN != null) ? dayN : 1).format("%02d");
        var dowIdx = ((dowN != null) ? dowN : 1) - 1;
        if (dowIdx < 0 || dowIdx > 6) { dowIdx = 0; }
        return [md, "（" + dow[dowIdx] + "）"];
    }

    // System font for the weekday kanji, sized to the date digits.
    // Audio30 digit ink is 21px (lineHeight == digit height by
    // construction in make_fonts.py); FONT_SMALL kanji rendered far
    // larger than the digits on device. CJK glyphs fill most of the
    // em, so ink height is roughly 0.75 * getFontHeight(). Pick the
    // candidate whose estimated ink height is closest to the digit
    // height, preferring slightly smaller over larger (user feedback:
    // same size or a bit smaller). On this device that lands on
    // FONT_XTINY or FONT_TINY instead of FONT_SMALL.
    hidden function kanjiFont(dc as Graphics.Dc,
                              digitH as Number) as Graphics.FontType {
        var candidates = [Graphics.FONT_XTINY, Graphics.FONT_TINY,
                          Graphics.FONT_SMALL];
        var best = Graphics.FONT_XTINY;
        var bestScore = 1000000.0;
        for (var i = 0; i < candidates.size(); i++) {
            var ink = dc.getFontHeight(candidates[i]) * 0.75;
            var diff = ink - digitH;
            // Penalize oversize double: kanji must not exceed digits.
            var score = (diff > 0) ? diff * 2.0 : -diff;
            if (score < bestScore) {
                bestScore = score;
                best = candidates[i];
            }
        }
        return best;
    }

    hidden function drawDate(dc as Graphics.Dc, w as Number) as Void {
        var parts = dateParts();
        var md = (parts[0] instanceof Lang.String)
            ? parts[0] as Lang.String : "--/--";
        var dow = (parts[1] instanceof Lang.String)
            ? parts[1] as Lang.String : "";
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        if (_fontDate != null) {
            // Digits/slash in Comfortaa, kanji in a system font
            // matched to the digit height; both center-aligned on y=72
            // and the combined width centered as one unit (y=96,
            // hairlines either side, reference image).
            if (_kanjiFontCache == null) {
                _kanjiFontCache = kanjiFont(dc,
                                            dc.getFontHeight(_fontDate));
            }
            var kFont = _kanjiFontCache;
            var mdW = dc.getTextWidthInPixels(md, _fontDate);
            var dowW = dc.getTextWidthInPixels(dow, kFont);
            // Ink centering (v26): Audiowide digits have no side
            // bearings (ink == advance), but the fullwidth parens
            // in the system font carry ~30% of the em as blank on
            // each outer side; centring on advance widths made the
            // date drift left on device. Trim the paren bearings,
            // add a 6px gap, centre the ink on x=227 (colon /
            // alarm / moon axis).
            var trim = (dc.getFontHeight(kFont) * 0.30).toNumber();
            var dowInkW = dowW - 2 * trim;
            var totalW = mdW + 6 + dowInkW;
            var x = (w - totalW) / 2;
            if (x > 64) { drawDividerH(dc, 40, x - 16, 104); }
            if (x + totalW < w - 64) {
                drawDividerH(dc, x + totalW + 16, w - 40, 104);
            }
            dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, 104, _fontDate, md,
                        Graphics.TEXT_JUSTIFY_LEFT |
                        Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(x + mdW + 6 - trim, 104, kFont, dow,
                        Graphics.TEXT_JUSTIFY_LEFT |
                        Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            dc.drawText(w / 2, 104, Graphics.FONT_TINY, md + dow,
                        Graphics.TEXT_JUSTIFY_CENTER |
                        Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    // Forced 24-hour (v18): ignore the system is24Hour setting.
    hidden function timeString(clock as System.ClockTime) as String {
        return clock.hour.format("%02d") + ":" +
               clock.min.format("%02d");
    }

    // Time gradient (Plan B): bright gold left -> mid gold centre
    // -> deep gold right. Monkey C text is single-colour, so each
    // digit takes the gradient colour at its centre x. Fixed gold:
    // Customize dataColor no longer affects the time.
    hidden function timeGradientColor(x as Number) as Number {
        var t = x / 454.0;
        if (t < 0.5) {
            return lerpColor(0xFFE282, GOLD, t * 2.0);
        }
        return lerpColor(GOLD, 0x966E1E, (t - 0.5) * 2.0);
    }

    // Metallic digit: redrawn in horizontal clip slices with a
    // vertical gold ramp (bright top, highlight band, deep base)
    // over the left-right Plan B gradient, approximating the
    // brushed-metal reference. 36x2px slices (v30; 18x4px
    // banded visibly, v25 10x8px blew out to white).
    hidden function drawMetalDigit(dc as Graphics.Dc, cx as Number,
                                   cy as Number,
                                   font as Graphics.FontType,
                                   ch as String,
                                   width as Number) as Void {
        var base = timeGradientColor(cx);
        var top = cy - 36;
        var slices = 72; // v38: 1px fallback slices (was 36x2px)
        var sliceH = 1;
        for (var i = 0; i < slices; i++) {
            var t = i.toFloat() / (slices - 1);
            var col;
            if (t < 0.35) {
                col = lerpColor(lerpColor(base, 0xFFF3C4, 0.35),
                                lerpColor(base, 0xFFFFFF, 0.08),
                                t / 0.35);
            } else if (t < 0.6) {
                col = lerpColor(lerpColor(base, 0xFFFFFF, 0.08),
                                base, (t - 0.35) / 0.25);
            } else {
                col = lerpColor(base, 0x6E4E12, (t - 0.6) / 0.4);
            }
            dc.setClip(cx - width / 2 - 2, top + i * sliceH,
                       width + 4, sliceH);
            dc.setColor(col, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, cy, font, ch,
                        Graphics.TEXT_JUSTIFY_CENTER |
                        Graphics.TEXT_JUSTIFY_VCENTER);
        }
        dc.clearClip();
    }

    hidden function drawTime(dc as Graphics.Dc, w as Number,
                             clock as System.ClockTime) as Void {
        var font = fontOr(_fontTime, Graphics.FONT_NUMBER_HOT);
        var text = timeString(clock);
        // v18: digits hug the colon with equal ~10px gaps instead of
        // tabular cells (a narrow "1" sat far from the colon, a wide
        // "4" close). Colon stays dead centre x=227; HH right edge
        // and MM left edge are fixed, digit widths only move the
        // outer digits. Time centre y=178 (date/status above).
        if (_digitWidths == null) {
            _colonWidth = dc.getTextWidthInPixels(":", font);
            _digitWidths = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
            for (var d = 0; d < 10; d++) {
                _digitWidths[d] = dc.getTextWidthInPixels(
                    d.toString(), font);
            }
        }
        var colonW = _colonWidth;
        var widths = [0, 0, 0, 0];
        var idx = [0, 1, 3, 4];
        for (var i = 0; i < 4; i++) {
            var dv = text.substring(idx[i], idx[i] + 1).toNumber();
            widths[i] = (dv != null) ? _digitWidths[dv] : 0;
        }
        // Tabular digit cells (v27 audit): hug-the-colon layout
        // centred the colon but the whole time drifted with
        // HH/MM width difference (user photo). Equal 80px cells
        // symmetric about x=227 centre BOTH the colon and the
        // whole time at any digit combination (00:00 outer ink
        // x=40..414, 11:11 x=68..386); narrow "1" gets wider
        // side gaps, as in the reference image.
        var cell = 80;
        var inner = colonW / 2 + 8 + cell / 2; // 60
        var centers = [227 - inner - cell - 2, 227 - inner,
                       227 + inner, 227 + inner + cell + 2];
        if (_metalDigitIds == null) {
            _metalDigitIds = [
                [$.Rez.Drawables.MetalDigit00, $.Rez.Drawables.MetalDigit01, $.Rez.Drawables.MetalDigit02, $.Rez.Drawables.MetalDigit03, $.Rez.Drawables.MetalDigit04, $.Rez.Drawables.MetalDigit05, $.Rez.Drawables.MetalDigit06, $.Rez.Drawables.MetalDigit07, $.Rez.Drawables.MetalDigit08, $.Rez.Drawables.MetalDigit09],
                [$.Rez.Drawables.MetalDigit10, $.Rez.Drawables.MetalDigit11, $.Rez.Drawables.MetalDigit12, $.Rez.Drawables.MetalDigit13, $.Rez.Drawables.MetalDigit14, $.Rez.Drawables.MetalDigit15, $.Rez.Drawables.MetalDigit16, $.Rez.Drawables.MetalDigit17, $.Rez.Drawables.MetalDigit18, $.Rez.Drawables.MetalDigit19],
                [$.Rez.Drawables.MetalDigit20, $.Rez.Drawables.MetalDigit21, $.Rez.Drawables.MetalDigit22, $.Rez.Drawables.MetalDigit23, $.Rez.Drawables.MetalDigit24, $.Rez.Drawables.MetalDigit25, $.Rez.Drawables.MetalDigit26, $.Rez.Drawables.MetalDigit27, $.Rez.Drawables.MetalDigit28, $.Rez.Drawables.MetalDigit29],
                [$.Rez.Drawables.MetalDigit30, $.Rez.Drawables.MetalDigit31, $.Rez.Drawables.MetalDigit32, $.Rez.Drawables.MetalDigit33, $.Rez.Drawables.MetalDigit34, $.Rez.Drawables.MetalDigit35, $.Rez.Drawables.MetalDigit36, $.Rez.Drawables.MetalDigit37, $.Rez.Drawables.MetalDigit38, $.Rez.Drawables.MetalDigit39]
            ];
        }
        for (var i = 0; i < 4; i++) {
            var dv2 = text.substring(idx[i], idx[i] + 1).toNumber();
            var bmp = null;
            if (dv2 != null) {
                if (_metalCacheDigit[i] != dv2) {
                    _metalCacheDigit[i] = dv2;
                    _metalCache[i] = null;
                    try {
                        _metalCache[i] = WatchUi.loadResource(
                            _metalDigitIds[i][dv2]) as BitmapResource;
                    } catch (e) { _metalCache[i] = null; }
                }
                bmp = _metalCache[i];
            }
            if (bmp != null) {
                // Pre-rendered metallic digit cell (make_static.py):
                // 92x72 at (centre-46,146), Plan B base colour of
                // this position baked in. Plain drawBitmap only --
                // drawBitmap2 atlas cropping broke on device (v39).
                dc.drawBitmap(centers[i] - 46, 146, bmp);
            } else {
                drawMetalDigit(dc, centers[i], 182, font,
                               text.substring(idx[i], idx[i] + 1),
                               widths[i]);
            }
        }
        // Colon drawn separately so it can breathe in partial updates;
        // clip fixed at screen center (colon ink shifted up in
        // drawColon, clip covers both positions).
        var fontH = dc.getFontHeight(font);
        _colonX = w / 2 - colonW / 2 - 2;
        _colonY = 182 - fontH / 2 - 9;
        _colonW = colonW + 4;
        _colonH = fontH + 9;
        drawColon(dc);
    }

    // ---- status icons (v18; v19 anti-aliased glyphs) --------------
    // Three fixed icons above the date, y=62 (v27: lowered so icon
    // ink tops ~y=46 clear the battery sector bottom y=33 by
    // >=10px; bluetooth felt glued to the battery frame), spacing 52, alarm at
    // x=227 (aligned with colon/moon). Always drawn: white when
    // active, grey (90,90,90) with a light-grey slash when not.
    // Glyphs from IconFont (make_icons.py; B=bell A=alarm
    // T=bluetooth S=slash), cell 32x48 with icon centre at (16,24),
    // drawn at (cx-16, cy-24). Code-drawn shapes were jagged.
    hidden function drawStatusIcons(dc as Graphics.Dc) as Void {
        var notif = 0;
        var alarms = 0;
        var connected = false;
        try {
            var ds = System.getDeviceSettings();
            var n = numOrNull(ds.notificationCount);
            if (n != null) { notif = n; }
            var a = numOrNull(ds.alarmCount);
            if (a != null) { alarms = a; }
            connected = (ds.phoneConnected == true);
        } catch (e) {
        }
        drawStatusIcon(dc, 175, 62, "B", notif > 0);
        drawStatusIcon(dc, 227, 62, "A", alarms > 0);
        drawStatusIcon(dc, 279, 62, "T", connected);
        if (_divStatus != null && Settings.ringColor() == GOLD) {
            dc.drawBitmap(198, 40, _divStatus);
        } else {
            drawFadeLine(dc, 201, 42, 201, 82);
            drawFadeLine(dc, 253, 42, 253, 82);
        }
    }

    hidden function drawStatusIcon(dc as Graphics.Dc, cx as Number,
                                   cy as Number, glyph as String,
                                   active as Boolean) as Void {
        if (_iconFont == null) {
            return;
        }
        dc.setColor(active ? WHITE : 0x5A5A5A, // (90,90,90)
                    Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx - 16, cy - 24, _iconFont, glyph,
                    Graphics.TEXT_JUSTIFY_LEFT);
        if (!active) {
            dc.setColor(0xA0A0A0, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx - 16, cy - 24, _iconFont, "S",
                        Graphics.TEXT_JUSTIFY_LEFT);
        }
    }

    // ---- data rows (v17 icon+number; v18 fixed centre divide) ------

    // Two icon+number modules per row with a fixed centre divide
    // (v18): the left module's number right-aligns ending at x=209,
    // the right module starts at x=245 (icon centre 259, number
    // x=287), so the inter-module gap centres on x=227 aligned with
    // colon / middle status icon / moon regardless of digit widths;
    // the left icon follows its number. Icon centres sit 28px left
    // of their number's left edge; numbers tinted to icon colour.
    hidden function drawDataRows(dc as Graphics.Dc) as Void {
        var font = fontOr(_fontData, Graphics.FONT_MEDIUM);

        var steps = "--";
        try {
            var info = ActivityMonitor.getInfo();
            if (info != null) {
                var st = numOrNull(info.steps);
                if (st != null) {
                    steps = formatSteps(st);
                }
            }
        } catch (e) {
        }
        var hr = _heartRate;
        if (hr == null) {
            hr = fallbackHeartRate();
        }
        var hrText = (hr != null && hr > 0) ? hr.toString() : "--";
        var recoveryText = "--h";
        if (_recoveryMinutes != null && _recoveryMinutes >= 0) {
            // Round up so a remaining partial hour never displays 0h.
            var recoveryHours = ((_recoveryMinutes + 59) / 60).toNumber();
            recoveryText = recoveryHours.toString() + "h";
        }

        var weather = readWeather();
        var rain = numOrNull(weather[0]);
        var condN = numOrNull(weather[1]);
        var cond = (condN != null) ? condN : -1;
        var rainText = "--%";
        if (rain != null) {
            var clamped = rain;
            if (clamped < 0) { clamped = 0; }
            if (clamped > 100) { clamped = 100; }
            rainText = clamped.toString() + "%";
        }
        var bbText = "--";
        if (_bodyBattery != null) {
            var bb = _bodyBattery;
            if (bb < 0) { bb = 0; }
            if (bb > 100) { bb = 100; }
            bbText = bb.toString();
        }

        // Row 1 (y=264): steps / HR / recovery, HR module centred
        // on x=227, steps and recovery module centres equidistant
        // (104 / 350). Dividers sit at the midpoint of the actual
        // gap between neighbouring module bounds (v25), so they
        // can never cross an icon or digit at any digit count
        // (12.3k / 175 / 100h checked: gaps stay >= 10px).
        var bSteps = drawModule(dc, font, 104, 268, steps,
                                STEP_GREEN, 0, cond);
        var bHr = drawModule(dc, font, 227, 268, hrText,
                             HEART_RED, 1, cond);
        var bRec = drawModule(dc, font, 350, 268, recoveryText,
                              GOLD, 2, cond);
        drawDividerV(dc, (bSteps[1] + bHr[0]) / 2, 242, 294);
        drawDividerV(dc, (bHr[1] + bRec[0]) / 2, 242, 294);

        // Horizontal rule + row-2 divider: static bitmap when
        // loaded (drawn after row 2 below via _divRows), else
        // fade lines here and after row 2.
        var useDivRows = (_divRows != null
                          && Settings.ringColor() == GOLD);
        if (!useDivRows) {
            drawFadeLine(dc, 44, 302, 410, 302);
        }

        // Row 2 (y=334): precipitation / Body Battery. Module
        // centres are derived from text widths so the inner
        // edges sit exactly 42px either side of x=227: the
        // inter-module gap centres on 227 at any digit count
        // (v27 audit; fixed centres 140/314 let the gap drift
        // to 231 at 0% / --). Divider on x=227.
        var rainTw = dc.getTextWidthInPixels(rainText, font);
        var bbTw = dc.getTextWidthInPixels(bbText, font);
        drawModule(dc, font, 227 - 42 - (36 + rainTw) / 2, 334,
                   rainText, RAIN_TINT, 3, cond);
        drawModule(dc, font, 227 + 42 + (36 + bbTw) / 2, 334,
                   bbText, BB_BLUE, 4, cond);
        if (useDivRows) {
            dc.drawBitmap(40, 298, _divRows);
        } else {
            drawFadeLine(dc, 227, 312, 227, 352);
        }
    }

    // Icon+number module centred as a unit on (cx, cy): icon slot
    // 28 wide, 8 gap, then the number; total width 36 + text width.
    // Returns [leftEdge, rightEdge] of the whole module so dividers
    // can be placed in the real gap (v25).
    // kind: 0 steps, 1 heart, 2 recovery, 3 weather, 4 body battery.
    hidden function drawModule(dc as Graphics.Dc,
                               font as Graphics.FontType,
                               cx as Number, cy as Number,
                               text as String, color as Number,
                               kind as Number,
                               cond as Number) as Array {
        var tw = dc.getTextWidthInPixels(text, font);
        var left = cx - (36 + tw) / 2;
        var iconCx = left + 14;
        if (kind == 0) {
            drawStepsIcon(dc, iconCx, cy - 4, color);
        } else if (kind == 1) {
            drawHeartIcon(dc, iconCx, cy, color);
        } else if (kind == 2) {
            drawRecoveryIcon(dc, iconCx, cy);
        } else if (kind == 3) {
            drawConditionIcon(dc, iconCx, cy, cond);
        } else {
            drawBodyBatteryIcon(dc, iconCx, cy);
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + 36 + tw / 2, cy, font, text,
                    Graphics.TEXT_JUSTIFY_CENTER |
                    Graphics.TEXT_JUSTIFY_VCENTER);
        return [left, left + 36 + tw];
    }

    // Gold moon phase above the logo, centre (227,382) r=20.
    // Age from a known new moon (2000-01-06 18:14 UTC = epoch
    // 947182440) and the synodic month 29.53059 d; computed on each
    // update (negligible cost, not drawn in AOD). Northern-hemisphere
    // view: waxing lit on the right, waning lit on the left.
    // Drawing: dark disc, then lit half-disc + terminator ellipse
    // whose half-width is r*|cos(2*pi*phase)|.
    hidden function drawMoon(dc as Graphics.Dc) as Void {
        var cx = 227;
        var cy = 382;
        var r = 20;
        var epochDay = Time.now().value() / 86400;
        if (epochDay != _moonDay) {
            _moonDay = epochDay;
            var ageDays = (Time.now().value() - 947182440) / 86400.0;
            var p = ageDays / 29.53059;
            p = p - p.toNumber(); // fractional part
            if (p < 0.0) { p += 1.0; }
            _moonPhase = p;
        }
        var phase = _moonPhase;
        dc.setColor(MOON_DARK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, r);
        var cosT = Math.cos(2.0 * 3.14159 * phase);
        var termHalf = (r * ((cosT < 0) ? -cosT : cosT)).toNumber();
        dc.setColor(MOON_LIT, Graphics.COLOR_TRANSPARENT);
        if (phase < 0.5) {
            // Waxing: right half lit.
            dc.fillPolygon(halfDiscPoints(cx, cy, r, true));
            if (phase < 0.25) {
                // Crescent: dark ellipse eats into the lit half.
                dc.setColor(MOON_DARK, Graphics.COLOR_TRANSPARENT);
                dc.fillEllipse(cx, cy, termHalf, r);
            } else {
                // Gibbous: lit ellipse bulges into the dark half.
                dc.fillEllipse(cx, cy, termHalf, r);
            }
        } else {
            // Waning: left half lit.
            dc.fillPolygon(halfDiscPoints(cx, cy, r, false));
            if (phase < 0.75) {
                dc.fillEllipse(cx, cy, termHalf, r);
            } else {
                dc.setColor(MOON_DARK, Graphics.COLOR_TRANSPARENT);
                dc.fillEllipse(cx, cy, termHalf, r);
            }
        }
        // Feathered rim (v30): code-drawn disc/ellipse edges have
        // no AA; a 1px mid-gold outline softens the outer edge.
        dc.setColor(lerpColor(MOON_DARK, MOON_LIT, 0.45),
                    Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawCircle(cx, cy, r);
        dc.drawCircle(cx, cy, r + 1);
    }

    // Sampled half-disc polygon (right or left half), for the moon.
    hidden function halfDiscPoints(cx as Number, cy as Number,
                                   r as Number,
                                   right as Boolean) as Array {
        var pts = [];
        for (var i = 0; i <= 18; i++) {
            var a = -3.14159 / 2.0 + i * 3.14159 / 18.0;
            var x = cx + (r * Math.cos(a)).toNumber();
            if (!right) {
                x = cx - (r * Math.cos(a)).toNumber();
            }
            pts.add([x, cy + (r * Math.sin(a)).toNumber()]);
        }
        return pts;
    }

    hidden function formatSteps(steps as Number) as String {
        if (steps < 1000) {
            return steps.toString();
        }
        // One decimal of thousands, rounded: 8432 -> 8.4k, 12300 -> 12.3k.
        var tenths = (steps + 50) / 100;
        return (tenths / 10).toString() + "." +
               (tenths % 10).toString() + "k";
    }

    hidden function fallbackHeartRate() as Number or Null {
        try {
            var act = Activity.getActivityInfo();
            if (act != null) {
                return numOrNull(act.currentHeartRate);
            }
        } catch (e) {
        }
        return null;
    }

    // ---- weather ----------------------------------------------------------

    // Returns [precipitationChance or Null, condition or -1].
    // Cached; invalidated once a minute in onUpdate.
    hidden function readWeather() as Array {
        if (_weatherCache != null) {
            return _weatherCache;
        }
        var result = readWeatherUncached();
        _weatherCache = result;
        return result;
    }

    hidden function readWeatherUncached() as Array {
        var rain = null;
        var cond = -1;
        var cur = null;
        try {
            cur = Weather.getCurrentConditions();
        } catch (e) {
            cur = null;
        }
        if (cur != null) {
            rain = numOrNull(cur.precipitationChance);
            var c0 = numOrNull(cur.condition);
            if (c0 != null) {
                cond = c0;
            }
        }
        if (rain == null || cond < 0) {
            try {
                var daily = Weather.getDailyForecast();
                if (daily != null && daily.size() > 0 && daily[0] != null) {
                    if (rain == null) {
                        rain = numOrNull(
                            daily[0].precipitationChance);
                    }
                    if (cond < 0) {
                        var c1 = numOrNull(daily[0].condition);
                        if (c1 != null) {
                            cond = c1;
                        }
                    }
                }
            } catch (e) {
            }
        }
        return [rain, cond];
    }

    hidden function isNight() as Boolean {
        if (_nightCache != null) {
            return _nightCache;
        }
        var night = isNightUncached();
        _nightCache = night;
        return night;
    }

    hidden function isNightUncached() as Boolean {
        // Prefer real sunrise/sunset for the weather observation location.
        try {
            var cur = Weather.getCurrentConditions();
            if (cur != null && cur.observationLocationPosition != null) {
                var now = Time.now();
                var sunrise = Weather.getSunrise(
                    cur.observationLocationPosition, now);
                var sunset = Weather.getSunset(
                    cur.observationLocationPosition, now);
                if (sunrise != null && sunset != null) {
                    var t = now.value();
                    return t < sunrise.value() || t >= sunset.value();
                }
            }
        } catch (e) {
        }
        var hour = System.getClockTime().hour;
        return hour < 6 || hour >= 18;
    }

    // v14 flat vivid weather icons, iOS-rounded style: wide flat
    // clouds with rounded bottoms, capsule lines (thick line + round
    // end caps) everywhere, no sharp ends. Geometry scaled from
    // render_vivid_preview.py to fit below the left ring (ring bottom
    // y=372, outer ring ~y=435 at x=158) without overlap.
    hidden function drawCapsule(dc as Graphics.Dc, x1 as Number,
                                y1 as Number, x2 as Number,
                                y2 as Number, w as Number,
                                color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(w);
        dc.drawLine(x1, y1, x2, y2);
        dc.fillCircle(x1, y1, w / 2);
        dc.fillCircle(x2, y2, w / 2);
        dc.setPenWidth(1);
    }

    // Wide flat cloud: three low bumps + rounded-rectangle base.
    // (cx, cy) is the sheet-geometry center; s scales sheet units.
    hidden function drawCloud(dc as Graphics.Dc, cx as Number,
                              cy as Number, s as Float,
                              color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillEllipse(cx + (-23 * s).toNumber(), cy + (8 * s).toNumber(),
                       (19 * s).toNumber(), (12 * s).toNumber());
        dc.fillEllipse(cx + (2 * s).toNumber(), cy + (1 * s).toNumber(),
                       (20 * s).toNumber(), (19 * s).toNumber());
        dc.fillEllipse(cx + (26 * s).toNumber(), cy + (7 * s).toNumber(),
                       (16 * s).toNumber(), (13 * s).toNumber());
        dc.fillRoundedRectangle(cx + (-42 * s).toNumber(),
                                cy + (2 * s).toNumber(),
                                (84 * s).toNumber(), (18 * s).toNumber(),
                                (9 * s).toNumber());
    }

    hidden function drawConditionIcon(dc as Graphics.Dc, cx as Number,
                                      cy as Number,
                                      cond as Number) as Void {
        var isClear = (cond == Weather.CONDITION_CLEAR ||
                       cond == Weather.CONDITION_FAIR ||
                       cond == Weather.CONDITION_MOSTLY_CLEAR);
        var isRain = (cond == Weather.CONDITION_RAIN ||
                      cond == Weather.CONDITION_LIGHT_RAIN ||
                      cond == Weather.CONDITION_HEAVY_RAIN ||
                      cond == Weather.CONDITION_DRIZZLE ||
                      cond == Weather.CONDITION_LIGHT_SHOWERS ||
                      cond == Weather.CONDITION_SHOWERS ||
                      cond == Weather.CONDITION_HEAVY_SHOWERS ||
                      cond == Weather.CONDITION_SCATTERED_SHOWERS ||
                      cond == Weather.CONDITION_CHANCE_OF_SHOWERS ||
                      cond == Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN ||
                      cond == Weather.CONDITION_FREEZING_RAIN ||
                      cond == Weather.CONDITION_UNKNOWN_PRECIPITATION);
        var isSnow = (cond == Weather.CONDITION_SNOW ||
                      cond == Weather.CONDITION_LIGHT_SNOW ||
                      cond == Weather.CONDITION_HEAVY_SNOW ||
                      cond == Weather.CONDITION_FLURRIES ||
                      cond == Weather.CONDITION_CHANCE_OF_SNOW ||
                      cond == Weather.CONDITION_CLOUDY_CHANCE_OF_SNOW ||
                      cond == Weather.CONDITION_RAIN_SNOW ||
                      cond == Weather.CONDITION_LIGHT_RAIN_SNOW ||
                      cond == Weather.CONDITION_HEAVY_RAIN_SNOW ||
                      cond == Weather.CONDITION_CHANCE_OF_RAIN_SNOW ||
                      cond == Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN_SNOW ||
                      cond == Weather.CONDITION_WINTRY_MIX ||
                      cond == Weather.CONDITION_SLEET ||
                      cond == Weather.CONDITION_ICE);
        var isStorm = (cond == Weather.CONDITION_THUNDERSTORMS ||
                       cond == Weather.CONDITION_SCATTERED_THUNDERSTORMS ||
                       cond == Weather.CONDITION_CHANCE_OF_THUNDERSTORMS);
        var isFog = (cond == Weather.CONDITION_FOG ||
                     cond == Weather.CONDITION_HAZY ||
                     cond == Weather.CONDITION_HAZE ||
                     cond == Weather.CONDITION_MIST);

        if (_iconFont != null) {
            // v30: pre-rendered AA coverage layers (make_icons.py,
            // 64x56 cell centre 32,28, same geometry as the
            // code-drawn fallback below, which stair-stepped).
            var layers = [];
            var colors = [];
            if (isStorm) {
                layers = ["U", "V", "W"];
                colors = [STORM_GREY, BOLT_YELLOW, RAIN_BLUE];
            } else if (isRain) {
                layers = ["O", "P"];
                colors = [CLOUD_WHITE, RAIN_BLUE];
            } else if (isSnow) {
                layers = ["Q"];
                colors = [SNOW_BLUE];
            } else if (isFog) {
                layers = ["X"];
                colors = [FOG_GREY];
            } else if (isClear) {
                if (isNight()) {
                    layers = ["K", "L"];
                    colors = [0xFAE6A0, WHITE];
                } else {
                    layers = ["I", "J"];
                    colors = [0xFFAA28, 0xFFC332];
                }
            } else {
                layers = ["N", "M"];
                colors = [CLOUD_GREY, CLOUD_WHITE];
            }
            for (var i = 0; i < layers.size(); i++) {
                dc.setColor(colors[i], Graphics.COLOR_TRANSPARENT);
                dc.drawText(cx - 32, cy - 28, _iconFont, layers[i],
                            Graphics.TEXT_JUSTIFY_LEFT);
            }
            return;
        }
        if (isStorm) {
            drawCloud(dc, cx, cy - 12, 0.58, STORM_GREY);
            dc.setColor(BOLT_YELLOW, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[cx + 3, cy + 1], [cx - 6, cy + 17],
                            [cx - 1, cy + 17], [cx - 3, cy + 27],
                            [cx + 7, cy + 11], [cx + 1, cy + 11]]);
            drawCapsule(dc, cx - 14, cy + 8, cx - 19, cy + 18, 4,
                        RAIN_BLUE);
            drawCapsule(dc, cx + 14, cy + 8, cx + 9, cy + 18, 4,
                        RAIN_BLUE);
        } else if (isRain) {
            // Cloud center ~y=390, rain capsules below to ~y=424.
            drawCloud(dc, cx, cy - 12, 0.62, CLOUD_WHITE);
            var dxs = [-12, 0, 12];
            for (var i = 0; i < 3; i++) {
                drawCapsule(dc, cx + dxs[i], cy + 8, cx + dxs[i] - 5,
                            cy + 19, 4, RAIN_BLUE);
            }
        } else if (isSnow) {
            // One big snowflake, no cloud, round caps.
            var r = 19.0;
            for (var k = 0; k < 6; k++) {
                var a = k * 3.14159 / 3.0;
                var ex = cx + (r * Math.cos(a)).toNumber();
                var ey = cy + (r * Math.sin(a)).toNumber();
                drawCapsule(dc, cx, cy, ex, ey, 4, SNOW_BLUE);
                var ts = [0.55, 0.8];
                for (var j = 0; j < 2; j++) {
                    var bx = cx + r * ts[j] * Math.cos(a);
                    var by = cy + r * ts[j] * Math.sin(a);
                    var das = [0.7, -0.7];
                    for (var m = 0; m < 2; m++) {
                        drawCapsule(
                            dc, bx.toNumber(), by.toNumber(),
                            (bx + 7.0 * Math.cos(a + das[m])).toNumber(),
                            (by + 7.0 * Math.sin(a + das[m])).toNumber(),
                            3, SNOW_BLUE);
                    }
                }
            }
        } else if (isFog) {
            var dys = [-13, -4, 4, 13];
            var ws = [19, 14, 19, 14];
            for (var i = 0; i < 4; i++) {
                drawCapsule(dc, cx - ws[i], cy + dys[i], cx + ws[i],
                            cy + dys[i], 4, FOG_GREY);
            }
        } else if (isClear) {
            if (isNight()) {
                // Pale-yellow crescent + white sparkle stars, kept
                // inside the icon slot (v18, render_v18f.py): visual
                // centre on the icon column, stars end by cx+18 so
                // they do not reach the number at cx+28.
                dc.setColor(0xFAE6A0, Graphics.COLOR_TRANSPARENT);
                dc.fillEllipse(cx - 1, cy, 15, 16);
                dc.setColor(Graphics.COLOR_BLACK,
                            Graphics.COLOR_TRANSPARENT);
                dc.fillEllipse(cx + 8, cy - 3, 12, 16);
                var stars = [[12, -11], [15, 2], [9, 12]];
                for (var i = 0; i < 3; i++) {
                    var sx = cx + stars[i][0];
                    var sy = cy + stars[i][1];
                    drawCapsule(dc, sx - 3, sy, sx + 3, sy, 2, WHITE);
                    drawCapsule(dc, sx, sy - 3, sx, sy + 3, 2, WHITE);
                }
            } else {
                for (var i = 0; i < 8; i++) {
                    var a = i * 3.14159 / 4.0;
                    drawCapsule(
                        dc,
                        cx + (15 * Math.cos(a)).toNumber(),
                        cy + (15 * Math.sin(a)).toNumber(),
                        cx + (19 * Math.cos(a)).toNumber(),
                        cy + (19 * Math.sin(a)).toNumber(),
                        4, 0xFFAA28);
                }
                dc.setColor(0xFFC332, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(cx, cy, 11);
            }
        } else {
            // Cloudy/overcast/unknown: two flat clouds tightly
            // overlapped, grey-blue behind, white in front.
            drawCloud(dc, cx - 6, cy + 6, 0.45, CLOUD_GREY);
            drawCloud(dc, cx + 6, cy - 5, 0.48, CLOUD_WHITE);
        }
        dc.setPenWidth(1);
    }

    // ---- small icons ------------------------------------------------------

    // Steps / heart: anti-aliased IconFont glyphs (v25, F/H in
    // make_icons.py); code-drawn fallback if the font failed.
    hidden function drawStepsIcon(dc as Graphics.Dc, cx as Number,
                                  cy as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (_iconFont != null) {
            dc.drawText(cx - 16, cy + 4 - 24, _iconFont, "F",
                        Graphics.TEXT_JUSTIFY_LEFT);
            return;
        }
        dc.fillEllipse(cx - 7, cy - 4, 5, 9);
        dc.fillCircle(cx - 7, cy + 13, 4);
        dc.fillEllipse(cx + 7, cy + 2, 5, 9);
        dc.fillCircle(cx + 7, cy + 19, 4);
    }

    hidden function drawHeartIcon(dc as Graphics.Dc, cx as Number,
                                  cy as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (_iconFont != null) {
            dc.drawText(cx - 16, cy - 24, _iconFont, "H",
                        Graphics.TEXT_JUSTIFY_LEFT);
            return;
        }
        dc.fillCircle(cx - 6, cy - 4, 7);
        dc.fillCircle(cx + 6, cy - 4, 7);
        dc.fillPolygon([[cx - 12, cy - 1], [cx + 12, cy - 1],
                        [cx, cy + 14]]);
    }

    // Recovery circular-arrow icon: anti-aliased IconFont glyph
    // "R" (make_icons.py), gold, same cell geometry as status.
    hidden function drawRecoveryIcon(dc as Graphics.Dc,
                                     cx as Number,
                                     cy as Number) as Void {
        if (_iconFont == null) {
            return;
        }
        dc.setColor(GOLD, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx - 17, cy - 24, _iconFont, "R",
                    Graphics.TEXT_JUSTIFY_LEFT);
    }

    // Body Battery: blue person-battery (v19,
    // preview-figure-abstract.png): round head + rounded battery
    // body frame as an anti-aliased IconFont glyph ("E", cell
    // 32x48, centre (16,24)); the charge fill is a rounded
    // rectangle inside the frame (x cx-6 w12, bottom cy+19, max
    // height 24) whose height maps BB 5..100 -> 0..24, empty when
    // the value is null.
    hidden function drawBodyBatteryIcon(dc as Graphics.Dc,
                                        cx as Number,
                                        cy as Number) as Void {
        if (_iconFont == null) {
            return;
        }
        dc.setColor(BB_BLUE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx - 16, cy - 24, _iconFont, "E",
                    Graphics.TEXT_JUSTIFY_LEFT);
        var frac = 0.0;
        if (_bodyBattery != null) {
            frac = (_bodyBattery - 5) / 95.0;
            if (frac < 0.0) { frac = 0.0; }
            if (frac > 1.0) { frac = 1.0; }
        }
        var fh = (frac * 24.0 + 0.5).toNumber();
        if (fh > 0) {
            var r = fh / 2;
            if (r > 3) { r = 3; }
            dc.fillRoundedRectangle(cx - 6, cy + 19 - fh, 12, fh, r);
        }
    }

    // Low-power / AOD: dim time + date shifted each minute for burn-in
    // protection, plus a very dim static battery arc (dark gold, width 3,
    // ~2.5% of pixels at low brightness) so AOD keeps the ring texture.
    // No ticks/small rings; colon steady dim with the time.
    hidden function drawLowPower(dc as Graphics.Dc, w as Number,
                                 h as Number,
                                 clock as System.ClockTime) as Void {
        var battery = System.getSystemStats().battery;
        var frac = battery / 100.0;
        if (frac < 0.0) { frac = 0.0; }
        if (frac > 1.0) { frac = 1.0; }
        var dimColor = (ringColor(battery) == GOLD)
            ? 0x463812  // (70,56,18)
            : lerpColor(ringColor(battery), 0x000000, 0.67);
        dc.setColor(dimColor, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawArc(w / 2, h / 2, 219, Graphics.ARC_CLOCKWISE, 80,
                   80 - (340.0 * frac).toNumber());
        dc.setPenWidth(1);
        var shiftX = (clock.min % 5) - 2;
        var shiftY = ((clock.min / 5) % 5) - 2;
        dc.setColor(0x616161, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2 + shiftX * 3, h / 2 - 16 + shiftY * 3,
                    Graphics.FONT_NUMBER_MEDIUM, timeString(clock),
                    Graphics.TEXT_JUSTIFY_CENTER |
                    Graphics.TEXT_JUSTIFY_VCENTER);
        var parts = dateParts();
        dc.setColor(0x424242, Graphics.COLOR_TRANSPARENT);
        // Whole AOD date in one system font, so digits and kanji are
        // inherently the same size; FONT_TINY keeps it in proportion
        // with the main face's date instead of the oversized FONT_SMALL.
        dc.drawText(w / 2 + shiftX * 3, h / 2 + 44 + shiftY * 3,
                    Graphics.FONT_TINY,
                    ((parts[0] instanceof Lang.String)
                        ? parts[0] as Lang.String : "") +
                    ((parts[1] instanceof Lang.String)
                        ? parts[1] as Lang.String : ""),
                    Graphics.TEXT_JUSTIFY_CENTER |
                    Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
