# NPC audit - verified findings

Verifier pass over `findings.json` (23 findings). Every cited file and line was re-opened. Engine behaviour was checked in `server/src`, and real-Tibia values were checked against TibiaWiki raw pages.

Result: 22 confirmed (several with corrections) and 1 uncertain (NPC-023). None refuted outright. Parts of NPC-009 and NPC-021 were refuted; details are under those findings.

Paths are relative to `C:/Users/svega/TibiaOT/server/`.

---

## NPC-001 - sev 1 - Angus crashes at the Spectral Stone step (Explorer Society blocked)
- **Locations:** `data-otservbr-global/npc/angus.lua:552` (also 151-153, 553-557). The working copy is `npc/mortimer.lua:595-604`.
- **Evidence:** `npcHandler:say("Good, just take this spectral essence ...", "As soon as you have charged ...", npc, creature)`. The second string becomes the `npc` parameter of `NpcHandler:say(message, npc, player, ...)` (`data/npclib/npc_system/npc_handler.lua:656`). The message is a string, so line 670 runs `addEvent(SayEvent, ..., npc:getId(), ...)` on a string. That raises "attempt to call method 'getId'", so lines 553-557 never run (TheSpectralStone=53, SpectralStoneDoor=1, QuestLine=53, spectral stone 4840). Topic 32 is reached only with SpectralStone==1 (the mission was taken from Angus, line 145). Mortimer's copy requires SpectralStone==2 (mortimer.lua:144). `actions_stone.lua:3/7` also expects the Angus path to reach 53. Upstream canary-main has the same line.
- **Player impact:** Players who took the research-report mission from Angus are stuck at QuestLine 52. The Astral Portals step and everything after it can't be reached, and a Lua error is logged on every attempt.
- **Fix:** In angus.lua:552, wrap the two strings in a table, as mortimer.lua:596-599 does: `npcHandler:say({ "...", "..." }, npc, creature)`.
- **Reason:** Code and engine path verified. Nothing else sets these storages.

## NPC-002 - sev 2 - Blue Valley monk NPCs are never spawned (monk vocation spells unobtainable)
- **Locations:** `data-otservbr-global/world/otservbr-npc.xml` (no entries), `npc/enpa_rudra.lua:36-128`, `npc/enpa-deia_pema.lua`, `npc/dahr-enpa_rahng.lua`, `npc/bodh_the_kan.lua`, `npc/dajcho_the_monk.lua`, `npc/chesa_the_guardian.lua`, `npc/saih_the_guardian.lua`, `npc/ambassador_manop.lua`, `scripts/blue_valley/monk_npcs_step_in.lua:17-20`, `config.lua:476`, `src/creatures/combat/spells.cpp:544-550`.
- **Evidence:** None of these names is in any world XML, including the runtime/annual ones. The only `Game.createNpc` calls are rashid.lua, oriental_trader.lua and spawns_npc_by_time.lua (Ghostly Wolf, Talila, Valindara). `toggleLearnSpells = true` makes spells.cpp:546 refuse any instant spell the player hasn't learned. Enpa Rudra is the only NPC that sells the monk-specific spells (tiger clash, swift jab, double jab, flurry of blows, spirit mend, chained penance, balanced brawl, the virtues, mentor other, focus serenity, etc.). The Blue Valley temple exists on the main map: TibiaWiki puts Enpa Rudra at 33604,31447,6, and a BOX of 33595-33612,31440-31452,6 shows it walkable.
- **Correction:** Monks can still be promoted: king_tibianus:201, queen_eloise:174, emperor_kruzak:179, emperor_rehal:129 and ishebad:52 pass `monk = true`. They can also learn generic spells elsewhere (light, haste, magic rope, light healing, ...). So the vocation isn't "unplayable", but every monk-only spell is unobtainable, apart from the 3 shrine spells. Enpa-Deia Pema's monk gear shop is also missing.
- **Player impact:** Monks can't learn any of their own attack or healing spells, and the Blue Valley pilgrimage NPCs and monk shop are absent.
- **Fix:** Add `<npc>` spawn blocks to otservbr-npc.xml (XML only) at the TibiaWiki positions, e.g. Enpa Rudra at 33604,31447,6. Check each tile with mapaudit BOX/DUMP. Fix NPC-018's keywords for these NPCs at the same time.
- **Reason:** Verified by search, map check and TibiaWiki (Enpa Rudra, Blue Valley, 15.00).

