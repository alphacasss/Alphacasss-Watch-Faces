import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

//! TVA Sacred Timeline — a Marvel / TVA HUD watch face for Forerunner 165.
class TVAWatchApp extends Application.AppBase {

    private var _view as TVAWatchView or Null;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        _view = new TVAWatchView();
        return [_view as TVAWatchView];
    }
}
