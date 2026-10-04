# Client launch research: synthesis

Written 2026-10-04 as the synthesis step of the research phase for the client launch chat
(`deploy\CLIENT-LAUNCH-CHAT-PROMPT.md`, "the brief": parts A-G, Security 1-19, "C++, engine and server", hard rules).
Read-only: no program was started, nothing was installed or downloaded to disk, and this is the only file written.

**How to read it**
- **R1-R7** are the seven research reports in `logs\client-launch-research\`: R1 updater, HTTP and crypto; R2 RubinOT
  and others; R3 Options; R4 logins; R5 C++ and our own build; R6 start-up, changelog and the five findings; R7
  installer, signing, DirectX and Android. **All seven exist; none failed.** Each keeps its full evidence and its own
  source list. This file cites them as "R1 §4.3", plus the key `path:line`.
- **Verified here** = checked by this synthesis today against the primary source named (local code, or OTClient's
  source at the pinned commit).
- **UNVERIFIED** = not proven by running anything. Every mark from the reports is carried over with its reason
  (section 10.2).
- Paths are relative to `C:\Users\svega\TibiaOT`. **4.1** = OTClient Redemption tag 4.1 = commit
  `dd5641492a71e966b96b8a91398b44bb3df67d88` (R1 sources; R5 §2.1).
- **Stop point** = the brief's question for the owner (its red stop sign).

---

## 0. Summary

**What we can build, and how**

- **A. The client updates itself (must): yes, with our own updater, almost all in Lua.** OTClient's built-in updater
  is an unsigned CRC32 file sync that lets the server choose every path, URL and exe. It stays off and is removed.
  - **Our design:** a tiny signed release file per channel, a file list pinned by its hash, and files stored under
    their SHA-256 on our website.
  - **The flow:** download, stage, verify, journal, then swap at start. One rollback is kept, and Repair checks every
    file.
  - **The signature:** RSA-3072, checked in Lua, with OpenSSL (already inside both binaries) doing the maths.
  - **Windows and Android:** both work. Android takes Lua and data updates beside D57; new native code still needs a
    new APK.
- **B. What's New (must):** one file, `setup/releases.json`. The release step puts the newest notes inside the
  signed release, and the website seeds its changelog from the same file.
- **C. Launch screen (must): Lua only.**
  - `init.lua` loads the basics plus our launch module, then returns early. This is the pattern OTClient's own updater
    uses.
  - The rest loads in steps between frames, in exactly today's order.
  - Today, `init.lua` to the last module takes about 0.85 s on this PC. The time before `init.lua` has not been
    measured yet.
- **D. Options (must):** a cleaned-up window close to real Tibia 15.11, plus what fits our server.
  - **Real-Tibia options to add:** Ask Before Buying, Ask Before Stowing, Stay Logged In for Session, and Quick Loot
    Nearby Corpses.
  - **From our server:** Auto Loot and the Exiva privacy window.
  - **Clean-up:** dead and fake entries go. Reset replaces the dangerous Clear Cache, and our own (i) cards replace
    hover tooltips.
  - **Must-fix first:** the phone joystick floods the server.
- **E. Installer (should):** Inno Setup 6.7.3, per user, signed.
- **F. DirectX (could):** an opt-in second exe, `LunarisClientDX.exe`, after the suites pass on it.
- **Logins (Security 10-12):**
  - our own 1024-bit game key (the Standard Client gets it through a same-length patch);
  - real sessions, after 4 small engine fixes and tool changes;
  - the login moved to Lua over verified HTTPS, with no plain-HTTP retry;
  - Remember Password replaced by a revocable device token;
  - failure rate limits at the login server.
- **C++ (all on record, small):**
  - **Client:** 2 truly necessary changes (the forge crash class; HTTPS trust), 1 to meet Security 5 (a download
    size cap), and 1 the brief asks for (DPAPI). All go into our own Windows exe. Android keeps OTClient's release
    library with Lua fallbacks.
  - **Engine:** 4 small login fixes, plus 1 more if the owner wants player inspection.

**What must be decided (section 9):**
- the changelog source;
- the launch art;
- the options list, including player inspection and the name "Remember Me on This Device";
- the clip recorder;
- the code-signing certificate (money);
- the downloads and toolchain for our own build;
- one Decided rule to adjust: deleting files that a release drops.

Smaller choices: language picker, Android Developer Console ($25), Inno licence ($155), installer form, DirectX,
licence notices, token and rate-limit numbers, and where the production game key is made.

**Biggest risks:**
1. **Android HTTPS:** every HTTPS request on Android (login, updates, news, the login screen's info) probably fails
   until an untested Lua trick is proven on the emulator.
2. **Signing lead time:** the code-signing identity check takes up to 20 business days, so it must start by
   mid-October to sign beta builds.
3. **Untested on Windows:** renaming a running exe, and Windows user names with non-English letters.
4. **A leaked update key** is the one thing that could push code to every player. It stays on the owner's PC, with a
   spare kept offline.

**Corrections made here (verified against the source):**
- **Load order (R1):** R1 said client and game_interface load before the updater block. They don't; R6 is right
  (§3.1).
- **Options menu (R2):** R2 listed GamePlay and Screenshots as live menu entries. They are commented out; R3 is right
  (§4.1).
- **Debug log (R4):** R4 said the debug log keeps the last 4 password characters. It doesn't (§7, item 12).
- **Exe swap and Repair (R5):** R5 used `g_app.restart`, two `os.rename` calls, and `readFileContents` for Repair. We
  use R1's safer routes instead (§1.5, §1.7).
- **Quick loot name (R2):** R2's "Quick Loot All Corpses" is 15.11's "Quick Loot Nearby Corpses" (R3).
- **Manifest size (new):** a single per-file manifest would be about 1.5 MB, which is too big to fetch at every start.
  That is why the release file is split in two (§1.2).

---

## 1. A. Self-update

### 1.1 OTClient 4.1's updater, and why it stays off

How it works (R1 §1-2; R2 §7.1-7.2; verified here: `deploy\out\LunarisClient\init.lua:91-93, 146-178`):
- `Services.updater` is commented out. When set, `init.lua` loads `modules/updater` and ends with
  `return Updater.init(loadModules)`.
- `Updater.check` POSTs `{version, build, os, platform, args}`. On our binary `version` is `"0.000"` and `build` is
  `"4.x"` (`application.cpp:226-232`): **no usable version**.
- It gets back `files` (path to **CRC32**), a base `url` and an optional `binary`. It downloads each differing file
  into RAM (`HTTP.download`, 5 retries) and calls `g_resources.updateFiles` (writes in place), `updateExecutable` and
  `g_app.restart()`.

Its holes (R1 §1.6-1.9, §2c):
- no signature, plain `http://` allowed, and the server picks URL, paths and exe;
- CRC32 only, with no staging, rollback or atomicity: a crash halfway leaves a mix;
- **every error box's OK (and Cancel) starts the client**, and any `LogError` from any module becomes an
  "Updater Error" box;
- `updateExecutable` writes `LunarisClient-<unixtime>.exe` and calls `g_logger.fatal` (exit) on failure. At every
  start `launchCorrect` keeps the newest `LunarisClient-*.exe`, **deletes the others** and launches it
  (`resourcemanager.cpp:1176-1290`), which breaks shortcuts;
- `g_app.restart()` relaunches an ANSI, 255-byte path from `GetModuleFileNameA` (`resourcemanager.cpp:309-312`), which
  breaks under non-English user names (UNVERIFIED by running), and adds argv[0] on every restart;
- the "change URL" button calls a function that does not exist (Android only);
- "must use data.zip" is a stale OTCv8 comment: 4.1 runs from our unpacked folder.

What we reuse:
- **The start-up contract:** when `g_app.hasUpdater()` is true, `client`, `client_locales` and `game_interface` start
  on `g_app.onUpdateFinished` instead of `onRun` (R1 §1.1).
- **Bindings** (verified here: framework `luafunctions.cpp:249-290` at 4.1):
  - `HTTP.download` with progress and speed;
  - `g_resources.fileSha256` and `fileSha256InWorkDir`;
  - `writeDownloadedFileToWorkDir` and `writeFileContentsToWorkDir`;
  - `g_http.setEnableTimeOutOnReadWrite`.
- **`client_assets` patterns:** the per-call timeout wrapper, retry and fallback, and the progress UI (R1 §6).
- **Licence:** the updater is MIT and derived from OTCv8 (MIT). We write our own, so no OTCv8 code is carried
  (R1 §9).

How others ship updates (R2 §1, §7):
- **RubinOT:** an EMAC LAB launcher (Tauri) with a per-file `{url, sha256, size}` manifest, a 64-hex release id,
  `public`/`canary` types, whole-file downloads to `.new`, then rename-swap, and `.old` deleted at once. That was 37
  files, 478 MB, in about 4 s on 2026-10-04. **No manifest signature was seen** (UNVERIFIED: the UI bundle is
  compressed). Its "Repair" resets settings; it does not check files.
- **CipSoft:** per-file SHA-256 (packed and unpacked), content-addressed assets, every binary Authenticode-signed, and
  a per-user install. No manifest signature was seen (R2 §7.6).
- **Gunzodus:** unsigned launcher and manifests, which drew a public security critique in March 2026 (R2 §7.3).
- **Lessons:** sign the manifest offline, keep a spare key, no editable feed URL, per-file SHA-256 under the
  signature, sign every binary, never tell players to turn antivirus off, and no third-party mirrors (R2 §7.7).

### 1.2 What we build instead: the feed and its formats

**On the website** (static files, no PHP: the brief's Decided item):
```
files/update/stable/release.json   signed envelope, a few KB, fetched at every start, short cache
files/update/test/release.json     same, signed with the test key
files/update/lists/<sha256>.json   file lists, immutable, fetched only when the release changes
files/update/objects/<sha256>      file contents, immutable, cached forever
```

**Why two levels (new here).** A single per-file manifest for today's client (8,819 files, 277,322,341 bytes:
root 6, data 7,733, modules 1,057, mods 23) measures **1,544,162 bytes of JSON, 666,247 bytes gzipped**. That was
measured here today with random hashes standing in. Fetching that at every start is slow on phones.
- The small signed release file pins each list by its SHA-256, so trust is the same (a hash chain).
- This keeps the brief's Decided format ("a signed manifest plus the files, stored under their hash") and only makes
  it cheaper. Say so in the summary.

**The envelope** (`release.json`). It is signed over the exact payload bytes, so no JSON canonicalisation is needed,
and one file means the client can never read a new manifest with an old signature:
```json
{ "format": 1, "key": "stable-a", "payload": "<base64 of the payload bytes>", "sig": "<base64 of 384 bytes>" }
```

**The payload:**
```json
{ "channel": "stable", "serial": 202611141530, "version": "1.0.0", "label": "2026-11-14 a1b2c3d4",
  "date": "2026-11-14", "required": false, "minApk": 7,
  "lists": { "core":    { "sha256": "<hex>", "size": 1234567 },
             "windows": { "sha256": "<hex>", "size": 2345 },
             "sounds":  { "sha256": "<hex>", "size": 34567 } },
  "notes": { "current": "2026-11-14-beta", "releases": [ "...newest 5 from setup/releases.json (section 2)..." ] } }
```

Its fields:
- **`serial`** only grows (a date-time number; the release tool refuses a serial at or below the last published
  one). It is the brief's anti-rollback serial (Security 4).
- **`required`** is the brief's "required" flag (Security 7).
- **`minApk`** tells an Android client that this release needs a newer APK. There are no exe updates on Android
  (R1 §7).
- **Components:**
  - `core`: Lua and data for both platforms;
  - `windows`: the exe(s);
  - `sounds`: skipped by the no-sounds APK (D34; R1 §7 item 6).

**A file list** (`lists/<sha256>.json`): `{ "files": [ { "p": "modules/client/client.lua", "s": 2210, "h": "<sha256>" } ] }`.

**Trusted keys** live in a Lua file of our launch module (`keys.lua`):
- stable builds trust "stable-a" (in use) and "stable-b" (the spare, private half offline);
- test builds trust "test" only.
- **Rotation** is an ordinary signed update that ships a new `keys.lua` (Security 1).
- On Android a new APK resets to the APK's `keys.lua`, so every APK must carry the current keys.

### 1.3 The signature and where it is checked

- **Scheme:** RSA-3072, e = 65537, PKCS#1 v1.5, SHA-256 (Security 2). .NET on the owner's PC signs it, with no
  download (R5 §1b).
- **Where:** in Lua, on both platforms, before anything else is trusted. That covers the envelope at every check, the
  list's hash when fetched, and each file's hash after download and after staging. Repair re-verifies the stored
  envelope first.
- **How** (R1 §4.3; R5 §1b route 1; verified here: `outputmessage.cpp` `setBuffer`, `encryptRsa` and framework
  `luafunctions.cpp:1076-1086` at 4.1):
  1. Require a 384-byte signature, and check `sig < n` with a byte loop in Lua.
  2. Call `g_crypt.rsaSetPublicKey(n_decimal, "65537")` and require `g_crypt.rsaGetSize() == 384`.
  3. Run `m = OutputMessage.create(); m:setBuffer(sig); m:encryptRsa(); em = m:getBuffer()`. This is the raw public
     operation, done by OpenSSL.
  4. **Restore the game key at once:** `g_crypt.rsaSetPublicKey(G.currentRsa or OTSERV_RSA, "65537")`, never
     `g_game.setRsa` (R1 §4.2).
  5. Build `00 01 FF..FF 00 || DigestInfo(SHA-256) || sha256(payload)` and compare the **whole block** byte for byte.
     Never parse it.
- **Traps:**
  - The RSA key is global and shared with the game login.
  - `encryptRsa` throws on a short buffer or when `s >= n` ("rsa encryption failed"). On the release exe a throw is the
    forge crash class (§8 C1), so pre-check in Lua.
  - `addBytes` takes a `string_view` and is cut at the first NUL. Use `setBuffer` (`const std::string&`).
- **Cost:** one 3072-bit public operation is microseconds on a PC and under a millisecond on phones (estimate,
  UNVERIFIED). Hashing a few-KB payload is negligible.
- **Proof** (Security 2):
  - a pure-Lua verifier (about 100 lines, 16- or 22-bit limbs) used **only as the test oracle**. It runs in Canary's
    LuaJIT on this PC, the same vcpkg LuaJIT as the Windows client, and on the emulator for Android's older LuaJIT
    (R5 §1b);
  - Project Wycheproof's RSA PKCS#1 v1.5 3072/SHA-256 vectors (file names UNVERIFIED);
  - .NET good and bad signatures: flipped bits, `s >= n`, wrong length, another file's signature, the spare key, and
    the test key on a stable client.
- **Ed25519:** no binding. Pure Lua is bigger, and .NET Framework cannot sign it natively (UNVERIFIED). Keep RSA
  (R1 §4.5; R5 §1b).
- **Simpler but just as safe (say so in the summary):** the brief preferred a C++ OpenSSL verify binding if we build
  our own exe. Android cannot get it without a native rebuild, so one Lua route on both platforms is used instead.
  OpenSSL still does the big-number work and Lua only compares a fixed block, which is what `EVP_DigestVerify` does
  inside. A Windows-only C++ binding stays optional (R5 §1b route 4).

### 1.4 Download

- **The call:** `HTTP.download(url, key, cb, progress)`. The body is kept **in RAM under `key` for the whole session**,
  and `clearDownloads` is not bound (verified here). So:
  - reuse **one key**, so each body replaces the last;
  - hash with `g_resources.fileSha256('/downloads/<key>')`, which never copies into Lua and never throws;
  - always hash before use, because a failed re-download leaves the **old** body under that key (R1 §2b, §10).
- **Progress and speed:**
  - progress is 0-100, based on Content-Length (chunked bodies UNVERIFIED);
  - speed is **bytes** per second (the stock label says "kbps" wrongly);
  - the bar shows "X MB of Y MB, speed, %", as the brief asks.
- **Timeouts:**
  - corelib's `HTTP.timeout` is 2 s and covers connect plus the TLS handshake;
  - the transfer timeout is IX's 1800 s default unless `g_http.setEnableTimeOutOnReadWrite(true)` is set;
  - set that once in our launch module, and pass per-call timeouts: 10 s for small JSON, size-based for files
    (R1 §2b; R5 §1g).
- **One queue:** all `HTTP.*` calls share one worker thread in FIFO order. At start nothing else is queued yet
  (R1 §2b).
