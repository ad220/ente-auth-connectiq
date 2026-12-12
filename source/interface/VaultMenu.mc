import Toybox.Lang;
import Toybox.WatchUi;

class VaultMenu extends WatchUi.Menu2 {

    public function initialize() {
        Menu2.initialize(null);
    }
}

class VaultMenuDlgt extends WatchUi.Menu2InputDelegate {

    public function initialize() {
        Menu2InputDelegate.initialize();
    }
}
