import Toybox.Lang;
import Toybox.Test;
import Toybox.System;
import Toybox.Math;

using Toybox.Cryptography as Crypto;


module Cipher {

    typedef Bytes as ByteArray;

    (:inline)
    function asciiBytes(s as String) as Bytes {
        return []b.addAll(s.toCharArray() as Array);
    }

    function sha256(data as Bytes) as Bytes {
        var hash = new Crypto.Hash({:algorithm => Crypto.HASH_SHA256});
        hash.update(data);
        return hash.digest();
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


    (:test)
    function pocVault(logger as Test.Logger) as Boolean {
        var pin = asciiBytes("0123456789");
        var vault = asciiBytes("wouhou c'est cho");

        var version = 1;
        var length = 10;
        var iter = 300;
        var uid = asciiBytes(System.getDeviceSettings().uniqueIdentifier as String);
        

        var pinSeed     = Crypto.randomBytes(16);
        var keySeed     = Crypto.randomBytes(16);
        var vaultKey    = Crypto.randomBytes(32);
        var pinKey      = pbkdf2(hmacSha256(pin, uid), pinSeed, iter);
        var pinXKey     = hkdfSha256(pinKey, pinSeed, []b, 64);
        var keyPayload  = aes256(pinXKey.slice(0, 32), keySeed, vaultKey);

        var store = [version, length,
            iter >> 24, (iter >> 16) & 255, (iter >> 8) & 255, iter & 255]b;
        store.addAll(pinSeed);
        store.addAll(keySeed);
        store.addAll(keyPayload);

        var keyMac      = hmacSha256(pinXKey.slice(32, 64), store);
        var vaultCipher = Crypto.randomBytes(16);
        var vaultXKey   = hkdfSha256(vaultKey, vaultCipher, []b, 64);
        vaultCipher.addAll(aes256(vaultXKey.slice(0, 32), vaultCipher, vault));

        var vaultMac = hmacSha256(vaultXKey.slice(32, 64), vaultCipher);

        store.addAll(keyMac);
        store.addAll(vaultCipher);
        store.addAll(vaultMac);

        return true;
    }

}