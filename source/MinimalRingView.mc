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

// MinimalRing v15: pure-black minimalist face for Fenix 9 Pro 47mm (454x454).
// Gold (#D4AF37) is used only for rings, over a dark grey track. Texture:
// metallic gradient arcs (deep gold -> gold -> fade into track at the tip),
// capsule gauge ticks, inner hairline, gold start dots, flat vivid
// iOS-rounded icons, breathing colon, dim gold ring in AOD.
//  - outer ring = watch battery, icon + % embedded at 12 o'clock
//  - bottom-left ring = precipitation probability, weather icon below
//  - bottom-right ring = Body Battery, blue arms-up figure below
// Date MM/DD（曜）, huge HH:MM truly centered (no seconds; colon breathes),
// steps (k format) / heart rate.
// Layout coordinates follow render_preview_v15.py (454x454 space).
// v15: Comfortaa Bold rounded font, white date, tabular-cell time
// (colon dead center), compact lower rows, and gold annular-sector
// extensions top (battery) and bottom (FENIX PRO arc lettering) that
// are one piece with the outer ring: outer arc = ring outer edge
// (r=222), inner arc concentric, radial sides (user sketch).
class MinimalRingView extends WatchUi.WatchFace {

    const GOLD = 0xD4AF37;
    const TRACK = 0x3A3A3A;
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
    const TICK_GREY = 0x8C8C8C;   // (140,140,140)

    hidden var _sleep as Boolean = false;
    hidden var _bbId as Complications.Id or Null = null;
    hidden var _hrId as Complications.Id or Null = null;
    hidden var _bodyBattery as Number or Null = null;
    hidden var _heartRate as Number or Null = null;

