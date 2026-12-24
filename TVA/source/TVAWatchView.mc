import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Timer;
import Toybox.WatchUi;

//! TVA Chronometer — original Marvel / TVA watch face for Forerunner 165.
//!
//! Film-accurate retro CRT TemPad styling: faint amber grid, large chamfered
//! digital hero clock, a live Sacred Timeline band (cream Tempad trunk with
//! growing and pruning branches), animated Miss Minutes on a rotating plinth,
//! compact readable status column and two bottom micro charts.  AOD is a dim
//! orange chamfered digit clock on pure black.
class TVAWatchView extends WatchFace {

    // ---- geometry (390 x 390 AMOLED) ------------------------------------
    const CX = 195;
    const CY = 195;

    // Sacred Timeline band interior x44..346, trunk centre y224.
    const TL_X0 = 44;
    const TL_X1 = 346;
    const TL_CY = 224.0;
    const TL_STEPS = 72;
    const DEG2RAD = 0.017453292519943295;

    // Catmull-Rom trunk control points (offsets from TL_CY), traced from the
    // film's Tempad Sacred Timeline screen.
    const TL_CTRL_X = [44.0, 71.1, 86.2, 107.9, 129.5, 183.6, 205.3, 248.6, 270.2, 291.9, 313.5, 346.0] as Array<Float>;
    const TL_CTRL_Y = [0.7, -3.0, -2.7, 3.0, 3.0, -3.7, -7.5, 0.7, 1.5, 1.5, 0.0, -1.5] as Array<Float>;

    // Branch table (17 cream tapering fibres, parent -1 = trunk).
    // S = root X for trunk branches, fork fraction for child branches.
    // LEN = arc length px, A0 = start heading deg (- = up), K = curvature
    // deg/px, THICK = 2 (bough) or 1 (tendril), T0/DUR = sprout timing.
    const BR_COUNT = 17;
    const BR_PARENT = [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, 6, 5, 2] as Array<Number>;
    const BR_S = [44.0, 46.2, 78.6, 102.5, 128.4, 154.4, 183.6, 185.8, 248.6, 252.9, 287.5, 287.5, 330.8, 330.8, 0.50, 0.50, 0.50] as Array<Float>;
    const BR_LEN = [19.3, 32.0, 43.2, 30.2, 35.3, 43.6, 53.9, 35.9, 29.9, 32.1, 25.6, 24.1, 15.4, 15.2, 23.1, 18.4, 20.6] as Array<Float>;
    const BR_A0 = [-47.6, 36.2, -13.7, 33.8, -25.5, 25.5, -19.3, 38.8, -21.8, 32.3, -30.0, 28.0, -10.1, 3.3, 14.7, 41.8, -23.6] as Array<Float>;
    const BR_K = [0.0, -0.51, 0.07, -0.22, 0.15, -0.29, 0.15, -0.36, 0.15, -0.22, 0.22, -0.15, 0.0, 0.0, 0.25, -0.13, 0.07] as Array<Float>;
    const BR_THICK = [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1, 1, 1, 1, 1, 1] as Array<Number>;
    const BR_T0 = [0.29, 0.23, 0.27, 0.31, 0.34, 0.37, 0.40, 0.43, 0.46, 0.49, 0.52, 0.55, 0.58, 0.60, 0.54, 0.51, 0.42] as Array<Float>;
    const BR_DUR = [0.09, 0.10, 0.11, 0.10, 0.11, 0.12, 0.13, 0.11, 0.10, 0.10, 0.10, 0.09, 0.08, 0.08, 0.07, 0.07, 0.07] as Array<Float>;
    const TL_BURST0 = 0.76;
    const TL_BURST1 = 0.90;
    const TL_PRUNE0 = 0.905;
    const TL_PRUNE1 = 0.975;

    // Hero clock opaque sprite cells (chamfered CRT digital digits).
    const CLK_HOUR_X = [70, 112] as Array<Number>;
    const CLK_MIN_X = [172, 214] as Array<Number>;
    const CLK_COLON_X = 154;
    const CLK_Y = 86;
    const SEC_X = [282, 301] as Array<Number>;
    const SEC_Y = 112;

    // Dim AOD cells.
    const AOD_X = [108, 148, 202, 242] as Array<Number>;
    const AOD_COLON_X = 188;
    const AOD_Y = 159;

