import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Application;

using Helper.UI as UI;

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

    private var store as ByteArray?;

    public function initialize() {
        Menu2InputDelegate.initialize();
    }

    public function onSelect(item as MenuItem) as Void {
        method(item.getId() as Symbol).invoke();
    }

    public function open() as Void {
        store = Application.Storage.getValue("store") as ByteArray?;
        if (store == null or store.size() < 72) { return; }

        var view = new UI.NumKeyboard(Rez.Strings.EnterPin);
        pushView(view, new UI.NumKeyboardDlgt(view, method(:onPinEntered)), SLIDE_LEFT);
    }

    public function onPinEntered(pin as String) as Void {
        var vault = new Vault(store as ByteArray, pin);
        store = null;
        switchToView(
            new UI.LoadingView(null, null, vault, method(:onPinProcessed)),
            new UI.LoadingDlgt(), SLIDE_LEFT
        );
    }

    public function onPinProcessed(vault as Vault) as Void {
        try { vault = vault.unlock(); }
        catch (ex) {
            var notif = new UI.NotifView(Rez.Strings.ErrorPin, UI.NOTIF_ERROR);
            switchToView(notif, new UI.NotifDlgt(), SLIDE_DOWN);
            return;
        }
        var providers = Vault.processVault(vault);

        switchToView(
            new VaultView(providers), new VaultDlgt(), SLIDE_LEFT
        );
    }

    public function sync() as Void {
        pushView(new SyncView(), new SyncDlgt(), SLIDE_LEFT);
    }
}
