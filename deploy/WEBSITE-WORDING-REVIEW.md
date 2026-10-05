# Website Wording Review (2026-10-04)

Written by the website wording review chat (prompt: `deploy/WEBSITE-WORDING-REVIEW-PROMPT.md`). This report lists every
proposed change with its exact old and new text; the owner decided, and only approved items were applied (phase 4).
**Applied 2026-10-04: every Recommended item, W-42 not (it waits for the legal read).** What was applied where, the few
places applied differently and why, the owner's extra requests of the same day and the new findings: section
"Applied" at the end.

**Owner's start answers (2026-10-04):** US spelling for every website text (the few UK spellings change: colors,
canceled, behavior, grayed, paralyzed, defense; game names keep the game's spelling); every public and logged-in page
plus the e-mails; D-QC16's claim reviewed and fixed here once the wording is approved.

**The owner's review round (2026-10-04): every item marked Recommended is approved** (High, Medium and Low: "Apply
all"), the marketing lines named in W-01, W-03 and W-08 change too, and the four site-wide choices are the
recommended ones: **dates day first** (S-3), **"the real game"** in our sentences (S-1), the menu says **Creatures**,
and VIP is **"comfort, looks and +10% experience"** (W-08). W-42 waits for the owner's legal read.

**What was read:** 84 public pages and 18 logged-in pages (a test account, nothing submitted), a preview of the site
after the launch (its own local server with the date set in memory, nothing written), the 9 e-mails players can get,
every form error and success message in the account, sign-up, Lost Account and shop code, the side boxes, the client
hints the website serves, and the Discord bridge's posts (fine as they are). Screenshots of every page at 1280 and
375 px: `logs/wording-review-20261004/shots-guest/` and `shots-account/` (page-check: only the intended 404 page, the
two Lost Account pages that crash (N-1) and /gallery's script error (N-2) were flagged; no page scrolls sideways).

**How to read an item:** each has a number (W-xx), **where** it is (page, then source file and line), the text **now**,
the **proposed** text (exact), **why** (the review's check: 1 purpose, 2 plain words, 3 no repetition, 4 no clutter,
5 consistency, 6 true and current, 7 new player path, 8 scannable, 9 tone, 10 helpful messages, 11 phone, 12 trust
pages, 13 no technical words), the **priority** (High = wrong, misleading or confusing for a new player; Medium =
repetition or clutter; Low = polish), whether it is **recommended**, and what else it **touches** (tests that check
the words, FACTS.md, marketing, database pages that need a swap in `setup/myaac-bootstrap.php`).

Items are grouped by page, so their numbers are not in order; W-26 and W-37 are not used (merged into W-20 to W-25,
and dropped).

Texts kept in the database (the FAQ, the changelog, the trust pages, the Commands page, the menu) change in two
places: the source file, and a swap in `setup/myaac-bootstrap.php` that replaces the old text **only while it is still
our unedited text** (the way earlier chats did it), so an edit the owner made in Admin is never overwritten.

---

## Summary: the ten changes that help players most

1. **W-01 Downloads:** one plain safety line instead of PowerShell and SHA-256 codes; the codes move into a closed
   "For Advanced Players" section.
2. **W-03, W-04 Our "works as in the real game" claims become true:** the landing pillar (D-QC16) and Server Info's
   last line (today 0 quests are verified; the 3 Nov texts follow with your OK).
3. **W-05 "An event every weekend" becomes "From January, an event every weekend":** the weekend of 19-20 December
   has none (FAQ, Events page, Changelog, client hints).
4. **W-12 After sign-up** a new player gets a welcome with the next step, instead of "Your account Email Address is…
   You will need the account Email Address…".
5. **W-10, W-11 The sign-up form** shows the password and name rules before you type, and its messages are correct
   English ("Your name cannot contains monster name." and "Account with this e-mail address already exist." today).
6. **W-20, W-22 The e-mails players get once mail is on:** a real welcome e-mail and a clear password-reset e-mail; no
   "Dear player", no random "Account name", no "Password: ************".
7. **W-18 Lost Account (once mail is on)** stops promising "Send me new password and my account name": it sends a
   link to set a new password now.
8. **W-13 to W-15 Login and Account Management speak plainly:** "E-mail Address" (not "Email Address or Account
   Name"), no random account code (new accounts get one like 6512ab3f9c1e2), "Get a Recovery Key" instead of
   "Register Account" (which reads as if the account were not made yet).
9. **W-06, W-07 Two wrong facts:** the event calendar's legend says every event starts at the 06:00 server save (the
   launch starts at 00:00), and loyalty is said to come "by playing" or from "time played" (it comes with the account's
   age).
10. **S-1 to S-3 One word for each thing and one date style:** Creatures, Lunari (never "coins"), US Eastern (never
    "EST", "EDT" or "server time"), ban (never "banishment"), e-mail; US spelling; one date format instead of eight.

---

## Site-wide recommendations

### S-1 The glossary: one word for each thing

| Thing | Use | Not | Where it is wrong today (items) |
|---|---|---|---|
| The server and its world | LunarisOT | Lunara, TibiaOT | nowhere on the site (checked) |
| Our client | the Lunaris Client (our official client, Recommended) | LTC, official 15.11 | nowhere (checked) |
| CipSoft's client in our package | the Standard Client (Classic Experience) | official client | nowhere (checked) |
| The store coins | Lunari | coins, points | Server Info VIP (W-33), receipt e-mail and payment status (W-25, W-45) |
| The list of monsters | **Creatures** (question 2c) | Monsters | the menu says Monsters, the page, its title and the Guides box say Creatures (W-50) |
| The game we copy | **the real game** (question 2b) | real Tibia, the original game, Tibia | Server Info says Tibia 19 times; the Changelog says "the original game" 3 times; the landing and marketing say "the real game" |
| Times | US Eastern | EST, EDT, server time | side box, Events, Hall of Fame, Who Is Online?, character pages, receipt, VIP message (S-3) |
| Being banned | ban, banned | banishment, banished, BANISHED FOREVER | Bans page, Account Management, character pages (W-14, W-51, W-52) |
| Electronic mail | **e-mail** (144 times on the site today) | Email, email (16 times, MyAAC's labels) | Change Email, Email Address, Resend Email (W-14, W-16, W-21) |
| Experience | experience; "XP" only in event names (Double XP) | exp | Changelog (W-54) |
| The friends list in the client | friends list (VIP list) | VIP list alone (clashes with our VIP) | Livestreams (W-49) |
| The website's "keep me logged in" box | Stay Logged In | Remember Me (the Lunaris Client's "Remember Me on This Device" is something else) | the login page (W-13) |
| The account's recovery key | recovery key, Get a Recovery Key | Register Account, Registered | Account Management (W-15) |
| What players can do with VIP | VIP: optional and paid | "the paid layer" | landing, VIP page, Server Info (W-08, W-33) |

### S-2 Spelling: US (owner's choice)

Every UK spelling of ours changes; the game's own names stay as the game spells them (Honour Guard, Practise Fire
Wave, Practise Healing, Gray Beach, armor). The spots: Commands "colours" (W-53), Refunds "cancelled" (W-41), the
payments "Cancelled" and "You cancelled" (W-45), Change E-mail "Cancelled" (W-16), Changelog "greyed out" (W-54),
Rules "Behaviour" (W-41), Refunds and the dispute e-mail "in our favour" (W-41, W-45; found while applying), creature
pages "Paralysed" (W-50), the client hint "defence" (W-05b). Found and left for a game chat: our in-game texts say
"colours" 4 times (N-8); left for the Discord texts: `deploy/DISCORD.md` "Closed in our favour?" (N-17).

### S-3 One date and time format (question 2a)

Today the site uses eight date styles: "27 Sep 2026" (news), "Saturday, December 12, 2026" (launch box), "Saturday, 12
December 2026" (news text, FAQ), "Sat 12 Dec, 00:00 EST" (side box), "Sat, Dec 12, 2026, 00:00 US Eastern" (Founder
Packs), "27 September 2026, 13:09:02" (Account Management), "2026-10-04 13:00" (receipt) and "October 4, 2026, 4:17 pm"
(password e-mail).

**Recommended: day first, everywhere, with 24-hour times and "US Eastern":** "Sat 12 Dec 2026" (short), "Saturday,
12 December 2026" (long), "00:00 US Eastern". Why: most of the site already writes dates this way, and so do FACTS.md,
every marketing text and `deploy/marketing/check-facts.php` (its date check reads "Sat 12 Dec"). US spelling and day-first dates do not clash: the spelling is about words, the date order is a format, and
Americans read "12 December" without trouble. This changes about 8 spots in the code (the launch box, the landing
step "Log In on December 12", Server Info's "Updated", Founder Packs, Buy Lunari's banner, the payment pages, the
receipt and the password e-mail), plus seconds dropped on Account Management.

**The other way:** US order everywhere ("Sat, Dec 12, 2026", "Saturday, December 12, 2026"): about 15 code spots,
every marketing text, the facts sheet, check-facts' date check and the tests that read dates (`p5_support_page.php:197`
checks "Saturday, 12 December 2026, 00:00 US Eastern (05:00 UTC)").

Times: always 24-hour with "US Eastern" (the side box, Events, Hall of Fame, Who Is Online? and the character pages
print "EST" or "EDT" today; the receipt and the VIP message say "server time"). The visitor's own time keeps showing
where it does today ("Your time: …").

### S-4 Facts that live in several places: one home each

| Fact | Its home | Elsewhere, kept short with a link |
|---|---|---|
| Every rate and rule | Server Info | At a Glance on the home page, the FAQ |
| What each command does | the Commands page | Server Info's command list (W-36) |
| The event rotation | Events, How Events Work | FAQ, client hint, Changelog (W-05) |
| How to tell real staff | Our Team | Support keeps its three lines (safety: kept on purpose) |
| "Staff never ask for your password" | kept on purpose wherever a password is typed or support is offered | |
| VIP perks | the VIP page | Server Info's VIP section (kept: the rules page lists every rule) |
| Founder pack delivery and refunds | Founder Packs' Questions | its own bullet list repeats them (W-44) |

### S-5 Menu and page labels

- Library: "Monsters" becomes "Creatures" (question 2c; the page, its title and the side box already say Creatures).
- The sign-up checkbox says "I agree to the LunarisOT Rules."; the page is called "Server Rules" (W-11).
- The page bands of a character, guild and house repeat the name ("Sebhazard - Characters", then "Sebhazard"): the band
  shows the section, the browser tab keeps the name (W-51).
- "Join our Discord" (side box) and "Join Our Discord" (home page): Title Case for both (W-30).

### S-6 Pages to merge or drop

- `/forum` ("Forum is disabled on this site.") and `/gallery` (an empty gallery with a script error) still answer
  although hidden from the menu: answer "Page Not Found" instead (N-2; not wording).
- The FAQ also lives at `/faq` (linked from old places): keep it, it is the same table.
- Founder Packs: its bullet list repeats its own questions (W-44). VIP: its bullet list repeats the page (W-43).