    // Custom Comfortaa Bold bitmap fonts (see make_fonts.py).
    hidden var _fontTime as Graphics.FontType or Null = null;
    hidden var _fontData as Graphics.FontType or Null = null;
    hidden var _fontRing as Graphics.FontType or Null = null;
    hidden var _fontDate as Graphics.FontType or Null = null;
    hidden var _fontBatt as Graphics.FontType or Null = null;
    hidden var _logo as Graphics.FontType or Null = null;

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
    }

    function onLayout(dc as Graphics.Dc) as Void {
        // Each font loads independently; a failure leaves null and the
        // draw code falls back to system fonts instead of crashing.
        try {
            _fontTime = WatchUi.loadResource($.Rez.Fonts.Comfort128)
                as FontResource;
        } catch (e) { _fontTime = null; }
        try {
            _fontData = WatchUi.loadResource($.Rez.Fonts.Comfort36)
                as FontResource;
        } catch (e) { _fontData = null; }
        try {
            _fontRing = WatchUi.loadResource($.Rez.Fonts.Comfort34)
                as FontResource;
        } catch (e) { _fontRing = null; }
        try {
            _fontDate = WatchUi.loadResource($.Rez.Fonts.Comfort30)
                as FontResource;
        } catch (e) { _fontDate = null; }
        try {
            _fontBatt = WatchUi.loadResource($.Rez.Fonts.Comfort22)
                as FontResource;
        } catch (e) { _fontBatt = null; }
        try {
            _logo = WatchUi.loadResource($.Rez.Fonts.LogoFont)
                as FontResource;
        } catch (e) { _logo = null; }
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

    // Colon brightness alternates each second: data color on even
    // seconds, dark grey on odd. Steady in AOD (drawn with the time).
    hidden function drawColon(dc as Graphics.Dc) as Void {
        var sec = System.getClockTime().sec;
        dc.setColor((sec % 2 == 0) ? Settings.dataColor() : 0x4A4A4A,
                    Graphics.COLOR_TRANSPARENT);
        // Comfortaa colon ink sits ~17px below the digit ink center
        // at 128pt (measured in make_fonts metrics); shift up so the
        // colon dots straddle the digit center.
        dc.drawText(_colonX + 2, 141,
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

        var dataColor = Settings.dataColor();
        var battery = System.getSystemStats().battery; // Float 0..100

        drawOuterRing(dc, w, h, battery);
        drawDate(dc, w);
        drawTime(dc, w, clock, dataColor);
        drawStepsHeart(dc, dataColor);
        drawBottomRings(dc, dataColor);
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

    // Deep variant of the ring color for the gradient start. Gold uses the
    // preview's exact deep gold; other Customize colors scale down.
    hidden function deepColor(color as Number) as Number {
        if (color == GOLD) {
            return 0x8C6A1F; // (140,106,31)
        }
        return lerpColor(color, 0x000000, 0.38);
    }

    // Metallic gradient arc (frac 0..1 of the given sweep) over a grey
    // track: deep color at the start brightening to the ring color, then
    // the last ~28 degrees fade into the track grey at the moving tip.
    // Angles: 0 deg = 3 o'clock, 90 deg = 12 o'clock, clockwise sweep.
    // Segmented drawing: <=48 solid + 12 fade segments per ring.
    hidden function drawRingArc(dc as Graphics.Dc, cx as Number,
                                cy as Number, r as Number,
                                penWidth as Number, startDeg as Number,
                                sweepDeg as Float, frac as Float,
                                color as Number) as Void {
        dc.setPenWidth(penWidth);
        dc.setColor(TRACK, Graphics.COLOR_TRANSPARENT);
        if (sweepDeg >= 359.0) {
            dc.drawCircle(cx, cy, r);
        } else {
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, startDeg,
                       startDeg - sweepDeg.toNumber());
        }
        var totalDeg = sweepDeg * frac;
        if (totalDeg > 0.5) {
            var fadeDeg = (totalDeg < 28.0) ? totalDeg : 28.0;
            var solidDeg = totalDeg - fadeDeg;
            var deep = deepColor(color);
            if (solidDeg > 0.5) {
                var steps = (solidDeg / 7.0).toNumber();
                if (steps < 4) { steps = 4; }
                if (steps > 48) { steps = 48; }
                for (var i = 0; i < steps; i++) {
                    var a0 = startDeg - solidDeg * i / steps;
                    var a1 = startDeg - solidDeg * (i + 1) / steps - 0.7;
                    dc.setColor(lerpColor(deep, color,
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
                dc.setColor(lerpColor(color, TRACK,
                                      i.toFloat() / fadeSteps),
                            Graphics.COLOR_TRANSPARENT);
                dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE,
                           a0.toNumber(), a1.toNumber());
            }
        }
        dc.setPenWidth(1);
    }

    // Small gauge tick between two radii at a Garmin-convention angle.
    hidden function drawTick(dc as Graphics.Dc, cx as Number,
                             cy as Number, r0 as Number, r1 as Number,
                             deg as Float, color as Number,
                             penWidth as Number) as Void {
        var a = deg * 3.14159 / 180.0;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(penWidth);
        var x0 = cx + (r0 * Math.cos(a)).toNumber();
        var y0 = cy - (r0 * Math.sin(a)).toNumber();
        var x1 = cx + (r1 * Math.cos(a)).toNumber();
        var y1 = cy - (r1 * Math.sin(a)).toNumber();
        dc.drawLine(x0, y0, x1, y1);
        // Round caps: tick reads as a capsule rounded rectangle.
        dc.fillCircle(x0, y0, penWidth / 2);
        dc.fillCircle(x1, y1, penWidth / 2);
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
        var pts = [];
        var steps = (deg1 - deg0) / 2;
        for (var i = 0; i <= steps; i++) {
            var a = (deg0 + i * 2) * 3.14159 / 180.0;
            pts.add([cx + (rOuter * Math.cos(a)).toNumber(),
                     cy - (rOuter * Math.sin(a)).toNumber()]);
        }
        for (var i = steps; i >= 0; i--) {
            var a = (deg0 + i * 2) * 3.14159 / 180.0;
            pts.add([cx + (rInner * Math.cos(a)).toNumber(),
                     cy - (rInner * Math.sin(a)).toNumber()]);
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(pts);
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
        drawRingArc(dc, cx, cy, 219, 6, 80, 340.0, frac, color);

        // Inner hairline r=206, gap at the top sector, plus capsule
        // gauge ticks. The tick right of the battery (k=0 in v14) is
        // removed: it had no counterpart on the left (user feedback).
        dc.setColor(0x222222, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawArc(cx, cy, 206, Graphics.ARC_CLOCKWISE, 160, -160);
        for (var k = 1; k < 10; k++) {
            drawTick(dc, cx, cy, 207, 214, 73.0 - k * 32.6,
                     TICK_GREY, 5);
        }

        // Top gold sector (inner r=194) with number + small bolt
        // engraved directly (no battery box, v15 tweak A). Sector
        // follows the ring color (including low-battery red); glyphs
        // stay black. Number+bolt group is centered as a whole, so
        // 1- and 3-digit values stay centered with the bolt following.
        drawSector(dc, cx, cy, 222, 194, 80, 100, color);
        var text = battery.toNumber().toString();
        var font = fontOr(_fontBatt, Graphics.FONT_XTINY);
        var tw = dc.getTextWidthInPixels(text, font);
        var total = tw + 20; // 10 gap + 10 bolt width (preview)
        var startX = cx - total / 2;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(startX + tw / 2, 19, font, text,
                    Graphics.TEXT_JUSTIFY_CENTER |
                    Graphics.TEXT_JUSTIFY_VCENTER);
        var bx = startX + tw + 15; // bolt center x (preview 248 @86)
        dc.fillPolygon([[bx + 3, 8], [bx - 5, 19], [bx, 19],
                        [bx - 3, 28], [bx + 5, 15], [bx, 15]]);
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

    // Bottom rings: precipitation (left) and Body Battery (right).
    hidden function drawBottomRings(dc as Graphics.Dc,
                                    dataColor as Number) as Void {
        var color = Settings.ringColor();
        var ringY = 312;
        var rainCx = 158;
        var bbCx = 296;

        var weather = readWeather();
        var rain = numOrNull(weather[0]);
        var condN = numOrNull(weather[1]);
        var cond = (condN != null) ? condN : -1;
        var rainFrac = 0.0;
        var rainText = "--%";
        if (rain != null) {
            var clamped = rain;
            if (clamped < 0) { clamped = 0; }
            if (clamped > 100) { clamped = 100; }
            rainFrac = clamped / 100.0;
            rainText = clamped.toString() + "%";
        }
        drawRingArc(dc, rainCx, ringY, 44, 5, 90, 360.0, rainFrac, color);
        drawRingText(dc, rainCx, ringY, rainText, dataColor);
        drawSmallRingTexture(dc, rainCx, ringY, color);
        drawConditionIcon(dc, rainCx, 376, cond);

        var bbFrac = 0.0;
        var bbText = "--";
        if (_bodyBattery != null) {
            var bb = _bodyBattery;
            if (bb < 0) { bb = 0; }
            if (bb > 100) { bb = 100; }
            bbFrac = bb / 100.0;
            bbText = bb.toString();
        }
        drawRingArc(dc, bbCx, ringY, 44, 5, 90, 360.0, bbFrac, color);
        drawRingText(dc, bbCx, ringY, bbText, dataColor);
        drawSmallRingTexture(dc, bbCx, ringY, color);
        drawBodyBatteryIcon(dc, bbCx, 384);
    }

    // Quarter ticks (0/25/50/75) inside a small ring + gold start dot
    // at 12 o'clock on the ring.
    hidden function drawSmallRingTexture(dc as Graphics.Dc,
                                         cx as Number, cy as Number,
                                         color as Number) as Void {
        var degs = [0.0, -90.0, 180.0];
        for (var i = 0; i < 3; i++) {
            drawTick(dc, cx, cy, 36, 40, degs[i], TICK_GREY, 4);
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy - 44, 4);
    }

    hidden function drawRingText(dc as Graphics.Dc, cx as Number,
                                 cy as Number, text as String,
                                 color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy, fontOr(_fontRing, Graphics.FONT_MEDIUM),
                    text,
                    Graphics.TEXT_JUSTIFY_CENTER |
                    Graphics.TEXT_JUSTIFY_VCENTER);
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

    hidden function timeString(clock as System.ClockTime) as String {
        var hour = clock.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        return hour.format("%02d") + ":" + clock.min.format("%02d");
    }

    hidden function drawTime(dc as Graphics.Dc, w as Number,
                             clock as System.ClockTime,
                             color as Number) as Void {
        var font = fontOr(_fontTime, Graphics.FONT_NUMBER_HOT);
        var text = timeString(clock);
        // Comfortaa digits are proportional, so each digit sits in a
        // tabular cell (width = widest digit) centered on its cell:
        // the colon stays dead center AND the whole group is centered
        // (preview render_preview_v15.py). Cell centers are at
        // -1.5/-0.5/+0.5/+1.5 cells from the colon center, offset by
        // half the colon width.
        var cell = 0;
        for (var i = 0; i < 10; i++) {
            var dw = dc.getTextWidthInPixels(i.toString(), font);
            if (dw > cell) { cell = dw; }
        }
        var colonW = dc.getTextWidthInPixels(":", font);
        var pos = [-3, -1, 1, 3]; // half-cell units
        var idx = [0, 1, 3, 4];
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < 4; i++) {
            var cx = w / 2 + pos[i] * cell / 2 +
                     ((pos[i] > 0) ? colonW / 2 : -colonW / 2);
            dc.drawText(cx, 158, font,
                        text.substring(idx[i], idx[i] + 1),
                        Graphics.TEXT_JUSTIFY_CENTER |
                        Graphics.TEXT_JUSTIFY_VCENTER);
        }
        // Colon drawn separately so it can breathe in partial updates;
        // clip fixed at screen center (colon ink shifted up in
        // drawColon, clip covers both positions).
        var fontH = dc.getFontHeight(font);
        _colonX = w / 2 - colonW / 2 - 2;
        _colonY = 158 - fontH / 2 - 17;
        _colonW = colonW + 4;
        _colonH = fontH + 17;
        drawColon(dc);
    }

    // ---- steps / heart rate ----------------------------------------------

    hidden function drawStepsHeart(dc as Graphics.Dc,
                                   dataColor as Number) as Void {
        var font = fontOr(_fontData, Graphics.FONT_MEDIUM);
        var y = 232;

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

        // The NUMBER is centered on its ring center below (158/296,
        // same axis as ring + weather/figure icon); the icon sits
        // left of the number and moves with its width.
        var sw = dc.getTextWidthInPixels(steps, font);
        drawStepsIcon(dc, 158 - sw / 2 - 8 - 15, y - 6, STEP_GREEN);
        dc.setColor(dataColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(158, y, font, steps,
                    Graphics.TEXT_JUSTIFY_CENTER |
                    Graphics.TEXT_JUSTIFY_VCENTER);

        var hw = dc.getTextWidthInPixels(hrText, font);
        drawHeartIcon(dc, 296 - hw / 2 - 8 - 13, y, HEART_RED);
        dc.setColor(dataColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(296, y, font, hrText,
                    Graphics.TEXT_JUSTIFY_CENTER |
                    Graphics.TEXT_JUSTIFY_VCENTER);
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
                // Pale-yellow crescent + white sparkle stars.
                dc.setColor(0xFAE6A0, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(cx - 2, cy, 12);
                dc.setColor(Graphics.COLOR_BLACK,
                            Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(cx + 4, cy - 3, 11);
                var stars = [[13, -10], [18, 1], [10, 9]];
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

    // Body Battery: Garmin-style blue arms-up bust figure (no gauge
    // arc, no bolt, no legs), preview center (296,384), (90,170,255).
    hidden function drawBodyBatteryIcon(dc as Graphics.Dc,
                                        cx as Number,
                                        cy as Number) as Void {
        dc.setColor(0x5AAAFF, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy - 7, 6);
        dc.fillPolygon([[cx - 13, cy - 12], [cx - 7, cy - 15],
                        [cx - 4, cy - 3], [cx + 4, cy - 3],
                        [cx + 7, cy - 15], [cx + 13, cy - 12],
                        [cx + 9, cy + 2], [cx + 8, cy + 16],
                        [cx - 8, cy + 16], [cx - 9, cy + 2]]);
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
