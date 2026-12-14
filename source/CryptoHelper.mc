import Toybox.Lang;
import Toybox.Time;
import Toybox.StringUtil;

typedef Bytes as ByteArray;


module CryptoHelper {

    using Toybox.Cryptography as Crypto;


    (:glance)
    function hash(data as Bytes, algo as Crypto.HashAlgorithm) as Bytes {
        var sha1 = new Crypto.Hash({:algorithm => algo});
        sha1.update(data);
        return sha1.digest();
    }

    // implementation of https://tools.ietf.org/html/rfc2104
    (:glance)
    function hmacSHA1(key as Bytes, message as Bytes) as Bytes {
        var BS = 64;
        if (key.size() > BS) {
            key = hashSHA1(key);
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

    function aes256(key as Bytes, seed as Bytes, msg as Bytes) as Bytes {
        var cipher = new Crypto.Cipher({
            :algorithm  => Crypto.CIPHER_AES256,
            :mode       => Crypto.MODE_CBC,
            :key        => key,
            :iv         => seed,
        });
        return cipher.encrypt(msg);
    }

    // implementation of https://fr.wikipedia.org/wiki/PBKDF2
    function pbkdf2(pin as Bytes, salt as Bytes, iters as Number) as Bytes {
        var msg = []b;
        msg.addAll(salt);
        msg.addAll([0, 0, 0, 1]b);   // INT(1) BE

        var hmacGen = new Crypto.HashBasedMessageAuthenticationCode({
            :algorithm  => Crypto.HASH_SHA256,
            :key        => pin
        });

        hmacGen.update(msg);
        var u = hmacGen.digest();
        var t = u.slice(0, 32);
        for (var i = 1; i < iters; i++) {
            hmacGen.update(u);
            u = hmacGen.digest();
            for (var j = 0; j < 32; j++) { t[j] ^= u[j]; }
        }
        return t;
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

}
