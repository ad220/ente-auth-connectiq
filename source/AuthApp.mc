import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

const SYNC_PAGE_URL = "https://auth.ad220.fr";


class AuthApp extends Application.AppBase { 

    function initialize() {
        AppBase.initialize();
    }

    // onStart() is called on application start up
    function onStart(state as Dictionary?) as Void {
    }

    // onStop() is called when your application is exiting
    function onStop(state as Dictionary?) as Void {
    }

    // Return the initial view of your application here
    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [ new AuthMenu(), new AuthMenuDlgt() ];
    }

}

function getApp() as AuthApp {
    return Application.getApp() as AuthApp;
}