## NPC-003 - sev 4 (sev 2 if the client disconnects; needs a test) - 18 jewellers list "bounty talisman" id 51978, which the 15.11 client doesn't have
- **Locations:** augustin.lua:34, briasol.lua:103, carina.lua:106, chantalle.lua:87, edmund.lua:58, gail.lua:98, giri.lua:58, hanna.lua:138, ishina.lua:121, iwan.lua:68, jessica.lua:86, odemara.lua:58, oiriz.lua:58, talila.lua:69, tesha.lua:86, tezila.lua:57, valindara.lua:74, yonan.lua:29 (all in `data-otservbr-global/npc/`).
- **Evidence:** The appearances protobuf of the 15.11 client has 40,921 objects with max id 51950, and 51978 is absent. 51978 is not in items.xml either. `ProtocolGame::sendShop`/`AddShopItem` (protocolgame.cpp:5446-5486, 9252-9276) send the id unfiltered. `Items::getItemType` returns `items.front()` for unknown ids, so the entry can't be bought.
- **Player impact:** At best, a broken, unbuyable entry in every jeweller's trade window. The official client may error or disconnect on an unknown object id; this wasn't observed. The existing client.log has no related entries.
- **Test:** On the 15.11 client, say "hi", "trade" to Hanna (Thais) and watch for a disconnect or client error.
- **Fix:** Delete the 18 lines (task-board item, not ported).
- **Reason:** The data defect is certain. The severity depends on the client's reaction, so it is lowered to 4 until tested.

## NPC-004 - sev 4 (was 3) - Four priests sell "twist of fate" but grant the Embrace of Tibia (bless = 6)
- **Locations:** isimov.lua:64, rahkem.lua:71, rock_with_a_soft_spot.lua:60, tyrias.lua:65.
- **Evidence:** `bless = 6` with `cost = "|PVPBLESSCOST|"`. In blessing.lua:26-31, 1 = Twist of Fate and 6 = Embrace. 16 other twist-of-fate NPCs use bless = 1 (the auditor said 19). Upstream is identical.
- **Player impact:** Twist of Fate can't be bought from these four NPCs, and players who own Embrace are told they already have it. The price is the PvP formula: dearer than normal from level 121 to 519, and cheaper from 521 (50,000 vs 86,000 at level 1000).
- **Fix:** `bless = 1` in the four lines.
- **Reason:** Confirmed. Severity lowered because the main effect is the wrong blessing. The discount only applies above level 520 and saves gold on one blessing.

## NPC-005 - sev 3 - Infinite gold: The Librarian buys inkwells for 15, five NPCs sell them for 10
- **Locations:** the_librarian.lua:110 (buy 20, sell 15); bertha.lua:119, gorn.lua:154, perod.lua:126, shiantis.lua:120, thomas.lua:66 (buy 10).
- **Evidence:** Lines verified. The Librarian is spawned. TibiaWiki Inkwell (raw): npcvalue 9, and The Librarian buys at the default value, not 15. The startup `NpcPriceChecker` doesn't warn because it keeps only the last buy/sell pair seen per id.
- **Player impact:** Buy at 10, sell at 15, repeat without limit.
- **Fix:** the_librarian.lua:110 `sell = 9`.