---

## The new player's path (walked as a stranger)

1. **The home page.** A countdown, "Create Account", the three steps, four pillars. What LunarisOT *is* is only told
   by the tagline and the pillars (W-32). The first pillar promises "Quests, NPCs and bosses work as in the real
   game", not true yet (W-03).
2. **Create Account.** A clear form. The password and name rules show only after a mistake (W-10), some mistakes are
   told in broken English (W-11). After "Create Account": "Your account Email Address is … You will need the account
   Email Address and your password to play on LunarisOT." and no next step (W-12). With mail on, a welcome e-mail with
   "Dear player", a random "Account name" and "Password: ************" (W-20).
3. **Downloads.** Two clear cards, ours Recommended. Then raw SHA-256 codes under each button, "no IP changer", and a
   PowerShell command in the Important box (W-01, W-02).
4. **Logging in on the website later.** "Email Address or Account Name" (no player knows an account name), then
   Account Management shows "Account Name: 6512ab3f9c1e2"-style codes, "Registered: No" and a "Register Account"
   button, which sounds like the account was never made (W-13 to W-15).
5. **The first steps in the game.** "How to Start" opens Server Info's Starting Out: what you get at level 8. Fine.
6. **Help.** Support and its FAQ are clear and well organized; the FAQ's events answer is wrong (W-05).
7. **A lost password.** While mail is off, a clear "write to support" line. Once mail is on, MyAAC's form (W-18),
   which promises to e-mail a new password (it sends a link now) in broken English.

No dead ends were found: every page links on (the 404 page offers Home, Server Info and Find a Character).

---

## Per page

### Downloads

Verdict: clear cards and steps; the safety box and the checksum lines are the most technical text on the site.

#### W-01 · The "Important" box and the raw SHA-256 lines (the owner's example)
- **Priority:** High · **Recommended**
- **Where:** /downloads, box "Important" and the line under each Download button.
  `website/plugins/lunaris-client/pages/downloads.php:125` (the box), `:75` (the card line), `:78` (the card line while
  a file is missing).
- **Now (box):** "**Only download clients from this page.** To check a download, open PowerShell in its folder and run
  `Get-FileHash <file name>`: the code it shows must match the SHA-256 code on the card."
- **Now (each card):** "SHA-256: b8d5a7d1e36ae28d56f76c672d3d71abd10f492b0542577fe33241b851cadebc"
- **Proposed (box, always open):** "**Only download the client from this page.** Other sites can hide harmful programs
  in fake copies."
- **Proposed (same box, under it, closed until clicked; `<details>`, no script, CSP unchanged):**
  - Title: "For Advanced Players: Check Your Download"
  - Text: "Each file has a SHA-256 code. To check a download, open PowerShell in its folder and run
    `Get-FileHash <file name>`. The code it shows must match the one here."
  - Then one line per client: "Lunaris Client: SHA-256: (code)" and "Standard Client: SHA-256: (code)"; while a file
    is missing: "Standard Client: shown here when it is ready".
- **Proposed (cards):** the SHA-256 line is gone from both cards (the buttons stay level: they sit at the card's
  bottom).
- **Later, only once it is true (D72):** when the client and Setup are code-signed, the open part can add "When you
  start it, Windows shows its publisher's name: (name)." Note: Microsoft Artifact Signing as an individual shows the
  **owner's legal name**, not "LunarisOT" (D72), so the line must name that.
- **Why:** 13 (commands and hashes in what every player reads), 2, 4. The security purpose stays: the check is one
  click away for those who want it.
- **Touches:** `deploy/tests/p4_downloads_page.php:52` (looks for "Only download clients from this page"; the
  "SHA-256: (code)" and "Get-FileHash" checks still pass). Marketing `deploy/marketing/discord/06-last-week.md:35-36`
  (with your OK): "Each download shows a SHA-256 code, so you can check your file is ours. / Only download our clients
  from our website." becomes one line: "Only download our clients from our website: other sites can hide harmful
  programs in fake copies." The Changelog's "Downloads page: both PC clients, with their sizes and checksums." stays
  (still true). Tell the client launch chat (it will reword the cards for Setup.exe later).

#### W-02 · The rest of the Downloads page
- **Priority:** Medium · **Recommended**
- **Where:** `website/plugins/lunaris-client/pages/downloads.php`.
- **(a) The first box repeats the page title** (`:94`): band "Downloads", box "Downloads" → box title **"Pick Your
  Client"**. (Why: 3; the polish rule "never a first band repeating the page title".)
- **(b) The intro** (`:94`): "Pick a client, download it and log in with your LunarisOT account. Nothing else to
  install, no IP changer." → "Pick a client, download it and log in with your LunarisOT account. Nothing else to
  install." (Why: 2, 13: "IP changer" is server-scene jargon.)
- **(c) The Lunaris Client card** (`:87`): "Attacks monsters while you play" → "Its Helper attacks monsters only while
  you play"; drop "Same account and characters" (Good to Know says it). "Our official client" and "Wheel of Destiny,
  Gem Atelier and Fragment Workshop" stay word for word (check-facts.php reads them). (Why: 2: as its own bullet it
  read as if the client itself attacked; 3.)
- **(d) The file line** (`:73`, `:88`, `:91`): "240 MB · version 4.1 · start: LunarisClient.exe" → "240 MB · version
  4.1 · open LunarisClient.exe"; "357 MB · game version 15.11 · start: bin\client.exe" → "357 MB · game version 15.11 ·
  open client.exe in the bin folder". (Why: 13: a file path.)
- **(e) Step 1** (`:98`): "On this website: Create Account." → "It takes a minute: Create Account." (the home page's
  words).
- **(f) Good to Know** (`:113`): "Helpers are allowed only as built into the Lunaris Client: its Helper attacks
  monsters only while you are at the keyboard." → "Only the Helper built into the Lunaris Client is allowed, and it
  attacks monsters only while you are at the keyboard."
- **(g) Good to Know** (`:116`): "Problems? Ask in the Help channel in the game, or say !commands." → "Problems? Ask in
  the game's Help channel, or see the Support page." (!commands lists commands; it does not solve problems.)
- **Touches:** `p4_downloads_page.php` (checks "How to Start", "Create an Account", "Unzip and Start", "Good to Know":
  all kept). FACTS.md's client facts read `:87`/`:89`, unchanged.

### Home page (landing) and the frame around every page

Verdict: a strong page; one claim is untrue (W-03), the Founder box uses a word it never explains, and a newcomer is
not told in one line what LunarisOT is.

#### W-03 · D-QC16: "Quests, NPCs and bosses work as in the real game."
- **Priority:** High · **Recommended**
- **Where:** home page, Why LunarisOT, pillar "Faithful to the Real Game". `website/plugins/lunaris-site/lib/Landing.php:237`.
- **Now:** "Quests, NPCs and bosses work as in the real game. Every fix is listed."
- **Proposed:** "Quests, NPCs and bosses are built to match the real game, and more are restored every week. Every fix
  is listed." (D-QC16's own wording, made a full sentence.) The title "Faithful to the Real Game" and the link "What We
  Changed ›" stay.
- **Why:** 6. The quest register (2026-10-04): of 358 real quests 0 are verified, 230 look fine in a scan, 36 are
  partly there, 6 broken, 5 stubs, 66 missing.
- **The same claim in the marketing texts (only with your OK; every file is free of other chats' work since dee6100b):**
  - `discord/01-announcement.md:17` "quests, NPCs and bosses work as in the real game." → "quests, NPCs and bosses are
    built to match the real game, and more are restored every week."
  - `news/01-announcement.md:16` "Quests, NPCs and bosses work as in the real game." → "Quests, NPCs and bosses are
    built to match the real game, and more are restored every week."
  - `listings/OTLAND.md:81` "Quests, NPCs and bosses as in the real game." → "Quests, NPCs and bosses built to match the
    real game, more restored every week."
  - `listings/OTSERVLIST.md:47` "Quests, NPCs and bosses as in the real game, every change listed with its reason" →
    "Quests, NPCs and bosses built to match the real game, more restored every week; every change listed with its
    reason"
  - `discord/10-creators.md:49` "The real map, quests and bosses as in the real game, x50 → x80 → … → x1 stages." →
    "The real map, quests and bosses built to match the real game, x50 → x80 → … → x1 stages."
  - `social/TRAILER.md:30` (on-screen text) "Quests, NPCs and bosses as in the real game." → "Quests, NPCs and bosses
    built to match the real game."
- **Touches:** the tracker's D-QC row (mark this part done so the Q0 chat skips it); `check-facts.php` (no fact reads
  this line).

#### W-08 · VIP is "comfort and looks", but VIP also gives +10% experience (question 2d)
- **Priority:** Medium · **Recommended** (you decide in the review round)
- **Where and now:**
  - Home, pillar "A Fair Shop" (`Landing.php:239`): "VIP is comfort and looks: nothing you can't earn by playing.
    Loyalty comes with time and is never sold."
  - VIP page intro (`website/plugins/lunaris-payments/pages/vip.php:73`): "Everyone on LunarisOT is premium for free.
    **VIP is the paid layer:** comfort and looks, nothing you can't earn in the game. It counts for every character on
    your account."
  - Server Info VIP (`deploy/SERVER-INFO.md:103-104`): "… Comfort and looks, nothing you can't earn in the game:"
- **Proposed:**
  - Home: "VIP adds comfort, looks and +10% experience: nothing you can't earn by playing. Loyalty comes with time and
    is never sold."
  - VIP page: "Everyone on LunarisOT is premium for free. **VIP is optional and paid:** comfort, looks and +10%
    experience, nothing you can't earn in the game. It counts for every character on your account."
  - Server Info: "… Comfort, looks and +10% experience, nothing you can't earn in the game:"
- **Why:** 6, 9. The FAQ already says "VIP adds comfort and a small experience bonus", Where Your Money Goes "VIP
  adds comfort and +10% experience". FACTS.md's own rule: never say VIP is not pay-to-win "in a way that promises more
  than the list above".
