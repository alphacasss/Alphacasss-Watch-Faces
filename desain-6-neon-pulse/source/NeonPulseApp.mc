import Toybox.Application;
import Toybox.WatchUi;

class NeonPulseApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function onStart(state) {}
    function onStop(state) {}
    function getInitialView() { return [ new NeonPulseView() ]; }
    function getSettingsView() { return [ new HudSettingsView(), new HudSettingsDelegate() ]; }
    function onSettingsChanged() as Void { WatchUi.requestUpdate(); }
}
