import Toybox.Lang;
import Toybox.WatchUi;

class AuthMenu extends WatchUi.Menu2 {

    public function initialize() {
        Menu2.initialize(null);
    }
}

class AuthMenuDlgt extends WatchUi.Menu2InputDelegate {

    public function initialize() {
        Menu2InputDelegate.initialize();
    }
}
