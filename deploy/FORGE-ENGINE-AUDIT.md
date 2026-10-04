# Exaltation Forge and engine audit (2026-10-03)

A read-only multi-agent audit run in the wheel chat for the next chat (`deploy/FORGE-CHAT-PROMPT.md`), after the owner's
Lunaris Client crashed in the Exaltation Forge. Nine agents: four readers (the forge on the server, the forge in the client
with OTClient 4.1's C++ on GitHub, every upstream Canary engine commit since v3.6.1, our 35 engine diffs), one comparison of
all forge messages field by field, three adversarial verifiers (each told to refute) and one synthesis. Nothing in the
repository was changed; scratch copies only. **Verified, but confirm each item in the code before changing it.**

## What crashed the client

The client crashed on its own; the server sent nothing wrong. Confidence is high for the trigger and the call chain.

1. A full dump of this exact crash exists and was decoded. The dump is C:\Users\svega\AppData\Local\CrashDumps\LunarisClient.exe.14096.dmp (2026-10-03 20:42:52, 0xC0000374 at ntdll+0x117EB5, thread 15680). It was symbolized with the matching OTClient 4.1 release PDB: otclient_gl_x64.pdb from otclient\4.1\otclient-windows-solution-opengl.zip, whose GUID 3247DB508DCC4747B6D5C1B8B51B5532 (age 1) equals the dump's RSDS record. I re-read the symbolized stack (scratchpad stack_sym.txt). It runs:
   - UIManager::inputEvent, UIWidget::onMouseRelease, the Lua 'onMouseRelease' handler, lua_pcall;
   - LuaInterface::luaCppFunctionCallback, then the binder for void(const ThingPtr&, const Position&, const int&), which is g_game.move;
   - polymorphicPop<Position> throws LuaBadValueCastException, with the string 'nil' next to it on the stack;
   - the catch block calls lua_error, and LuaJIT unwinds through that still-active catch frame (lj_err_unwind_win, __CxxFrameHandler4, FrameUnwindToState);
   - a std::string is destroyed, _free_base runs, and Windows stops on a fatal heap failure.

2. The Lua code matches, and I re-read it. The owner uses Left Smart-Click mode (config.otml:29-30: classicControl false, smartLeftClick true; off by default).
   - In that mode UIItem:onMouseRelease (uiitem.lua:165-191) passes any click on a non-virtual item picture to processMouseAction.
   - For an item that can be picked up but not used, and is not a container, g_game.use returns nothing. gameinterface.lua:1124-1125 then calls g_game.move(useThing, useThing:getPosition(), 1).
   - An item drawn inside a window has no map position, so getPosition() returns nil.
   - The forge's grid pictures are not virtual; only '.transfer-requirement UIItem' is (game_forge.css:184-188).
   So clicking an item in the forge window crashes the client before any forge request is sent. That fits the empty forge_history, the absence of any forge error in logs/canary-20261003-152142.log, and the server's ping-timeout logout at 20:43:47.

3. The server side is ruled out.
   - Two independent readers compared all 12 forge message pairs, field by field, with OTClient tag 4.1 (commit dd5641492a71e966b96b8a91398b44bb3df67d88). The messages are 0xBF, 0xC0, 0xED, 0x86, 0x87, 0x88, 0x89, 0x8A, the 0xED error dialog, 0xEE, 0xA1 and 0xDA.
   - For normal inventories nothing is misaligned or read past the end.
   - The only desync the server can cause (one-byte counters past 255, or a full 65,500-byte buffer; see E3) needs 256 or more entries. It would show up as 'InputMessage eof reached', not as this stack.
   - Our 35 engine diffs touch no forge message.

Unverified: the exact heap mechanism (most likely a temporary string freed twice during the unwind), and which item the owner clicked (ask him, as the prompt already plans).

What this means:
- No engine change can cure this crash. C1 (client Lua) does.
- The underlying C++ flaw (lua_error called inside a catch block, still unchanged on OTClient main) means any Lua-to-C++ call that throws can crash the Windows client the same way.
- The 2026-10-02 dumps from the helper2 build are a different crash: an access violation from unbounded UIAnchorLayout::updateWidget recursion.

## The work list

C = client Lua (no client C++); E = engine C++ (our own Canary build: one diff per item in `deploy/canary/fixes/`, upstream
ports named `00-upstream-NNNN.diff`), or server Lua where said.

| Id | Priority | What |
|---|---|---|
| C1 | must | Client crash fix: Left Smart-Click on a forge item calls g_game.move with a nil position (client Lua) |
| E1 | must | Canary #4010: a normal fusion destroys one item and leaves an empty Exaltation Chest |
| E2 | must | Canary #4120, player.cpp part only: transfer by classification, priced at the donor tier |
| E5 | must | The forge trusts the client's pairing, convergence flag and pre-rolled outcome (server validation) |
| E4 | must | The portable forge request (0xED) and the missing forge session |
| C3 | must | Forge Lua rules that block or mislead players: the client half of E4/E5, plus error handling (client Lua) |
| C2 | must | Forge prices above 2,147,483,647 reach the Windows client's Lua as 32-bit values (server Lua + client Lua) |
| E7 | must | Canary #4143: failed logins write the stored password hash to the log |
| E8 | must | Canary #4058: paralysed players lose all speech (spells, chat, NPC talk) during the walk delay |
| E6 | should | Zone caches: creatures stored twice (once under ID 0); erasing expired entries corrupts the heap on Windows builds |
| E3 | should | Forge message values (D60 E3): history time, 0x87 counts, zero balances |
| E9 | should | Forge conversions drop their output on the floor when there is no room, and take the resources first |
| E10 | should | Fusion results are reported wrong: the two-tier bonus on class 4, and convergence history rows |
| E11 | should | Forge data is resent after every item added; 0xED has no throttle of its own (performance) |
| E12 | should | Canary #4133: two hidden healing combats and sounds on every player health combat (performance) |
| E13 | should | writeToOutputBuffer copies the whole 65,500-byte message on every send (performance) |
| C4 | should | Forge Lua display fixes: history paging, result window, price lookup, window leak (client Lua) |
| E14 | could | Small packet value fixes: resource type 0x56, Cyclopedia transcendence |
| E15 | could | Forge hardening for rare paths (dust maths, Store inbox, history text) |

## What each item became (forge chat, 2026-10-04)

Every item was confirmed in the code first and done; each engine diff is in `deploy/canary/fixes/`, built and installed
in our Canary (`server\canary.exe`, the official one kept), with its PATCHES row ("Our own engine build"). Tests: the
forge suite `deploy/ltc/feasibility/forge-run.ps1` (rounds 1-4, client and server checks), `p4_zone_cache`,
`p4_forge_dust_party`, a wrong-password login, the wheel suite, the Helper suite, the feasibility run, the soak test and
the forge on a phone by touch (numbers in `deploy/LAUNCH-PLAN.md`, Phase 4 forge row). Where the result differs from the plan above, it says so.

| Id | Became | Commit |
|---|---|---|
| C1 | `deploy/ltc/fixes/item-click-no-position.diff`: guards in `uiitem.lua` and every `g_game.move`/use path without a position in `gameinterface.lua` and the imbuing window. The crash reproduced in a test build (same stack as the owner's dump) and gone: 150+ clicks in four control modes plus a real posted click | b7083968 |
| E1 | `00-upstream-4010.diff`, as upstream | 0a176096 |
| E2 | `00-upstream-4120.diff`, its `player.cpp` half; the same-slot rule for a normal transfer kept (TibiaWiki: changing slots is what convergence adds), enforced by E5 | a0759053 |
| E3 | `e03-forge-packets.diff`: the four-value balance sender for prey, task points and the market; counts written as entries are written and capped; history dates in seconds | 99cc9929 |
| E4 | `e04-forge-session.diff`: the session as planned. **Differs:** the client's side button was not made history-only; by the owner's choice (D62) it opens real Tibia's window anywhere, conversions and the history work, Fusion and Transfer say a forge is needed (C3) | d5dfadc0 |
| E5, E10 | `e05-forge-checks.diff`: every check before the roll, pairing rules, plain-words refusals; the two-tier bonus by the class's maximum, convergence saved as successful. E10 checked by review: Canary's `forge_it.cpp` needs its test build (more downloads; not done) | 05b72317 |
| E6 | `e06-zone-weak-cache.diff`: owner-ordered sets, no locks | ba4c2237 |
| E7 | `00-upstream-4143.diff`, as upstream | 4510cc43 |
| E8 | `00-upstream-4058.diff`, as upstream | a5a38ef8 |
| E9 | `e09-forge-conversions.diff`: a dry run first, the core before its slivers go | 8e27c440 |
| E11 | `e11-forge-data-refresh.diff`: one money, sliver and core update after the current task; 0xED answered at most every 250 ms | 21f85dea |
| E12 | `00-upstream-4133.diff`, its C++ half | 0e80eadc |
| E13 | `e13-output-buffer-copy.diff`: a direct append; one copy for a queued send | 763032a6 |
| E14 | `e14-packet-values.diff`: transcendence values; 0x56/0x57 never sent to 15.11 clients | 25e3f4b9 |
| E15 | `e15-forge-hardening.diff`: all four parts | 3edeebff |
| C2 | Owner's choice (D62): the exact table through extended opcode 102 (`tibiaot_forge_prices.lua`), the client's window prefers it; 0x86 unchanged | e9b8bab4, 9b8c7522 |
| C3 | `deploy/ltc/fixes/forge-window.diff`, all four parts. **Differs:** the reward wall's handler now listens only while the wall or one of its boxes is open, and stops at logout (rather than disconnecting in every hide path, which its own boxes need). The phone test found the forge's data message at login missed (OTClient starts a module's game one frame late): its handler connects at module load | 9b8c7522, 16c8219b |
| C4 | The same diff for (a)-(d); (e) as `cyclopedia-forge-values.diff` | 9b8c7522, 0d31ac2f |
| Found on the way | `html-deferred-style.diff` (HTML windows lost inherited styles: weakly held deferred calls; OTClient's tables' own deferred styles on a destroyed table); dust from influenced and fiendish creatures shared as in real Tibia (`data/libs/systems/exaltation_forge.lua`); the dust limit to 325 (`forgeMaxDust`, D62); phones never showed the forge's side button, nor the Cyclopedia's, the highscores', the bosstiary's or the reward wall's (`mainpanel-late-buttons.diff`, the phone test) | a8660b88, b1d180d8, 1b8c42f7, 84d32753 |

## Must (before launch)

### C1. Client crash fix: Left Smart-Click on a forge item calls g_game.move with a nil position (client Lua)

**What is wrong**

In Left Smart-Click mode, UIItem:onMouseRelease (uiitem.lua:165-191) sends every click on a non-virtual item picture to processMouseAction (gameinterface.lua:1047-1127). For an item that can be picked up but not used and is not a container:
- g_game.use(useThing) runs at line 1115. It returns nothing, and for an item without a position it also sends a use at 0xFFFF,0,0.
- Then g_game.move(useThing, useThing:getPosition(), 1) runs (1124-1125). An item drawn in a window has no position, so the position is nil.
- The C++ binder's Position cast throws, and OTClient 4.1's luaCppFunctionCallback calls lua_error inside its catch block. On Windows that corrupts the heap (0xC0000374), as proven by the symbolized dump.
The forge grid pictures are not virtual (game_forge.css:184-188). The same nil move exists at gameinterface.lua:1284-1286, 1365-1367 and 1397-1399 (Classic Controls and loot paths). Any Lua-to-C++ call that throws can crash the Windows client this way, and the C++ cannot change under the no-client-C++ rule.

**The fix**

A new client fix diff made with make-fix.ps1 (for example item-click-no-position):
1. uiitem.lua UIItem:onMouseRelease: after the existing 'local item = self:getItem()' check, add 'if not item:getPosition() then return false end'. This also stops the bogus use at 0xFFFF,0,0.
2. gameinterface.lua: skip the Left Smart-Click item branch when useThing:getPosition() is nil. Guard each g_game.move(x, x:getPosition(), 1) at 1125, 1285, 1366 and 1398 with 'local p = x:getPosition(); if p then ... end'.
3. Optional: mark the forge's display pictures virtual in game_forge.css, then check that cell selection (the parent div's onclick) still works.
4. Search the shipped modules for other C++ calls on click paths that are fed a getPosition() or getItem() result that can be nil.

**Files:** `deploy\ltc\fixes\ (new fix diff)`, `deploy\out\LunarisClient\modules\game_interface\widgets\uiitem.lua`, `deploy\out\LunarisClient\modules\game_interface\gameinterface.lua`, `deploy\out\LunarisClient\modules\game_forge\game_forge.css`

**Source:** Our own fix. Evidence: crash dump LunarisClient.exe.14096.dmp, symbolized with the matching OTClient 4.1 PDB (audit M1).

**Conflicts with our diffs:** None: this is not an engine diff and touches none of our 35. No existing deploy\ltc fix touches uiitem.lua or gameinterface.lua; only deploy\ltc\upstream\1818-forge-timers.diff touches game_forge.

**Test**

In the test build (build-ltc.ps1 -Out <full path>\deploy\out\forge), in Left Smart-Click mode and again in Classic Controls with loot mode 2:
- open the forge at a town forge and from the side button;
- click every item picture in every tab (fusion, convergence, transfer, conversion, history).
Expected: no crash, and selection still works. Also click items in the market, NPC trade and Cyclopedia windows to check nothing else broke. Add a feasibility step that clicks a forge grid item.

### E1. Canary #4010: a normal fusion destroys one item and leaves an empty Exaltation Chest

**What is wrong**

getForgeItemFromId(id, tier) returns the first non-imbued container item with that id and tier (player.cpp:5882-5897). A normal fusion names the same id twice (the stock client always does, game_forge.lua:727-736), so both lookups (10991, 10997) return the same copy. Then:
- the chest is added (11070);
- the copy is removed (11077; resetParent at container.cpp:932);
- the second removal fails (game.cpp:2640-2643) and the function returns (11084-11090).
Result: one item gone, an empty chest 37561, nothing else taken, no history row, and the log line '[Log 2] Failed to remove forge item'. Each retry destroys another copy, because the window keeps its stale lists (C3).
This is item loss, not the 'item-saving exploit' the prompt and D60 describe. The transfer half cannot happen on v3.6.1: a tier-0 donor fails tiers.contains at player.cpp:11318.

**The fix**

Export the src hunks of upstream bd6217f3 as deploy\canary\fixes\00-upstream-4010.diff:
- player.hpp:1622: getForgeItemFromId(uint16_t itemId, uint8_t tier, const std::shared_ptr<Item> &exclude = nullptr) const;
- player.cpp:5884: skip item == exclude;
- 10997: pass firstForgingItem;
- 11293: pass donorItem.
Confirm it on our source first (it applies with zero offset). Ship it in the same build as E5: with E1 alone, the outcome re-roll exploit becomes free.

**Files:** `server\src\creatures\players\player.cpp`, `server\src\creatures\players\player.hpp`, `deploy\canary\fixes\00-upstream-4010.diff (new)`, `deploy\PATCHES.md`

**Source:** Upstream opentibiabr/canary #4010, commit bd6217f3 (merged 2026-07-01; not in v3.6.1 fe0f932).

**Conflicts with our diffs:** None. In player.cpp, a03 edits addExperience/removeExperience and b12 edits getSkillLevel, which are different functions. No diff of ours touches player.hpp. In a scratch copy, 00-upstream-4010 applies before a01 with no offset, and v3.6.1 + {4010, 4058, 4072, 4120, 4133, 4143} + our 35 passed check, apply and reverse check 41/41 in name order (not compiled).

**Test**

- Two identical tier-0 class-4 items: both consumed; the chest holds the upgraded item (plus the kept second item on bonus 4/5/6/8); dust, gold and cores taken once; one history row.
- A single copy (crafted request, or the Lunaris convergence grid picking the same entry): refused before any change. No chest; item, dust and gold kept.
- Upstream forge_it.cpp cases if the test build works on this PC.

### E2. Canary #4120, player.cpp part only: transfer by classification, priced at the donor tier

**What is wrong**

v3.6.1's forgeTransferItemTier never checks the receiver's classification (player.cpp:11286-11298). It also charges the result tier's regular price (11317-11325):
- class 4, tier 2 to tier 1 costs 8,000,000 (item_tiers.lua:41) instead of TibiaWiki's 20,000,000 (item_tiers.lua:46);
- a class-2 tier-2 donor costs 750,000 while the Lua shows 5,000,000.
#4120 charges the donor tier's regular price with the result tier's cores, which matches TibiaWiki and the Lua. It adds a class-equality check and a tier-0 donor check (a no-op with our tier table).
It also removes the same-slot rule from 0x87's normal-transfer receiver lists (protocolgame.cpp:6199, 6214). TibiaWiki, as quoted by a verifier, says Convergence 'allows players to transfer tiers from different body slots', so cross-slot transfer is a convergence feature. One reviewer advised following upstream instead; the prompt says real Tibia wins.

**The fix**

Port #4120 as deploy\canary\fixes\00-upstream-4120.diff with its player.cpp hunks only. Leave out its protocolgame.cpp hunk, so the 0x87 lists keep v3.6.1's rule: same class and same slot group.
Record it in PATCHES as a partial port, 'to confirm' on TibiaWiki's Exaltation Forge page. E5 enforces the slot rule on the server. If TibiaWiki says normal transfer is cross-slot, take the full patch instead.

**Files:** `server\src\creatures\players\player.cpp`, `deploy\canary\fixes\00-upstream-4120.diff (new)`, `deploy\PATCHES.md`

**Source:** Upstream opentibiabr/canary #4120, commit 7ef12bc6 (merged 2026-09-10), player.cpp hunks.

**Conflicts with our diffs:** Needs E1 first: its context line is getForgeItemFromId(receiveItemId, 0, donorItem), and 00-upstream-4120 sorts after 00-upstream-4010. In player.cpp, a03 and b12 edit other functions. Scratch: applies in name order with offsets only (-267/-1120). If the protocolgame.cpp hunk were kept, a06 and b16 would shift by -10 lines only.

**Test**

- Class-4 tier-2 donor to a class-4 tier-0 receiver in the same slot: 20,000,000 gold, result-tier cores (1) and 100 dust taken.
- Class-2 tier-2 donor: 5,000,000.
- The price the window shows equals the charge.
- A crafted class-4 to class-2 transfer is refused.
- The 0x87 receiver lists are unchanged (same class and slot).

### E5. The forge trusts the client's pairing, convergence flag and pre-rolled outcome (server validation)

**What is wrong**

(a) Checks depend on the roll. Game::playerForgeFuseItems rolls success and bonus before validating (game.cpp:10876-10892). forgeFuseItems then skips:
- the dust check on success + bonus 1 (player.cpp:11012);
- the core check on success + bonus 2 (11019-11020);
- the gold, classification and max-tier checks on success + bonus 3 (11027-11054).
Every rejection returns before the first change (11070). So a client can resend 0xBF every 250 ms until it gets 'success with the cost waived': about 8% per try on the dust route, 0.25% for bonus 3.
(b) No pairing checks. Normal fusion never checks secondItemId == firstItemId. Convergence never checks class 4 or same slot. At tier 0 any non-imbued item qualifies, even one gold coin from a stack (5882-5897, 10991-11055). Convergence prices are 0 for classes 1-3 (item_tiers.lua:105-106; removeMoney(0) returns true, game.cpp:3153-3155), and convergence always succeeds (11106-11133). So a class 1-3 item gains a tier for 130 dust.
(c) Even with #4120, convergence transfer is not limited to class 4. Class 1-3 convergence transfers cost 0 gold and lose no tier.
(d) The class max-tier check lives only in the skipped gold block (11035-11039), and setTier caps only at forgeMaxItemTier (item.cpp:633-643).
The stock UI keeps v3.6.1's normal-transfer pairing (receivers are filtered by donor group, game_forge.html:517-518). But game_forge.lua is a plain, editable file, and g_game.forgeRequest sends any ids.

**The fix**

Our own diff on top of E1 and E2, named to sort after d01 (for example e05-forge-checks.diff, made with make-fix.ps1).
In forgeFuseItems, before any change:
- reject unless the first item's classification is above 0;
- normal fusion: secondItemId == firstItemId;
- convergence: both items class 4 and the same slot key sendOpenForge uses (two-handed counts as hand, protocolgame.cpp:6088-6093);
- always require tier + 1 <= (class 4 ? FORGE_MAX_ITEM_TIER : class) and tiers.contains(tier + 1);
- always require dust >= (convergence ? FORGE_CONVERGENCE_FUSION_DUST_COST : FORGE_FUSION_DUST_COST), cores >= coreCount (normal fusion), and money + bank >= (convergence ? convergenceFusionPrice : regularPrice).
Bonuses 1, 2 and 3 then only skip their own debit at debit time (11155-11188).
In forgeTransferItemTier, after #4120's checks:
- convergence only for class 4;
- normal transfer only within the same slot key (v3.6.1's listing rule).
Every refusal sends sendForgeError(RETURNVALUE_NOTPOSSIBLE) and consumes nothing. E10 goes in the same diff.

**Files:** `server\src\creatures\players\player.cpp`, `deploy\canary\fixes\e05-forge-checks.diff (new)`, `deploy\PATCHES.md`

**Source:** Our own fix (server reader F2, F3, F4; verifiers' M1 (engine) and M2 (packets)). Upstream main has none of these checks.

**Conflicts with our diffs:** None with our 35: none of them touches the forge functions. It edits the same functions as E1 and E2, so make it on the built tree after 00-upstream-4010 and -4120; name order guarantees that.

**Test**

Crafted g_game.forgeRequest calls from a test-only client module, each refused with nothing consumed:
- normal fusion with a different second id;
- class-2 convergence fusion;
- class-4 cross-slot convergence fusion;
- a gold coin as the tier-0 partner;
- class-2 convergence transfer;
- class-4 to class-1 transfer;
- cross-slot normal transfer;
- fusing a class-2 tier-2 item.
With 99 dust, 300 rapid normal-fusion sends: none succeeds.
The legitimate cases still succeed with the right costs: normal fusion; convergence fusion of two different same-slot class-4 items with one copy each; transfer; convergence transfer.

### E4. The portable forge request (0xED) and the missing forge session

**What is wrong**

OTClient's openPortableForgeRequest sends 0xED with no payload (protocolgamesend.cpp:1502-1506). That is the same byte as its prey request. Canary maps 0xED to parseSendResourceBalance (protocolgame.cpp:1525-1527, 3436-3455), which answers with 11 balance messages and never 0x87. So there is no crash and no disconnect, and the server never opens a forge for it.
The real gap: the server keeps no forge session. player:openForge only sends 0x87 (player_functions.cpp:4064-4076; exaltation_forge.lua:3-8), and the three Game handlers check only the 250 ms UI exhaustion (game.cpp:10862-10923).
Result: conversions work anywhere with the unmodified Lunaris Client, and so do fusion and transfer from lists cached at an earlier forge visit. Any client can send 0xBF from anywhere. Whether real Tibia 15.11 has a portable forge is unverified.

**The fix**

Our own diff (for example e04-forge-session.diff):
- Add 'bool m_forgeOpen = false; Position m_forgePosition;' to Player.
- Set them in PlayerFunctions::luaPlayerOpenForge (player_functions.cpp:4073), not in sendOpenForge, which re-runs after every result.
- Clear them in Player::closeForgeWindow (player.cpp:11540-11544; also reached on trade accept, on_trade_accept.lua:4-5) and on logout.
- Game::playerForgeFuseItems, playerForgeTransferItemTier and playerForgeResourceConversion (game.cpp:10862, 10895, 10910) answer sendForgeError(RETURNVALUE_NOTPOSSIBLE) unless m_forgeOpen && Position::areInRange<3, 3, 0>(player position, m_forgePosition).
- Keep 0xED as it is (prey and the Standard Client use it). History browsing (0xC0) stays open.
The client half is in C3.

**Files:** `server\src\creatures\players\player.hpp`, `server\src\creatures\players\player.cpp`, `server\src\lua\functions\creatures\player\player_functions.cpp`, `server\src\game\game.cpp`, `deploy\canary\fixes\e04-forge-session.diff (new)`

**Source:** Our own fix (packets F3; server reader F5).

**Conflicts with our diffs:** None: our diffs edit different functions in the same files (a03 luaPlayerSetLevel in player_functions.cpp; a04 and a06 playerWheelGemAction and b02 applyHealthChange in game.cpp). None of ours touches player.hpp.

**Test**

- At a town forge, every action works.
- After walking 4 or more squares away, or using the side button without visiting a forge: refused with the error dialog, nothing consumed.
- After a relog or a trade accept: refused until the forge is used again.
- GOD /openforge still works where the GOD stands.
- The prey window still gets its balances (0xED).

### C3. Forge Lua rules that block or mislead players: the client half of E4/E5, plus error handling (client Lua)

**What is wrong**

(a) The side-panel ForgeButton calls show(), which calls g_game.openPortableForgeRequest() (0xED: balances only). It opens a working window anywhere from cached data (game_forge.lua:58-63, 124-126, 157-173).
(b) The convergence-fusion target grid filters only by tier (game_forge.html:156), although the server groups candidates by slot. handleSelectTarget requires count >= 2 even for a different item (game_forge.lua:795-798). That blocks the ordinary convergence case and lets the same entry be both partners, which is E1's loss path.
(c) The server's error is not handled. Neither onCloseForgeCloseWindows (0x89) nor onServerError (the 0xED dialog) is registered (game_forge.lua:50-56). Errors are silent, or they open the reward wall's error box: it disconnects only in hide(true) (game_rewardwall.lua:404, 421-428). The window keeps waiting for 5 s, and forgeAction never checks waitingForResult (322-371), so retries go out at once.
(d) Wrong keys and checks:
- data.convergenceFusionDust (955) and data.dustToSilver (979) are not the C++ keys (convergenceDustFusion, dustToSliver);
- dustPercent and dustPercentUpgrade are ignored (978, 986);
- forgeAction and handleSelectTarget check normal dust (100) for convergence fusion (130) and convergence transfer (160) (331, 785);
- conversion.toggle uses <= (1151, 1160), while the server accepts exactly 60 dust and 50 slivers.

**The fix**

One forge fix diff (deploy\ltc\fixes), made after upstream/1818-forge-timers.diff.
(a) Remove openPortableForgeRequest from show(), so the window opens only from onOpenForge. Make the side button history-only, or remove it (the owner decides; real Tibia's portable forge is unverified).
(b) At html:156 add 'and item.slot == self.fusion.selected.slot'. In handleSelectTarget, require count >= 2 only when item.key == selected.key.
(c) Register onCloseForgeCloseWindows: cancel resultTimeout, set waitingForResult = false, call resetInfo, then hide or re-render. Register onServerError: show a forge-owned message box while the forge is visible or waiting. forgeAction returns while waitingForResult is set. In game_rewardwall, disconnect onServerError in every hide path.
(d) Read convergenceDustFusion and dustToSliver. Set necessaryDustToSliver = dustPercent * dustToSliver and the limit cost to dustMax - dustPercentUpgrade. Use the convergence dust costs. Use < in conversion.toggle.

**Files:** `deploy\ltc\fixes\ (new forge fix diff)`, `deploy\out\LunarisClient\modules\game_forge\game_forge.lua`, `deploy\out\LunarisClient\modules\game_forge\game_forge.html`, `deploy\out\LunarisClient\modules\game_rewardwall\game_rewardwall.lua`

**Source:** Our own fix (packets F3, F4, F8, F10; server verifier M1).

**Conflicts with our diffs:** Client only, so none of our 35 engine diffs. It must apply after deploy\ltc\upstream\1818-forge-timers.diff, which also edits game_forge.lua.

**Test**

Forge suite:
- the side button no longer opens a remote action window;
- convergence fusion of two different class-4 same-slot items (one copy each) is enabled, and cross-slot partners are not offered;
- a server refusal (walk away after E4) shows a forge message and clears the waiting state, and the reward wall no longer pops up;
- dust to slivers works at exactly 60 dust;
- convergence fusion is blocked under 130 dust and convergence transfer under 160.

### C2. Forge prices above 2,147,483,647 reach the Windows client's Lua as 32-bit values (server Lua + client Lua)

**What is wrong**

The server writes u64 prices in 0x86 (protocolgame.cpp:5986, 6007, 6014). OTClient 4.1 hands them to Lua with pushInteger(long) (luavaluecasts_client.cpp:1887; luainterface.h:338), and long is 32-bit on Windows. We have 13 class-4 prices above 2^31 (item_tiers.lua:65-89):
- 8 become 0, so the button silently does nothing: fusion into tiers 8-9, convergence fusion into tiers 6-9, convergence transfer from donor tiers 8 and 10, and normal transfer of tier-8 and tier-9 donors;
- 5 show wrong prices.
Android (arm64) and the Standard Client are not affected.

**The fix**

Owner decision. Recommended: the server sends the exact tier price table to OTClient users through an extended opcode (Player.sendExtendedOpcode, data/libs/functions/player.lua:59-71), at login and in exaltation_forge.lua before player:openForge(), following the override/PATCHES rule. The client registers that opcode in game_forge.lua, and getPrice prefers it (Lua numbers are exact up to 2^53). 0x86 stays unchanged for the Standard Client.
Alternative: cap item_tiers.lua prices below 2^31, which departs from real Tibia.
Later, only with an approved OTClient build: pushNumber at luavaluecasts_client.cpp:1887.

**Files:** `server\data\scripts\actions\objects\exaltation_forge.lua`, `server\data\libs\functions\player.lua`, `server\data\scripts\systems\item_tiers.lua`, `deploy\out\LunarisClient\modules\game_forge\game_forge.lua`

**Source:** Our own fix (packets F1).

**Conflicts with our diffs:** No C++, so none of our 35. On the client it goes in the forge fix after upstream/1818-forge-timers.diff. Whether our client already uses some extended opcode ids is unverified; pick a free one.

**Test**

Windows test client:
- a class-4 tier-7 pair shows 2,500,000,000 for fusion into tier 8 and sends the request when the gold is there;
- convergence transfer from a tier-6 donor shows 5,250,000,000;
- the Standard Client is unchanged.

### E7. Canary #4143: failed logins write the stored password hash to the log

**What is wrong**

With authType 'password' (config.lua:465), every failed game-world login goes through Account::authenticatePassword (reached from iologindata.cpp:37-40). It logs the stored password hash (account.cpp:311, getPassword()). This is outside the forge, so it needs the owner's OK (see notes).

**The fix**

Port the src hunk of 27226a63 as 00-upstream-4143.diff. It logs the account id instead (m_account->id exists, account.cpp:23).

**Files:** `server\src\account\account.cpp`, `deploy\canary\fixes\00-upstream-4143.diff (new)`

**Source:** Upstream opentibiabr/canary #4143, commit 27226a63.

**Conflicts with our diffs:** None. No diff of ours touches account.cpp; the patch base c48a288 is our blob and applies with no offset.

**Test**

A wrong password on a test account at the game world: the log shows the account id and no hash. Grep the server log for the hash's first characters.

### E8. Canary #4058: paralysed players lose all speech (spells, chat, NPC talk) during the walk delay

**What is wrong**

Game::playerSaySpell returns true while walkExhausted() (game.cpp:7211-7214), so Game::playerSay returns at 7154-7156. While a paralysed player is inside the walk delay after a step (player.cpp:3097-3118; also set when paralysis lands, 6166-6168, 6199-6201), everything they say is dropped: spells such as exura and utani hur, chat, channels, NPC talk and private messages. This is outside the forge, so it needs the owner's OK.

**The fix**

Port 593de82e as 00-upstream-4058.diff. It removes those 4 lines; the walkExhausted checks on item use (game.cpp:4406, 4544, 4673) stay.

**Files:** `server\src\game\game.cpp`, `deploy\canary\fixes\00-upstream-4058.diff (new)`

**Source:** Upstream opentibiabr/canary #4058, commit 593de82e.

**Conflicts with our diffs:** None in practice. game.cpp also carries a04 and a06 (playerWheelGemAction) and b02 (applyHealthChange), which are different functions. Scratch: applies at -248, and our game.cpp hunks shift by -4.

**Test**

Paralyse a test character, step, then immediately cast exura, say hi to an NPC and talk in a channel: all go through. Using an item while walk-exhausted is still refused as before.

## Should (before launch if time allows)

### E6. Zone caches: creatures stored twice (once under ID 0); erasing expired entries corrupts the heap on Windows builds

**What is wrong**

Zone caches are unordered_sets of weak_ptr. They are hashed by pointer, or by getID() for creatures, and the hash becomes 0 once the entry expires (zone.hpp:91-131).
(a) Map::placeCreature calls Tile::internalAddThing, which calls Zone::creatureAdded before creature->setID() (map.cpp:346; tile.cpp:1650-1651; zone.cpp:249-263; game.cpp:1373-1377). So every placed creature enters creaturesCache under ID 0, and again under its real ID (afterCreatureZoneChange, game.cpp:12139-12141). creatureRemoved erases only the real-ID entry (zone.cpp:265-273).
(b) weak::lock erases expired entries by iterator (zone.hpp:136-139). MSVC recomputes the bucket from the current hash (0) rather than the bucket the node sits in, leaving a dangling bucket pointer: heap corruption in our Windows builds.
The callers are Soul War Ebb and Flow (globalevent-ebb_and_flow_change_maps.lua:55 and 112), whenever players or monsters are in that zone. On Linux (the VPS) there is no corruption, but getCreatures returns placed creatures twice, and ID-0 entries pile into one bucket. They hold monster memory and make inserts slower until the restart. Upstream logged a crash from this pattern (evidence.md:73).
It becomes must if any Windows host (the local server is one) serves players. It is outside the forge, so it needs the owner's OK.

**The fix**

Extract only the zone part of upstream 9365c1c4 (#4030):
- weak::set becomes std::set<std::weak_ptr<T>, std::owner_less<std::weak_ptr<T>>>, and Zone's erase calls follow (zone.hpp/zone.cpp, about 45 lines);
- skip its mutex, which only #4030's threads need.
Owner-based keys survive both the ID change and expiry, which removes the duplicates and the bucket bug together.

**Files:** `server\src\game\zones\zone.hpp`, `server\src\game\zones\zone.cpp`, `deploy\canary\fixes\e06-zone-weak-cache.diff (new)`

**Source:** Upstream opentibiabr/canary #4030, commit 9365c1c4 (zone extract only; the rest of #4030 is left for later).

**Conflicts with our diffs:** None: no diff of ours touches the zone files.

**Test**

Lua test: make a Zone over a small area, spawn 20 monsters, kill 10, call zone:getCreatures(). Each live creature comes back exactly once, with no stale entries. Repeat 1,000 spawn and kill cycles during the soak, and run Ebb and Flow with monsters killed in its zone. The server stays up (ideally run once on a Debug build with iterator checks).

### E3. Forge message values (D60 E3): history time, 0x87 counts, zero balances

**What is wrong**

All 12 forge message pairs match OTClient 4.1 byte for byte for normal inventories, so no layout mismatch explains the crash. Value bugs remain:
(a) The 0x88 createdAt is milliseconds cut to u32 (protocolgame.cpp:6398; getTimeMsNow, tools.cpp:537-540; stored in ms, player_forge_history.cpp:59, 94). Clients read Unix seconds, so dates are wrong or blank.
(b) 0x87 counts:
- the fusion count is a uint8_t written as u16 (6100-6107, 6117);
- the per-slot convergence count and the donor-id count are one byte (6142, 6159, 6170-6171);
- writes are dropped silently once the 65,500-byte buffer is full (networkmessage.cpp:190-194, 283-285).
Past 255 entries or with a full buffer, the counts stop matching the entries; the client hits 'InputMessage eof reached' and drops the rest of the packet (latent).
(c) sendResourcesBalance writes all 7 types and fills missing values with 0 (protocolgame.cpp:5518-5530; protocolgame.hpp:386). The dust setters (player.cpp:11546-11583), prey (10147), task hunting (10160-10397) and sendMarketEnter (protocolgame.cpp:5687) pass fewer values. The client is then told it has 0 slivers and 0 cores, plus 0 dust and 0 task points after a prey, task or market update, until the next full refresh.

**The fix**

Our own diff (for example e03-forge-packets.diff):
(a) protocolgame.cpp:6398 becomes msg.add<uint32_t>(static_cast<uint32_t>(history.createdAt / 1000)); this fits until 2038.
(b) Make the fusion counter uint16_t. Patch every count placeholder with the number of entries actually written. Stop at 255 entries for one-byte counts. Check msg.canAdd(entrySize) before each entry.
(c) Send only what changed:
- dust setters: sendResourceBalance(RESOURCE_FORGE_DUST, ...); drop the send in add/removeForgeDustLevel (11574, 11581), since the limit travels in 0x86/0x87;
- prey: RESOURCE_PREY_CARDS, plus bank and money where they changed;
- task hunting: RESOURCE_TASK_HUNTING, plus bank and money where they changed;
- market enter: bank and money.

**Files:** `server\src\server\network\protocol\protocolgame.cpp`, `server\src\creatures\players\player.cpp`, `deploy\canary\fixes\e03-forge-packets.diff (new)`

**Source:** Our own fix (packets F6, F9, F11; server reader F7, F9, F11).

**Conflicts with our diffs:** None: in protocolgame.cpp, a06 edits the include, getClientBytesLeft and parseWheelGemAction, and b16 edits the Cyclopedia stats and AddPlayerSkills, which are different functions. It would share sendOpenForge only with #4120's protocolgame hunk, if that hunk were ever taken.

**Test**

- History dates equal the action time in the Lunaris Client and the Standard Client.
- A GOD test character with 256 or more fusable (id, tier) pairs gets a 0x87 that parses: no eof in the client log, and counts equal entries.
- With the forge open, gain dust from a kill, reroll prey and open the market: slivers and cores stay correct in the window.

### E9. Forge conversions drop their output on the floor when there is no room, and take the resources first

**What is wrong**

DUSTTOSLIVERS and SLIVERSTOCORES add their output with internalPlayerAddItem's default dropOnMap = true (game.hpp:222), without checking room or capacity (player.cpp:11446-11456, 11466-11481). With a full backpack:
- the slivers or the core land on the tile (game.cpp:2842-2852);
- the call returns NOERROR, the dust or slivers are taken, and history says 'Converted'.
SLIVERSTOCORES removes the slivers before the core exists, and a failed CreateItem leaves NOERROR, so the slivers vanish.
Harder to reach: removeMoney failing after the upgrade (11127-11131, 11181-11185), which E5's gold pre-check makes near-impossible, and removeItemCountById ignoring removal results (5254-5262; see E15).

**The fix**

Our own diff (for example e09-forge-conversions.diff):
- dry-run g_game().internalAddItem(player, item, INDEX_WHEREEVER, 0, /*test*/ true), then call internalPlayerAddItem(player, item, /*dropOnMap*/ false);
- SLIVERSTOCORES creates and adds the core first, then removes the slivers;
- on failure, send sendForgeError(RETURNVALUE_NOTENOUGHROOM) and take nothing.

**Files:** `server\src\creatures\players\player.cpp`, `deploy\canary\fixes\e09-forge-conversions.diff (new)`

**Source:** Our own fix (server verifier M2; server reader F6).

**Conflicts with our diffs:** None: none of our 35 touches the forge conversion code.

**Test**

With a full backpack and no capacity, dust to slivers and slivers to core are refused with 'not enough room': nothing taken, nothing on the floor, no history row. Normal conversions still work.

### E10. Fusion results are reported wrong: the two-tier bonus on class 4, and convergence history rows

**What is wrong**

The 'two tiers' bonus (7) applies only when tier + 2 <= getClassification() (player.cpp:11196-11198). For class 4 (maximum tier 10, config.lua:166) the extra tier never applies from tier 3 upward, yet bonus 7 is still saved and sent (11267, 11272; protocolgame.cpp:6350).
Convergence fusion saves the rolled success (10988), so about half of all convergence fusions are logged 'Unsuccessful' although the item was upgraded. Lunaris shows only that first word (game_forge.lua:1242-1247).

**The fix**

In the same diff as E5 (same function):
- if (bonus == 7) { classMax = cls == 4 ? FORGE_MAX_ITEM_TIER : cls; if (tier + 2 <= classMax) setTier(tier + 2); else bonus = 0; }, placed before history.bonus is set;
- history.success = convergence || success.

**Files:** `server\src\creatures\players\player.cpp`, `deploy\canary\fixes\e05-forge-checks.diff (same diff as E5)`

**Source:** Our own fix (server reader F8 and F10; packets F13 root cause verified).

**Conflicts with our diffs:** None with our 35. It edits the same function as E1 and E5.

**Test**

Call forgeFuseItems with success and bonus 7, in a forge_it-style test or through a test-only hook:
- a class-4 tier-3 item becomes tier 5, with bonus 7 in history;
- a class-4 tier-9 item becomes tier 10, with bonus 0 recorded.
A convergence fusion's history row says 'Successful'.

### E11. Forge data is resent after every item added; 0xED has no throttle of its own (performance)

**What is wrong**

Game::addItemBatch calls sendForgingData() inside its per-item loop (game.cpp:2782-2784), and internalPlayerAddItem calls it on every success (2854-2856). Each call rebuilds 0x86 and runs parseSendResourceBalance: two walks over the inventory and stash, then 11 messages.
Example: player:addItem(3031, 10000) makes 100 stacks, which means about 100 walks and 1,200 messages. NPC purchases hit it once per created item. 0xED has no throttle of its own; only the connection cap of 25 packets/s applies (config.lua:73).
Caution, checked by me: this per-item call is today the main thing that refreshes the client's inventory-money balance after items are added. The other senders are the NPC sale list (protocolgame.cpp:5566-5591), the imbuement window (8888-8889) and market enter (5687). The forge's gold check reads player:getTotalMoney() (game_forge.lua:191), which presumably comes from those balances (unverified in OTClient's source). So removing the call outright could leave gold checks stale.

**The fix**

Our own diff (for example e11-forge-data-refresh.diff):
- remove both sendForgingData() calls;
- instead, mark the player's balances as changed and queue one dispatcher event that sends RESOURCE_INVENTORY_MONEY, RESOURCE_FORGE_SLIVER and RESOURCE_FORGE_CORES once, only when the added items include money, slivers or cores;
- keep the full sendForgingData at login (protocolgame.cpp:7531), forge open (6285), results, and conversions (player.cpp:11509).
Optional: a dedicated 250-500 ms timestamp for 0xED (not the shared UI exhaustion).

**Files:** `server\src\game\game.cpp`, `server\src\creatures\players\player.cpp`, `server\src\creatures\players\player.hpp`, `server\src\server\network\protocol\protocolgame.cpp`, `deploy\canary\fixes\e11-forge-data-refresh.diff (new)`

**Source:** Our own fix (packets verifier M3; server reader F14 and F16).

**Conflicts with our diffs:** None: our game.cpp diffs edit only playerWheelGemAction and applyHealthChange.

**Test**

- player:addItem(3031, 10000) gives one money update and no 0x86. Count the messages with a packet log in the test-only client module.
- After an NPC purchase and after a quest reward with slivers and cores, the forge window and the client's gold checks show the right balances.

### E12. Canary #4133: two hidden healing combats and sounds on every player health combat (performance)

**What is wrong**

WeaponProficiency::applyOn runs twice on every player health combat, healing spells included (combat.cpp:682, 770-772). Each run starts a zero-value healing combat with a healing sound (weapon_proficiency.cpp:1378-1405), sent to every spectator (combat.cpp:1571-1572, 1610-1611), even for players without the proficiency perk. This is outside the forge, so it needs the owner's OK.

**The fix**

Port the C++ half of 04b83b51 as 00-upstream-4133.diff:
- return early when the stat is 0;
- drop the healing sound;
- add the VIP login and logout sounds (the enums already exist, creatures_definitions.hpp:1466-1467).

**Files:** `server\src\creatures\players\components\weapon_proficiency.cpp`, `server\src\creatures\players\components\player_vip.cpp`, `deploy\canary\fixes\00-upstream-4133.diff (new)`

**Source:** Upstream opentibiabr/canary #4133, commit 04b83b51 (C++ half; the Lua half is already ported).

**Conflicts with our diffs:** None: no diff of ours touches these files, and it applies cleanly.

**Test**

- Hit and heal as a player without the perk: spectators get no extra healing sound.
- Damage and healing values match a scripted combat run before the change.
- A VIP logging in plays the sound.

### E13. writeToOutputBuffer copies the whole 65,500-byte message on every send (performance)

**What is wrong**

The lambda captures msg by value (protocolgame.cpp:1031-1044, re-read by me), and NetworkMessage holds a std::array<uint8_t, 65500> (networkmessage.hpp:208; const.hpp:16). So every outgoing message is copied in full before its real bytes are appended. That happens on the synchronous path too, and twice (into std::function) on the async path.
The cost has not been measured; it multiplies every burst, such as the forge's 13-message sequences. Upstream reworked this function inside #4030 (not ported). This is outside the forge, so it needs the owner's OK.

**The fix**

Our own diff (for example e13-output-buffer-copy.diff):
- on the synchronous path, append directly with no lambda: getOutputBuffer(msg.getLength())->append(msg), plus the livestream broadcast;
- on the async path, capture one heap copy (std::make_shared<NetworkMessage>(msg)) or only the bytes in use.

**Files:** `server\src\server\network\protocol\protocolgame.cpp`, `deploy\canary\fixes\e13-output-buffer-copy.diff (new)`

**Source:** Our own fix (server reader F15).

**Conflicts with our diffs:** None: a06 and b16 edit other functions in protocolgame.cpp.

**Test**

Build, then run the wheel and forge suites. Run a 10-bot soak (with the owner's own canary.exe project paused) and compare CPU and memory before and after. Login, map, chat and livestream (if used) all behave normally.

### C4. Forge Lua display fixes: history paging, result window, price lookup, window leak (client Lua)

**What is wrong**

(a) History paging: the server's page index is 0-based, but the Lua treats it as 1-based (game_forge.lua:1224, 1227, 1252-1270). With 2 pages, page 2 cannot be reached; with 3, the buttons skip pages.
(b) Result window:
- bonus 4 shows the wrong kept tier (536-541);
- bonuses 5-8 have no label or item (516-546);
- the text always says 'transfer attempt' (424, 432);
- 'transfer.selected == -1' compares a table with -1 (521).
(c) The transfer price lookup depends on pairs() walking two keys in order (270).
(d) hide() destroys the window without g_html.destroy (140-155; controller.lua:237-251), so every close leaves an HTML document behind.
(e) The client labels the Cyclopedia transcendence and amplification values as dodge and damage reflection (protocolgameparse.cpp:6186-6199).

**The fix**

(a) page = (tonumber(page) or 0) + 1; lastPage = math.max(tonumber(lastPage) or 1, 1); remove line 1227. Previous sends currentPage - 2, Next sends currentPage.
(b) Bonus 4: math.max(rightTier - 2, 0). Add labels and items for bonuses 5-8 (bonus 6 uses rightTier). Pick fusion or transfer from result.actionType. Use transfer.selected.id == -1.
(c) Read prices[class][donorTier] directly, which matches the server after E2.
(d) hide() calls self:destroyUI().
(e) Check the Cyclopedia module's labels.

**Files:** `deploy\out\LunarisClient\modules\game_forge\game_forge.lua`, `deploy\ltc\fixes\ (same forge fix diff as C3)`

**Source:** Our own fix (packets F5, F7, F13, F14; packets verifier M4).

**Conflicts with our diffs:** Client only; none of our 35.

**Test**

- History with 0, 1, 2 and 3+ pages (rows inserted by the suite, then restored).
- The result window for each bonus.
- Memory stays flat over 100 forge open/close cycles.

## Could (small, optional)

### E14. Small packet value fixes: resource type 0x56, Cyclopedia transcendence

**What is wrong**

(a) RESOURCE_WHEEL_OF_DESTINY = 0x56 would be written as u64 (server_definitions.hpp:72; protocolgame.cpp:5532-5542), but OTClient 4.1 reads types 86 and 87 as u32 (protocolgameparse.cpp:873-875). Nothing sends it today; future wheel work would desync the client.
(b) Cyclopedia misc stats:
- addDouble(getForgeSkillStat(CONST_SLOT_LEGS), false) passes false as the precision (protocolgame.cpp:4748; networkmessage.cpp:174-177), so the equipment transcendence value arrives as 0;
- line 4750 is a constant 0.09;
- amplification is written twice.

**The fix**

- Guard sendResourceBalance so 0x56 and 0x57 are never sent to 15.11 clients (comment it for future wheel work).
- Line 4748 becomes addDouble(getForgeSkillStat(CONST_SLOT_LEGS, false)).
- Replace the 0.09 with the real value or 0.0.

**Files:** `server\src\server\network\protocol\protocolgame.cpp`, `deploy\canary\fixes\e14-packet-values.diff (new)`

**Source:** Our own fix (packets F12 and F14; server reader F18).

**Conflicts with our diffs:** b16-small-fixes also edits sendCyclopediaCharacterMiscStats (wheel momentum, lines 4740-4745, right next to these). Make this diff after b16 on the built tree; an e-prefixed name sorts after it.

**Test**

With transcendence on the legs, Cyclopedia misc stats show the decimal value in both clients. A grep finds no sender of 0x56.

### E15. Forge hardening for rare paths (dust maths, Store inbox, history text)

**What is wrong**

(a) Unsigned underflows: INCREASELIMIT computes dustLevel - 75 (player.cpp:11493-11499). removeForgeDusts and removeForgeDustLevel apply std::max<uint64_t>(0, x - amount) after the subtraction has already wrapped (11560-11565, 11578-11583). Reachable only from Lua with a bad amount; getNumber clamps negatives and /removedusts clamps.
(b) Store inbox contents can be used in the forge (CONST_SLOT_LAST = STORE_INBOX, creatures_definitions.hpp:382-385; getAllInventoryItems(true), player.cpp:5730-5759), and results are new CreateItem objects without the store flag. Impact unverified: no forgeable store item was found.
(c) History texts hard-code '100 dust' and '1 cores' and repeat the donor on every transfer line (11640-11724). Transfers never set dustCost or coresCost, and bonus, cost and gained are not saved (player_forge_history.cpp:54-61, 91-94; schema.sql:320-324).
(d) removeItemCountById ignores the result of internalRemoveItem (5254-5262).

**The fix**

- Clamp the subtractions; INCREASELIMIT refuses below 75; compute the sliver cost in uint64.
- Give the forge lookups and the 0x87 listing an ignoreStoreInbox flag, and reject isStoreItem().
- Put the real costs and the receiver's name and tier in history texts, and save bonus, cost and gained.
- removeItemCountById subtracts only what was really removed.

**Files:** `server\src\creatures\players\player.cpp`, `server\src\creatures\players\player.hpp`, `server\src\creatures\players\components\player_forge_history.cpp`, `server\src\server\network\protocol\protocolgame.cpp`, `deploy\canary\fixes\e15-forge-hardening.diff (new)`

**Source:** Our own fix (server reader F6, F10, F12, F13; engine verifier M5).

**Conflicts with our diffs:** None: none of our 35 touches these forge functions.

**Test**

- Lua removeForgeDusts(huge) gives 0, not 1.8e19.
- A forgeable item in the Store inbox is not listed.
- Transfer history text shows the real dust, cores and receiver.

## Left for later (with the reason)

- Canary's performance rewrite: #4009, #4023 and #4030, plus their follow-ups #4036, #4073, #4080, #4124 and #4134. Why later:
  - size: about 10,500 changed src lines in about 100 files, a change to the threading model and new config keys;
  - conflicts: #4009 conflicts with a06-gem-index (protocolgame.cpp:57; a06's getClientBytesLeft assumes v3.6.1's XTEA framing), and a07 then fails too;
  - no tagged release contains it yet (latest v3.6.1; main is still at 04b83b51), and upstream says its own Linux, integration and 72-hour gates remain mandatory (evidence.md:74);
  - our 10-bot soak already passed (WHEEL-ENGINE-PLAN.md:28).
  Take it with the next tagged Canary release (D39), on staging with a soak test. Only its zone fix is taken now (E6).
- The 15.13/15.25 protocol move: #3982, #4020, #4022, #4051, #4056, #4090, #4115. Never apply #4021, or #3982's core.hpp hunk alone: CLIENT_VERSION 1513 would lock out every 15.11 client (protocolgame.cpp:931). At that move:
  - remake a04: #4020's 15.25 gem-action path calls the PlayerWheel functions directly and skips checkGemAtelierAccess;
  - remake a06 and a07;
  - re-check b16 against #4020 (same Cyclopedia functions) and #4090 (getExtraPoints, next to b16's getWheelPoints);
  - delete 00-upstream-4117 and 00-upstream-4118, which are already upstream.
  31 of our 35 diffs still apply to main.
- #4080 (lifetime of spawn and NPC callbacks): on v3.6.1 it can only crash during shutdown. Pending scheduleSpawn lambdas can run after SpawnsMonster::clear in Game::shutdown (game.cpp:9187), while the dispatcher keeps running through createDatabaseBackup (canary_server.cpp:530-534). A hand port is +122/-50 lines in 7 files and changes SpawnMonster's move semantics. Take it if the daily restart shows shutdown crashes, or with the upgrade.
- #4134 and #4073 (connection clean-up). On v3.6.1, #4134's case is only log noise: there is one network thread and a std::list queue. #4073's case needs a dispatcher backlog over 30 s (connection.cpp:73). Both patches apply only on top of #4030; small hand ports are optional later.
- #4098 (clear the spectator cache at shutdown): not needed on v3.6.1. Every shutdown path removes players first (game.cpp:864-869), and cached monsters and NPCs use no services in their destructors. Optional 2-line insurance in CanaryServer::shutdown (canary_server.cpp:530-535).
- #4072 and #4078 (guard for monster spell conditions): unreachable with our data. All 326 spell conditions in the loaded datapack are damage types that condition.cpp:327-335 handles. The 13-line guard is optional.
- Config-gated or not relevant to us:
  - #4121: hotkeyAimbotEnabled is true (config.lua:33);
  - #4122: shrine storage is off (config.lua:362);
  - #4033 Expert PvP: we are a no-pvp world, and it needs DB migration 59;
  - #4049: staff speed only;
  - #4054: our manage_monster.lua already refreshes renamed monsters;
  - #4039: no behaviour change;
  - #4140 and #4141: missing includes, needed only if the Linux build on the VPS fails on them.
- Upstream watch list (still open upstream):
  - #4126 depot and market hardening: depot data is saved only after a successful load, the market locker packet 0xF6 stays whole, and stale delayed item-use retries are dropped. Re-check before launch.
  - #4142: IP throttle maps are never pruned; our daily restart limits the growth.
  - #4127: quest portals checked before entry.
- Client C++ (needs an OTClient build, which breaks the no-client-C++ rule; the owner's call):
  - LuaInterface::luaCppFunctionCallback calls lua_error inside its catch blocks (OTClient 4.1 luainterface.cpp, unchanged on main). Any C++ exception in a Lua-to-C++ call can corrupt the Windows client's heap. C1 avoids the known case.
  - pushInteger(long) cuts the forge price and createdAt to 32 bits on Windows (luavaluecasts_client.cpp:1861, 1887).
  Report both upstream with the symbolized stack.
- Wheel, Phase 4 signed off for now (room for improvement):
  - d01's Divine Grenade supreme mod takes off 1 s at stage 3, not 2 s, because the engine never lowers a cooldown below half (spells.cpp:826-827). The real Tibia value is unverified.
  - b10 blocks dismantling a domain's last gem, but switchGemDomain can still rotate that gem away (built player_wheel.cpp:1339-1376). Real Tibia's rule is unverified.
  - b03 puts 'break;' on the same line as the call in 15 cases (cosmetic).
  - PATCHES wording: the 00-upstream-4118 row (different base header) and the d01 row.
  - The Linux/GCC build of the 35 diffs (row 'Our own Canary build on the VPS').
  - Never send resource type 0x56 without E14's guard.
- Forge history at scale: all rows are loaded at login with SELECT * (player_forge_history.cpp:46), kept without a limit and scanned in full on every add (24-34). A failed forge-history save throws and aborts the whole player save (iologindata.cpp:274-276). Add a cap and make that save non-fatal later; not urgent at launch volumes.
- Forge results lose item attributes, because they are fresh Item::CreateItem objects instead of clones (player.cpp:11092, 11136, 11385). This matters only for custom attributes or charges on forgeable items. Revisit together with E15's Store inbox check.
- The other client crash (the deploy\out\helper2 dumps of 2026-10-02: an access violation from unbounded UIAnchorLayout::updateWidget recursion) is a different bug. Investigate it on its own.

## Notes

Paths: file:line citations are relative to C:\Users\svega\TibiaOT. Server line numbers are v3.6.1's server\src; in the built tree (deploy\out\canary-build) they shift by a few lines (a06 adds 9 lines near the top of protocolgame.cpp, and b16 moves the Cyclopedia lines). OTClient 4.1 = opentibiabr/otclient@dd5641492a71e966b96b8a91398b44bb3df67d88.

ORDER: workItems are listed in suggested work order: C1 (the crash), E1, E2, E5 (with E10, same function, one diff), E4, C3, C2, E7, E8, E6, E3, E9, E11, E12, E13, C4, E14, E15. C items are client Lua (C2 also server Lua), not engine. E items are engine diffs in deploy\canary\fixes.

WHO APPROVES WHAT:
- D60 (LAUNCH-PLAN.md:105) covers E1-E5 and the other forge items: E3, E9, E10, E11, E14, E15.
- E6 (zone), E7 (#4143), E8 (#4058), E12 (#4133) and E13 (output-buffer copy) are outside the forge, and D60 says those need the owner. His message in this chat ("apply necessary engine fixes to make sure we are optimized and without conflicting code that will cause crashes like this") reads as that OK. Record it as a new decision row (next free D number) and widen PATCHES.md:198, which still says "D54, D55: the Wheel of Destiny's C++ fixes only". If unsure, ask at the first stop.
- Owner decisions to ask, recommended option first:
  1. C2: an extended opcode, or capping prices below 2,147,483,647.
  2. E2: keep the same-slot rule for normal transfer (confirm on TibiaWiki).
  3. C3: remove the side-panel forge button, or make it history-only (whether real Tibia has a portable forge is unverified).

CORRECTIONS to deploy\FORGE-CHAT-PROMPT.md and the D60 row:
- E1 is item loss (one copy destroyed, an empty chest, nothing else taken), not an item-saving exploit. Its transfer half cannot happen on v3.6.1. The prompt's test "fusion with one copy changes nothing" holds only after the port.
- E2: #4120 also removes the same-slot rule from 0x87's receiver lists. TibiaWiki makes cross-slot transfer a convergence feature, so port only its player.cpp part and record it as a partial port.
- E3: there is no layout mismatch. The real problems are value units and widths (createdAt in ms, the client's 32-bit price push) and counter widths that only fail past 255 entries.
- E4: openPortableForgeRequest sends 0xED, the same byte as the prey request and Canary's RequestResourceBalance. The server already never opens a forge for it (no crash, no disconnect). The real gap is that the server keeps no forge session.

DROPPED, because a verifier refuted them:
- The server reader's F17 (one core table per tier): no mismatch with the shipped item_tiers.lua.
- #4098 as "necessary" (see leaveForLater).
- The engine verifier's M2 claim that the stock client offers receivers of another class or slot. I re-read game_forge.html:517-518: receivers are filtered by the donor's group (item.slot = group index, game_forge.lua:847-851), so the stock UI keeps v3.6.1's same-class, same-slot pairing. Edited clients do not, hence the server checks in E5.
Also corrected: protocolgame.cpp:5687 is sendMarketEnter, not the NPC sale list.

RE-CHECKED BY ME (read-only):
- the crash's Lua path (uiitem.lua:165-191, gameinterface.lua:1047-1127) and the symbolized stack (scratchpad stack_sym.txt);
- the zone ID-0 path (map.cpp:344-350, tile.cpp:1646-1661, game.cpp:1373-1385 and 12125-12141, zone.cpp:249-273, zone.hpp:91-145) and its only Zone:getCreatures callers (Ebb and Flow :55 and :112);
- #4058's target (game.cpp:7154-7156, 7211-7214);
- writeToOutputBuffer's copy of the whole message (protocolgame.cpp:1031-1044);
- the item-add sendForgingData calls (game.cpp:2782-2784, 2854-2856) and every other money-balance sender;
- the forge's gold source (game_forge.lua:191).
I did not open config.lua or any OTClient wheel file, and changed nothing.

BUILD:
- Diffs apply in name order (build-canary.ps1:52-59).
- Suggested names: 00-upstream-4010, -4058, -4120 (player.cpp part), -4133 and -4143, using src hunks only (the tests\ hunks don't apply to our src-only tree). Then our own eNN-<name>.diff matching the item id: e03, e04, e05 (with E10), e06, e09, e11, e13, e14, e15. Make each with make-fix.ps1 on the built tree, so it sorts after d01; e14 must come after b16.
- A scratch run of v3.6.1 + {4010, 4058, 4072, 4120, 4133, 4143} + our 35 passed check, apply and reverse check 41/41 in name order. It was not compiled.
- E5 must ship in the same build as E1; otherwise E1 makes the re-roll exploit free.
- Each diff gets a PATCHES row and a test.

TESTS, as WHEEL-ENGINE-PLAN.md sections 3 and 6 say:
- build-canary.ps1 applies every diff;
- upstream's forge_it.cpp cases, if a test build works on this PC;
- crafted-request tests from a test-only client module;
- the forge suite, and the wheel suite (it shares the engine);
- the storage check and a short soak. Ask the owner to pause his own canary.exe project first, and tell him before restarting server\canary.exe.
- The VPS row lists the new diffs.

WORKLOAD (the owner's question): use max.
- The crash's root cause is already proven, so no parallel hunt is needed.
- The engine set is small and conflict-free: five clean upstream ports, the zone extract and about eight small diffs of our own in player.cpp, game.cpp and protocolgame.cpp.
- The hard part is careful reasoning and testing in one sequence: forge rules against TibiaWiki, crafted requests, the forge and wheel suites, one rebuild and a soak. That is what max is for.
- Extra is too light for E5 and the forge suite.
- Ultracode only pays off for the big parallel jobs left for later (the #4009/#4023/#4030 rewrite or the 15.25 move: about 100 files and a threading change), or if C1 does not stop the crash and an OTClient C++ investigation is needed.

PHASE 4: the owner signs off the wheel for now (his message). Record it in LAUNCH-PLAN.md, with the room-for-improvement items from leaveForLater as tracker findings (owner rule: unfixed findings go into the tracker).

Evidence kept outside the repo, in the session scratchpad C:\Users\svega\AppData\Local\Temp\claude\C--Users-svega-TibiaOT\a10e2f90-2c62-46ee-935f-9909c8ccce50\scratchpad:
- stack_sym.txt, mdmp.php and pdbsym.php (the decoded crash stack);
- chain.ps1, ports.ps1 and portsfirst.ps1 (the patch-order runs);
- the otc41_* copies of OTClient 4.1 files.
The dump itself: C:\Users\svega\AppData\Local\CrashDumps\LunarisClient.exe.14096.dmp.

## Sources

- The workflow run `wf_e0daf6a4-272` (wheel chat); every agent's full answer is in its journal (session folder, not in git).
- The crash dump `%LOCALAPPDATA%\CrashDumps\LunarisClient.exe.14096.dmp` and OTClient 4.1's release PDB from
  `otclient\4.1\otclient-windows-solution-opengl.zip` (matching GUID), both on this PC only.
- `deploy/upstream/canary-v3.6.1-to-main.md`, the upstream patches on github.com/opentibiabr/canary, OTClient tag 4.1
  (commit dd5641492a71e966b96b8a91398b44bb3df67d88).
