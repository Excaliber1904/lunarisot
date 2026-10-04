# Prompt for the client launch and settings chat (Phase 4 follow-up)

Written 2026-10-04 in the forge chat for the owner to paste into a new chat (Opus 5.5, **max effort**; see "How to run
this chat"). Its "Security" section holds the forge chat's security recommendations, written at the owner's request:
pasting the prompt agrees to them, so change any first if you disagree. The owner widened the C++ rule the same day
(D65: client and engine C++ where truly necessary). Everything below the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). This chat gives the **Lunaris Client** (our branded
OTClient Redemption 4.1 for PC and Android, "our official client", "Recommended" on the Downloads page since D59) a
launch experience and a settings window as good as RubinOT's, and does the server and engine work they need. I am
working on the website and payments in another chat at the same time.

My words:
- "At first client start up it checks for client updates and provides a nice and aesthetic changelog screen. After the
  player hits continue it loads the nice RubinOT animation while the client loads."
- "Also additional options within the OTClient settings. I want to have the same options available and am open for
  recommendations, just make sure to do deep research so you are well versed in what you're recommending and that it'll
  meet our server vision and standard."
- "It's critical we maintain stability, reliability, and ease of use in everything we do for the server. As always we
  need a quality product to ensure we attract as many players as possible."
- "We need to keep security in mind with functionality ... in a way that is not restrictive but we also need to deliver
  a solid product to players."
- On C++: "If it's truly necessary and we can maintain stability and compatibility, let's make the necessary changes ...
  I don't want limitations that will take away from our ability to deliver a quality, reliable and safe product."

Quality over speed: one commit per change, every change tested, nothing called done until seen working on PC and phone.
Security is part of quality: build with the defaults in "Security" below. They are there so we can ship every
convenience safely, not to hold anything back. At every 🛑 ask me with AskUserQuestion: recommended option first, in
plain words, with pictures for anything visual.

## The reference pictures (RubinOT: look, never copy)

My photos of RubinOT's client and launcher are in `logs/reference/rubinot-client-2026-10-04/` (git-ignored). What they
show:
1. **`1-options-recordings.jpg`**: Options, categories Controls, Interface, Graphics, Sound, Recordings and Misc
   (Gameplay, Screenshots). Recordings: Enable Clip Recording, a clip hotkey (Set Key), Encoder (Auto Detect / NVIDIA
   NVENC), Record FPS 30, Quality Good, Output Format MP4, Buffer Duration 3 min, Resolution Native, Open Output Folder,
   Reset. Every option has an (i) button. The footer shows **"Version: caa9461d"** with a **Repair** button, and Ok,
   Apply, Cancel. Behind it is the character list ("Select Character, descending by level"), an **Events** box (active
   and upcoming), a VIP badge, and a bottom bar: sound, settings, language, Enter, Exit, Discord, YouTube, Instagram,
   wiki, log out.
2. **`2-options-misc-gameplay.jpg`**: Misc > Gameplay: Allow All to Inspect Me, Auto Chase Off, Quick Loot All Corpses,
   Smart Walk, Dash Walk, Show Spell Preview Tooltips.
3. **`3-options-misc.jpg`**: Misc: Ask Before Buying Products, Ask Before Stowing Container Content, Stay Logged In
   for Session, Optimise Connection Stability, Quick Login, ExitLag Debug Config Enabled; Repair Minimap; Reset.
4. **`4-launching-splash.jpg`**: the start-up splash: two painted heroes behind the logo, a "Launching.." pill,
   floating over the desktop while the client loads.
5. **`5-launcher-news-update.jpg`**: their separate launcher: logo, a dated news panel ("Notícias" 07-11-2025, a
   checked list of fixes, arrows to page through older news), "Downloading updates (356 MB of 631 MB) 100 MB/s 56%",
   and an "Open Game" button.

RubinOT's program, art and texts are theirs. Our own art, code and words only; describe in words, never trace.

