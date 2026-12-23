import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Sensor;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

/* Satu baris teks glyph yang bitmap-nya sudah di-cache.
   Dibangun ulang hanya saat teks berubah, bukan tiap frame. */
class GlyphRun {
    private var _bmp as Array;
    private var _dx as Array;
    private var _y as Number;

    function initialize(text as String, cx as Numeric, baseline as Numeric,
                        bitmaps as Array, widths as Array, xoffs as Array, chars as String,
                        spaceW as Numeric, baseOffset as Numeric) {
        _bmp = new Array<WatchUi.BitmapResource>[0];
        _dx = new Array<Number>[0];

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

        var x = cx - total / 2.0;
        _y = (baseline - baseOffset + 0.5).toNumber();
        for (var i = 0; i < text.length(); i++) {
            var ch = text.substring(i, i + 1);
            if (ch.equals(" ")) {
                x += spaceW;
            } else {
                var idx = chars.find(ch);
                if (idx != null) {
                    _bmp.add(WatchUi.loadResource(bitmaps[idx]) as WatchUi.BitmapResource);
                    _dx.add((x + (xoffs[idx] as Numeric) + 0.5).toNumber());
                    x += widths[idx] as Numeric;
                }
            }
        }
    }

    function draw(dc as Graphics.Dc) as Void {
        for (var i = 0; i < _bmp.size(); i++) {
            dc.drawBitmap(_dx[i] as Number, _y, _bmp[i] as WatchUi.BitmapResource);
        }
    }
}

/* Trail Compass Live - widget kompas real-time untuk Forerunner 165.
   Heading diambil dari Toybox.Sensor (fused heading) dan dihaluskan ~12 fps.
   Magnetometer + akselerometer high-rate dipakai untuk mengaktifkan sensor
   dan sebagai fallback tilt-compensated bila fused heading tidak tersedia. */
class LiveCompassView extends WatchUi.View {
    private const BG    = 0x0F1A14;
    private const LIME  = 0x9DFF7A;
    private const SAND  = 0xD9F2C4;
    private const MOSS  = 0x3C6B47;
    private const MUTED = 0x6E9B74;
    private const CARD  = 0x16241B;

    private const TICK_MS = 80;
    private const RAMP_MS = 900;
    private const FALLBACK_FRESH_MS = 4000;

    private var _k as Float = 1.625;
    private function X(v as Numeric) as Number { return (v * _k).toNumber(); }

    private var _bg as WatchUi.BitmapResource or Null = null;
    private var _frameTiles as Array<WatchUi.BitmapResource> or Null = null;
    private var _lastFrame as Number = -1;
    private var _dotBmp as WatchUi.BitmapResource or Null = null;
    private var _lastDotSec as Number = -1;

    private var _hr as Number = 0;
    private var _steps as Number = 0;
    private var _battery as Number = 100;
    private var _dateText as String = "";
    private var _timeText as String = "";
    private var _hrText as String = "";
    private var _stText as String = "";
    private var _dateRun as GlyphRun or Null = null;
    private var _timeRun as GlyphRun or Null = null;
    private var _hrRun as GlyphRun or Null = null;
    private var _stRun as GlyphRun or Null = null;
    private var _sec as Number = 0;

    private var _targetHeading as Float or Null = null;
    private var _shownHeading as Float or Null = null;
    private var _rampFrom as Float or Null = null;
    private var _rampTo as Float or Null = null;
    private var _rampStartMs as Number = 0;
    private var _fallbackHeading as Float or Null = null;
    private var _fallbackAt as Number = 0;
    private var _hasFix as Boolean = false;

    private var _timer as Timer.Timer or Null = null;
    private var _lastTickMs as Number = 0;
    private var _lastPollMs as Number = 0;
    private var _lastMetricsMs as Number = 0;
    private var _pollIntervalMs as Number = 150;
    private var _hasHeadingError as Boolean = false;

    /* Diagnostik sementara (build debug): nilai mentah semua sumber. */
    private var _cbCount as Number = 0;
    private var _dbgRaw as String = "--";
    private var _dbgAct as String = "--";
    private var _dbgSens as String = "--";
    private var _dbgMag as String = "--";
    private var _dbgAcc as String = "--";
    private var _dbgHrHist as String = "--";
    private var _dbgHrAct as Number or Null = null;
    private var _dbgHrSens as Number or Null = null;
    private var _dbgErr as String = "";
    private var _dbgL1 as String = "";
    private var _dbgL2 as String = "";
    private var _dbgL3 as String = "";
    private var _dbgL4 as String = "";
    private var _dbgText as String = "";
    private var _dbgAt as Number = 0;

