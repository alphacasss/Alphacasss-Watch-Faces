import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Timer;
import Toybox.WatchUi;

//! TVA Sacred Timeline — animated Marvel / TVA HUD watch face.
//!
//! The static HUD chrome is a 390x390 baked backdrop. Every live element is
//! drawn over it on each update: the Sacred Timeline (one white-hot undulating
//! trunk with white-to-orange branches that sprout, burst and prune), Franklin
//! Gothic Demi Cond clock and seconds, animated Miss Minutes sprite frames,
//! battery, steps, date and two mini monitoring charts. While asleep only a dim
//! Franklin Gothic Demi Cond time is burned on black.
class TVAWatchView extends WatchFace {

    // ---- geometry (390 x 390 AMOLED) ------------------------------------
    const CX = 195;
    const CY = 195;

    // Sacred Timeline interior: x101..320, trunk centre line y123.
    const TL_X0 = 101;
    const TL_X1 = 320;
    const TL_CY = 123.0;
    const TL_STEPS = 72;
    const DEG2RAD = 0.017453292519943295;

    // Branch table (film look: white trunk + sprouting orange flame arcs).
    // parent: -1 = trunk (S = root X), else branch index (S = fork fraction).
    // LEN = arc length in px, A0 = start heading in degrees (- = up),
    // K = curvature deg/px, THICK = 2 (bough) or 1 (tendril),
    // T0/DUR = sprout start and duration as a fraction of the 72-step loop.
    // Tempad timeline: ONE cream-white undulating trunk and 14 long shallow
    // tapering branches plus 3 aerial forks. Trunk control points trace the
    // film's Tempad screen; branches grow from left to right as their roots
    // are reached. LEN = arc length, A0 = heading deg (- = up), K = curvature
    // deg/px, T0/DUR = sprout start and duration in the 72-step loop.
    const BR_COUNT = 17;
    const BR_PARENT = [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, 6, 5, 2] as Array<Number>;
    const BR_S = [101.0, 102.6, 126.1, 143.4, 162.2, 181.1, 202.3, 203.8, 249.4, 252.5, 277.6, 277.6, 309.0, 309.0, 0.45, 0.46, 0.48] as Array<Float>;
    const BR_LEN = [17.0, 26.4, 31.9, 24.1, 27.8, 33.9, 40.7, 29.6, 23.0, 26.1, 20.3, 19.6, 11.4, 11.0, 17.1, 13.5, 15.2] as Array<Float>;
    const BR_A0 = [-56.5, 48.4, -18.1, 42.3, -34.9, 34.9, -26.2, 49.2, -29.8, 42.5, -38.8, 38.6, -15.0, 4.3, 17.1, 43.3, -24.0] as Array<Float>;
    const BR_K = [0.0, -0.7, 0.1, -0.3, 0.2, -0.4, 0.2, -0.5, 0.2, -0.3, 0.3, -0.2, 0.0, 0.0, 0.4, -0.2, 0.1] as Array<Float>;
    const BR_THICK = [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1, 1, 1, 1, 1, 1] as Array<Number>;
    const BR_T0 = [0.29, 0.23, 0.27, 0.31, 0.34, 0.37, 0.40, 0.43, 0.46, 0.49, 0.52, 0.55, 0.58, 0.60, 0.54, 0.51, 0.42] as Array<Float>;
    const BR_DUR = [0.09, 0.10, 0.11, 0.10, 0.11, 0.12, 0.13, 0.11, 0.10, 0.10, 0.10, 0.09, 0.08, 0.08, 0.07, 0.07, 0.07] as Array<Float>;

    // Catmull-Rom control points for the undulating trunk (offsets from TL_CY).
    const TL_CTRL_X = [101.0, 120.6, 131.6, 147.3, 163.0, 202.3, 217.9, 249.4, 265.1, 280.8, 296.5, 319.4] as Array<Float>;
    const TL_CTRL_Y = [0.8, -3.1, -2.8, 3.1, 3.1, -3.9, -7.9, 0.8, 1.6, 1.6, 0.0, -1.6] as Array<Float>;

    // Timeline lifecycle inside the 72-step loop (~10.8 s at 150 ms).
    const TL_BURST0 = 0.76;
    const TL_BURST1 = 0.90;
    const TL_PRUNE0 = 0.905;
    const TL_PRUNE1 = 0.975;

    // Large clock cell positions (opaque 31x48 digit sprites).
    const CLK_X0 = 104;
    const CLK_X1 = 135;
    const CLK_COLON_X = 166;
    const CLK_M0 = 178;
    const CLK_M1 = 209;
    const CLK_Y = 165;

