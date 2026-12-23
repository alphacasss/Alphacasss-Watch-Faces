import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.System;
import Toybox.Math;
import Toybox.ActivityMonitor;
import Toybox.Time;
import Toybox.Lang;
import Toybox.Application;
import Toybox.Application.Properties;

/* Triathlon HUD v2-minimal - bitmap glyph/bg assets + native AA EKG (FR165 390x390).
   EKG trace is derived from live HR (FR165 has no ECG sensor).
   Stress & recovery come from ActivityMonitor.Info (stressScore, timeToRecovery).
   3 data slots are customizable (on-watch settings menu + Garmin Connect settings):
   0 OFF, 1 HR, 2 STRESS, 3 RECOVERY, 4 STEPS, 5 DISTANCE, 6 CALORIES, 7 BATTERY. */
class TriathlonHudView extends WatchUi.WatchFace {
    private const BG    = 0x0B1220;
    private const WHITE = 0xE8EEF7;
    private const SKY   = 0x7DD3FC;
    private const MINT  = 0x5EEAD4;
    private const PEACH = 0xFDBA74;
    private const MUTED = 0x64748B;

    private var _hr as Number = 0;
    private var _stress as Number = -1;
    private var _recovery as Number = -1;
    private var _steps as Number = -1;
    private var _distanceKm as Float = -1.0;
    private var _calories as Number = -1;
    private var _battery as Number = 100;
    private var _slot1 as Number = 1;
    private var _slot2 as Number = 2;
    private var _slot3 as Number = 3;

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
        _slot2 = _readIntProperty("Slot2", 2);
        _slot3 = _readIntProperty("Slot3", 3);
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
                    var smp = hist.next();
                    if (smp == null) { break; }
                    if (smp.heartRate == null) { continue; }
                    var rate = smp.heartRate;
                    if (rate <= 0 || rate >= 240 || rate == ActivityMonitor.INVALID_HR_SAMPLE) { continue; }
                    if (smp.when != null) {
                        var age = nowSec - smp.when.value();
                        if (age > 300) { continue; }
                    }
                    _hr = rate;
                    break;
                }
            }
        } catch (e) {
            _hr = 0;
        }

        try {
            var st = System.getSystemStats();
            if (st != null && st.battery != null) { _battery = st.battery.toNumber(); }
        } catch (e) {
            _battery = 100;
        }
    }

    // ---------------- helpers ----------------
    private function _pad2(v as Number) as String {
        return (v < 10 ? "0" : "") + v.toString();
    }

    private function _X(v as Numeric) as Number {
        return (v * 1.625 + 0.5).toNumber();
    }

    private function _px(v as Numeric) as Number {
        if (v >= 0) { return (v + 0.5).toNumber(); }
        return (v - 0.5).toNumber();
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

    private function _zone() as Number {
        if (_hr <= 0) { return 0; }
        if (_hr < 120) { return 1; }
        if (_hr < 145) { return 2; }
        if (_hr < 165) { return 3; }
        if (_hr < 185) { return 4; }
        return 5;
    }

    private function _drawText(dc as Graphics.Dc, text as String, chars as String, adv as Array,
                               xs as Array, ys as Array, bmps as Array, sp as Numeric,
                               cx as Numeric, baseline as Numeric, center as Boolean) as Void {
        var pen = cx;
        if (center) { pen = cx - _tw(text, adv, chars, sp) / 2.0; }
        for (var i = 0; i < text.length(); i++) {
            var ch = text.substring(i, i + 1);
            if (ch.equals(" ")) {
                pen += sp;
            } else {
                var idx = chars.find(ch);
                if (idx != null) {
                    var bmp = WatchUi.loadResource(bmps[idx]) as WatchUi.BitmapResource;
                    if (bmp != null) {
                        dc.drawBitmap(_px(pen + (xs[idx] as Numeric)),
                                      _px(baseline + (ys[idx] as Numeric)), bmp);
                    }
                    pen += adv[idx] as Numeric;
                }
            }
        }
    }

    private function _tw(text as String, adv as Array, chars as String, sp as Numeric) as Numeric {
        var total = 0.0;
        for (var i = 0; i < text.length(); i++) {
            var ch = text.substring(i, i + 1);
            if (ch.equals(" ")) {
                total += sp;
            } else {
                var idx = chars.find(ch);
                if (idx != null) { total += adv[idx] as Numeric; }
            }
        }
        return total;
    }

    // ---------------- customizable data slots (Frost palette) ----------------
    // color families: V0 MUTED, V1 SKY, V2 MINT, V3 PEACH, V4 SOFT_GREEN, V5 CORAL, V6 PERI
    private function _drawValueText(dc as Graphics.Dc, family as Number, text as String,
                                    cx as Numeric, baseline as Numeric) as Void {
        if (family == 0) {
            _drawText(dc, text, GenData.V0_CHARS, GenData.V0_ADV, GenData.V0_X, GenData.V0_Y, GenData.V0_BMP, GenData.V0_SPACE, cx, baseline, true);
        } else if (family == 1) {
            _drawText(dc, text, GenData.V1_CHARS, GenData.V1_ADV, GenData.V1_X, GenData.V1_Y, GenData.V1_BMP, GenData.V1_SPACE, cx, baseline, true);
        } else if (family == 2) {
            _drawText(dc, text, GenData.V2_CHARS, GenData.V2_ADV, GenData.V2_X, GenData.V2_Y, GenData.V2_BMP, GenData.V2_SPACE, cx, baseline, true);
        } else if (family == 3) {
            _drawText(dc, text, GenData.V3_CHARS, GenData.V3_ADV, GenData.V3_X, GenData.V3_Y, GenData.V3_BMP, GenData.V3_SPACE, cx, baseline, true);
        } else if (family == 4) {
            _drawText(dc, text, GenData.V4_CHARS, GenData.V4_ADV, GenData.V4_X, GenData.V4_Y, GenData.V4_BMP, GenData.V4_SPACE, cx, baseline, true);
        } else if (family == 5) {
            _drawText(dc, text, GenData.V5_CHARS, GenData.V5_ADV, GenData.V5_X, GenData.V5_Y, GenData.V5_BMP, GenData.V5_SPACE, cx, baseline, true);
        } else {
            _drawText(dc, text, GenData.V6_CHARS, GenData.V6_ADV, GenData.V6_X, GenData.V6_Y, GenData.V6_BMP, GenData.V6_SPACE, cx, baseline, true);
        }
    }

    private function _hrFamily() as Number {
        if (_hr <= 0) { return 0; }
        var z = _zone();
        if (z <= 1) { return 1; }
        if (z <= 3) { return 2; }
        if (z == 4) { return 3; }
        return 5;
    }

    private function _stressFamily() as Number {
        if (_stress < 0) { return 0; }
        if (_stress <= 50) { return 4; }
        if (_stress <= 75) { return 3; }
        return 5;
    }

    private function _drawSlot(dc as Graphics.Dc, metric as Number, cx as Numeric) as Void {
        if (metric == 0) { return; }
        var txt = "--";
        var fam = 0;
        var label = "";
        if (metric == 1) {
            if (_hr > 0) { txt = _hr.toString(); }
            fam = _hrFamily();
            label = "HR/BPM";
        } else if (metric == 2) {
            if (_stress >= 0) { txt = _stress.toString(); }
            fam = _stressFamily();
            label = "STRESS";
        } else if (metric == 3) {
            if (_recovery >= 0) { txt = _recovery.toString() + "j"; fam = 6; }
            label = "RECOVERY";
        } else if (metric == 4) {
            if (_steps >= 0) {
                if (_steps >= 10000) {
                    txt = (_steps.toFloat() / 1000.0).format("%.1f") + "K";
                } else {
                    txt = _steps.toString();
                }
                fam = 1;
            }
            label = "STEPS";
        } else if (metric == 5) {
            if (_distanceKm >= 0.0) {
                txt = _distanceKm.format("%.1f");
                fam = 2;
            }
            label = "DIST KM";
        } else if (metric == 6) {
            if (_calories >= 0) { txt = _calories.toString(); fam = 3; }
            label = "KCAL";
        } else if (metric == 7) {
            var b = _battery;
            if (b < 0) { b = 0; }
            if (b > 100) { b = 100; }
            txt = b.toString() + "%";
            fam = b > 30 ? 2 : 3;
            label = "BATTERY";
        } else {
            return;
        }
        _drawValueText(dc, fam, txt, cx * 1.625, 177 * 1.625);
        _drawText(dc, label, GenData.LB_CHARS, GenData.LB_ADV, GenData.LB_X, GenData.LB_Y, GenData.LB_BMP, GenData.LB_SPACE,
                  cx * 1.625, 194 * 1.625, true);
    }

    private function _drawSlots(dc as Graphics.Dc) as Void {
        _drawSlot(dc, _slot1, 66);
        _drawSlot(dc, _slot2, 120);
        _drawSlot(dc, _slot3, 174);
    }

    // ---------------- EKG waveform (derived from HR) ----------------
    private function _ecgAmp(p as Float) as Float {
        if (p < 0.08) { return 0.0; }
        if (p < 0.13) { return 0.10 * (p - 0.08) / 0.05; }
        if (p < 0.18) { return 0.10; }
        if (p < 0.22) { return 0.10 * (0.22 - p) / 0.04; }
        if (p < 0.25) { return 0.0; }
        if (p < 0.265) { return -0.12 * (p - 0.25) / 0.015; }
        if (p < 0.28) { return -0.12 + 1.12 * (p - 0.265) / 0.015; }
        if (p < 0.295) { return 1.0 - (p - 0.28) / 0.015; }
        if (p < 0.315) { return -0.28 * (p - 0.295) / 0.02; }
        if (p < 0.34) { return -0.28 * (0.34 - p) / 0.025; }
        if (p < 0.42) { return 0.0; }
        if (p < 0.48) { return 0.26 * (p - 0.42) / 0.06; }
        if (p < 0.54) { return 0.26; }
        if (p < 0.60) { return 0.26 * (0.60 - p) / 0.06; }
        return 0.0;
    }

    private function _drawEkgLayer(dc as Graphics.Dc, x0 as Float, x1 as Float, baseY as Float,
                                   amp as Float, color as Number, penW as Number) as Void {
        var n = 125;
        var beats = 2.5;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(penW);
        if (_hr <= 0) {
            dc.drawLine(_X(x0), _X(baseY), _X(x1), _X(baseY));
            return;
        }
        var nowSec = Time.now().value();
        var base = (((nowSec % 60) * _hr) % 60).toFloat() / 60.0;
        var prevX = 0;
        var prevY = 0;
        for (var i = 0; i <= n; i++) {
            var f = i.toFloat() / n.toFloat();
            var x = x0 + (x1 - x0) * f;
            var t = base + beats * f;
            var p = t - t.toNumber();
            var y = baseY - _ecgAmp(p) * amp;
            var px = _X(x);
            var py = _X(y);
            if (i > 0) { dc.drawLine(prevX, prevY, px, py); }
            prevX = px;
            prevY = py;
        }
    }

    private function _drawEkg(dc as Graphics.Dc) as Void {
        dc.setAntiAlias(true);
        _drawEkgLayer(dc, 46.0, 194.0, 141.0, 12.0, 0x0E3B38, 6);
        _drawEkgLayer(dc, 46.0, 194.0, 141.0, 12.0, MINT, 3);
        dc.setAntiAlias(false);
    }

    private function _drawBatteryBar(dc as Graphics.Dc) as Void {
        var bat = _battery;
        if (bat < 0) { bat = 0; }
        if (bat > 100) { bat = 100; }
        if (bat <= 0) { return; }
        var left = _X(86);
        var right = _X(86 + 68.0 * bat / 100.0);
        var bw = right - left;
        if (bw < 1) { bw = 1; }
        var top = _X(207);
        var bh = _X(211) - top;
        dc.setColor(bat > 30 ? MINT : PEACH, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(left, top, bw, bh);
    }

    // ---------------- 390x390 ----------------
    private function _update390(dc as Graphics.Dc, info) as Void {
        var bg = WatchUi.loadResource(Rez.Drawables.Bg) as WatchUi.BitmapResource;
        if (bg != null) { dc.drawBitmap(0, 0, bg); }

        _drawEkg(dc);
        _drawBatteryBar(dc);

        _drawText(dc, _pad2(info.hour) + ":" + _pad2(info.min),
                  GenData.TM_CHARS, GenData.TM_ADV, GenData.TM_X, GenData.TM_Y, GenData.TM_BMP, GenData.TM_SPACE,
                  108 * 1.625, 84 * 1.625, true);
        _drawText(dc, _pad2(info.sec),
                  GenData.SC_CHARS, GenData.SC_ADV, GenData.SC_X, GenData.SC_Y, GenData.SC_BMP, GenData.SC_SPACE,
                  166 * 1.625, 84 * 1.625, false);
        _drawText(dc, _dayStr(info.day_of_week) + " " + info.day.toString() + " " + _monStr(info.month),
                  GenData.DT_CHARS, GenData.DT_ADV, GenData.DT_X, GenData.DT_Y, GenData.DT_BMP, GenData.DT_SPACE,
                  120 * 1.625, 103 * 1.625, true);

        _drawSlots(dc);
    }

    // ---------------- fallback non-390 ----------------
    private function _updateFallback(dc as Graphics.Dc, info) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h / 2, Graphics.FONT_MEDIUM,
                    _pad2(info.hour) + ":" + _pad2(info.min),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(SKY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h / 2 - h / 5, Graphics.FONT_TINY,
                    "HR " + (_hr > 0 ? _hr.toString() : "--"),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(w / 2, h / 2 + h / 5, Graphics.FONT_TINY,
                    "STR " + (_stress >= 0 ? _stress.toString() : "--") +
                    "  REC " + (_recovery >= 0 ? _recovery.toString() + "j" : "--"),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
