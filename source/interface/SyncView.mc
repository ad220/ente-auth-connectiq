import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Graphics;
import Toybox.Math;
import Toybox.Communications;
import Toybox.Timer;

using Toybox.Cryptography as Crypto;
using Helper.Screen as Screen;
using Helper.UI as UI;


class SyncView extends WatchUi.View {

    private var matrix as Array<String>?;
    private var vault as ByteArray?;
    private var pin as String?;

    private var keyPair as Crypto.KeyPair;
    private var fetchTimer as Timer.Timer;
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

        var request = SYNC_PAGE_URL + "/#" + id;
        System.println(request);
        Communications.makeWebRequest(
            request, 
            {"pub" => pub64},
            {
                :method       => Communications.HTTP_REQUEST_METHOD_POST,
                :headers      => {
                    "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON
                }
            },
            method(:onRegister)
        );

        self.fetchTimer = new Timer.Timer();
        self.fetchTimer.start(method(:fetch), 1000, true);
    }

    function fetch() as Void {
        Communications.makeWebRequest(
            SYNC_PAGE_URL + "/api/sync/" + id, 
            null,
            {
                :method       => Communications.HTTP_REQUEST_METHOD_GET,
            },
            method(:onFetch)
        );
    }

    function onRegister(responseCode as Number, data as Dictionary) as Void {
        if (responseCode == 200) {
            System.println(data);

            self.matrix = data["matrix"] as Array<String>?;
            requestUpdate();
        }
        else {
            System.println("Response: " + responseCode);
        }
    }

    function onFetch(responseCode as Number, data as Dictionary) as Void {
        if (responseCode != 200) {
            System.println("Response: " + responseCode);
            return;
        }

        fetchTimer.stop();
        System.println(data);

        var ct = data["ct"] as String?;
        if (ct == null) { throw new Exception(); }
        ct = CryptoHelper.decodeBase64(ct);

        var iv = data["iv"] as String?;
        if (iv == null) { throw new Exception(); }
        iv = CryptoHelper.decodeBase64(iv);

        var mac = data["mac"] as String?;
        if (mac == null) { throw new Exception(); }
        mac = CryptoHelper.decodeBase64(mac);

        var pub = data["pubKey"] as String?;
        if (pub == null) { throw new Exception(); }
        pub = CryptoHelper.decodeBase64(pub);

        System.println("iv:     " + [iv, iv.size()]);
        System.println("mac:    " + [mac, mac.size()]);
        System.println("pub:    " + [pub, pub.size()]);

        // issue in the ciq sdk ? only accepts HASH_* constants
        // instead of documented KEY_PAIR_ELLIPTIC_CURVE_*
        var pubKey = Crypto.createPublicKey(Crypto.HASH_SHA256, pub);
        var keyAgt = new Crypto.KeyAgreement({
            :protocol => Crypto.KEY_AGREEMENT_ECDH,
            :privateKey => keyPair.getPrivateKey(),
        });
        keyAgt.addKey(pubKey);

        var secret = keyAgt.generateSecret();
        var keys = CryptoHelper.hkdfSha256(secret, iv, []b, 64);
        var macPayload = []b;
        macPayload.addAll(keyPair.getPublicKey().getBytes() as ByteArray);
        macPayload.addAll(pub);
        macPayload.addAll(iv);
        macPayload.addAll(ct);
        
        if (!mac.equals(CryptoHelper.hmacSha256(keys.slice(32, 64), macPayload)))
            { System.println("bad mac"); }

        var cipher = CryptoHelper.aes256(keys.slice(0, 32), iv);
        self.vault = cipher.decrypt(ct);

        System.println(self.vault);

        var view = new UI.NumKeyboard(Rez.Strings.EnterPin);
        pushView(view, new UI.NumKeyboardDlgt(view, method(:onPinOnce)), SLIDE_LEFT);
    }

    function onPinOnce(pin as String) as Void {
        self.pin = pin;
        
        var view = new UI.NumKeyboard(Rez.Strings.ConfirmPin);
        pushView(view, new UI.NumKeyboardDlgt(view, method(:onPinTwice)), SLIDE_LEFT);
    }

    function onPinTwice(pin as String) as Void {
        if (self.pin != pin) { popView(SLIDE_RIGHT); }
        var vault = new Vault([]b, pin);
        switchToView(new UI.LoadingView(null, null, vault, method(:onPinProcessed)), new UI.LoadingDlgt(), SLIDE_LEFT);
    }

    function onPinProcessed(vault as Vault) as Void {
        vault.sync(self.vault as ByteArray);
        popView(SLIDE_IMMEDIATE);
        popView(SLIDE_RIGHT);
    }


    // Update the view
    function onUpdate(dc as Dc) as Void {
        // Call the parent onUpdate function to redraw the layout
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        View.onUpdate(dc);

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
        dc.clear();

        if (matrix == null) { return; }

        var size = matrix.size();
        var yText = 0.1 * Helper.Screen.HEIGHT;
        var qrSize = 2.0/5 * ( 2*yText + Math.sqrt(1.25 * Screen.HEIGHT*Screen.HEIGHT - yText*yText));
        var pixelSize = (qrSize/size - 0.1).toNumber();
        var xStart = (Screen.WIDTH - (size*pixelSize))/2;
        
        var x;
        var y = 0.52 * Screen.HEIGHT - qrSize + yText;
        for (var i=0; i<size; i++) {
            var row = matrix[i].toCharArray();
            x = xStart;
            for (var j=0; j<size; j++) {
                if (row[j] != '0') {
                    dc.fillRectangle(x, y, pixelSize, pixelSize);
                }
                x += pixelSize;
            }
            y += pixelSize;
        }

        dc.drawText(0.5 * Screen.WIDTH, 0.7 * Screen.HEIGHT, Graphics.FONT_MEDIUM, id, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

class SyncDlgt extends WatchUi.BehaviorDelegate {

    public function initialize() {
        BehaviorDelegate.initialize();
    }
}
