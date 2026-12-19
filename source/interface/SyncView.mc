import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Graphics;
import Toybox.Math;
import Toybox.Communications;

using Toybox.Cryptography as Crypto;
using Helper.Screen as Screen;
using Helper.UI as UI;


class SyncView extends WatchUi.View {

    private var pageUrl as String;
    private var matrix as Array<String>?;
    private var vault as ByteArray?;
    private var pin as String?;
    private var fetchTimer as Helper.TimerPool.Callback?;
    private var fetchTimeout as Helper.TimerPool.Callback?;

    (:initialized) private var keyPair as Crypto.KeyPair;
    (:initialized) private var id as String;


    public function initialize() {
        View.initialize();
        self.pageUrl = $.Toybox.Application.Properties.getValue("SyncPageUrl") as String;
    }

    (:inline)
    function register() as Void {
        // register publicKey and derivated id to sync service

        self.keyPair = new Crypto.KeyPair({
            :algorithm => Crypto.KEY_PAIR_ELLIPTIC_CURVE_SECP256R1,
            :privateKey => Crypto.randomBytes(32),
        });
        var pub = keyPair.getPublicKey().getBytes() as Bytes;
        var pub64 = StringUtil.convertEncodedString(pub, {
            :fromRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY,
            :toRepresentation => StringUtil.REPRESENTATION_STRING_BASE64,
        });

        self.id = CryptoHelper.genIdB32(pub);

        var request = pageUrl + "/#" + id;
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
    }

    function fetch() as Void {
        Communications.makeWebRequest(
            pageUrl + "/api/sync/" + id, null,
            { :method       => Communications.HTTP_REQUEST_METHOD_GET },
            method(:onFetch)
        );
    }

    function onError(msg as ResourceId, code as String or Number) as Void {
        switchToView(
            new UI.NotifView(loadResource(msg) as String + code, UI.NOTIF_ERROR),
            new UI.NotifDlgt(),
            SLIDE_DOWN
        );
    }

    function onRegister(responseCode as Number, data as Dictionary) as Void {
        if (responseCode != 200) {
            onError(Rez.Strings.ErrorQR, responseCode);
            return;
        }

        self.matrix = data["matrix"] as Array<String>?;
        requestUpdate();

        var timer = getApp().timer;
        fetchTimer      = timer.start(method(:fetch), 2000, true);
        fetchTimeout    = timer.start(method(:onTimeout), 300000, false);
    }

    function onTimeout() as Void {
        onError(Rez.Strings.ErrorTO, "");
    }

    function onFetch(responseCode as Number, data as Dictionary) as Void {
        if (responseCode != 200) {
            // 404 is returned as long as the user is not logged in
            if (responseCode == 404) { return; }

            onError(Rez.Strings.ErrorFetch, responseCode);
            return;
        }

        if (fetchTimer != null)     { fetchTimer.stop(); }
        if (fetchTimeout != null)   { fetchTimeout.stop(); }

        // TODO: handle exception
        var ct  = CryptoHelper.decodeBase64(data["ct"] as String?);
        var iv  = CryptoHelper.decodeBase64(data["iv"] as String?);
        var mac = CryptoHelper.decodeBase64(data["mac"] as String?);
        var pub = CryptoHelper.decodeBase64(data["pubKey"] as String?);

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

        var view = new UI.NumKeyboard(Rez.Strings.EnterPin);
        pushView(view, new UI.NumKeyboardDlgt(view, method(:onPinOnce)), SLIDE_LEFT);
    }

    function onPinOnce(pin as String) as Void {
        if (pin.length() < 4) {
            var notif = new UI.NotifView(Rez.Strings.InfoPinShort, UI.NOTIF_INFO);
            pushView(notif, new UI.NotifDlgt(), SLIDE_DOWN);
            return;
        }

        self.pin = pin;
        var view = new UI.NumKeyboard(Rez.Strings.ConfirmPin);
        switchToView(view, new UI.NumKeyboardDlgt(view, method(:onPinTwice)), SLIDE_LEFT);
    }

    function onPinTwice(pin as String) as Void {
        if (!pin.equals(self.pin)) {
            var view = new UI.NumKeyboard(Rez.Strings.EnterPin);
            switchToView(view, new UI.NumKeyboardDlgt(view, method(:onPinOnce)), SLIDE_LEFT);
            pushView(new View(), null, SLIDE_IMMEDIATE);
            onError(Rez.Strings.ErrorPinConfirm, "");
            return;
        }

        var vault = new Vault([]b, pin);
        switchToView(
            new UI.LoadingView(Rez.Strings.AppName, Rez.Drawables.LoadIcon, vault, method(:onPinProcessed)),
            new UI.LoadingDlgt(), SLIDE_LEFT
        );
    }

    function onPinProcessed(vault as Vault) as Void {
        vault.sync(self.vault as ByteArray);
        popView(SLIDE_IMMEDIATE);
        switchToView(new VaultView(Vault.processVault(self.vault as Bytes)),
            new VaultDlgt(), SLIDE_LEFT);
    }

    function onLayout(dc as Dc) as Void {
        if (matrix == null) { register(); }

        setLayout([
            new Text({
                :text => loadResource(Rez.Strings.ScanQR) as String + pageUrl,
                :locX => 0.50 * Screen.WIDTH,
                :locY => 0.67 * Screen.HEIGHT,
                :font => UI.THEME_FONT_SMALL,
                :justification => UI.JTEXT_MID,
            }),
            new Text({
                :text => id.substring(0, 4) + " " + id.substring(4, 8),
                :locX => 0.50 * Screen.WIDTH,
                :locY => 0.84 * Screen.HEIGHT,
                :font => UI.THEME_FONT_MEDIUM,
                :justification => UI.JTEXT_MID,
            }),
        ]);
    }

    function onUpdate(dc as Dc) as Void {
        UI.enableAA(dc);     
        View.onUpdate(dc);

        if (matrix == null) { return; }

        var size = matrix.size();
        var yText   = 0.1 * Helper.Screen.HEIGHT;
        var qrSize  = 2.0/5 * ( 2*yText + Math.sqrt(1.25 * Screen.HEIGHT*Screen.HEIGHT - yText*yText));
        var modSize = (qrSize/size - 0.1).toNumber();
        var xStart  = (Screen.WIDTH - (size*modSize))/2;
        
        var x;
        var y = 0.515 * Screen.HEIGHT - qrSize + yText;
        for (var i=0; i<size; i++) {
            var row = matrix[i].toCharArray();
            x = xStart;
            for (var j=0; j<size; j++) {
                if (row[j] != '0') { dc.fillRectangle(x, y, modSize, modSize); }
                x += modSize;
            }
            y += modSize;
        }
    }

    function onHide() as Void {
        if (fetchTimer != null)     { fetchTimer.stop(); }
        if (fetchTimeout != null)   { fetchTimeout.stop(); }
    }
}

class SyncDlgt extends WatchUi.BehaviorDelegate {

    public function initialize() {
        BehaviorDelegate.initialize();
    }
}
