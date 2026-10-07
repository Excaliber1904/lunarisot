# Lunaris Client for Android

The Android app is OTClient 4.1's own release app (github.com/opentibiabr/otclient, MIT) with our game package, name,
icon and package id, signed with LunarisOT's own key. Nothing is recompiled; the app's code is OTClient's but for one
small class of ours, called twice at start (`android/LunarisStartup.smali`, below).
Built by `deploy\ltc\build-ltc.ps1 -Android` from the same files as the Windows Lunaris Client (one source of truth:
the overlay `deploy\ltc\client\` and the checked text patches), and by `deploy\build-bundle.ps1 -Domain` when the
signing key is on the PC.

## The two downloads (owner, 2026-10-01)

| File | Size | What it gives | Phone it needs |
| --- | --- | --- | --- |
| `LunarisClient-4.1-android.apk` (**recommended**) | ~150 MB | Smaller and lighter: runs well on most phones. No game sounds | 3 GB memory or more, ~350 MB free space |
| `LunarisClient-4.1-android-sounds.apk` | ~245 MB | Every game sound and music, as on a PC | 4 GB memory or more, ~550 MB free space |

Both: Android 5 or newer, a 64-bit phone (arm64-v8a: nearly every phone since 2017). They are one app (same package id
`com.lunarisot.client`, same key): installing one over the other switches between them and keeps the settings.

Why the memory advice: the app reads its whole game package (`assets/data.zip`: 136 MB without sounds, 228 MB with)
into the phone's memory at start and keeps it there (`libotclient.so`: `AAssetManager_open`, `AAsset_read`,
`PHYSFS_mountMemory`). The package is stored in the APK without compressing it again (no unpacking work at start).
Sounds are optional in OTClient ("failing to load them will not block logging into game", `game_things/things.lua`).

## Building

```
powershell -ExecutionPolicy Bypass -File deploy\ltc\build-ltc.ps1 -Android [-LoginUrl https://play.example.com/login.php -WebsiteUrl https://play.example.com] [-AndroidVersionCode 2]
```

Steps (all checked, the build stops on any surprise): the Windows stage is built first; then OTClient's release APK is
opened with apktool; `assets/data.zip` is replaced by our package; the app name becomes "Lunaris Client", the package id
`com.lunarisot.client` (manifest: package, the startup provider's authority and the receiver permission, 4 places), the
version `4.1-lunaris-<code>`; the launcher icon is our moon (`deploy\ltc\android\res`, made from the website's moon
by `tools\moonart\client_icons.php`; Android 8+ shows it as an adaptive icon on our dark blue); then `apktool b`,
`zipalign -p 4`, `apksigner sign` with our key, `apksigner verify` (our certificate), `aapt2 dump badging` (name and
package id). Output: both APKs and a `.sha256` file for each in `deploy\out\`. Copy them to `website\files\` (VPS:
`/var/www/tibiaot/files/`, DEPLOY.md step 5); the Downloads page lists them with sizes, checksums and the advice above.

**Every new release for players needs a higher `-AndroidVersionCode`** (2, 3, ...): Android refuses to install an
older version code over a newer one. The same code installs as a reinstall.

**Our start-up class** (`android/LunarisStartup.smali`, wheel chat 2026-10-03; apktool assembles it, the build adds two
calls to OTClient's `MainActivity.onCreate`):
- **An update unpacks its new game files (owner D57).** OTClient unpacks `assets/data.zip` into the app's
  `files/game_data` only when `game_data/init.lua` is missing, so an update kept the first install's files. The build
  writes `lunaris-version.txt` (the version code) as the package's last entry; at start, when `game_data` has no such
  file or another version's, `game_data` goes and OTClient unpacks the new package (also after an unpacking that was
  cut short). The player's settings are in `files/.lunarisclient`, outside it: they stay.
- **OTClient 4.1's start-up race.** `onCreate` starts the game thread, then calls `nativeInit`, which reads a pointer the
  game thread sets when it begins; on the emulator every start after the first lost that race and crashed (Android
  14's runtime app image makes the Java side fast; the version 3 APK too). The class waits 250 ms before `nativeInit`.

**Testing on the emulator** (`LunarisPhone`, D53): a test build with the phone test mod
(`build-ltc.ps1 -Out <repo>\deploy\out\phone -SettingsName lunarisclient-wheel -Android -AndroidVersionCode <n>
-TestMods <repo>\deploy\ltc\feasibility\phone_test`), then `deploy\ltc\feasibility\phone.ps1 -Do install|start|files|
login|lua|tap|tapid|hold|drag|shot|logcat` one step at a time: `login` logs a bot account in through `adb reverse`
(the password goes from `setup\bot-accounts.local.sql` into a file on the phone, never printed, removed after), `lua`
runs client Lua and `geo()` tells where a widget is, so taps hit it at any scale. Pictures go to `logs\phone-<date>`.

Check a built APK without a phone: `deploy\tests\p4_android_apk.ps1` (and `-Sounds` for the other file): our signature,
name, package id, version, Android 5+, 64-bit, the icon, the start-up class and the package's version file, our login
address in `init.lua`, our helpers, no bot, our own Wheel of Destiny window (no OTClient wheel art, the 14 original
icons), no proprietary fonts, our 15.11 graphics, sounds only in the `-sounds` file, the package stored.

Tools (owner-approved downloads, git-ignored, in `tools\`): `jdk17` (Microsoft Build of OpenJDK 17.0.20.1, GPLv2 with
the Classpath Exception), `android-sdk\build-tools\36.1.0` (Google's zipalign, apksigner, aapt2; Android SDK License),
`apktool\apktool_3.0.3.jar` (Apache 2.0). apktool keeps its framework file in the build's temporary folder.

## The signing key (never in git)

- Where: `C:\Users\svega\LunarisOT-signing\lunaris-client-release.jks` (PKCS12, RSA 4096, alias `lunarisclient`, valid
  until 2126) and its password in `keystore-password.txt` beside it. Created 2026-10-01 with the JDK's `keytool`.
- Certificate SHA-256: `d7:8e:76:4c:0f:b4:36:a0:9f:cf:5b:80:2c:e4:11:13:00:2d:30:a6:7e:79:57:e4:32:4a:ef:c3:40:53:10:b2`
  (public: a player or a store can compare it).
- **Why it matters:** Android only installs an update signed with the same key as the app on the phone. If the key is
  lost, no update can ever reach the players: every player would have to uninstall the app (losing its settings) and
  install a new one. If someone else gets the key and the password, they could make a fake "Lunaris Client update".
- **Back it up (owner):** copy the whole folder `C:\Users\svega\LunarisOT-signing` (two small files) to two places that
  are not this PC, for example a USB stick kept at home and your password manager (as attachments) or an encrypted
  cloud folder. Keep the password file and the key together but private: never in git, e-mail, Discord or a public
  cloud link. Check once that the copy opens (the build can use `-KeyStore <path>`).

## Testing on a phone

An APK built for this PC (`-LoginUrl http://127.0.0.1:8088/login`, the default) cannot log in from a phone:
`127.0.0.1` on a phone is the phone itself. A phone test needs an APK built for an address the phone can reach:

1. **The VPS (simplest):** after the VPS is installed, `deploy\build-bundle.ps1 -Domain <domain>` builds both APKs for
   `https://<domain>/login.php`; upload them (DEPLOY.md step 5) and open the Downloads page on the phone.
2. **This PC over Wi-Fi (before the VPS):** the login server (`login-server\.env`: `LOGIN_IP`, `SERVER_IP`) and Canary
   (`ip` in config.lua) answer only on `127.0.0.1` today. They would need the PC's network address, the Windows firewall
   opened for ports 8080, 8088 and 7172, and an APK built with `-LoginUrl http://<PC address>:8088/login`.
   (Added 2026-10-07 by client chat 3: since Astra 04's B-04, `build-ltc.ps1` refuses a plain `http://` login address
   other than this computer's, and the client sends a login only over https or to this computer. This way now needs
   the login server behind https as well; the first way needs nothing more. The APK's program is still OTClient's
   release library, so it lacks our exe's C++ fixes, `cxx/c12-no-redirects.diff` among them: its requests still follow
   redirects, and only the Lua address check reaches it. No APK goes to players again without them; the tracker has
   the item.)

Phone steps (owner):
1. On the phone, open the website's Downloads page and tap **Download without sounds** under "Lunaris Client for
   Android" (or the one with sounds).
2. Open the downloaded file and allow your browser to install apps when Android asks.
3. Start **Lunaris Client** and log in with your e-mail and password.
4. Tell us the phone model and anything that looks wrong (text cut, buttons too small, slow start).
