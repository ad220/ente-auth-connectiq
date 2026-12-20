import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Graphics;

using Helper.Screen as Screen;
using Helper.UI as UI;

class ProviderItem extends WatchUi.CustomMenuItem{
    var secret as Bytes;

    var algo as Number;
    var digits as Number;
    var period as Number;

    // [version, count, [len, algo, digits, period, len_account, "account@issuer", secret]b]b
    public function initialize(serialized as Bytes) {
        CustomMenuItem.initialize(null, {});

        self.algo       = serialized[0];
        self.digits     = serialized[1];
        self.period     = serialized[2];

        var end_labels  = 4 + serialized[3];
        var labels      = CryptoHelper.bytesToString(serialized.slice(4, end_labels));
        var sep_idx     = labels.find("@");
        if (sep_idx != null) {
            mLabel      = labels.substring(sep_idx + 1, labels.length()) as String;
            mSubLabel   = labels.substring(0, sep_idx) as String;
        } else {
            mLabel      = labels;
        }
        self.secret     = serialized.slice(end_labels, null);
    }

    public function draw(dc as Dc) as Void {
        var w = dc.getWidth(), h = dc.getHeight();
        var margin = 0.15 * Screen.WIDTH - Screen.WIDTH + w;

        dc.setColor(UI.THEME_COLOR_TXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(margin, h * 0.65, UI.THEME_FONT_NUM, mIdentifier,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(margin, h * 0.20, UI.THEME_FONT_SMALL, mLabel,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(0xAAAAAA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w * 0.91, h * 0.20, UI.THEME_FONT_SMALL, mSubLabel,
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
    }


    // implementation of TOTP: https://www.rfc-editor.org/info/rfc6238/
    public function updateTOTP() as Void {
        if (algo != 1) { throw new InvalidValueException("unsupported hash algorithm"); }

        var time = Time.now().value() / period;
        var counter = new [8]b;
        for (var i=7; i>=0; i--) {
            counter[i] = time & 0xff;
            time >>= 8;
        }

        var code = CryptoHelper.hmacSHA1(secret, counter);
        if (code.size() != 20) { throw new Exception(); }

        // truncate: offset is the low-order 4 bits of last byte, code is the last 31 bits
        // of the 4-byte word at offset.
        var offset = code[19] & 0xf;
        code = (code[offset] & 0x7f) << 24
            | (code[offset+1] & 0xff) << 16
            | (code[offset+2] & 0xff) << 8
            | (code[offset+3] & 0xff);

        code = code.format("%010d");
        mIdentifier = code.substring(10 - digits, 10 - digits/2) as String + " "
                    + code.substring(10 - digits/2, 10) as String;
    }

}