    function initialize() {
        View.initialize();
        _timer = new Timer.Timer();
    }

    function onShow() as Void {
        _lastTickMs = System.getTimer();
        _lastPollMs = 0;
        _lastMetricsMs = 0;
        _pollIntervalMs = 150;
        _hasHeadingError = false;
        _cbCount = 0;
        _dbgRaw = "--";
        _dbgAct = "--";
        _dbgSens = "--";
        _dbgMag = "--";
        _dbgAcc = "--";
        _dbgHrHist = "--";
        _dbgHrAct = null;
        _dbgHrSens = null;
        _dbgErr = "";
        _dbgL1 = "";
        _dbgL2 = "";
        _dbgL3 = "";
        _dbgL4 = "";
        _dbgText = "";
        _dbgAt = 0;
        _registerSensor();
        if (_timer == null) { _timer = new Timer.Timer(); }
        if (_timer != null) { _timer.start(method(:onTick), TICK_MS, true); }
        _updateTime();
        _updateMetrics();
        WatchUi.requestUpdate();
    }

    function onHide() as Void {
        if (_timer != null) { _timer.stop(); }
        try {
            Sensor.unregisterSensorDataListener();
        } catch (e) {
            /* Listener mungkin memang belum/tidak terdaftar. */
        }
    }

    private function _registerSensor() as Void {
        var options = {
            :period => 1,
            :accelerometer => {:enabled => true, :sampleRate => 25},
            :magnetometer => {:enabled => true, :sampleRate => 25}
        };
        try {
            Sensor.registerSensorDataListener(method(:onSensorData), options);
        } catch (e) {
            /* Coba bersihkan listener lama lalu daftar ulang sekali. */
            try {
                Sensor.unregisterSensorDataListener();
            } catch (e2) {}
            try {
                Sensor.registerSensorDataListener(method(:onSensorData), options);
            } catch (e3) {
                System.println("Compass sensor listener error: " + e3.getErrorMessage());
            }
        }
    }

    /* High-rate callback: batch 1 detik (25 sampel accel + 25 sampel mag).
       Heading dari magnetometer+akselerometer ini jadi sumber utama karena
       fused heading FR165 bisa berhenti update setelah widget lama terbuka. */
    function onSensorData(data as Sensor.SensorData) as Void {
        _cbCount++;
        var md = data.magnetometerData;
        var ad = data.accelerometerData;
        if (md != null && md.x != null && md.x.size() > 0) {
            var i = md.x.size() - 1;
            _dbgMag = _fmt0(md.x[i]) + "," + _fmt0(md.y[i]) + "," + _fmt0(md.z[i]);
        }
        if (ad != null && ad.x != null && ad.x.size() > 0) {
            var j = ad.x.size() - 1;
            _dbgAcc = _fmt0(ad.x[j]) + "," + _fmt0(ad.y[j]) + "," + _fmt0(ad.z[j]);
        }
        var h = _rawHeadingFromData(data);
        if (h != null) {
            var now = System.getTimer();
            _fallbackHeading = h;
            _fallbackAt = now;
            _hasFix = true;
            _hasHeadingError = false;
            _dbgRaw = _fmt1(h * 180.0 / Math.PI);
            _setTargetHeading(h, now);
        }
    }

    private function _fmt0(v as Numeric) as String {
        return v.toNumber().toString();
    }

    private function _fmt1(v as Numeric) as String {
        var f = v.toFloat();
        var r = (f * 10.0).toNumber();
        return (r / 10.0).toString();
    }

