import Toybox.Application;
import Toybox.WatchUi;

class ChronoRunnerApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function onStart(state) {}
    function onStop(state) {}
    function getInitialView() { return [ new ChronoRunnerView() ]; }
    function getSettingsView() { return [ new ChronoSettingsView(), new ChronoSettingsDelegate() ]; }
    function onSettingsChanged() as Void { WatchUi.requestUpdate(); }
}
