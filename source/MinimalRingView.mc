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

// MinimalRing v12: pure-black minimalist face for Fenix 9 Pro 47mm (454x454).
// Gold (#D4AF37) is used only for rings, over a dark grey track. Texture:
// metallic gradient arcs (deep gold -> gold -> fade into track at the tip),
// gauge ticks, inner hairline, gold start dots, outline icons, breathing
// colon, dim gold ring in AOD.
//  - outer ring = watch battery, icon + % embedded at 12 o'clock
//  - bottom-left ring = precipitation probability, weather icon below
//  - bottom-right ring = Body Battery, bolt icon below
// Date MM/DD（曜）, huge HH:MM truly centered (no seconds; colon breathes),
// steps (k format) / heart rate.
// Layout coordinates follow render_preview_v8.py (454x454 space).
class MinimalRingView extends WatchUi.WatchFace {

    const GOLD = 0xD4AF37;
    const TRACK = 0x3A3A3A;
    const GREY = 0xBEBEBE;
    const WHITE = 0xFFFFFF;

    hidden var _sleep as Boolean = false;
    hidden var _bbId as Complications.Id or Null = null;
    hidden var _hrId as Complications.Id or Null = null;
    hidden var _bodyBattery as Number or Null = null;
    hidden var _heartRate as Number or Null = null;

