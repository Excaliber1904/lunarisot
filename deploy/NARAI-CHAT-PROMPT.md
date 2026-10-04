# Prompt for the Narai chat (Paladin Narai's missing quiz lines)

Written 2026-10-01 at the end of chat 5 for the owner to paste into a new chat. Everything below the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). This chat has one small job: write Paladin Narai's
missing quiz lines on the Isle of Destiny, in her own tone, so they read as part of her real dialogue. Work like the
previous chats: read `deploy/LAUNCH-PLAN.md` (decision D37 and the row "N3 NPCs that only say hi/bye") and
`deploy/PATCHES.md` (the Isle of Destiny rows) first. At every 🛑 ask me with AskUserQuestion, recommended option first,
in plain words. One commit per change, every change tested, quality over speed.

**The gap.** Narai's quiz for players without a vocation has four questions (sword or bow; death, holy or fire; fishing
or distance; arrows or blank runes). CipSoft's transcript has her replies to the WRONG answers only. No source has her
replies to the right ones: chat 5 searched TibiaWiki (English, Brazilian, Spanish, Polish, with page history), the CipSoft
transcripts (github.com/s2ward/tibia, talesoftibia.com/npsearch), tibia.pl's 2009 Isle of Destiny guide (web archive), the
web and GitHub. Don't search again. Today the right answers "bow", "holy" and "distance" only ask her next question (taken
from her wrong-answer lines), and "arrows" gets her ordinary topic answer about arrows: the quiz never ends.

**What to write (owner, 2026-10-01: "keep the writing in her tone, and make it fit as if it were part of her
dialogue"):**
1. Right answer "bow": a short happy reaction, then her next question (keep the question's wording exactly as it is now).
2. Right answer "holy": the same.
3. Right answer "distance": the same, leading into "One last question for you, smartypants. ...".
4. Right answer "arrows": the end of the quiz, the mirror of her "Noooooo so close! ..." line for "runes": she is
   delighted the player passed and asks whether to turn them into a paladin, so the conversation goes on to the same
   "turn" state (yes/no) as her failed-quiz line does.

**Her voice** (all in `deploy/n3/isle_of_destiny.json`, block "Paladin Narai"; source: `Paladin_Narai.txt` on s2ward):
bubbly and playful, drawn-out words ("Okaaaay", "Seeeeee you", "Noooooo"), fillers ("um", "umm", "uhm", "meh", "bleh",
"duh", "aww"), cheers ("Yay!", "Hooray for Carlin!", "Run run run like the wind!"), stage directions in angle brackets
("<giggles>"), "nyahahaha", teasing ("smartypants", "fishing for compliments"), short sentences, exclamation marks. Read
how the other three masters (Hykrion, Estrella, Yandur, same file) react to right answers and end their quiz, and match
that pattern (length, how the next question follows) while keeping Narai's voice. Lines are one NPC message each, in
Tibia's usual NPC style (not our in-game text style with short lines: that is for our own server texts).

**🛑 Show me first:** draft the four lines, two or three versions of the last one, beside her real neighbouring lines,
and let me pick or edit before anything goes into the game.

**Then build it:**
- Put the lines into `deploy/n3/isle_of_destiny.json` (the `q1`-`q4` states of her `dialogue`). The JSON was built from the
  transcripts by `isle_build.php` in chat 5's scratchpad (gone): edit the JSON directly. Mark that the four lines are ours
  (her block's `source` note; the tracker), so nobody takes them for CipSoft's.
- `tools\php\php.exe tools\npc-audit\n3-apply.php . deploy\n3\isle_of_destiny.json` (PHP is not on PATH) regenerates her NPC file in both
  `server/` and `deploy/server-overrides/` and the test `deploy/tests/n3_isle_of_destiny.lua`. Add test cases for the
  full right-answer path (bow, holy, distance, arrows, then "no" in the turn state) next to the existing wrong-answer
  path. Note: becoming a paladin itself stays N4 (the island route); the yes/no after the quiz behaves as it does today.
- Restart our Canary (by path; check `ListAgents` first and warn any busy chat), run `n3_isle_of_destiny` (439 tests
  today, all must pass), then `deploy/tests/npc-regression.ps1 -Only n3`; startup must show 0 warnings.
- A PATCHES.md row, the tracker (D37: "to confirm" becomes "owner: written in her tone, chat <n>"), and a short plain
  summary.

Hard rules (as always): engine C++ only where truly necessary (D65; not expected for dialogue lines), no 15.13+
packets, no .otbm edits. Datapack changes in both `server/` and
`deploy/server-overrides/` with a PATCHES.md row. Use the test accounts in `setup/` (never print passwords); bot tests
one per `run.ps1` call; never pipe or redirect `run.ps1` (Start-Process with output files); pick our canary.exe by path.
Commit with `git commit -F` and a BOM-less UTF-8 message file, staging only your own files.
