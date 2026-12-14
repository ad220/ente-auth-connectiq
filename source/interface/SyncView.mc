import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Graphics;
import Toybox.Math;
import Toybox.Communications;

using Toybox.Cryptography as Crypto;
using Helper.Screen as Screen;


class SyncView extends WatchUi.View {

    private var matrix as Array<ByteArray>?;

    private var keyPair as Crypto.KeyPair;
    private var id as String;


    public function initialize() {
        View.initialize();

        // register
        self.keyPair = new Crypto.KeyPair({
            :algorithm => Crypto.KEY_PAIR_ELLIPTIC_CURVE_SECP256R1,
            :privateKey => Crypto.randomBytes(32),
        });
        var pub = keyPair.getPublicKey().getBytes();
        var pub64 = StringUtil.convertEncodedString(pub, {
            :fromRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY,
            :toRepresentation => StringUtil.REPRESENTATION_STRING_BASE64,
        });

        self.id = CryptoHelper.genIdB32(pub);

        Communications.makeWebRequest(
            SYNC_PAGE_URL + "/pair/" + id, 
            {"pub" => pub64},
            {
                :method       => Communications.HTTP_REQUEST_METHOD_POST,
                :headers      => {
                    "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON
                }
            },
            method(:onRegister)
        );
    }

    function onRegister(responseCode as Number, data as Dictionary) as Void {
        if (responseCode == 200) {
            System.println(data);
        }
        else {
            System.println("Response: " + responseCode);
        }

    }


    // Update the view
    function onUpdate(dc as Dc) as Void {
        // Call the parent onUpdate function to redraw the layout
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        View.onUpdate(dc);

        // if (!qr.isReady()) {
        //     var width = dc.getWidth();
        //     var height = dc.getHeight();

        //     dc.drawBitmap(0.4*width, 0.4*height, loadResource(Rez.Drawables.LoadingQR) as BitmapType);
            
        //     var progress = 0;
        //     if (GFMath.GEN_POLYS.size()<29) {
        //         GFMath.initNextGenPoly();
        //         progress = GFMath.GEN_POLYS.size()/29.0;
        //     } else {
        //         progress = qr.compute();
        //     }
            
        //     dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        //     dc.drawRoundedRectangle(0.25*width, 0.64*height, 0.5*width, 0.06*height, 0xFF);
        //     dc.fillRoundedRectangle(0.26*width, 0.65*height, 0.48*width*progress, 0.04*height, 0xFF);

        //     if (Array has :sort) {
        //         requestUpdate();
        //     } else {
        //         var timer = new Timer.Timer();
        //         timer.start(method(:update), 500, false);
        //     }
        //     return;
        // }

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
        dc.clear();

        var size = matrix.size();
        var yText = Helper.Screen.HEIGHT - 0.75 * Helper.Screen.HEIGHT;
        var qrSize = 2.0/5 * ( 2.0*yText + Math.sqrt(5*Screen.HEIGHT*Screen.HEIGHT - yText*yText));
        var pixelSize = (qrSize/size - 0.1).toNumber();
        var xStart = (Screen.WIDTH - (size*pixelSize))/2;
        
        var x;
        var y = 2 * Screen.HEIGHT - qrSize - yText;
        for (var i=0; i<size; i++) {
            x = xStart;
            for (var j=0; j<size; j++) {
                if (matrix[i][j] != 0) {
                    dc.fillRectangle(x, y, pixelSize, pixelSize);
                }
                x += pixelSize;
            }
            y += pixelSize;
        }
    }
}

class SyncDlgt extends WatchUi.BehaviorDelegate {

    public function initialize() {
        BehaviorDelegate.initialize();
    }
}
