import Toybox.Lang;
import Toybox.System;
import Toybox.Application;

using Toybox.Cryptography as Crypto;


class Vault {

    static const ITERS = 2000;

    private var store as Bytes;

    (:initialized)
    private var pbkdf2 as CryptoHelper.PBKDF2;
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

        pin = CryptoHelper.asciiBytes(pin);
        self.pbkdf2 = new CryptoHelper.PBKDF2(pin, self.store.slice(8, 24));
    }

    public function update() as Float {
        // process pin with pbkdf2, return value used by loading view

        if (iterState >= self.store[4] << 8 + self.store[5]) {
            return 1.0;
        }

        pbkdf2.update(200);
        iterState += 200;
        return iterState.toFloat() / ITERS;
    }

    public function unlock() as Bytes {
        // unlock the vault, assuming the pin is fully processed

        var pinSeed = store.slice(8, 24);
        var pinXKey = CryptoHelper.hkdfSha256(pbkdf2.digest(), pinSeed, []b, 64);
        var vaultMac  = CryptoHelper.hmacSha256(pinXKey.slice(32, 64), store.slice(0, -32));

        if (!vaultMac.equals(store.slice(-32, null)))
            { throw new InvalidValueException("Wrong PIN entered"); }

        return CryptoHelper
            .aes256(pinXKey.slice(0, 32), store.slice(24, 40))
            .decrypt(store.slice(40, -32));
    }

    public function sync(payload as Bytes) as Void {
        // sync a new payload to the vault, assuming pin is fully processed

        var pinXKey         = CryptoHelper.hkdfSha256(pbkdf2.digest(), store.slice(8, 24), []b, 64);
        var vaultSeed       = Crypto.randomBytes(16);
        var vaultPayload    = CryptoHelper.aes256(pinXKey.slice(0, 32), vaultSeed)
                                          .encrypt(payload);
        store.addAll(vaultSeed);
        store.addAll(vaultPayload);
        store.addAll(CryptoHelper.hmacSha256(pinXKey.slice(32, 64), store));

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
