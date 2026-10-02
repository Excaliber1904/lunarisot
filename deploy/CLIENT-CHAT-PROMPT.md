# Prompt for the client chat (Phase 4: Lunaris Client up to standard)

Written 2026-10-01 at the end of chat 5 for the owner to paste into a new chat. Everything below the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). This chat has one job: bring the **Lunaris Client**
(our branded OTClient 4.1 for PC and Android) up to the standard of RubinOT's client, so LunarisOT can compete with
them. Work like the previous chats: read `deploy/LAUNCH-PLAN.md` first (Phase 4 rows, decisions D6, D22, D31-D34),
then `deploy/PATCHES.md` (section "Lunaris Client"), `deploy/ltc/` (`build-ltc.ps1`, `ANDROID.md`, `LICENSES.txt`) and
`deploy/DEPLOY.md`. At every 🛑 ask me with AskUserQuestion, recommended option first, in plain words. One commit per
change, every change tested, quality over speed.

**No bot features.** RubinOT ships none and D6 bans them: no cavebot, no targeting or auto-attack, no vBot, no Magebot,
nothing that walks, attacks or loots by itself. Our four built-in helpers (D33: heal, mana, haste, ring; all off until
the player turns them on) stay as they are. If something RubinOT has sits near that line (their "Caster" tab casts
spells and runes at targets), list it with the D6/D22 question and let me decide.

**RubinOT is installed on this PC.** I downloaded it so you can look through it:
- installer `C:\Users\svega\Downloads\Setup-RubinOT-21.0.0.exe` (374 MB)
- installed client `C:\Program Files (x86)\RubinOT 2.0\` (`RubinOT.exe` and its files)
- launcher data `%LOCALAPPDATA%\rubinot-launcher` and `%APPDATA%\rubinot-launcher`

Look through these files (read only: list folders, read configs, Lua modules, layouts/OTUI, settings, the launcher's
files) to learn which features, windows, options and settings their client has and how they are laid out. Their code,
art, sounds, fonts and texts are theirs: never copy them into our client, our website or git. We build our own versions
(own code, own or properly licensed art) of what we decide to have. Don't log in to their servers.

Then review **RubinOT's server from the outside** (rubinot.com and its public pages: features, rates, systems, wiki,
download page, news) for what makes players choose them, and what we could implement on our side (server, website or
client) to compete. Things we already know (research 2026-10-01, see the Phase 4 research row): their download page
lists anti-aliasing, themes, minimap, action bar, auto-loot, quest tracker and market browser, with system requirement
boxes; a 2025 video shows their "RTC Helper": healing by health % (spells or potions), auto-eat, gold exchange,
reconnect and a "Caster" tab. Aurera's download page has tabs (OTClient, client 10, Android, a Magebot link and a tab
of "needed things": Visual C++ runtime, .NET Framework 4.8.1, DirectX) and explains what each download is for.

Versions (checked 2026-10-01): RubinOT runs protocol **15.20** on 13 of its 14 worlds (otservlist; their Europe world
15.00) with its own engine and its own client "RTC", which is an **OTClient Redemption fork** (its log shows
Redemption 4.x's texture atlas; its art is packed in encrypted files). We run 15.11 on Canary v3.6.1; Canary's main
branch targets 15.25 but has no release yet, and the owner's plan (D39) is to move to the newest stable release when one
exists. Our client is OTClient Redemption **4.1**, the newest release; its main branch is 20 commits ahead, all classified in
`deploy/upstream/otclient-4.1-to-main.md`: port the Lua-side fixes into our overlay first (#1816 market amounts read in
the wrong number base - verify with one market offer -, #1812 the login race that can freeze the inventory panel,
#1787 `uipathresolver.lua`, #1835, #1818, #1819, then the small ones), as the Phase 6 row "Upstream sync" says. **The owner's goal is
the Lunaris Client as the main client** (D31 kept the official client as the recommended one for now): plan what that
needs, above all our own Wheel of Destiny window (OTClient's is under a proprietary licence we cannot ship).

What our client has today and its known gaps: OTClient 4.1 on our 15.11 server, 33 of 34 systems pass in the
feasibility run (`deploy/ltc/feasibility/run.ps1 -Ltc`); Cyclopedia > Character shows some "?" fields; the Wheel of
Destiny window is our stub (OTClient's own is under a proprietary EULA); modal windows are narrower than the official
client's; the boosted-creature panel on the login screen stays empty; there is no Hint panel; Microsoft fonts were
removed; three OTClient crashes are worked around (memory note otclient-ltc). Android: two APKs (with and without
sounds, D34), not yet tested on my phone (needs the VPS or the LAN).

Deliverables:
1. A comparison table: feature by feature, RubinOT's client vs the Lunaris Client vs the official 15.11 client (have /
   missing, how hard for us, licence risk, worth it for players).
2. The same for the server and website side: what RubinOT offers that we lack, with a recommendation each.
3. A 🛑 menu with your recommendation; then build my picks, showing me the design first (screenshots of the client
   from Windows), with tests (the feasibility harness and new checks) for each.
4. A Downloads page as clear as RubinOT's and Aurera's: system requirements per download, what each one is for, a
   "needed things" box (runtimes), all in plain words; checked in the browser at 1280 px.
5. Android: whatever the comparison shows is missing on phones; prepare my phone test steps.
6. Tracker rows, PATCHES rows, memory, and a short plain summary at the end (done, tested, blocked, my decisions still
   waiting).

Hard rules (as always): no engine C++, no 15.13+ packets, no .otbm edits; the client changes stay Lua/config/assets of
OTClient 4.1 unless I approve building OTClient from source (ask me first: it is a big step). 🛑 before downloading
anything: tell me the source, files and size; keep binaries out of git unless I agree. Use the test accounts in
`setup/` (never print passwords); bot tests one per `run.ps1` call; never pipe or redirect `run.ps1` (Start-Process with
output files); pick our canary.exe by path. Commit with `git commit -F` and a BOM-less UTF-8 message file, staging only
your own files. Website pages: scannable, icon-led, RubinOT's wiki style. Anything not fixed on the spot goes into the
tracker as a finding.
