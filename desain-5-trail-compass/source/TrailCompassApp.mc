import Toybox.Application;
import Toybox.WatchUi;

class TrailCompassApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state) {
    }

    function onStop(state) {
    }

    function getInitialView() {
        return [ new TrailCompassView() ];
    }

    function getSettingsView() {
        return [ new TrailSettingsView(), new TrailSettingsDelegate() ];
    }

    function onSettingsChanged() as Void {
        WatchUi.requestUpdate();
    }
}
