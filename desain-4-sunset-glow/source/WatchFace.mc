import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.System;
import Toybox.ActivityMonitor;
import Toybox.Time;
import Toybox.Lang;
import Toybox.Application;
import Toybox.Application.Properties;

/* Sunset Glow - FR165 390x390.
   Typography = bitmap glyph assets (Segoe UI, SS=8 + LANCZOS) matching preview-ui draw4.
   Battery = bitmap tiles; seconds bar & pills = native anti-aliased rounded rects.
   2 data slots customizable (on-watch Settings menu + Garmin Connect settings):
   0 OFF, 1 HR, 2 STRESS, 3 RECOVERY, 4 STEPS, 5 DISTANCE, 6 CALORIES, 7 BATTERY.
   Default Slot1 = HR (pill kiri, coral), Slot2 = STEPS (pill kanan, amber). */
class SunsetGlowView extends WatchUi.WatchFace {

    private const BG    = 0x1B1035;
    private const CORAL = 0xFF6B4A;
    private const AMBER = 0xFFC857;
    private const CREAM = 0xFFF3E0;
    private const MUTED = 0x9C86B8;
    private const TRACK = 0x3A285E;
    private const PILL  = 0x2E1D52;

    private var _k as Float = 1.0;
    private var _hr as Number = 0;
    private var _stress as Number = -1;
    private var _recovery as Number = -1;
    private var _steps as Number = -1;
    private var _distanceKm as Float = -1.0;
    private var _calories as Number = -1;
    private var _battery as Number = 100;
    private var _slot1 as Number = 1;
    private var _slot2 as Number = 4;

    private function X(v) as Number { return (v * _k).toNumber(); }

    function initialize() { WatchFace.initialize(); }
    function onLayout(dc as Graphics.Dc) as Void { _k = dc.getWidth() / 390.0; }

