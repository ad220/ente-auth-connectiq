import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Graphics;
import Toybox.Timer;

class VaultView extends WatchUi.Menu2 {

    var providers as Array<Provider>;
    var updateTimer as Timer.Timer;

    public function initialize(providers as Array<Provider>) {
        Menu2.initialize({
            :title      => "Vault",
        });

        self.providers = providers;

        var size = providers.size();
        for (var i=0; i<size; i++) {
            Menu2.addItem(new MenuItem("", "", null, null));
        }

        self.updateTimer = new Timer.Timer();
        self.updateTimer.start(method(:update), 30000, true);
        // update();
    }

    public function update() as Void {
        var size = providers.size();
        for (var i=0; i<size; i++) {
            var item = mItems[i];
            var provider = providers[i];
            item.setLabel(provider.getTOTP());
            item.setSubLabel(provider.issuer);
        }
    }
}

class VaultDlgt extends WatchUi.Menu2InputDelegate {

    public function initialize() {
        Menu2InputDelegate.initialize();
    }
}
