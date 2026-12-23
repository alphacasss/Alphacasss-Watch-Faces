import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.System;
import Toybox.Math;
import Toybox.ActivityMonitor;
import Toybox.Time;
import Toybox.Lang;
import Toybox.Activity;
import Toybox.Application;
import Toybox.Application.Properties;

/* Trail Compass - Night Forest. Forerunner 165 (fr165).
   2 data slots customizable (on-watch Settings menu + Garmin Connect settings):
   0 OFF, 1 HR, 2 STRESS, 3 RECOVERY, 4 STEPS, 5 DISTANCE, 6 CALORIES, 7 BATTERY.
   Default Slot1 = HR (atas, lime), Slot2 = STEPS (bawah, sand). */
class TrailCompassView extends WatchUi.WatchFace {
    private var _k as Float = 1.625;
    private function X(v) as Number { return (v * _k).toNumber(); }
    /* Font built-in FR165 (AMOLED 390) ~2x lebih besar dari MIP 240.
       Pilih konstanta berbanding lurus dengan skala _k. */
    private function F(level as Number) {
        if (_k > 1.3) {
            if (level == 1) { return Graphics.FONT_XTINY; }
            if (level == 2) { return Graphics.FONT_SMALL; }
            if (level == 3) { return Graphics.FONT_MEDIUM; }
            return Graphics.FONT_NUMBER_MEDIUM;
        }
        if (level == 1) { return Graphics.FONT_TINY; }
        if (level == 2) { return Graphics.FONT_SMALL; }
        if (level == 3) { return Graphics.FONT_NUMBER_MEDIUM; }
        return Graphics.FONT_NUMBER_HOT;
    }

    private const BG    = 0x0F1A14;
    private const LIME  = 0x9DFF7A;
    private const SAND  = 0xD9F2C4;
    private const MOSS  = 0x3C6B47;
    private const MUTED = 0x6E9B74;
    private const CARD  = 0x16241B;

    private var _bg as WatchUi.BitmapResource or Null = null;
    private var _hr as Number;
    private var _stress as Number = -1;
    private var _recovery as Number = -1;
    private var _steps as Number = -1;
    private var _distanceKm as Float = -1.0;
    private var _calories as Number = -1;
    private var _battery as Number;
    private var _heading as Float or Null = null;
    private var _slot1 as Number = 1;
    private var _slot2 as Number = 4;

    function initialize() {
        WatchFace.initialize();
        _hr = 0; _steps = -1; _battery = 100;
    }

    function onLayout(dc as Graphics.Dc) as Void {}

