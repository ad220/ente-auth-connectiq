import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Graphics;

using Helper.Screen as Screen;

class NumKeyboard extends WatchUi.View {
    private var title as String or ResourceId;

    public function initialize(title as String or ResourceId) {
        View.initialize();

        self.title = title;
    }

    public function onLayout(dc as $.Toybox.Graphics.Dc) as Void {       
        mLayout = [
            new Text({
                :text           => title,
                :locX           => 0.50 * Screen.WIDTH,
                :locY           => 0.045 * Screen.HEIGHT,
                :font           => Graphics.FONT_XTINY,
                :justification  => Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER,
            }),
            new Text({
                :identifier     => :numLabel,
                :locX           => 0.500 * Screen.WIDTH,
                :locY           => 0.125 * Screen.HEIGHT,
                :font           => Graphics.FONT_XTINY,
                :justification  => Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER,
            }),
            new NumKey(0),
            new NumKey(-1),
        ];
        for (var i=9; i>0; i--) { mLayout.add(new NumKey(i)); }
        setKeyToSelectableInteraction(true);
    }

    public function onUpdate(dc as Dc) as Void {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        View.onUpdate(dc);
    }
}

class NumKeyboardDlgt extends WatchUi.BehaviorDelegate {
    private var view        as NumKeyboard;
    private var callback    as Method(n as String) as Void;
    private var num         as String = "";
    
    public function initialize(
        view as NumKeyboard,
        callback as Method(n as String) as Void
    ) {
        BehaviorDelegate.initialize();

        self.view       = view;
        self.callback   = callback;
    }

    public function onSelectable(selectableEvent as SelectableEvent) as Boolean {
        var button = selectableEvent.getInstance();
        if (!(button instanceof NumKey)) { return false; }

        var state = button.getState();
        if (state == :stateSelected) {

            var val = button.getValue();
            if (val != 'v') { num += val; }
            else {
                var len = num.length();
                if (len > 0) { num = num.substring(0, len - 1) as String; }
            }
            button.setState(selectableEvent.getPreviousState());
            (view.findDrawableById(:numLabel) as Text).setText(num);
        }
        return true;
    }

    public function onMenu() as Boolean {
        callback.invoke(num);
        return true;
    }
}

class NumKey extends WatchUi.Selectable {
    private var value as Char;

    public function initialize(value as Number) {
        var locX = value > 0
            ? 0.1 + 0.266667 * ((value - 1) % 3)
            : 0.233333 - 0.266667 * value;

        Selectable.initialize({
            :locX       => locX * Screen.WIDTH,
            :locY       => (0.78 - 0.2 * ((value + 2) / 3) ) * Screen.HEIGHT,
            :width      => 0.266667 * Screen.WIDTH,
            :height     => 0.200000 * Screen.HEIGHT,
        });

        self.value = value >= 0 ? value + '0' : '<';
    }

    public function draw(dc as Dc) as Void {
        Selectable.draw(dc);

        var highlighted = getState() == :stateHighlighted;
        if (highlighted) {
            var off = 0.025*width;
            dc.fillRoundedRectangle(locX + off, locY + off,
                width - 2*off, height - 2*off, 0.035 * Screen.HEIGHT);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
        }

        dc.drawText(0.5*width+locX, 0.5*height+locY, Graphics.FONT_SMALL, value,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        if (highlighted) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        }
    }

    public function getValue() as Char {
        return value;
    }
}
