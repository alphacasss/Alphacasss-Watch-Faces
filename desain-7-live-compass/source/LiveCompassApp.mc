import Toybox.Application;
import Toybox.WatchUi;

class LiveCompassApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    /* Kartu glance untuk glance loop (wajib di API 4.0+). */
    (:glance)
    function getGlanceView() {
        return [ new LiveCompassGlanceView() ];
    }

    function getInitialView() {
        return [ new LiveCompassView() ];
    }
}
