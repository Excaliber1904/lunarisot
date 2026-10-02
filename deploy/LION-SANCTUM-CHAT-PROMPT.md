# Prompt for the Lion Sanctum chat (An Ancient Feud)

Written 2026-10-01 at the end of chat 5 for the owner to paste into a new chat (owner: the Lion Sanctum gets its own
chat). Everything below the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). This chat has one job: build the real Tibia
**An Ancient Feud** quest (part of the Grimvale Quest), so the **Lion Sanctum** opens: today only 1 of 100 werelion
spawns is reachable and the Werelions and Werehyaenas Moon Hunt works only through the Hyaena Lairs. Work like the
previous chats: read `deploy/LAUNCH-PLAN.md` first (Part D row of 2026-10-01, the N4 row, Moon Hunts findings), then
`deploy/PATCHES.md` and the memory notes on N3 (`deploy/n3/*.json`, `tools/npc-audit/n3-apply.php`, the
`IsleOfDestiny.dialogue` helper for question chains). At every 🛑 ask me with AskUserQuestion, recommended option
first, in plain words. One commit per change, every change tested with bots, quality over speed. Show me the design
first. Lines exactly as in the transcripts; nothing invented (where a line is unknown, say so and ask).

**Research done 2026-10-01** (sources: TibiaWiki "Grimvale Quest/Spoiler" lines 169-262 and transcripts 524-607,
CipSoft's `s2ward/tibia data/npcs/text/Darashia/Domizian.txt`; Rhargu's, Heliodor's and Vasko's CipSoft files are
empty; neither Canary main nor Crystal Server has these NPCs or scripts). Requirements: Lion's Rock up to the temple
(our `LionsRock.Questline` >= 4), 1 hydra egg, 1 haunch of boar, 5 lion's mane.
1. Daniel Steelsoul, `lion` + yes, sends you to Domizian (our `daniel_steelsoul.lua` has no `curse`/`lion` keyword).
2. Domizian, `curse`/`were`/`mission`: investigate the Hyaena Lairs.
3. Walk past the Pool of Blood, the Skulls on a Stonepile and the Blood-stained Pagoda (each shows a message; their
   positions are only on the wiki's map image: find them on our map).
4. A Skull (night only): `undead`, `leader`. 5. Report `mission`/`undead` to Domizian.
6. Rhargu wants food and gives the Empty Cask 33917: haunch of boar 12310; a hard-boiled hydra egg 33947 (use hydra egg
   4839 on the campfire, item 2003 at 33160,32394,11 on our map); 5 salted cave rats (buy a net 31489 from Halif,
   50 gold, `halif.lua:71`; netting a cave rat gives item 33946 with a 20% chance; salt 33930 from Mugluf,
   `mugluf.lua:61`, makes 33916; fill the cask 33931 -> 33939 -> 33940 -> 33941 -> 33942); 5 lion's mane 9691. She gives
   the Lit Torch (quest) 34017 and the Cask (goblin zombie) 33948; `lost torch` gives a new torch.
7. The torch on the stonepile fails; Domizian, `destroy`: the phrase "The sun guides our hearts. The moon guards our
   dreams" opens the sanctum door.
8. Pick a lion's mane flower 21389 (picking exists, `actions_lions_rock.lua:84`), chop it (kitchen knife, cleaver,
   small axe, obsidian knife) into petals 34077, use them on the torch on the north-east mosaic square 33097,32267,11
   (mosaic 34000-34003, altars 33096-33097,32266): the sparkling torch 34016 burns the stonepile.
9. Kill 300 werehyaenas or werehyaena shamans (kills since the quest start count).
10. Domizian gives the Lion Ring 34080 (`lost lion ring`); wearing it, the lion column takes you down.
11. The Slightly Feline Statue (south-east) opens the boss room; kill the four bosses, bring their items (34100-34103)
    to the statue; a mosaic takes you to Heliodor; `curse` gives "Drama in Darama" (510, already registered).
12. Domizian's last line: Lion Mosaic 34217 and 34218, his trade, the two shortcuts.
Positions (client list): Domizian 33262,32463,6; Rhargu 33171,32536,12; Heliodor 33135,32326,12; A Skull at
33165,32492,11 and 33164,32492,11. Domizian's trade (client data, he buys 18 items: lion's mane 60, werehyaena nose 220,
werehyaena talisman 350, ivory carving 300, werewolf amulet 3000, fur armor 5000, badger boots 7500, the were-trophies).
Outfits (from TibiaWiki pictures, check): Rhargu a werehyaena (1300), Heliodor a white werelion with a red cape (1301
plus colours), Domizian a human in red and white.

**What we have:** storages `GrimvaleQuest.AncientFeudDoors` 45150 and `AncientFeudShortcut` 45151 (free keys
45154-45179); `door_quest.lua:762-769` gates the phrase door 33124,32261,10, the boss-room door 33123,32230,12 and the
Hyaena Lairs shortcut 33159,32322,12 (in real Tibia only at the end: move it to the shortcut storage);
`scripts/quests/grimvale/actions_ancient_feud_entrances.lua` gates the Lion's Rock statue and the lion column with the
shortcut storage (real Tibia: the ring); the boss slabs and arenas work; the boss quest items drop only 3.9-8.2% (the
wiki implies always); all quest items exist in items.xml; no Grimvale quest log.

Not yet confirmed (check first): the three investigation places and the stonepile, the statue's item and position,
whether Heliodor's room is closed off, A Skull's night window, Rhargu's and Heliodor's greetings, that the Lion Ring can
be worn (its items.xml moveevent block).

Deliverables: design (🛑), then build: NPCs (Domizian with his trade by stage, Rhargu, Heliodor, A Skull, Daniel's
keyword) with spawns; the action scripts (investigation squares, egg on the campfire, net on a cave rat, salt, cask,
torch, petals, mosaic, ring and column, statue hand-in, Heliodor's mosaic); the kill counter (reuse the Moon Hunts kill
credit rule); door/storage fixes; quest log entries (our own plain words where CipSoft's text is unknown); a bot test per
stage; Moon Hunts note updated; tracker rows, PATCHES rows, memory and a short plain summary.

Hard rules (as always): no engine C++, no 15.13+ packets, no .otbm edits (a missing map object can be created from Lua
at startup). Datapack changes in both `server/` and `deploy/server-overrides/` (`tools\copy-to-overrides.ps1`) with a
PATCHES.md row. 🛑 before downloading anything. Test accounts in `setup/` (never print passwords); bot tests one per
`run.ps1` call; never pipe or redirect `run.ps1` (Start-Process with output files); pick our canary.exe by path. Commit
with `git commit -F` and a BOM-less UTF-8 message file, staging only your own files. In-game texts: headings, blank
lines, at most 30 letters a line, plain words. Anything not fixed on the spot goes into the tracker as a finding.
