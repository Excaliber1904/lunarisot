# LunarisOT Launch Kit

Everything to announce LunarisOT, run the beta and open: texts, banners, the ads plan, the launch-day runbook and the
timeline. Written 2026-10-03 (launch kit chat, prompt `deploy/LAUNCH-KIT-PROMPT.md`).

**Nothing here posts, buys or sends anything.** Every text is a draft for the owner to paste.

## Decisions (the Launch Series, D-L)

| # | Decision | Date |
|---|---|---|
| D-L1 | **Languages:** everything in English; listings and the OTLand thread add 3-4 lines in Portuguese (Brazil) and Spanish saying the server is English-speaking and everyone is welcome. Discord, news and social posts in English. The website stays English (D4). | 2026-10-03 |
| D-L2 | **The announcement moves to Tue 3 Nov 2026, 14:00** (US Eastern), out of Gunzodus' Peacodus opening weekend (Sat 31 Oct). | 2026-10-03 |
| D-L3 | **The beta, for everyone in our Discord: Sat 14 Nov 2026, 14:00 to Mon 30 Nov 2026, 06:00** (the server save); the server is closed for fixes until the **open stress-test weekend: Fri 4 Dec 2026, 14:00 to Mon 7 Dec 2026, 06:00**; the wipe on Mon 7 Dec; the feature freeze Thu 10 Dec. All US Eastern. No sign-up list (the game can't limit logins to a list without new code). | 2026-10-03 |
| D-L4 | **At the launch the beta's characters are wiped, accounts kept:** characters, guilds, houses, the market and the Hall of Fame emptied; accounts and logins stay, so Founder packs deliver as planned; every Lunari bought with real money before the launch comes back in full, spent in the beta or not; loyalty starts at the launch. | 2026-10-03 |
| D-L5 | **`out/` is git-ignored** (`deploy/marketing/.gitignore`): `fill.php` makes it again in one command. | 2026-10-03 |
| D-L6 | **Nothing extra for streamers and creators at the launch:** the Content Creator role, #streams, `!livestream`'s +5% and the creator kit. Rewards (Lunari for giveaways, a referral code) are decided after the first month, with real numbers. | 2026-10-03 |
| D-L7 | **The banners approved as pictured** (`banners/png/`, overview in the chat). Then, at the owner's word ("make sure everything aligns properly and is of good quality"): every text block centred as a whole, lines shortened rather than shrunk below a readable size, a second shade behind the right-hand lines, and nothing that isn't true every week ("Weekend Events", not "An Event Every Weekend": the weekend of 18-21 December has none). | 2026-10-03 |
| D-L8 | **Ads plan A** (`ADS-PLAN.md`): otservlist's countdown Wed 9 to Sun 13 Dec (€450, booked at the announcement), its yellow highlight and featured box for the launch month (1,300 coins, €125), otservers.org's launch countdown and highlight ($124). The owner buys. | 2026-10-03 |
| D-L9 | **The beta runs the launch rates;** a GM raises a tester's level on request (`/addskill`, a ticket in #open-a-ticket) so high-level content gets tested. No game change. | 2026-10-03 |
| D-L10 | **Always "LunarisOT", never "Lunara"** in anything players read (owner: "our Server is LunarisOT"). The game already calls the world LunarisOT; `check-facts.php` fails a text with "Lunara"; website chat 2 told about DISCORD.md's three. | 2026-10-03 |
| D-L11 | **After an unplanned outage:** under 2 hours, an apology only; over 2 hours, a Double Loot weekend on the next free weekend (D20's only use of Double Loot; a game chat adds it to the calendar as "Double Loot Compensation", `deploy/EVENT-CALENDAR.md`); a boss fight lost to a crash: its cooldown cleared on request in a ticket (GM `/clearcooldown`). (`deploy/LAUNCH-DAY.md` F2) | 2026-10-03 |
| D-L12 | **Rollback only for copies we can't trace:** only when copied items or gold can't be found and removed, and only to a save at most 24 hours old; otherwise the copies are removed and the accounts involved banned, everyone else keeps their progress. (`deploy/LAUNCH-DAY.md` F3, F7) | 2026-10-03 |
| D-L13 | **The night scene and the moon, at the owner's word** (2026-10-03): the castle's corner turret, which hung off the cliff past the wall's end, stands on the wall with a lit gate; more detail on the castle (stones, plinth, slits, round shading, corbels, roof courses, gilded finials, braziers); a few more fireflies near the trees and the lake; **something in the lake** (our own drawing; "dangerous and ominous", and after a first version with its head above water: "its face should not be outside the water, it's supposed to keep the players guessing what it is"): only three dark humps with thorns break the surface, the last one in mist; ahead of them the water swells over a head that never surfaces; a wake, foam and ripples answer its movement, and its body shows darker under the surface; **the moon as sharp as possible**: drawn at 2048 px for the banners and a 1024 px moon for sharp screens on the website (website chat 2 serves it); every banner drawn at twice its size, lossless PNG. Everything else in the painting is unchanged (checked pixel by pixel) | 2026-10-03 |
| D-L14 | **The banners on the website's painted scene** (owner: "Switch once it's final"; D61 made `painted.webp`, an AI painting of our drawn scene, sources in `website/images/lunaris/scene/SOURCES.txt`). The pictures with the whole scene (the X header, the YouTube art, the end card) show our moon exactly over the painted one, as the website does; the smaller banners crop it out and keep our moon where it was; the profile picture shows our moon on a patch of the painted sky. `banner.html` outlines a banner in red if the painting leaves a gap or the painted moon shows. The logos and the moon picture are unchanged. A picture made by AI alone can't be copyrighted, so others may reuse the background; our moon, the name and the logo stay ours (the creator kit says so). | 2026-10-03 |

Recorded in the tracker as one row "D-L1+" under Decisions (`deploy/LAUNCH-PLAN.md`). Other chats use plain D numbers:
never take one here.

## What Is Where

| Path | What |
|---|---|
| `FACTS.md` | Every fact the texts use, with its source (file and line); what never to promise; the words to use |
| `check-facts.php` | Checks every fact against its source (the config, the game files, the website), the seven places that hold the launch moment, and every text: prices, rates, bonuses, Discord timestamps, placeholders, weekdays, banned words ("Lunara", "official 15.11"...), Discord's 2,000 characters |
| `fill.php` | Fills your inputs into every text: ready-to-paste copies in `out/` (each Discord message and profile field as its own `.txt`, each news body as `.html`, DISCORD.md's texts filled, the runbook's SQL files); lists what is still empty; `--check-lengths` tries real-length links; `--timestamp` makes a Discord time |
| `launch-sql-check.php` | Checks the runbook's SQL against the database, read only (explains and counts each statement) |
| `research/LISTS.md`, `research/SOCIAL.md` | What the server lists, forums and social platforms allow and cost (checked 2026-10-03, with links) |
| `research/LAUNCH-SQL-CHECK.txt` | The SQL check's report on this PC (test data) |
| `listings/` | otservlist, the other lists, OTLand (beta and launch threads), the Polish and Brazilian boards |
| `banners/png/` | The banners: 468×60 and 728×90 (also animated GIFs), 250×90, 300×250, 250×250, 125×125, 160×600, the X header, YouTube's channel art, the video end card (each also as `-live`, from the launch), the logo (light and dark), the profile picture (`avatar-1024`), the moon alone (`moon-1024`). All lossless PNG, drawn at twice their size and scaled down, the moon from a 2048 px drawing (D-L13) |
| `banners/render.ps1` | Draws them again after a text or date change (`banner.html`: our own scene, moon and fonts; `finish.php`; `sheet.php` makes an overview) |
| `ADS-PLAN.md` | What to buy, where, when, and what it costs (D-L8: option A) |
| `discord/` | #announcements, #events and #streams texts for every step, and the creator invitation |
| `news/` | The website's news drafts for the same steps |
| `social/` | Profile texts, the first ten posts per account, the trailer and teaser shot list, ten short-clip ideas |
| `creator-kit/` | What a streamer or video maker gets from us |
| `../LAUNCH-DAY.md` | The runbook: opening and closing, the wipe, the days before, launch night hour by hour, 72 hours, the first week, problems |
| `../LAUNCH-TIMELINE.md` | The dated timeline and checklist, from 3 Oct 2026 to 9 Jan 2027, with what is at risk |
| `out/` | Made by `fill.php` (git-ignored, D-L5) |

## How to Use It

1. **Check the facts** whenever a rate, price or date may have changed:
   `tools\php\php.exe deploy\marketing\check-facts.php --site=http://localhost:8080`
2. **Put in your inputs where the website reads them** (`deploy/OWNER-INPUTS.md`): the support e-mail
   (`deploy/config-settings.lua`, `ownerEmail`), the Discord invite and social links
   (`website/templates/tibiacom/config.ini`, `social_*`).
3. **Fill the texts:** `tools\php\php.exe deploy\marketing\fill.php --website=https://your-domain`
   (the website address only once: it is remembered). It writes ready-to-paste copies to `deploy/marketing/out/` and
   lists every input still empty and every `{...}` slot you write by hand on the day.
4. **Follow the timeline** (`deploy/LAUNCH-TIMELINE.md`): each step names its text; post the filled copy from `out/`.
   For a step with both a Discord text and a news post: post the Discord text first, then publish the news (the bridge
   puts its news card right under it). The bridge shows a news post's first 300 characters: every draft says its key
   point first.
5. **Before the wipe (Mon 7 Dec)** run `launch-sql-check.php` on the VPS (`deploy/LAUNCH-DAY.md` A5).
6. **On launch day** follow `deploy/LAUNCH-DAY.md`.

**When something changes:** a rate or price → `check-facts.php` fails and names the texts to fix; a date → change it
in the decisions above and in the texts, run `check-facts.php`, then `banners/render.ps1` if the banners say it.

## Admin > News Categories

Admin > News shows the categories as icons only: **General** = the 1st, **Community** = the 2nd, **Updates** = the
3rd, **Events** = the 4th, **Technical** = the 5th (`website/plugins/lunaris-site/lib/Landing.php`).