## What exists (verified 2026-10-04)

- **OTClient 4.1 ships an updater, switched off.**
  - How it works: `init.lua`'s `Services.updater` is commented out; when set, `g_app.hasUpdater()` runs
    `modules/updater` before any other module ("must use data.zip"). `Updater.check` POSTs JSON (version, build, OS,
    platform) and takes back `files` (path to checksum), a download `url` and `binary`. It compares them with
    `g_resources.filesChecksums()` and `selfChecksum()`, downloads what differs with `HTTP.download` (checksum
    compared, 5 retries), then calls `g_resources.updateFiles`, `updateExecutable` and `g_app.restart()`.
  - **It checks no signature and no paths:** it writes whatever paths the server names, from whatever URL it names,
    and it has a "change URL" button. An error box's OK still starts the client.
  - An updater is the easiest way to push malware to every player, so its security is part of the job (see Security).
  - `modules/client_assets` shows more building blocks: `HTTP.get`, `HTTP.getJSON`, `HTTP.download` with progress,
    `g_crypt.sha256` on a string, and a "strict manifest SHA-256" mode.
- **Logins today:**
  - `authType = "password"` (server `config.lua`), so the login server hands the client a session key made of the
    e-mail and the password (`buildSessionKey` in `deploy/login-server-overrides/src/api/login.go`).
  - The login screen's Remember Password keeps the account and password scrambled by `g_crypt.encrypt`, with a key
    stored in the same settings file (`modules/startup/startup.lua`, `uuid`). Anything that can read that file can read
    the password. The screen also has Stay Logged In and Auto Login boxes.
  - The login server can already make real sessions: a random key, stored as a SHA-256 hash, with an expiry
    (`deploy/login-server-overrides/src/database/account.go`). Canary looks them up in
    `src/account/account_repository_db.cpp`.
  - Canary's password-hash log leak (#4143) is already fixed in our build (`00-upstream-4143.diff`).
- **The game login's encryption key is public.** The client sets `OTSERV_RSA` (`modules/gamelib/const.lua`,
  `game.lua`), the key every OT server shares. Our `key.pem` is its private half, which is published with every OT
  server. So anyone who records a player's traffic can read the game login packet, and with it that session key
  (today: the e-mail and the password).
- **D44 (owner, 2026-10-02) already approved** "the client updating itself from our website" and "an installer (Inno
  Setup)". Inno Setup 6.7.3 (10.1 MB, signed Pyrsys B.V.) and OTClient 4.1's **DirectX build** (72.9 MiB) are
  downloaded and hash-checked. In `deploy/CLIENT-PLAN.md` section 5 these are still "todo", with the whole-world
  minimap, hunt guide, equipment presets, the Downloads page details and the Android notes.
- **The login screen** (D58): the AI painting (five heroes, the moon, the werewolf, our castle), the gold LunarisOT
  logo, embers, the moon icons, login news and hints, the event calendar, the boosted creature
  (`deploy/ltc/client/`; `deploy/ltc/login-shot.ps1` takes its pictures). The character list has outfits but no
  sorting.
- **Options:** OTClient's `modules/client_options` (`options.lua`, `options.otui`, `data_options.lua`, `keybins.lua`)
  with our overlay changes (PATCHES, Lunaris Client rows), and the Helper's own settings window (signed off: D46-D48).
- **Android:** the APK carries the same Lua; `deploy/ltc/android/LunarisStartup.smali` (D57) wipes `game_data` when the
  version code changes, so a new APK unpacks fresh files. Any in-app update of Lua files must fit with that. The APK
  key: `deploy/ltc/ANDROID.md`.
- **Release:** `deploy/ltc/build-ltc.ps1` builds the Windows zip and, with `-Android -AndroidVersionCode N`, the APKs
  (Android is at version code 6). It stamps the version label "date commit", and its style and Lua checks
  (`check-styles.ps1`, `check-lua.ps1`) stop a bad build. It puts the downloads in `deploy/out` and `website/files`.
  The client exe is OTClient 4.1's own release build; the APK is its release APK, repacked. The Downloads page belongs
  to the website chat.
