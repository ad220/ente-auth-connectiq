import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Graphics;
import Toybox.Timer;


using Helper.Screen as Screen;
using Helper.UI as UI;

class VaultView extends WatchUi.CustomMenu {

    (:initialized) var updateTimer as Helper.TimerPool.Callback;

    public function initialize(providers as Array<ProviderItem>) {
        CustomMenu.initialize(
            Screen.HEIGHT * 3 / 10,
            UI.THEME_COLOR_BG,
            {:title => new VaultViewTitle()}
        );

        mItems = providers as Array<MenuItem>;
    }

    public function onShow() as Void {
        update();
        updateTimer = getApp().timer.start(method(:update), 30000, true);
    }

    public function update() as Void {
        var size = mItems.size();
        for (var i=0; i<size; i++) {
            (mItems[i] as ProviderItem).updateTOTP();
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

class VaultViewTitle extends WatchUi.Drawable {

    const icon = loadResource(Rez.Drawables.LoadIcon) as BitmapResource;

    function initialize() {
        Drawable.initialize({});
        identifier = loadResource(Rez.Strings.AppName);
    }

    function draw(dc as Dc) as Void {
        var halfW = dc.getWidth() / 2, halfH = dc.getHeight() / 2;

        dc.setColor(UI.THEME_COLOR_TXT, UI.THEME_COLOR_BG);
        dc.drawBitmap(halfW - 0.2 * Screen.WIDTH, halfH - 0.05 * Screen.HEIGHT, icon);
        dc.drawText(halfW - 0.0 * Screen.WIDTH, halfH + 0.02 * Screen.HEIGHT,
            UI.THEME_FONT_MEDIUM, identifier, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