    private function _rawHeadingFromData(data as Sensor.SensorData) as Float or Null {
        var md = data.magnetometerData;
        var ad = data.accelerometerData;
        if (md == null || ad == null) { return null; }
        if (md.x == null || md.y == null || md.z == null) { return null; }
        if (ad.x == null || ad.y == null || ad.z == null) { return null; }
        var mn = md.x.size();
        var an = ad.x.size();
        if (mn < 1 || an < 1) { return null; }
        var mi = mn - 1;
        var ai = an - 1;

        /* Rata-rata beberapa sampel terakhir biar jarum nggak gemetar. */
        var axSum = 0.0, aySum = 0.0, azSum = 0.0;
        var acount = 0;
        var aStart = ai - 4;
        if (aStart < 0) { aStart = 0; }
        for (var k = aStart; k <= ai; k++) {
            axSum += ad.x[k].toFloat();
            aySum += ad.y[k].toFloat();
            azSum += ad.z[k].toFloat();
            acount++;
        }
        if (acount < 1) { return null; }
        var ax = axSum / acount;
        var ay = aySum / acount;
        var az = azSum / acount;
        var alen = Math.sqrt(ax * ax + ay * ay + az * az);
        if (alen < 200.0) { return null; }

        /* Garmin accel -1000 mG di Z saat layar menghadap atas; up = -accel. */
        var ux = -ax / alen;
        var uy = -ay / alen;
        var uz = -az / alen;

        /* Sumbu atas jam (+Y, arah 12 o'clock) diproyeksikan ke bidang horizontal. */
        var fhx = -uy * ux;
        var fhy = 1.0 - uy * uy;
        var fhz = -uy * uz;
        var fhlen = Math.sqrt(fhx * fhx + fhy * fhy + fhz * fhz);
        if (fhlen < 0.15) { return null; }
        fhx = fhx / fhlen; fhy = fhy / fhlen; fhz = fhz / fhlen;

        var mxSum = 0.0, mySum = 0.0, mzSum = 0.0;
        var mcount = 0;
        var mStart = mi - 4;
        if (mStart < 0) { mStart = 0; }
        for (var k = mStart; k <= mi; k++) {
            mxSum += md.x[k].toFloat();
            mySum += md.y[k].toFloat();
            mzSum += md.z[k].toFloat();
            mcount++;
        }
        if (mcount < 1) { return null; }
        var mx = mxSum / mcount;
        var my = mySum / mcount;
        var mz = mzSum / mcount;

        /* Proyeksikan medan magnet ke bidang horizontal (tilt compensation). */
        var mdot = mx * ux + my * uy + mz * uz;
        var mhx = mx - mdot * ux;
        var mhy = my - mdot * uy;
        var mhz = mz - mdot * uz;
        var mlen = Math.sqrt(mhx * mhx + mhy * mhy + mhz * mhz);
        if (mlen < 5.0) { return null; }

        /* cross(up, forward_horizontal) */
        var cx = uy * fhz - uz * fhy;
        var cy = uz * fhx - ux * fhz;
        var cz = ux * fhy - uy * fhx;
        var sinH = mhx * cx + mhy * cy + mhz * cz;
        var cosH = mhx * fhx + mhy * fhy + mhz * fhz;
        if (sinH * sinH + cosH * cosH < 0.000001) { return null; }
        return Math.atan2(sinH, cosH) as Float;
    }

    function onTick() as Void {
        var now = System.getTimer();
        var dtMs = now - _lastTickMs;
        if (dtMs < 0) { dtMs = 0; }
        if (dtMs > 250) { dtMs = 250; }
        _lastTickMs = now;

        _pollHeading(now);
        _smoothHeading(now);

        if (now - _lastMetricsMs >= 1000) {
            _updateTime();
            _updateMetrics();
            _lastMetricsMs = now;
        }
        WatchUi.requestUpdate();
    }

