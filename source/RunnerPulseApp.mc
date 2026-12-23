import Toybox.Application;
import Toybox.WatchUi;

class RunnerPulseApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function onStart(state) {}
    function onStop(state) {}
    function getInitialView() { return [ new RunnerPulseView() ]; }
}