    function onUpdate(dc as Graphics.Dc) as Void {
        _k = dc.getWidth() / 390.0;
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

    private function _pad2(v as Number) as String {
        return (v < 10 ? "0" : "") + v.toString();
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

    private function _slotText(metric as Number) as String {
        if (metric == 0) { return ""; }
        if (metric == 1) { return "HR " + (_hr > 0 ? _hr.toString() : "--"); }
        if (metric == 2) { return "STRESS " + (_stress >= 0 ? _stress.toString() : "--"); }
        if (metric == 3) { return "REC " + (_recovery >= 0 ? _recovery.toString() + "j" : "--"); }
        if (metric == 4) {
            if (_steps >= 0) { return (_steps.toFloat() / 1000.0).format("%.1f") + "k"; }
            return "--";
        }
        if (metric == 5) {
            if (_distanceKm >= 0.0) { return _distanceKm.format("%.1f") + " km"; }
            return "-- km";
        }
        if (metric == 6) {
            if (_calories >= 0) { return _calories.toString() + " kcal"; }
            return "-- kcal";
        }
        if (metric == 7) {
            var b = _battery;
            if (b < 0) { b = 0; }
            if (b > 100) { b = 100; }
            return "BAT " + b.toString() + "%";
        }
        return "";
    }

    private function _pt(v as Numeric) as Number {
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
                               cx as Numeric, baseline as Numeric) as Void {
        var pen = cx - _tw(text, adv, chars, sp) / 2.0;
        for (var i = 0; i < text.length(); i++) {
            var ch = text.substring(i, i + 1);
            if (ch.equals(" ")) {
                pen += sp;
            } else {
                var idx = chars.find(ch);
                if (idx != null) {
                    var bmp = WatchUi.loadResource(bmps[idx]) as WatchUi.BitmapResource;
                    if (bmp != null) {
                        dc.drawBitmap(_pt(pen + (xs[idx] as Numeric)), _pt(baseline + (ys[idx] as Numeric)), bmp);
                    }
                    pen += adv[idx] as Numeric;
                }
            }
        }
    }

    private function _drawSecondsBar(dc as Graphics.Dc, seconds as Number) as Void {
        var s = 1.625;
        var x = 64.0 * s;
        var y = 118.0 * s;
        var w = 112.0 * s;
        var h = 3.0 * s;
        var r = 1.5 * s;
        dc.setAntiAlias(true);
        dc.setColor(TRACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x, y, w, h, r);
        if (seconds > 0) {
            var fw = w * seconds / 60.0;
            var rr = r;
            if (fw < 2.0 * r) { rr = fw / 2.0; }
            dc.setColor(CORAL, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(x, y, fw, h, rr);
        }
        dc.setAntiAlias(false);
    }

    private function _drawPill(dc as Graphics.Dc, metric as Number, x240 as Number, cx240 as Number,
                               slot2 as Boolean) as Void {
        if (metric == 0) { return; }
        var txt = _slotText(metric);
        if (txt.length() == 0) { return; }
        var s = 1.625;

        dc.setAntiAlias(true);
        dc.setColor(PILL, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x240 * s, 180.0 * s, 68.0 * s, 24.0 * s, 12.0 * s);
        dc.setAntiAlias(false);

        var chars;
        var adv;
        var xs;
        var ys;
        var bmps;
        var sp;
        if (slot2) {
            if (_tw(txt, GenData.P2_ADV, GenData.P2_CHARS, GenData.P2_SPACE) > 96.0) {
                chars = GenData.P2S_CHARS; adv = GenData.P2S_ADV; xs = GenData.P2S_X;
                ys = GenData.P2S_Y; bmps = GenData.P2S_BMP; sp = GenData.P2S_SPACE;
            } else {
                chars = GenData.P2_CHARS; adv = GenData.P2_ADV; xs = GenData.P2_X;
                ys = GenData.P2_Y; bmps = GenData.P2_BMP; sp = GenData.P2_SPACE;
            }
        } else {
            if (_tw(txt, GenData.P1_ADV, GenData.P1_CHARS, GenData.P1_SPACE) > 96.0) {
                chars = GenData.P1S_CHARS; adv = GenData.P1S_ADV; xs = GenData.P1S_X;
                ys = GenData.P1S_Y; bmps = GenData.P1S_BMP; sp = GenData.P1S_SPACE;
            } else {
                chars = GenData.P1_CHARS; adv = GenData.P1_ADV; xs = GenData.P1_X;
                ys = GenData.P1_Y; bmps = GenData.P1_BMP; sp = GenData.P1_SPACE;
            }
        }
        _drawText(dc, txt, chars, adv, xs, ys, bmps, sp, cx240 * s, 196.0 * s);
    }

    private function _update390(dc as Graphics.Dc, info) as Void {
        var s = 1.625;
        var bat = _battery;
        if (bat < 0) { bat = 0; }
        if (bat > 100) { bat = 100; }
        var bmp = WatchUi.loadResource(GenData.BAT[bat]) as WatchUi.BitmapResource;
        if (bmp != null) {
            dc.drawBitmap(GenData.BAT_000_X, GenData.BAT_000_Y, bmp);
        }

        var dateStr = _dayStr(info.day_of_week) + ", " + info.day.toString() + " " + _monStr(info.month);
        _drawText(dc, dateStr, GenData.DT_CHARS, GenData.DT_ADV, GenData.DT_X, GenData.DT_Y,
                  GenData.DT_BMP, GenData.DT_SPACE, 120.0 * s, 50.0 * s);
        _drawText(dc, _pad2(info.hour), GenData.HB_CHARS, GenData.HB_ADV, GenData.HB_X, GenData.HB_Y,
                  GenData.HB_BMP, GenData.HB_SPACE, 120.0 * s, 102.0 * s);
        _drawText(dc, _pad2(info.min), GenData.HB_CHARS, GenData.HB_ADV, GenData.HB_X, GenData.HB_Y,
                  GenData.HB_BMP, GenData.HB_SPACE, 120.0 * s, 162.0 * s);

        _drawSecondsBar(dc, info.sec);

        _drawPill(dc, _slot1, 44, 78, false);
        _drawPill(dc, _slot2, 128, 162, true);
    }

    private function _updateFallback(dc as Graphics.Dc, info) as Void {
        /* Non-390 devices: native scaled fallback (same layout ratios). */
        var hh = info.hour, mm = info.min;

        /* battery */
        var bx = X(179), by = X(29), bw = X(32), bh = X(16);
        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(bx, by, bw, bh);
        dc.fillRectangle(bx + bw + 2, by + 5, X(4), X(6));
        dc.setColor(_battery > 30 ? CORAL : MUTED, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(bx + 3, by + 3, X(26 * _battery / 100), bh - 6);

        /* date */
        var dayStr = _dayStr(info.day_of_week);
        var monStr = _monStr(info.month);
        dc.setColor(AMBER, Graphics.COLOR_TRANSPARENT);
        dc.drawText(X(195), X(72), Graphics.FONT_XTINY,
                    dayStr + ", " + info.day.toString() + " " + monStr,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        /* time */
        dc.setColor(CREAM, Graphics.COLOR_TRANSPARENT);
        dc.drawText(X(195), X(137), Graphics.FONT_NUMBER_MEDIUM, _pad2(hh),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(X(195), X(234), Graphics.FONT_NUMBER_MEDIUM, _pad2(mm),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        /* seconds bar */
        var w = 182;
        var fw = (w * info.sec) / 60;
        dc.setColor(TRACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(X(104), X(192), X(w), X(5));
        if (fw > 0) {
            dc.setColor(CORAL, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(X(104), X(192), X(fw), X(5));
        }

        /* pills */
        _drawFallbackPill(dc, _slot1, 72, 127, CORAL);
        _drawFallbackPill(dc, _slot2, 208, 264, AMBER);
    }

    private function _drawFallbackPill(dc as Graphics.Dc, metric as Number, x as Number, cx as Number,
                                       color as Number) as Void {
        if (metric == 0) { return; }
        var txt = _slotText(metric);
        if (txt.length() == 0) { return; }
        dc.setColor(PILL, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(X(x), X(293), X(111), X(39), X(19));
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var font = txt.length() >= 9 ? Graphics.FONT_TINY : Graphics.FONT_XTINY;
        dc.drawText(X(cx), X(312), font, txt,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