    // Miss Minutes animated opaque regions + lit plinth.
    const MM_X = 234;
    const MM_Y = 246;
    const MM_FRAMES = 12;
    const MM_CX = 276;
    const MM_CY = 292;
    const MM_R = 34;

    // Status column and bottom micro charts.
    const BAT_CELL_X = [95, 103, 111] as Array<Number>;
    const BAT_CELL_W = [6, 6, 6] as Array<Number>;
    const BAT_CELL_Y = 271;
    const BAT_CELL_H = 9;
    const STAT_TEXT_X = 132;
    const STAT_PCT_Y = 275;
    const STAT_STEPS_Y = 300;
    const STAT_DATE_Y = 325;

    // Timer cadence: ~6.7 fps; timeline 72 ticks (~10.8 s), Miss Minutes
    // 12 frames per 1.8 s (blink on every second cycle).
    const FRAME_MS = 150;

    // ---- palette --------------------------------------------------------
    const C_BG = 0x060302;
    const C_CREAM = 0xF0E1BB;
    const C_TL_GLOW = 0x5C3812;
    const C_TL_DEEP = 0x301A08;
    const C_TL_HOT = 0xFFF4D8;
    const C_TL_WARM = 0xFFC46E;
    const C_ORANGE = 0xFF8A1F;
    const C_AMBER = 0xFFB347;
    const C_STAT = 0xFFC47E;
    const C_GREEN = 0x52FF4A;
    const C_GREEN_HI = 0xA4FF8A;
    const C_SCAN = 0x1A0C05;
    const C_IND_DIM = 0x7A2C00;

