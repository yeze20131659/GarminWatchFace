import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class DiagApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new DiagView()];
    }
}

class DiagView extends WatchUi.WatchFace {
    function initialize() { WatchFace.initialize(); }
    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        var battery = System.getSystemStats().battery;
        dc.setColor(0xD4AF37, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(5);
        dc.drawArc(w / 2, h / 2, 219, Graphics.ARC_CLOCKWISE, 90,
                   90 - (360.0 * battery / 100.0).toNumber());
        dc.setPenWidth(1);
        var clock = System.getClockTime();
        var time = clock.hour.format("%02d") + ":" +
                   clock.min.format("%02d");
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, 160, Graphics.FONT_NUMBER_HOT, time,
                    Graphics.TEXT_JUSTIFY_CENTER |
                    Graphics.TEXT_JUSTIFY_VCENTER);
        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var date = (info.month as Number).format("%02d") + "/" +
                   (info.day as Number).format("%02d");
        dc.setColor(0xBEBEBE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, 240, Graphics.FONT_MEDIUM, date,
                    Graphics.TEXT_JUSTIFY_CENTER |
                    Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(w / 2, 300, Graphics.FONT_SMALL,
                    "DIAG " + battery.toNumber().toString() + "%",
                    Graphics.TEXT_JUSTIFY_CENTER |
                    Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
