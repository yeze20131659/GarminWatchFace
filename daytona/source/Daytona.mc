import Toybox.Application;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

class DaytonaApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function getInitialView() { return [new DaytonaView()]; }
}

class DaytonaView extends WatchUi.WatchFace {
    hidden var _bbId as Complications.Id or Null = null;
    hidden var _hrId as Complications.Id or Null = null;
    hidden var _recId as Complications.Id or Null = null;
    hidden var _bb as Number or Null = null;
    hidden var _hr as Number or Null = null;
    hidden var _recMin as Number or Null = null;
    hidden var _sleep as Boolean = false;
    hidden var _bg as BitmapResource or Null = null;
    hidden var _cache as Dictionary = {};

    function initialize() {
        WatchFace.initialize();
        try { _bbId = new Complications.Id(Complications.COMPLICATION_TYPE_BODY_BATTERY); } catch (e) {}
        try { _hrId = new Complications.Id(Complications.COMPLICATION_TYPE_HEART_RATE); } catch (e) {}
        try { _recId = new Complications.Id(Complications.COMPLICATION_TYPE_RECOVERY_TIME); } catch (e) {}
    }
    function onLayout(dc as Graphics.Dc) as Void {
        try { _bg = WatchUi.loadResource($.Rez.Drawables.Bg) as BitmapResource; } catch (e) {}
    }
    hidden function num(v as Lang.Object or Null) as Number or Null {
        if (v instanceof Lang.Number) { return v as Lang.Number; }
        if (v instanceof Lang.Float || v instanceof Lang.Double) { return (v as Lang.Float).toNumber(); }
        if (v instanceof Lang.String) { return (v as Lang.String).toNumber(); }
        return null;
    }
    hidden function val(id as Complications.Id or Null) as Number or Null {
        if (id == null) { return null; }
        try { var c = Complications.getComplication(id); if (c != null) { return num(c.value); } } catch (e) {}
        return null;
    }
    hidden function refresh() as Void {
        _bb = val(_bbId); _hr = val(_hrId); _recMin = val(_recId);
    }
    function onShow() as Void {
        try {
            Complications.registerComplicationChangeCallback(method(:onComp));
            if (_bbId != null) { Complications.subscribeToUpdates(_bbId); }
            if (_hrId != null) { Complications.subscribeToUpdates(_hrId); }
            if (_recId != null) { Complications.subscribeToUpdates(_recId); }
        } catch (e) {}
        refresh();
    }
    function onHide() as Void { try { Complications.unsubscribeFromAllUpdates(); } catch (e) {} }
    function onComp(id as Complications.Id) as Void { refresh(); WatchUi.requestUpdate(); }
    function onEnterSleep() as Void { _sleep = true; WatchUi.requestUpdate(); }
    function onExitSleep() as Void { _sleep = false; refresh(); WatchUi.requestUpdate(); }