    // Seconds cells (opaque 15x33 digit sprites).
    const SEC_X0 = 244;
    const SEC_X1 = 259;
    const SEC_Y = 181;

    // Miss Minutes 84x92 opaque animation regions.
    const MM_X = 284;
    const MM_Y = 143;
    const MM_FRAMES = 12;

    // Status row centres and battery cell geometry.
    const STAT_PCT_CX = 112;
    const STAT_STEPS_CX = 210;
    const STAT_DATE_CX = 298;
    const STAT_CY = 248;
    const BAT_CELL_Y = 244;
    const BAT_CELL_H = 7;

    // Mini chart area.
    const CHART_BOTTOM = 314;
    const HR_BAR_X0 = 77;
    const HR_BAR_COUNT = 10;
    const GOAL_BAR_X0 = 258;
    const GOAL_BAR_COUNT = 5;

    // Timer cadence: ~6.7 fps. Timeline loop = 72 ticks (~10.8 s), Miss
    // Minutes 12 frames (skips its blink on alternate cycles).
    const FRAME_MS = 150;

    // ---- palette --------------------------------------------------------
    const C_BG = 0x050201;
    const C_ORANGE = 0xFF7A00;
    const C_BRIGHT = 0xFF9B2E;
    const C_GLOW = 0xFFB347;
    const C_CREAM = 0xFFC47E;
    const C_HOT = 0xFFE8B0;
    const C_DIM = 0x7A2C00;
    const C_DEEP = 0x4A1A04;
    const C_STAT = 0xFFC47E;
    const C_GREEN = 0x52FF4A;
    const C_GREEN_HI = 0xA4FF8A;
    const C_BAR = 0xFF8A1F;
    const C_BAR_HI = 0xFFD38A;
    const C_BAR_DIM = 0x6E2806;
    const C_AOD = 0xBE550C;
    const C_AMBER = 0xFF9B2E;
    const C_WHITE = 0xFFF8E8;
    const C_FIRE = 0xFF8A1F;
    const C_FIRE_HI = 0xFFC460;
    const C_FIRE_LO = 0xFF8C28;
    const C_TL_CORE = 0xF0E1BB;
    const C_TL_HOT = 0xFFF4D8;
    const C_TL_GLOW = 0x5C3812;
    const C_TL_DEEP = 0x301A08;
    const C_TL_WARM = 0xFFC46E;