    // Custom Chakra Petch bitmap fonts (see make_fonts.py).
    hidden var _fontTime as Graphics.FontType or Null = null;
    hidden var _fontData as Graphics.FontType or Null = null;
    hidden var _fontRing as Graphics.FontType or Null = null;
    hidden var _fontDate as Graphics.FontType or Null = null;
    hidden var _fontBatt as Graphics.FontType or Null = null;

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
            _fontTime = WatchUi.loadResource($.Rez.Fonts.Chakra118)
                as FontResource;
        } catch (e) { _fontTime = null; }
        try {
            _fontData = WatchUi.loadResource($.Rez.Fonts.Chakra36)
                as FontResource;
        } catch (e) { _fontData = null; }
        try {
            _fontRing = WatchUi.loadResource($.Rez.Fonts.Chakra34)
                as FontResource;
        } catch (e) { _fontRing = null; }
        try {
            _fontDate = WatchUi.loadResource($.Rez.Fonts.Chakra30)
                as FontResource;
        } catch (e) { _fontDate = null; }
        try {
            _fontBatt = WatchUi.loadResource($.Rez.Fonts.Chakra26)
                as FontResource;
        } catch (e) { _fontBatt = null; }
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
        dc.drawText(_colonX + 2, 160,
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
        dc.drawLine(cx + (r0 * Math.cos(a)).toNumber(),
                    cy - (r0 * Math.sin(a)).toNumber(),
                    cx + (r1 * Math.cos(a)).toNumber(),
                    cy - (r1 * Math.sin(a)).toNumber());
        dc.setPenWidth(1);
    }

    hidden function ringColor(battery as Float) as Number {
        if (Settings.boolValue("lowBatteryRed", false) && battery < 20.0) {
            return 0xFF1744;
        }
        return Settings.ringColor();
    }

    // Outer battery ring r=219, label embedded at 12 o'clock (~30 deg gap).
    hidden function drawOuterRing(dc as Graphics.Dc, w as Number,
                                  h as Number, battery as Float) as Void {
        var cx = w / 2;
        var cy = h / 2;
        var frac = battery / 100.0;
        if (frac < 0.0) { frac = 0.0; }
        if (frac > 1.0) { frac = 1.0; }
        drawRingArc(dc, cx, cy, 219, 5, 75, 330.0, frac,
                    ringColor(battery));

        // Inner hairline r=206, broken at the top battery label
        // (gap 72..108 deg), plus a gauge tick every 10% of the
        // available arc on the ring's inner side.
        dc.setColor(0x222222, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawArc(cx, cy, 206, Graphics.ARC_CLOCKWISE, 72, -252);
        // Outer ticks thicker/longer than the small-ring ticks (width 3,
        // r209..216) so they carry the same visual weight at r=219;
        // same grey as the small ticks. Inner end stays clear of the
        // r=206 hairline, outer end meets the ring's inner edge.
        for (var k = 0; k < 10; k++) {
            drawTick(dc, cx, cy, 209, 216, 75.0 - k * 33.0, 0x6E6E6E, 3);
        }

        // Battery icon + % sitting in the gap, white on a black cutout.
        var text = battery.toNumber().toString() + "%";
        var font = fontOr(_fontBatt, Graphics.FONT_TINY);
        var tw = dc.getTextWidthInPixels(text, font);
        var total = 30 + 8 + tw;
        var x = cx - total / 2;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.fillRectangle(x - 8, 2, total + 16, 36);
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawRoundedRectangle(x, 11, 26, 18, 3);
        dc.fillRectangle(x + 28, 16, 3, 8);
        var fillW = (20.0 * frac).toNumber();
        if (fillW > 0) {
            dc.fillRectangle(x + 3, 14, fillW, 12);
        }
        dc.setPenWidth(1);
        dc.drawText(x + 38, 20, font, text,
                    Graphics.TEXT_JUSTIFY_LEFT |
                    Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Bottom rings: precipitation (left) and Body Battery (right).
    hidden function drawBottomRings(dc as Graphics.Dc,
                                    dataColor as Number) as Void {
        var color = Settings.ringColor();
        var ringY = 336;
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
        drawRingArc(dc, rainCx, ringY, 44, 4, 90, 360.0, rainFrac, color);
        drawRingText(dc, rainCx, ringY, rainText, dataColor);
        drawSmallRingTexture(dc, rainCx, ringY, color);
        drawConditionIcon(dc, rainCx, 402, cond, GREY);

        var bbFrac = 0.0;
        var bbText = "--";
        if (_bodyBattery != null) {
            var bb = _bodyBattery;
            if (bb < 0) { bb = 0; }
            if (bb > 100) { bb = 100; }
            bbFrac = bb / 100.0;
            bbText = bb.toString();
        }
        drawRingArc(dc, bbCx, ringY, 44, 4, 90, 360.0, bbFrac, color);
        drawRingText(dc, bbCx, ringY, bbText, dataColor);
        drawSmallRingTexture(dc, bbCx, ringY, color);
        drawBoltIcon(dc, bbCx, 402, GREY);
    }

    // Quarter ticks (0/25/50/75) inside a small ring + gold start dot
    // at 12 o'clock on the ring.
    hidden function drawSmallRingTexture(dc as Graphics.Dc,
                                         cx as Number, cy as Number,
                                         color as Number) as Void {
        var degs = [90.0, 0.0, -90.0, 180.0];
        for (var i = 0; i < 4; i++) {
            drawTick(dc, cx, cy, 38, 42, degs[i], 0x6E6E6E, 2);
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
    // Chakra30 digit ink is 21px (lineHeight == digit height by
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
        dc.setColor(GREY, Graphics.COLOR_TRANSPARENT);
        if (_fontDate != null) {
            // Digits/slash in Chakra Petch, kanji in a system font
            // matched to the digit height; both center-aligned on y=70
            // and the combined width centered as one unit.
            var kFont = kanjiFont(dc, dc.getFontHeight(_fontDate));
            var mdW = dc.getTextWidthInPixels(md, _fontDate);
            var dowW = dc.getTextWidthInPixels(dow, kFont);
            var x = (w - mdW - dowW) / 2;
            dc.drawText(x, 70, _fontDate, md,
                        Graphics.TEXT_JUSTIFY_LEFT |
                        Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(x + mdW, 70, kFont, dow,
                        Graphics.TEXT_JUSTIFY_LEFT |
                        Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            dc.drawText(w / 2, 70, Graphics.FONT_TINY, md + dow,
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
        var hh = text.substring(0, 2);
        var mm = text.substring(3, 5);
        var hhW = dc.getTextWidthInPixels(hh, font);
        var colonW = dc.getTextWidthInPixels(":", font);
        var mmW = dc.getTextWidthInPixels(mm, font);
        var tw = hhW + colonW + mmW;
        var x = (w - tw) / 2;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 160, font, hh,
                    Graphics.TEXT_JUSTIFY_LEFT |
                    Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(x + hhW + colonW, 160, font, mm,
                    Graphics.TEXT_JUSTIFY_LEFT |
                    Graphics.TEXT_JUSTIFY_VCENTER);
        // Colon drawn separately so it can breathe in partial updates.
        var fontH = dc.getFontHeight(font);
        _colonX = x + hhW - 2;
        _colonY = 160 - fontH / 2;
        _colonW = colonW + 4;
        _colonH = fontH;
        drawColon(dc);
    }

    // ---- steps / heart rate ----------------------------------------------

    hidden function drawStepsHeart(dc as Graphics.Dc,
                                   dataColor as Number) as Void {
        var font = fontOr(_fontData, Graphics.FONT_MEDIUM);
        var y = 262;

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

        // Each icon+value group is centered on its ring center below.
        var sw = 30 + 8 + dc.getTextWidthInPixels(steps, font);
        var sx = 158 - sw / 2;
        drawStepsIcon(dc, sx + 15, y - 6, GREY);
        dc.setColor(dataColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(sx + 38, y, font, steps,
                    Graphics.TEXT_JUSTIFY_LEFT |
                    Graphics.TEXT_JUSTIFY_VCENTER);

        var hw = 26 + 8 + dc.getTextWidthInPixels(hrText, font);
        var hx = 296 - hw / 2;
        drawHeartIcon(dc, hx + 13, y, GREY);
        dc.setColor(dataColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(hx + 34, y, font, hrText,
                    Graphics.TEXT_JUSTIFY_LEFT |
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

    // Grey line icons: sun / moon / cloud / rain / snow / storm / fog.
    // Precipitation icons win at night; the moon only replaces a clear sun.
    hidden function drawConditionIcon(dc as Graphics.Dc, cx as Number,
                                      cy as Number, cond as Number,
                                      color as Number) as Void {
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

        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        if (isClear && !isRain && !isSnow && !isStorm && !isFog) {
            if (isNight()) {
                // Crescent moon outline: outer arc + offset inner arc.
                dc.drawArc(cx, cy, 12, Graphics.ARC_COUNTER_CLOCKWISE,
                           60, 300);
                dc.drawArc(cx + 8, cy, 11, Graphics.ARC_COUNTER_CLOCKWISE,
                           101, 259);
            } else {
                dc.drawCircle(cx, cy, 10);
                for (var i = 0; i < 8; i++) {
                    var a = i * 3.14159 / 4.0;
                    dc.drawLine(cx + (15 * Math.cos(a)).toNumber(),
                                cy + (15 * Math.sin(a)).toNumber(),
                                cx + (20 * Math.cos(a)).toNumber(),
                                cy + (20 * Math.sin(a)).toNumber());
                }
            }
            dc.setPenWidth(1);
            return;
        }

        // Cloud outline (preview geometry, ~40px wide, base at cy+12).
        dc.drawArc(cx - 8, cy + 2, 11, Graphics.ARC_COUNTER_CLOCKWISE,
                   90, 270);
        dc.drawArc(cx + 2, cy - 4, 13, Graphics.ARC_COUNTER_CLOCKWISE,
                   0, 180);
        dc.drawArc(cx + 12, cy + 3, 9, Graphics.ARC_CLOCKWISE, 90, 270);
        dc.drawLine(cx - 19, cy + 12, cx + 21, cy + 12);
        if (isStorm) {
            drawOutlinePolygon(dc, [[cx + 3, cy + 15], [cx - 6, cy + 24],
                                    [cx - 1, cy + 24], [cx - 3, cy + 31],
                                    [cx + 7, cy + 21], [cx + 1, cy + 21]]);
        } else if (isRain) {
            dc.drawLine(cx - 10, cy + 17, cx - 14, cy + 26);
            dc.drawLine(cx + 2, cy + 17, cx - 2, cy + 26);
            dc.drawLine(cx + 14, cy + 17, cx + 10, cy + 26);
        } else if (isSnow) {
            dc.drawCircle(cx - 10, cy + 21, 2);
            dc.drawCircle(cx + 2, cy + 24, 2);
            dc.drawCircle(cx + 14, cy + 21, 2);
        } else if (isFog) {
            dc.drawLine(cx - 14, cy + 19, cx + 16, cy + 19);
            dc.drawLine(cx - 10, cy + 26, cx + 12, cy + 26);
        }
        dc.setPenWidth(1);
    }

    // ---- small icons ------------------------------------------------------

    // Closed outline polygon (pen width set by caller).
    hidden function drawOutlinePolygon(dc as Graphics.Dc,
                                       pts as Array) as Void {
        for (var i = 0; i < pts.size(); i++) {
            var p1 = pts[i] as Array;
            var p2 = pts[(i + 1) % pts.size()] as Array;
            dc.drawLine(p1[0] as Number, p1[1] as Number,
                        p2[0] as Number, p2[1] as Number);
        }
    }

    hidden function drawStepsIcon(dc as Graphics.Dc, cx as Number,
                                  cy as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawEllipse(cx - 7, cy - 4, 5, 9);
        dc.drawCircle(cx - 7, cy + 13, 4);
        dc.drawEllipse(cx + 7, cy + 2, 5, 9);
        dc.drawCircle(cx + 7, cy + 19, 4);
        dc.setPenWidth(1);
    }

    hidden function drawHeartIcon(dc as Graphics.Dc, cx as Number,
                                  cy as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawArc(cx - 6, cy - 5, 7, Graphics.ARC_COUNTER_CLOCKWISE,
                   0, 180);
        dc.drawArc(cx + 6, cy - 5, 7, Graphics.ARC_COUNTER_CLOCKWISE,
                   0, 180);
        dc.drawLine(cx - 13, cy - 5, cx, cy + 14);
        dc.drawLine(cx + 13, cy - 5, cx, cy + 14);
        dc.setPenWidth(1);
    }

    hidden function drawBoltIcon(dc as Graphics.Dc, cx as Number,
                                 cy as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        drawOutlinePolygon(dc, [[cx + 4, cy - 14], [cx - 8, cy + 3],
                                [cx - 1, cy + 3], [cx - 4, cy + 15],
                                [cx + 9, cy - 4], [cx + 1, cy - 4]]);
        dc.setPenWidth(1);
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
        dc.drawArc(w / 2, h / 2, 219, Graphics.ARC_CLOCKWISE, 75,
                   75 - (330.0 * frac).toNumber());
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
