import Toybox.Lang;
import Toybox.System;
import Toybox.Application;

using Toybox.Cryptography as Crypto;
using CryptoHelper as CH;

class Vault {

    static const ITERS = 1500;

    private var store as Bytes;

    (:initialized)
    private var pbkdf2 as CH.PBKDF2;
    private var iterState as Number = 0;

    public function initialize(store as Bytes, pin as String) {
        // store format:
        // [version#1, pinLength#1, iter#4, reserved#2, pinSeed#16, \
        //      vaultSeed#16, vaultPayload#n, vaultMac#32]b

        self.store = store;
        enterPin(pin);
    }

    public function enterPin(pin as String) as Void {
        // init store with pin + random seed
        if (store.size() < 72) {
            self.store = [1, pin.length(), 0, 0, ITERS >> 8, ITERS & 0xFF, 0, 0]b;
            self.store.addAll(Crypto.randomBytes(16));
        }

        var uid = System.getDeviceSettings().uniqueIdentifier;
        if (uid == null) { return; /* TODO: handle error */ }

        self.pbkdf2 = new CH.PBKDF2(
            CH.hmacSha256(CH.asciiBytes(uid), CH.asciiBytes(pin)),
            self.store.slice(8, 24)
        );
    }

    public function update() as Float {
        // process pin with pbkdf2, return value used by loading view

        if (iterState >= self.store[4] << 8 + self.store[5]) {
            return 1.0;
        }

        pbkdf2.update(150);
        iterState += 150;
        return iterState.toFloat() / ITERS;
    }

    public function unlock() as Bytes {
        // unlock the vault, assuming the pin is fully processed

        var pinSeed = store.slice(8, 24);
        var pinXKey = CH.hkdfSha256(pbkdf2.digest(), pinSeed, []b, 64);
        var vaultMac = CH.hmacSha256(pinXKey.slice(32, 64), store.slice(0, -32));

        if (!vaultMac.equals(store.slice(-32, null)))
            { throw new InvalidValueException("Wrong PIN entered"); }

        return CH
            .aes256(pinXKey.slice(0, 32), store.slice(24, 40))
            .decrypt(store.slice(40, -32));
    }

    public function sync(payload as Bytes) as Void {
        // sync a new payload to the vault, assuming pin is fully processed

        var pinXKey         = CH.hkdfSha256(pbkdf2.digest(), store.slice(8, 24), []b, 64);
        var vaultSeed       = Crypto.randomBytes(16);
        var vaultPayload    = CH.aes256(pinXKey.slice(0, 32), vaultSeed)
                                          .encrypt(payload);
        store.addAll(vaultSeed);
        store.addAll(vaultPayload);
        store.addAll(CH.hmacSha256(pinXKey.slice(32, 64), store));

        $.Toybox.Application.Storage.setValue("store", store);
    }

    (:inline)
    static function processVault(vault as Bytes) as Array<ProviderItem> {
        if (vault[0] != 1)
            { throw new Lang.InvalidValueException("Incorrect vault version, please resync"); }

        var res = [], elStart = 2, elEnd;
        for (var i=0; i<vault[1]; i++) {
            elEnd = elStart + 1 + vault[elStart];
            res.add(new ProviderItem(vault.slice(elStart + 1, elEnd)));
            elStart = elEnd;
        }

        return res;
    }

}
