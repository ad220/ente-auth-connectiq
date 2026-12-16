import Toybox.Lang;


class Provider {
    var secret as Bytes;
    var user as String;
    var issuer as String;

    var algo as Number;
    var digits as Number;
    var period as Number;

    // [version, count, [len, algo, digits, period, len_account, "account@issuer", secret]b]b
    public function initialize(serialized as Bytes) {
        self.algo       = serialized[0];
        self.digits     = serialized[1];
        self.period     = serialized[2];

        var end_labels  = 4 + serialized[3];
        var labels      = CryptoHelper.bytesToString(serialized.slice(4, end_labels));
        var sep_idx     = labels.find("@");
        if (sep_idx != null) {
            self.user   = labels.substring(0, sep_idx) as String;
            self.issuer = labels.substring(sep_idx + 1, labels.length()) as String;
        } else {
            self.user   = "";
            self.issuer = labels; 
        }
        self.secret     = serialized.slice(end_labels, null);
    }


    // implementation of TOTP: https://www.rfc-editor.org/info/rfc6238/
    public function getTOTP() as String {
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

        return code.format("%010d").substring(10 - digits, 10) as String;
    }

}