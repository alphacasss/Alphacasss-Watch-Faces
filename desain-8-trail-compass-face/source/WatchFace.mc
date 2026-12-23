import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.System;
import Toybox.Math;
import Toybox.ActivityMonitor;
import Toybox.Time;
import Toybox.Lang;
import Toybox.Activity;

/* Trail Compass - Night Forest. Forerunner 165 (fr165). */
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
    private var _steps as Number;
    private var _battery as Number;
    private var _heading as Float or Null = null;

    function initialize() {
        WatchFace.initialize();
        _hr = 0; _steps = 0; _battery = 100;
    }

    function onLayout(dc as Graphics.Dc) as Void {}

    function onUpdate(dc as Graphics.Dc) as Void {
        var info = Time.Gregorian.info(Time.now(), Time.FORMAT_SHORT);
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

    private function _updateSensors() as Void {
        try {
            var i = ActivityMonitor.getInfo();
            if (i != null && i.steps != null) { _steps = i.steps; }
        } catch (e) { _steps = 0; }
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

    private function _drawMetrics(dc as Graphics.Dc) as Void {
        var hrTxt = "@ HR " + (_hr > 0 ? _hr.toString() : "--") + " BPM";
        var stTxt = _formatSteps(_steps) + " LANGKAH";
        if (_bg != null) {
            _drawGlyphs(dc, hrTxt, 195, 289.25, TrailGlyphs.HL, TrailGlyphs.HL_W, TrailGlyphs.HL_X,
                        TrailGlyphs.HL_CHARS, TrailGlyphs.HL_SPACE, TrailGlyphs.HL_BASE);
            _drawGlyphs(dc, stTxt, 195, 321.75, TrailGlyphs.ST, TrailGlyphs.ST_W, TrailGlyphs.ST_X,
                        TrailGlyphs.ST_CHARS, TrailGlyphs.ST_SPACE, TrailGlyphs.ST_BASE);
        } else {
            dc.setColor(LIME, Graphics.COLOR_TRANSPARENT);
            dc.drawText(X(120), X(175), F(1), hrTxt, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

            dc.setColor(SAND, Graphics.COLOR_TRANSPARENT);
            dc.drawText(X(120), X(196), F(1), stTxt, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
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
