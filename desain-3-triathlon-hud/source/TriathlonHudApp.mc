import Toybox.Application;
import Toybox.WatchUi;

class TriathlonHudApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function onStart(state) {}
    function onStop(state) {}
    function getInitialView() { return [ new TriathlonHudView() ]; }
    function getSettingsView() { return [ new HudSettingsView(), new HudSettingsDelegate() ]; }
    function onSettingsChanged() as Void { WatchUi.requestUpdate(); }
}