- **Retries:** 3-5 per file with backoff (for example 250 ms, 1 s, 3 s). Then give up this update and play on.
- **Garbage:** an HTML page, garbage or a timeout means "no update". The envelope must parse **and** verify.
- **Size:**
  - IX reserves `Content-Length` bytes **with no cap** before any Lua callback runs (`IXHttpClient.cpp:440-443`, R1
    §2b). A lying server or CDN could exhaust memory, and Lua cannot stop it.
  - Security 5's "a download that grows past its stated size stops" therefore needs C++ change **C3** (§8) on
    Windows.
  - Android keeps a Lua time watchdog plus `HTTP.cancel`, a crash-loop guard (§1.8), and verified HTTPS. The rest is a
    tracked risk.
  - A hash match proves the exact size afterwards.
- **Redirects** are followed, including https to http, up to 5 (R1 §2b). That is harmless for signed content. Our feed
  never redirects.
- **Many small files:** the login POST path sends `Connection: close` (R1 §1.2). Whether downloads reuse connections is
  UNVERIFIED.
  - Measure the per-file cost in the launch suite.
  - If large updates (hundreds of files) are slow, add a per-release "pack": a zip pinned by its hash in the signed
    list, extracted into staging with `extractDownloadedArchiveToWorkDir`, with every file re-verified.
- **Cloudflare:** the client sends `User-Agent: Mozilla/5.0` (`http.lua:4, 309`). Browser Integrity Check or bot rules
  may answer with an HTML challenge, so exempt `/files/update/` (§1.11) (R1 §10, UNVERIFIED for our zone).
- **No plain-HTTP fallback for updates.** The signature would keep the content safe, but over plain HTTP a hostile
  network could send a huge `Content-Length` and crash the client (see Size). HTTPS only.

### 1.5 Staging, journal, swap and rollback (Security 6)

**Folder.** `<work dir>/.lunaris-update/` sits on the same drive as the client. Module discovery reads only one folder
level, so a dot-folder several levels deep is never loaded as a module (R1 §2d). It holds:
- `staging/<path>` and `rollback/<path>`;
- `journal.json`;
- `installed.json`: the applied list plus its envelope. The Windows zip, Setup and each APK's data.zip ship this as
  the package's baseline, so the first start knows what is installed.

**1. Stage.**
- `writeDownloadedFileToWorkDir(key, ".lunaris-update/staging/<path>")` creates folders and is flushed on close.
- Then re-hash with `fileSha256InWorkDir`: the write's true/false result is unreliable on short writes (R1 §2d).
- Each `*ToWorkDir` call also moves the work dir to the front of the search path (R1 §2c), which is harmless at start.

**2. Journal.** When every file is staged and verified, write `journal.json` with `writeFileContentsToWorkDir`:
`{serial, state: "ready"|"swapping"|"done", step, files: [{p, new, old, action: replace|add|drop}]}`.

**3. Swap at start,** before modules and sounds open files. PhysFS opens files without `FILE_SHARE_DELETE`, so an open
file cannot be renamed (R1 §2c). For each file:
- move live to `rollback/`, then staged to live;
- **Windows:** LuaJIT FFI `MoveFileExW(REPLACE_EXISTING | WRITE_THROUGH)` with UTF-16 paths (Unicode-safe and atomic
  per file; R1 §5.2; FFI is compiled in, runtime UNVERIFIED);
- **Android:** `os.rename` (POSIX, atomic replace);
- update `step` in the journal as it goes.

Not `os.rename` on Windows: it uses the ANSI code page and will not replace an existing target (R1 §5.2; R5 §1f, whose
two-rename sketch this replaces). Our per-user folder contains the Windows user name, so non-English letters must work.

**4. Files a release drops.**
- Files the previous signed list installed and the new one drops are moved to `rollback/`. OTClient loads every module
  folder it finds, so a stale module would keep loading (R7 §2.5).
- Nothing that no signed list ever installed is touched, such as a player's own files.
- This adjusts a Decided rule; see D-8.

**5. Finish.** Write `installed.json`, set the state to "done", and clear staging.

**Crash or power cut.** The **boot step** runs at the top of `init.lua`, before settings and modules (§1.6).
- It reads the journal: "ready" or "swapping" means roll **forward** from staging (staged files are verified).
- A missing or bad staged file means roll **back** from `rollback/`.
- Then it re-hashes the files it touched.

**One rollback.**
- `rollback/` keeps the previous version's replaced files until the next good update.
- **Recommended addition:** if the client fails twice in a row after an update, before reaching the login screen, it
  rolls back automatically and skips that serial locally.

**The exe** (Windows):
- rename the running `LunarisClient.exe` into `.lunaris-update/rollback/`, then the staged exe into place;
- relaunch with `g_platform.spawnProcess(g_resources.getWorkDir() .. "LunarisClient.exe", {})`, then `g_app.exit()`.
  `getWorkDir` is UTF-8, and `spawnProcess` uses `ShellExecuteW` (R1 §2c);
- **never** call `updateExecutable`, `updateFiles` or `g_app.restart`, and never leave a `LunarisClient-*.exe` in the
  folder: `launchCorrect` would launch it or delete it (R1 §10; R7 §2.8);
- renaming a running exe is standard NTFS behaviour, but **UNVERIFIED here**. A Microsoft page says files must be
  closed to move (R5 §1f). Prove it in the launch suite on Windows 10 and 11.

**Restart race (UNVERIFIED, R1 §2c).** The new process must never read a half-written `config.otml`. A parse failure
empties the settings and the next save overwrites everything (R6 §5d). Restart before settings change, and make the
restart path save nothing, or have the new process wait for the old one.

### 1.6 When an update applies

1. **The boot step** at the top of `init.lua` applies a pending journal and handles the DirectX hand-over (§5.2). It is
   self-contained and needs no corelib.
2. **`init.lua` continues:** corelib, gamelib, modulelib, startup, game_shaders, then our launch module, and returns
   (§3.2).
3. **The launch module** fetches the release over HTTPS (capped at about 5 s), verifies it, compares serials, fetches
   the list (by hash), downloads, stages and verifies.
4. **If every changed file is not yet loaded** (most releases: game modules and data), it swaps at once and continues.
   No restart.
5. **If a changed file is already loaded** (`init.lua`, corelib, gamelib, modulelib, startup, game_shaders, our launch
   module and its styles, the exe):
   - **Windows:** one restart now, before the player does anything.
   - **Android:** it cannot relaunch, because `g_app.restart` only closes the app (R1 §2c). The swap happens at the top
     of the next start, and this session runs wholly on the old files. If `required`, the client asks the player to
     close and reopen the app.
6. **Notes-only releases** (serial up, no file changes) are allowed, so server news can reach What's New.

The owner's order holds: check for updates first, then What's New (only if new), then Continue, then the launch
animation while modules load. If the check visibly slows the start (measure it, §3.3), overlap it with loading in a
second version.

### 1.7 Repair (Options footer; Security 9)

- **What it does:** re-hash every file in `installed.json` with `fileSha256InWorkDir`, which never throws. Missing or
  broken files are replaced through the same download, stage, verify, journal and swap path. The stored envelope is
  re-verified first.
- **Never `readFileContents`:** it throws on a missing file, which is the crash class on the release exe (R1 §2d, §8,
  correcting R5 §1g).
- **Never touches:**
  - the write dir `%APPDATA%\lunarisot\lunarisclient\lunarisclient\`, which holds settings, hotkeys, minimap and
    screenshots (verified on this PC, R1 §2d; R7 §2.4);
  - the log `lunarisclient.log` (in the work dir), `unins000.*`, `.lunaris-update/` and Android's
    `lunaris-version.txt`;
  - `config.ini`: graphics and fonts, editable by players. Recommended: ship it, never manage it (R1 §10).
- **Time:**
  - .NET hashed all 8,819 files (264.5 MiB) in **485-635 ms** warm on this i9-12900K; in-memory SHA-256 runs at
    2.1 GB/s (R1 §8);
  - a Lua Repair is estimated at 1-2 s here, 2-5 s on a typical PC, and a minute or more on a cold HDD (UNVERIFIED);
  - spread it over frames (8-16 MiB per frame) with a progress bar.
- **Offline:** it says what is broken and asks to try again online.
- **Not RubinOT's Repair:** theirs resets settings (R2 §1.10). Ours is "Repair Files", plus a separate "Reset All
  Options" that asks first and keeps hotkeys and the Helper (§4.3).

### 1.8 No network, required updates, never block play (Security 7)

- **Nothing blocks a start.** No network, an HTML page, a bad signature or an older serial all lead to the same
  outcome: the client starts with what it has.
  - One calm line shows on the launch screen ("Could not check for updates. Playing the installed version.").
  - Details go to the log.
  - There is never the stock error box that waits for a click (R1 §1.6).
- **Required update failed:** the client stops with one plain message and a Downloads button.
  - On Windows the button uses `g_platform.openUrl`.
  - On Android `openUrl` runs `xdg-open`, which probably does nothing (R1 §2d; UNVERIFIED how stock link buttons behave
    there). If so, show our Downloads address as text.
- **Crash-loop guard (recommended addition):** write a marker before the network check and before a swap, and clear it
  after. If the marker survives into the next start, skip the check that time and log it. This covers any crash in the
  update path, including a C++ one.
- **A server-side "required" check is possible later.** The Lua login (§7, item 11) can send our release serial, and
  the login server can answer "please update" below a minimum. It is not needed for launch.

### 1.9 Channels (Decided)

- **The two channels:** `stable` for players; `test` for the owner's copy and our test client.
- **Picking one:** a settings file outside Options; the trusted keys come with the channel's own files (§1.2).
- **The feed address** is fixed at build time:
  - production builds bake `https://<domain>/files/update/`;
  - local test builds bake the launch suite's local feed.
- **Removed:** the "change URL" button and OTClient's `modules/updater` (R6 §1.5 A, §7 item 4).
- **Switching channel** deliberately resets the stored serial for the new channel.

### 1.10 Release tooling (`build-ltc.ps1` plus a new `deploy\ltc\release-update.ps1`)

