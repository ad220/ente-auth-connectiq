import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Graphics;
import Toybox.Timer;

class VaultView extends WatchUi.Menu2 {

    var providers as Array<Provider>;
    (:initialized) var updateTimer as Helper.TimerPool.Callback;

    public function initialize(providers as Array<Provider>) {
        Menu2.initialize({
            :title      => "Vault",
        });

        self.providers = providers;

        var size = providers.size();
        for (var i=0; i<size; i++) {
            Menu2.addItem(new MenuItem("", "", null, null));
        }
    }

    public function onShow() as Void {
        update();
        updateTimer = getApp().timer.start(method(:update), 30000, true);
    }

    public function update() as Void {
        var size = providers.size();
        for (var i=0; i<size; i++) {
            var item = mItems[i];
            var provider = providers[i];
            item.setLabel(provider.getTOTP());
            item.setSubLabel(provider.issuer);
        }
        requestUpdate();
    }

    public function onHide() as Void {
        updateTimer.stop();
    }
}

class VaultDlgt extends WatchUi.Menu2InputDelegate {

    public function initialize() {
        Menu2InputDelegate.initialize();
    }

    public function onBack() {
        popView(SLIDE_RIGHT);
    }
}
