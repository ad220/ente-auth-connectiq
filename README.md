# <p align="center"> <br/> <img src="documentation/app_128.png" alt="auth icon" width="128"/> <br/> <br/> Ente Auth ConnectIQ <br/> </p>

End-to-end encrypted authenticator app which synchronizes with an Ente account.

It uses a [communication bridge](https://github.com/ad220/ente-auth-sync) to log into your Ente account. Your credentials stay in your browser and are never sent to the bridge or the watch, only to the configured Ente API endpoint. Then, the authenticator data is stored offline on the watch, encrypted by your PIN.

## Disclaimer

This is an unofficial, independent project. It is not affiliated with, endorsed by, or supported by Ente. Therefore, I would recommend to only use this with self-hosted Ente Auth instances. This software is provided "as is", without warranty of any kind, expressed or implied.

## Content
- [Install](#install)
- [First sync](#first-sync)
- [Encryption](#encryption)
- [Self-hosted bridge](#self-hosted-bridge)
- [Screenshots](#screenshots)
- [Changelog](#changelog)

## Install
- [ConnectIQ Store](https://apps-developer.garmin.com/apps/7343228c-da2e-469b-ad92-c2e40804d56c)
- [GitHub Release](https://github.com/ad220/ente-auth-connectiq/releases/latest) (follow [this guide](https://gist.github.com/ad220/78b7792e5f7b51640c33e606d8188843))

## First sync

0. Make sure your watch is connected via Bluetooth with your phone or via Wi-FI.
1. Open **Auth** on your watch.
2. Scroll down to  **Sync with ente** and select it (with tap or *START* button).
3. The watch registers for sync and shows a QR code and an 8-character code.
4. Scan the QR code, or open the displayed URL and enter the code.
5. Follow the page to connect your ente account before the 5 min timeout.
6. Enter a new PIN and confirm it. Submit each with the menu action (with long tap or long-press *UP* button).
7. The authenticator codes appear and are refreshed every 30 seconds.

The next time you open the app, just select **Unlock** and type your PIN to access your vault.

> [!NOTE]
> Syncing again doesn't require you to enter the PIN and will overwrite the current vault.

## Encryption

The vault data is stored encrypted on your watch. However, it is *only* ciphered using a key derived from your PIN code. Therefore, the encryption is effective only if you use a strong enough PIN. The minimum required is 4 but due to the watch limitations, this is far from enough. You can find below a table representing the average time to break into your vault depending on your PIN size (assuming someone has hardware access to your device).

| PIN length | Average time (1 GPU) |
| --- | --- |
| 4 | instant |
| 8 | 8 seconds |
| 12 | 23 hours |
| 16 | 26 years |

Estimates assume an attacker with your device running PBKDF2-HMAC-SHA256 at roughly 6 million guesses per second with one high-end GPU, with half the keyspace searched on average.

> [!WARNING]
> With an encrypted vault, loosing your PIN means loosing the access to your data with no way of getting them back (unless you hack into your own watch ^^). However, you can still resync your watch with your Ente account and set a new PIN.

## Self-hosted bridge

By default, the app will use `auth.ad220.fr` as the [sync service](). If you prefer using your own self-hosted instance of the service, set it up following the documentation. Then you configure its URL in the watch app settings, located in the CIQ Store or Garmin Connect installed apps menu.

## Screenshots

![](documentation/auth.png)
![](documentation/sync.png)
![](documentation/vault.png)

## Changelog

### v0.2
- add support for most devices with API level 3.1.0+

### v0.1
- first version
