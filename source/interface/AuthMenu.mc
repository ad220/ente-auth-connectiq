import Toybox.Lang;
import Toybox.WatchUi;

class AuthMenu extends WatchUi.Menu2 {

    public function initialize() {
        Menu2.initialize({
            :title      => Rez.Strings.AppName,
            :footer     => "v0.0.1",
        });

        addItem(new MenuItem(Rez.Strings.OpenVault, null, :open, null));
        addItem(new MenuItem(Rez.Strings.SyncVault, null, :sync, null));
    }
}

class AuthMenuDlgt extends WatchUi.Menu2InputDelegate {

    public function initialize() {
        Menu2InputDelegate.initialize();
    }

    public function onSelect(item as MenuItem) as Void {
        method(item.getId() as Symbol).invoke();
    }

    public function open() as Void {
        pushView(new PinView(), new PinDlgt(), SLIDE_LEFT);
    }

    public function sync() as Void {
        pushView(new SyncView(), new SyncDlgt(), SLIDE_LEFT);
    }
}