    const HR_FALLBACK = [6, 5, 4, 5, 3, 4, 6, 9, 11, 8] as Array<Number>;
    const GOAL_PROFILE = [4, 6, 8, 10, 11] as Array<Number>;
    const DAY_NAMES = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"] as Array<String>;
    const MONTH_NAMES = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN",
                         "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"] as Array<String>;
    const BAT_CELL_X = [60, 66, 73] as Array<Number>;
    const BAT_CELL_W = [5, 5, 4] as Array<Number>;

    // ---- resources ------------------------------------------------------
    private var _bg as WatchUi.BitmapResource or Null;
    private var _clkDigits as Array<WatchUi.BitmapResource> = [];
    private var _clkColon as WatchUi.BitmapResource or Null;
    private var _secDigits as Array<WatchUi.BitmapResource> = [];
    private var _mmFrames as Array<WatchUi.BitmapResource> = [];
    private var _fontStat as WatchUi.FontResource or Null;
    private var _fontAod as WatchUi.FontResource or Null;

    // ---- live state -----------------------------------------------------
    private var _battery as Float = 0.0;
    private var _charging as Boolean = false;
    private var _steps as Number = 0;
    private var _stepGoal as Number = 10000;
    private var _hrBars as Array<Number> = HR_FALLBACK;
    private var _dateText as String = "";

    // ---- animation / lifecycle -----------------------------------------
    private var _animTimer as Timer.Timer? = null;
    private var _animFrame as Number = 0;
    private var _animTick as Boolean = false;
    private var _sleeping as Boolean = false;

    // Sacred Timeline per-frame scratch state (preallocated, no GC churn).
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
        for (var j = 0; j < 16; j++) {
            _tlPx.add(0.0);
            _tlPy.add(0.0);
        }
    }

    // ---------------------------------------------------------------------
    //  Resource loading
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
            _fontStat = WatchUi.loadResource(Rez.Fonts.TvaStat) as WatchUi.FontResource;
            _fontAod = WatchUi.loadResource(Rez.Fonts.TvaAod) as WatchUi.FontResource;
        } catch (e) {
            // A missing optional font leaves the built-in fallback path usable.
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
        // Miss Minutes runs 12 frames per 1.8 s; the timeline loop is 72 ticks.
        // Blink only on every other Miss Minutes cycle (~5.4 s).
        var mmFrame = ((_animFrame / 6).toNumber()) % MM_FRAMES;
        if (((_animFrame / 36).toNumber() % 2) == 1) {
            if (mmFrame == 8) { mmFrame = 10; }
            else if (mmFrame == 9) { mmFrame = 11; }
        }

        dc.setAntiAlias(true);
        drawBackground(dc);
        drawTimeline(dc, _animFrame);
        drawClock(dc);
        drawMissMinutes(dc, mmFrame);
        drawStatusRow(dc);
        drawCharts(dc);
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
            // Keep the previous battery sample.
        }

        try {
            var mon = ActivityMonitor.getInfo();
            if (mon != null) {
                var s = mon.steps;
                if (s != null) {
                    _steps = s;
                }
                var g = mon.stepGoal;
                if (g != null && g > 0) {
                    _stepGoal = g;
                }
            }
        } catch (e) {
            // ActivityMonitor not ready yet.
        }

        _hrBars = collectHrBars();
        _dateText = makeDateText();
    }

    //! Turn the most recent heart-rate samples into 10 chart bar heights.
    private function collectHrBars() as Array<Number> {
        var vals = [] as Array<Number>;
        try {
            var it = ActivityMonitor.getHeartRateHistory(24, false);
            if (it != null) {
                var sample = it.next();
                while (sample != null) {
                    var v = sample.heartRate;
                    if (v != null && v > 35 && v < 230) {
                        vals.add(v);
                    }
                    sample = it.next();
                }
            }
        } catch (e) {
            // No SensorHistory permission or no optical HR samples yet.
        }

        var n = vals.size();
        if (n < 3) {
            return HR_FALLBACK;
        }

        var start = 0;
        if (n > 10) {
            start = n - 10;
        }
        var count = n - start;
        var mn = 999;
        var mx = 0;
        for (var j = 0; j < count; j++) {
            var v = vals[start + j];
            if (v < mn) { mn = v; }
            if (v > mx) { mx = v; }
        }
        var span = mx - mn;
        if (span < 8) { span = 8; }

        var bars = [] as Array<Number>;
        for (var i = 0; i < HR_BAR_COUNT; i++) {
            var off = ((i * count) / HR_BAR_COUNT).toNumber();
            var sampleV = vals[start + off];
            var h = 3 + (((sampleV - mn).toFloat() * 8.0) / span.toFloat()).toNumber();
            if (h < 3) { h = 3; }
            if (h > 11) { h = 11; }
            bars.add(h);
        }
        return bars;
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
        if (len <= 3) {
            return s;
        }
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
    //  Backdrop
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

    // ---------------------------------------------------------------------
    //  Sacred Timeline (native, animated)
    //
    //  Tempad screen reference: ONE cream-white undulating trunk with long,
    //  shallow, tapering branches and occasional Y-forks - no orange bodies,
    //  no tip beads and no centre flare.  Branches sprout from left to right,
    //  warm slightly during the ~10.8 s burst, then prune back and regrow.
    //  Two bright streaks travel along the trunk.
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
            var sf = (x - x1) / (x2 - x1);
            var p0 = TL_CTRL_Y[(i > 0) ? (i - 1) : 0];
            var p1 = TL_CTRL_Y[i];
            var p2 = TL_CTRL_Y[i + 1];
            var p3 = TL_CTRL_Y[(i < n - 1) ? (i + 2) : n];
            var m1 = (p2 - p0) / 2.0;
            var m2 = (p3 - p1) / 2.0;
            var s2 = sf * sf;
            var s3 = s2 * sf;
            y = ((2.0 * s3) - (3.0 * s2) + 1.0) * p1
              + (s3 - (2.0 * s2) + sf) * m1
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

    //! Draw the trunk between two X coordinates in 3 px steps.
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

    //! Point on branch idx's full curve at arc length `arc` (plus sway);
    //! used to root a fork on its parent branch.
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
        var frac = arc / BR_LEN[idx];
        y += Math.sin((t * 1.2) + (BR_T0[idx] * 7.0) + (frac * 2.6)) * 0.5 * frac;
        return [x, y] as Array<Float>;
    }

    //! Resolve growth and root positions for every branch this frame.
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

    //! Integrate branch idx's curved, swaying polyline into _tlPx/_tlPy.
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
        var ph = BR_T0[idx] * 7.0;
        _tlPx[0] = x;
        _tlPy[0] = y;
        for (var j = 0; j < n; j++) {
            var am = a + (k * sTot * ((j.toFloat() + 0.5) / nf));
            x += Math.cos(am) * ds;
            y += Math.sin(am) * ds;
            var frac = (ds * (j + 1).toFloat()) / len;
            _tlPx[j + 1] = x;
            _tlPy[j + 1] = y + (Math.sin((t * 1.2) + ph + (frac * 2.6)) * 0.5 * frac);
        }
        return n + 1;
    }

    private function tlDrawPoints(dc as Graphics.Dc, startIdx as Number, count as Number,
                                  width as Number, color as Number) as Void {
        if (count <= startIdx + 1) { return; }
        dc.setPenWidth(width);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        for (var j = startIdx + 1; j < count; j++) {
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

        // ---- cream-white trunk with soft warm halo ----
        drawTrunkSpan(dc, t, 101, 320, 5, C_TL_DEEP);
        drawTrunkSpan(dc, t, 101, 320, 3, C_TL_GLOW);
        drawTrunkSpan(dc, t, 101, 320, 1, C_TL_CORE);

        // ---- pass 1: soft glow under every branch ----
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
            tlDrawPoints(dc, 0, count, gw, gc);
        }

        // ---- pass 2: thin cream tapered fibres (Tempad palette) ----
        var body = C_TL_CORE;
        if (burst > 0.15) {
            var flash = C_TL_WARM;
            if (flick > 0.5) { flash = C_TL_HOT; }
            body = lerpColor(C_TL_CORE, flash, burst * 0.7);
        }
        for (i = 0; i < BR_COUNT; i++) {
            if ((!_tlActive[i]) || (_tlGrow[i] <= 0.004)) { continue; }
            var thick2 = BR_THICK[i];
            n = 14;
            if (thick2 == 1) { n = 10; }
            count = tlBuildCurve(i, t, n);
            if (count < 2) { continue; }
            // Root is slightly thicker; tip tapers to a single cream pixel.
            if ((thick2 == 2) || (burst > 0.5)) {
                var rootCount = 2 + ((n.toFloat() * 0.42).toNumber());
                tlDrawPoints(dc, 0, rootCount, 2, body);
            }
            tlDrawPoints(dc, 0, count, 1, body);
        }

        // ---- two bright streaks travelling along the trunk (no beads) ----
        for (var k = 0; k < 2; k++) {
            var p = (u * (1.0 + (0.6 * burst))) + 0.08 + (k.toFloat() * 0.5);
            while (p >= 1.0) { p -= 1.0; }
            var head = 101.0 + (p * 219.0);
            var xa = head - 16.0;
            if (xa < 101.0) { xa = 101.0; }
            drawTrunkSpan(dc, t, xa.toNumber(), head.toNumber(), 1, C_TL_HOT);
        }
    }

    // ---------------------------------------------------------------------
    //  Clock sprites (Franklin Gothic Demi Cond)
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
            dc.drawBitmap(CLK_X0, CLK_Y, _clkDigits[h10]);
        }
        dc.drawBitmap(CLK_X1, CLK_Y, _clkDigits[h1]);

        var colon = _clkColon;
        if (colon != null) {
            dc.drawBitmap(CLK_COLON_X, CLK_Y, colon as WatchUi.BitmapResource);
        }

        var m10 = (t.min / 10).toNumber();
        var m1 = (t.min % 10).toNumber();
        dc.drawBitmap(CLK_M0, CLK_Y, _clkDigits[m10]);
        dc.drawBitmap(CLK_M1, CLK_Y, _clkDigits[m1]);

        var s10 = (t.sec / 10).toNumber();
        var s1 = (t.sec % 10).toNumber();
        dc.drawBitmap(SEC_X0, SEC_Y, _secDigits[s10]);
        dc.drawBitmap(SEC_X1, SEC_Y, _secDigits[s1]);
    }

    // ---------------------------------------------------------------------
    //  Miss Minutes animated sprite frame
    // ---------------------------------------------------------------------
    private function drawMissMinutes(dc as Graphics.Dc, frame as Number) as Void {
        if (frame >= 0 && frame < _mmFrames.size()) {
            dc.drawBitmap(MM_X, MM_Y, _mmFrames[frame]);
        }
    }

    // ---------------------------------------------------------------------
    //  Status row: battery %, steps, date
    // ---------------------------------------------------------------------
    private function drawStatText(dc as Graphics.Dc, cx as Number, text as String) as Void {
        dc.setColor(C_STAT, Graphics.COLOR_TRANSPARENT);
        var font = _fontStat;
        if (font != null) {
            dc.drawText(cx, STAT_CY, font as WatchUi.FontResource, text,
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            dc.drawText(cx, STAT_CY, Graphics.FONT_XTINY, text,
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    private function drawBatteryCells(dc as Graphics.Dc, pct as Number) as Void {
        var bars = ((pct * 3 + 99) / 100).toNumber();
        if (bars < 0) { bars = 0; }
        if (bars > 3) { bars = 3; }
        var hiColor = C_GREEN_HI;
        if (_charging) { hiColor = 0xE0FFD0; }
        for (var i = 0; i < 3; i++) {
            if (i < bars) {
                dc.setColor(C_GREEN, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(BAT_CELL_X[i], BAT_CELL_Y, BAT_CELL_W[i], BAT_CELL_H);
                dc.setColor(hiColor, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(BAT_CELL_X[i], BAT_CELL_Y, BAT_CELL_W[i], 1);
            }
        }
    }

    private function drawStatusRow(dc as Graphics.Dc) as Void {
        var pct = _battery.toNumber();
        if (pct < 0) { pct = 0; }
        if (pct > 100) { pct = 100; }

        drawBatteryCells(dc, pct);
        drawStatText(dc, STAT_PCT_CX, pct.format("%d") + "%");
        drawStatText(dc, STAT_STEPS_CX, formatSteps(_steps));
        drawStatText(dc, STAT_DATE_CX, _dateText);
    }

    // ---------------------------------------------------------------------
    //  Bottom mini charts: HR history (left) and step goal monitoring (right)
    // ---------------------------------------------------------------------
    private function drawHrChart(dc as Graphics.Dc) as Void {
        // Subtle baseline.
        dc.setColor(C_DIM, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(76, CHART_BOTTOM, 60, 1);

        for (var i = 0; i < HR_BAR_COUNT; i++) {
            var h = 5;
            if (i < _hrBars.size()) {
                h = _hrBars[i];
            }
            if (h < 2) { h = 2; }
            if (h > 12) { h = 12; }
            var x = HR_BAR_X0 + (i * 6);
            var top = CHART_BOTTOM - h;
            // Soft amber halo then bright bar with a one-pixel cream crown.
            dc.setColor(0x5A2005, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x - 1, top - 1, 6, h + 1);
            dc.setColor(C_BAR, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x, top, 4, h);
            dc.setColor(C_BAR_HI, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x, top, 4, 1);
        }
    }

    private function drawGoalChart(dc as Graphics.Dc) as Void {
        dc.setColor(C_DIM, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(257, CHART_BOTTOM, 30, 1);

        var frac = 0.0;
        if (_stepGoal > 0) {
            frac = _steps.toFloat() / _stepGoal.toFloat();
        }
        if (frac < 0.0) { frac = 0.0; }
        if (frac > 1.0) { frac = 1.0; }
        var scaled = frac * 5.0;

        for (var i = 0; i < GOAL_BAR_COUNT; i++) {
            var fullH = GOAL_PROFILE[i];
            var x = GOAL_BAR_X0 + (i * 6);
            // Dim silhouette always shows the target profile.
            dc.setColor(C_BAR_DIM, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x, CHART_BOTTOM - fullH, 4, fullH);

            var level = scaled - i.toFloat();
            if (level > 0.0) {
                if (level > 1.0) { level = 1.0; }
                var h = (fullH.toFloat() * level).toNumber();
                if (h < 1) { h = 1; }
                if (h > fullH) { h = fullH; }
                var top = CHART_BOTTOM - h;
                dc.setColor(C_BAR, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(x, top, 4, h);
                dc.setColor(C_BAR_HI, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(x, top, 4, 1);
            }
        }
    }

    private function drawCharts(dc as Graphics.Dc) as Void {
        drawHrChart(dc);
        drawGoalChart(dc);
    }

    // ---------------------------------------------------------------------
    //  Always-on display: dim orange Franklin Gothic time on pure black
    // ---------------------------------------------------------------------
    private function drawAodClock(dc as Graphics.Dc) as Void {
        if (_fontAod == null) {
            loadAssets();
        }
        var t = System.getClockTime();
        var is24 = System.getDeviceSettings().is24Hour;
        var hi = t.hour;
        if (!is24) {
            hi = t.hour % 12;
            if (hi == 0) { hi = 12; }
        }
        var text = "";
        if (is24) {
            text = hi.format("%02d") + ":" + t.min.format("%02d");
        } else {
            text = hi.format("%d") + ":" + t.min.format("%02d");
        }

        dc.setColor(C_AOD, Graphics.COLOR_TRANSPARENT);
        var font = _fontAod;
        if (font != null) {
            dc.drawText(CX, CY, font as WatchUi.FontResource, text,
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            dc.drawText(CX, CY, Graphics.FONT_NUMBER_MEDIUM, text,
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }
}