## NPC-006 - sev 3 - Giri pays 60k for giant sapphires; Siflind sells Dragha's spellbook for 150
- **Locations:** giri.lua:73 and :76; siflind.lua:259; black_bert.lua:56; chondur.lua:264-288; startup/tables/chest.lua:1823-1829.
- **Evidence:** giri.lua:73 has `"giant amethyst", clientId = 30061, sell = 60000`, and 30061 is the giant sapphire (the amethyst is 32622). `getSellPriceForItem` (npc.cpp:144-151) returns the first match. siflind.lua:259 has `"spellbook", clientId = 6120`, which is Dragha's spellbook (normal spellbook: 3059). Chondur only checks `getItemCount(6120)`, then sets DragahsSpellbook=1, which unlocks the Goroma counterspell (line 264). Normally the book comes from the Goroma chest (chest.lua:1823) or Black Bert for 16,000.
- **Player impact:** +10,000 gp per giant sapphire, and giant amethysts can't be sold to Giri. The Goroma chest step can be skipped for 150 gp, and normal spellbooks can't be bought from Siflind.
- **Fix:** giri.lua:73 `clientId = 32622`; siflind.lua:259 `clientId = 3059`.

## NPC-007 - sev 4 - Travelling again within 3 s takes the fare without moving the player; the warning is never shown
- **Locations:** `data/npclib/npc_system/modules.lua:229-235`.
- **Evidence:** `removeMoneyBank(cost)` runs at line 229, before the `npc-exhaustion` check at 232-233, and the refused branch doesn't refund. Line 234, `npcHandler:say("Sorry ...", player)`, passes the player as `npc` and nil as `player`, so say() returns immediately at npc_handler.lua:657.
- **Player impact:** A quick hi/destination/yes at the arrival port within 3 s of landing loses the fare and shows only a poff effect.
- **Fix:** Move the exhaustion check before `removeMoneyBank`, and call `npcHandler:say(msg, npc, player)`.

## NPC-008 - sev 4 - Boat/carpet fares differ from real Tibia
- **Locations:** petros.lua:66-74, captain_breezelda.lua:62-63, captain_seahorse.lua:69, :71, :76, captain_pelagia.lua:71-76, captain_gulliver.lua:69-70, captain_fearless.lua:73, captain_bluebear.lua:89, charles.lua:131, chemar.lua:80.
- **Evidence:** Checked against TibiaWiki raw NPC pages and the Magic Carpet table.
  - Petros (code / wiki): venore 180/60, port hope 50/180, liberty bay 140/200, ankrahmun 150/100, gray island 160/150, krailos 200/110.
  - Breezelda: thais 110 and carlin 180; the wiki has Carlin 110 and Thais 180 (swapped).
  - Pelagia: venore 120/110, edron 110/100, oramond 70/60, darashia 120/110, issavi 130/70, and a thais route the wiki doesn't list.
  - Gulliver: krailos 180/60 (citizen only), issavi 130/120.
  - Bluebear krailos 230 and Charles carlin 120 are not on the wiki.
  - Chemar: edron 60; the carpet table says 40.
- **Corrections:**
  - Fearless krailos: the wiki value is 100, not 110.
  - Seahorse: TibiaWiki's Seahorse page lists no Krailos and no Gray Island route at all. Code has krailos 185 and gray island 190, so these routes may not exist rather than just being mispriced.
  - Seahorse `oramond` 200 (line 76): the wiki says 110 with Citizen rank required, and the code has no rank condition.
- **Player impact:** Wrong fares on many routes, up to 3x.
- **Fix:** Use the wiki values. Remove or deliberately keep the routes the wiki doesn't list (Bluebear/Pelagia Thais-Krailos, Charles Carlin, Seahorse Krailos/Gray Island), and add the citizen check to Seahorse Oramond.

## NPC-009 - sev 4 - NpcHandler:parseMessage rewrites shared table messages in place (partly refuted)
- **Locations:**
  - `data/npclib/npc_system/npc_handler.lua:355-382` (the table branch assigns `ret = msg` and then `ret[i] = gsub(...)`), used by greet at :413-416 and by `modules.lua:73`/`:81`.
  - Affected data: al_dee.lua:171 (static greeting table with |PLAYERNAME|); vascalir.lua:782 and :890 (StdModule.say table texts with |PLAYERNAME|).
  - 20 twist-of-fate prompts with |PVPBLESSCOST|: alia, amanda, azalea, brewster, cedrik, ferus, iptar-sin, isimov, kasmir, kjesse, lorietta, maealil, ninev, prezil, quentin, rahkem, rock_with_a_soft_spot, tyrias, yberius, zedrulon_the_fallen.
  - Steamship prompts `text = { text[1] }`: brodrosch.lua:106, gurbasch.lua:70, urks_the_mute.lua:66.
