import Toybox.Graphics;
import Toybox.WatchUi;

using Toybox.Cryptography as Crypto;

class AuthView extends WatchUi.View {
    var iter = 50;
    var time as $.Toybox.Lang.Number;

    function initialize() {
        View.initialize();

        self.time = System.getTimer(); 
    }

    // Load your resources here
    function onLayout(dc as Dc) as Void {
        setLayout(Rez.Layouts.MainLayout(dc));
    }

    // Called when this View is brought to the foreground. Restore
    // the state of this View and prepare it to be shown. This includes
    // loading resources into memory.
    function onShow() as Void {
    }

    // Update the view
    function onUpdate(dc as Dc) as Void {
        // Call the parent onUpdate function to redraw the layout
        View.onUpdate(dc);

        var time = System.getTimer();
        var pin = [78,81,39,26,91,38,60,76]b;
        var seed = Crypto.randomBytes(32);
        Cipher.pbkdf2(pin, seed, 300);
        System.println(System.getTimer() - time + " ms");

        if (iter > 0) {
            iter--;
            requestUpdate();
        } else {
            System.println(System.getTimer() - self.time + " ms");
        }
    }

    // Called when this View is removed from the screen. Save the
    // state of this View here. This includes freeing resources from
    // memory.
    function onHide() as Void {
    }

}
