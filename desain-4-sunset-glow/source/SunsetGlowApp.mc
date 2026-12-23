import Toybox.Application;
import Toybox.WatchUi;

class SunsetGlowApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function onStart(state) {}
    function onStop(state) {}
    function getInitialView() { return [ new SunsetGlowView() ]; }
    function getSettingsView() { return [ new SunsetSettingsView(), new SunsetSettingsDelegate() ]; }
    function onSettingsChanged() as Void { WatchUi.requestUpdate(); }
}
