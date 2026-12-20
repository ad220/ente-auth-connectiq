import Toybox.Lang;
import Toybox.Time;
import Toybox.StringUtil;
import Toybox.WatchUi;

typedef Bytes as ByteArray;
using Helper.UI as UI;

module CryptoHelper {

    using Toybox.Cryptography as Crypto;


    function asciiBytes(s as String) as Bytes {
        return []b.addAll(s.toCharArray() as Array);
    }

    function hash(data as Bytes, algo as Crypto.HashAlgorithm) as Bytes {
        var sha1 = new Crypto.Hash({:algorithm => algo});
        sha1.update(data);
        return sha1.digest();
    }

    // implementation of https://tools.ietf.org/html/rfc2104
    function hmacSHA1(key as Bytes, message as Bytes) as Bytes {
        var BS = 64;
        if (key.size() > BS) {
            key = hash(key, Crypto.HASH_SHA1);
        }
        // MAC = H(K XOR opad, H(K XOR ipad, message))
        var key_ipad = new [BS]b;
        var key_opad = new [BS]b;
        for (var i = 0; i < BS; i++) {
            var k = i < key.size() ? key[i] : 0x00;
            key_ipad[i] = k ^ 0x36;
            key_opad[i] = k ^ 0x5C;
        }

        var sha1 = Crypto.HASH_SHA1;
        return hash(key_opad.addAll(hash(key_ipad.addAll(message), sha1)), sha1);
    }

    function hmacSha256(key as Bytes, msg as Bytes) as Bytes {
        var hmac = new Crypto.HashBasedMessageAuthenticationCode({
            :algorithm => Crypto.HASH_SHA256,
            :key       => key
        });
        hmac.update(msg);
        return hmac.digest();
    }

    function aes256(key as Bytes, seed as Bytes) as Crypto.Cipher {
        return new Crypto.Cipher({
            :algorithm  => Crypto.CIPHER_AES256,
            :mode       => Crypto.MODE_CBC,
            :key        => key,
            :iv         => seed,
        });
    }

    function hkdfSha256(key as Bytes, seed as Bytes, ctx as Bytes, len as Number) as Bytes {
        // extract
        var prk = hmacSha256(seed, key);

        // expand
        var out = []b;
        var t = []b;
        var counter = 1;

        while (out.size() < len) {
            t.addAll(ctx);
            t.add(counter);
            t = hmacSha256(prk, t);
            out.addAll(t);
            counter += 1;
        }
        return out.slice(0, len);
    }


    // implementation of https://fr.wikipedia.org/wiki/PBKDF2
    class PBKDF2 {

        private var hmacGen as Crypto.HashBasedMessageAuthenticationCode;
        private var u       as Bytes;
        private var t       as Bytes;

        function initialize(pin as Bytes, seed as Bytes) {
            var msg = []b;
            msg.addAll(seed);
            msg.addAll([0, 0, 0, 1]b);   // INT(1) BE

            self.hmacGen = new Crypto.HashBasedMessageAuthenticationCode({
                :algorithm  => Crypto.HASH_SHA256,
                :key        => pin
            });

            self.hmacGen.update(msg);
            self.u = hmacGen.digest();
            self.t = u.slice(0, 32);
        }

        function update(iters as Number) as Void {
            for (var i = 1; i < iters; i++) {
                hmacGen.update(u);
                u = hmacGen.digest();
                for (var j = 0; j < 32; j++) { t[j] ^= u[j]; }
            }
        }

        function digest() as Bytes {
            return t;
        }
    }

    function genIdB32(pub as Bytes) as String {
        var h = CryptoHelper.hash(pub, Crypto.HASH_SHA256);
        var id = "";

        for (var i=0; i<8; i++) {
            var byte = h[i] & 0x1F;
            id += byte < 26 ? 'A' + byte : byte - 24;
        }
        return id;
    }

    function decodeBase64(str as String?) as ByteArray {
        if (str == null) { throw new Lang.Exception(); }
        return StringUtil.convertEncodedString(str, {
            :fromRepresentation => StringUtil.REPRESENTATION_STRING_BASE64,
            :toRepresentation   => StringUtil.REPRESENTATION_BYTE_ARRAY
        }) as ByteArray;
    }

    function bytesToString(bytes as Bytes) as String {
        return StringUtil.convertEncodedString(bytes, {
            :fromRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY,
            :toRepresentation   => StringUtil.REPRESENTATION_STRING_PLAIN_TEXT
        }) as String;
    }

    (:inline :sys6)
    function processPin(vault as Vault, callback as Method(p as UI.LoadingProcess) as Void) as Void {
        WatchUi.switchToView(
            new UI.LoadingView(Rez.Strings.AppName, Rez.Drawables.LoadIcon, vault, callback),
            new UI.LoadingDlgt(), WatchUi.SLIDE_LEFT
        );
    }

    (:inline :not_sys6)
    function processPin(vault as Vault, callback as Method(p as UI.LoadingProcess) as Void) as Void {
        var view = new UI.LoadingView(Rez.Strings.AppName, Rez.Drawables.LoadIcon, vault, callback);
        view.setTimer(getApp().timer);
        WatchUi.switchToView(view, new UI.LoadingDlgt(), WatchUi.SLIDE_LEFT);
    }
}