- **Keep instead:** "comfort and looks" everywhere (no change).
- **Touches (with your OK):** FACTS.md line 197 ("**VIP is comfort and looks**") and the marketing lines that say the
  same: `discord/01-announcement.md:18`, `news/01-announcement.md:18`, `listings/OTLAND.md:82` ("VIP is comfort and
  looks, nothing you can't earn by playing." → "VIP adds comfort, looks and +10% experience, nothing you can't earn by
  playing.") and `discord/10-creators.md:50` ("VIP is comfort and looks only." → "VIP adds comfort, looks and +10%
  experience."; "only" promises more than VIP is). `p5_shop_pages.php:199` still passes.

#### W-27 · The Founder box never says what "the Founder mark" is
- **Priority:** Medium · **Recommended**
- **Where:** home page, Founder Packs, the line under the cards. `Landing.php:335`.
- **Now:** "Sold only until the launch: **68 days and 8 hours left**. Every pack has the Founder mark. Never sold
  again, refundable until the launch."
- **Proposed:** "Sold only until the launch: **68 days and 8 hours left**. Every pack marks you as a Founder: others see
  it when they look at you. Their outfits and mounts are never sold again, and packs are refundable until the launch."
- **Why:** 2 (a game term explained once), 6 ("Never sold again" was about the outfits and mounts, the packs are what
  is sold now).

#### W-32 · One line that says what LunarisOT is
- **Priority:** Medium · **Recommended** (your call: it adds one line)
- **Where:** home page, box "Why LunarisOT", a first line above the four pillars. `Landing.php:247`.
- **Now:** (nothing; the tagline "Real map. Fair play. No wipes." and the pillars only)
- **Proposed:** "LunarisOT is the classic game on the full real map, with faster levels and premium free for
  everyone." (the client hint's own words, `lunaris-client/lib/Hints.php:11`, plus free premium)
- **Why:** 1, 7: a visitor from a search or a share should know in five seconds what this is.

#### W-28 · Two identical "All Rates and Rules" links one above the other
- **Priority:** Low · **Recommended**
- **Where:** home page: the pillar "Here to Stay" (`Landing.php:240`) and the At a Glance button (`Landing.php:266`).
- **Now:** "All Rates and Rules ›" (pillar) and "All Rates and Rules" (button), about 150 px apart.
- **Proposed:** the pillar's link says "Server Info ›"; the button keeps "All Rates and Rules".
- **Why:** 3.

#### W-29 · The side box "Join in 3 Steps" says "Log In and Play" before the launch
- **Priority:** Medium · **Recommended**
- **Where:** the right column of every page for visitors (not on the home page). `website/templates/tibiacom/boxes/templates/join.html.twig:11`
  and `boxes/join.php` (passes the launch to the box).
- **Now:** "**Log In and Play** With your e-mail and password."
- **Proposed:** before the launch "**Log In on 12 December** With your e-mail and password."; from the launch "**Log In
  and Play** With your e-mail and password." (the home page's own steps already do this: `Landing.php:220`, whose
  "Log In on December 12" becomes "Log In on 12 December" with S-3).
- **Why:** 6, 7 (playing starts on 12 December). During the open beta (14-30 November) and the stress test (4-7
  December) both the box and the home page need a beta wording: N-13.

#### W-30 · "Join our Discord"
- **Priority:** Low · **Recommended**
- **Where:** side box "Follow Us" (shows once the invite is set). `website/templates/tibiacom/boxes/social.php:11`.
- **Now:** "Join our Discord" · **Proposed:** "Join Our Discord" (the home page button's words).
- **Why:** 5 (Title Case for buttons and links in boxes).
- **Touches:** `p5_contact_info.php:135-139` (checks the box's text).

#### W-31 · The search and share description says "real map" twice
- **Priority:** Low · **Recommended**
- **Where:** every page's meta description and share text. `setup/myaac-bootstrap.php:384` and `:386` (applied on every
  bootstrap run).
- **Now:** "LunarisOT: real map, fair play, no wipes. The real map with client 15.11, Optional PvP, English first."
- **Proposed:** "LunarisOT: real map, fair play, no wipes. Client 15.11, Optional PvP, premium free for everyone,
  English first."
- **Why:** 3.

### Server Info (`deploy/SERVER-INFO.md`, shown by `website/plugins/lunaris-site/lib/ServerInfo.php`)

Verdict: complete and well organized; one claim is untrue (W-04), a few phrases are jargon, and it says "Tibia" where
the rest of the site says "the real game" (question 2b).

#### W-04 · "Everything else (quests, NPCs, …) follows Tibia."
- **Priority:** High · **Recommended**
- **Where:** /server-info, the last line under What Differs from Real Tibia. `deploy/SERVER-INFO.md:156`.
- **Now:** "Everything else (quests, NPCs, monsters, spells, skills, death, market) follows Tibia."
- **Proposed:** "Everything else (monsters, skills, death, the market) follows the real game. Quests and NPCs are being
  checked one by one: the [Changelog](/change-log) lists every fix."
- **Why:** 6 (the same as W-03; also "spells" sat right under the table row that says spells differ).
- **Touches:** `p5_server_info_page.php` (reads every line of the file: passes); the in-game `!serverinfo` may say the
  same (a game chat checks, N-8).

#### W-33 · "the paid layer" and "coins"
- **Priority:** Medium · **Recommended**
- **Where and now → proposed:**
  - `SERVER-INFO.md:16` At a Glance, Premium: "VIP is the paid layer (see VIP)" → "VIP is optional and paid (see VIP)"
  - `:103` "Everyone is premium; VIP is the paid layer, for the whole account, bought with coins in the in-game store
    (VIP Shop) or on the website." → "Everyone is premium; VIP is optional and paid, for the whole account, bought with
    Lunari in the game's Store (VIP Shop) or on the website."
  - `:114` "(300 / 850 / 1,600 / 3,000 coins)" → "(300 / 850 / 1,600 / 3,000 Lunari)"
  - `:146` "The paid layer is VIP (comfort, no power you can't earn)" → "VIP is the optional paid part (comfort, no power
    you can't earn)"
- **Why:** 2 ("layer" is business talk), 5 (Lunari is the coin's name).

#### W-34 · "Levels must be within 2/3 of each other."
- **Priority:** Medium · **Recommended**
- **Where:** Server Info, Party. `SERVER-INFO.md:69`.
- **Now:** "Levels must be within 2/3 of each other."
- **Proposed:** "The lowest level in the party must be at least two thirds of the highest: a level 150 shares with
  level 100 and up."
- **Why:** 2, 6 (checked in Canary: the share range is the highest level divided by `partyShareRangeMultiplier` 1.5,
  rounded up; our config does not change it).

#### W-35 · Smaller Server Info wording
- **Priority:** Low · **Recommended**
- `SERVER-INFO.md:12` World Type: "players cannot attack each other or each other's summons (arenas excepted). No
  skulls, no guild wars on this world" → "players can't attack each other or each other's summons, except in arenas.
  No skulls and no guild wars." (the home page's tile still shows "Optional PvP")
- `:36` "Up to level 400 this is the table of the biggest Global servers;" → "Up to level 400 these are the rates of
  the biggest real-map servers;" ("Global servers" is server-scene jargon)
- `:47` "the website's Livestreams page lists who is live." → "the [Livestreams](/livestreams) page lists who is live."
- `:95` "(the median house costs 25,000 gold a week)" → "(a typical house costs 25,000 gold a week)"
- `:149` (found while applying, the same jargon) "A fast, modern Global server" → "A fast, modern real-map server"

#### W-36 · The command list says "!commands in the game explains each one"; the website has a Commands page
- **Priority:** Low · **Recommended**
- **Where:** Server Info, Commands. `SERVER-INFO.md:139`.
- **Now:** "`!commands` in the game explains each one."
- **Proposed:** "What each one does: the [Commands](/commands) page, or `!commands` in the game."
- **Why:** 3 (one home for the explanations).

#### Also noticed on Server Info (no change proposed)
"Updated October 2, 2026" is the file's save date (`ServerInfo.php:131`): on the VPS it is the bundle copy's date
(N-7). The yellow note under Loyalty repeats the section's first words on purpose (D-W9: the page's one Important note).

### Events and the "every weekend" claim

Verdict: a rich page; two facts are wrong (the weekends, the moon legend), and single times show "EST".

#### W-05 · "An event every weekend": not true for 19-20 December
- **Priority:** High · **Recommended**
- **Why:** 6. The calendar (`server/data/json/eventscheduler/events.json`, D20): the launch weekend (Full Moon,
  Feroxa), then no event on the weekend of 19-20 December, then Holiday Double XP & Skill 23-28 December, and every
  weekend from 1 January to 8 March 2027. FACTS.md and every marketing text already say "an event every weekend from
  January".
- **(a) FAQ, "When are the events?"** (`setup/faq-entries.php:50`, in the database: needs a swap): "There is an **event
  every weekend**, and the Full Moon from the 12th to the 15th of every month." → "From January there is **an event
  every weekend**, and the Full Moon runs from the 12th to the 15th of every month." (the second line, "Dates and
  times: Event Schedule, or !events in the game.", stays)
- **(b) Events, How Events Work** (`website/plugins/lunaris-events/pages/events.php:174`): "There is an event **every
  weekend**: Double XP & Skill or Rapid Respawn on the first weekend of the month, then Double Bestiary, Fast Exercise
  and Forge Time." → "From January there is an event **every weekend**: Double XP & Skill or Rapid Respawn on the first
  weekend of the month, then Double Bestiary, Fast Exercise and Forge Time."
- **(c) Changelog** (`setup/changelog-entries.php:142`, in the database: needs a swap): "An event every weekend (Rapid
  Respawn, Double Bestiary, Forge Time and more), Double XP about every two months." → "An event every weekend from
  January (Rapid Respawn, Double Bestiary, Forge Time and more), Double XP about every two months."
- **(d) The client's login hint, served by the website** (`website/plugins/lunaris-client/lib/Hints.php:15`): "There
  is an event every weekend: Double XP, Rapid Respawn, Double Bestiary, Fast Exercise or Forge Time. Say !events in the
  game or open Events on the website to see when." → "From January, an event every weekend: Double XP, Rapid Respawn,
  Double Bestiary, Fast Exercise or Forge Time. Say !events in the game or open Events on the website to see when."
  The same file, `:19`: "damage or defence" → "damage or defense" (S-2).
- **Touches:** `p5_support_page.php:203` (looks for "event every weekend" and "12th to the 15th": both kept). Found
  on the way: the weekend events in the calendar end on 8 March 2027 (N-6).

#### W-06 · The moon legend says every event starts at the 06:00 server save; the launch starts at 00:00
- **Priority:** High · **Recommended**
- **Where:** /events, under the calendar, and the moon symbol's hover text. `events.php:138` and `:126`.
- **Now:** "☽ The event starts or ends at the server save of that day (06:00 US Eastern time). Point at an event for
  its details." · hover: "Starts or ends at the server save"
- **Proposed:** "☽ The event starts or ends that day, at the server save (06:00 US Eastern); the launch starts at
  00:00. The next events and what they do are under Coming Up." · hover: "Starts or ends this day"
- **Why:** 6 (the most important event is the exception), 11 ("Point at" does nothing on a phone).

#### W-46 · Smaller Events wording
- **Priority:** Low · **Recommended**
- **(a) Single times print "EST"/"EDT"**: "The next one is LunarisOT Launch, from Sat 12 Dec, 00:00 EST.", the side box
  "Sat 12 Dec, 00:00 EST", "until Tue 15 Dec, 06:00 EST" → "… 00:00 US Eastern" (`website/plugins/lunaris-events/lib/Ui.php:55`
  `time()` with the zone; S-3).