    /* Sumber utama: heading hasil hitungan mag+accel dari callback.
       Cadangan: Activity.getActivityInfo().currentHeading (sumber watch face
       lama) lalu Sensor.getInfo().heading. Semua nilai dicatat untuk debug. */
    private function _pollHeading(now as Number) as Void {
        if (_lastPollMs > 0 && now - _lastPollMs < _pollIntervalMs) { return; }
        _lastPollMs = now;

        var t0 = System.getTimer();
        var gotAct = false;
        var actH = 0.0;
        var gotSens = false;
        var sensH = 0.0;

        try {
            var a = Activity.getActivityInfo();
            if (a != null) {
                if (a.currentHeading != null) {
                    var ah = a.currentHeading as Float;
                    if (ah >= -20.0 && ah <= 20.0) {
                        actH = ah;
                        gotAct = true;
                        _dbgAct = _fmt1(ah * 180.0 / Math.PI);
                    } else {
                        _dbgAct = "range";
                    }
                } else {
                    _dbgAct = "null";
                }
                if (a.currentHeartRate != null) {
                    _dbgHrAct = a.currentHeartRate;
                } else {
                    _dbgHrAct = null;
                }
            } else {
                _dbgAct = "na";
            }
        } catch (e) {
            if (_dbgErr.find("A") == null) { _dbgErr += "A"; }
        }

        try {
            var info = Sensor.getInfo();
            if (info != null) {
                if (info.heading != null) {
                    var sh = info.heading as Float;
                    if (sh >= -20.0 && sh <= 20.0) {
                        sensH = sh;
                        gotSens = true;
                        _dbgSens = _fmt1(sh * 180.0 / Math.PI);
                    } else {
                        _dbgSens = "range";
                    }
                } else {
                    _dbgSens = "null";
                }
                if (info.heartRate != null) {
                    _dbgHrSens = info.heartRate;
                } else {
                    _dbgHrSens = null;
                }
            } else {
                _dbgSens = "na";
            }
        } catch (e) {
            if (_dbgErr.find("S") == null) { _dbgErr += "S"; }
        }

        var cost = System.getTimer() - t0;
        if (cost < 0) { cost = 0; }

        /* Adaptif: jaga overhead getInfo() tetap rendah (target <= ~5-10%). */
        var want = cost * 20;
        if (want < 150) { want = 150; }
        if (want > 800) { want = 800; }
        _pollIntervalMs = want;

        var rawFresh = (_fallbackHeading != null && (now - _fallbackAt) <= FALLBACK_FRESH_MS);
        if (!rawFresh) {
            if (gotAct) {
                _hasFix = true;
                _hasHeadingError = false;
                _setTargetHeading(actH, now);
            } else if (gotSens) {
                _hasFix = true;
                _hasHeadingError = false;
                _setTargetHeading(sensH, now);
            }
        }
    }

    private function _writeDebug(now as Number) as Void {
        if (now - _dbgAt < 2500) { return; }
        _dbgAt = now;
        var hAct = "--";
        if (_dbgHrAct != null) { hAct = (_dbgHrAct as Number).toString(); }
        var hSen = "--";
        if (_dbgHrSens != null) { hSen = (_dbgHrSens as Number).toString(); }
        _dbgL1 = "c" + _cbCount + " r" + _dbgRaw + " a" + _dbgAct + " s" + _dbgSens;
        _dbgL2 = "M " + _dbgMag;
        _dbgL3 = "X " + _dbgAcc;
        _dbgL4 = "H " + _dbgHrHist + " A" + hAct + " S" + hSen;
        var s = "cb=" + _cbCount + " raw=" + _dbgRaw + " act=" + _dbgAct + " sen=" + _dbgSens
              + " mag=" + _dbgMag + " acc=" + _dbgAcc
              + " hist=" + _dbgHrHist + " hrA=" + hAct + " hrS=" + hSen + " hr=" + _hr
              + " err=" + _dbgErr;
        if (s.equals(_dbgText)) { return; }
        _dbgText = s;
        try { Application.Storage.setValue("dbg", s); } catch (e) {}
        System.println(s);
    }

    private function _wrapPi(a as Float) as Float {
        var twoPi = 2.0 * Math.PI;
        var turns = (a / twoPi).toNumber();
        var r = a - turns * twoPi;
        if (r > Math.PI) { r -= twoPi; }
        else if (r < -Math.PI) { r += twoPi; }
        return r;
    }

    private function _setTargetHeading(h as Float, now as Number) as Void {
        if (_targetHeading != null) {
            var delta = _wrapPi(h - (_targetHeading as Float));
            if (delta > -0.008 && delta < 0.008) { return; }
        }
        _targetHeading = h;
        if (_shownHeading == null) {
            _shownHeading = h;
            _rampFrom = h;
            _rampTo = h;
            _rampStartMs = now;
        } else {
            _rampFrom = _shownHeading;
            _rampTo = h;
            _rampStartMs = now;
        }
    }

