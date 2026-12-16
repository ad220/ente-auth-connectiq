import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

const SYNC_PAGE_URL = "https://auth.ad220.fr";


class AuthApp extends Application.AppBase {

    (:api5)     const TIMER_PERIOD = 1000;
    (:not_api5) const TIMER_PERIOD = 250;
    var timer as Helper.TimerPool.Controller;

    function initialize() {
        AppBase.initialize();

        self.timer = new Helper.TimerPool.Controller(TIMER_PERIOD);
    }

    // onStart() is called on application start up
    function onStart(state as Dictionary?) as Void {
    }

    // onStop() is called when your application is exiting
    function onStop(state as Dictionary?) as Void {
        timer.stopAll();
        timer = nullObject() as Helper.TimerPool.Controller;
    }

    (:inline :typecheck(false))
    function nullObject() as Object? { return null; }

    // Return the initial view of your application here
    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [ new AuthMenu(), new AuthMenuDlgt() ];
    }

}

function getApp() as AuthApp {
    return Application.getApp() as AuthApp;
}
