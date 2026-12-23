import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.System;
import Toybox.Math;
import Toybox.ActivityMonitor;
import Toybox.Time;
import Toybox.Lang;

/* Runner Pulse - native 390x390 (FR165 AMOLED). */
class RunnerPulseView extends WatchUi.WatchFace {

    private const BG      = 0x0A0A0A;
    private const PRIMARY = 0xFF6B00;
    private const CYAN    = 0x00BFFF;
    private const WHITE   = 0xFFFFFF;
    private const GREY    = 0x888888;
    private const RING_BG = 0x222222;

    private var _k as Float = 1.0;
    private var _hr as Number = 0;
    private var _steps as Number = 0;
    private var _battery as Number = 100;

    private function X(v) as Number { return (v * _k).toNumber(); }

    function initialize() { WatchFace.initialize(); }
    function onLayout(dc as Graphics.Dc) as Void { _k = dc.getWidth() / 390.0; }

    function onUpdate(dc as Graphics.Dc) as Void {
        _k = dc.getWidth() / 390.0;
        var info = Time.Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        _updateSensors();

        dc.setColor(BG, BG);
        dc.clear();

        _drawSecondRing(dc, info.sec);
        _drawBattery(dc);
        _drawDate(dc, info);
        _drawTime(dc, info);
        _drawMetrics(dc);
    }

    private function _updateSensors() as Void {
        try {
            var i = ActivityMonitor.getInfo();
            if (i != null && i.steps != null) { _steps = i.steps; }
        } catch (e) { _steps = 0; }
        try {
            _hr = 0;
            var h = ActivityMonitor.getHeartRateHistory(null, true);
            if (h != null) {
                var nowSec = Time.now().value();
                for (var k = 0; k < 40; k++) {
                    var s = h.next();
                    if (s == null) { break; }
                    if (s.heartRate == null) { continue; }
                    var rate = s.heartRate;
                    if (rate <= 0 || rate >= 240 || rate == ActivityMonitor.INVALID_HR_SAMPLE) { continue; }
                    if (s.when != null) {
                        var age = nowSec - s.when.value();
                        if (age > 300) { continue; }
                    }
                    _hr = rate;
                    break;
                }
            }
        } catch (e) { _hr = 0; }
        try {
            var st = System.getSystemStats();
            if (st != null && st.battery != null) { _battery = st.battery.toNumber(); }
        } catch (e) { _battery = 100; }
    }

    private function _drawSecondRing(dc as Graphics.Dc, seconds as Number) as Void {
        var r = 178;
        dc.setColor(RING_BG, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(8);
        dc.drawCircle(X(195), X(195), X(r));
        var n = 60;
        var active = (seconds * n) / 60;
        dc.setColor(PRIMARY, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < active; i++) {
            var a = (i * 6.0 - 90.0) * Math.PI / 180.0;
            dc.fillCircle(X(195) + Math.cos(a) * X(r), X(195) + Math.sin(a) * X(r), X(4));
        }
    }

    private function _drawBattery(dc as Graphics.Dc) as Void {
        var x = 179, y = 29, w = 32, h = 16;
        dc.setColor(GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(X(x), X(y), X(w), X(h));
        dc.fillRectangle(X(x + w + 2), X(y + 5), X(4), X(6));
        dc.setColor(_battery > 30 ? PRIMARY : GREY, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(X(x + 3), X(y + 3), X((w - 6) * _battery / 100), X(h - 6));
    }

    private function _drawDate(dc as Graphics.Dc, info) as Void {
        var dayStr = "";
        switch (info.day_of_week) {
            case 1: dayStr = WatchUi.loadResource(Rez.Strings.Day0); break;
            case 2: dayStr = WatchUi.loadResource(Rez.Strings.Day1); break;
            case 3: dayStr = WatchUi.loadResource(Rez.Strings.Day2); break;
            case 4: dayStr = WatchUi.loadResource(Rez.Strings.Day3); break;
            case 5: dayStr = WatchUi.loadResource(Rez.Strings.Day4); break;
            case 6: dayStr = WatchUi.loadResource(Rez.Strings.Day5); break;
            case 7: dayStr = WatchUi.loadResource(Rez.Strings.Day6); break;
            default: dayStr = ""; break;
        }
        var monStr = "";
        switch (info.month) {
            case 1:  monStr = WatchUi.loadResource(Rez.Strings.Mon1); break;
            case 2:  monStr = WatchUi.loadResource(Rez.Strings.Mon2); break;
            case 3:  monStr = WatchUi.loadResource(Rez.Strings.Mon3); break;
            case 4:  monStr = WatchUi.loadResource(Rez.Strings.Mon4); break;
            case 5:  monStr = WatchUi.loadResource(Rez.Strings.Mon5); break;
            case 6:  monStr = WatchUi.loadResource(Rez.Strings.Mon6); break;
            case 7:  monStr = WatchUi.loadResource(Rez.Strings.Mon7); break;
            case 8:  monStr = WatchUi.loadResource(Rez.Strings.Mon8); break;
            case 9:  monStr = WatchUi.loadResource(Rez.Strings.Mon9); break;
            case 10: monStr = WatchUi.loadResource(Rez.Strings.Mon10); break;
            case 11: monStr = WatchUi.loadResource(Rez.Strings.Mon11); break;
            case 12: monStr = WatchUi.loadResource(Rez.Strings.Mon12); break;
            default: monStr = ""; break;
        }
        dc.setColor(GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(X(195), X(72), Graphics.FONT_XTINY,
                    dayStr + ", " + info.day.toString() + " " + monStr,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function _drawTime(dc as Graphics.Dc, info) as Void {
        var hh = info.hour, mm = info.min, ss = info.sec;
        var t = (hh < 10 ? "0" : "") + hh.toString() + ":" + (mm < 10 ? "0" : "") + mm.toString();
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(X(195), X(180), Graphics.FONT_NUMBER_MEDIUM, t,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(CYAN, Graphics.COLOR_TRANSPARENT);
        dc.drawText(X(195), X(262), Graphics.FONT_SMALL,
                    (ss < 10 ? "0" : "") + ss.toString(),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function _drawMetrics(dc as Graphics.Dc) as Void {
        dc.setColor(PRIMARY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(X(145), X(315), Graphics.FONT_XTINY,
                    "HR " + (_hr > 0 ? _hr.toString() : "--"),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(CYAN, Graphics.COLOR_TRANSPARENT);
        dc.drawText(X(245), X(315), Graphics.FONT_XTINY, _steps.toString(),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