    /* Interpolasi linear 900 ms antar update sensor ~1 Hz supaya jarum mulus. */
    private function _smoothHeading(now as Number) as Void {
        if (_rampFrom == null || _rampTo == null) { return; }
        var elapsed = now - _rampStartMs;
        if (elapsed < 0) { elapsed = 0; }
        if (elapsed >= RAMP_MS) {
            _shownHeading = _rampTo;
            return;
        }
        var t = elapsed.toFloat() / RAMP_MS;
        var d = _wrapPi((_rampTo as Float) - (_rampFrom as Float));
        _shownHeading = _wrapPi((_rampFrom as Float) + d * t);
    }

    private function _buildDateRun(text as String) as Void {
        _dateRun = new GlyphRun(text, 195, 169.6, TrailGlyphs.DL, TrailGlyphs.DL_W, TrailGlyphs.DL_X,
                                TrailGlyphs.DL_CHARS, TrailGlyphs.DL_SPACE, TrailGlyphs.DL_BASE);
    }

    private function _buildTimeRun(text as String) as Void {
        _timeRun = new GlyphRun(text, 195, 222.625, TrailGlyphs.BIG_SAND, TrailGlyphs.BIG_W, TrailGlyphs.BIG_X,
                                TrailGlyphs.BIG_CHARS, TrailGlyphs.BIG_SPACE, TrailGlyphs.BIG_BASE);
    }

    private function _buildHrRun(text as String) as Void {
        _hrRun = new GlyphRun(text, 195, 289.25, TrailGlyphs.HL, TrailGlyphs.HL_W, TrailGlyphs.HL_X,
                              TrailGlyphs.HL_CHARS, TrailGlyphs.HL_SPACE, TrailGlyphs.HL_BASE);
    }

    private function _buildStRun(text as String) as Void {
        _stRun = new GlyphRun(text, 195, 321.75, TrailGlyphs.ST, TrailGlyphs.ST_W, TrailGlyphs.ST_X,
                              TrailGlyphs.ST_CHARS, TrailGlyphs.ST_SPACE, TrailGlyphs.ST_BASE);
    }

    private function _updateTime() as Void {
        var info = Time.Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        _sec = info.sec;
        if (_sec < 0 || _sec > 59) { _sec = 0; }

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
        var dateText = dayStr + " " + info.day.toString() + " " + monStr;
        if (!dateText.equals(_dateText)) {
            _dateText = dateText;
            _buildDateRun(dateText);
        }
        var hh = info.hour;
        var mm = info.min;
        var timeText = (hh < 10 ? "0" : "") + hh.toString() + ":" + (mm < 10 ? "0" : "") + mm.toString();
        if (!timeText.equals(_timeText)) {
            _timeText = timeText;
            _buildTimeRun(timeText);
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

    private function _updateMetrics() as Void {
        try {
            var i = ActivityMonitor.getInfo();
            if (i != null && i.steps != null) { _steps = i.steps; }
        } catch (e) { _steps = 0; }
        _dbgHrHist = "--";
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
                    var ageStr = "";
                    var ageOk = true;
                    if (s.when != null) {
                        var age = nowSec - s.when.value();
                        if (age < 0) { age = 0; }
                        ageStr = "@" + age.toString();
                        if (age > 300) { ageOk = false; }
                    }
                    if (_dbgHrHist.equals("--")) { _dbgHrHist = rate.toString() + ageStr; }
                    /* 255 = INVALID_HR_SAMPLE; abaikan juga nilai mustahil/basi. */
                    if (rate > 0 && rate < 240 && rate != ActivityMonitor.INVALID_HR_SAMPLE && ageOk) {
                        _hr = rate;
                        break;
                    }
                }
            }
        } catch (e) { _hr = 0; _dbgHrHist = "err"; }
        if (_hr == 0 && _dbgHrAct != null) {
            var ar = _dbgHrAct as Number;
            if (ar > 0 && ar < 240 && ar != ActivityMonitor.INVALID_HR_SAMPLE) { _hr = ar; }
        }
        if (_hr == 0 && _dbgHrSens != null) {
            var sr = _dbgHrSens as Number;
            if (sr > 0 && sr < 240 && sr != ActivityMonitor.INVALID_HR_SAMPLE) { _hr = sr; }
        }
        try {
            var st = System.getSystemStats();
            if (st != null && st.battery != null) { _battery = st.battery.toNumber(); }
        } catch (e) { _battery = 100; }

