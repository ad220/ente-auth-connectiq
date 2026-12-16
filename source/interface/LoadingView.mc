import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Graphics;

using Helper.Screen as Screen;

typedef LoadingProcess as interface {
    function update() as Float;
};

class LoadingView extends WatchUi.View {
    private var icon        as ResourceId?;
    private var process     as LoadingProcess;
    private var title       as String or ResourceId or Null;
    private var callback    as Method(process as LoadingProcess) as Void;

    public function initialize(
        title   as String or ResourceId or Null,
        icon    as ResourceId?,
        process as LoadingProcess,
        callback as Method(process as LoadingProcess) as Void
    ) {
        View.initialize();

        self.title      = title;
        self.icon       = icon;
        self.process    = process;
        self.callback   = callback;
    }

    public function onLayout(dc as Dc) as Void {
        var mLayout = [];

        if (icon != null) {
            mLayout.add(new Bitmap({
                :rezId  => icon,
                :locX   => 0.4 * Screen.WIDTH,
                :locY   => 0.3 * Screen.HEIGHT,
            }));
        }
        if (title != null) {
            mLayout.add(new Text({
                :text   => title,
                :locX   => 0.5 * Screen.WIDTH,
                :locY   => 0.6 * Screen.HEIGHT,
                :font   => Graphics.FONT_SMALL,
                :justification => Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER,
            }));
        }
    }

    public function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        View.onUpdate(dc);

        var progress = process.update();

        dc.drawRoundedRectangle(0.25 * Screen.WIDTH, 0.64 * Screen.HEIGHT,
            0.5 * Screen.WIDTH, 0.06 * Screen.HEIGHT, 0xFF);
        dc.fillRoundedRectangle(0.26 * Screen.WIDTH, 0.65 * Screen.HEIGHT,
            0.48 * Screen.WIDTH * progress, 0.04 * Screen.HEIGHT, 0xFF);

        if (progress >= 1.0) {
            callback.invoke(process);
            return;
        }

        loop();
    }

    (:inline :api5)
    function loop() as Void {
        requestUpdate();
    }

    (:inline :not_api5)
    function loop() as Void {
        var timer = new Timer.Timer();
        timer.start(new Method(WatchUi, :requestUpdate), 500, false);
    }

    function getProcess() as LoadingProcess {
        return process;
    }
}

class LoadingDlgt extends WatchUi.BehaviorDelegate {

    public function initialize() {
        BehaviorDelegate.initialize();
    }

    public function onBack() as Boolean {
        return true;
    }
}
