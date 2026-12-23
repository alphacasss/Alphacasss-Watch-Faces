import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Lang;

/* Tampilan glance (kartu di glance loop): ikon kompas digambar dengan
   primitif vektor supaya hemat memori glance (tanpa bitmap tambahan),
   plus label singkat. */
(:glance)
class LiveCompassGlanceView extends WatchUi.GlanceView {
    function initialize() {
        GlanceView.initialize();
    }

    private function _drawCompass(dc as Graphics.Dc, cx as Number, cy as Number, r as Number) as Void {
        var lime = 0x9DFF7A;
        var teal = 0x2FA88C;
        var dark = 0x0C1611;
        var stroke = (r / 4).toNumber();
        if (stroke < 2) { stroke = 2; }

        // ring luar (tebal)
        dc.setColor(lime, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(stroke);
        dc.drawCircle(cx, cy, r);
        dc.setPenWidth(1);

        // jarum: utara lime, selatan teal
        var hw = (r * 0.36).toNumber();
        var inner = (r - stroke - 1).toNumber();
        if (inner < 4) { inner = 4; }
        dc.setColor(teal, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[cx, cy + inner], [cx + hw, cy], [cx, cy], [cx - hw, cy]]);
        dc.setColor(lime, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[cx, cy - inner], [cx + hw, cy], [cx, cy], [cx - hw, cy]]);

        // hub tengah
        var hub = (r / 4).toNumber();
        if (hub < 2) { hub = 2; }
        dc.setColor(dark, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, hub);
        var dot = (hub / 2).toNumber();
        if (dot < 1) { dot = 1; }
        dc.setColor(lime, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, dot);
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var lime = 0x9DFF7A;
        var bg = 0x0F1A14;

        dc.setColor(bg, bg);
        dc.clear();

        if (h < 110) {
            // area pendek: ikon di kiri, label di kanan
            var r = (h * 0.28).toNumber();
            if (r < 10) { r = 10; }
            if (r > 26) { r = 26; }
            var cx = r + 16;
            var cy = h / 2;
            _drawCompass(dc, cx, cy, r);
            dc.setColor(lime, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx + r + 14, cy, Graphics.FONT_XTINY, "TRAIL COMPASS LIVE",
                        Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            // area normal: ikon di atas, label di bawah
            var r = (h * 0.19).toNumber();
            if (r < 14) { r = 14; }
            if (r > 30) { r = 30; }
            var cy = (h * 0.40).toNumber();
            _drawCompass(dc, w / 2, cy, r);
            dc.setColor(lime, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, (h * 0.78).toNumber(), Graphics.FONT_XTINY, "TRAIL COMPASS LIVE",
                        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }
}
