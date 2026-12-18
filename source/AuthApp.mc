import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Graphics;

const SYNC_PAGE_URL = "https://auth.ad220.fr";

module Helper {
    module UI {
        const THEME_COLOR_BG        = Graphics.COLOR_BLACK;
        const THEME_COLOR_TXT       = Graphics.COLOR_WHITE;
        const THEME_COLOR_PRIM      = 0xAA55FF;
        const THEME_COLOR_SECOND    = Graphics.COLOR_BLUE;
        const THEME_COLOR_ERROR     = Graphics.COLOR_RED;

        const THEME_FONT_SMALL      = WatchUi.loadResource(Rez.Fonts.Small) as FontResource;
        const THEME_FONT_MEDIUM     = WatchUi.loadResource(Rez.Fonts.Medium) as FontResource;
        const THEME_FONT_LARGE      = WatchUi.loadResource(Rez.Fonts.Large) as FontResource;
        const THEME_FONT_NUM        = WatchUi.loadResource(Rez.Fonts.Num) as FontResource;
    }
}


class AuthApp extends Application.AppBase {

    (:sys6)     const TIMER_PERIOD = 1000;
    (:not_sys6) const TIMER_PERIOD = 250;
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
        var menu = new AuthMenu();
        return [ menu, new AuthMenuDlgt(menu) ];
    }

}

function getApp() as AuthApp {
    return Application.getApp() as AuthApp;
}