- **(b) The effect lines keep a capital letter mid-sentence** (`EventCalendar.php:105-131`, joined in `summary()`): "+100%
  experience, Skills twice as fast." and "Respawn 1.5 times faster, Bestiary kills count double, Bosstiary kills count
  double." → "+100% experience, skills twice as fast." and "Respawn 1.5 times faster, Bestiary kills count double,
  Bosstiary kills count double." (every part after the first starts in lower case, except the names Bestiary and
  Bosstiary)
- **(c)** "Forge success 70%." (`EventCalendar.php:131`) → "Forge fusion success 70%."
- **(d) Boosted boss** (`events.php:160`): "More loot, three bosstiary kills per kill, and your cooldown is reset." →
  "More loot, each kill counts three times in the Bosstiary, and your cooldown for it is reset."

### Moon Hunts

Verdict: very clear. Two lines don't show which words to say to Orion.

#### W-47 · "Say hi, then hunt" and "20 h rest"
- **Priority:** Medium · **Recommended**
- **Where:** /moonhunts. `website/plugins/lunaris-rankings/pages/moonhunts.php:193`, `:195`, `:141`.
- **Now → proposed:**
  - "Say hi, then hunt. Any list up to your level." → 'Say "hi", then "hunt". Any list up to your level.'
  - "Back at Orion, say claim: experience and Moon Marks." → 'Back at Orion, say "claim": experience and Moon Marks.'
  - Fact card "20 h rest / after you claim a hunt" → "20 h rest / before you can take the same hunt again"
- **Why:** 2 (a newcomer does not know NPC keywords; the rest is per hunt: `moon_hunts.lua` gives each claimed hunt
  `restSeconds`).
- **Touches:** `p3_moon_hunts_page.php:113` (checks "<b>20 h rest</b>": kept).

### Support, FAQ, Our Team

Verdict: clear and friendly. The FAQ has one wrong answer (W-05a) and one vague one.

#### W-38 · FAQ answers
- **Priority:** Medium (a), Low (b) · **Recommended**
- **(a) "What are the rates?"** (`setup/faq-entries.php:46`; database: swap): "Experience comes in stages by level: fast
  at the start, slower later. Skills and magic level too." → "Experience: **x50 at levels 1-8, x80 from 9 to 50**,
  then lower by level, down to x1 from level 1,401; +50% up to level 50. Skills and magic level: x10 at the start, down
  to x2." (FACTS.md's own "say it like this" line; the second line with Server Info and !serverinfo stays)
- **(b) "What is Optional PvP?"** (`:52`; swap): drop the second line "Fights between players happen only in arenas."
  (the first line already says "outside arenas").
- **Why:** (a) 2, 7 (a player asking for rates wants the numbers); (b) 3.

#### W-39 · Support: "We answer … We answer …" and "E-mail … By e-mail"
- **Priority:** Low · **Recommended**
- **Where:** /support. `website/plugins/lunaris-site/lib/Support.php:36` and `:116`/`:30`.
- **Now:** "**We answer every e-mail and ticket within 24 hours.** We answer every day." · "E-mail / Accounts,
  payments, refunds and appeals. By e-mail: support@lunarisot.com."
- **Proposed:** "**We answer every e-mail and ticket within 24 hours, every day.**" (the days come from Admin >
  Settings, as now) · "E-mail / Accounts, payments, refunds and appeals: support@lunarisot.com."
- **Touches:** `p5_support_page.php:77`, `p5_contact_info.php` (the reply line).

#### W-40 · Our Team: "shows its role"
- **Priority:** Low · **Recommended**
- **Where:** /team, How to Tell Real Staff. `website/templates/tibiacom/team.html.twig:62`.
- **Now:** "A Gamemaster, Community Manager or God shows its role instead of a level" · **Proposed:** "… shows their
  role instead of a level"

### Account pages: sign-up, login, Account Management, the forms

Verdict: our own pages (sign-up, Game Logins, Character Page) are clear; MyAAC's stock texts around them are not
(broken English, "Submit" buttons, file paths in error messages).

#### W-10 · The sign-up form hides its rules until you break them
- **Priority:** High · **Recommended**
- **Where:** /account/create. `website/templates/tibiacom/account.create.html.twig` (a help line under Password, `:61`,
  and under Character Name, `:86`; the form's `.lx-field__help` style already exists, `:35`).
- **Now:** (no rules shown; the first wrong try says e.g. "The password must have at least 8 and maximum 29 letters!")
- **Proposed:**
  - Under Password: "8 to 29 characters, with at least one letter and one number."
  - Under Character Name: "3 to 21 characters: letters and spaces only, starting with a capital letter. It can't be
    the name of a monster or a spell, or contain an NPC's name."
- **Why:** 7, 10. The rules are MyAAC's checks (`system/src/Validator.php`: password 8-29 with a letter and a number;
  names 3-21, A-Z and spaces, a capital first letter, capitals only at the start of a word, no one-letter words, not a
  monster's or spell's name, no NPC name inside as a whole word).

#### W-11 · Sign-up and character-name messages
- **Priority:** High · **Recommended**
- **Where:** `website/system/src/Validator.php` (the messages shown live under the fields and after sending) and
  `website/system/pages/account/create.php`; the checkbox in `account.create.html.twig:137`.