        var hrText = "@ HR " + (_hr > 0 ? _hr.toString() : "--") + " BPM";
        if (!hrText.equals(_hrText)) {
            _hrText = hrText;
            _buildHrRun(hrText);
        }
        var stText = _formatSteps(_steps) + " LANGKAH";
        if (!stText.equals(_stText)) {
            _stText = stText;
            _buildStRun(stText);
        }
        _writeDebug(System.getTimer());
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        _k = dc.getWidth() / 240.0;
        dc.setColor(BG, BG);
        if (_bg == null && dc.getWidth() == 390 && dc.getHeight() == 390) {
            _bg = WatchUi.loadResource(Rez.Drawables.Bg) as WatchUi.BitmapResource;
        }
        if (_bg != null) {
            dc.drawBitmap(0, 0, _bg);
            _drawCompassRing(dc);
        } else {
            dc.clear();
            _drawVectorFallback(dc);
        }
        _drawBattery(dc);
        _drawTimeCard(dc);
        _drawMetrics(dc);
        _drawStatus(dc);
    }

    private function _drawCompassRing(dc as Graphics.Dc) as Void {
        var frame = 0;
        if (_shownHeading != null) {
            var deg = (_shownHeading as Float) * 180.0 / Math.PI;
            var turns = (deg / 360.0).toNumber();
            deg -= turns * 360.0;
            if (deg < 0.0) { deg += 360.0; }
            if (deg >= 360.0) { deg -= 360.0; }
            frame = (deg / 5.0 + 0.5).toNumber();
            if (frame >= TrailCompassTiles.STEPS) { frame = 0; }
        }

        if (frame != _lastFrame || _frameTiles == null) {
            var tiles = new Array<WatchUi.BitmapResource>[4];
            for (var i = 0; i < 4; i++) {
                tiles[i] = WatchUi.loadResource(TrailCompassTiles.TILES[frame * 4 + i]) as WatchUi.BitmapResource;
            }
            _frameTiles = tiles;
            _lastFrame = frame;
        }
        var ft = _frameTiles;
        if (ft != null) {
            for (var i = 0; i < 4; i++) {
                var idx = frame * 4 + i;
                dc.drawBitmap(TrailCompassTiles.X[idx], TrailCompassTiles.Y[idx], ft[i]);
            }
        }

        var s = _sec;
        if (s < 0 || s > 59) { s = 0; }
        if (s != _lastDotSec || _dotBmp == null) {
            _dotBmp = WatchUi.loadResource(TrailDots.TILES[s]) as WatchUi.BitmapResource;
            _lastDotSec = s;
        }
        var db = _dotBmp;
        if (db != null) {
            dc.drawBitmap(TrailDots.X[s], TrailDots.Y[s], db);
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

    private function _drawTimeCard(dc as Graphics.Dc) as Void {
        if (_bg == null) {
            dc.setColor(CARD, BG);
            dc.fillRoundedRectangle(X(46), X(86), X(148), X(68), X(10));
            dc.setColor(MOSS, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(X(2));
            dc.drawRoundedRectangle(X(46), X(86), X(148), X(68), X(10));
        }
        if (_dateRun != null) { (_dateRun as GlyphRun).draw(dc); }
        if (_timeRun != null) { (_timeRun as GlyphRun).draw(dc); }
    }

    private function _drawMetrics(dc as Graphics.Dc) as Void {
        if (_hrRun != null) { (_hrRun as GlyphRun).draw(dc); }
        if (_stRun != null) { (_stRun as GlyphRun).draw(dc); }
    }

    private function _drawStatus(dc as Graphics.Dc) as Void {
        if (_hasFix) { return; }
        var msg = _hasHeadingError ? "SENSOR TIDAK TERSEDIA" : "MENCARI ARAH...";
        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(X(120), X(154), Graphics.FONT_XTINY, msg,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    /* Fallback vektor bila aset background tidak tersedia (mis. layar non-390). */
    private function _drawVectorFallback(dc as Graphics.Dc) as Void {
        var r = 104;
        dc.setColor(MOSS, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(X(2));
        dc.drawCircle(X(120), X(120), X(r));
        dc.setColor(LIME, Graphics.COLOR_TRANSPARENT);
        dc.drawText(X(120), X(120), Graphics.FONT_SMALL, "TRAIL COMPASS",
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
