import Toybox.Application;
import Toybox.WatchUi;

class MinimalLightApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function onStart(state) {}
    function onStop(state) {}
    function getInitialView() { return [ new MinimalLightView() ]; }
    function getSettingsView() { return [ new MinimalSettingsView(), new MinimalSettingsDelegate() ]; }
    function onSettingsChanged() as Void { WatchUi.requestUpdate(); }
}
