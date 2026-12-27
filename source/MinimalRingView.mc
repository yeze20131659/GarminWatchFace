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

// MinimalRing v20: pure-black minimalist face for Fenix 9 Pro 47mm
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

    // Custom Comfortaa Bold bitmap fonts (see make_fonts.py).
    hidden var _fontTime as Graphics.FontType or Null = null;
    hidden var _fontData as Graphics.FontType or Null = null;
    hidden var _fontDate as Graphics.FontType or Null = null;
    hidden var _fontBatt as Graphics.FontType or Null = null;
    hidden var _logo as Graphics.FontType or Null = null;
    hidden var _iconFont as Graphics.FontType or Null = null;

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
            _fontTime = WatchUi.loadResource($.Rez.Fonts.Comfort128)
                as FontResource;
        } catch (e) { _fontTime = null; }
        try {
            _fontData = WatchUi.loadResource($.Rez.Fonts.Comfort40)
                as FontResource;
        } catch (e) { _fontData = null; }
        try {
            _fontDate = WatchUi.loadResource($.Rez.Fonts.Comfort30)
                as FontResource;
        } catch (e) { _fontDate = null; }
        try {
            _fontBatt = WatchUi.loadResource($.Rez.Fonts.Comfort16)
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
        // Comfortaa colon ink sits ~17px below the digit ink center
        // at 128pt (measured in make_fonts metrics); shift up so the
        // colon dots straddle the digit center.
        dc.drawText(_colonX + 2, 134,
                    fontOr(_fontTime, Graphics.FONT_NUMBER_HOT), ":",
                    Graphics.TEXT_JUSTIFY_LEFT |
                    Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        try {
            // Re-read complications on every full update (once a minute
            // plus wake), not only onShow/callback: on a fresh watch
            // Body Battery may be null at onShow and appear later, and
            // a missed change callback must not leave "--" stuck.
            refreshComplications();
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
        drawDate(dc, w);
        drawTime(dc, w, clock);
        drawStatusIcons(dc);
        drawDataRows(dc);
        drawAccentRules(dc, w);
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
                var steps = (solidDeg / 7.0).toNumber();
                if (steps < 4) { steps = 4; }
                if (steps > 48) { steps = 48; }
                for (var i = 0; i < steps; i++) {
                    var a0 = startDeg - solidDeg * i / steps;
                    var a1 = startDeg - solidDeg * (i + 1) / steps - 0.7;
                    dc.setColor(lerpColor(deep, bright,
                                          i.toFloat() / steps),
                                Graphics.COLOR_TRANSPARENT);
                    dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE,
                               a0.toNumber(), a1.toNumber());
                }
            }
            var fadeSteps = 12;
            var fadeStart = startDeg - solidDeg;
            for (var i = 0; i < fadeSteps; i++) {
                var a0 = fadeStart - fadeDeg * i / fadeSteps;
                var a1 = fadeStart - fadeDeg * (i + 1) / fadeSteps - 0.7;
                dc.setColor(lerpColor(bright, 0x000000,
                                      i.toFloat() / fadeSteps),
                            Graphics.COLOR_TRANSPARENT);
                dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE,
                           a0.toNumber(), a1.toNumber());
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

    // Annular sector extension of the outer ring (v15, user sketch):
    // one circle with an inward extension -- outer arc is the ring's
    // outer edge (r=222), inner arc concentric, radial sides. Sampled
    // polygon (every 2 deg), NOT a thick drawArc (whose end caps would
    // stick out past the ring). Angles are Garmin convention
    // (0 = 3 o'clock, 90 = 12 o'clock); preview PIL angles convert as
    // garmin = 360 - pil. Top sector PIL 260..280 = Garmin 80..100;
    // bottom PIL 71..109 = Garmin 251..289.
    hidden function drawSector(dc as Graphics.Dc, cx as Number,
                               cy as Number, rOuter as Number,
                               rInner as Number, deg0 as Number,
                               deg1 as Number,
                               color as Number) as Void {
        // Gradient fill (v20): colour by fixed angle mapping of the
        // ring gradient -- deep at the ring start (Garmin 80 deg)
        // brightening clockwise over the 340 deg sweep to bright at
        // the tail (100 deg), independent of battery %. Top sector
        // 80..100 thus runs deep (right) to bright (left); bottom
        // 251..289 runs bright (left) to deeper (right), continuous
        // with the ring on both sides.
        var deep = deepColor(color);
        var bright = brightColor(color);
        var steps = (deg1 - deg0) / 2;
        for (var i = 0; i < steps; i++) {
            var d0 = deg0 + i * 2;
            var d1 = d0 + 2;
            var mid = (d0 + d1) / 2.0;
            var travelled = 80.0 - mid;
            while (travelled < 0.0) { travelled += 360.0; }
            var t = travelled / 340.0;
            if (t > 1.0) { t = 1.0; }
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
            dc.setColor(lerpColor(deep, bright, t),
                        Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(pts);
        }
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
        drawRingArc(dc, cx, cy, 219, 4, 80, 340.0, frac, color);

        // Top gold sector (inner r=194), gradient-filled, with a
        // hollow battery slot cut into it (v20, render_v19d.py):
        // rounded slot x194..260 y11..27, dark bed, fill width by
        // battery % (green, yellow <30, red <15), white number
        // centred with a thin black outline so it stays readable
        // when the fill edge passes under it. No bolt.
        drawSector(dc, cx, cy, 222, 194, 80, 100, color);
        dc.setColor(0x141E14, Graphics.COLOR_TRANSPARENT); // (20,30,20)
        dc.fillRoundedRectangle(194, 11, 66, 16, 6);
        var fillColor = 0x3CD25A; // (60,210,90)
        if (battery < 15.0) {
            fillColor = 0xEB3C46; // red
        } else if (battery < 30.0) {
            fillColor = 0xFACD32; // yellow
        }
        var fillW = (62.0 * frac).toNumber();
        if (fillW > 0) {
            dc.setColor(fillColor, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(196, 13, fillW, 12, 5);
        }
        var text = battery.toNumber().toString();
        var font = fontOr(_fontBatt, Graphics.FONT_XTINY);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        var offs = [[-1, 0], [1, 0], [0, -1], [0, 1]];
        for (var i = 0; i < 4; i++) {
            dc.drawText(cx + offs[i][0], 19 + offs[i][1], font, text,
                        Graphics.TEXT_JUSTIFY_CENTER |
                        Graphics.TEXT_JUSTIFY_VCENTER);
        }
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, 19, font, text,
                    Graphics.TEXT_JUSTIFY_CENTER |
                    Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Bottom gold sector (inner r=194) with FENIX PRO arc lettering
    // (anti-aliased bitmap font, see make_logo.py; F=FENIX drawn
    // black, P=PRO drawn white). Drawn last so it covers the
    // bottom gauge tick, as in the preview.
    hidden function drawLogoSector(dc as Graphics.Dc) as Void {
        drawSector(dc, 227, 227, 222, 194, 251, 289,
                   Settings.ringColor());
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
    // Comfort30 digit ink is 24px (lineHeight == digit height by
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
            // and the combined width centered as one unit.
            var kFont = kanjiFont(dc, dc.getFontHeight(_fontDate));
            var mdW = dc.getTextWidthInPixels(md, _fontDate);
            var dowW = dc.getTextWidthInPixels(dow, kFont);
            var x = (w - mdW - dowW) / 2;
            dc.setColor(0x6E572A, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(1);
            if (x > 72) { dc.drawLine(62, 72, x - 12, 72); }
            if (x + mdW + dowW < w - 72) {
                dc.drawLine(x + mdW + dowW + 12, 72, w - 62, 72);
            }
            dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, 72, _fontDate, md,
                        Graphics.TEXT_JUSTIFY_LEFT |
                        Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(x + mdW, 72, kFont, dow,
                        Graphics.TEXT_JUSTIFY_LEFT |
                        Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            dc.drawText(w / 2, 72, Graphics.FONT_TINY, md + dow,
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

    hidden function drawTime(dc as Graphics.Dc, w as Number,
                             clock as System.ClockTime) as Void {
        var font = fontOr(_fontTime, Graphics.FONT_NUMBER_HOT);
        var text = timeString(clock);
        // v18: digits hug the colon with equal ~10px gaps instead of
        // tabular cells (a narrow "1" sat far from the colon, a wide
        // "4" close). Colon stays dead centre x=227; HH right edge
        // and MM left edge are fixed, digit widths only move the
        // outer digits. Time centre y=150 (moved up for status row).
        var colonW = dc.getTextWidthInPixels(":", font);
        var gap = 10;
        var widths = [0, 0, 0, 0];
        var idx = [0, 1, 3, 4];
        for (var i = 0; i < 4; i++) {
            widths[i] = dc.getTextWidthInPixels(
                text.substring(idx[i], idx[i] + 1), font);
        }
        var centers = [0, 0, 0, 0];
        var edge = w / 2 - colonW / 2 - gap; // HH right edge
        centers[1] = edge - widths[1] / 2;
        centers[0] = edge - widths[1] - 2 - widths[0] / 2;
        edge = w / 2 + colonW / 2 + gap; // MM left edge
        centers[2] = edge + widths[2] / 2;
        centers[3] = edge + widths[2] + 2 + widths[3] / 2;
        for (var i = 0; i < 4; i++) {
            dc.setColor(timeGradientColor(centers[i]),
                        Graphics.COLOR_TRANSPARENT);
            dc.drawText(centers[i], 150, font,
                        text.substring(idx[i], idx[i] + 1),
                        Graphics.TEXT_JUSTIFY_CENTER |
                        Graphics.TEXT_JUSTIFY_VCENTER);
        }
        // Colon drawn separately so it can breathe in partial updates;
        // clip fixed at screen center (colon ink shifted up in
        // drawColon, clip covers both positions).
        var fontH = dc.getFontHeight(font);
        _colonX = w / 2 - colonW / 2 - 2;
        _colonY = 150 - fontH / 2 - 17;
        _colonW = colonW + 4;
        _colonH = fontH + 17;
        drawColon(dc);
    }

    // ---- status icons (v18; v19 anti-aliased glyphs) --------------
    // Three fixed icons under the time, y=222, spacing 40, alarm at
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
        drawStatusIcon(dc, 187, 222, "B", notif > 0);
        drawStatusIcon(dc, 227, 222, "A", alarms > 0);
        drawStatusIcon(dc, 267, 222, "T", connected);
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

        // Row 1 (y=264): steps / heart rate.
        var sw = dc.getTextWidthInPixels(steps, font);
        drawStepsIcon(dc, 209 - sw - 28, 260, STEP_GREEN);
        dc.setColor(STEP_GREEN, Graphics.COLOR_TRANSPARENT);
        dc.drawText(209, 264, font, steps,
                    Graphics.TEXT_JUSTIFY_RIGHT |
                    Graphics.TEXT_JUSTIFY_VCENTER);
        drawHeartIcon(dc, 259, 264, HEART_RED);
        dc.setColor(HEART_RED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(287, 264, font, hrText,
                    Graphics.TEXT_JUSTIFY_LEFT |
                    Graphics.TEXT_JUSTIFY_VCENTER);
        // Recovery time: compact clock glyph + gold hour label at far right.
        // This is an icon, not a Body Battery arc/track.
        drawRecoveryIcon(dc, 346, 264);
        dc.setColor(MOON_LIT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(367, 264, font, recoveryText,
                    Graphics.TEXT_JUSTIFY_LEFT |
                    Graphics.TEXT_JUSTIFY_VCENTER);

        // Row 2 (y=326): precipitation / Body Battery.
        var rw = dc.getTextWidthInPixels(rainText, font);
        drawConditionIcon(dc, 209 - rw - 28, 326, cond);
        dc.setColor(RAIN_TINT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(209, 326, font, rainText,
                    Graphics.TEXT_JUSTIFY_RIGHT |
                    Graphics.TEXT_JUSTIFY_VCENTER);
        drawBodyBatteryIcon(dc, 259, 326);
        dc.setColor(BB_BLUE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(287, 326, font, bbText,
                    Graphics.TEXT_JUSTIFY_LEFT |
                    Graphics.TEXT_JUSTIFY_VCENTER);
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
        var ageDays = (Time.now().value() - 947182440) / 86400.0;
        var phase = ageDays / 29.53059;
        phase = phase - phase.toNumber(); // fractional part
        if (phase < 0.0) { phase += 1.0; }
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
    hidden function readWeather() as Array {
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

    // v21: restrained gold hairline separates the two data rows,
    // adding hierarchy without competing with the large time.
    hidden function drawAccentRules(dc as Graphics.Dc, w as Number) as Void {
        dc.setColor(0x49381D, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        // Two short rules frame the left/right data modules; keep the
        // centre gap clear so the divider aligns with the colon and moon.
        dc.drawLine(62, 295, 196, 295);
        dc.drawLine(258, 295, w - 62, 295);
        dc.setPenWidth(1);
    }

    // ---- small icons ------------------------------------------------------

    hidden function drawStepsIcon(dc as Graphics.Dc, cx as Number,
                                  cy as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillEllipse(cx - 7, cy - 4, 5, 9);
        dc.fillCircle(cx - 7, cy + 13, 4);
        dc.fillEllipse(cx + 7, cy + 2, 5, 9);
        dc.fillCircle(cx + 7, cy + 19, 4);
    }

    hidden function drawHeartIcon(dc as Graphics.Dc, cx as Number,
                                  cy as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx - 6, cy - 4, 7);
        dc.fillCircle(cx + 6, cy - 4, 7);
        dc.fillPolygon([[cx - 12, cy - 1], [cx + 12, cy - 1],
                        [cx, cy + 14]]);
    }

    // Recovery-time clock icon (simple pictogram; no circular gauge).
    hidden function drawRecoveryIcon(dc as Graphics.Dc,
                                     cx as Number,
                                     cy as Number) as Void {
        dc.setColor(MOON_LIT, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, 11);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, 8);
        dc.setColor(MOON_LIT, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(cx, cy - 5, cx, cy);
        dc.drawLine(cx, cy, cx + 4, cy + 3);
        dc.setPenWidth(1);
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