- **Server:** Canary v3.6.1 with ported upstream fixes, protocol 15.11, our engine build of 52 diffs
  (`deploy/canary/fixes`, `make-fix.ps1`, `build-canary.ps1`; `deploy/WHEEL-ENGINE-PLAN.md`). The login server is
  opentibiabr/login-server (Go), patched through `deploy/login-server-overrides` and `deploy/build-login-server.ps1`
  (PATCHES, "Login server").
- **Building C++ here:** our engine builds on this PC (`deploy/canary/build-canary.ps1`: Visual Studio's build tools
  at `C:\CrystalBuildTools`, our own vcpkg in `tools\vcpkg`). For the client we hold only D44's 31 OTClient source files
  (0.9 MB). Its full 4.1 source, its vcpkg packages and, for Android, the NDK would be new downloads.

## The work

Priorities: **must** before launch, **should** if it fits, **could** only if all else is done and stable.

### A. The client updates itself (must)

- **Research first:**
  - OTClient 4.1's updater end to end: its API, which checksum `HTTP.download` and `filesChecksums` use, data.zip vs.
    our unpacked folder, how `updateFiles`, `updateExecutable` and `restart` behave on Windows and Android, and what
    can't be replaced while running.
  - Its licence, and how RubinOT and others ship updates.
  - How the client can check a signature: in Lua, or with a small C++ binding (Security, 2).