- **Refuted parts:** vascalir.lua:71 is not affected, because greetCallback builds a fresh table literal on every greet. erayo.lua:64-65, miraia.lua:62/72 and razan.lua:62/72 are not affected either: their texts go through `npcHandler:say(tbl.text[n])` or doNPCTalkALot, which parse each string element separately, so the table is never mutated.
- **Player impact:** After the first use following a restart, Al Dee greets everyone by the first player's name, and Vascalir's mission 11/12 completion texts carry the first player's name. Twist-of-fate prompts quote the first buyer's price, and steamship prompts show the first traveller's (possibly discounted) fare. The amounts actually charged are correct.
- **Fix:** Build a new table in parseMessage instead of writing into `msg` (auditor's code is fine). It also removes the latent `string.gsub(ret, ...)` on a table at line 374.

## NPC-010 - sev 4 - Bank: inverted guild-deposit check; unformatted guild-withdraw prompt; swapped change numbers
- **Locations:** `data/npclib/npc_system/bank_system.lua:455`, `:531`, `:372`, `:417`.
- **Evidence:**
  - :455 has `if Bank.hasBalance(player, n) then say("You do not have enough gold.")`, and `Bank::hasBalance` is `balance() >= amount` (bank.cpp:69). The personal transfer at :275 correctly uses `not`.
  - :531 prints a literal "%d".
  - :372 and :417 format (count*100, count), while the exchange at :377-378/:422-423 is right.
  - Reached through `parseGuildBank` (25 bankers).
- **Fix:** `if not Bank.hasBalance(...)`; `string.format(..., count[playerId])` at :531; swap the arguments at :372 and :417.

## NPC-011 - sev 4 - Rookgaard greet keywords match any word containing "hi" (FocusModule.messageMatcherDefault is undefined)
- **Locations:** `data/npclib/npc_system/custom_modules.lua:103, 110, 117, 124`; keyword_handler.lua:42-74 and :180; seymour.lua:66-69 and :128/:169; dixi.lua:66-73, :82, :117, :120; dallheim.lua:66-81 and :122; zerbrus.lua:66-81 and :114.
- **Evidence:** No definition of `FocusModule.messageMatcherDefault` exists anywhere; only `FocusModule.messageMatcher` does (modules.lua:382). With a nil callback, checkMessage falls back to `string.find(message, "hi")`. "hint", "shield" and "fishing" contain "hi". In conversation, GreetModule.greet returns true silently (custom_modules.lua:72-76) and takes the node.
- **Correction:** Both of Dixi's greet nodes require `PLAYERSEX_FEMALE` (lines 66-72; the "Sir" greeting has a wrong condition), so Dixi only loses these topics for female players. Dallheim and Zerbrus lose them for female players and for players under 65 HP or poisoned. For those, the heal action also runs on such words.
- **Fix:** Define `FocusModule.messageMatcherDefault` in custom_modules.lua, matching whole words via MsgContains (auditor's code). Optionally also fix Dixi's "Sir" condition (`~= PLAYERSEX_FEMALE`).

## NPC-012 - sev 4 - Shop entries whose clientId is a different item than the name
- **Locations:**
  - "globe kit" 2998 in dorbin:83, eddy:100, feizuhl:90, gamon:148, haani:82, hofech:51, iwar:120, janz:82, nicholas:83, nydala:89, peggy:82, ukea:87, vera:93, yoem:93.
  - florentine:70, inkaef:116, elvith:116, fayla:58, julian:58, quero:72, baxter:111, lily:295, h.l..lua:98, khanna:99-100, yasir:446/620/631, gladys:79, grizzly_adams:58, angus:675, mortimer:706.
- **Evidence:** Each entry was checked by script against items.xml. 2998 = rocking horse (globe = 2979, as edvard/shiantis use); 2029 = minotaur statue; 2374 = red cushioned chair; 14253 = swarmer drum (quest item); 2418 = tusk chair; 130 = exploding cookie; 3201 = spell rune; 36820 = bashmu fang; 25697 = green bandage; 25686 = "unknown item"; 25696 = colourful snail shell; 22057 = werebear fur; 11491 = quara bone, and Grizzly Adams also has a real "quara bone" 11491 entry; 12510 = hammer of mighty cheating. Correct ids: 2979, 2982, 2378, 2952, 3994, 3598, 3302, 36823, 36821, 25702, 25693, 25701, 22056, 11488, 3208.
- **Addition:** In the 14 furniture shops, "rocking horse kit" (2998, 30 gp) now costs 50 gp. `luaNpcSellItem` charges the first matching entry (npc_functions.cpp:615-622), while `Npc::onPlayerBuyItem` checks funds against the last one (npc.cpp:756-762).
- **Fix:** Correct the clientIds as listed.

## NPC-013 - sev 4 - Pydar's burning "heal" says nothing and heals nothing
- **Locations:** pydar.lua:90-92.
- **Evidence:** `text = text`, and no global `text` is assigned anywhere (no top-level `text =` in data/ or data-otservbr-global/). StdModule.say skips a nil text and returns true, so the fallback "heal" at :93 is shadowed, and the node has no action.
- **Fix:** `registerHealKeyword(keywordHandler, npcHandler, "You are burning. Let me quench those flames.", CONDITION_FIRE, CONST_ME_MAGIC_GREEN, nil)` (the helper in custom_modules.lua:2-16).

## NPC-014 - sev 4 (low impact) - Gnomux's Spike tool shop uses undefined globals, so its storage gates are dropped
- **Locations:** gnomux.lua:29-35; `data/scripts/lib/register_npc_type.lua:204-209`; protocolgame.cpp:9254.
- **Evidence:** A case-sensitive search finds `SPIKE_*_MAIN` only in gnomux.lua, so the storage keys are nil and never set. Upstream is identical.
- **Correction to the fix:** Don't keep the current thresholds. The engine hides an item when `storage < storageValue`, and the task keys are -1 (no task), then 0..N while active (gnombold.lua:203 sets 0; fertilizer counts to 4), then -1 again after the reward. The current values (4, 3, 4, 1, 4, 1, 7) would show each tool only after its task is finished. Use `Storage.Quest.U10_20.SpikeTaskQuest.Spike_*_Main` with `storageValue = 0`.
- **Player impact:** Small. Anyone can buy the tools, but they do nothing without an active task (e.g. actions_fertilizer.lua:7).

## NPC-015 - sev 4 - Wild Growth Rune, Challenge, Conjure Wand of Darkness and Divine Dazzle are taught by no NPC
- **Locations:** data/scripts/spells/conjuring/wild_growth_rune.lua, support/challenge.lua, conjuring/conjure_wand_of_darkness.lua, support/divine_dazzle.lua; config.lua:476; spells.cpp:544-550; npc/eremo.lua:198-202.
- **Evidence:** No NPC file mentions these spell names except as shop runes. TibiaWiki (Wild Growth, Challenge library texts): "The sage Eremo teaches this spell". Eremo's job text says "I teach some spells" (eremo.lua:200), but he has no learnSpell nodes. Conjure Wand of Darkness replaced Enchant Staff, which was also Eremo's.
- **Correction to the fix:** Add the learnSpell nodes to Eremo rather than to the vocation trainers. Check Divine Dazzle's real seller on TibiaWiki before placing it. The spell scripts' vocations are druid+elder druid, elite knight, sorcerer+master sorcerer, paladin+royal paladin, all premium and promotion-only per the wiki.

## NPC-016 - sev 4 - NPC scripts with no spawn, including Maeryn (Grimvale werewolf-helmet service)
- **Locations:** world/otservbr-npc.xml; maeryn.lua:136-143; plus the rest of the unspawned list (nicholas.lua, guide_kunibert.lua, sissek.lua, cillia.lua, ...).
- **Evidence:** "Maeryn" is not in any world XML and is not created by script. TibiaWiki: Maeryn is a Grimvale NPC (10.80) at 33331,31686,7; that tile exists on the main map (DUMP: ground 486 + 2587). Her script implements the wolven-helmet enchant dialogue.
- **Correction:** My own name-matching count found 75 candidates, some of them false positives from internal-name variants such as "Junkar (Thais)". The exact count of 65 wasn't reproduced; only Maeryn and the monk NPCs are confirmed as real 15.11 NPCs.
- **Fix:** Spawn Maeryn at her TibiaWiki position, and decide on the others one by one.

## NPC-017 - sev 4 - npcHandler:say with wrong arguments; lines never shown
- **Locations:** duncan.lua:134; seymour.lua:80 and :199-205; vascalir.lua:340; gnomerik.lua:217; gnomission.lua:85, :103, :125; inigo.lua:529; lynda.lua:227-236.
- **Evidence:** Every one ends up with player = nil, so `NpcHandler:say` returns at npc_handler.lua:657: `(msg, creature)`, `(msg, player.uid)`, `(msg)`, `({hints[i]})`, and npc/creature/10000 placed inside the message table. All confirmed by reading.
- **Player impact:** Duncan never tells the player the "firebird" codeword for Morgan (the storage still advances). Seymour's rat count and destiny lines, Vascalir's rat count, Inigo's hints, Lynda's wedding text and the gnome refusals are all silent.
- **Fix:** Pass `(msg, npc, creature)`. In action callbacks that only receive `player`, move the text into the node's `text` parameter or use a stored NPC reference.

## NPC-018 - sev 5 - Keywords that can never match (capitals, unescaped "-")
- **Locations:** keyword_handler.lua:59 and :180; kais.lua:76, kendra.lua:82, kendra_thais.lua:82-83, oswald.lua:71, sinatuki.lua:54, lothar.lua:73, enpa_rudra.lua:191/230/238/254 (and 182-254), dajcho_the_monk.lua:39/58, chesa_the_guardian.lua:39-49, saih_the_guardian.lua:44, bodh_the_kan.lua:39, dahr-enpa_rahng.lua:39, ambassador_manop.lua:82.
- **Evidence:** The message is lowercased before `string.find(message, keyword)`, and every keyword must match. In Lua patterns "-" is a lazy quantifier on the previous character, so "four-leaf clover" or "three-fold path" never matches the literal text.
- **Fix:** Lowercase the keywords, drop the capitalised duplicates, and write "-" as "%-".

## NPC-019 - sev 5 - "You already have blessing X" replies check the wrong blessing ids (24 NPCs)
- **Locations:** azalea.lua:385-403, eremo.lua:151-177, plus alia, amanda, brewster, cedrik, edala, ferus, humphrey, iptar-sin, isimov, kasmir, kjesse, lorietta, maealil, ninev, norf, prezil, quentin, rahkem, rock_with_a_soft_spot, tyrias, yberius, zedrulon_the_fallen.
- **Evidence:** spiritual→1, embrace→2, suns→3, phoenix→4, solitude→5. But blessing.lua:26-31 defines 1 = Twist of Fate, 2 = Solitude, 3 = Phoenix, 4 = Suns, 5 = Spiritual, 6 = Embrace.
- **Correction:** eremo.lua (multi-line format) was missing from the auditor's list; 24 NPCs, not 23.
- **Fix:** spiritual 5, embrace 6, suns 4, phoenix 3, solitude 2.

## NPC-020 - sev 5 - Spell-seller yes/no nodes have no "no" answer (1842 nodes)
- **Locations:** e.g. azalea.lua:55-59 (67 learnSpell nodes but only 3 no/"" children), gundralph.lua, shalmar.lua, enpa_rudra.lua.
- **Evidence:** The pattern is confirmed. The count comes from the auditor's yesno.txt (1842 lines).
- **Note (untested):** Because a "no" doesn't match anything, the keyword handler's last node stays on the spell question. A later bare "yes" that the NPC's own callback should handle could still buy the spell.
- **Fix:** Add a `{ "" }`/`{ "no" }` child with `reset = true`, or use addSpellKeyword.

## NPC-021 - sev 4 - Premium requirements not enforced by NPCs while freePremium = false (spell part corrected)
- **Locations:** config.lua:473; modules.lua:106, :138 and :223; every travel NPC (`premium = false`); the promotion nodes (king_tibianus.lua:199-205 etc.); 339 learnSpell nodes in 45 NPCs.
- **Evidence:** Reproduced by script: 1810 learnSpell nodes, 450 with premium = true, and 339 premium spells sold without the premium flag. The engine refuses the cast for free accounts (spells.cpp:583, YOUNEEDPREMIUMACCOUNT).
- **Correction:** Update 14.00.142f15 (8 Oct 2024) made these free: Magic Rope, Levitate, Haste, Brutal Strike, Ethereal Spear, Death/Energy/Terra/Flame/Ice Strike and Physical Strike (TibiaWiki Updates/14.00.142f15, Haste and Flame Strike pages). That covers 156 of the 339 nodes. For those, the NPCs are right and the bug is `spell:isPremium(true)` in the spell scripts. The other 183 nodes (e.g. strong haste, great fire wave, ultimate light, runes, wave spells, monk spells) do need `premium = true`, subject to a per-spell wiki check.
  - Boats: since the same update, free accounts may sail between Thais, Venore, Carlin and Ab'Dendriel, plus Yalahar once they have access. All other boat routes are premium.
  - Carpets: premium only (TibiaWiki Magic Carpet).
- **Player impact:** Free accounts use every boat and carpet, and pay for spells they can't cast. Free accounts can't cast haste, levitate or magic rope, which real 15.11 allows.
- **Fix:** Decide the account model first. If free accounts should exist: drop isPremium from the 11 spell scripts above; set premium = true on the remaining 183 nodes, on non-free boat routes, on all carpets and on promotion. Otherwise set freePremium = true.

## NPC-022 - sev 4 - Farmine steamship ignores The New Frontier discount
- **Locations:** custom_modules.lua:18-20; brodrosch.lua:111; gurbasch.lua:75.
- **Evidence:** `travelDiscounts` only has "postman". TibiaWiki (Brodrosch, Gurbasch): Farmine costs 210 and 110, with a 50 gp discount after mission 2 of The New Frontier. Mission 2 completion is `Mission02[1] = 4` (ongulf.lua:131).
- **Fix:** `["new frontier"] = { price = 50, storage = Storage.Quest.U8_54.TheNewFrontier.Mission02[1], value = 4 }`.

## NPC-023 - UNCERTAIN - sev 4 (sev 1-2 if the client disconnects) - "A Sleeping Dragon" uses lookTypeEx 168, absent from the 15.11 client
- **Locations:** a_sleeping_dragon.lua:13-15; spawned at otservbr-npc.xml (center 33239,31224,10).
- **Evidence:** Object 168 is absent from the 15.11 appearances (167 and 169 exist). items.xml 168 is "RESERVED SPRITE". AddOutfit (protocolgame.cpp:8752-8762) sends lookTypeEx unchanged. It is the only NPC lookTypeEx missing from the client.
- **Test:** Walk a character on the 15.11 client into view of 33239,31224,10 (WotE mission 9 area). Check for a disconnect or client error, and whether the NPC can be talked to.
- **Fix if harmful:** `lookType = 0, lookTypeEx = 0` (invisible; the map draws the dragon).

---

## Auditor's coverage (from findings.json)

**Fully checked**
- npclib by hand: npc.lua, npc_handler.lua, keyword_handler.lua, modules.lua, custom_modules.lua, bank_system.lua, modules/scripts/npc/npc_dialog.lua and scripts/lib/register_npc_type.lua. These were diffed against canary-main; only custom_modules (postman key) and npc_dialog (TibiaOT guard) differ.
- 0x1C / 15.13+ packet guard: npc_dialog.lua is the only sender of 0x1C, and it is guarded by `player:getClient().version >= 1513`.
- Engine API compatibility: every C++ Lua registration diffed between v3.6.1 and canary-main. The only upstream-only names used by NPC files are SPEECHBUBBLE_BANKER/SAILOR, already covered by PATCHES.
- Scope-aware global-variable analysis (gopher-lua) of all 1036 NPC files and the npclib.
- All 10,579 shop entries: id exists in items.xml and the client, name matches id, prices, cross-NPC buy/sell exploits, same-NPC duplicate ids.
- Spawns: every createNpcType name vs otservbr-npc.xml, Game.createNpc literals and XML; duplicate type names.
- Travel: all 523 Position literals checked with mapaudit DUMP; all fares compared with the TibiaWiki boat and carpet tables.
- Spell sellers: all 1810 learnSpell nodes vs the 201 registered instant spells; prices across NPCs; spells nobody teaches.
- Blessing NPCs: every StdModule.bless call, and the costs and ids in blessing.lua.
- Bankers: all bank_system.lua paths, and C++ Bank::transferTo.
- Promotion NPCs (all 6 promotePlayer users).
- npcHandler:say argument arity across all NPC files (script).
- Unchecked removeMoney/removeMoneyBank calls (42).

**Scanned only**
- Dialogue yes/no completeness (counted by script; quest flows not traced).
- Potion/rune/tool/food prices: consistency across NPCs only; TibiaWiki spot checks.
- Spell prices: consistency only.
- Unspawned NPC list: only Maeryn and the monk NPCs verified on TibiaWiki.
- Uppercase / "-" keywords found by regex over addKeyword/addChildKeyword/addAliasKeyword calls only.

**Not covered**
- Quest-specific dialogue logic and storage values, except Angus, Duncan, Pydar and Gnomux, found along the way.
- hireling.lua and the hireling/gamestore modules.
- In-game testing (client reaction to unknown ids in NPC-003 and NPC-023 is inferred).
- NPC voices, outfit colours, walk radius.
- The 18 NPC spawn tiles already flagged by the baseline.

## Verifier's own coverage
- **Re-read by hand:** every cited line of all 23 findings; npc_handler.lua (parseMessage, greet, say, doNPCTalkALot, onSay); keyword_handler.lua (checkMessage, processMessage, processNodeMessage); modules.lua (say, promotePlayer, learnSpell, bless, travel, FocusModule); custom_modules.lua 1-151; bank_system.lua guild and change paths; register_npc_type.lua shop loop.
- **Engine code read:** npcs.cpp loadShop; npc.cpp buy/sell price lookup; npc_functions.cpp luaNpcSellItem; protocolgame.cpp sendShop, AddShopItem and AddOutfit; items.cpp getItemType; bank.cpp hasBalance; spells.cpp learn/premium checks; player.cpp hasLearnedInstantSpell; ShopBlock operator==.
- **Scripted checks (scratch `verify/`):**
  - appids.php: client ids 51978, 168 and all NPC lookTypeEx.
  - shopcheck.php: every NPC-012 line vs items.xml.
  - premcheck.php/premcheck2.php: 339 premium mismatches, split by the Oct-2024 free list.
  - spawncheck.php: unspawned types (approximate).
  - Blessing-condition file list; twist-of-fate table-prompt count (20).
- **mapaudit:** BOX of Blue Valley floors 7 and 6; DUMP of 33331,31686,7 and 33239,31224,10.
- **TibiaWiki raw pages:** Petros, Captain Breezelda, Seahorse, Pelagia, Gulliver, Fearless, Bluebear, Charles, Chemar, Magic Carpet, Brodrosch, Gurbasch, Inkwell, Maeryn, Enpa Rudra, Eremo, Challenge, Conjure Wand of Darkness, Divine Dazzle, Haste, Flame Strike, Updates/14.00.142f15. Also a web search showing Eremo teaches Wild Growth and Challenge.
- **Not verified:** client behaviour for unknown object ids (NPC-003, NPC-023); per-spell premium status for the 183 non-Oct-2024 spells; real-Tibia existence of the unspawned NPCs other than Maeryn and the monk NPCs; the real seller of Divine Dazzle; the exact 65 count in NPC-016.
