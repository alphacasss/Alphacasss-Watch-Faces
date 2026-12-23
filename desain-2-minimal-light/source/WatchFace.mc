import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.System;
import Toybox.Math;
import Toybox.ActivityMonitor;
import Toybox.Time;
import Toybox.Lang;
import Toybox.Application;
import Toybox.Application.Properties;

/* Minimal Light - bitmap glyph/bg assets + native AA seconds dot (FR165 390x390).
   2 data slots customizable (on-watch Settings menu + Garmin Connect settings):
   0 OFF, 1 HR, 2 STRESS, 3 RECOVERY, 4 STEPS, 5 DISTANCE, 6 CALORIES, 7 BATTERY.
   Default Slot1 = HR (kiri), Slot2 = STEPS (kanan). */
class MinimalLightView extends WatchUi.WatchFace {
    private const BG = 0xF4F4F0;
    private const DOT = 0xE85D04;

    private var _hr as Number = 0;
    private var _stress as Number = -1;
    private var _recovery as Number = -1;
    private var _steps as Number = -1;
    private var _distanceKm as Float = -1.0;
    private var _calories as Number = -1;
    private var _battery as Number = 100;
    private var _slot1 as Number = 1;
    private var _slot2 as Number = 4;

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc as Graphics.Dc) as Void {}

    function onUpdate(dc as Graphics.Dc) as Void {
        var info = Time.Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        _readSlots();
        _updateSensors();

        dc.setColor(BG, BG);
        dc.clear();

        if (dc.getWidth() == 390 && dc.getHeight() == 390) {
            _update390(dc, info);
        } else {
            _updateFallback(dc, info);
        }
    }

    private function _readSlots() as Void {
        _slot1 = _readIntProperty("Slot1", 1);
        _slot2 = _readIntProperty("Slot2", 4);
    }

    private function _readIntProperty(key as String, fallback as Number) as Number {
        try {
            var v = Properties.getValue(key);
            if (v instanceof Number) {
                var n = v as Number;
                if (n >= 0 && n <= 7) { return n; }
            }
        } catch (e) {
            return fallback;
        }
        return fallback;
    }

    private function _updateSensors() as Void {
        _stress = -1;
        _recovery = -1;
        _steps = -1;
        _distanceKm = -1.0;
        _calories = -1;
        try {
            var i = ActivityMonitor.getInfo();
            if (i != null) {
                if (i.stressScore != null) {
                    var sv = i.stressScore;
                    if (sv >= 0 && sv <= 100) { _stress = sv; }
                }
                if (i.timeToRecovery != null) {
                    var rv = i.timeToRecovery;
                    if (rv >= 0) { _recovery = rv; }
                }
                if (i.steps != null) {
                    var stp = i.steps;
                    if (stp >= 0) { _steps = stp; }
                }
                if (i.distance != null) {
                    var dst = i.distance;
                    if (dst >= 0) { _distanceKm = dst.toFloat() / 100000.0; }
                }
                if (i.calories != null) {
                    var cal = i.calories;
                    if (cal >= 0) { _calories = cal; }
                }
            }
        } catch (e) {
            _stress = -1;
            _recovery = -1;
            _steps = -1;
            _distanceKm = -1.0;
            _calories = -1;
        }
        try {
            _hr = 0;
            var hist = ActivityMonitor.getHeartRateHistory(null, true);
            if (hist != null) {
                var nowSec = Time.now().value();
                for (var k = 0; k < 40; k++) {
                    var s = hist.next();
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

    private function _pad2(v as Number) as String {
        return (v < 10 ? "0" : "") + v.toString();
    }

    private function _formatSteps(n as Number) as String {
        var s = n.toString();
        var len = s.length();
        if (len <= 3) { return s; }
        var out = "";
        for (var i = 0; i < len; i++) {
            if (i > 0 && ((len - i) % 3) == 0) { out += "."; }
            out += s.substring(i, i + 1);
        }
        return out;
    }

    private function _dayStr(dow as Number) as String {
        var s = "";
        switch (dow) {
            case 1: s = WatchUi.loadResource(Rez.Strings.Day0); break;
            case 2: s = WatchUi.loadResource(Rez.Strings.Day1); break;
            case 3: s = WatchUi.loadResource(Rez.Strings.Day2); break;
            case 4: s = WatchUi.loadResource(Rez.Strings.Day3); break;
            case 5: s = WatchUi.loadResource(Rez.Strings.Day4); break;
            case 6: s = WatchUi.loadResource(Rez.Strings.Day5); break;
            case 7: s = WatchUi.loadResource(Rez.Strings.Day6); break;
            default: s = ""; break;
        }
        return s;
    }

    private function _monStr(m as Number) as String {
        var s = "";
        switch (m) {
            case 1:  s = WatchUi.loadResource(Rez.Strings.Mon1); break;
            case 2:  s = WatchUi.loadResource(Rez.Strings.Mon2); break;
            case 3:  s = WatchUi.loadResource(Rez.Strings.Mon3); break;
            case 4:  s = WatchUi.loadResource(Rez.Strings.Mon4); break;
            case 5:  s = WatchUi.loadResource(Rez.Strings.Mon5); break;
            case 6:  s = WatchUi.loadResource(Rez.Strings.Mon6); break;
            case 7:  s = WatchUi.loadResource(Rez.Strings.Mon7); break;
            case 8:  s = WatchUi.loadResource(Rez.Strings.Mon8); break;
            case 9:  s = WatchUi.loadResource(Rez.Strings.Mon9); break;
            case 10: s = WatchUi.loadResource(Rez.Strings.Mon10); break;
            case 11: s = WatchUi.loadResource(Rez.Strings.Mon11); break;
            case 12: s = WatchUi.loadResource(Rez.Strings.Mon12); break;
            default: s = ""; break;
        }
        return s;
    }

    private function _pt(v as Numeric) as Number {
        return (v + 0.5).toNumber();
    }

    private function _drawDot(dc as Graphics.Dc, sec as Number) as Void {
        var ang = sec * 6.0 * Math.PI / 180.0;
        var dx = 195.0 + Math.sin(ang) * 178.75;
        var dy = 195.0 - Math.cos(ang) * 178.75;
        dc.setAntiAlias(true);
        dc.setColor(DOT, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(_pt(dx), _pt(dy), 5);
        dc.setAntiAlias(false);
    }

    private function _metricLabel(metric as Number) as String {
        switch (metric) {
            case 2: return "STRESS";
            case 3: return "RECOVERY";
            case 4: return "STEPS";
            case 5: return "DIST KM";
            case 6: return "KCAL";
            case 7: return "BATTERY";
        }
        return "";
    }

    private function _metricValue(metric as Number) as String {
        if (metric == 2) { return _stress >= 0 ? _stress.toString() : "--"; }
        if (metric == 3) { return _recovery >= 0 ? _recovery.toString() + "j" : "--"; }
        if (metric == 4) { return _steps >= 0 ? _formatSteps(_steps) : "--"; }
        if (metric == 5) { return _distanceKm >= 0.0 ? _distanceKm.format("%.1f") : "--"; }
        if (metric == 6) { return _calories >= 0 ? _calories.toString() : "--"; }
        if (metric == 7) {
            var b = _battery;
            if (b < 0) { b = 0; }
            if (b > 100) { b = 100; }
            return b.toString() + "%";
        }
        return "";
    }

    private function _drawSlot(dc as Graphics.Dc, metric as Number, cx24 as Numeric) as Void {
        if (metric == 0) { return; }
        var cx = cx24 * 1.625;
        if (metric == 1) {
            _drawText(dc, "@ " + (_hr > 0 ? _hr.toString() : "--"),
                      GenData.HR_CHARS, GenData.HR_ADV, GenData.HR_X, GenData.HR_Y, GenData.HR_BMP, GenData.HR_SPACE,
                      cx, 199 * 1.625, true);
            return;
        }
        var label = _metricLabel(metric);
        var value = _metricValue(metric);
        if (label.length() > 0) {
            _drawText(dc, label,
                      GenData.SL_CHARS, GenData.SL_ADV, GenData.SL_X, GenData.SL_Y, GenData.SL_BMP, GenData.SL_SPACE,
                      cx, 185 * 1.625, true);
        }
        if (value.length() > 0) {
            _drawText(dc, value,
                      GenData.ST_CHARS, GenData.ST_ADV, GenData.ST_X, GenData.ST_Y, GenData.ST_BMP, GenData.ST_SPACE,
                      cx, 204 * 1.625, true);
        }
    }

    private function _update390(dc as Graphics.Dc, info) as Void {
        var bg = WatchUi.loadResource(Rez.Drawables.Bg) as WatchUi.BitmapResource;
        if (bg != null) { dc.drawBitmap(0, 0, bg); }

        _drawDot(dc, info.sec);

        var bat = _battery;
        if (bat < 0) { bat = 0; }
        if (bat > 100) { bat = 100; }
        var bmp = WatchUi.loadResource(GenData.BAT[bat]) as WatchUi.BitmapResource;
        if (bmp != null) { dc.drawBitmap(GenData.BAT_000_X, GenData.BAT_000_Y, bmp); }

        var dt = _dayStr(info.day_of_week) + ", " + info.day.toString() + " " + _monStr(info.month);
        _drawText(dc, dt,
                  GenData.DT_CHARS, GenData.DT_ADV, GenData.DT_X, GenData.DT_Y, GenData.DT_BMP, GenData.DT_SPACE,
                  120 * 1.625, 52 * 1.625, true);
        _drawText(dc, _pad2(info.hour) + ":" + _pad2(info.min),
                  GenData.TM_CHARS, GenData.TM_ADV, GenData.TM_X, GenData.TM_Y, GenData.TM_BMP, GenData.TM_SPACE,
                  120 * 1.625, 134 * 1.625, true);
        _drawSlot(dc, _slot1, 80);
        _drawSlot(dc, _slot2, 158);
    }

    private function _fallbackText(metric as Number) as String {
        if (metric == 0) { return ""; }
        if (metric == 1) { return "HR " + (_hr > 0 ? _hr.toString() : "--"); }
        return _metricLabel(metric) + " " + _metricValue(metric);
    }

    private function _updateFallback(dc as Graphics.Dc, info) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(0x1B263B, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h / 2, Graphics.FONT_MEDIUM, _pad2(info.hour) + ":" + _pad2(info.min),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(0x8A8A8A, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h / 2 - h / 5, Graphics.FONT_TINY, _fallbackText(_slot1),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(w / 2, h / 2 + h / 5, Graphics.FONT_TINY, _fallbackText(_slot2),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function _px(v as Numeric) as Number {
        if (v >= 0) { return (v + 0.5).toNumber(); }
        return (v - 0.5).toNumber();
    }

    private function _tw(text as String, adv as Array, chars as String, sp as Numeric) as Numeric {
        var total = 0.0;
        for (var i = 0; i < text.length(); i++) {
            var ch = text.substring(i, i + 1);
            if (ch.equals(" ")) { total += sp; }
            else {
                var idx = chars.find(ch);
                if (idx != null) { total += adv[idx] as Numeric; }
            }
        }
        return total;
    }

    private function _drawText(dc as Graphics.Dc, text as String, chars as String, adv as Array,
                               xs as Array, ys as Array, bmps as Array, sp as Numeric,
                               cx as Numeric, baseline as Numeric, center as Boolean) as Void {
        var pen = cx;
        if (center) { pen = cx - _tw(text, adv, chars, sp) / 2.0; }
        for (var i = 0; i < text.length(); i++) {
            var ch = text.substring(i, i + 1);
            if (ch.equals(" ")) { pen += sp; }
            else {
                var idx = chars.find(ch);
                if (idx != null) {
                    var bmp = WatchUi.loadResource(bmps[idx]) as WatchUi.BitmapResource;
                    if (bmp != null) {
                        dc.drawBitmap(_px(pen + (xs[idx] as Numeric)), _px(baseline + (ys[idx] as Numeric)), bmp);
                    }
                    pen += adv[idx] as Numeric;
                }
            }
        }
    }
}