1. **Commit first.** The version label gets a "+" when `deploy/ltc` has uncommitted changes.
2. **Build the client** (Windows stage; each APK's data.zip).
3. **Sign** the exe(s) with Authenticode if a certificate exists (Security 17: before hashing).
4. **Hash** every managed file. Leave out the log, `lunaris-version.txt`, `config.ini`, `unins000.*` and
   `.lunaris-update/`.
5. **Write the lists** per component, and copy each file to `objects/<sha256>`.
6. **Read and validate** `setup/releases.json` (section 2). The build stops on a violation.
7. **Write the payload** (serial above the last published one), sign it with .NET (RSA-3072, key from
   `%USERPROFILE%\LunarisOT-signing`, never printed), and self-verify it with the public key and the pure-Lua oracle.
8. **Stage** everything in `deploy\out\update\` with an upload list (order and cache rules), plus the package baseline
   (`installed.json`).
9. **Message the website chat** with exactly what to serve (§1.11). The website chat owns hosting and the VPS sync.

### 1.11 Hosting and cache rules (to send to the website chat)

- **Static files** under `website/files/update/`, with no PHP.
- **`*/release.json`:** `Cache-Control: no-cache` (or `max-age` 60 or less), with Cloudflare bypass or an edge TTL of
  60 s or less.
- **`lists/` and `objects/`:** `Cache-Control: public, max-age=31536000, immutable`, with Cloudflare "cache everything".
  Files under their hash can never be served wrong (Security 4).
- **Upload order:** objects first, then lists, then `release.json` **last**, uploaded under a temporary name and
  renamed. Keep the objects of at least the last few releases, for clients mid-update and for rollback.
- **No challenges:** exempt `/files/update/` from Browser Integrity Check, Bot Fight Mode and challenges. A missing
  file should answer a plain 404, never a redirect elsewhere.
- **Content types:** `application/json` for JSON, `application/octet-stream` for objects. HTTPS only.

### 1.12 Windows and Android

Android updates **work beside D57**, with these rules (R1 §7; R7 §5.4):
1. **Where:** Lua and data in `files/game_data/` (the work dir). It is app-private, so no permission is needed. Files
   written there last until the next APK, because D57 wipes `game_data` on a new version code.
2. **Never** write, delete or "repair" `game_data/lunaris-version.txt`. A wrong value means D57 wipes at every start,
   or never.
3. **Update state** lives inside `game_data`, so it is wiped together with it. The APK ships its own baseline
   (`installed.json`), so an APK with older data than the feed gets updated, and a newer one never goes backwards.
4. **No exe updates:** `updateExecutable` is a fatal exit on Android. **No restart** (§1.6). `minApk` tells the player
   that a new APK is out and points to the Downloads page.
5. **Variants:** the no-sounds APK skips the `sounds` component (D34).
6. **Space:** staging plus one rollback needs about 2x the changed files. Players already need 350-550 MB
   (`deploy\ltc\ANDROID.md:12-15`).
7. **HTTPS:**
   - The APK's OpenSSL looks for roots in `/etc/ssl`, which Android doesn't have, so every `https://` request through
     `HTTP.*` **probably fails, closed** (UNVERIFIED).
   - **This affects all of them:** login, updates, the login screen's info requests, news and hints.
   - **Lua-only fix to prove first:** LuaJIT FFI `setenv("SSL_CERT_FILE", <game_data>/cacert.pem, 1)` before the first
     request (UNVERIFIED; R1 §3.1; R5 §1a). If it fails, see D-18.
8. **Interrupted writes** are not healed by D57, because the version still matches. Our journal heals them.

### 1.13 Lua or C++, piece by piece

| Piece | Windows (our exe) | Android (release library) |
|---|---|---|
| Fetch, progress, retries | Lua (`HTTP.*`) | Lua |
| HTTPS trust | **C++ C2** (our CA bundle for `g_http`) | Lua FFI `SSL_CERT_FILE` (UNVERIFIED) |
| Size cap while downloading | **C++ C3** | Lua time watchdog; tracked risk |
| Signature | Lua with OpenSSL (`encryptRsa`) | same |
| SHA-256, staging, journal, Repair | Lua | Lua |
| Rename | Lua FFI `MoveFileExW` | Lua `os.rename` |
| Exe swap and relaunch | Lua (FFI rename + `spawnProcess`) | none: a new APK |
| Safety against C++ throws | **C++ C1** | Lua guards (C1-style) |

### 1.14 Time budget (Security: "the checks take a blink")

| Moment | Work | Cost |
|---|---|---|
| Every start | one small HTTPS request, one RSA verify, SHA-256 of a few KB | network round trip (capped at about 5 s); verify well under 1 ms (estimate) |
| An update | download and hash only the changed files (OpenSSL in C++) | size-bound; in-memory SHA-256 2.1 GB/s here (R1 §8) |
| Repair | re-hash every installed file | 1-5 s estimated (UNVERIFIED), with progress |

The launch suite measures all three.

---

## 2. B. What's New: one changelog source

**Recommended: `setup/releases.json`.** It is one file for every release players notice, in plain player words
(R6 §3.3):
```json
{ "format": 1, "releases": [ { "id": "2026-11-14-beta", "version": "1.0.0", "date": "2026-11-14",
  "title": "The Beta Opens", "intro": "One or two short, plain sentences.",
  "sections": [ { "kind": "added", "items": [ { "key": "whats-new-screen", "area": "Client",
                  "text": "A What's New screen shows what changed after each update." } ] } ],
  "link": "/change-log?area=client" } ] }
```

**Rules checked by the release step** (the build stops on a violation):
- **Kinds:** `kind` is one of added, changed, fixed or removed. These are the website's own types
  (`setup/myaac-bootstrap.php:695`). The client shows them as New, Changed, Fixed and Removed (Title Case).
- **Areas:** `area` must be one of the website's 12 areas (`website/plugins/lunaris-site/lib/Changelog.php:17-46`).
- **Text:** plain, one fact, **160 letters or fewer**, with no markup and no URLs: `<`, `>`, `&#` and `http` are
  refused.
- **Links:** `link`, if present, is a same-site path that the client turns into our website's address. Links open only
  our website (brief B).
- **Order and size:** newest first, with unique keys and about 12 items or fewer per release, so it fits one phone
  screen.

**How it reaches the client:**
- The release step puts the newest 5 releases inside the **signed** payload (`notes`, §1.2), so the client never shows
  unsigned text.
- The client remembers the last release it showed (`lunaris-whats-new-seen`). It shows What's New once per new id, and
  from a What's New button on the login screen afterwards.
- During an update the same panel shows "what's coming" beside the progress bar. These notes are already verified,
  because they arrive in the payload.

**How it reaches the website** (the website chat's): the bootstrap seeds each item **once** into `myaac_changelog`:
- `body` is `"[<area>] <text>"`;
- `type` comes from `kind`;
- `where` is 2 for the Website area, otherwise 1;
- `date` is the release date at 12:00;
- the seed key is `rel-<id>-<key>`.

This uses the same loop as `setup/myaac-bootstrap.php:691-706`. `setup/changelog-entries.php` (96 rows, already
seeded) stays as the frozen pre-launch history (R6 §3.1).

**Alternative:** add a `release` field to `setup/changelog-entries.php` and export JSON with PHP at build time. That
file has no titles, intros or sections, and the client build would then depend on PHP (R6 §3.3 B).

**RubinOT does it with two unsigned JSON feeds** (client and server), a stored `patchNote` counter and a blinking
changelog button. Their site and client share one source, but their version labels disagree: 4.063, 4.088 and
`7feb30df` (R2 §5.3, §1.9). **Lesson:** one version label everywhere. Ours is the release `label`, and the Options
footer shows it.

**The screen** (brief B; R6 §3.4, §4):
- **Look:** our theme (the login painting, the gold logo, parchment or navy cards as in D49), dated entries, older ones
  a page back, and Continue.
- **Size:** taken from `rootWidget:getSize()`, as the wheel does. Check it at 1280x800, 1020x644, the phone at 1066x480
  and the emulator at 1509x720. Before the HUD scale applies, the emulator is 864x412 UI px.
- **Text:** pre-wrapped with a measuring label, because label word-wrap cuts the last word.
- **Touch:** buttons of 36-40 UI px or more on phones, acting on release (the wheel's `U.onTap`).

---

## 3. C. Launch screen

### 3.1 What OTClient can draw, and when (R6 §1.1; R5 §1e)

- **The window is created hidden** before `init.lua` (`graphicalapplication.cpp:60-61`; Win32 `SW_HIDE` with a
  **white** class brush, `win32window.cpp:290, 321`). It is shown only in `g_app.run()`, after `init.lua` returns
  (`graphicalapplication.cpp:182-195`).
- **Nothing can be drawn while `init.lua` runs.** Window calls made from `startup.lua` are only queued.
- **After `run()` starts,** a Lua-thread poll and the UI render alternate. An event added inside an event runs in the
  **next** poll (`eventdispatcher.cpp:53-60, 129-144, 199-217`), so `addEvent(nextStep)` gives one step per frame.
  `deferEvent` does not.
- **One long synchronous step freezes the picture.** The window stays responsive but nothing moves.
- **Correction (verified here).** Report 1 §1.1 says modules up to priority 999 (client, client_entergame,
  game_interface) load before the updater block. They don't. `autoLoadModules(999)` at `init.lua:146` loads **nothing
  today**: no `.otmod` has an autoload priority of 999 or less. The only priorities are 1000 (game_healthcircle), 1200
  (our two modules and game_proficiency) and the 9999 default. `client` and `game_interface` load inside
  `loadModules()` (`init.lua:149-160`), which is after the updater block (`:172-176`). R6 §1.3 is right.
  - So the modules to step through are `client`'s and `game_interface`'s **load-later lists**, not a priority queue
    (this also corrects the queue in R5 §1e).
- **Android:**
  - The surface belongs to the Activity. Until `run()` draws, the screen shows `Theme.Otclient`, a light AppCompat
    theme (UNVERIFIED by eye).
  - The first start after install or update unzips `data.zip` (136 MB, or 228 MB with sounds) before anything.
  - Every start sleeps 250 ms (D57's smali).
  - The UI starts at system density (864x412 UI px on the emulator), and Options applies the 1.5x HUD scale after a
    250 ms debounce (R6 §1.2).

### 3.2 How to build it (Lua only; R6 §1.5, R5 §1e)

- **A. In `init.lua`** (a checked `Edit-Text` in `build-ltc.ps1`):
  - set `g_app.hasUpdater = function() return true end`;
  - load corelib, gamelib, modulelib, startup and game_shaders as today, then `ensureModuleLoaded('client_launch')`
    (ours);
  - end with `return LunarisLaunch.start(loadModules)` (the updater's own pattern, `init.lua:172-176`);
  - drop OTClient's `modules/updater`.
- **B. Keep the order exactly.**
  - At build time, read the pristine `load-later` lists of `client.otmod` and `interface.otmod` and write
    `modules/client_launch/load_order.lua`. The build stops if upstream changed them.
  - Remove those two blocks from the stage, and load one entry per frame.
  - `Module::load` still loads dependencies itself.
  - Test builds self-check the true order by reversing `g_modules.getModules()`.
- **C. Hold events queued during loading.**
  - Wrap corelib's `addEvent`, `scheduleEvent` and `cycleEvent` **once**, returning proxies with `cancel`, `isExecuted`
    and `_callback`. Replay them in order after the last step.
  - Leave the wrappers as pass-throughs afterwards: `modulelib/controller.lua:494` compares `scheduleEvent` by
    identity.
  - Without this, `client_options`' `setup` would run before `game_interface` exists, and no option would apply
    (`options.lua:194-195, 318`; R3 §2.1).
  - `deferEvent` and C++ callbacks still run between steps. Log them in test builds.
- **D. End of loading:** release the held events, `signalcall(g_app.onUpdateFinished, g_app)` **once**, and fade out.
  The login screen under it uses the same painting texture (cached by path), so the hand-off is seamless.
- **E. During loading,** raise the overlay after every step: `EnterGame.init` shows the login window as soon as the
  app is running (`entergame.lua:328-330`).
- **F.** Log `g_clock.realMillis()` per step in test builds. `millis()` is stale during `init.lua`.
- **G. Hitch control:** give `client_entergame`'s 15.11 game-file load its own step. This is the heaviest single step
  (`entergame.lua:985-990`, `game_things/things.lua:44-110`). Show "Loading the Game Files..." before it.
- **H. Android:** apply the saved HUD scale first with Options' formula, `max(v/2 + 0.5, 1)` (`data_options.lua:475-487`).
- **I. Fallback:** call the kept one-shot `loadModules()` in one event (the upstream path), then the same
  `onUpdateFinished`.

**Safest first version:** A, D and E with the one-shot `loadModules()`. The art appears at once, pauses about 0.85 s
here, then the login screen shows. Add B, C and G after measuring.

**Is C++ needed?** Not for the feature; R6 §1.6 and R5 §1e agree. Only for:
- a splash **before** `init.lua` returns on Windows: a native layered popup on its own thread, about 200-300 lines
  (estimate), which gives RubinOT's "floating over the desktop" look;
- motion during a long synchronous step.

Recommendation: not now. Measure first (§3.3).

**Android** can cover the pre-`init.lua` gap with a theme splash: resources only, through apktool, a navy `#0e122c`
`windowBackground` with our moon, plus `values-v31` splash attributes. That covers the 250 ms sleep, the unzip and
`init.lua` (R6 §1.6).

### 3.3 Start-up time: measured so far, and the plan (brief C)

| From | To | Result | Source |
|---|---|---|---|
| `init.lua`'s first log line | feasibility mod at priority 1500 | **665-834 ms**, 16 runs, median about 709 | R6 §2.1, `logs\otc-feasibility-*\otclient.log:1-3` |
| same | priority-9999 suite mod (nearly everything loaded) | **845-860 ms** | R6 §2.1 (Helper and wheel suite logs) |
| same (stock release, its rc file runs) | "Startup done" | **1.13 s** | R5 §1e, `otclient\4.1\win\otclient.log:1-4` |
| process start | `init.lua` | **not logged** | R6 §2.1 |
| `onRun` | first frame | **not logged** | R6 §2.1 |
| Android, any step | | **not logged with times** (logcat `-v brief`) | R6 §2.1 |

The 15.11 game files (appearances 4.7 MB, staticdata, proficiencies, the sounds catalog) load **inside**
`client_entergame`'s init, which is inside `init.lua` (R6 §1.3, §2.2).

**The plan** (R6 §2.3): measure "before" first, before any change.
- **Process start:** `Start-Process -PassThru`, then `$p.StartTime`.
- **Window visible:** poll `MainWindowHandle` every 10 ms.
- **Inside the client:** a probe test mod at priority 1 logs warnings, which are flushed at once, with
  `g_clock.realMillis()`. It covers the probe itself, every `ensureModuleLoaded` and `autoLoadModules`, `g_things`
  loads, `onRun` and the first Lua-thread poll.
- **Android:** `-TestMods`, `adb shell am start -W` and `logcat -v threadtime`.
- **Runs:** three each, on the PC and the emulator, before and after.

**Ways to load faster** (R6 §2.4, ranked; none decided):
1. Show the art first (the biggest felt gain).
2. Move the game-file load after the login screen shows. The Enter button waits until it is done.
3. Load the game modules after the login screen. This is the biggest saving in theory, but higher risk.
4. Android: replace the 250 ms sleep with a poll (UNVERIFIED that a readable flag exists), and ship a painting of
   1920 px or less.
5. Small items: drop `game_shop/serverSIDE` (a 142 KB server script shipped in the client), and fix the `rc.lua` name
   (`lunarisclientrc.lua` never runs).

### 3.4 The art (stop point D-2)

| # | Option | Cost | Notes |
|---|---|---|---|
| 1 | **Moonrise over the login painting** (recommended) | no new art; about 2.3 MiB extra textures | Slow push-in on the painting, the gold logo fading in, a halo breathing over the painting's moon (moon-512), rising embers and a thin gold progress line. It ends exactly as the login screen. |
| 2 | The website's night | no new art; about +15 MiB textures | The painted scene, our moon with glow and fog, and twinkling stars, converted to PNG at build time (the client can't load WebP). Matches D61. |
| 3 | A "Launching" card | about 2 MiB | Navy, a turning and breathing moon, the logo and a "Launching..." pill. The best first frame on phones; can come before option 1. |
| 4 | New Weave art | a quote and the owner's OK per run (memory note `ai-art-weave`) | Separate layers for real parallax, or a floating-splash composition. |

- **Phones:** the 2560x1440 painting is a 14.1 MiB texture, above OpenGL ES 3.0's guaranteed 2048 px. Ship a phone
  variant of 1920 px or less (R6 §6.4).
- **Animation:** `setOpacity`, `setRotation`, image clipping and particles are bound and cheap. Avoid APNG on phones
  (R6 §6.2).
- **A splash floating over the desktop** like RubinOT's needs the native C++ window (§3.2). Options 1-3 are pure Lua.
- RubinOT's splash is `splash.dll`: an animated GIF (15 MB) on a layered window, shown on its own thread for about
  10-13 s (R2 §2).

---

## 4. D. Options

### 4.1 Facts that drive the list

**Real Tibia 15.11** (R3 §1; from the Standard Client on this PC: `client\bin\client.exe` page classes,
`client.en.qm` English strings, `clientoptions.json`; plus TibiaWiki and CipSoft news):
- **Misc. > Gameplay:** Allow All to Inspect Me, Auto Chase Off, and **Quick Loot Nearby Corpses**.
- **Misc.:** Ask Before Buying Products, Ask Before Stowing Container Content, Ask Before Sorting Nested Containers,
  Ask Before Moving Contents of Nested Containers, Stay Logged In for Session, Optimise Connection Stability, Quick
  Login, and Use Alternate Font Renderer.
- **Not CipSoft's:** Smart Walk, Dash Walk, Show Spell Preview Tooltips, Repair Minimap, ExitLag and the clip
  recorder.

**RubinOT's client** is an OTClient-family fork. Its UI is rewritten in C++, and its `config.otml` carries OTClient and
OTCv8 keys. Its labels and (i) texts sit in encrypted data (UNVERIFIED wording) (R2 §1.1, §3).

**Our window today** (R3 §2):
- **Only one button:** Ok. Changes apply at once, and there is no per-page Reset.
- **(i) help is a hover tooltip,** which fails by touch.
- **Commented out:** Misc.'s GamePlay and Screenshots pages, and Sound's two extra pages (**verified here**:
  `deploy\out\LunarisClient\modules\client_options\options.lua:59-76`). R2 listed them as live; R3 is right.
- **Dead or fake entries:**
  - "Client user features profile";
  - "Show Expiry On Unused Items";
  - two HUD checkboxes with no id;
  - "Async texture loading", forced on for 15.11;
  - a duplicated "Allow auto chase override" (two widgets, one can go stale).
- **Clear Cache** runs `g_settings.clear()` and restarts **without asking**. That wipes every option, the Helper,
  hotkey presets and the remembered login (`styles\misc\help.otui:36-47`).
- **Action Bars:** "Clear Right Bar 3" clears bar 7, and the Reset button reuses its id
  (`actionbars.otui:328-347`).

### 4.2 Must-fix before any walking option: the phone joystick floods the server

**Verified here:**
- `modules\game_joystick\joystick.lua:103-153` reschedules itself **every 20 ms** while the finger is down and calls
  the move listener each time.
- The listener is `g_game.walk(dir)` (`modules\game_walk\walk.lua:272`), which bypasses `walk.lua`'s own
  `player:canWalk()` gate (`walk.lua:100-103`).
- 4.1's C++ `Game::walk` checks only `canPerformGameAction()`, and `forceWalk` sends a packet on every call
  (`src/client/game.cpp:671-753` at 4.1).

The result is about **50 walk packets a second** against `maxPacketsPerSecond = 25`, so the player is kicked after
about a second (R3 §4e). An OTLand report (Sep 2026) describes the same kick, and OTClient main still has it.

**Fix:** a Lua diff that routes the joystick through `walk.lua`'s gated `walk(dir)`. Test it on the emulator with a
packet count.

### 4.3 The recommended window (stop point D-3; pictures of the new window come in Phase 2)

Rules applied (R3 §6):
- Optional-PvP and no bot features (D6, and the Helper's limits D43, D46-D48);
- plain player words, with phones first-class;
- **every shown option works end to end;**
- privacy options start private, and Ask Before Buying starts on (Security 15).

**Work:** S = Lua only; M = Lua on both client and server, or a new window; L = engine C++.

**Controls** (pages: Controls, General Hotkeys)

| Option (player label) | Verdict | Why | Work | Default |
|---|---|---|---|---|
| Mouse Preset: Regular / Classic / Left Smart-Click | Keep (renamed) | real Tibia's same choice; works | none | Regular on PC, Classic on phones |
| Loot Click: Right / Shift+Right / Left | Keep | works (Classic only) | none | Right |
| Smart Walking | Keep; hide on phones | OTClient's: two arrows walk diagonally; the server checks every step | S | Off |
| Always Turn When Walking Into a Wall | **Add** (should) | real Tibia 14.00; today a blocked step does nothing | S: turn on a blocked step, throttled | On |
| Dash Walking | **Later** (could) | latency smoothing for fast characters; desync risk; must keep one step in flight | S + packet-rate test | Off |
| Ctrl Drags Whole Stacks; Enter Turns Chat Off | Keep, relabel | work | wording | as today |
| Walk delays after turn / teleport / floor change | Keep under "Advanced"; fix two label slips | work (`general.otui:199, 217`) | S | 100 / 50 / 50 |
| Hotkey delay + Hotkeys Manager | Leave out (hide) | the old hotkey window duplicates General Hotkeys and the action bars | S | n/a |
| Show connection ping | Move to Interface | a display option | S | Off |
| General Hotkeys (presets, chat mode, auto-switch, search, Reset) | Keep | works; the table stays hidden on phones | none | as today |

**Interface** (pages: Interface, HUD, Console, Action Bars, HP/MP Circle, Control Buttons): keep every working entry.
Leave out:
- "Show Expiry On Unused Items" (dead);
- the two unnamed HUD boxes (fake).

Fix Action Bars' "Clear Right Bar 3" and its duplicate id.

**Graphics** (pages: Graphics, Effects):
- keep all working entries;
- leave out "Async texture loading" (forced on for 15.11, `data_options.lua:460-474`);
- later, a "Graphics Engine: OpenGL / DirectX" row (F, §5.2).

**Sound:** keep. Later (could): port main's Battle Sounds and UI Sounds pages.

**Misc.** (pages: Misc., Gameplay, Screenshots, Help)

| Option | Verdict | Why | Work | Default |
|---|---|---|---|---|
| Ask Before Buying Products | **Add** | real Tibia option; our store always asks today (`game_store.lua:1062-1136`) | S: off skips the dialog | **On** |
| Ask Before Stowing Container Content | **Add** | real Tibia option; our client stows at once today (`gameinterface.lua:944-959`) | S: a Yes/No card (also for "Stow all items of this type") | **On** |
| Stay Logged In for Session | **Add** | real Tibia option, on by default since 11.00; OTClient acts as "always on" today | S: off = forget the session on a deliberate logout, never on a lost connection | **On** (memory only) |
| Remember Me on This Device (on the login screen) + Forget This Device (in Misc.) | **Add** with the token work (§7, item 11) | replaces Remember Password; name: D-9 | M (login server + client) | Off |
| Reset All Options | **Add**; replaces Clear Cache | real Tibia has it; Clear Cache wipes everything | S: asks first; keeps hotkeys and the Helper | n/a |
| Helper Settings... (a link) | **Add** | don't duplicate the Helper's own settings (R3 §3) | S | n/a |
| Optimise Connection Stability | Leave out; track | needs relay hosts; a toggle would be fake | later: `g_proxy` + relays + engine real-IP work | n/a |
| Quick Login (CipSoft's meaning: a faster start) | Leave out | already always on for 15.11 | none | n/a |
| ExitLag Debug Config | Not ours (§4.4) | | | n/a |
| Repair Minimap | Later | needs the whole-world map (D44 todo) | M with that work | n/a |
| Client user features profile | Leave out | dead | S | n/a |

**Gameplay**

| Option | Verdict | Why | Work | Default |
|---|---|---|---|---|
| Allow All to Inspect Me | **Only after the engine work (D-4)**; until then hide "Inspect" on players | today nobody can inspect anyone (§4.4) | L | **Off** |
| Auto Chase Off | Keep: move here, rename, one widget | today's "Allow auto chase override" (twice) | S | On |
| Quick Loot Nearby Corpses | **Add** | real 15.11 option; server ready | S | **On** |
| Auto Loot: Off / Monsters / Monsters and Bosses | **Add** | our server's opt-in feature, now hidden behind `!autoloot` | M (server Lua state by extended opcode + client) | **Off** |
| Who Can Find Me With Exiva... (button) | **Add** | Optional-PvP privacy; the window and server rules already exist | S | server defaults |
| Show Spell Preview Tooltips | Change to a later "Spell Area in Tooltips" (could) | RubinOT-only, meaning unknown | M | n/a |

**Screenshots:** keep and fix:
- show it at the login screen too, not only in game;
- a saved false reads back as true for five events (`screenshot.lua:71`);
- 9 events never fire on our server: hide them, or send them from the datapack;
- add a "Take Screenshot" key;
- "Open Folder" on PC only.

Master switch Off. Files stay local and are never uploaded (Security 15).

**Recordings:** only as D-5 decides. Recommended: a page of Game Bar guidance cards (§4.4).

**Help:**
- Wiki and Info get real targets;
- a What's New button;
- Change Language hidden (D-11).

**Footer:** Version `<label>`, **Repair Files**, Reset Page and Ok.
- Keep instant apply: there is no fake Cancel, and it fits phones. RubinOT has Ok, Apply and Cancel (R2 §3.0).

**Every option:**
- (i) opens **our own card**: tap on phones, tap or hover on PC. It is built on the wheel's `U.showCard`/`WheelTooltip`
  (R6 §4.5).
- Each value is kept in the settings and takes effect without a restart where possible.
- Reset restores the stored defaults: keep a copy of each default from `data_options` before loading saved values
  (R3 §6.2).

**Character list** (R3 §5; R6 §5c):
- **Sorting already exists** in 4.1: click a column header; it is saved. `CLIENT-PLAN.md:50`'s "no sorting" is out of
  date.
- **Default:** Level, descending, as at RubinOT, set on first start with `g_settings.setDefault`.
- **Pins:** pinned characters stay on top in every column except Level (`characterlist.lua:296`). Decide whether pins
  also win in level order (D-3).
- **The "Open PvP" label** is finding (c), §6.

### 4.4 Answers to the brief's questions

- **Allow All to Inspect Me.**
  - **Real Tibia:** since 11.10 (7 Feb 2017), Misc. > Gameplay, default off. Without it a player must ask, and you
    allow, invite or revoke per player (R3 §1.3).
  - **Canary has no handler for packet 0xCE** (verified here: `protocolgame.cpp:1459-1467` goes 0xCC, 0xCD, 0xCF). It
    refuses every other character's data ("For now allow viewing only our character", `game.cpp:9508-9514`). Its
    inspection writer only sends your own gear (`protocolgame.cpp:4224-4340`).
  - **So nobody can inspect anyone today.** The client's "Inspect" on any creature silently does nothing.
  - **To build it,** an engine diff (E-e, §8):
    - parse 0xCE with size checks;
    - store the permission server-side, default private;
    - check range and rate;
    - send 0x76 type 1 built from the **target's** inventory;
    - refuse with a plain message otherwise.
  - **Two things are UNVERIFIED and must be captured from the Standard Client first:** the 15.11 state values of
    0xCE/0x77 (only a 2017 forum post exists), and how the Standard Client sends "allow all". The Lunaris Client would
    use an extended opcode, and the Standard Client stays private by default (R3 §4a; R5 §5).
- **Quick Loot.**
  - **The packet:** 0x8F with variant 0 (this corpse), 1 (every corpse on that field) or 2 (the 3x3 fields around
    you).
  - **The server enforces everything:**
    - the action exhaust, and walking to far corpses;
    - premium for remote containers (`freePremium = true` here);
    - loot rights (the owner or their party; no unique or action-id corpses);
    - the accepted/skipped filter;
    - up to 30 corpses (`quickLootMaxCorpses`). "Nearby" caps 30 **in total**, where CipSoft's text says 30 per
      field (R3 §4b).
  - **4.1 today:** always sends variant 1, and Alt+Q sends variant 2. RubinOT's label "Quick Loot All Corpses" is the
    12.66 name; 15.11 calls it "Quick Loot Nearby Corpses" (R3 §1.3, correcting R2 §3.2).
  - **Mapping:** on sends variant 2, off sends variant 0. What the Standard Client sends for a corpse farther than one
    tile is UNVERIFIED, so capture it and match it (it may be variant 1).
- **Smart Walk:** OTClient's, keyboard only, and the server checks every step. Keep it, and hide it on phones.
- **Dash Walk:**
  - It was in the original OTClient and removed in Redemption.
  - Two Lua routes are described: `g_game.setWalkMaxSteps(2)` (R2 §3.2), or sending the next step when
    `stepTicksLeft <= max(stepDuration - ping, 30 ms)` (R3 §6.2). Both must keep one step in flight.
  - Some players call it an exploit, so word it as smoothing.
  - Recommended **later**, after a packet-rate test (Security 14).
- **Auto Chase Off:** this is OTClient's `autoChaseOverride` (default true). A manual step while attacking in Chase
  mode switches to Stand, sending one 0xA0 only on change. No server work (R3 §4c).
- **Show Spell Preview Tooltips:** RubinOT-only, and its meaning is UNVERIFIED. Our nearest is "Show Action Button
  Tooltip". Later, a "Spell Area in Tooltips" from the Helper's spell data.
- **Ask Before Buying / Stowing:** client-only dialogs (§4.3). The stash server throttles at 500 ms and needs premium,
  ownership and 1 tile (`game.cpp:5406-5445`).
- **Stay Logged In for Session / Quick Login:** see §7, items 10-12. In real Tibia, "Quick Login" means a faster start;
  ours is a device token, and its name is D-9.
- **Optimise Connection Stability:**
  - **In CipSoft's client:** added 2017, with CipSoft-run routing (the mechanism is not public: UNVERIFIED).
  - **In OTClient:** the `g_proxy` relay client exists, but it needs relay hosts plus engine work so the server sees
    real client IPs.
  - TCP_NODELAY is already set. **Leave it out and track it** (R3 §1.3; R5 §1g).
- **Repair Minimap:** not CipSoft's. RubinOT re-installs a 90 MB whole-world map (UNVERIFIED). Ours waits for the D44
  world map, and must keep the player's marks.
- **The clip recorder** (D-5; R5 §4; R2 §4):
  - **(a) Built into our client.**
    - **How:** frames read back with PBOs after drawing, encoded by Windows Media Foundation's H.264 MFT (hardware
      NVENC, Quick Sync or AMF when present), and kept in a ring of encoded packets (3 min at 1080p30 is about
      135-180 MB of RAM).
    - **Cost:** 3-6 weeks for Windows only (estimate), with driver-crash risk and 2-10% GPU/CPU while recording.
      Android would be a separate project needing a native rebuild.
    - **Licence:** none with Media Foundation. With FFmpeg instead: LGPL, so DLLs, source and notices, 20-60 MB, and no
      x264 (GPL).
    - **RubinOT's recorder** links FFmpeg n7.1 statically with no notice found (R2 §4.4).
  - **(b) Windows Game Bar "Record what happened":** Win+Alt+G saves the last 15 s to 10 min. It is off by default and
    needs "Remember this is a game". We show Lua guidance cards and a button that opens `ms-settings:gaming-gamedvr`
    (`g_platform.openDir`, UNVERIFIED). Zero risk and zero licence. Windows only, and it must be tried once with our
    OpenGL and DirectX windows (UNVERIFIED).
  - **(c) OBS replay buffer:** GPL, a separate program; advanced users only.
  - **(d) NVIDIA Instant Replay / AMD ReLive cards,** picked by `g_graphics.getVendor()`.
  - **(e) Android:** only the system's Screen Record (no "last N minutes"), so a help card.
  - **Recommended:** (b) with (d), (c) and (e) as cards.
- **ExitLag: not ours.**
  - It is a commercial routing SDK (Skowsand Tecnologia) that needs a business contract.
  - Its closed DLLs hook the client's sockets and send all player traffic through a third party, which needs a privacy
    notice and a processor agreement.
  - It adds unsigned DLLs and more antivirus surface.
  - Our host choice is the first lever for ping, and OTClient's own `g_proxy` relays are the open route if we ever run
    relays (R2 §6).
  - RubinOT's "ExitLag Debug Config Enabled" very likely toggles the SDK's debug logs (UNVERIFIED).

### 4.5 Server rules for options (Security 13-14)

- **Quick loot, chase and stash** are already checked by the server (§4.4).
- **Inspection,** if built, is the server's to enforce (E-e).
- **New client-to-server messages** (inspection permission, auto-loot state) need a handler with size and rate checks.
  **No client-to-server extended opcode handler is active today:** `#extended_opcode.lua` is disabled by its leading
  `#` (R3 §4e).
- **Our wheel suite was kicked by the 25 packets/s limit right after a login** (`logs\wheel-suite-20261004-*`; cause not
  analysed, UNVERIFIED). Measure the login burst before adding anything sent at login.
- **Reconnect:** a fixed 2.5 s today (`characterlist.lua:1067-1086`). Add backoff with jitter, and never undo an idle
  or GM logout.

---

## 5. E. Installer and code signing; F. DirectX

### 5.1 E. Installer: Inno Setup 6.7.3 (R7 §2)

**Per user, no admin:**
- `PrivilegesRequired=lowest` with no override, so `{autopf}` = `%LOCALAPPDATA%\Programs` and the folder is
  `%LOCALAPPDATA%\Programs\LunarisOT`;
- the uninstall entry goes in HKCU, with no UAC prompt;
- `DisableDirPage=yes`, and a fixed `AppId` GUID that never changes;
- `InitializeSetup` asks players who chose "Run as administrator" to run Setup normally.

**Shortcuts:**
- Start menu, plus an optional desktop shortcut, with `WorkingDir: {app}` (OTClient looks for `init.lua` in the
  current folder first);
- our moon `.ico`;
- "Launch" at the end through `[Run] postinstall`.

**Upgrades:**
- `[InstallDelete]` clears `modules` and `mods` before copying, because OTClient autoloads every module folder;
- `ignoreversion` on every file.

**Settings survive.** They live in `%APPDATA%\lunarisot\lunarisclient\lunarisclient\`, which the uninstaller never
touches. An optional "Also delete your settings, hotkeys, minimap and screenshots?" question defaults to No.
`[UninstallDelete]` covers the log, the updater's folders, and `LunarisClient-*.exe` leftovers.

**A running client:** `CloseApplications=yes` (Restart Manager). OTClient answers only `WM_CLOSE`, so at the login
screen it closes. In game it asks to confirm, so Setup says it could not close the client and the player logs out
first (UNVERIFIED). `AppMutex` would need `CreateMutex` in our exe (optional).

**Signing:**
- `SignTool` plus `SignedUninstaller=yes`, which signs Setup, the uninstaller and their temporary self-copies, as Smart
  App Control needs;
- `Flags: signcheck` on the exe, so an unsigned exe can't be packed.

**Form (D-14):**
- one signed single-file `LunarisOT-Setup.exe` of about 240 MB: RubinOT ships a 356.5 MB Inno file; SHA-256 of our
  239.8 MiB zip took 222-281 ms here;
- or a small web bootstrapper.

The updater brings old installs forward, so Setup can stay unchanged for months and collect SmartScreen reputation.

**Licence:** free for any use. Commercial users above $5,000 a year are asked (not required) to buy $155 once (D-13).

### 5.2 Code signing (stop point D-6; prices on the vendors' pages on 2026-10-04, without tax; R7 §1)

**Today:** our exe is OTClient's release exe, byte for byte (SHA-256 `0BE63D4C...8FDB`): unsigned, with no version
resource, in a 251,475,245-byte zip.
- **SmartScreen** warns "Unknown publisher".
- **Smart App Control** blocks unsigned, unknown code at **every** launch: exe, dll, temporary installer copies and
  uninstallers. It has no per-app exception (R7 §1(d)).
- **The updater makes signing a hard gate.** Any exe it delivers unsigned would stop the client on those PCs.

| Option | Name shown to players | Price | Notes |
|---|---|---|---|
| **Microsoft Artifact Signing** (formerly Trusted Signing), Basic, Individual (recommended) | the owner's **legal name** + city/state/country (a DBA can't be shown) | **$9.99/month = $119.88/year** | individuals in the **USA or Canada** only (owner to confirm residency: assumed, UNVERIFIED); 5,000 signatures/month; no token; 72-hour certificates, so always timestamp; identity check **1-20 business days**; Microsoft's preferred path for Smart App Control |
| Sectigo OV via SSL2Buy, issued to a **registered DBA "LunarisOT"** | "LunarisOT" | **$340 first year** ($300 + $40 token, US); $715 for 3 years incl. token (about $238/year) | needs a county/state DBA filing and a publicly listed business phone/e-mail (UNVERIFIED that Sectigo accepts a US sole-proprietor DBA); yearly reissue (460-day maximum since 2026-03-01) |
| SSL.com IV | personal name | $129/year + eSigner ($15/month) or a YubiKey ($249-379) | |
| Certum Standard (cloud) | person and/or organisation | from €209 | Certum's Open Source tier (€49) forbids commercial use |
| DigiCert / GlobalSign | organisation | $528+/year / $529+/year | GlobalSign: organisations only |
| Any EV | | 2-6x the price | **no SmartScreen benefit since 2024** |

**How SmartScreen and signing work for us:**
- **Reputation** is built per file hash and per publisher, over weeks and hundreds of clean installs. There is no way
  to submit for it.
- **Sign beta builds (14-30 Nov) with the final identity,** so reputation builds before launch on 12 Dec. Changing
  identity later resets it.
- **Mark of the Web:** only `Setup.exe` carries it. Files our updater writes don't, so SmartScreen doesn't prompt for
  them, but Smart App Control and Defender still check them.
- **What to sign:** `LunarisClient.exe` (and `LunarisClientDX.exe`) before hashing them into the manifest, plus Setup,
  the uninstaller and its self-copies (Security 17).
- **What not to sign:** Lua, data, `cacert.pem`. Their integrity comes from the signed manifest.
- **The Standard Client:** CipSoft's patched exe already has a broken CipSoft signature (`HashMismatch`). Signing it
  would put our name on CipSoft's program, so it stays an existing finding.
- **Tooling:** `signtool` is already here (`C:\Program Files (x86)\Windows Kits\10\bin\10.0.26100.0\x64\signtool.exe`).
  Artifact Signing also needs its Client Tools, .NET 8 and an `az login` (downloads, D-7). A verify gate after signing
  stops the build on failure.

**Antivirus false positives** (R7 §4):
- sign everything with one identity, and keep files stable;
- no packers, obfuscation or asset encryption;
- the updater writes into our own folder, verifies before writing, and never elevates;
- on a detection, submit to Microsoft's portal as "Software developer";
- **never** tell players to turn antivirus off or add exclusions (Security 16).

**Android** (R7 §5):
- **Developer verification** is live since **2026-09-30** in Brazil, Indonesia, Singapore and Thailand for installs
  from 7 participating stores. It goes **global in 2027** for apps on certified devices, from any source.
- **Registration** costs **$25 once** (personal ID), plus package registration with our key's SHA-256 (D-12).
- **What players see:** our APK asks only for INTERNET and storage, so Play Protect shows at most an "unknown app"
  prompt.
- **Whether website installs in the four countries are checked in 2026** is UNVERIFIED.

### 5.3 F. DirectX (R7 §3)

- **What it is:** OTClient 4.1's DirectX zip is one 24,591,872-byte exe with **ANGLE 2.1.7258 statically linked**
  (Direct3D 11). There are no extra DLLs. OTClient asks for OpenGL ES 3, so it needs a **D3D11 feature level 10_1 GPU**.
- **Known issues:** no open issue found. It helps where OpenGL is missing or broken ("GDI Generic", basic display
  adapters; the text of PR #1432, closed unmerged). Our `client.lua:36-40` already detects GDI Generic.
- **Ship it as an opt-in second exe, `LunarisClientDX.exe`, after our suites pass on it** (D-15). OpenGL stays the
  default.
- **Naming matters:** never `LunarisClient-dx.exe`, because `launchCorrect` would delete one of the two.
- **Shared data:** both exes share data, settings and the log.
- **It must have our C++ fixes.** It is built from the same solution's DirectX configuration, which **needs toolchain A**
  (D-7). The CMake route can't build ANGLE's DirectX (R5 §2.2). Shipping the release DX exe would lack C1-C3.
- **Remembering the choice without C++ (new here):**
  - the boot step in `init.lua`, before settings load, reads a small choice file in the write dir;
  - if it says DirectX and we are the OpenGL exe (`g_window.getPlatformType()` is "WIN32-WGL"), it spawns
    `LunarisClientDX.exe` from `getWorkDir()` and exits. The window is still hidden at that point, and the DX exe never
    hands back;
  - `g_app.exit()` inside `init.lua` is UNVERIFIED, so test it;
  - plus an installer shortcut "Lunaris Client (DirectX)" for PCs where OpenGL fails before `init.lua`.

  This replaces R7's "a few lines in `main.cpp`".
- **Both exes** go in the manifest, signed, and are swapped by renaming.

---

## 6. G. The five findings: causes and fixes (R6 §5)

- **(a) The Options' language picker opens no panel. Root cause UNVERIFIED.**
  - The same function works at first start, and the path resolves.
  - **A 5-minute probe:** run `modules.client_locales.createWindow()` with Options open through `login-shot.ps1 -Lua`
    and `phone.ps1 -Do lua`, and log the window's presence, visibility and index.
  - **Related, verified:**
    - Swedish never installs: `data/locales/sv.lua` lacks the `installLocale` line;
    - changing language reloads every module mid-session (`locales.lua:46-54`). Upstream once refused that online;
    - our own windows are English-only (D4).
  - **Fix:** hide the language control, including the first-start picker, until our windows are translated (D-11).
    If it is kept, route it through our own function: close Options, display the window by absolute path on the next
    frame, refuse in game, and add Swedish's line.
- **(b) A tooltip stays on screen on the phone. Root cause found.**
  - Corelib tooltips show and hide only on hover change (`tooltip.lua:63-98`), and a lifted finger never ends a hover:
    there is no move on `TOUCH_UP` (`androidwindow.cpp:261-285`).
  - **A second bug:** the edge test compares UI pixels with screen pixels (`tooltip.lua:15-16, 41-42`), so tooltips
    run off screen at a HUD scale above 1, on PC too.
  - **Fix** (new `deploy/ltc/fixes/corelib-tooltip-touch.diff`):
    - use `rootWidget:getSize()`;
    - on phones only, hide after 2.5 s or at the next press;
    - our own windows use our (i) card.
  - **Test:** tap, lift, gone within 2.6 s; the tooltip stays inside the root at 1.5x.
- **(c) The character list says "Open PvP". Root cause: the login server.**
  - The gRPC `World` message has no PvP field, so `pvptype` is always 0 (`login-server-src\src\api\models\world.go`,
    `login_service.proto`). The client's mapping is right (0 Open, 1 Optional, 2 Hardcore).
  - **Fix in our Go override:** right after `buildPayloadFromMessage`
    (`deploy\login-server-overrides\src\api\login.go:69`), set every world's `PvpType` from Canary's `worldType`
    ("no-pvp" gives 1).
  - Then a Go table test, a PATCHES row and `build-login-server.ps1`.
  - The Standard Client reads the same field, so it is fixed there too (its label UNVERIFIED by eye).
- **(d) Helper preset names break the settings file. Root cause found, and worse than tracked.**
  - The name becomes an OTML tag (`game_lunaris_helpers\settings.lua:390-453`), and the parser splits at the first
    `:`. A name with a colon loses the whole preset for good.
  - A name starting with `-` is read as a list item.
  - **A name starting with `#` or `//` is a comment.** As a character's first preset, it makes the **whole
    `config.otml` unreadable** ("invalid indentation depth"). The next save then **overwrites every client setting**:
    options, keys, saved logins, every character's Helper (`otmlparser.cpp:311-323`; `config.cpp:34-50`).
  - **Fix (Lua):** store names as values with a prefix (`name = "n:" .. name`), the wheel's pattern
    (`wheel_presets.lua:17-100`). Read the old format once and rewrite it.
  - **Test:** names `"Hunt: Dragons"`, `"#1"`, `"// x"`, `"-x"`, `"yes"`, `"123"`, `"~"`, `"[a, b]"` and `"http://x"`
    survive a restart.
  - **Fix this early:** it is small and protects every setting.
- **(e) The Helper's auto-skinning misses one-hit kills. Root cause found.**
  - `watchKills` notes the target only by polling every 100 ms (`engine.lua:656-676`). A monster attacked and killed
    between two polls is forgotten: the client cancels the attack on removal, and the Helper's own `autoTarget` runs
    after `watchKills` in the same tick.
  - **Fix:** event hooks `onAttackingCreatureChange` and `Creature.onDeath`, which record the kill spot while the corpse
    still stands there. Keep polling as a backup.
  - **Test:** the Helper suite kills a 1-HP monster within one tick and asserts the use-with.

**Side findings for the tracker** (R6 §7; R3 §7; R1 §9; R2 §4.4):
- `otclientrc.lua` never runs (name mismatch);
- `ANDROID.md:20-23` describes the unpacking wrongly;
- OTClient's unsigned `modules/updater` still ships;
- a server script ships in the client;
- the white window brush can flash;
- "Remember Email" also saves the password;
- the HTTP login always sends `stayloggedin: true`;
- the container menu's "Move to Obtain Containers" is a no-op;
- **no third-party licence notices ship, and OpenAL Soft (LGPL) is statically linked** (D-16).

---

## 7. Security plan, mapped to the brief's Security 1-19

**Updates**

1. **Sign on the owner's PC; the web only hosts.**
   - **How it's met:**
     - the release step signs with .NET, using the key in `%USERPROFILE%\LunarisOT-signing`: never in git, never on the
       VPS or website, never printed;
     - the client trusts "stable-a" and the spare "stable-b", whose private half stays offline;
     - test builds trust only "test";
     - rotation is a signed update that ships a new `keys.lua` (§1.2).
   - **Gaps:**
     - **a leaked in-use key is used before we notice:** players who update in that window run the attacker's code.
       Mitigations: the key never leaves the PC, the owner watches the published serial, and the spare is used to cut
       the leaked key at once;
     - **storage:** store the private key encrypted (DPAPI or a password) and back it up like the APK key. Steps go in
       the owner's to-do at the end.
2. **The signature protects players; HTTPS is a second layer.**
   - **How it's met:**
     - RSA-3072 PKCS#1 v1.5 SHA-256, verified in Lua with OpenSSL (§1.3);
     - HTTPS verification:
       - **Windows:** C2 makes `g_http` trust our CA bundle;
       - **Android:** the FFI `SSL_CERT_FILE` trick (UNVERIFIED);
     - for updates, a hostile Wi-Fi can only block them, never change them;
     - for logins, verified TLS with no plain-HTTP retry.
   - **Gap:** Android depends on the emulator test (D-18).
   - **Simpler but as safe:** one Lua verify route on both platforms instead of a Windows-only C++ binding (§1.3).
3. **SHA-256 for every file** before anything is replaced.
   - **How it's met:** `fileSha256('/downloads/<key>')` after download, and `fileSha256InWorkDir` after staging and
     after the swap. CRC32 is never used for safety.
4. **The manifest.**
   - **How it's met:**
     - the serial only grows, and an older serial is refused;
     - it carries the version label, date, notes, and per-file path, size and SHA-256;
     - files are stored under their hash and cached forever; the small `release.json` is never cached long;
     - upload order: objects, then lists, then `release.json` last.
   - **Simpler but as safe:** two levels (a signed release file plus hash-pinned lists) and one signed envelope (§1.2).
5. **Paths and sizes.**
   - **Path rules:**
     - only `/`-separated relative paths under a fixed list: root files (`LunarisClient.exe`, `LunarisClientDX.exe`,
       `init.lua`, `cacert.pem`, `LICENSES.txt`, `THIRD-PARTY-NOTICES.txt`) and the top folders `data/`, `modules/`
       and `mods/`;
     - refuse: empty or `.`/`..` segments, absolute paths, drive letters, `:`, `\`, NUL and control characters,
       Windows device names in any segment (CON, PRN, AUX, NUL, COM1-9, LPT1-9, with or without an extension),
       trailing dots or spaces, over-long paths, case-insensitive duplicates, and the protected names
       (`lunaris-version.txt`, the log, `.lunaris-update/`, `unins000.*`, `config.ini`);
     - PhysFS refuses `..`, `:` and `\` but **not** device names (R5 §1g).
   - **Size caps:** envelope 64 KiB or less; a list 8 MiB or less (today's would be 1.5 MiB); each file at its stated
     size and 64 MiB or less (the exe is 18.2 MiB); plus a free-space check.
   - **"Grows past its stated size stops":** C3 on Windows; a time watchdog on Android (§1.4).
   - **Deletion:** only what an earlier signed list installed (D-8).
   - **Garbage:** an HTML page, garbage or a timeout means no update.
6. **All or nothing.**
   - **How it's met:** staging on the same drive; a journal that rolls forward or back at the next start; one rollback
     kept; the exe swapped by renaming (§1.5).
   - **Gaps:** renaming a running exe and non-English paths are UNVERIFIED (launch-suite cases). FFI `MoveFileExW`
     covers Unicode.
7. **Never block play.**
   - **How it's met:** any failure starts the client with a calm line (§1.8). Only `required` stops it, with the
     Downloads link. A crash-loop guard is added.
   - **Gap:** Android's link opening is UNVERIFIED; show the address as text if needed.
8. **Privacy.**
   - **How it's met:** a plain GET of static files, with no account, character or machine id. The client's
     User-Agent is the generic "Mozilla/5.0".
9. **Repair.**
   - **How it's met:** re-checks every listed file and never touches settings, hotkeys, minimap or screenshots, which
     live in the write dir (§1.7).

**Logins**

10. **Our own game-login key** (R4 §1.5, §4). Today's `key.pem` is Canary's public OT key: it has the same size and
    date as the shipped one. Canary's fallback `p` and `q` multiply out to `OTSERV_RSA`. Anyone who records a login can
    read the XTEA key, and with it **the whole session**.
    - **Making the key:** 1024-bit (Canary refuses any other size), e = 65537, made with .NET by
      `deploy\new-game-key.ps1` with no download. It writes `key.pem` (PKCS#1) plus public `key.pub.pem` and
      `key.pub.txt` (hex, decimal, fingerprint). `openssl` from PortableGit and PHP can cross-check it.
    - **Standard Client:** a same-length patch of the 256 upper-case hex characters at file offset **0x1933430** of
      `client\bin\client.exe`. The build refuses unless there is exactly one hit. CipSoft's signature is already
      broken.
    - **Lunaris Client:** `OTSERV_RSA` in `modules\gamelib\const.lua:314-318`, through a `build-ltc.ps1 -GameKeyFile`.
    - **Tools:** they read a public-key file, not the private `key.pem`.
    - **VPS:** `install.sh` makes its own key with a guard: it refuses when the bundle carries an expected public key
      that `key.pem` doesn't match.
    - **Timing:** before the beta (14 Nov).
    - **Gaps:**
      - a bad `key.pem` silently falls back to the OT key (**verified here:** `server\src\security\rsa.cpp:31-39`),
        which E-d fixes;
      - mbedtls parsing our .NET-made PEM is UNVERIFIED until the first start.
11. **Real sessions** (R4 §1.3, §5, §6).
    - **What breaks first, verified here:**
      - in session mode Canary never splits the session string (`protocolgame.cpp:877-892`), so `@livestream\n<pw>`
        is not `@livestream` (`:965`), and **livestream viewers break**. E-b fixes it;
      - our bots build `email\npassword` themselves, so they must first get a session from the login server (PHP);
      - if the two servers disagree on the mode, `iologindata.cpp:29` **logs the raw descriptor**, which in a mismatch
        is `email\npassword`. E-c fixes it, and the switch must be atomic: on rollback, stop Canary first.
    - **The Standard Client** is expected to work, because it treats `sessionkey` as opaque (UNVERIFIED by a run).
    - **Stay Logged In for Session:** the key already lives only in memory (`G.sessionKey`).
    - **The token ("Remember Me on This Device", D-9):**
      - **design:** reuse the mechanics of upstream login-server PR #35, which is still open. 32 random bytes, stored
        only as SHA-256, rotated on every use;
      - **lifetime:** 30 days renewed on use, plus a hard cap (180 days proposed);
      - **devices:** 10 or fewer per account;
      - **revoked by any password change:** an HMAC fingerprint of `accounts.password` is checked at use, which catches
        every MyAAC path;
      - **a copied old token revokes the chain;**
      - **game only:** MyAAC never reads it;
      - **transport:** accepted only through nginx with HTTPS.
    - **Gap found here:** rotate-on-use plus a lost reply on a bad mobile link would look like theft and lock the
      player out. Add a short grace (for example 2 minutes) for the immediately previous token from the same IP (D-10).
    - **The device cookie:** the brief's "tied to the device cookie" adds nothing, because the Lunaris Client sends
      none (R4 §2.5). Dropped.
    - **Storage:**
      - **Windows:** DPAPI through C4;
      - **Android:** `g_crypt.encrypt`'s scramble, plus **excluding the settings folder from backups.** The APK
        allows backups with empty rules today.
    - **Remember Password goes.** The first start of the new version deletes any saved password, and the box saves
      the e-mail only. Today the box labelled "Remember Email" saves the password too.
    - **The website chat:** a "Game Logins" box with Log Out Everywhere (tokens and sessions).
    - **Transport, the prerequisite:**
      - **verified here** in 4.1's `httplogin.cpp`: the HTTPS login turns off certificate and host-name checks, and
        on **any** failure or non-200 answer it **resends the e-mail and password over plain HTTP**. Lua cannot add
        token fields to it (R4 §6.1);
      - so **the login moves to Lua over `g_http`** (`HTTP.postJSON`), on both platforms, with no fallback. The
        results go into the same `EnterGame.loginSuccess`/`loginFailed`;
      - on Windows that needs C2's CA bundle, because this PC's root store lacks Cloudflare's GTS roots; on Android the
        FFI trick;
      - LoginHttp is hardened in C2 as well, in case anything still calls it;
      - this follows R4's own rule ("Lua if HTTPS verification works on both, else C++"): neither platform verifies
        reliably without help.
12. **Limits and logs** (R4 §7, §8).
    - **Today:** only per-IP request buckets (2/s, burst 5). There is no failure counting and no log of a wrong
      password.
    - **To add:**
      - per IP, 10 failures in 10 minutes means a 15-minute block;
      - per (account, IP), 5 failures start a 1-minute delay that doubles up to 30 minutes;
      - **every refusal is answered as HTTP 200** with a calm `errorMessage` (a non-200 triggers the old client's
        plain-HTTP retry), including nginx's 429 (`error_page 429 =200`);
      - one log line per failure with no secrets, plus a fail2ban jail;
      - `SetTrustedProxies(127.0.0.1)`, gRPC bound to 127.0.0.1, no CORS, and an 8 KiB body cap.
    - **Session mode** also closes the game-port password oracle that bypasses the login server.
    - **Correction to R4 §6.1 and §8 (verified here):** the client's debug log does **not** keep the session key's last
      4 characters. 4.1's sanitiser replaces the whole `session` object with `***`: a sensitive key whose value is not
      a string is fully redacted, without recursion. Release builds drop debug lines anyway (R6 §2.1).
    - **Website-chat items:** MyAAC mails new passwords in plain text, and the password-reset code lands in the nginx
      access log.

**Options and the server**

13. **The server stays the authority.**
    - **How it's met:** quick loot obeys loot rights, distance and the exhaust; inspection is server-enforced (E-e);
      nothing passes the Helper's limits; new messages get a handler with size and rate checks (§4.5).
14. **No floods.**
    - **How it's met:**
      - the joystick fix first (§4.2);
      - Dash Walk later, with one step in flight;
      - reconnect with backoff and jitter;
      - measure the login burst;
      - test the busiest paths: dash walk, quick loot nearby, reconnect.
15. **Privacy and defaults.**
    - **How it's met:** Allow All to Inspect Me starts Off; Ask Before Buying starts On; recordings and screenshots stay
      on the PC.

**Installer and Android**

16. **Per-user install:** Inno `PrivilegesRequired=lowest` gives `%LOCALAPPDATA%\Programs\LunarisOT`. No services or
    drivers, and never ask for antivirus exclusions (§5.1).
17. **Code signing:** sign the exe(s), Setup and the uninstaller before their hashes go into the manifest. A signature
    verify gate runs in the build (§5.2).
18. **Android:**
    - the APK keeps our key;
    - in-app updates are Lua and data only, inside `game_data`, under the same rules (§1.12);
    - new APKs go through the Downloads page;
    - never tell players to switch off Play Protect;
    - register the Android Developer Console before 2027 (D-12).

**Review**

19. **Each review item maps to a test** in the launch suite and the login tests (§10.3):
    - a forged, older or oversized manifest;
    - path tricks;
    - a file swapped in transit;
    - an update cut off halfway, and the client killed mid-swap;
    - a hostile Wi-Fi: a local TLS listener with a self-signed certificate must be refused, and no plain HTTP may ever
      be sent. This needs no download (a .NET `SslStream` in PowerShell);
    - a recorded login (must not decrypt with the OT key);
    - a stolen or replayed token;
    - an option flood;
    - another player's gear read without permission.

---

## 8. C++ changes, our own build, and the downloads

### 8.1 Client C++ (our own Windows exe; diffs in `deploy\ltc\cxx\`, one PATCHES row, tracker line and test each)

| # | Where | What | Why truly necessary | Android |
|---|---|---|---|---|
| **C1** | `src/framework/luaengine/luainterface.cpp`: `luaCppFunctionCallback` (4.1 L651-695), `lua_dofile` (L583-597), `lua_loadfile` (L619-633) | leave every `catch` block before `lua_error` (about 30 lines, R5 §1d) | **the forge crash class**: any C++ exception in any Lua-to-C++ call corrupts the Windows heap (0xC0000374, proven by dump: `deploy\FORGE-ENGINE-AUDIT.md:13-18, 106`). Lua guards only cover known calls | keeps the release library; probably unaffected (Itanium unwinding, UNVERIFIED); keep C1-style Lua guards |
| **C2** | `src/framework/net/protocolhttp.cpp` (`Http::init`) + `src/framework/net/httplogin.cpp` | `g_http` and websockets get `SocketTLSOptions.caFile` = our `cacert.pem` (host-name checks stay on); LoginHttp verifies with our PEM, with no plain-HTTP retry (about 40 lines, R5 §1a) | logins carry passwords and tokens; IX on Windows trusts only the Windows store, which lacks GTS Root R1/R4 here; Lua cannot change IX's trust store (R1 §3.1; R5 §1a) | Lua login over `g_http` + FFI `setenv("SSL_CERT_FILE")` (UNVERIFIED); if that fails, D-18 |
| **C3** | `protocolhttp.cpp` (download path) | a per-request byte cap: refuse a `Content-Length` above it before IX reserves memory, and abort chunked bodies past it | Security 5 ("a download that grows past its stated size stops"); IX reserves `Content-Length` with no cap before Lua sees anything (R1 §2b). Can be folded into C2 | Lua time watchdog + crash-loop guard; residual risk tracked |
| **C4** | `src/framework/util/crypt.cpp/.h` + `src/framework/luafunctions.cpp` | `g_crypt.protect`/`unprotect` with DPAPI (`CryptProtectData`, user scope); returns `""` where unsupported | the brief's storage for the device token when we build our own exe (Security 11). Lua FFI to `crypt32` is the alternative, so it is brief-endorsed rather than strictly necessary (R5 §1c) | scramble + backup exclusion (apktool rule edit) |

**Not needed** (Lua does the job; R1 §5, R5 §1e-1f, this synthesis):
- the RSA verify binding;
- a rename binding (FFI `MoveFileExW`);
- Unicode restart (`spawnProcess` with `getWorkDir()`);
- turning `launchCorrect` off (naming rules);
- remembering the DirectX choice (init.lua hand-over);
- the launch screen (stepped Lua loader).

**Optional later, only on measured need:**
- a native Windows splash (about 200-300 lines);
- a black window brush;
- `AppMutex` for Inno.

**Build-only additions (no code):** VERSIONINFO and our moon icon in the exe's resources. These help SmartScreen,
antivirus and the installer (R7 §2.3, §4.3).

### 8.2 Engine C++ (Canary; `deploy\canary\fixes` via `make-fix.ps1`; soak test)

| # | Where | What | Why truly necessary |
|---|---|---|---|
| **E-a** | `server\src\server\network\protocol\protocolgame.cpp:902-916` (verified here) | move the "already logged in, disconnect the other client" block after authentication (before `:992`), keeping the `@livestream` exclusion | it runs **before** the challenge check (`:918-923`) and authentication (`:974`): anyone holding the public key, which every client contains, can kick any online player by name, again and again. Still on Canary main (R4 §1.7) |
| **E-b** | same file `:871-892` | in session mode, split a session string that starts with `@livestream\n` | livestream viewers break in session mode (verified here) |
| **E-c** | `server\src\io\iologindata.cpp:29, 49, 55, 60` (verified here) | log the IP and the account id or a short fingerprint, never the descriptor | in session mode the descriptor is the raw session key; in a mode mismatch, or from old tools, it is `email\npassword` |
| **E-d** | `server\src\security\rsa.cpp:31-39` (verified here) | throw `FailedToInitializeCanary` instead of loading the OT key | a missing or bad `key.pem` silently downgrades to the public key |
| **E-e** (only if D-4 says build it) | `protocolgame.cpp` (0xCE case near `:1459-1467`; refactor `sendCyclopediaCharacterInspection` `:4224-4340`), `game.cpp:9508-9514`, server Lua (permission in KV, default private) | inspect permission: parse, permission, range and rate checks, 0x76 type 1 from the target | the server must enforce it; Canary has no handler. Capture the 15.11 values first (UNVERIFIED) |

Android: none (server-side). Only E-e adds a Lunaris Client extended opcode, in Lua.

**Not C++:**
- the new game key: Canary reads `key.pem`;
- the login server: Go, through `deploy\login-server-overrides` (`pvptype`, limits, logs, session-only, tokens).

### 8.3 Our own Windows build (R5 §2)

- **The pin:** tag 4.1 = `dd5641492a71...`. The release binaries came from CI run 31901416394: solution `vc18/otclient.sln`,
  VS 2026 (v145, MSVC 14.51, build 36252), triplet `x64-windows-static-release`, static CRT, DirectX = ANGLE.
  `tools\vcpkg` is **already at the same baseline** `cd61e1e2` as Canary.
- **This PC has only VS 2022 Build Tools** (MSVC 14.44, v143) at `C:\CrystalBuildTools` (the owner's; untouched).
- **Toolchain (D-7):**
  - **A:** VS 2026 Build Tools side by side with the solution. Identical to the release, and builds DirectX. Needs
    admin and several GB.
  - **B:** the existing VS 2022 tools with the CMake preset. OpenGL only; a console window unless Release flags are
    set; two files compiled unoptimised because of an MSVC 19.44 ICE; the solution with v143 would likely hit the same
    ICE (UNVERIFIED).
- **Script:** `deploy\ltc\build-otc.ps1` (new), mirroring `deploy\canary\build-canary.ps1`:
  - copy the pinned source, then apply `deploy\ltc\cxx\*.diff` with check, apply and reverse-check;
  - set the compiler environment and the vcpkg cache variables per process. **Not** upstream's
    `configure_shared_build_cache.ps1`, which persists user environment variables;
  - write the exe, PDB and SHA-256. Keep every released PDB.
  - `build-ltc.ps1` gains `-Exe`. The release exe stays the rollback (D65).
- **Prove the unchanged build first** (R5 §2.8):
  - **binary checks:** imports (no `OpenAL32.dll` or VC runtime), subsystem GUI, library version strings, section sizes
    within a few percent, and the Rich header;
  - **Lua facts:** `getVersion` "4.x", `getBuildRevision` "0.000", and every `g_game.getFeature` flag at protocol 1511
    compared with the release;
  - **the full suites** once with the release exe and once with ours: feasibility, Helper, wheel, forge, the
    `login-shot.ps1` screens at 1280x800 and 1020x644, start-up time, and FPS in one busy scene.
  - Then each diff on its own with its test. For C1, the item-click-with-no-position crash repro is the negative
    control.
- **Time and disk** (estimates, UNVERIFIED): first OpenGL build 30-60 min (ANGLE and OpenSSL dominate); later diffs
  2-10 min; peak disk 10-25 GB. C: has 529 GB free.
- **Android: keep the release `libotclient.so`** with Lua fallbacks.
  - A native rebuild needs a Linux host (WSL2 is an admin, system-level change), NDK r29 beta 2, Gradle and more.
  - OTClient's documented Android Studio route on Windows depends on a prebuilt library from a Google Drive link:
    untrusted, never use it (R5 §2.9).
  - The two platforms already run LuaJIT versions 3.5 years apart: Windows 2.1 from 2026-06-16, Android 2.1.0-beta3
    from 2023-01-04 (R5 §1b). Test Lua on both.
- **Licences (D-16):**
  - `deploy\ltc\LICENSES.txt` names none of the native libraries: IXWebSocket BSD-3, OpenSSL and mbedTLS Apache-2.0,
    cpp-httplib MIT, LuaJIT MIT, PhysFS and zlib (zlib licence), FreeType FTL, protobuf BSD-3 and others.
  - **OpenAL Soft (LGPL-2.0+) is statically linked** in both binaries today, with no notice (R1 §9; R2 §4.4; R5 §3).
  - Add `THIRD-PARTY-NOTICES.txt`, generated from vcpkg's per-port copyright files, and link OpenAL Soft as a DLL in
    our build. Otherwise publish the client's corresponding source.
  - Toolchain: Build Tools alone covers compiling open-source dependencies. Developing C++ diffs needs a Visual Studio
    licence: the owner confirms Community eligibility (R5 §2.3). Not legal advice.

### 8.4 Downloads needed (stop point D-7: owner approval per item)

| What | Source | Size | Why |
|---|---|---|---|
| OTClient 4.1 source at `dd56414` (`src/ cmake/ vc18/ overlay-ports/`, CMake and vcpkg files) | github.com/opentibiabr/otclient (partial clone with `tools\git`; verify `git rev-parse HEAD`) | about 5 MB (full tree 51.1 MB) | our own Windows exe (C1-C4) |
| Strawberry Perl 5.42.2.1 portable | github.com/StrawberryPerl | 290.2 MB | OpenSSL's Configure (vcpkg) |
| NASM 3.01 | nasm.us | 0.6 MB | OpenSSL assembly |
| jom 1.1.7 | download.qt.io | 1.7 MB | OpenSSL build |
| Python 3.14.2 embeddable amd64 + `ply` | python.org | 11.5 MB + small | ANGLE (DirectX configuration) |
| vcpkg port sources not yet cached (OpenSSL 3.6.3 is 52.4 MB; the rest estimated) | GitHub tarballs, chromium.googlesource.com, WebKit raw files | about 150-300 MB (UNVERIFIED) | the client's libraries |
| Visual Studio 2026 Build Tools (MSVC v145), toolchain A only | visualstudio.microsoft.com (admin install, side by side) | several GB (UNVERIFIED) | identical toolset; DirectX with our fixes |
| Current Mozilla CA bundle (curl's `cacert.pem`) | curl.se | about 0.2 MB | our trusted roots (today's is from Oct 2021); refreshed each release and shipped as data |
| Artifact Signing Client Tools + .NET 8 runtime (+ Azure CLI for `az login`), only if D-6 picks A | Microsoft (winget / NuGet) | UNVERIFIED | Authenticode signing |
| Project Wycheproof RSA PKCS#1 v1.5 3072/SHA-256 test vectors | GitHub (Project Wycheproof) | small (UNVERIFIED) | signature tests |
| Only if D-18 picks A: WSL2 Ubuntu, NDK r29 beta 2 (737.4 MB Linux zip), SDK platform/build-tools/CMake (62.8/60.8/21.3 MB), Linux JDK 17 (about 190 MB), Gradle + Maven cache (0.4-0.7 GB) | Microsoft, Google, Gradle | about 2-3 GB (estimates) | Android native rebuild with C2 |

**Already here, no download needed:**
- Inno Setup 6.7.3 and the DirectX zip (D44);
- `signtool`;
- CMake, Ninja, 7-Zip, PortableGit and PowerShell 7;
- 13 shared port sources;
- PortableGit's `openssl.exe` and PHP's openssl, for key cross-checks.

The binaries stay out of git.

---

## 9. Decisions for the owner

Stop points from the brief come first (D-1 to D-9); smaller money and design choices follow. The recommendation is
listed first in each.

- **D-1 Changelog source (stop point).**
  - **(A) `setup/releases.json` (recommended):** titles, intros and sections; read by PowerShell, PHP and the client;
    the client build needs no PHP.
  - **(B)** a `release` field in `setup/changelog-entries.php`, exported by PHP at build time.
  - *Why A:* one clean file feeds the signed manifest and the website (§2).
- **D-2 Launch art (stop point).**
  - **(1) Moonrise over the login painting (recommended).**
  - (2) The website's night.
  - (3) A "Launching" card.
  - (4) New Weave art.
  - *Why 1:* no new art, a seamless hand-off to the login screen, and only about 2.3 MiB extra. Pictures come in
    Phase 2 (§3.4).
- **D-3 The Options list (stop point).**
  - **Approve the grouped list in §4.3 with its defaults (recommended):**
    - Quick Loot Nearby **On**, Auto Chase Off **On**, Stay Logged In **On**, Ask Before Buying **On**, Ask Before
      Stowing **On**, Auto Loot **Off**, Allow All to Inspect Me **Off**;
    - Dash Walk later; Always Turn added;
    - Ok-only instant apply; "Repair Files" plus "Reset All Options";
    - character list by Level, highest first.
  - Or change single rows.
  - **Sub-question:** should pinned characters stay on top in level order too?
  - *Why:* every row works end to end, matches real Tibia where it can, and fits D6, D43 and D46.
- **D-4 Player inspection (stop point: engine C++ that adds a game feature).**
  - **(A) Hide "Inspect" on players now, and build E-e after the musts, default private (recommended).**
  - (B) Leave inspection out entirely.
  - (C) Build it before launch.
  - *Why A:* today nobody can inspect anyone, so the option would be a fake toggle. The packet values must be captured
    first, and it is a privacy rule the server must enforce.
- **D-5 Clip recorder (stop point).**
  - **(A) A Recordings page with Game Bar guidance, plus NVIDIA/AMD, OBS and phone cards (recommended):** zero cost and
    no licence; Windows only.
  - (B) A built-in Media Foundation recorder: about 3-6 weeks for Windows only, driver-crash risk, no third-party
    licence.
  - (C) An FFmpeg-based recorder: like B, plus LGPL duties (DLLs, source, notices) and 20-60 MB.
  - (D) No Recordings page.
  - *Why A:* honest options, no stability risk before launch (§4.4).
- **D-6 Code-signing certificate (stop point, money).**
  - **(A) Microsoft Artifact Signing Basic, Individual: $119.88/year; shows the owner's legal name and city/state
    (recommended).**
  - (B) Sectigo OV for a registered DBA "LunarisOT": about $340 the first year, about $238/year on 3 years; needs a DBA
    filing and a public business contact.
  - (C) None: SmartScreen warns and Smart App Control blocks.
  - *Why A:* the cheapest, no token, and Microsoft's preferred path. It needs a US or Canada individual (owner to
    confirm) and up to 20 business days, so **start by mid-October**.
- **D-7 Downloads and toolchain for our own Windows exe (stop point).**
  - **(A) Approve the §8.4 list (about 0.4-0.6 GB without VS) and install VS 2026 Build Tools side by side (admin)
    (recommended).**
  - (B) The same downloads, using the existing VS 2022 tools with the CMake preset (OpenGL only, deviations).
  - (C) No own build: no C1 to C4, so Windows logins rely on the system root store and the crash class stays.
  - **Also:** confirm the Visual Studio licence position (Community eligibility).
  - *Why A:* identical to the release, and the only way to ship DirectX with our fixes.
- **D-8 A Decided rule to adjust: "Nothing outside the manifest is ever deleted".**
  - **(A) Delete, after moving to the rollback folder, only files that an earlier signed release installed and the new
    one drops. Never touch anything no release installed (recommended).**
  - (B) Keep the rule as written.
  - *Why:* OTClient loads every module folder, so a module dropped from a release would keep loading forever under B
    (R7 §2.5).
- **D-9 Name of the saved-login feature** (a Decided item meets a name clash).
  - **(A) "Remember Me on This Device" (recommended).**
  - (B) "Quick Login".
  - *Why:* in real Tibia 15.11 "Quick Login" means a faster start, which our client already does. **Also dropped:**
    "tied to the device cookie" (the client sends none; it adds nothing).
- **D-10 Token and rate-limit numbers.**
  - **Recommended:**
    - tokens last 30 days, renewed on use, with a 180-day hard cap and at most 10 devices;
    - rotated on every use, and a copied old token revokes the chain;
    - a **2-minute grace** for a lost reply;
    - rate limits: per IP, 10 failures in 10 minutes means a 15-minute block; per (account, IP), 5 failures start a
      1-minute delay that doubles up to 30 minutes;
    - every refusal is HTTP 200 with a calm message.
  - **Or:** no grace (stricter, but false lockouts on bad mobile links).
- **D-11 Language picker.**
  - **(A) Hide it, including the first-start picker, until our own windows are translated (recommended; D4
    English-first).**
  - (B) Fix and keep it.
- **D-12 Android Developer Console ($25 once, personal ID).**
  - **(A) Register now (recommended).**
  - (B) Before the 2027 global rollout.
  - *Why:* from 2027, unregistered apps need a 24-hour advanced flow on certified devices, and Brazil's phase started
    2026-09-30.
- **D-13 Inno Setup commercial licence ($155 once).**
  - **(A) Buy it when yearly revenue passes $5,000, the licence's own threshold (recommended).**
  - (B) At launch.
  - (C) Never (it is requested, not required).
- **D-14 Installer form.**
  - **(A) One signed single-file Setup.exe (about 240 MB), rebuilt rarely (recommended).**
  - (B) A small signed web bootstrapper.
  - *Why:* works offline, one file to sign and test, and its hash can stay stable while the updater does the rest.
- **D-15 DirectX.**
  - **(A) An opt-in `LunarisClientDX.exe`, built by us with our fixes, after the suites pass on it (recommended).**
  - (B) Not now.
- **D-16 Licence notices.**
  - **(A) Add `THIRD-PARTY-NOTICES.txt` now and link OpenAL Soft as a DLL in our build (recommended).**
  - (B) Keep OpenAL Soft static and publish the client's corresponding source.
- **D-17 Where the production game key is made.**
  - **(A) On the VPS at install, as the brief says, with the public half copied back to `deploy\keys\` (recommended).**
  - (B) Once on this PC, uploaded by hand: simpler builds, but the private half lives in two places.
- **D-18 (only if the emulator test fails) Android HTTPS.**
  - **(A) Rebuild OTClient's Android native library with C2 (about 2-3 GB downloads, WSL2) (recommended if needed).**
  - (B) Keep the release library. Android updates then go over plain HTTP, protected by the signature and the
    crash-loop guard, and Android logins stay on today's unverified LoginHttp as a tracked risk. Not acceptable for
    passwords in the long term.

---

## 10. Risks, unknowns and the build order

### 10.1 Risks

| Risk | Impact | Mitigation |
|---|---|---|
| Android HTTPS fails closed for every `g_http` request (UNVERIFIED) | logins, updates, news and login info on phones | emulator test first (FFI `SSL_CERT_FILE`); D-18 |
| An update key leaks and is used before we notice | malicious code to players who update in that window | key only on the owner's PC; spare offline; watch the serial; rotate with the spare |
| Renaming a running exe; non-English user-name paths (UNVERIFIED) | exe update fails or relaunch fails | FFI `MoveFileExW`; `spawnProcess(getWorkDir())`; launch-suite cases on Windows 10/11 and with such an account |
| `config.otml` race at restart (UNVERIFIED) | settings wiped | restart before settings change; save nothing on that path |
| A lying server's huge `Content-Length` | client crash at update time | C3 (Windows); crash-loop guard; HTTPS only |
| Mode mismatch between login server and Canary | passwords in Canary's log | E-c; atomic switch; stop Canary first on rollback |
| Livestream viewers in session mode | feature broken | E-b; `d3_livestream.ps1` |
| Old clients after the key switch | can't enter the game | switch before the beta; rebuild every client; APK code 7 |
| Wrong Standard Client patch | can't enter the game | exactly one hit, 256 upper-case hex characters, manual test |
| Token rotation plus a lost reply | false lockout | 2-minute grace (D-10) |
| Joystick flood; unknown login burst | kicks at 25 packets/s | §4.2 fix; measure the burst |
| A Helper preset name starting with `#` | all settings overwritten | finding (d) fix early |
| Unsigned exe | SmartScreen warnings; Smart App Control blocks | D-6 now (validation lead time) |
| Cloudflare challenges on the feed | updates silently never arrive | exempt `/files/update/` (§1.11) |
| Licence gaps (OpenAL Soft LGPL static; no notices) | legal exposure | D-16 |

### 10.2 What is UNVERIFIED (carried over from the reports, with reasons)

**Updater, HTTP and crypto (R1)**
- Runtime availability of `io`, `os.rename` and `require("ffi")`: code and strings were checked; nothing was run.
- Android HTTPS failing for lack of CAs, and the FFI `SSL_CERT_FILE` fix: no emulator run.
- Android `g_app.getOs()` returning "linux": depends on the NDK's macros.
- Whether Cloudflare's certificate chain verifies on players' Windows stores: GTS roots are absent here; the GlobalSign
  cross-sign root is present.
- `g_app.restart` failing on non-English paths, and the `config.otml` race: derived from code.
- PhysFS calling `fsync` on POSIX.
- IX progress on chunked bodies; relative redirects.
- All Lua-side timing estimates and the OpenSSL verify speed: only .NET was timed.
- `/bin/cp` on Android for `copyFile`; how stock link buttons behave on Android.
- Renaming a running exe on players' PCs: standard NTFS, not tested.
- The content of OpenTibiaBR's removed updater tutorial (the page is a 404).

**RubinOT and others (R2)**
- The launcher's update host and a real manifest: not found; the UI bundle is compressed.
- The manifest's exact JSON shape: inferred from field names.
- That nothing signs RubinOT's manifest.
- What `canary` vs `public` means.
- The source of the photo's news and its 631 MB update.
- Whether the client passes the e-mail and session to the launcher on its command line: string adjacency only.
- What Repair deletes, and that Repair Minimap re-downloads the map: not run.
- That "Launching.." is drawn into the GIF, and the splash's exact timings.
- All (i) texts and label wording: in encrypted data.
- What Show Spell Preview Tooltips, Quick Login and Optimise Connection Stability do, in RubinOT and in CipSoft's
  client.
- That the ExitLag toggle is SDK debug logging.
- RubinOT's shipped defaults, and the other values in the Recordings combos.
- WebView2 109's user; who connects to the launcher's local WebSocket.
- That `VirtualizerSDK64.dll` is Oreans Code Virtualizer: by name only.
- How Aurera updates its client, Gunzodus's launcher technology, and what CipSoft's launcher checks beyond per-file
  SHA-256.
- The absence of OT updater hijacks: searches found none, which proves nothing.
- Some social-media evidence: from search snippets only.
- Legal readings of the LGPL and codec patents: not legal advice.

**Options (R3)**
- CipSoft's defaults for Auto Chase Off, Quick Loot Nearby Corpses, Ask Before Stowing and Quick Login: only this PC's
  values are known.
- How Optimise Connection Stability works: not public.
- The 0xCE and 0x77 state values in 15.11: a 2017 post only.
- RubinOT's behaviour of Smart Walk, Dash Walk, Spell Preview, Quick Login, Repair Minimap and the recorder.
- The joystick flood reproduced at run time: the code was verified here, but it was not run.
- The cause of the wheel-suite kick after login.
- The effective 200 ms key repeat.
- How the Options window fits on a phone: no picture.
- Why Change Language opens nothing.

**Logins (R4)**
- The Standard Client with real session keys, its exact HTTP body and its TLS checks or fallback: not run.
- What CipSoft's `quickLogin` and `sessionRemainLoggedIn` do: R3 answers Quick Login from the 15.11 strings.
- mbedtls parsing the .NET-made PEM: Canary not started.
- IX TLS behaviour inside the 4.1 build on Windows and Android: R1 and R5 read the code; not run.
- `openssl genrsa -traditional 1024` on Ubuntu 24.04, and the VPS `php.ini` settings: no VPS yet.
- The local login server's `.env` values: not opened, by rule.
- The local `account_sessions` row count.
- The final shape of PR #35, which is open.
- `server\key.pem` identified by size and date only.

**C++ and our own build (R5)**
- Android `g_http` HTTPS failing; the FFI fix; FFI working at run time at all.
- Cloudflare edge certificates failing through mbedTLS: the domain is not live.
- Renaming a running exe.
- Android being unaffected by the crash class.
- The white flash before the first frame.
- `openDir("ms-settings:...")`; Game Bar with our OpenGL and ANGLE windows; the Captures path when Videos is
  redirected; Game Bar's hardware needs and N editions.
- Which VS 2026 update ships MSVC build 36252, and whether VS 2022 compiles the solution without the ICE.
- All sizes and build times: estimates.
- The 15.11 inspection protocol and real Tibia's inspection rules.
- NVIDIA and AMD replay limits: third-party pages.
- Wycheproof file names.
- Byte identity of the release zips with the CI artifacts: the artifacts have expired.
- Licence conclusions: not legal advice.

**Start-up, changelog and findings (R6)**
- Process start to `init.lua`, and `onRun` to the first frame: not logged.
- Per-module times and the game files' share: release builds drop debug lines.
- Android start-up times: logcat saved without timestamps.
- Root cause (a).
- Android's start-screen colour: inferred from the theme.
- The order inside the 9999 autoload group: depends on PhysFS listing.
- The Standard Client's "Open PvP" label: inferred from the same JSON.
- `SERVER_PATH` on the VPS: inferred from working password logins.
- OTClient's PNG decode time: a GDI+ ballpark only.
- Phones failing on the 2560-px painting: ES 3.0 guarantees 2048; no device tested.
- 0% health reaching the client before the creature's removal: read in code, not captured.

**Distribution (R7)**
- The SmartScreen threshold: Microsoft gives none.
- Smart App Control's cloud reputation for OTClient's unsigned exe, and how many players run it in enforcement: no
  data.
- Artifact Signing's trust after its CAs leave the CCADB: Microsoft says Windows keeps trusting it; not tested.
- KB5083769 as the update that made Smart App Control re-enableable: press only.
- Sectigo accepting a US sole-proprietor DBA, and the DBA filing cost.
- DigiCert prices: read through a summarizer.
- The Artifact Signing Client Tools path: not installed here.
- Website APK installs in the four countries during the 2026 phase; the advanced-flow steps (press); which developer
  details Android shows players.
- Restart Manager closing OTClient at the login screen but not in game: code and docs only.
- Non-English profile paths: code only.
- The DirectX exe on our suites, low-end GPUs and Windows on ARM: no program started.
- Updating the HKCU uninstall key's `DisplayVersion` from the updater.
- The Artifact Signing GA blog: read by keyword search, not end to end.

**New here**
- Whether downloads reuse connections (per-file overhead).
- `g_app.exit()` inside `init.lua` for the DirectX hand-over.
- The owner's US or Canada residency for Artifact Signing.
- That Windows 11 Home has no Windows Sandbox or Hyper-V for "clean Windows" tests (general knowledge, not checked on
  this PC). The installer test can use a new local user account.

### 10.3 Build order (Phase 3) with its tests

The brief's order is kept. One build, one server and one suite at a time. Never pipe `run.ps1` or `login-shot.ps1`.

**0. Baselines** (before any change):
- start-up time with the probe and harness (PC and emulator, three runs each);
- on the emulator, a test mod checks `pcall(require, 'ffi')`, `io`, `os.rename`, and **FFI `setenv SSL_CERT_FILE` with
  one https request** (this decides D-18);
- on Windows, an FFI `MoveFileExW` test inside a scratch folder under a test client's work dir.

**1. The game key and sessions** (R4 §9.2):
1. **Tools mode-agnostic:** sessions from the login server, a public-key file, passwords through stdin. Run
   `test-game-login.php`, `branding-check.ps1`, `d3_livestream.ps1`, one `run.ps1` bot test and a 10-minute soak.
2. **Our own key locally:**
   - steps: `new-game-key.ps1`; restart; check the log for no "standard rsa key"; patch the Standard Client (keep the
     original); `build-ltc.ps1 -GameKeyFile` (own `-Out`);
   - tests: bots, feasibility, Helper, wheel, forge, the Standard Client by hand, `phone.ps1`;
   - **new tests:** an OT-key packet is refused, and a recorded RSA block does not decrypt with the OT key.
3. **E-a to E-d:** kick only after authentication; the livestream split; the log lines; a bad `key.pem` stops the start.
   Then the soak test.
4. **Session mode locally** (an atomic switch): every login suite, a session expiring through SQL, another account's
   character refused, and a log scan for the test passwords, 64-hex runs and newlines inside brackets.
5. **Login server:**
   - fail closed unless in session mode; the failure limiter, 200 answers and log line; trusted proxies, gRPC on
     127.0.0.1, no CORS, the body cap; plus `pvptype` (finding c);
   - tests: Go tests; 11 wrong passwords get limited; the right password from another IP works.
6. **Lua login over `g_http`** (plain HTTP locally). Remember Password is removed and saved passwords are deleted on
   first start. `G.password` is cleared. Android backup rules are added. The joystick fix (§4.2) lands here too, as
   it is independent and live today.

**2. Our own Windows exe:**
- the unchanged build, proven equal (§8.3);
- C1 with the crash repro as negative control;
- C2 and C3 with TLS tests: our CA bundle works without the system store; the local self-signed listener is refused;
  never a plain-HTTP request; an oversized `Content-Length` is refused;
- C4 (DPAPI round trip; copying the file to another user fails).
- **Then the device token** (login server, client, then the website box through the website chat). Tests: issue, use
  and rotate; a copied old token refused and its chain revoked; the lost-reply grace; expiry; a password change through
  each MyAAC path; Log Out Everywhere; the website refusing the token; plain HTTP from a non-local address refused; the
  10-device cap.

**3. Updater and tooling with a local feed.** The **launch suite** covers:
- no update;
- a Lua/data update: files replaced, What's New shown once, then never again;
- an exe update;
- a corrupt file refused with nothing changed;
- a forged envelope refused;
- an older serial refused;
- a path outside the folder, a device name and a case-duplicate refused;
- a file larger than stated stopped;
- an HTML page instead of the envelope;
- the network down;
- an update cut halfway, and the client killed mid-swap (the journal finishes it or rolls back);
- the spare key taking over, and the test key refused on a stable client;
- Repair, with its time measured;
- a crash-loop guard case;
- Android: data updated, D57 untouched, the no-sounds variant skipping sounds;
- the verify and hashing times measured.

**4. What's New screen:**
- layout and bottom-edge checks at 1280x800, 1020x644, 1066x480 and on the emulator;
- touch through `phone.ps1`;
- shown once per release, and from the button.

**5. Launch screen:**
- first the one-shot version, then the stepped loader, with the order self-check;
- the full suites (feasibility, Helper, wheel, forge);
- start-up time "after", against the baseline.

**6. Options, by category:**
- clean-up, (i) cards, and findings (b), (d) and (e) folded in where the files are touched;
- the client-only additions, the character list, then Auto Loot (server Lua);
- E-e only if D-4 says so;
- the **options suite:** every option toggled with its effect checked (client and server); it survives a restart;
  Reset restores the defaults; layout at all four sizes; a packet count while holding a walk key and the joystick.

**7. Installer:**
- signing once the identity is ready;
- a clean-user-profile install, upgrade and uninstall;
- Restart Manager behaviour;
- a Smart App Control audit (Code Integrity events 3076/3077) on a test PC or VM.

**8. DirectX:** the same suites run against `LunarisClientDX.exe`, then the opt-in.

**Phase 4:** the adversarial review (Security 19), a crash and compatibility review of each C++ diff, and a review of
each option's behaviour. Every confirmed hole is fixed and gets a test.

**At the end:**
- rebuild the owner's copy, the zip, Setup and both APKs (version code 7 or later);
- publish the first signed release;
- prove an update end to end from the published feed;
- run the APK, Downloads page and `check-facts.php` tests;
- write the key backup steps (update key, spare, VPS game key) into the owner's to-do;
- update the tracker, PATCHES, CLIENT-PLAN and memory.

**Must stay green:** the feasibility run, the Helper, wheel and forge suites, the APK test, the Downloads page test,
`check-facts.php`, and the soak test for engine changes.

---

## 11. Sources

**The seven reports** (each has its full evidence and source list):
- `logs\client-launch-research\1-updater-http-crypto.md` (76,308 bytes)
- `logs\client-launch-research\2-rubinot-and-others.md` (89,315 bytes)
- `logs\client-launch-research\3-options.md` (76,635 bytes)
- `logs\client-launch-research\4-login.md` (78,784 bytes)
- `logs\client-launch-research\5-cpp-and-build.md` (77,562 bytes)
- `logs\client-launch-research\6-startup-changelog-findings.md` (65,860 bytes)
- `logs\client-launch-research\7-distribution.md` (80,723 bytes)

**Verified here by this synthesis (2026-10-04):**
- `deploy\out\LunarisClient\init.lua:85-178` (the updater hook, the load order, `loadModules`) and every `.otmod`'s
  autoload priority under `deploy\out\LunarisClient` (only 1000, 1200 and the 9999 default).
- `deploy\out\LunarisClient\modules\client_options\options.lua:24-80` (GamePlay, Screenshots and the Sound pages are
  commented out).
- `deploy\out\LunarisClient\modules\game_joystick\joystick.lua:103-153` and `modules\game_walk\walk.lua:95-122, 262-279`.
- `server\src\server\network\protocol\protocolgame.cpp:866-993` (the session split, the pre-authentication kick, the
  livestream path) and the switch cases at `:1459-1467` (no 0xCE); `server\src\security\rsa.cpp:26-40`;
  `server\src\io\iologindata.cpp:24-67`.
- `otclient\4.1\win\modules\client_assets\client_assets.lua:354-355, 791-808, 994` (uses of the work-dir and SHA-256
  bindings).
- OTClient at commit `dd5641492a71e966b96b8a91398b44bb3df67d88`, read in memory from raw.githubusercontent.com:
  - `src/framework/net/httplogin.cpp` (verification off; the plain-HTTP retry; the debug sanitiser);
  - `src/framework/luafunctions.cpp:117-290, 1055-1086` (bindings);
  - `src/framework/net/outputmessage.cpp` (`setBuffer`, `addBytes`, `encryptRsa`);
  - `src/client/game.cpp:671-753, 1283-1294, 1686-1695` (`walk`, `forceWalk`, `setChaseMode`,
    `canPerformGameAction`).
- Measured: a per-file manifest for `deploy\out\LunarisClient` (8,819 files) is 1,544,162 bytes of JSON, 666,247
  gzipped (random hashes in place of real ones; nothing written to disk).

**Key local evidence (as cited by the reports):**
- `deploy\CLIENT-LAUNCH-CHAT-PROMPT.md`, `deploy\CLIENT-PLAN.md`, `deploy\LAUNCH-PLAN.md`, `deploy\FORGE-ENGINE-AUDIT.md`,
  `deploy\ltc\ANDROID.md`, `deploy\ltc\build-ltc.ps1`, `deploy\ltc\android\LunarisStartup.smali`.
- `deploy\login-server-overrides\src\api\login.go`, `login-server-src\src\...`, `server\config.lua(.dist)`,
  `deploy\config-settings.lua`, `setup\tibia-protocol.php`, `setup\myaac-bootstrap.php`, `setup\changelog-entries.php`,
  `website\plugins\lunaris-site\lib\Changelog.php`, `website\plugins\lunaris-client\lib\Downloads.php`.
- `client\bin\client.exe`, `client\bin\client.en.qm`, `client\conf\clientoptions.json`, `client\package.json` (the
  Standard Client 15.11).
- `C:\Program Files (x86)\RubinOT 2.0\` (launcher log, `config.otml`, binaries' strings and signatures), the owner's
  photos in `logs\reference\rubinot-client-2026-10-04\`.
- `tools\innosetup\` (6.7.3 help, examples, `whatsnew.htm`, `license.txt`), `tools\vcpkg` (baseline `cd61e1e2`),
  `otclient\4.1\` (release zips, APK).

**OTClient, OTCv8 and libraries:**
- https://github.com/opentibiabr/otclient (tag 4.1, main `396f0b39`, release page, CI run 31901416394, issues and PRs
  863, 983, 1067, 1121, 1180, 1202, 1213, 1214, 1226, 1432, 1744, 1825)
- https://github.com/OTCv8/otclientv8 ; https://github.com/OTCv8/otcv8-tools
- https://github.com/microsoft/vcpkg (ports at `cd61e1e2`)
- https://github.com/machinezone/IXWebSocket (v12.0.0)
- https://github.com/yhirose/cpp-httplib (v0.48.0)
- https://github.com/icculus/physfs (release-3.2.0)
- https://github.com/LuaJIT/LuaJIT (v2.1, `doc/extensions.html`, `msvcbuild.bat`)
- https://github.com/kcat/openal-soft (COPYING)
- https://github.com/opentibiabr/login-server (PR #35)
- https://ffmpeg.org/legal.html ; https://github.com/FFmpeg/nv-codec-headers ;
  https://github.com/GPUOpen-LibrariesAndSDKs/AMF ; https://github.com/intel/libvpl ;
  https://github.com/getsentry/sentry-native
- https://github.com/obsproject/obs-studio (COPYING) ; https://github.com/obsproject/obs-websocket (protocol.md)

**Real Tibia and the community:**
- https://www.tibia.com/gameguides/?subtopic=manual&section=interface#options
- tibia.com news 3910, 4359 and 4376 (https://www.tibia.com/news/?subtopic=newsarchive&id=...)
- TibiaWiki (https://tibia.fandom.com/wiki/...):
  - Random_Hints, Clientoptions.json, Patch_Updates, Linux_Client, Quick_Looting, Supply_Stash, Combat_Controls,
    General_Controls;
  - Updates/10.74, 11.00.3768, 11.10.4427, 11.49.5921, 11.49.6018, 12.40.9997, 12.40.10030, 12.60.10463, 12.66.10771,
    13.40.54ea79 and 14.00.7103e2.
- https://www.tibiaqa.com/39/how-to-fix-lag-improve-in-game-latency
- OTLand:
  - https://otland.net/threads/tibia-11-protocol-11-10-inspect-and-vip-groups.249311/
  - https://otland.net/threads/canary-android-kick-while-holding-joystick.305429/
  - https://otland.net/threads/otcv8-windows-protected-your-pc.277090/
  - https://otland.net/threads/warning-to-all-tibia-ot-players.23675/
  - the OTCv8 updater threads 278386, 303628, 279980 and 290462
- https://www.noxiousot.com/?subtopic=forum&action=show_thread&id=4742
- https://gist.github.com/cierzniak/2799c07d597d34030c3e368727716110 ;
  https://github.com/dudantas/tibia-client/blob/main/package.json

**RubinOT and other servers:**
- RubinOT:
  - https://rubinot.com.br/download ; https://rubinot.com.br/changelog
  - https://static.rubinot.com/app/changelog/client.json and `server.json`
  - https://meta.rubinot.com.br/meta/minimap-teste ; https://cdn-rubinot-com.emac.ac/download
  - https://wiki.rubinot.com/en ; https://wiki.rubinot.com/mapa ; https://rubinot.net/news
  - https://www.facebook.com/rubinotserver/posts/904195479307754/
- EMAC: https://emac.ac/ ; https://emac.ac/terms
- ExitLag: https://b2b.exitlag.com/ ; https://www.exitlag.com/blog/how-exitlag-works/ ;
  https://pitchbook.com/profiles/company/437914-90
- Other servers:
  - https://www.gunzodus.net/custom/download_client ;
    https://forum.gunzodus.net/threads/preparation-of-gunzotc.18164/page-3
  - https://telaria.aurera-global.com/?view=downloads ; https://www.tibiascape.com/downloads
- Player feedback (R2 §8):
  - Reddit: r/linuxbrasil 1qk42ui, r/macgaming 1qwmlq4
  - ReclameAqui: https://www.reclameaqui.com.br/d-fato-games/problemas-com-o-cliente-rubinot_KXfIT41G2qdKu-eW/
  - Instagram reels DSFkWoADSUw, DWL2M-iCZ4W, DCCpjcDvvC8 and post DVuPBjckbLu
  - YouTube U__gKu0mx1w, fEPsL7MQS5k, Dkzt3SSKhsU
- Incidents:
  - https://www.kaspersky.com/blog/shadow-hammer-teaser/26149/
  - https://cert.europa.eu/publications/security-advisories/2019-007/
  - https://www.kaspersky.com/blog/curseforge-compromised-fractureiser/48388/
  - https://www.bitdefender.com/en-us/blog/hotforsecurity/fractureiser-malware-discovered-in-minecraft-mods-spreading-uncertainty

**Microsoft (signing, Smart App Control, Windows, recording):**
- Code signing and SmartScreen:
  - https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/code-signing-options
  - https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/smartscreen-reputation
- Artifact Signing:
  - https://learn.microsoft.com/en-us/azure/artifact-signing/how-to-change-sku , .../quickstart , .../faq ,
    .../concept-certificate-management , .../how-to-signing-integrations
  - https://techcommunity.microsoft.com/blog/microsoft-security-blog/simplifying-code-signing-for-windows-apps-artifact-signing-ga/4482789
  - https://learn.microsoft.com/windows/msix/package/signing-package-overview ; .../sign-msix-package-guide
  - Q&A: https://learn.microsoft.com/en-in/answers/questions/6012378/artifact-signing-public-trust-identity-validation ;
    https://learn.microsoft.com/answers/a/12302018
- Smart App Control and app security:
  - https://learn.microsoft.com/windows/apps/develop/smart-app-control/overview ; .../code-signing-for-smart-app-control ;
    .../test-your-app-with-smart-app-control
  - https://learn.microsoft.com/windows/security/book/application-security-application-and-driver-control
  - https://support.microsoft.com/en-us/topic/what-is-smart-app-control-285ea03d-fa88-4d56-882e-6698afdb7003
- Defender and false positives:
  - https://learn.microsoft.com/defender-xdr/developer-faq ; https://www.microsoft.com/wdsi/filesubmission
  - https://learn.microsoft.com/defender-endpoint/troubleshoot-performance-issues
  - https://learn.microsoft.com/answers/a/12838726 ; https://learn.microsoft.com/answers/a/12461096 ;
    https://learn.microsoft.com/answers/a/12475350
  - https://learn.microsoft.com/defender-xdr/criteria ;
    https://learn.microsoft.com/defender-endpoint/controlled-folder-access-overview
- Windows platform:
  - https://learn.microsoft.com/windows/win32/shell/knownfolderid ;
    https://learn.microsoft.com/windows/win32/rstmgr/guidelines-for-applications
  - https://learn.microsoft.com/windows/win32/api/winbase/nf-winbase-movefileexw ;
    https://learn.microsoft.com/windows/win32/fileio/moving-and-replacing-files ;
    https://learn.microsoft.com/cpp/c-runtime-library/reference/rename-wrename
  - https://learn.microsoft.com/windows/win32/direct3d11/direct3d-11-2-features ;
    https://learn.microsoft.com/gaming/gdk/docs/features/common/packaging/packaging-framework-packages
- Recording (Game Bar and Media Foundation):
  - https://learn.microsoft.com/windows/apps/develop/launch/launch-settings ;
    https://learn.microsoft.com/windows/configuration/windows-backup/catalog
  - https://learn.microsoft.com/windows/win32/medfound/h-264-video-encoder ; .../hardware-mfts ;
    .../mpeg-4-support-in-media-foundation ; https://learn.microsoft.com/windows/win32/api/mfapi/nf-mfapi-mftenum2
  - https://learn.microsoft.com/uwp/api/windows.graphics.capture.graphicscapturesession.isborderrequired ;
    https://learn.microsoft.com/windows/win32/api/windows.graphics.capture.interop/nf-windows-graphics-capture-interop-igraphicscaptureiteminterop-createforwindow
  - https://learn.microsoft.com/answers/a/12423371
- Visual Studio:
  - https://devblogs.microsoft.com/cppblog/msvc-version-1451-available/
  - https://devblogs.microsoft.com/cppblog/updates-to-visual-studio-build-tools-license-for-c-and-cpp-open-source-projects/
- Press and third parties:
  - https://blog-en.topedia.com/2026/04/smart-app-control-in-windows-11-can-now-be-re-enabled-without-reinstalling/
  - https://melatonin.dev/blog/code-signing-on-windows-with-azure-trusted-signing/
  - https://www.elevenforum.com/t/enable-or-disable-record-what-happened-for-gaming-captures-in-windows-11.17900/
  - https://geekrewind.com/how-to-manage-background-recording-length-settings-in-windows-11-game-bar/
  - https://open.mp/sl/blog/launcher-false-positive

**Certificate authorities and installer:**
- https://cabforum.org/2025/11/17/ballot-csc-31-maximum-validity-reduction/
- Sectigo: https://www.sectigo.com/ssl-certificates-tls/code-signing ;
  https://www.sectigo.com/knowledge-base/detail/OV-Code-Signing-Validation-for-Organizations-and-Individuals ;
  https://www.ssl2buy.com/sectigo-code-signing-certificate.php
- SSL.com: https://www.ssl.com/products/software-integrity/code-signing/ ;
  https://www.ssl.com/how-to/automate-ev-code-signing-with-signtool-or-certutil-esigner/
- Certum: https://shop.certum.eu/open-source-code-signing-on-simplysign.html ;
  https://shop.certum.eu/standard-code-signing-in-the-cloud.html ; https://shop.certum.eu/ev-code-signing-in-the-cloud.html ;
  https://support.certum.eu/en/code-signing-required-documents/
- GlobalSign and DigiCert: https://shop.globalsign.com/en/code-signing ;
  https://www.digicert.com/signing/code-signing-certificates
- Inno Setup: https://jrsoftware.org/isorder.php ; Inno Setup help topics (privilegesrequired, admininstallmode,
  consts, setupcmdline, uninstalldeletesection, installorder, appid, signtool, signeduninstaller, filessection,
  closeapplications, appmutex, setupmutex, scriptformatoverview)
- ANGLE: https://chromium.googlesource.com/angle/angle/ (chromium/7258 `DisplayD3D.cpp`, `renderer11_utils.cpp`,
  README)
- https://raw.githubusercontent.com/OTCv8/otclientv8/master/README.md

**Android:**
- Developer verification:
  - https://developer.android.com/developer-verification/guides ; .../guides/android-developer-console
  - https://android-developers.googleblog.com/2026/06/android-developer-verification.html
  - https://support.google.com/android-developer-console/answer/16604405
  - Press: https://9to5google.com/2026/08/18/google-gradually-rolling-out-androids-advanced-sideloading-ahead-of-developer-verification/ ;
    https://www.androidauthority.com/google-android-advanced-flow-sideloading-rollout-begins-3700073/
- Play Protect: https://developers.google.com/android/play-protect/warning-dev-guidance
- APIs: https://developer.android.com/reference/android/Manifest.permission ;
  https://developer.android.com/reference/android/content/pm/PackageInstaller.SessionParams
- Other:
  - https://dl.google.com/android/repository/repository2-3.xml ; https://support.google.com/android/answer/9075928
  - https://people.freedesktop.org/~imirkin/swr/swr-12/spec@!opengl%20es%203.0@minmax.html
- NVIDIA and AMD: https://www.nvidia.com/en-us/geforce/news/nvidia-app-download-and-features/ ;
  https://www.amd.com/en/resources/support-articles/faqs/DH3-023.html