    const DAY_NAMES = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"] as Array<String>;
    const MONTH_NAMES = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN",
                         "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"] as Array<String>;

    // ---- resources ------------------------------------------------------
    private var _bg as WatchUi.BitmapResource or Null;
    private var _clkDigits as Array<WatchUi.BitmapResource> = [];
    private var _clkColon as WatchUi.BitmapResource or Null;
    private var _secDigits as Array<WatchUi.BitmapResource> = [];
    private var _mmFrames as Array<WatchUi.BitmapResource> = [];
    private var _aodDigits as Array<WatchUi.BitmapResource> = [];
    private var _aodColon as WatchUi.BitmapResource or Null;
    private var _fontStat as WatchUi.FontResource or Null;
    private var _fontTiny as WatchUi.FontResource or Null;

    // ---- live state -----------------------------------------------------
    private var _battery as Float = 0.0;
    private var _charging as Boolean = false;
    private var _steps as Number = 0;
    private var _dateText as String = "";

    // ---- animation / lifecycle -----------------------------------------
    private var _animTimer as Timer.Timer? = null;
    private var _animFrame as Number = 0;
    private var _animTick as Boolean = false;
    private var _sleeping as Boolean = false;

    // Sacred Timeline per-frame scratch state (preallocated).
    private var _tlActive as Array<Boolean> = [];
    private var _tlGrow as Array<Float> = [];
    private var _tlRootX as Array<Float> = [];
    private var _tlRootY as Array<Float> = [];
    private var _tlPx as Array<Float> = [];
    private var _tlPy as Array<Float> = [];

    function initialize() {
        WatchFace.initialize();
        for (var i = 0; i < BR_COUNT; i++) {
            _tlActive.add(true);
            _tlGrow.add(0.0);
            _tlRootX.add(0.0);
            _tlRootY.add(0.0);
        }
        for (var j = 0; j < 18; j++) {
            _tlPx.add(0.0);
            _tlPy.add(0.0);
        }
    }

    // ---------------------------------------------------------------------
    //  Resource loading (explicit IDs: CIQ cannot index Rez dynamically)
    // ---------------------------------------------------------------------
    private function loadAssets() as Void {
        if (_bg != null) {
            return;
        }
        try {
            _bg = WatchUi.loadResource(Rez.Drawables.BgMain) as WatchUi.BitmapResource;
            _clkDigits = [
                WatchUi.loadResource(Rez.Drawables.Clk0) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Clk1) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Clk2) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Clk3) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Clk4) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Clk5) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Clk6) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Clk7) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Clk8) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Clk9) as WatchUi.BitmapResource
            ];
            _clkColon = WatchUi.loadResource(Rez.Drawables.ClkColon) as WatchUi.BitmapResource;
            _secDigits = [
                WatchUi.loadResource(Rez.Drawables.Sec0) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Sec1) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Sec2) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Sec3) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Sec4) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Sec5) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Sec6) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Sec7) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Sec8) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Sec9) as WatchUi.BitmapResource
            ];
            _mmFrames = [
                WatchUi.loadResource(Rez.Drawables.Mm00) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Mm01) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Mm02) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Mm03) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Mm04) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Mm05) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Mm06) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Mm07) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Mm08) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Mm09) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Mm10) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Mm11) as WatchUi.BitmapResource
            ];
            _aodDigits = [
                WatchUi.loadResource(Rez.Drawables.Aod0) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Aod1) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Aod2) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Aod3) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Aod4) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Aod5) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Aod6) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Aod7) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Aod8) as WatchUi.BitmapResource,
                WatchUi.loadResource(Rez.Drawables.Aod9) as WatchUi.BitmapResource
            ];
            _aodColon = WatchUi.loadResource(Rez.Drawables.AodColon) as WatchUi.BitmapResource;
            _fontStat = WatchUi.loadResource(Rez.Fonts.TvaStat) as WatchUi.FontResource;
            _fontTiny = WatchUi.loadResource(Rez.Fonts.TvaTiny) as WatchUi.FontResource;
        } catch (e) {
            // Fallback built-in fonts remain usable if a resource is absent.
        }
    }

    // ---------------------------------------------------------------------
    //  Lifecycle
    // ---------------------------------------------------------------------
    function onLayout(dc as Graphics.Dc) as Void {
        loadAssets();
    }

    function onShow() as Void {
        loadAssets();
        _sleeping = false;
        startAnimationTimer();
        WatchUi.requestUpdate();
    }

    function onEnterSleep() as Void {
        _sleeping = true;
        _animTick = false;
        if (_animTimer != null) {
            _animTimer.stop();
        }
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _sleeping = false;
        startAnimationTimer();
        WatchUi.requestUpdate();
    }

    function onHide() as Void {
        _animTick = false;
        if (_animTimer != null) {
            _animTimer.stop();
        }
    }

    private function startAnimationTimer() as Void {
        if (_sleeping) {
            return;
        }
        if (_animTimer == null) {
            _animTimer = new Timer.Timer();
        }
        _animTimer.start(method(:onAnimationTick), FRAME_MS, true);
    }

    function onAnimationTick() as Void {
        if (_sleeping) {
            return;
        }
        _animTick = true;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(C_BG, C_BG);
        dc.clear();

        if (_sleeping) {
            drawAodClock(dc);
            return;
        }

        if (_bg == null) {
            loadAssets();
        }
        if (!_animTick) {
            collectData();
        }
        _animTick = false;

        _animFrame += 1;
        if (_animFrame >= TL_STEPS) {
            _animFrame = 0;
        }
        var mmFrame = ((_animFrame / 6).toNumber()) % MM_FRAMES;
        if (((_animFrame / 36).toNumber() % 2) == 1) {
            if (mmFrame == 8) { mmFrame = 10; }
            else if (mmFrame == 9) { mmFrame = 11; }
        }

        dc.setAntiAlias(true);
        drawBackground(dc);
        drawCrtSweep(dc, _animFrame);
        drawHeaderIndicator(dc, _animFrame);
        drawTimeline(dc, _animFrame);
        drawClock(dc);
        drawPlinth(dc, _animFrame);
        drawMissMinutes(dc, mmFrame);
        drawStatusColumn(dc);
    }

    // ---------------------------------------------------------------------
    //  Data collection (full updates only)
    // ---------------------------------------------------------------------
    private function collectData() as Void {
        try {
            var stats = System.getSystemStats();
            _battery = stats.battery;
            _charging = stats.charging;
        } catch (e) {
        }
        try {
            var mon = ActivityMonitor.getInfo();
            if (mon != null) {
                var s = mon.steps;
                if (s != null) { _steps = s; }
            }
        } catch (e) {
        }
        _dateText = makeDateText();
    }

    private function makeDateText() as String {
        try {
            var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
            var dow = info.day_of_week - 1;
            if (dow < 0 || dow > 6) { dow = 0; }
            var mon = info.month - 1;
            if (mon < 0 || mon > 11) { mon = 0; }
            return DAY_NAMES[dow] + ", " + MONTH_NAMES[mon] + " " + info.day.format("%d");
        } catch (e) {
            return "";
        }
    }

    private function formatSteps(n as Number) as String {
        var s = n.format("%d");
        var len = s.length();
        if (len <= 3) { return s; }
        var first = len % 3;
        if (first == 0) { first = 3; }
        var out = s.substring(0, first);
        var i = first;
        while (i < len) {
            out = out + "." + s.substring(i, i + 3);
            i += 3;
        }
        return out;
    }

    // ---------------------------------------------------------------------
    //  Backdrop + subtle CRT effects
    // ---------------------------------------------------------------------
    private function drawBackground(dc as Graphics.Dc) as Void {
        var bmp = _bg;
        if (bmp != null) {
            dc.drawBitmap(0, 0, bmp as WatchUi.BitmapResource);
        } else {
            dc.setColor(C_BG, C_BG);
            dc.fillRectangle(0, 0, 390, 390);
        }
    }

    private function drawCrtSweep(dc as Graphics.Dc, frame as Number) as Void {
        var y = 26 + (((frame * 7) % 338));
        var dy = (y - CY).toFloat();
        var dx = Math.sqrt((170.0 * 170.0) - (dy * dy)).toNumber();
        dc.setColor(C_SCAN, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(CX - dx, y, dx * 2, 1);
    }

    private function drawHeaderIndicator(dc as Graphics.Dc, frame as Number) as Void {
        dc.setColor(((frame % 16) < 8) ? C_ORANGE : C_IND_DIM,
                    Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(278, 68, 3);
        dc.setColor(C_ORANGE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(278, 68, 1);
    }

    // ---------------------------------------------------------------------
    //  Sacred Timeline (Tempad cream branching fibres)
    // ---------------------------------------------------------------------
    private function timelineY(x as Float, t as Float) as Float {
        var y;
        var n = TL_CTRL_X.size() - 1;
        if (x <= TL_CTRL_X[0]) {
            y = TL_CTRL_Y[0];
        } else if (x >= TL_CTRL_X[n]) {
            y = TL_CTRL_Y[n];
        } else {
            var i = 0;
            while ((i < n - 1) && (x > TL_CTRL_X[i + 1])) { i += 1; }
            var x1 = TL_CTRL_X[i];
            var x2 = TL_CTRL_X[i + 1];
            var s = (x - x1) / (x2 - x1);
            var p0 = TL_CTRL_Y[(i > 0) ? (i - 1) : 0];
            var p1 = TL_CTRL_Y[i];
            var p2 = TL_CTRL_Y[i + 1];
            var p3 = TL_CTRL_Y[(i < n - 1) ? (i + 2) : n];
            var m1 = (p2 - p0) / 2.0;
            var m2 = (p3 - p1) / 2.0;
            var s2 = s * s;
            var s3 = s2 * s;
            y = ((2.0 * s3) - (3.0 * s2) + 1.0) * p1
              + (s3 - (2.0 * s2) + s) * m1
              + ((-2.0 * s3) + (3.0 * s2)) * p2
              + (s3 - s2) * m2;
        }
        return TL_CY + y
             + (0.55 * Math.sin((x * 0.075) + (t * 0.65)))
             + (0.25 * Math.sin((x * 0.145) - (t * 0.90)));
    }

    private function clampF(v as Float, lo as Float, hi as Float) as Float {
        if (v < lo) { return lo; }
        if (v > hi) { return hi; }
        return v;
    }

    private function smoothF(v as Float) as Float {
        var c = clampF(v, 0.0, 1.0);
        return c * c * (3.0 - (2.0 * c));
    }

    private function lerpColor(a as Number, b as Number, f as Float) as Number {
        if (f <= 0.0) { return a; }
        if (f >= 1.0) { return b; }
        var ar = (a >> 16) & 0xFF;
        var ag = (a >> 8) & 0xFF;
        var ab = a & 0xFF;
        var br = (b >> 16) & 0xFF;
        var bg = (b >> 8) & 0xFF;
        var bb = b & 0xFF;
        var r = ar + ((br - ar) * f).toNumber();
        var g = ag + ((bg - ag) * f).toNumber();
        var bl = ab + ((bb - ab) * f).toNumber();
        if (r < 0) { r = 0; } else if (r > 255) { r = 255; }
        if (g < 0) { g = 0; } else if (g > 255) { g = 255; }
        if (bl < 0) { bl = 0; } else if (bl > 255) { bl = 255; }
        return (r << 16) | (g << 8) | bl;
    }

    private function drawTrunkSpan(dc as Graphics.Dc, t as Float,
                                   xa as Number, xb as Number,
                                   width as Number, color as Number) as Void {
        if (xb <= xa) { return; }
        dc.setPenWidth(width);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var px = xa.toFloat();
        var py = timelineY(px, t);
        for (var x = xa + 3; x <= xb; x += 3) {
            var xf = x.toFloat();
            var yy = timelineY(xf, t);
            dc.drawLine(px.toNumber(), py.toNumber(), xf.toNumber(), yy.toNumber());
            px = xf;
            py = yy;
        }
        if (px.toNumber() < xb) {
            var xe = xb.toFloat();
            var ye = timelineY(xe, t);
            dc.drawLine(px.toNumber(), py.toNumber(), xe.toNumber(), ye.toNumber());
        }
    }

    private function tlCurvePoint(idx as Number, arc as Float, t as Float) as Array<Float> {
        var x = _tlRootX[idx];
        var y = _tlRootY[idx];
        var a = BR_A0[idx] * DEG2RAD;
        var k = BR_K[idx] * DEG2RAD;
        var ds = arc / 8.0;
        for (var j = 0; j < 8; j++) {
            var am = a + (k * arc * ((j.toFloat() + 0.5) / 8.0));
            x += Math.cos(am) * ds;
            y += Math.sin(am) * ds;
        }
        return [x, y] as Array<Float>;
    }

    private function tlPrepare(u as Float, t as Float, prune as Float) as Void {
        var i;
        for (i = 0; i < BR_COUNT; i++) {
            _tlGrow[i] = smoothF((u - BR_T0[i]) / BR_DUR[i]) * prune;
            _tlActive[i] = true;
        }
        for (i = 0; i < BR_COUNT; i++) {
            var par = BR_PARENT[i];
            if (par < 0) {
                var rx = BR_S[i];
                _tlRootX[i] = rx;
                _tlRootY[i] = timelineY(rx, t);
            } else if ((!_tlActive[par]) || (_tlGrow[par] < BR_S[i])) {
                _tlActive[i] = false;
            } else {
                var pt = tlCurvePoint(par, BR_S[i], t);
                _tlRootX[i] = pt[0];
                _tlRootY[i] = pt[1];
            }
        }
    }

    private function tlBuildCurve(idx as Number, t as Float, n as Number) as Number {
        var g = _tlGrow[idx];
        if (g <= 0.004) { return 0; }
        var x = _tlRootX[idx];
        var y = _tlRootY[idx];
        var len = BR_LEN[idx];
        var sTot = len * g;
        var a = BR_A0[idx] * DEG2RAD;
        var k = BR_K[idx] * DEG2RAD;
        var nf = n.toFloat();
        var ds = sTot / nf;
        _tlPx[0] = x;
        _tlPy[0] = y;
        for (var j = 0; j < n; j++) {
            var am = a + (k * sTot * ((j.toFloat() + 0.5) / nf));
            x += Math.cos(am) * ds;
            y += Math.sin(am) * ds;
            _tlPx[j + 1] = x;
            _tlPy[j + 1] = y;
        }
        return n + 1;
    }

    private function tlDrawPoints(dc as Graphics.Dc, count as Number,
                                  width as Number, color as Number) as Void {
        if (count < 2) { return; }
        dc.setPenWidth(width);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        for (var j = 1; j < count; j++) {
            dc.drawLine(_tlPx[j - 1].toNumber(), _tlPy[j - 1].toNumber(),
                        _tlPx[j].toNumber(), _tlPy[j].toNumber());
        }
    }

    private function drawTimeline(dc as Graphics.Dc, step as Number) as Void {
        var u = step.toFloat() / TL_STEPS.toFloat();
        var t = u * 2.0 * Math.PI;
        var prune = 1.0 - smoothF((u - TL_PRUNE0) / (TL_PRUNE1 - TL_PRUNE0));
        var burst = smoothF((u - TL_BURST0) / 0.05) * (1.0 - smoothF((u - TL_BURST1) / 0.035));
        var flick = 0.5 + (0.5 * Math.sin(u * 2.0 * Math.PI * 8.0));
        var i;
        var count;
        var n;

        tlPrepare(u, t, prune);

        // ---- cream-white undulating trunk with warm halo ----
        drawTrunkSpan(dc, t, 44, 346, 5, C_TL_DEEP);
        drawTrunkSpan(dc, t, 44, 346, 3, C_TL_GLOW);
        drawTrunkSpan(dc, t, 44, 346, 1, C_CREAM);

        // ---- glow under every branch ----
        for (i = 0; i < BR_COUNT; i++) {
            if ((!_tlActive[i]) || (_tlGrow[i] <= 0.004)) { continue; }
            var thick = BR_THICK[i];
            n = 14;
            if (thick == 1) { n = 10; }
            count = tlBuildCurve(i, t, n);
            if (count < 2) { continue; }
            var gw = 2;
            var gc = C_TL_DEEP;
            if (thick == 2) {
                gw = 3;
                gc = C_TL_GLOW;
            }
            if (burst > 0.4) { gw += 1; }
            tlDrawPoints(dc, count, gw, gc);
        }

        // ---- thin cream tapered fibres, slight warmth during burst ----
        var body = C_CREAM;
        if (burst > 0.15) {
            var flash = C_TL_WARM;
            if (flick > 0.5) { flash = C_TL_HOT; }
            body = lerpColor(C_CREAM, flash, burst * 0.7);
        }
        for (i = 0; i < BR_COUNT; i++) {
            if ((!_tlActive[i]) || (_tlGrow[i] <= 0.004)) { continue; }
            var thick2 = BR_THICK[i];
            n = 14;
            if (thick2 == 1) { n = 10; }
            count = tlBuildCurve(i, t, n);
            if (count < 2) { continue; }
            if ((thick2 == 2) || (burst > 0.5)) {
                var rootCount = 2 + ((n.toFloat() * 0.42).toNumber());
                tlDrawPoints(dc, rootCount, 2, body);
            }
            tlDrawPoints(dc, count, 1, body);
        }

        // ---- two bright streaks travelling along the trunk ----
        for (var k = 0; k < 2; k++) {
            var p = (u * (1.0 + (0.6 * burst))) + 0.08 + (k.toFloat() * 0.5);
            while (p >= 1.0) { p -= 1.0; }
            var head = 44.0 + (p * 302.0);
            var xa = head - 18.0;
            if (xa < 44.0) { xa = 44.0; }
            drawTrunkSpan(dc, t, xa.toNumber(), head.toNumber(), 1, C_TL_HOT);
        }
    }

    // ---------------------------------------------------------------------
    //  Hero clock + seconds (opaque chamfered digital sprites)
    // ---------------------------------------------------------------------
    private function drawClock(dc as Graphics.Dc) as Void {
        var t = System.getClockTime();
        var is24 = System.getDeviceSettings().is24Hour;
        var hi = t.hour;
        if (!is24) {
            hi = t.hour % 12;
            if (hi == 0) { hi = 12; }
        }
        var h10 = (hi / 10).toNumber();
        var h1 = (hi % 10).toNumber();
        if (is24 || hi >= 10) {
            dc.drawBitmap(CLK_HOUR_X[0], CLK_Y, _clkDigits[h10]);
        }
        dc.drawBitmap(CLK_HOUR_X[1], CLK_Y, _clkDigits[h1]);

        var colon = _clkColon;
        if (colon != null) {
            dc.drawBitmap(CLK_COLON_X, CLK_Y, colon as WatchUi.BitmapResource);
        }

        var m10 = (t.min / 10).toNumber();
        var m1 = (t.min % 10).toNumber();
        dc.drawBitmap(CLK_MIN_X[0], CLK_Y, _clkDigits[m10]);
        dc.drawBitmap(CLK_MIN_X[1], CLK_Y, _clkDigits[m1]);

        var s10 = (t.sec / 10).toNumber();
        var s1 = (t.sec % 10).toNumber();
        dc.drawBitmap(SEC_X[0], SEC_Y, _secDigits[s10]);
        dc.drawBitmap(SEC_X[1], SEC_Y, _secDigits[s1]);
    }

    // ---------------------------------------------------------------------
    //  Miss Minutes plinth (rotating ticks) + sprite frame
    // ---------------------------------------------------------------------
    private function drawPlinth(dc as Graphics.Dc, frame as Number) as Void {
        // Warm breathing halo behind the mascot.
        var pulse = (Math.sin((frame.toFloat() * 2.0 * Math.PI) / TL_STEPS.toFloat()) + 1.0) * 0.5;
        dc.setColor(C_TL_DEEP, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(MM_CX, MM_CY, 26 + (pulse * 3.0).toNumber());

        // 24 radial ticks rotating slowly around the plinth.
        var phase = frame.toFloat() * 0.045;
        for (var i = 0; i < 24; i++) {
            var ang = ((i.toFloat() * 2.0 * Math.PI) / 24.0) + phase;
            var major = (i % 6 == 0);
            var r0 = MM_R - (major ? 6 : 3);
            dc.setPenWidth(major ? 2 : 1);
            dc.setColor(major ? C_ORANGE : C_IND_DIM, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(
                (MM_CX + (r0.toFloat() * Math.cos(ang))).toNumber(),
                (MM_CY + (r0.toFloat() * Math.sin(ang))).toNumber(),
                (MM_CX + ((MM_R - 1).toFloat() * Math.cos(ang))).toNumber(),
                (MM_CY + ((MM_R - 1).toFloat() * Math.sin(ang))).toNumber());
        }
    }

    private function drawMissMinutes(dc as Graphics.Dc, frame as Number) as Void {
        if (frame >= 0 && frame < _mmFrames.size()) {
            dc.drawBitmap(MM_X, MM_Y, _mmFrames[frame]);
        }
    }

    // ---------------------------------------------------------------------
    //  Compact status column: battery %, steps, date
    // ---------------------------------------------------------------------
    private function drawStatText(dc as Graphics.Dc, x as Number, y as Number,
                                  text as String, font as WatchUi.FontResource or Null) as Void {
        dc.setColor(C_STAT, Graphics.COLOR_TRANSPARENT);
        if (font != null) {
            dc.drawText(x, y, font as WatchUi.FontResource, text,
                        Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            dc.drawText(x, y, Graphics.FONT_XTINY, text,
                        Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    private function drawStatusColumn(dc as Graphics.Dc) as Void {
        var font = _fontStat;
        if (font == null) {
            font = _fontTiny;
        }
        var pct = _battery.toNumber();
        if (pct < 0) { pct = 0; }
        if (pct > 100) { pct = 100; }
        var bars = ((pct * 3 + 99) / 100).toNumber();
        if (bars < 0) { bars = 0; }
        if (bars > 3) { bars = 3; }
        var hi = _charging ? 0xE0FFD0 : C_GREEN_HI;
        for (var i = 0; i < 3; i++) {
            if (i < bars) {
                dc.setColor(C_GREEN, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(BAT_CELL_X[i], BAT_CELL_Y, BAT_CELL_W[i], BAT_CELL_H);
                dc.setColor(hi, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(BAT_CELL_X[i], BAT_CELL_Y, BAT_CELL_W[i], 1);
            }
        }
        drawStatText(dc, STAT_TEXT_X, STAT_PCT_Y, pct.format("%d") + "%", font);
        drawStatText(dc, STAT_TEXT_X, STAT_STEPS_Y, formatSteps(_steps), font);
        drawStatText(dc, STAT_TEXT_X, STAT_DATE_Y, _dateText, font);
    }

    // ---------------------------------------------------------------------
    //  Always-on display: dim orange chamfered HH:MM on pure black
    // ---------------------------------------------------------------------
    private function drawAodClock(dc as Graphics.Dc) as Void {
        if (_aodColon == null) {
            loadAssets();
        }
        var t = System.getClockTime();
        var is24 = System.getDeviceSettings().is24Hour;
        var hi = t.hour;
        if (!is24) {
            hi = t.hour % 12;
            if (hi == 0) { hi = 12; }
        }
        var h10 = (hi / 10).toNumber();
        var h1 = (hi % 10).toNumber();
        var m10 = (t.min / 10).toNumber();
        var m1 = (t.min % 10).toNumber();
        if (is24 || hi >= 10) {
            dc.drawBitmap(AOD_X[0], AOD_Y, _aodDigits[h10]);
        }
        dc.drawBitmap(AOD_X[1], AOD_Y, _aodDigits[h1]);
        var colon = _aodColon;
        if (colon != null) {
            dc.drawBitmap(AOD_COLON_X, AOD_Y, colon as WatchUi.BitmapResource);
        }
        dc.drawBitmap(AOD_X[2], AOD_Y, _aodDigits[m10]);
        dc.drawBitmap(AOD_X[3], AOD_Y, _aodDigits[m1]);
    }
}
