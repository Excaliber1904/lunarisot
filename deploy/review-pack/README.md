# The Astra review pack

Eleven zips, each holding one part of LunarisOT, for an outside AI (ChatGPT 6 Astra) to review. **Astra only reads
and reports.** A Claude chat in this project checks every finding against the real code and fixes the ones that are
real; nothing Astra says changes the server until a Claude chat has tested it. That keeps the two from ever working
against each other.

Priority (owner, 2026-10-05): **security, safety and stability first** (zips 01-07), then **rates, levelling pace and
competitiveness** (zip 08), then quests, website features and growth (zips 09-11).

Each zip is at most about 400,000 tokens, so Astra (1M tokens) can read all of it and still has room for its answer
and two follow-up rounds in the same chat.

## Once, before the first zip

1. In ChatGPT's settings, under Data Controls, turn off training on your chats ("Improve the model for everyone").
2. Pick Astra with its deepest reasoning setting.
3. The zips are in `deploy\out\review-pack\` (`SUMMARY.txt` there lists them with their sizes).

## The order

| # | Zip | What it covers | Do it by |
|---|---|---|---|
| 1 | `LunarisOT-01-vps-ops.zip` | the server setup, deploy, backups, monitoring | before the VPS deploy (week of 18 Oct) |
| 2 | `LunarisOT-02-payments.zip` | Stripe and PayPal, coins, the store, VIP | before live payments (Fri 30 Oct) |
| 3 | `LunarisOT-03-website-accounts.zip` | website accounts, login, admin, security | before the website goes public (week of 18 Oct) |
| 4 | `LunarisOT-04-login.zip` | the game login, game keys, client login | before the beta (14 Nov) |
| 5 | `LunarisOT-05-client.zip` | the Lunaris Client's updates, crash reports, Helper | before the first signed release |
| 6 | `LunarisOT-06-engine.zip` | our C++ changes (Wheel, Forge, login) | before the beta |
| 7 | `LunarisOT-07-economy.zip` | duplication and gold exploits, script load | before the beta |
| 8 | `LunarisOT-08-rates-competitiveness.zip` | the rates, levelling pace, RubinOT and the big servers | before the beta (rates freeze) |
| 9 | `LunarisOT-09-quests.zip` | quest scripts | before the beta |
| 10 | `LunarisOT-10-website-features.zip` | GM tools, Discord bridge, rankings, page speed | before the stress test (4 Dec) |
| 11 | `LunarisOT-11-features-growth.zip` | features, retention, the launch plan | before launch |

You can run several Astra chats at the same time (they never touch this PC). Hand the answers to Claude one at a time,
or two at once if they are different areas.

## For each zip

1. **Start a new Astra chat.** One zip per chat.
2. **Attach the zip and paste this message** (the same one for every zip):

   ```text
   This zip is one part of the code and plans for my game server, LunarisOT. Open it and read 00-BRIEF.md, then 00-PROMPT.md, then every file in the reading order they give, before you write anything. Then answer exactly in the format they ask for. Use your deepest reasoning: quality matters more than speed. If something you need is missing, list it at the end instead of guessing.
   ```
3. **Wait for the whole answer.** If it stops in the middle, say "continue".
4. **Copy the whole answer** (the copy button under it).
5. **Open a new chat in the Claude Code tab** (this project), paste the kickoff message from
   `deploy/review-pack/VERIFY-CHAT-PROMPT.md` with the zip's name filled in, and paste Astra's answer below it. If the
   answer is too long for one message, save it with Notepad as `deploy\reviews\astra\NN-name-r1.md` (for example
   `02-payments-r1.md`) and say so in the kickoff instead.
6. **The Claude chat checks every finding**, fixes the real ones (it asks you first about anything that changes
   gameplay, money or a decision), and, when a second round is worth it, writes a short reply for Astra and tells you
   where it is.
7. **Round 2:** paste that reply into the same Astra chat (and attach the extra zip if the Claude chat made one). Then
   steps 3-6 again with "Round: 2". At most two follow-up rounds per Astra chat; after that, a fresh chat with a
   rebuilt zip.

## Keeping the zips fresh

The zips are a snapshot of the last commit (the commit is in each zip's `FILES.txt`). Before starting a zip more than
a few days after the build, or after big changes, ask a Claude chat to rebuild them:

```bash
powershell -ExecutionPolicy Bypass -File deploy\review-pack\build-review-pack.ps1
```

`-Only 02` rebuilds one zip. The build stops if a zip gets too big or anything in it looks like a password or key.

## Safety

- The zips hold no passwords, keys or the map; the build checks every zip before writing it.
- Never paste a password, a key, or anything from `config.lua` or a `.local` file into Astra.
- Astra's suggestions are claims to test, not instructions: nothing it writes gets run or copied in without a Claude
  chat checking it first.

## Files

- `BRIEF.md`: what Astra reads first in every zip (the project, our rules, the answer format).
- `prompts/NN-name.md`: each zip's focus and reading order (it goes into the zip as `00-PROMPT.md`).
- `build-review-pack.ps1`: makes the zips.
- `VERIFY-CHAT-PROMPT.md`: the prompt for the Claude chat that checks Astra's answers.
- `deploy/reviews/astra/`: Astra's answers, the verdicts, the replies, and the status board (`README.md` there).