    function onUpdate(dc as Graphics.Dc) as Void {
        var info = Time.Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        _readSlots();
        _updateSensors();
        _updateHeading();
        dc.setColor(BG, BG);
        _k = dc.getWidth() / 240.0;
        dc.clear();
        _bg = null;
        if (dc.getWidth() == 390 && dc.getHeight() == 390) {
            _bg = WatchUi.loadResource(Rez.Drawables.Bg) as WatchUi.BitmapResource;
        }
        if (_bg != null) {
            dc.drawBitmap(0, 0, _bg);
        }

        _drawCompassRing(dc, info.sec);
        _drawBattery(dc);
        _drawTimeCard(dc, info);
        _drawMetrics(dc);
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

    private function _updateHeading() as Void {
        try {
            var act = Activity.getActivityInfo();
            if (act != null && act.currentHeading != null) {
                _heading = act.currentHeading;
            }
        } catch (e) {
            /* Pertahankan heading terakhir yang valid. */
        }
    }

    private function _drawCompassRing(dc as Graphics.Dc, seconds as Number) as Void {
        var r = 104;
        var marks = [ "N", "E", "S", "W" ];
        if (_bg == null) {
            dc.setColor(MOSS, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(X(2));
            dc.drawCircle(X(120), X(120), X(r));

            dc.setColor(LIME, Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < 4; i++) {
                var a = (i * 90 - 90) * Math.PI / 180.0;
                var lx = 120 + Math.cos(a) * (r - 6);
                var ly = 120 + Math.sin(a) * (r - 6);
                dc.drawText(X(lx), X(ly), F(1), marks[i], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            }
        }

        if (_bg != null) {
            var frame = 0;
            if (_heading != null) {
                var deg = _heading * 180.0 / Math.PI;
                var turns = (deg / 360.0).toNumber();
                deg -= turns * 360.0;
                if (deg < 0.0) { deg += 360.0; }
                frame = (deg / 5.0 + 0.5).toNumber();
                if (frame >= TrailCompassTiles.STEPS) { frame = 0; }
            }
            for (var i = 0; i < 4; i++) {
                var idx = frame * 4 + i;
                var tile = WatchUi.loadResource(TrailCompassTiles.TILES[idx]) as WatchUi.BitmapResource;
                dc.drawBitmap(TrailCompassTiles.X[idx] as Number, TrailCompassTiles.Y[idx] as Number, tile);
            }
            var s = seconds;
            if (s < 0 || s > 59) { s = 0; }
            var dot = WatchUi.loadResource(TrailDots.TILES[s]) as WatchUi.BitmapResource;
            dc.drawBitmap(TrailDots.X[s] as Number, TrailDots.Y[s] as Number, dot);
        } else {
            var sa = (seconds * 6 - 90) * Math.PI / 180.0;
            dc.setColor(LIME, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(X(120 + Math.cos(sa) * r), X(120 + Math.sin(sa) * r), X(3));
        }
    }

    private function _drawBattery(dc as Graphics.Dc) as Void {
        var x = 110, y = 48, w = 20, h = 10;
        if (_bg == null) {
            dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawRoundedRectangle(X(x), X(y), X(w), X(h), X(10));
            dc.fillRectangle(X(x + w + 1), X(y + 3), X(3), X(4));
        }
        dc.setColor(_battery > 30 ? LIME : MUTED, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(X(x + 2), X(y + 2), X((16 * _battery) / 100), X(h - 4));
    }

    private function _drawTimeCard(dc as Graphics.Dc, info) as Void {
        var x = 46, y = 86, w = 148, h = 68;
        if (_bg == null) {
            dc.setColor(CARD, BG);
            dc.fillRoundedRectangle(X(x), X(y), X(w), X(h), X(10));
            dc.setColor(MOSS, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(X(2));
            dc.drawRoundedRectangle(X(x), X(y), X(w), X(h), X(10));
        }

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
        var d = dayStr + " " + info.day.toString() + " " + monStr;

        if (_bg != null) {
            _drawGlyphs(dc, d, 195, 169.6, TrailGlyphs.DL, TrailGlyphs.DL_W, TrailGlyphs.DL_X,
                        TrailGlyphs.DL_CHARS, TrailGlyphs.DL_SPACE, TrailGlyphs.DL_BASE);
        } else {
            dc.setColor(LIME, Graphics.COLOR_TRANSPARENT);
            dc.drawText(X(120), X(101), F(1), d, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }

        var hh = info.hour, mm = info.min;
        var t = (hh < 10 ? "0" : "") + hh.toString() + ":" + (mm < 10 ? "0" : "") + mm.toString();
        if (_bg != null) {
            _drawGlyphs(dc, t, 195, 222.625, TrailGlyphs.BIG_SAND, TrailGlyphs.BIG_W, TrailGlyphs.BIG_X,
                        TrailGlyphs.BIG_CHARS, TrailGlyphs.BIG_SPACE, TrailGlyphs.BIG_BASE);
        } else {
            dc.setColor(SAND, Graphics.COLOR_TRANSPARENT);
            dc.drawText(X(120), X(126), F(4), t, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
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

    private function _metricText(metric as Number) as String {
        if (metric == 0) { return ""; }
        if (metric == 1) { return "@ HR " + (_hr > 0 ? _hr.toString() : "--") + " BPM"; }
        if (metric == 2) { return "STRESS " + (_stress >= 0 ? _stress.toString() : "--"); }
        if (metric == 3) {
            if (_recovery >= 0) { return "RECOVERY " + _recovery.toString() + " JAM"; }
            return "RECOVERY --";
        }
        if (metric == 4) {
            if (_steps >= 0) { return _formatSteps(_steps) + " LANGKAH"; }
            return "LANGKAH --";
        }
        if (metric == 5) {
            if (_distanceKm >= 0.0) { return "JARAK " + _distanceKm.format("%.1f") + " KM"; }
            return "JARAK --";
        }
        if (metric == 6) { return "KALORI " + (_calories >= 0 ? _calories.toString() : "--"); }
        if (metric == 7) {
            var b = _battery;
            if (b < 0) { b = 0; }
            if (b > 100) { b = 100; }
            return "BATERAI " + b.toString() + "%";
        }
        return "";
    }

    private function _px(v as Numeric) as Number {
        if (v >= 0) { return (v + 0.5).toNumber(); }
        return (v - 0.5).toNumber();
    }

    private function _trailTw(text as String, adv as Array, chars as String, sp as Numeric) as Numeric {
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

    private function _drawTrailData(dc as Graphics.Dc, text as String, chars as String, adv as Array,
                                    xs as Array, ys as Array, bmps as Array, sp as Numeric,
                                    cx as Numeric, baseline as Numeric) as Void {
        var pen = cx - _trailTw(text, adv, chars, sp) / 2.0;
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

    private function _drawMetricLine(dc as Graphics.Dc, metric as Number, top as Boolean, baseline as Numeric) as Void {
        if (metric == 0) { return; }
        var txt = _metricText(metric);
        if (txt.length() == 0) { return; }
        if (top && metric == 1) {
            _drawGlyphs(dc, txt, 195, baseline, TrailGlyphs.HL, TrailGlyphs.HL_W, TrailGlyphs.HL_X,
                        TrailGlyphs.HL_CHARS, TrailGlyphs.HL_SPACE, TrailGlyphs.HL_BASE);
        } else if (!top && metric == 4) {
            _drawGlyphs(dc, txt, 195, baseline, TrailGlyphs.ST, TrailGlyphs.ST_W, TrailGlyphs.ST_X,
                        TrailGlyphs.ST_CHARS, TrailGlyphs.ST_SPACE, TrailGlyphs.ST_BASE);
        } else if (top) {
            _drawTrailData(dc, txt, TrailData.A1_CHARS, TrailData.A1_ADV, TrailData.A1_X, TrailData.A1_Y,
                           TrailData.A1_BMP, TrailData.A1_SPACE, 195, baseline);
        } else {
            _drawTrailData(dc, txt, TrailData.A2_CHARS, TrailData.A2_ADV, TrailData.A2_X, TrailData.A2_Y,
                           TrailData.A2_BMP, TrailData.A2_SPACE, 195, baseline);
        }
    }

    private function _drawMetrics(dc as Graphics.Dc) as Void {
        if (_bg != null) {
            _drawMetricLine(dc, _slot1, true, 289.25);
            _drawMetricLine(dc, _slot2, false, 321.75);
        } else {
            var t1 = _metricText(_slot1);
            var t2 = _metricText(_slot2);
            if (t1.length() > 0) {
                dc.setColor(LIME, Graphics.COLOR_TRANSPARENT);
                dc.drawText(X(120), X(175), F(1), t1, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            }
            if (t2.length() > 0) {
                dc.setColor(SAND, Graphics.COLOR_TRANSPARENT);
                dc.drawText(X(120), X(196), F(1), t2, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            }
        }
    }

    private function _glyphWidth(text as String, widths as Array, chars as String, spaceW as Numeric) as Numeric {
        var total = 0.0;
        for (var i = 0; i < text.length(); i++) {
            var ch = text.substring(i, i + 1);
            if (ch.equals(" ")) {
                total += spaceW;
            } else {
                var idx = chars.find(ch);
                if (idx != null) { total += widths[idx] as Numeric; }
            }
        }
        return total;
    }

    private function _drawGlyphs(dc as Graphics.Dc, text as String, cx as Number, baseline as Numeric,
                                 bitmaps as Array, widths as Array, xoffs as Array, chars as String,
                                 spaceW as Numeric, baseOffset as Numeric) as Void {
        var x = cx - _glyphWidth(text, widths, chars, spaceW) / 2.0;
        var y = (baseline - baseOffset + 0.5).toNumber();
        for (var i = 0; i < text.length(); i++) {
            var ch = text.substring(i, i + 1);
            if (ch.equals(" ")) {
                x += spaceW;
            } else {
                var idx = chars.find(ch);
                if (idx != null) {
                    var bmp = WatchUi.loadResource(bitmaps[idx]) as WatchUi.BitmapResource;
                    var dx = (x + (xoffs[idx] as Numeric) + 0.5).toNumber();
                    dc.drawBitmap(dx, y, bmp);
                    x += widths[idx] as Numeric;
                }
            }
        }
    }
}