- **Decided** (no need to ask; 🛑 only if research shows one can't work):
  - Updates are static files under `website/files/update/<channel>/`: a signed manifest plus the files, stored under
    their hash and served by the web server. No PHP, nothing that can break.
  - Channels: `stable` for players, and `test` for my copy and your test client, picked in a settings file (not in
    Options). The feed address is fixed in the client; the "change URL" button goes.
  - Android: the same signed updates for Lua and data, if research shows they work beside D57. Otherwise new APKs
    only: the client says one is out and opens the Downloads page.
- **For players:**
  - Only changed files download, with progress, speed and retries.
  - No network: the client starts and says so.
  - An interrupted or refused update never leaves a broken client.
  - A **Repair** button (as in RubinOT's footer) checks every file and fixes the broken ones.
  - The version label shows in Options.
- **Release tooling:** `build-ltc.ps1` (or a step beside it) writes and signs the manifest from the built client and
  stages the files for upload. Hosting them and the VPS sync are the website chat's: message it with exactly what to
  serve, in which order, and the cache rules (Security, 4).

### B. What's new (the changelog screen) (must)

- **When it shows:** on the first start of each new version, and from a button afterwards.
- **The look:** an aesthetic changelog window in our theme: the login painting, the gold logo, parchment or navy
  cards like the website's (D49). It has dated entries, older ones a page back, and a **Continue** button.
- **During an update** the same panel shows what is coming, beside the progress bar (as in RubinOT's launcher).
- **Safe text:** the notes travel inside the signed manifest and show as plain text (our own simple headings and
  bullets). Links open only our own website.
- **One source** for the client's changelog, in plain player words. Recommended: a file that the release step turns
  into the manifest's notes, which the website's changelog (D51, the website chat's) can read too. 🛑 Ask me.
- **Sizes:** it must work at 1280x800, 1020x644, on the phone (1066x480 too) and by touch.

### C. The launch screen while the client loads (must)

- **What it is:** after Continue, a **launch animation** in our theme while the modules load (as RubinOT's
  "Launching..").
- **Research how:** what OTClient can draw that early, and how to keep it moving while modules load: a module loaded
  first, and the rest loaded in steps between frames, without making any module start out of order. If only a small
  C++ change can show it early and smoothly, make it (see "C++, engine and server").
- **The art:** 🛑 show me two or three options, recommended first.
  - Our existing art in motion (the logo, moon, embers, heroes cropped from the painting) costs nothing.
  - New AI art goes through Weave (memory ai-art-weave: a quote and my OK for every run).
- **Start-up time is a feature:** measure from double-click to the login screen before and after. The launch screen
  must not make the client slower; if loading can get faster, do it.

### D. Options (must)

- **Research deep, with sources:**
  - RubinOT's options (my photos, their wiki and videos).
  - Real Tibia 15.11's options (tibia.com's manual, TibiaWiki).
  - What OTClient Redemption 4.1 already has but hides or doesn't wire up.
  - Then take stock of our Options window and the Helper's settings.
- **Recommend per option:** keep, add, change or leave out, each with why. It must fit our vision: Optional-PvP, no
  bot features (D6; the Helper's limits, D43 and D46), plain player words, phones as first-class. 🛑 Show me the list
  grouped as the window will be, with pictures of the new window.
- **Every option shown must work end to end:**
  - Built through the client, plus the server or datapack where needed (C++ where truly necessary). No fake toggles.
  - Kept in the settings, taking effect without a restart where possible; Reset restores the defaults.
  - The (i) help opens **our own card**: corelib tooltips never show on touch (LAUNCH-PLAN's finding "OTClient 4.1's
    touch and tooltip quirks").
- **Questions to settle in your research, not assumptions:**
  - Allow All to Inspect Me: does Canary support the permission?
  - Quick Loot All Corpses: how Canary's quick loot works.
  - Smart Walk and Dash Walk: OTClient's walking.
  - Auto Chase Off.
  - Show Spell Preview Tooltips.
  - Ask Before Buying Products and Ask Before Stowing Container Content: our store and stash windows.
  - Stay Logged In for Session and Quick Login: see Security, Logins (10-12).
  - Optimise Connection Stability: what it would really do, and whether Lua or C++.
  - Repair Minimap: we have no world map download yet (a D44 todo).
  - The clip recorder (Recordings): the ways are a recorder built into our client in C++ (e.g. with Windows' own
    Media Foundation encoder, NVENC where present), Windows Game Bar or OBS help in the window, or a separate program.
    Lay them out with costs, risks and licences (memory offer-ways-not-limits); 🛑 I pick.
  - ExitLag: not ours; say why.
- **Character list:** RubinOT sorts by level. Add sorting if you recommend it.

### E. The installer (should)

- Inno Setup 6.7.3: a Setup.exe with Start-menu and desktop shortcuts and an uninstaller.
- Installed **per user, no admin rights** (Security, 16), so the updater can write its own files.
- It keeps the player's settings on update and uninstall, unless asked.
- 🛑 The code-signing certificate (SmartScreen and Smart App Control warnings) is my money decision: research the
  current options and prices and lay them out.

### F. DirectX (could, D44)

Ship OTClient 4.1's DirectX build beside the OpenGL one (or our own DirectX build, if we build the exe), with a
Graphics choice (the updater or a restart picks the exe). Research its stability first, and keep OpenGL as the safe
fallback.

### G. Client findings to fold in when you touch the same files

All of these are tracked in `deploy/LAUNCH-PLAN.md`:
- The Options' language picker opens no panel.
- A tooltip can stay on screen on the phone after the finger lifts.
- The character list shows the world as "Open PvP" (LunarisOT is Optional PvP).
- The Helper's presets keep their names as settings-file tags: a ":" in a name may not read back.
- The Helper's auto-skinning can miss a one-hit kill.

## Security: the defaults to build with

Recommended in the forge chat (2026-10-04) at my request. They let us ship everything players expect (updates, quick
login, repair) without giving anyone a way into players' PCs or accounts.
- Build with them; no need to ask again. If your research finds a simpler way that is just as safe, use it and say so
  in the summary.
- Security must not cost players anything: the checks take a blink (measure them), and every refusal is one calm
  line that says what to do, with the details only in the log.
- Stop for me only at a 🛑.

**Updates** (an updater can run code on every player's PC: this chat's biggest risk)

1. **Sign on my PC; the web only hosts.**
   - The release step signs the manifest on this PC. The private key lives in `%USERPROFILE%\LunarisOT-signing`
     beside the APK key: never in git, never on the VPS or the website, never printed. A hacked website or VPS then
     cannot push a fake update.
   - The client trusts two public keys: the one in use, and a spare whose private key stays offline. A lost or leaked
     key is then replaced by an update signed with the other.
   - The test channel has a key of its own, which players' clients don't trust.
2. **The signature protects players; HTTPS is a second layer.**
   - Find out whether the client's HTTPS checks certificates (logins go through it too). If it doesn't, turning the
     checks on is a necessary C++ fix. Either way, design so a hostile Wi-Fi changes nothing.
   - Recommended scheme: RSA-3072 (e = 65537, PKCS#1 v1.5, SHA-256). Windows' own .NET signs it with no download.
   - The client checks it on PC and Android in the more reliable of two ways: OpenSSL's own verify through a small
     C++ binding (preferred if we build our own exe; check that the client links OpenSSL), or pure Lua with a few
     big-number multiplications, comparing the whole expected block byte for byte (never parsing it).
   - Ed25519 is fine too, if its check proves itself.
   - Prove it with official test vectors and our own good and bad signatures.
3. **SHA-256 for every file** (`g_crypt.sha256`), checked against the signed manifest before anything is replaced.
   The built-in checksums only spot changes; never rely on them for safety.
4. **The manifest:**
   - It holds a serial that only grows (an older manifest is refused, so nobody can push players back to an old,
     flawed version), the version label, the date, the notes, and each file's path, size and SHA-256.
   - Files are stored under their hash, so caches (Cloudflare) can keep them forever and never serve a wrong one. The
     small manifest is never cached for long.
   - Upload the files first and the manifest last, so a release appears all at once.
5. **Paths and sizes:**
   - Only relative paths inside the client folder, under a fixed list of top folders. Refuse "..", absolute paths,
     drive letters, ":", "\" and Windows device names (CON, NUL ...).
   - Nothing outside the manifest is ever deleted.
   - Size caps for the manifest and for each file; a download that grows past its stated size stops.
   - An HTML error page, garbage or a timeout means no update.
6. **All or nothing:**
   - Download into a staging folder beside the client (same drive) and check everything.
   - Then swap with a journal, so a crash or a power cut mid-swap is finished or rolled back at the next start.
   - Keep the last version's files for one rollback.
   - The exe is swapped by renaming (Windows allows renaming a running exe).
7. **Never block play:** if the feed is down or anything fails a check, the client starts with what it has. Only a
   **required** update stops it, with a clear message and the Downloads link. Required is a flag in the signed
   manifest, for the rare time old files can't work with the server.
8. **Privacy:** the update check is a plain request for a static file: no account, character or machine id.
9. **Repair** re-checks every file the manifest names and replaces the broken ones. It never touches the player's
   settings, hotkeys, minimap or screenshots.

**Logins** (the login key, Stay Logged In for Session, Quick Login)

10. **Our own game-login key.**
    - Make a new RSA key for the game login, 1024-bit (the 15.11 protocol's size, which the Standard Client needs).
    - The private half goes in `key.pem`: the VPS makes its own at install, never in git.
    - The public half goes in the Lunaris Client and in the Standard Client download (find how that one gets the OT
      key today; it gets ours the same way), and in our test tools (`setup/tibia-protocol.php`, `bot.php`,
      `test-game-login.php`).
    - Do it before the beta (14 Nov), so no player ever logs in with the published key. Then nobody holding the
      published OT key can read a recorded login.
11. **Real sessions:** switch to `authType = "session"` if research and tests show everything still works: the
    Standard Client, the Lunaris Client, the livestream viewers (`@livestream`, whose password field is the stream's
    password), the test bots and `setup/`, and the website. The password then never leaves the login request.
    - **Stay Logged In for Session** keeps the session key in memory only, until the client closes (as in real
      Tibia).
    - **Quick Login** keeps a token, never the password:
      - random, and stored on the server only as a hash;
      - for the game only: never the website, never enough to change the password or e-mail;
      - expiring (e.g. 30 days, renewed on use) and revoked by a password change;
      - tied to the device cookie the client already sends, if that helps;
      - kept on the PC with Windows' own protection (DPAPI; Android: its Keystore) if we build our own exe, otherwise
        with `g_crypt.encrypt`'s scramble (a token, unlike a password, can be cancelled).
      The website chat adds "log out everywhere" to the account page (message it).
    - **Remember Password** goes, replaced by Quick Login (the e-mail can still be remembered). The first start of the
      new version deletes any saved password from the settings.
    - If sessions can't be done safely before launch: keep today's boxes opt-in, say plainly on them what they keep,
      and track the switch as a finding.
12. **Limits and logs:** failed logins are rate-limited per IP and per account at the login server (check; add it if
    missing). Passwords, keys and tokens never reach a log.

**Options and the server**

13. **The server stays the authority:**
    - Every option that changes play is checked on the server: quick loot obeys loot rights, distance and cooldowns;
      the inspect permission is the server's to enforce; nothing goes past the Helper's limits (D43, D46).
    - Every new message the server accepts checks its size and values, and has a rate limit.
14. **No floods:**
    - No option may make a normal player hit the server's packet limit (`maxPacketsPerSecond = 25`). Test the busiest
      (dash walk, quick loot all, reconnect).
    - Reconnects back off with jitter, never storm, and never undo the server's idle or GM logout.
15. **Privacy and defaults:**
    - Privacy options (Allow All to Inspect Me) start at real Tibia's default or the private choice.
    - Ask Before Buying Products starts on.
    - Recordings and screenshots stay on the player's PC, never uploaded.

**Installer and Android**

16. **Per-user install** (`%LOCALAPPDATA%\Programs\LunarisOT`): no admin rights, no UAC prompt, and the updater
    writes only where the player can. Never ask players to turn off antivirus or add exclusions; no services or
    drivers.
17. **Code signing:** if we buy a certificate (E), sign the exe, Setup.exe and the uninstaller before their hashes go
    into the manifest.
18. **Android:**
    - APKs keep our signing key (Android refuses an update signed with another).
    - In-app updates, if used, follow the same rules and write only inside the app's own storage.
    - Never tell players to switch off Play Protect.

**Review**

19. Phase 4's adversarial review attacks exactly these:
    - a forged, older or oversized manifest;
    - path tricks;
    - a file swapped in transit, and an update cut off halfway;
    - a hostile Wi-Fi;
    - a recorded login, and a stolen or replayed token;
    - an option used to flood the server;
    - another player's gear read without permission.
    Every hole found is fixed and gets a test.

## C++, engine and server

**C++ in the client and the engine is allowed where truly necessary** (D65, my words above). No need to ask first; do it
the safe way, and tell me about each change in the summary:
- **Truly necessary:** Lua, the datapack or config can't do it properly (or only with a fragile workaround), and it
  matters for quality, reliability or safety. Likely examples:
  - certificate checks, if the client's HTTPS lacks them;
  - a trusted signature check;
  - DPAPI for Quick Login;
  - a crash fix;
  - a rule the server must enforce (the inspect permission).
  Where Lua does the job just as well, use Lua.
- **Small and on record:**
  - Each change is one small diff, kept like the engine's (`deploy/canary/fixes` with `make-fix.ps1`; for the client,
    a fixes folder and a build script of the same kind, with the source pinned to 4.1's tag and commit and vcpkg to a
    fixed baseline, so every build is the same).
  - Each has a PATCHES row, a tracker line and a test.
  - OTClient is MIT; mind the licence of anything new we link (e.g. FFmpeg's LGPL).
- **Compatible:**
  - Protocol 15.11 only. The Standard Client keeps working, and saves and the database stay compatible.
  - Android never breaks: a client change ships in the Android build too, or Android keeps a Lua fallback.
- **Stable:**
  - Before the first client change, build OTClient 4.1's tagged source unchanged (Windows OpenGL and DirectX; Android
    if its native part must change) and prove it behaves like the release with the full suites. Then add the diffs.
  - Engine changes pass the soak test.
  - Keep the previous exe and engine ready to roll back.
- **Downloads** (sources, toolchains, SDKs) still follow the download rule.
- 🛑 Only when a change alters how the game plays, or adds a big new part (such as a built-in clip recorder).

**The server:**
- **Login server changes** (sessions, Quick Login tokens, rate limits) are patched as before, through
  `deploy/login-server-overrides` and `build-login-server.ps1`, with PATCHES rows and Go tests.
- **The new game key** needs no C++: Canary reads `key.pem`, and the clients and tools take the public half.

## How to run this chat (efficiency)

- **Phase 1, research:** I allow a **multi-agent workflow** for the read-only research. Run parallel readers for:
  - OTClient's updater, HTTP and crypto;
  - RubinOT;
  - real Tibia's options and ours;
  - the login (sessions, the game key, what each could break);
  - what, if anything, truly needs C++, and what our own client build would take (Windows and Android).
  Then one synthesis. Cite every claim, and mark what you could not verify.
- **Phase 2, decisions:** one round of questions (the 🛑s), with pictures.
- **Phase 3, build:**
  - Order:
    1. the game key and sessions (they touch every login, so first, while nothing else moves);
    2. our own client build, if research shows client C++ is needed (unchanged first, proven by the suites);
    3. the updater and its tooling;
    4. the changelog screen;
    5. the launch screen;
    6. options by category;
    7. the installer;
    8. DirectX.
  - One build, one server and one suite at a time.
  - Reuse the harnesses: feasibility, the Helper, wheel and forge runners' pattern, `login-shot.ps1`,
    `deploy/ltc/feasibility/phone.ps1`, and `build-ltc.ps1 -TestMods` (with `-Out` a folder of your own).
- **Phase 4, review:** the adversarial security review (Security, 19), a review of each C++ diff for crashes and
  compatibility, and a review of each new option's behaviour (a workflow is fine). Then fix what is confirmed.
- **Keep it lean:** don't re-read big files you've already summarised, run targeted tests while building, and run the
  full suites once at the end.

## Tests

- **A new launch suite** (the client's timeline plus a local update feed). Cases:
  - no update;
  - a Lua/data update: files replaced, the changelog shown once, then never again;
  - an exe update, if supported;
  - a corrupt file: refused, nothing changed;
  - a forged manifest (bad signature): refused;
  - an older manifest: refused;
  - a path outside the folder: refused;
  - a file larger than stated: stopped;
  - an HTML error page instead of the manifest;
  - network down;
  - an update cut off halfway, and the client killed mid-swap: the journal finishes or rolls back;
  - the spare key taking over;
  - Repair;
  - the launch screen shown, and start-up time measured.
- **Logins**, with our own key and sessions:
  - both clients, a livestream viewer and the test bots log in;
  - a recorded login packet can't be read with the published OT key;
  - a session expires;
  - a Quick Login token works, expires, and dies with a password change;
  - a copied old token is refused.
- **An options suite:**
  - Every option, when toggled, has its effect checked: the client's state, and the server's where it applies.
  - It survives a restart, and Reset restores the defaults.
  - Check the layout at 1280x800, 1020x644 and both phone sizes, with a bottom-edge check as the wheel suite does.
- **By hand:** the phone by touch (`phone.ps1`) for the changelog, the launch screen, options and the (i) cards. Then
  the installer on a clean Windows user profile.
- **Must stay green:**
  - the feasibility run, the Helper, wheel and forge suites, the APK test, the Downloads page test, `check-facts.php`;
  - the soak test, if the engine changed;
  - a client we build ourselves passes all of them unchanged first, then again with our diffs (Android too, if its
    native part is rebuilt).

## Read first

- `deploy/CLIENT-PLAN.md` (the RubinOT comparison, sections 2 and 5) and the tracker `deploy/LAUNCH-PLAN.md` (D6, D31,
  D43-D48, D52, D57-D59, D65, the Phase 4 rows and findings).
- `deploy/PATCHES.md` (Lunaris Client; Login server), `deploy/ltc/ANDROID.md`, `deploy/DEPLOY.md` (`key.pem`,
  Cloudflare), `deploy/WHEEL-ENGINE-PLAN.md` and `deploy/canary/build-canary.ps1` (how our C++ builds are made).
- Memory notes: otclient-ltc, client-naming, canary-engine-pitfalls, ingame-text-style, website-capitalization,
  use-existing-resources, offer-ways-not-limits, ai-art-weave, say-lunarisot, security-enables-features.

## Hard rules (as always)

- **Limits:**
  - Client and engine C++: where truly necessary, the safe way ("C++, engine and server").
  - Compatibility: no 15.13+ packets (our clients speak 15.11), no .otbm edits.
- **🛑 Before downloading anything,** tell me the source, files and size. Keep binaries out of git unless I agree.
- **Keys and accounts:**
  - Signing keys and `key.pem` never go in git and never into a printed command line.
  - Use the test accounts in `setup/`; never print passwords (nor list process command lines that hold them).
  - Don't use my own characters for tests.
- **Server tests:**
  - Bot tests run one per `deploy/tests/run.ps1` call.
  - Never pipe or redirect `run.ps1` or `login-shot.ps1` (use Start-Process with output files: cutting their output
    skips their clean-up).
  - Never start a `run.ps1` while a suite runs.
- **Processes:**
  - Pick our canary.exe by path (`server\canary.exe`; the other canary.exe on this PC is my own project: leave it
    alone).
  - I may be playing on the local server: tell me before restarting it.
- **Builds:**
  - Rebuild my copy `deploy\out\LunarisClient` only when no client of it is running.
  - Build your test client into your own folder.
  - Commit before a release build: the version label gets a "+" when `deploy/ltc` has uncommitted changes.
- **Other chats:** the website and payments chat (`website/`, the Downloads page, payments) and the launch kit
  (`deploy/marketing/check-facts.php` reads the Downloads page's card texts). Message them before rebuilding
  `deploy/out` or `website/files`, and before touching anything they own.
- **Commits:** `git commit --only -F` with a BOM-less UTF-8 message file, staging only your own files.
- **Findings:** anything not fixed on the spot goes into the tracker as a finding.
- **Our own code only:** nothing of vBot's, RubinOT's or OTClient's proprietary wheel; no CipSoft art; no "Tibia" in
  our names.
- **Player text:** plain words, Title Case for titles and buttons, "LunarisOT" never "Lunara".

## At the end

- **Rebuild my copy and the downloads:**
  - the Windows zip (and the Setup.exe if built) and both APKs, with the Android version code +1 (it is 6 now);
  - publish the first signed update manifest;
  - run the APK, Downloads page and check-facts tests, and prove an update end to end from the published feed.
- **Keys:** tell me in plain words how to back up the new private keys (the update key, its spare, and the game key on
  the VPS), as `deploy/ltc/ANDROID.md` does for the APK key, and add that to my to-do.
- **Update** the tracker (D44's rows, the new decisions, the findings), PATCHES, CLIENT-PLAN and memory.
- **Give me a short plain summary:** what was built, what is tested, what is blocked, every C++ change and why it was
  necessary, and my decisions still waiting.
