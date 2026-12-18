import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Graphics;
import Toybox.Application;

using Helper.Screen as Screen;
using Helper.UI as UI;

class AuthMenu extends WatchUi.View {

    enum Intent {
        INTENT_UNLOCK,
        INTENT_SYNC,
        INTENT_CHANGEPIN,
    }

    private const labels = [
        loadResource(Rez.Strings.Unlock) as String,
        loadResource(Rez.Strings.Sync) as String,
        loadResource(Rez.Strings.ChangePIN) as String,
    ];

    var currentIntent as Intent = INTENT_UNLOCK;

    public function initialize() {
        View.initialize();
    }

    public function onLayout(dc as Dc) as Void {
        setLayout([
            new Bitmap({
                :rezId  => Rez.Drawables.AppIcon,
                :locX   => 0.20 * Screen.WIDTH,
                :locY   => 0.22 * Screen.HEIGHT,
            }),
            new Text({
                :text   => Rez.Strings.AppName,
                :locX   => 0.460 * Screen.WIDTH,
                :locY   => 0.315 * Screen.HEIGHT,
                :font   => UI.THEME_FONT_LARGE,
                :justification => Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER,
            }),
            new Bitmap({
                :rezId  => Rez.Drawables.Up,
                :locX   => 0.48 * Screen.WIDTH,
                :locY   => 0.51 * Screen.HEIGHT,
            }),
            new Bitmap({
                :rezId  => Rez.Drawables.Down,
                :locX   => 0.48 * Screen.WIDTH,
                :locY   => 0.84 * Screen.HEIGHT,
            }),
        ]);
    }

    public function onUpdate(dc as Dc) as Void {
        UI.enableAA(dc);
        View.onUpdate(dc);

        dc.setColor(UI.THEME_COLOR_PRIM, UI.THEME_COLOR_BG);
        dc.fillRoundedRectangle(0.15 * Screen.WIDTH, 0.595 * Screen.HEIGHT, \
            0.7 * Screen.WIDTH, 0.19 * Screen.HEIGHT, 0.1 * Screen.HEIGHT);

        dc.setColor(UI.THEME_COLOR_TXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0.5 * Screen.WIDTH, 0.685 * Screen.HEIGHT, \
            UI.THEME_FONT_MEDIUM, labels[currentIntent], UI.JTEXT_MID);
    }
}

class AuthMenuDlgt extends WatchUi.BehaviorDelegate {

    private var store as ByteArray?;
    private var menu as AuthMenu;

    public function initialize(menu as AuthMenu) {
        BehaviorDelegate.initialize();
        self.menu = menu;
    }

    public function onNextPage() as Boolean {
        menu.currentIntent = ((menu.currentIntent + 1) % 3) as AuthMenu.Intent;
        requestUpdate();
        return true;
    }

    public function onPreviousPage() as Boolean {
        menu.currentIntent = ((menu.currentIntent + 2) % 3) as AuthMenu.Intent;
        requestUpdate();
        return true;
    }

    public function onSelect() as Boolean {
        if      (menu.currentIntent == AuthMenu.INTENT_UNLOCK)      { unlock(); }
        else if (menu.currentIntent == AuthMenu.INTENT_SYNC)        { sync(); }
        // else if (menu.currentIntent == AuthMenu.INTENT_CHANGEPIN)   { changePin(); }
        return true;
    }

    public function unlock() as Void {
        store = Application.Storage.getValue("store") as ByteArray?;
        if (store == null or store.size() < 72) {
            var notif = new UI.NotifView(Rez.Strings.FirstSync, UI.NOTIF_ERROR);
            pushView(notif, new UI.NotifDlgt(), SLIDE_DOWN);
            return;
        }

        var view = new UI.NumKeyboard(Rez.Strings.EnterPin);
        pushView(view, new UI.NumKeyboardDlgt(view, method(:onPinEntered)), SLIDE_LEFT);
    }

    public function onPinEntered(pin as String) as Void {
        if (pin.length() == 0) { return; }

        var vault = new Vault(store as ByteArray, pin);
        store = null;
        switchToView(
            new UI.LoadingView(Rez.Strings.AppName, Rez.Drawables.LoadIcon, vault, method(:onPinProcessed)),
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

    // public function changePin() as Void {

    // }
}