    hidden function bmp(id as Lang.ResourceId) as BitmapResource or Null {
        var key = id.toString();
        if (_cache.hasKey(key)) { return _cache[key] as BitmapResource or Null; }
        var b = null;
        try { b = WatchUi.loadResource(id) as BitmapResource; } catch (e) {}
        _cache[key] = b;
        return b;
    }
    hidden function drawRes(dc as Graphics.Dc, id as Lang.ResourceId) as Void {
        var b = bmp(id);
        if (b != null) { dc.drawBitmap(0, 0, b); }
    }
    hidden function clampIdx(frac as Float) as Number {
        if (frac < 0.0) { frac = 0.0; }
        if (frac > 1.0) { frac = 1.0; }
        return (frac * 27.0 + 0.5).toNumber();
    }
    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (_sleep) {
            var t = System.getClockTime();
            dc.setColor(0x8A6D2F, Graphics.COLOR_TRANSPARENT);
            dc.drawText(227, 200, Graphics.FONT_NUMBER_MEDIUM,
                t.hour.format("%02d") + ":" + t.min.format("%02d"),
                Graphics.TEXT_JUSTIFY_CENTER);
            return;
        }
        refresh();
        if (_bg != null) { dc.drawBitmap(0, 0, _bg); }
        var hours = [$.Rez.Drawables.Hour00, $.Rez.Drawables.Hour01, $.Rez.Drawables.Hour02, $.Rez.Drawables.Hour03, $.Rez.Drawables.Hour04, $.Rez.Drawables.Hour05, $.Rez.Drawables.Hour06, $.Rez.Drawables.Hour07, $.Rez.Drawables.Hour08, $.Rez.Drawables.Hour09, $.Rez.Drawables.Hour10, $.Rez.Drawables.Hour11, $.Rez.Drawables.Hour12, $.Rez.Drawables.Hour13, $.Rez.Drawables.Hour14, $.Rez.Drawables.Hour15, $.Rez.Drawables.Hour16, $.Rez.Drawables.Hour17, $.Rez.Drawables.Hour18, $.Rez.Drawables.Hour19, $.Rez.Drawables.Hour20, $.Rez.Drawables.Hour21, $.Rez.Drawables.Hour22, $.Rez.Drawables.Hour23, $.Rez.Drawables.Hour24, $.Rez.Drawables.Hour25, $.Rez.Drawables.Hour26, $.Rez.Drawables.Hour27, $.Rez.Drawables.Hour28, $.Rez.Drawables.Hour29, $.Rez.Drawables.Hour30, $.Rez.Drawables.Hour31, $.Rez.Drawables.Hour32, $.Rez.Drawables.Hour33, $.Rez.Drawables.Hour34, $.Rez.Drawables.Hour35, $.Rez.Drawables.Hour36, $.Rez.Drawables.Hour37, $.Rez.Drawables.Hour38, $.Rez.Drawables.Hour39, $.Rez.Drawables.Hour40, $.Rez.Drawables.Hour41, $.Rez.Drawables.Hour42, $.Rez.Drawables.Hour43, $.Rez.Drawables.Hour44, $.Rez.Drawables.Hour45, $.Rez.Drawables.Hour46, $.Rez.Drawables.Hour47, $.Rez.Drawables.Hour48, $.Rez.Drawables.Hour49, $.Rez.Drawables.Hour50, $.Rez.Drawables.Hour51, $.Rez.Drawables.Hour52, $.Rez.Drawables.Hour53, $.Rez.Drawables.Hour54, $.Rez.Drawables.Hour55, $.Rez.Drawables.Hour56, $.Rez.Drawables.Hour57, $.Rez.Drawables.Hour58, $.Rez.Drawables.Hour59];
        var mins = [$.Rez.Drawables.Min00, $.Rez.Drawables.Min01, $.Rez.Drawables.Min02, $.Rez.Drawables.Min03, $.Rez.Drawables.Min04, $.Rez.Drawables.Min05, $.Rez.Drawables.Min06, $.Rez.Drawables.Min07, $.Rez.Drawables.Min08, $.Rez.Drawables.Min09, $.Rez.Drawables.Min10, $.Rez.Drawables.Min11, $.Rez.Drawables.Min12, $.Rez.Drawables.Min13, $.Rez.Drawables.Min14, $.Rez.Drawables.Min15, $.Rez.Drawables.Min16, $.Rez.Drawables.Min17, $.Rez.Drawables.Min18, $.Rez.Drawables.Min19, $.Rez.Drawables.Min20, $.Rez.Drawables.Min21, $.Rez.Drawables.Min22, $.Rez.Drawables.Min23, $.Rez.Drawables.Min24, $.Rez.Drawables.Min25, $.Rez.Drawables.Min26, $.Rez.Drawables.Min27, $.Rez.Drawables.Min28, $.Rez.Drawables.Min29, $.Rez.Drawables.Min30, $.Rez.Drawables.Min31, $.Rez.Drawables.Min32, $.Rez.Drawables.Min33, $.Rez.Drawables.Min34, $.Rez.Drawables.Min35, $.Rez.Drawables.Min36, $.Rez.Drawables.Min37, $.Rez.Drawables.Min38, $.Rez.Drawables.Min39, $.Rez.Drawables.Min40, $.Rez.Drawables.Min41, $.Rez.Drawables.Min42, $.Rez.Drawables.Min43, $.Rez.Drawables.Min44, $.Rez.Drawables.Min45, $.Rez.Drawables.Min46, $.Rez.Drawables.Min47, $.Rez.Drawables.Min48, $.Rez.Drawables.Min49, $.Rez.Drawables.Min50, $.Rez.Drawables.Min51, $.Rez.Drawables.Min52, $.Rez.Drawables.Min53, $.Rez.Drawables.Min54, $.Rez.Drawables.Min55, $.Rez.Drawables.Min56, $.Rez.Drawables.Min57, $.Rez.Drawables.Min58, $.Rez.Drawables.Min59];
        var ndlL = [$.Rez.Drawables.NdlL00, $.Rez.Drawables.NdlL01, $.Rez.Drawables.NdlL02, $.Rez.Drawables.NdlL03, $.Rez.Drawables.NdlL04, $.Rez.Drawables.NdlL05, $.Rez.Drawables.NdlL06, $.Rez.Drawables.NdlL07, $.Rez.Drawables.NdlL08, $.Rez.Drawables.NdlL09, $.Rez.Drawables.NdlL10, $.Rez.Drawables.NdlL11, $.Rez.Drawables.NdlL12, $.Rez.Drawables.NdlL13, $.Rez.Drawables.NdlL14, $.Rez.Drawables.NdlL15, $.Rez.Drawables.NdlL16, $.Rez.Drawables.NdlL17, $.Rez.Drawables.NdlL18, $.Rez.Drawables.NdlL19, $.Rez.Drawables.NdlL20, $.Rez.Drawables.NdlL21, $.Rez.Drawables.NdlL22, $.Rez.Drawables.NdlL23, $.Rez.Drawables.NdlL24, $.Rez.Drawables.NdlL25, $.Rez.Drawables.NdlL26, $.Rez.Drawables.NdlL27];
        var ndlR = [$.Rez.Drawables.NdlR00, $.Rez.Drawables.NdlR01, $.Rez.Drawables.NdlR02, $.Rez.Drawables.NdlR03, $.Rez.Drawables.NdlR04, $.Rez.Drawables.NdlR05, $.Rez.Drawables.NdlR06, $.Rez.Drawables.NdlR07, $.Rez.Drawables.NdlR08, $.Rez.Drawables.NdlR09, $.Rez.Drawables.NdlR10, $.Rez.Drawables.NdlR11, $.Rez.Drawables.NdlR12, $.Rez.Drawables.NdlR13, $.Rez.Drawables.NdlR14, $.Rez.Drawables.NdlR15, $.Rez.Drawables.NdlR16, $.Rez.Drawables.NdlR17, $.Rez.Drawables.NdlR18, $.Rez.Drawables.NdlR19, $.Rez.Drawables.NdlR20, $.Rez.Drawables.NdlR21, $.Rez.Drawables.NdlR22, $.Rez.Drawables.NdlR23, $.Rez.Drawables.NdlR24, $.Rez.Drawables.NdlR25, $.Rez.Drawables.NdlR26, $.Rez.Drawables.NdlR27];
        var ndlB = [$.Rez.Drawables.NdlB00, $.Rez.Drawables.NdlB01, $.Rez.Drawables.NdlB02, $.Rez.Drawables.NdlB03, $.Rez.Drawables.NdlB04, $.Rez.Drawables.NdlB05, $.Rez.Drawables.NdlB06, $.Rez.Drawables.NdlB07, $.Rez.Drawables.NdlB08, $.Rez.Drawables.NdlB09, $.Rez.Drawables.NdlB10, $.Rez.Drawables.NdlB11, $.Rez.Drawables.NdlB12, $.Rez.Drawables.NdlB13, $.Rez.Drawables.NdlB14, $.Rez.Drawables.NdlB15, $.Rez.Drawables.NdlB16, $.Rez.Drawables.NdlB17, $.Rez.Drawables.NdlB18, $.Rez.Drawables.NdlB19, $.Rez.Drawables.NdlB20, $.Rez.Drawables.NdlB21, $.Rez.Drawables.NdlB22, $.Rez.Drawables.NdlB23, $.Rez.Drawables.NdlB24, $.Rez.Drawables.NdlB25, $.Rez.Drawables.NdlB26, $.Rez.Drawables.NdlB27];
        var t = System.getClockTime();
        var hourIdx = ((t.hour % 12) * 5 + t.min / 12) % 60;
        drawRes(dc, hours[hourIdx]);
        drawRes(dc, mins[t.min % 60]);
        var hrFrac = (_hr != null) ? ((_hr - 40).toFloat() / 160.0) : 0.0;
        var bbFrac = (_bb != null) ? (_bb.toFloat() / 100.0) : 0.0;
        var recH = (_recMin != null) ? (_recMin / 60) : 0;
        var recFrac = recH.toFloat() / 72.0;
        drawRes(dc, ndlL[clampIdx(hrFrac)]);
        drawRes(dc, ndlR[clampIdx(bbFrac)]);
        drawRes(dc, ndlB[clampIdx(recFrac)]);
        dc.setColor(0x2A1F08, Graphics.COLOR_TRANSPARENT);
        dc.drawText(131, 238, Graphics.FONT_MEDIUM,
            (_hr != null) ? _hr.toString() : "--", Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(320, 238, Graphics.FONT_MEDIUM,
            (_bb != null) ? _bb.toString() : "--", Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(227, 345, Graphics.FONT_MEDIUM,
            (_recMin != null) ? (recH.toString() + "h") : "--", Graphics.TEXT_JUSTIFY_CENTER);
    }
}