- **Now → proposed:**
  - "The password must have at least 8 and maximum 29 letters!" → "Your password needs 8 to 29 characters."
  - "The password must contain at least one letter A-Z or a-z!" → "Your password needs at least one letter (A-Z)."
  - "The password must contain at least one number!" → "Your password needs at least one number (0-9)."
  - "Your name cannot contains monster name." → "This is a monster's name. Please pick another one."
  - "Your name cannot contains spell name." (twice) → "This is a spell's name. Please pick another one."
  - "Your name cannot contains NPC name." → "This name contains an NPC's name. Please pick another one."
  - "Your name contains illegal space." (twice) and "This name contains a word with only one letter. Please use more
    than one letter for each word." → "Each word of the name needs at least two letters."
  - "Invalid character name format. Use only A-Z and no double spaces." and "… Use only A-Z, a-z and no double
    spaces." → "Use only letters and single spaces."
  - "This name contains invalid letters. Please use only A-Z, a-z and space!" → "Use only the letters A-Z and spaces."
  - "Your name cannot be same as server name." → "The name can't be the server's name."
  - "Your name is invalid." (three same letters in a row) → "A name can't have the same letter three times in a row."
  - "Your name contains blocked words." / "Your name contains illegal words." → "This name isn't allowed. Please pick
    another one."
  - "Character with this name has been namelocked." → "This name is locked. Please pick another one."
  - "Please enter your new email address." → "Please enter your e-mail address."
  - "Please do not use plus (+) sign in your e-mail." → "Please use an e-mail address without a plus sign (+)."
  - "Invalid e-mail format." → "This doesn't look like an e-mail address."
  - `create.php:101` "Passwords are not the same." → "The two passwords don't match."
  - `create.php:117` and `:135` "Account with this e-mail address already exist." / "Account with this email already
    exist." → "An account with this e-mail address already exists. Log in, or use Lost Account if you forgot your
    password."
  - `create.php:91`, `:93` "Country is not set." / "Country is invalid." → "Please pick your country."
  - `create.php:146` "You have to agree to the LunarisOT Rules in order to create an account!" → "Please tick the box to
    agree to the Server Rules."
  - Checkbox (`account.create.html.twig:137`): "I agree to the LunarisOT Rules." → "I agree to the Server Rules." (the
    page's name)
- **Why:** 10, 9 (correct English, calm, says what to do).
- **Touches:** `p5_security.php` sends a bad sign-up and checks a refusal (not the words); `tools/check_name.js` shows
  the same messages live (no change needed).

#### W-12 · What a new player sees right after "Create Account"
- **Priority:** High · **Recommended**
- **Where:** after sign-up (mail off, no auto-login: today's setup). `website/system/pages/account/create.php:300-320`
  (also `:264-273` when e-mail confirmation is on, W-21).
- **Now:** "Your account and character have been created. See you in the game!" and a box "Account Created: Your
  account Email Address is **name@example.com**. You will need the account Email Address and your password to play on
  LunarisOT. Please keep your account Email Address and password in a safe place and never give your account Email
  Address or password to anybody." (no buttons)
- **Proposed:** one box, title "Account Created":
  > **Welcome to LunarisOT!** Your account and your first character are ready.
  > You log in with your e-mail address, **name@example.com**, and your password: on this website and in the game.
  > *Before the launch:* LunarisOT opens on Saturday, 12 December 2026, at 00:00 US Eastern. You can download the
  > client now.
  > *From the launch:* Download the client and log in.
  > Keep your password to yourself: staff never ask for it.

  Buttons: **Download the Client** (gold) and **My Account**. The separate line above the box goes.
- **Why:** 7, 10, 3 (the next step; the old text said "account Email Address" four times).
- **Also** `create.php:340` (rare): "There was an error creating your character. Please create your character later in
  account management page." → "Your account is ready, but your character could not be made. Make one in Account
  Management: Create Character."

#### W-13 · Login: the label, the messages, "Remember Me"
- **Priority:** Medium · **Recommended**
- **Where:** /account/manage while logged out. `website/system/functions.php:1741` (the label), `website/system/pages/account/login.php:85`,
  `:88`, `:96`, `website/templates/tibiacom/account.login.html.twig:24`, `:40`.
- **Now → proposed:**
  - Label "Email Address or Account Name" → "E-mail Address" (logging in with an account name keeps working for the
    old test and staff accounts; players never get to know one)
  - "Email Address or Account Name or password is not correct." → "The e-mail address or password is not right."
  - "A wrong password has been entered 5 times in a row. You are unable to log into your account for the next 30
    minutes. Please wait." → "Too many wrong passwords: logging in from your connection is paused for 30 minutes.
    Lost your password? Use Lost Account." (the lock is on the connection, not on the account; the numbers stay the
    settings')
  - "Please enter your Email Address or Account Name and password." → "Please enter your e-mail address and password."
  - Checkbox "Remember Me" → "Stay Logged In" with "(until you close the browser)" after it (it only stops the
    15-minute idle logout; the session cookie ends when the browser closes, as Privacy says)
  - The newcomer card (`:40`): "Loyalty is earned by playing, never bought." → see W-07.
- **Why:** 2, 5, 6, 10.
- **Touches:** `p5_security.php:259-263` (the login lock test looks for "is not correct" and "unable to log into your
  account for the next": both words change with this item); `p5_password_mails.php:64` (makes sure no message
  promises a password by e-mail: still true).

#### W-14 · Account Management
- **Priority:** Medium · **Recommended**
- **Where:** /account/manage. `website/templates/tibiacom/account.management.html.twig`, `website/system/pages/account/manage.php`.
- **(a) The random account name** (`account.management.html.twig:65-70`): "Account Name: 6512ab3f9c1e2" (new accounts
  get `uniqid()`, `OTS_Account::createWithEmail`) → the row is not shown when accounts log in by e-mail.
- **(b)** "Email Address:" (`:72`) → "E-mail Address:"
- **(c) The e-mail change note** (`:38`): "A request has been submitted to change the email address of this account to
  **x**. After **date** you can accept the new email address and finish the process. Please cancel the request if you
  do not want your email address to be changed! Also cancel the request if you have no access to the new email
  address!" → "You asked to change this account's e-mail address to **x**. From **date** you can confirm the change. If
  you did not ask for it, or can't open that address, cancel the request." Its button "Edit" → "Confirm or Cancel".
- **(d)** `manage.php:92`, `:95`: "(You can accept **x** as a new email.)" / "You can accept **new e-mail after
  date.**" → "(You can now confirm **x** as the new address.)" / "(The new address can be confirmed from **date**.)"
- **(e) A banned account** (`manage.php:81`, `:83`): "Your account is banished until date!" / "Your account is banished
  FOREVER!" → "Your account is banned until date. To appeal, write to (support e-mail)." / "Your account is banned
  permanently. To appeal, write to (support e-mail)." (the Rules: "Staff answer every appeal")
- **(f) Dates:** "27 September 2026, 13:09:02" (`:77`, `:81`, `:38`, `:186`) → "27 September 2026, 13:09 US Eastern"
  (S-3). Account Logs' column "IP" (`:178`) → "IP Address".
- **Why:** 4, 5, 9, 10, 13.

#### W-15 · "Register Account" means "get a recovery key"
- **Priority:** Medium · **Recommended**
- **Where:** Account Management and /account/register.
- **Now → proposed:**
  - The hint (`account.management.html.twig:20`): "**Protect your account:** register it to get a free recovery key.
    Keep the key somewhere safe: it proves the account is yours." → "**Protect your account:** get a free recovery key
    and keep it somewhere safe. It proves the account is yours if you ever lose your password or e-mail address."
  - The button "Register Account" (`website/templates/tibiacom/buttons.register_account.html.twig`) → "Get a Recovery
    Key"
  - "Registered: No" / "Yes" (`account.management.html.twig:89`, `manage.php:63`, `:69`) → "Recovery Key: Not set
    yet" / "Set"
  - The page (`website/system/pages/account/register.php`, `website/system/templates/account.generate_recovery_key.html.twig:1-2`):
    title "Register Account" → "Recovery Key"; "To generate a recovery key for your account, please enter your
    password." → "Enter your password to get your recovery key."; box "Generate Recovery Key" → "Get Your Recovery
    Key"; button "Submit" → "Get My Key"
  - The result (`register.php:46-48`): "Account Registered / Thank you for registering your account! You can now
    recover your account if you have lost access to the assigned email address by using the following **Recovery Key:
    XXXX** Important: Write down this recovery key carefully. Store it at a safe place!" → title "Your Recovery Key",
    text: "Write this key down and keep it somewhere safe, away from this computer: **XXXX** It lets you set a new
    password and e-mail address if you ever lose them. We show it only this once."
  - With mail on (`register.php:42`): "Your recovery key were send on email address **x**." → "We also sent it to
    **x**." (see N-4: better not to e-mail it at all)
  - Errors: "Your account is already registered." → "Your account already has a recovery key."; "Wrong password to
    account." → "That password is not right."
  - `register-new.php:27` "You cant get new recovery key." → "New recovery keys can't be made here."
- **Why:** 2, 7 ("Register Account" reads as if the account were not made yet), 10.

#### W-16 · The account forms: Change E-mail, Change Password, Change Info, Delete Character
- **Priority:** Medium · **Recommended**
- **Where:** MyAAC's templates in `website/system/templates/` and pages in `website/system/pages/account/`.
- **(a) "Submit" buttons say the action:** Change E-mail "Change E-mail", Change Password "Change Password", Change
  Info "Save", Create Character "Create Character", Delete Character "Delete Character", character Edit "Save". (Each
  template sets `button_name` for `buttons.base.html.twig` instead of including `buttons.submit.html.twig`.)
- **(b) Change E-mail** (`account.change-email.html.twig:1`, `change-email.php`): title, button and label "Change
  Email" / "New Email Address:" → "Change E-mail" / "New E-mail Address:"; intro "Enter your password and your new
  e-mail address: one you can open, because the game logs in with it. For your safety the change takes effect after 2
  days." → "Enter your new e-mail address and your password. Use an address you can open: you log in to the game with
  it. For your safety, the change takes effect after 2 days."; messages:
  - `:52-53` "New Email Address Requested / You have requested to change your email address to x. The actual change
    will take place after date, during which you can cancel the request at any time." → "E-mail Change Requested / You
    asked to change your e-mail address to x. It changes after date; until then you can cancel the request."
  - `:86-87` "Email Address Change Accepted / You have accepted x as your new email adress." → "E-mail Address Changed
    / Your e-mail address is now x."
  - `:120-121` "Do you accept x as your new email adress?" → "Confirm x as your new e-mail address?"
  - `:159-160` "Change of Email Address / A request has been submitted to change the email address of this account to
    x. The actual change will take place on date. If you do not want to change your email address, please click on
    "Cancel"." → "E-mail Change Pending / You asked to change this account's e-mail address to x. It changes on date.
    Don't want that? Click Cancel."
  - `:172-173` "Email Address Change Cancelled / Your request to change the email address of your account has been
    cancelled. The email address will not be changed." → "E-mail Change Canceled / Your e-mail address stays as it is."
  - `:38`, `:43` "Please enter password to your account." / "Wrong password to account." → "Please enter your
    password." / "That password is not right."
- **(c) Change Password** (`account.change-password.html.twig:1`, `change-password.php`): "Please enter your current
  password and a new password. For your security, please enter the new password twice." → "Enter your current
  password, then your new password twice. Changing it logs out every remembered device and game login."; "Please fill
  in form." → "Please fill in every field."; "The new passwords do not match!" → "The two new passwords don't
  match."; "Current password is incorrect!" → "Your current password is not right."; "The old password is same as the
  new password!" → "The new password must differ from the current one."; result "Your password has been changed." →
  "Your password is changed. Every remembered device and game login was logged out." (true: `tibiaot_end_game_logins`)
- **(d) Change Info** (`account.change-info.html.twig:1`): "Here you can tell other players about yourself. This
  information will be displayed alongside the data of your characters. If you do not want to fill in a certain field,
  just leave it blank." → "Tell other players about yourself: it shows on your characters' pages. Leave a field empty
  if you like."; "Country is not correct." → "Please pick your country."
- **(e) Delete Character** (`account.characters.delete.html.twig:1`, `characters/delete.php`): "To delete a character
  enter the name of the character and your password." → "To delete a character, enter its name and your password.";
  "Character name or/and password is empty. Please fill in form." → "Please enter the character name and your
  password."; "This character is online." → "Log this character out first."; "This player has been already deleted."
  → "This character is already deleted."; "You cannot delete a character when they own a home." → "A character that
  owns a house can't be deleted."; "You cannot delete a character when they own a guild." → "A character that owns a
  guild can't be deleted."; "Wrong password to account." → "That password is not right."
- **(f) Mail error lines that show players a file path** (`create.php:278`, `:331`, `register.php:44`,
  `change-password.php:85`, `resend-email-verify.php:70`, `lost/email/send-code.php:51`): "… For Admin: More info can
  be found in system/logs/mailer-error.log" → "We could not send the e-mail right now. Please try again later, or
  write to (support e-mail)." (the log keeps the details for staff)
- **Why:** 2, 9, 10, 13; S-1 (e-mail), S-2 (canceled).

#### W-17 · Game Logins: "Game Login Sessions"
- **Priority:** Medium · **Recommended**
- **Where:** Account Management, box Game Logins. `website/plugins/lunaris-site/lib/GameLogins.php:134-168`.
- **Now → proposed:**
  - "Where your account can enter the game without your password." → "These can enter the game without your
    password."
  - "Game Login Sessions: 0" → "Recent Game Logins: 0"
  - "Each login to the game opens one for up to 24 hours." → "Each game login stays valid for up to 24 hours."
  - "Ends every remembered device and every game login session. Characters in the game stay until they log out.
    Changing your password does this too." → "Forgets every remembered device and ends every recent game login.
    Characters already in the game stay until they log out. Changing your password does this too."
  - "Logged out everywhere: 2 remembered devices and 1 game login session ended." → "Logged out everywhere: 2
    remembered devices forgotten and 1 game login ended."
- **Why:** 13 ("session" is a technical word); the meaning is unchanged.
- **Touches:** `p5_game_logins.php:92-93`, `:193`, `:215`. Tell the client launch chat (it asked for this box).

#### W-18 · Lost Account
- **Priority:** High (b) · Low (a) · **Recommended**
- **(a) While mail is off** (today; `website/system/pages/account/lost.php:20`): "**Password resets by e-mail are not
  switched on yet.**" → "**We can't send password resets by e-mail yet.**" (the rest stays)
- **(b) Once mail is on, MyAAC's flow** (`website/system/templates/account/lost/*.html.twig`, `website/system/pages/account/lost/**`):
  - `form.html.twig:1` "The Lost Account Interface can help you to get back your account name and password. Please
    enter your character name and select what you want to do." → "Lost your password? Enter the name of one of your
    characters and pick what you want to do."
  - `:10` "Please enter your character name" → "Character Name"; `:24` "What do you want?" → "What Do You Want to Do?"
  - `:30` "Send me new password and my account name to account e-mail address." → "E-mail me a link to set a new
    password (to the account's e-mail address)." (untrue today: the password is no longer mailed, p5_password_mails)
  - `:32` "I got **recovery key** and want set new password and e-mail address to my account." → "I have my **recovery
    key**: set a new password and a new e-mail address."; button "Submit" → "Continue"
  - `no-action.html.twig:1` "Please select action." → "Please pick what you want to do."
  - `email.html.twig:1`, `:11` "Please enter e-mail to account with this character." / "Please enter e-mail to
    account" → "Enter the e-mail address of this character's account." / "E-mail Address"
  - `check-code.html.twig:1`, `:10`, `:18` "Please enter code from e-mail and name of one character from account. Then
    press Submit." / "Code & character name" / "Your code:" → "Enter the code from the e-mail and the name of one
    character on the account." / "Code and Character Name" / "Code:"
  - `check-code.finish.html.twig:1`, `:23`, `:32` "Please enter new password to your account and repeat to make sure
    you remember password." / "New password:" / "Repeat the new password:" → "Choose a new password and type it
    twice." / "New Password:" / "New Password Again:"
  - `recovery-key.step-1.html.twig:1`, `:11` "If you enter right recovery key you will see form to set new e-mail and
    password to account. To this e-mail will be send your new password and account name." / "Please enter your
    recovery key" → "Enter your recovery key. If it is right, you can then set a new password and e-mail address." /
    "Recovery Key" (untrue today: nothing is mailed but a note)
  - `recovery-key.step-2.html.twig:1`, `:14` "Set new password and e-mail to your account." / "Please enter new
    password and e-mail" → "Set a new password and e-mail address for your account." / "New Password and E-mail
    Address"; labels "New password:" / "Repeat the new password:" → "New Password:" / "New Password Again:"
  - Errors (`lost/**/*.php`): "Player or account of player **x** doesn't exist." → "There is no character named
    **x**."; "Account of this character has no recovery key!" → "This character's account has no recovery key.";
    "Wrong recovery key!" → "That recovery key is not right."; "Passwords are not the same!" → "The two passwords
    don't match."; "Wrong code to change password." → "That code is not right, or it has expired."; "Please enter code
    from e-mail and name of one character from account." → "Please enter the code from the e-mail and a character
    name."; "Please enter both passwords." → "Please type the new password twice."; "This email is already
    registered!" → "Another account already uses this e-mail address."; "Invalid e-mail to account of character **x**.
    Try again." → "That is not the e-mail address of **x**'s account."; "Account of this character or this character
    doesn't exist." → "There is no such character."
  - `email/send-code.php:36-37` "Email has been sent / Details about steps required to recover your account has been
    sent to **x**. You should receive this email within 15 minutes. Please check your inbox/spam directory." → "E-mail
    Sent / We sent a link to **x**. It should arrive within 15 minutes; check your spam folder too."
  - `lost/base.php:16` "Account of selected character (**x**) received e-mail in last 60 minutes. You must wait 42
    minutes 10 seconds before you can use Lost Account Interface again." → "We already sent an e-mail for **x**'s
    account in the last 60 minutes. Please wait 42 minutes 10 seconds before you try again."
- **Why:** 6 (two promises are untrue), 2, 10.

#### W-19 · The character "Edit" page: "Hide Account"
- **Priority:** Medium · **Recommended**
- **Where:** Account Management > Characters > Edit. `website/system/templates/account.characters.change-comment.html.twig:37-38`
  and `website/system/pages/account/characters/change-comment.php`.
- **Now:** "Hide Account: check to hide your account information (you will be also hidden on the Team page!)"
- **Proposed:** "Hide Account: others don't see your real name, location, account age or your other characters on
  this character's page." (what `player.isHidden()` hides in `characters.html.twig:99-110`, `:217`; the Team page part
  concerns staff only)
- **Also:** result "Character Information Changed / The character information has been changed." → "Character Page
  Saved / Your character's page is updated."; "Error. Character with this name doesn't exist." → "There is no
  character with this name on your account."; "Error. Name contain illegal characters." → "This character name isn't
  valid."
- **Why:** 2, 6.

### E-mails (they go out once mail is set up; the owner's SMTP to-do)

#### W-20 · The welcome e-mail
- **Priority:** High · **Recommended**
- **Where:** sent after sign-up (MyAAC's `account_welcome_mail` is on by default). `website/system/templates/account.welcome_mail.html.twig`;
  subject `website/system/pages/account/create.php:328`; the line after it `:329`.
- **Now:** subject "Your account on LunarisOT"; body "Dear player, / Thanks for your registration at LunarisOT / Your
  login details: / Account name: (the account's e-mail) / Password: `************` (hidden for security reasons) / Kind
  Regards,"; on the page: "These informations were send on email address **x**."
- **Proposed:** subject "Welcome to LunarisOT"; body:
  > Hello,
  > Welcome to **LunarisOT**! Your account is ready. You log in with this e-mail address, on the website and in the game.
  > Next: download the client at (Downloads link) and read the rates and rules at (Server Info link).
  > Keep your password to yourself: staff never ask for it. Didn't make this account? Write to (support e-mail).
  > See you in the game!
  > The LunarisOT team

  On the page: "We sent a welcome e-mail to **x**."
- **Why:** 2, 9, 4 (no account name a player never uses, no masked password), 13.

#### W-21 · Confirming the e-mail address (only once D-W4's confirmation is switched on)
- **Priority:** Medium · **Recommended**
- **Where:** `website/system/templates/mail.account.verify.html.twig` (subject `create.php:262`),
  `mail.account.resend-email-verify.html.twig` (subject `resend-email-verify.php:66`), the page lines `create.php:264-266`
  and `login.php:52`, the resend page (`account.resend-email-verify.html.twig`, title "Resend Email").
- **Now:** subjects "New account on LunarisOT" / "LunarisOT - Verify Account"; bodies "Hello! Thank you for registering
  on LunarisOT! Here are the details of your account: Account Name: x / Password: ************ (hidden for security
  reasons) / To verify your email address please click the link below: (link) / If you haven't registered on LunarisOT
  please ignore this email." and "Hello x! You requested to resend the verify Email on LunarisOT! To verify your email
  address please click the link below:"; page "Before you can login - you need to verify your E-Mail. The verification
  link has been sent to x. If the message is not coming - remember to check the SPAM folder."; login "Your account is
  not verified. Please verify your email address. If the message is not coming check the SPAM folder in your E-Mail
  client. You can resend the Email here: (link)"
- **Proposed:** both subjects "Confirm your LunarisOT e-mail address"; verify body "Hello, / Welcome to **LunarisOT**!
  Please confirm your e-mail address with this link: (link) / You can log in once it is confirmed. Didn't make this
  account? Then you can ignore this e-mail."; resend body "Hello, / Here is the link to confirm your **LunarisOT**
  e-mail address: (link) / Didn't ask for it? Then you can ignore this e-mail."; page "Your account is ready. Before you
  can log in, confirm your e-mail address: we sent a link to x. No e-mail after a few minutes? Check your spam
  folder."; login "Please confirm your e-mail address first: open the link we sent you. No e-mail? Check your spam
  folder, or send it again: (link)"; the resend page's title "Resend Email" → "Send the Confirmation Again".

#### W-22 · The password-reset e-mail
- **Priority:** High · **Recommended**
- **Where:** `website/system/templates/mail.account.lost.code.html.twig`; subject `lost/email/send-code.php:31`.
- **Now:** subject "LunarisOT - Recover your account"; body "You asked to reset your LunarisOT password. / Account name:
  (random code) / To do so, please click this link: (link) / or open page: (page) and in field "code" write **CODE** /
  If you did not request a password change, you may ignore this message and your password will remain unchanged."
- **Proposed:** subject "Reset your LunarisOT password"; body "Hello, / You asked to reset the password of your
  LunarisOT account. Open this link to choose a new one: (link) / Or open (page) and enter this code: **CODE** /
  Didn't ask for this? Then you can ignore this e-mail: your password stays as it is."

#### W-23 · Our three newer e-mails: the random account name, "from the address", the time
- **Priority:** Medium · **Recommended**
- **Where:** `website/system/templates/mail.account.lost.new-password.html.twig:3`, `mail.account.lost.new-email.html.twig:3`,
  `mail.password_changed.html.twig:2`; subjects `lost/email/set-new-password.php:84`, `lost/recovery-key/step-3.php:62`,
  `change-password.php:80`.
- **Now → proposed:**
  - "The password of your LunarisOT account **6512ab3f9c1e2** was reset with the code we sent to this address." → "The
    password of your LunarisOT account was reset with the code we sent to this e-mail address."
  - "Your LunarisOT account **6512ab3f9c1e2** was recovered with its recovery key: …" → "Your LunarisOT account was
    recovered with its recovery key: …"
  - "… was changed on October 4, 2026, 4:17 pm from the address 203.0.113.57." → "… was changed on 4 October 2026,
    16:17 US Eastern, from the IP address 203.0.113.57."
  - Subjects "LunarisOT - Your password was reset" / "LunarisOT - Your account was recovered" / "LunarisOT - Changed
    password" → "Your LunarisOT password was reset" / "Your LunarisOT account was recovered" / "Your LunarisOT password
    was changed"
- **Touches:** `p5_password_mails.php:38-40` (looks for "from the address" and the account name).

#### W-24 · The recovery key e-mail (better not sent: N-4)
- **Priority:** Low · **Recommended** only if the e-mail stays on
- **Where:** `website/system/templates/mail.account.register.html.twig`; subjects `register.php:41` "LunarisOT -
  Recovery Key", `register-new.php:46` "LunarisOT - new recovery key".
- **Now:** "New recovery key! / You or someone else generated recovery key to your account on server LunarisOT. /
  Recovery key: **KEY**"
- **Proposed:** subject "Your LunarisOT recovery key"; "Hello, / Here is the recovery key of your LunarisOT account:
  **KEY** / Keep it somewhere safe. With it you can set a new password and e-mail address if you ever lose them."

#### W-25 · The receipt e-mail
- **Priority:** Medium · **Recommended**
- **Where:** `website/plugins/lunaris-payments/lib/Payments.php:1078-1088`.
- **Now:** subject "LunarisOT receipt LN-…"; "… Paid with Card on 2026-10-04 13:00 (server time) … The coins are on your
  account now: open the store in the game. Keep this e-mail for your records."
- **Proposed:** subject "Your LunarisOT receipt LN-…"; "… Paid with Card on 4 Oct 2026, 13:00 US Eastern … Your Lunari
  are on your account now: open the Store in the game to spend them. Keep this e-mail for your records."
- **Why:** 5 (Lunari, US Eastern, S-3).
- **Touches:** `p2_payments.php` checks the receipt is made and mailed (not its words).

### Shop pages

Verdict: aesthetic and exact; VIP and Founder Packs say several facts three times.

#### W-43 · VIP: the same facts three times
- **Priority:** Medium · **Recommended**
- **Where:** /vip. `website/plugins/lunaris-payments/pages/vip.php:132`, `:135-138`.
- **Now:** step "Pick Your Days: Here or in the game's store (VIP Shop), same price." and the bullets "VIP is for the
  whole account: every character gets it." · "Everyone is premium for free; VIP comes on top of that." · "Buying more
  adds the days after your current VIP." · "The outfit and mounts are yours while VIP lasts." · "VIP days add no
  loyalty: loyalty comes only with the account's age."
- **Proposed:** step "Here or in the game's Store (VIP Shop)." (the Prices box already says "The same prices as the
  store in the game"); bullets: "Buying more adds the days after your current VIP." · "VIP days add no loyalty: loyalty
  comes only with the account's age." (the other three are said in the intro and the Outfit and Mounts box)
- **Touches:** `p5_shop_pages.php:199` ("premium for free" stays in the intro, "VIP days add no loyalty" stays).

#### W-44 · Founder Packs: the bullet list repeats the questions
- **Priority:** Medium · **Recommended**
- **Where:** /founder, How It Works. `website/plugins/lunaris-payments/pages/founder.php:129-132`.
- **Now:** "The Lunari and VIP days arrive once, at the account's first login after the launch." · "The outfits, mounts
  and the Founder mark go to every character on the account, at its first login." · "The outfits and mounts are never
  sold or given again." · "Buy each pack once per account; every pack you buy is delivered in full."
- **Proposed:** one bullet: "Every pack you buy is delivered in full." (the first three are the questions below and
  the facts at the top; "once per account" is step 2). The Important refund line stays.

#### W-45 · Buy Lunari and the payment pages
- **Priority:** Low · **Recommended**
- `coins.php:113` "You get a receipt on this site (and by e-mail when e-mail is set up)." → with mail on: "You get a
  receipt on this site and by e-mail."; with mail off: "You get a receipt on this site."
- `coins/return.php:14` title "Your payment" → "Your Payment"; `:43` "You cancelled this payment." → "You canceled
  this payment."
- `Payments.php:1058-1059` statuses "Paid, coins delivered" / "Cancelled" → "Paid, Lunari delivered" / "Canceled"
- `vip.php:39` "It lasts until (date) (server time)." → "It lasts until (date), US Eastern."
- **Touches:** no test reads these words; the status keys in the database (`cancelled`, `paid`) stay as they are, only
  the words shown change.

### Trust pages (Rules, Terms, Refunds, Privacy, Where Your Money Goes)

Verdict: plain and well checked; spelling, one jargon word, two wrong facts, a promise FACTS forbids, and two gaps
for the legal read.

#### W-07 · Loyalty "by playing" and "from time played": it comes with the account's age
- **Priority:** High · **Recommended**
- **Where:** the login page's newcomer card (`website/templates/tibiacom/account.login.html.twig:40`) and Where Your
  Money Goes (`setup/trust-pages.php:215`; database: a v3 swap).
- **Now:** "Loyalty is earned by playing, never bought." · "**Loyalty comes from time played**, never from buying."
- **Proposed:** "Loyalty comes with time and is never sold." (the home page's words) · "**Loyalty comes with the
  account's age**, never from buying."
- **Why:** 6 (`SERVER-INFO.md:87`: 7 points per day of account age, playing or not). On a trust page: the promise
  (never sold) is unchanged, only the wrong fact is fixed.
- **Touches:** `p5_trust_pages.php:203`.

#### W-09 · Where Your Money Goes promises "later a second world"
- **Priority:** Medium · **Recommended** (it removes a promise; your call)
- **Where:** `setup/trust-pages.php:210` (v3 swap).
- **Now:** "**Making the Game Better:** development and testing time, events, and later a second world."
- **Proposed:** "**Making the Game Better:** development and testing time, and events."
- **Why:** 6 (FACTS.md, Never Promise: "A second world, or a date for it").

#### W-41 · Spelling and one jargon word
- **Priority:** Low · **Recommended**
- Rules `trust-pages.php:44` "3. Behaviour" → "3. Behavior"; Refunds `:145` "A reversed Founder pack is cancelled." →
  "… is canceled."; Privacy `:191` "Gold transfers of 1kk or more: 180 days." → "Gold transfers of 1,000,000 gold (1kk)
  or more: 180 days."
- **How:** exact replacements in the bootstrap (as for the Title Case headings), so the rest of a page stays.
- **Touches:** `p5_rules_page.php:57`, `p5_trust_pages.php:114-115`, `:194`.

#### W-42 · Privacy: two gaps — changes meaning: needs the owner's legal read
- **Priority:** Medium · **Not applied without your legal read**
- **(a)** `trust-pages.php:157` "your country if you give one" — sign-up always stores a country (`create.php:87-94`):
  → "your country".
- **(b)** Privacy never names the **real name and location** a player can fill in (Account Management > Public
  Information) and that show on their characters' pages unless they hide the account (W-19). Proposed new line under
  What We Store: "**What you choose to show:** a real name and a location, if you fill them in (Account Management,
  Public Information). They show on your characters' pages unless you hide your account there."

### Community and library pages

Verdict: rich and accurate; small labels and repeated titles.

#### W-48 · Hall of Fame: "When (EDT)" and "Then"
- **Priority:** Low · **Recommended**
- **Where:** /halloffame. `website/plugins/lunaris-rankings/pages/halloffame.php:25`, `:76`, `:87`, `:121`, `:154`, `:181`.
- **Now → proposed:** column "When (EDT)" → "When (US Eastern)"; column "Then" (lists the 2nd and 3rd) → "2nd and 3rd".

#### W-49 · Livestreams
- **Priority:** Low · **Recommended**
- **Where:** /livestreams. `website/plugins/lunaris-rankings/pages/livestreams.php:104`, `:123`, `:78`.
- "A snapshot of the moment you opened the page. The game updates the viewer counts every 10 seconds." → "This list
  shows who was live when you opened the page. The game updates the viewer counts every 10 seconds."
- "Viewers see your screen: the map, your backpacks and your VIP list." → "… your backpacks and your friends list (VIP
  list)."
- Fact card "+5% Experience / For Streamers, No Password" → "+5% Experience / When You Stream Without a Password"

#### W-50 · Creatures
- **Priority:** Low · **Recommended**
- **Where:** /monsters (titled Creatures). `website/system/pages/monsters.php:153`, `:344`, `:385`; the menu
  (question 2c).
- "Click one for its loot, weaknesses and where to find it. (Data from the game server's last start.)" → "Pick one for
  its loot, weaknesses and where to find it. (Updated each time the game server starts.)"
- "Can't Be Paralysed" → "Can't Be Paralyzed"
- "Amounts and items as on TibiaWiki; point at an item for its chance." → "Amounts and items as on TibiaWiki; on a
  computer, point at an item for its chance." (N-10)

#### W-51 · Character, guild and house pages
- **Priority:** Low · **Recommended**
- **(a) The band repeats the name:** "Sebhazard - Characters", "Test Guild - Guilds", "Alai Flats, Flat 01 - Houses"
  (`website/system/pages/characters.php:77`, `guilds/show.php:37`, `houses.php:46`), then the name again in the page
  (the house page shows it three times: band, box, heading) → the band shows the section ("Characters", "Guilds",
  "Houses"); the browser tab keeps "Sebhazard - Characters - LunarisOT"; the house page's box title becomes "House".
- **(b)** Character page "Account Status: Premium Account" (`website/system/templates/characters.html.twig:95`) →
  "Premium (free for everyone)" (Account Management's words)
- **(c)** The ban badge "Banished Forever" / "Banished until …" (`characters.html.twig:110`) → "Banned Permanently" /
  "Banned until …"

#### W-52 · Bans: "banishments"
- **Priority:** Low · **Recommended** · `website/system/pages/bans.php:57`: "There are no banishments yet." → "No bans
  yet."

#### W-53 · Commands: "colours"
- **Priority:** Low · **Recommended** · the Commands page (database; `setup/myaac-bootstrap.php:476`, a v5 marker and
  swap): "your outfit colours" → "your outfit colors".

#### W-54 · Changelog entries
- **Priority:** Low · **Recommended** · `setup/changelog-entries.php` (each with a swap):
  - `:245` "Twist of Fate is greyed out." → "… grayed out."
  - `:80`, `:66`, `:293` "as in the original game" / "the original game's resting areas" → "as in the real game" /
    "the real game's resting areas" (question 2b)
  - `:227` "+10% exp" → "+10% experience"; `:323` "+5% exp" → "+5% experience"
  - `:267` "Report a player in game with" → "Report a player in the game with"

#### W-55 · The Guild Manager's rank text
- **Priority:** Low · **Recommended**
- **Where:** guild leaders only. `website/system/templates/guilds.manager.html.twig:140-157` (and the option lines `:26`,
  `:34`).
- **Now:** "Ranks info: 0. Owner of guild - it's highest rank, only one player in guild may has this rank. Player with
  this rank can: Invite/Cancel Invitation/Kick Player from guild · Change ranks of all players in guild · Delete guild
  or pass leadership to other guild member · Change names, levels (leader, vice, member), add and delete ranks · Change
  MOTD, logo and description of guild / 1. Leader - it's second rank in guild. Player with this rank can: … (only with
  lower rank than his) … / 2. Vice Leader - it's third rank in guild. … / 3. Member - it's lowest rank in guild. Player
  with this rank can: Be a member of guild" · "Delete guild, kick all members." · "Change description of guild."
- **Proposed (same rights, plain):** "Who Can Do What" · "**Guild owner** (one per guild): invites, cancels invitations
  and removes members; changes anyone's rank; renames, adds and deletes ranks; changes the message of the day, the logo
  and the description; passes the leadership or deletes the guild." · "**Leader:** invites, cancels invitations and
  removes members of a lower rank; changes the rank of vice-leaders and members." · "**Vice-leader:** invites and
  cancels invitations; changes the rank of members." · "**Member:** belongs to the guild." · "Deletes the guild and
  removes every member." · "Changes the guild's description."

#### W-56 · The 404 page
- **Priority:** Low · **Recommended** · `website/templates/tibiacom/404.html.twig:6`: "Nothing lives at /x. The address
  may be mistyped, or the page has moved." → "There is no page at /x. The address may be mistyped, or the page has
  moved."

#### W-57 · Who Is Online?: "Server Time … EDT"
- **Priority:** Low · **Recommended** · `website/templates/tibiacom/online.html.twig:19`: "Sun 4 Oct, 16:17 EDT" → "Sun
  4 Oct, 16:17 US Eastern".

---

## The review round: what I will ask

**Question set 1 (by priority):** (1) the High items (W-01, W-03 to W-07, W-10 to W-12, W-18, W-20, W-22): apply all
as proposed (recommended), go one by one, or skip; (2) the Medium items: the same; (3) the Low items: apply all or
skip; (4) the marketing lines named in W-01, W-03 and W-08: change them too (recommended) or leave them to the launch
kit.

**Question set 2 (the site-wide choices):** (a) dates day first (recommended) or US order; (b) "the real game"
everywhere (recommended) or keep "real Tibia" on Server Info; (c) the menu says "Creatures" (recommended) or "Monsters"
everywhere; (d) VIP is "comfort, looks and +10% experience" (recommended) or keep "comfort and looks".

W-42 waits for your legal read (not part of any "apply all").

You can also edit this file and say "apply the report as edited". "Go with your recommendations" applies every item
marked Recommended, nothing marked "needs the owner's legal read".

---

## Not wording, but noticed (no changes here; into the tracker)

- **N-1 Two Lost Account steps crash on a refresh.** `/account/lost/email/step-1` and `/account/lost/recovery-key/step-1`
  answer a blank 500 to a plain visit (a refresh, the back button, an old link): they use `$account`, which only the
  form's POST sets. Fix: send a visit without the form back to /account/lost.
- **N-2 `/forum` and `/gallery` still answer** although hidden: "Forum is disabled on this site." and an empty gallery
  with a script error (page-check js=1). Fix: answer "Page Not Found".
- **N-3 While mail is off, a recovery key can't be used on the site:** Lost Account only says to write to support, yet
  Account Management asks players to get a key. Decide before the launch: switch mail on (the owner's SMTP to-do) or
  open the recovery-key path without mail.
- **N-4 The recovery key is e-mailed in plain text by default once mail is on** (`mail_send_when_generate_reckey` is
  MyAAC's default true): whoever takes over the e-mail account then has the key that is meant to beat that. Recommended
  default: false in `setup/myaac-bootstrap.php` (beside `mail_send_when_change_password`, already false).
- **N-5 Change Info's country list** starts with Poland and Sweden (not our setting "us,ca,br,mx,gb", which sign-up
  uses), and MyAAC's list has old names: "Serbia and Montenegro", "Netherlands Antilles", "Swaziland", "Macedonia, the
  Former Yugoslav Republic of", "Virgin Islands, U.s.".
- **N-6 The event calendar's weekend events end on 8 March 2027** (`events.json`; after that only the Full Moon):
  extend it before then (`deploy/EVENT-CALENDAR.md` has the steps), or "every weekend from January" in the marketing
  turns false. A game chat (game file).
- **N-7 Server Info's "Updated" date** is the file's save time: on the VPS it is the bundle copy's time unless the copy
  keeps it.
- **N-8 In-game texts:** our Lua says "colours" 4 times (US spelling now), and `!serverinfo` may repeat a "follows
  Tibia" line (W-04). A game chat.
- **N-9 Test characters** in Top Levels, Highscores and Last Kills, "Test Guild", and "Online Record 12 players" from
  test bots: the launch-day wipe (LAUNCH-DAY, known).
- **N-10 Creature pages:** bosses have no "Where to Find It", and loot chances show only on hover (not on phones).
- **N-11 Layout:** on a computer, "Download" shows twice (top strip and under Account) next to the menu's "Downloads";
  links end with "»" in the side boxes and "›" on the home page. Ideas for a later website chat.
- **N-12 Code signing (D72):** Windows will name the owner (an individual) as the publisher, not "LunarisOT": any line
  about it must say so.
- **N-13 The beta and the stress test:** the beta is open to everyone (`deploy/marketing/discord/02-beta-opens.md`:
  "Log in with your e-mail and play"), but from 14 to 30 November and 4 to 7 December the home page's step says "Log In
  on December 12" and the countdown counts to the launch. A beta-aware step and line (the same switch as the launch's,
  with the beta dates from FACTS.md) for a later website chat or the launch kit.

---

## Applied (2026-10-04)

Every item marked Recommended, at its source (code, templates, the database pages through swaps that run only while
the text is still ours as first written, `deploy/SERVER-INFO.md`, `FACTS.md` and the marketing texts). **W-42 not:** it
waits for the owner's legal read. One commit per page group:

| Group | Items | Commit |
|---|---|---|
| Downloads | W-01, W-02 | a205009d |
| Home page, side boxes, share text | W-03 (D-QC16), W-08 (pillar), W-27 to W-32 | 3da5568a |
| FAQ, player changelog, Commands page, menu "Creatures" | W-05 (FAQ), W-38, W-50 (menu), W-53, W-54 | d620d097 |
| Trust pages, the login page's newcomer card | W-07, W-09, W-41 | 9a8d2095 |
| Server Info | W-04, W-33 to W-36, S-1 | a65b7cad |
| Event Schedule, the client's hints | W-05, W-06, W-46 | 18ca25b4 |
| VIP, Founder Packs, Buy Lunari, the payment page, the receipt | W-08 (VIP page), W-25, W-43 to W-45 | 27a43bbf |
| Support, Our Team | W-39, W-40 | 3008346f |
| Sign-up | W-10 to W-12, and W-20/W-21's page lines and subjects in `create.php` | 9ab5004e |
| Login, Account Management, recovery key, Game Logins | W-13 to W-15, W-17 | 446237f8 |
| Account forms, the character Edit page, Lost Account | W-16, W-18, W-19 | f32faf72 |
| E-mails | W-20 to W-24 | 077e6992 |
| Community and library pages | W-47 to W-52, W-55 to W-57 | df03e720 |
| Marketing texts, FACTS.md | W-01, W-03, W-08 | 45886c1f |

**Applied differently, each for a reason found while applying:**

- **W-44:** the bullet "The outfits and mounts are never sold or given again." stays beside "Every pack you buy is
  delivered in full.": the page's questions say only "never sold again", and the full promise (Where Your Money Goes,
  FACTS.md) should be on the page that sells the packs.
- **W-45:** a paid Founder pack's status says "Paid", Lunari packages "Paid, Lunari delivered" (a pack's Lunari arrive
  at the launch). The receipt's date gets its own helper in `Payments.php` (the webhook path loads no page helpers).
- **W-12:** the box names the first character ("Your account and your first character, **Name**, are ready.") and
  replaces MyAAC's own "Character Created" box, which is shown only when making the character failed; then the box
  says "Your account is ready: log in to make your first character."
- **W-13:** "Stay Logged In" without "(until you close the browser)": PHP's default session cleanup ends an idle session
  after about 24 minutes on the VPS (finding N-14).
- **W-16f:** where nothing can be tried again, the line says so: the welcome e-mail ("We could not send the welcome
  e-mail. Your account is ready all the same."), the recovery key ("... so write it down now."), a password change ("We
  could not send the e-mail about the change."); a sign-up that needs the confirmation e-mail says the account was not
  made. The same file-path lines in `register-new.php` and the two Lost Account notes are gone too.
- **W-16b:** the confirmation question's title "Confirm the New E-mail Address" and its button "Confirm" (they were
  "Email Address Change Accepted" and "I Agree" above a question not yet accepted).
- **W-11:** the same messages where the live check shows them while typing (`tools/validate.php`, the sign-up script's
  empty e-mail line).
- **W-48 and S-3:** Highscores' "Last update (... EDT)" says US Eastern too; the character page's times as well.
- **S-2:** "favour" became "favor" on Refunds and in the dispute e-mail; `deploy/DISCORD.md` keeps "favour" (N-17).
- **Security, in a file the review changed:** Delete Character compares the password exactly (`hash_equals`), as the
  other account pages already did.

**The owner's requests of the same day, done in this chat:**

- **Privacy v5 and an FAQ entry** (the client launch chat's request; the owner read and approved both texts): "Problem
  Reports from the Lunaris Client" and "Problem reports: 90 days"; the FAQ "The client closed or something went wrong.
  What do I do?". Facts checked against the client and the login server. Commit bff7dc27.
- **Names** (commit ad9065ff): Suggest a Name on the sign-up and Create Character; no staff-like names for players;
  vulgar names refused with the usual tricks (but not too strict); taken names said plainly, and Change E-mail no longer
  lets two accounts share a login. Also found and fixed: the forms' live checks waited with a string the
  Content-Security-Policy blocks, so a quick second check never ran and kept "Good" for a taken name.
- **The old MyAAC lines** (N-19 to N-21, the owner's "Go ahead and fix them"): commit 3c3a19df, and the same kind of
  line found after it in the Validator ("Character name is too short. Min. length 3 characters." became "The name needs
  3 to 29 characters.") in b8a5a82a.
- **The in-game name rules** (N-16, the owner's "make sure it's properly tracked as it's an important change"): the
  tracker's Phase 5 row "In-game name rules", important before the beta, with its prompt
  `deploy/NAME-RULES-GAME-CHAT-PROMPT.md`.
- **The thorough check** (the owner's "check thoroughly ... so players cant just immitate staff or create offenssive
  names"): a stress test found gaps and they are closed: look-alike letters (l, I and i alike in the name and the
  lists; rn as m), staff words inside a word, at either end or written apart, Portuguese and Spanish titles, "Server"
  and "System", and offensive words the first list missed; "Cook" and four other real names pass now. Change Info's
  real name and location (shown on character pages) follow the rules. `deploy/tests/p5_name_corpus.php` keeps 3,972
  innocent names passing; Discord's AutoMod rule 7 blocks the same staff look-alikes. Commit b8a5a82a.
- **True to Tibia** (the owner's "Check the official tibia naming conventions"; D76): names 3 to 29 characters and at
  most 3 words, a letter may repeat, the clear cases of Tibia's Rules 1a and 1d refused, and Server Rules v3 lists
  Tibia's other name rules for staff. Commit b8a5a82a.

**Checks:** the website test set, 31 files and 1,078 checks, 0 failing (two new files: `p5_name_ideas`,
`p5_name_rules`); page-check of every changed page at 1280 and 375 px, clean; crawl 150 pages, 0 problems; `check-facts.php
--site` 138 OK, 0 WARN, 0 FAIL. After the follow-ups: 32 files, 1,087 checks, 0 failing.

**New findings (also in the tracker's Phase 5 row "Findings (website wording review chat)"):**

- **N-14** "Stay Logged In" ends after about 24 idle minutes on the VPS (PHP's `session.gc_maxlifetime` 1440; Debian's
  session cleanup reads the FPM `php.ini`): raise it there, then the login box can say "(until you close the browser)".
- **N-15** `accounts.email` has no unique key: two sign-ups in the same instant could share a login.
- **N-16** (done, e3d9f6d3, D77) The game's Store "Name Change" used Canary's own short list, not these rules: now the
  Store's Name Change, namelock renames and hireling names follow the website's rules and words, and a changed name stays
  reserved (90 days, a locked one for good), also on the website's Create Character.
- **N-17** `deploy/DISCORD.md` "Closed in our favour?" (`p5_trust_pages` reads it): when the Discord texts change.
- **N-18** Admin > Payments' note "Founder pack cancelled" (admins only).
- **N-19** (done, 3c3a19df) Lost Account's "Account Recovered" page showed the random account name.
- **N-20** (done, 3c3a19df) The resend-confirmation page's other lines ("you will become an email ...", "Please enter
  valid Email.", "Verify Email Sent"), shown only once e-mail confirmation is on.
- **N-21** (done, 3c3a19df) Old MyAAC lines the report did not list: "Please enter new character name."
  (`check_name.js`), "Please enter the password again!", "Please logout before attempting to create a new account.",
  "Please enter character name.", and Create Character's own result box ("Please select the outfit when you log in
  for the first time.").
- **N-22** The name filter's trade-offs, on purpose: refused Shitara, Kum, Kunta, Phuket, Rapeseed, Wankel, Cumming,
  Dikshit, Fuka, Dick, "Moby Dick", Dyke, Coon, "Officially"; allowed Negro and Verga, and (as written only) Cook,
  Cox, Fuchs, Dido, Anais; Kike refused though it is also a Spanish nickname.
- **N-23** MyAAC's character Edit page refuses names with digits (the bot test characters only).
- **N-24** The guild pages' own messages were never reviewed (`system/pages/guilds/*.php`, the Validator's guild
  name, nickname and rank lines), e.g. "You are not logged in. You can't create guild.", "Character X is on FREE
  account. To create guild you need PREMIUM account.", "Invalid guild name format.".
- **N-25** Free text players write that shows publicly (the character comment, a guild's description and message of
  the day) is not checked by the name rules, which read across spaces and would trip on long text ("my pen is").
  Staff edit or remove it on report; a word-level check needs its own design.
- **N-26** Create Character (logged in) shows no help line for the name rules; the sign-up does.
- **N-27** From the Tibia research, not adopted (secondary sources only): at most 14 letters per word; 2-letter names.

N-19 to N-21 were fixed with the owner's OK (2026-10-04).
