# LunarisOT on Discord

How to build the LunarisOT Discord server by hand, and how the website posts to it.
Written 2026-10-02 (Phase 5, Part 4). Decisions D-W5 (structure) and D-W6 (the bridge):
**pre-approved, to confirm** (deploy/WEBSITE-PLAN.md, section 6).

- You do the server once, by hand: about two hours, on a computer.
- The website posts by itself after that: news, deaths, Hall of Fame firsts, players online, staff notes.
- Replace `[website]` (for example https://lunarisot.com) and `[support e-mail]` before you paste a text.
- The research behind this page: Discord's own guides and API docs, and what big OT servers do (sources at the end).

## Before You Start

- Use the Discord app on a computer. Onboarding can only be set up there.
- Turn on 2FA on your own account: User Settings > My Account > Enable Authenticator App.
- Have ready: the website address, the support e-mail, the server icon
  (`deploy/marketing/discord/server-icon/lunarisot-server-icon-1024.png`).
- Your admin account's profile picture, the Moon Warden: `deploy/marketing/discord/avatar/lunarisot-admin-avatar-1024.png`
  (User Settings > Profiles > Change Avatar).
- Have a second, normal Discord account to test what a new member sees.

## Step 1: Create the Server

1. In Discord, click "+" (Add a Server) > Create My Own > For a club or community.
2. Name: LunarisOT.
3. Icon: `deploy/marketing/discord/server-icon/lunarisot-server-icon-1024.png` (the werewolf under the full moon, our
   name above it; owner's pick, 2026-10-05). The same picture without the name: `lunarisot-server-icon-plain-1024.png`.
4. Delete the channels Discord made for you. You make your own in Step 3.

## Step 2: Roles

Server Settings > Roles. Make them in this order, from the top.
A role can only manage the roles below it.

| Role | Colour | Shown apart | Who | What it may do (on top of @everyone) |
|---|---|---|---|---|
| Owner | #D9B45A gold | yes | you | Nothing to tick: the server owner already has every right. The role only shows your name in gold. |
| Admin | #E5534B red | yes | 1-2 staff leads | Manage Server, Manage Roles, Manage Channels, Manage Webhooks, Manage Expressions, Create Expressions, View Audit Log, View Server Insights, Kick/Approve/Prune Members, Ban Members, Timeout Members, Manage Nicknames, Manage Messages, Pin Messages, Manage Threads and Posts, Bypass Slowmode, Mention @everyone/@here/All Roles, Create Public Threads, Create Private Threads, Attach Files, Create Polls, Mute Members, Deafen Members, Move Members, Priority Speaker, Create Events, Manage Events |
| Community Manager | #F0883E orange | yes | community managers | View Audit Log, Kick/Approve/Prune Members, Ban Members, Timeout Members, Manage Nicknames, Manage Messages, Pin Messages, Manage Threads and Posts, Bypass Slowmode, Mention @everyone/@here/All Roles, Create Public Threads, Create Private Threads, Attach Files, Create Polls, Mute Members, Deafen Members, Move Members, Priority Speaker, Create Events, Manage Events |
| Gamemaster | #3FB950 green | yes | gamemasters | View Audit Log, Kick/Approve/Prune Members, Timeout Members, Manage Nicknames, Manage Messages, Pin Messages, Manage Threads and Posts, Bypass Slowmode, Attach Files, Mute Members, Move Members |
| Tutor | #58A6FF blue | yes | volunteer helpers | Nothing server-wide. In #help and #bug-reports: Manage Threads and Posts (Step 3). Sees #staff-handbook. |
| Content Creator | #BC8CFF purple | yes | approved streamers | Nothing server-wide. May post in #streams. |
| Founder (later) | #C0C8D8 silver | no | Founder pack buyers, given by hand | Nothing: a badge. |
| Event pings | none | no | members who want them | Nothing. |
| Status pings | none | no | members who want them | Nothing. |
| Knight, Paladin, Sorcerer, Druid, Monk | none | no | picked in Onboarding | Nothing: shows the vocation. |
| Português, Español (later) | none | no | picked in Onboarding | Opens their category. |

For every role: "Allow anyone to @mention this role" stays **off**.
Only Admin and Community Manager can ping roles (Mention @everyone/@here/All Roles).

**@everyone** (Server Settings > Roles > @everyone):

- On: View Channels, Create Invite, Change Nickname.
- On: Send Messages and Create Posts, Send Messages in Threads and Posts, Read Message History.
- On: Embed Links, Add Reactions, Use External Emoji, Use Application Commands.
- On: Connect, Speak, Video, Use Voice Activity.
- Off: everything else.
- That includes: Attach Files, Create Public Threads, Create Private Threads, Create Polls.
- That includes: Mention @everyone/@here/All Roles, Use External Stickers, Send Text-to-Speech Messages.
- That includes: Send Voice Messages, Use Soundboard, Use External Sounds, Use Activities, Use External Apps.
- That includes: Create Events and every "Manage" permission.

The rules for roles:

- Nobody gets Administrator. It ignores every channel setting.
- Only Owner and Admin hold Manage Webhooks, Manage Server and Manage Roles.
- Manage Webhooks shows every webhook address. Keep it to you and one admin.
- Every staff member turns on 2FA. Step 4 makes it required for moderators.
- Webhooks are not members: they need no role and can post in read-only channels.

## Step 3: Categories and Channels

Make them in this order. Short lowercase names, at most one emoji, under 25 letters (Discord cuts longer names).

**Read-only** below means: in the channel's settings > Permissions > @everyone:
Send Messages and Create Posts **off**, Create Public Threads **off**, Create Private Threads **off**, Add Reactions on.
Staff roles that post there: Send Messages and Create Posts **on**.

Set the permissions on the category, then let its channels follow it ("Sync now").

### START HERE (everyone reads, staff write)

| Channel | Type | What it is for | Who writes | Slow mode |
|---|---|---|---|---|
| #welcome | Text, read-only | What LunarisOT is, 3 steps to join, links. The website's invite opens here. | staff | - |
| #rules | Text, read-only | The rules (Step 6). Discord's "Rules channel". | staff | - |
| #announcements | Announcement, read-only | Website news (bridge) and launch posts. Other servers can follow it. | Community Manager, Admin, the news webhook | - |
| #server-status | Text, read-only | ONE message with the players online (bridge); restarts and maintenance. | staff, the status webhook | - |
| #events | Text, read-only | Weekend events, Full Moon, the calendar. | staff | - |

### LUNARISOT (the world's feeds)

| Channel | Type | What it is for | Who writes | Slow mode |
|---|---|---|---|---|
| #hall-of-fame | Text, read-only | Hall of Fame firsts (bridge). | the Hall of Fame webhook | - |
| #deaths | Text, read-only | Deaths from level 150 (bridge, silent). Members pick it in Onboarding. | the deaths webhook | - |

### COMMUNITY

| Channel | Type | What it is for | Who writes | Slow mode |
|---|---|---|---|---|
| #general | Text | The main chat, in English. | everyone | 3 s |
| #help | Forum | Questions. Tags: Quests, Hunting, Client, Account, Other. Turn on "Require a tag". Tutors answer. | everyone | - |
| #trade | Text | Trades inside the game only. No real money. | everyone | 2 min |
| #looking-for-team | Text | Find a team for a hunt, a boss or a quest. | everyone | 30 s |

### FEEDBACK

| Channel | Type | What it is for | Who writes | Slow mode |
|---|---|---|---|---|
| #suggestions | Forum | Ideas. Staff-only tags: Under review, Planned, Done, Not planned. Default reaction 👍. | everyone | 10 min per post |
| #bug-reports | Forum | Bugs. Tags: Client, Quest, NPC, Map, Website, Store. Staff-only tags: Confirmed, Fixed, Not a bug. | everyone (files allowed) | - |

A bug that copies items or gold goes in a ticket, never in #bug-reports.
Forum tags: a tag is staff-only when "Only moderators can apply this tag" is on.

### SUPPORT

| Channel | Type | What it is for | Who writes | Slow mode |
|---|---|---|---|---|
| #support-info | Text, read-only | Where to get which help (Step 6). | staff | - |
| #open-a-ticket | Text | Members open a private thread: a ticket (Step 7). | nobody in the channel itself | - |

#open-a-ticket for @everyone: Send Messages and Create Posts **off**, Create Private Threads **on**,
Send Messages in Threads and Posts **on**, Attach Files **on**.

### HANGOUT

| Channel | Type | What it is for | Who writes | Slow mode |
|---|---|---|---|---|
| #screenshots | Text | Pictures. @everyone: Attach Files **on** here. | everyone | 30 s |
| #off-topic | Text | Anything else. The rules still count. | everyone | - |
| #streams | Text | Live links. @everyone: Send off. Content Creator: Send on, Embed Links on. | Content Creator | - |

### VOICE

| Channel | Type | Limit |
|---|---|---|
| Lobby | Voice | none |
| Hunt 1 | Voice | 5 people |
| Hunt 2 | Voice | 5 people |
| Boss Team | Voice | 10 people |

### STAFF (private)

On the category: @everyone View Channels **off**. Admin, Community Manager, Gamemaster: View Channels **on**.

| Channel | Type | What it is for |
|---|---|---|
| #staff-chat | Text | Team talk. |
| #staff-reports | Text | The bridge: the weekly economy summary, anti-bot flags to review, notes about the bridge. |
| #mod-log | Text | AutoMod alerts, raid and activity alerts. |
| #discord-updates | Text | Discord's own notes to Community servers. |
| #staff-handbook | Text, read-only | The GM handbook, ready answers, the ticket steps. Tutor: View Channels on, Send off. |
| Staff Room | Voice | Staff talk. |

Tutors see #staff-handbook only. In #help and #bug-reports give Tutor: Manage Threads and Posts **on** (tag, close, lock).

### Later: Portuguese and Spanish

PORTUGUÊS (#geral, #ajuda) and ESPAÑOL (#general-es, #ayuda), each hidden from @everyone and open to its language role.
See "Later" at the end.

## Step 4: Community and Safety Settings

Server Settings > Enable Community > Get Started:

- Verification level: **Medium** (a Discord account older than 5 minutes).
- Explicit image filter: scan media from **all members**.
- Rules channel: #rules. Community updates channel: #discord-updates.
- Default notifications: **Only @mentions**.
- "Remove moderation permissions from @everyone": yes.
- Primary language: English.

Verification **High** (10 minutes in the server before talking):

- In launch week: Saturday 12 December to Saturday 19 December 2026.
- During a raid.
- Back to Medium afterwards.

Server Settings > Safety Setup:

- "Require 2FA for moderator actions": **on**.
- Raid protection and CAPTCHA: on. Alerts go to #mod-log.
- Activity alerts: to #mod-log.

### AutoMod (Server Settings > Safety Setup > AutoMod)

1. **Commonly flagged words**: all three lists. Block the message, alert #mod-log.
2. **Block spam content**: block, alert #mod-log.
3. **Block mention spam**: 5 mentions, raid protection on. Block, alert #mod-log, timeout 10 minutes.
4. **Custom: real money and scams.** Alert #mod-log; block the clear ones. Counts in #trade too.
   Words to start with (add PT/ES ones as you see them): sell gold, buy gold, selling char, buying char,
   vendo char, compro gold, vendo personaje, free coins, free lunari, free nitro, nitro gift.
5. **Custom: other servers' invites.** Block `discord.gg/` and `discord.com/invite`.
   Put our own invite code in the allow list. Staff roles are exempt.
6. **Custom: password phishing.** Block and alert: "your password", "give me your password",
   "account and password", "send your login", "verify your account".
7. **Member names**: block staff look-alikes, like the website (owner, 2026-10-04: "players cant just immitate staff").
   Two regex patterns (Discord allows 10, each up to 260 characters):
   - `(?i)(^|[\W_])(g[\W_]*m|c[\W_]*m|g[o0]ds?|adm[i1l]ns?|m[o0]ds?|staff|supp?[o0]rt|tut[o0]rs?|[o0]ff?[i1l]c[i1l]al|[o0]wner|cipsoft)([\W_]|$)`
     (a whole word: "GM Bob", "G.M. Bob", "GM_Bob", "Admln", "M0d", "Oficial Staff"; not "Godric" or "Big Mike")
   - `(?i)(adm[i1l]n|game[\W_]*master|community[\W_]*manager|moderat[o0]r|lunar[i1l]s)`
     (anywhere: "Adminbob", "Game_Master", "LunarisOT Support")
   Discord then makes the member change it. Staff roles are exempt. Before relying on it, set a test account's
   nickname to "GM Test" and to "Godric" and check that only the first is blocked.

Block message (at most 150 letters): `Blocked by the server rules. See #rules.`

## Step 5: Onboarding

Server Settings > Onboarding.

**Default channels** (14): #welcome, #rules, #announcements, #server-status, #events, #hall-of-fame, #general, #help,
#trade, #looking-for-team, #suggestions, #bug-reports, #support-info, #open-a-ticket.
Discord needs at least 7, and 5 where everyone can write: #general, #help, #trade, #looking-for-team,
#suggestions, #bug-reports.

**Questions**

| Question | When | Answers | Each answer gives |
|---|---|---|---|
| What do you want to see? | before joining, several answers, not required | Deaths feed / Pictures and chat / Voice chat / Streams | #deaths / #screenshots and #off-topic / the VOICE channels / #streams |
| Your main vocation? | in Channels & Roles, one answer | Knight / Paladin / Sorcerer / Druid / Monk | that role |
| Which pings do you want? | in Channels & Roles, several answers | Events / Server status | Event pings / Status pings |
| Language? (later) | before joining, one answer | English / Português / Español | nothing / Português / Español |

No rules inside the questions: Discord's own advice. At most 6 answers per question.

**Rules Screening** (members accept the rules before they can talk). Turn it on, then paste these 16 rules,
one per line (Discord takes up to 16, each up to 300 letters):

1. Play your characters yourself. No bots, cavebots or macros.
2. Allowed: the Lunaris Client, our official client. CipSoft's 15.11 client also works; we don't offer or support it.
3. The Lunaris Client's Helper attacks only while you play. A changed client that does more is a bot.
4. Up to 2 characters online at once, each played by you.
5. A team check in the game? Say !here within 5 minutes.
6. Using a bug on purpose is a ban. Report bugs instead.
7. No trading for real money: every account involved is banned.
8. Refunds follow the Refunds page on our website.
9. Be respectful: no harassment, hate speech or threats.
10. No scams. Staff don't return what scams take.
11. No spam and no ads for other servers.
12. No names that insult, are hateful or sexual, or look like staff.
13. Never pretend to be staff. Staff never ask for your password.
14. English in the main channels. Keep each channel on its topic.
15. Never post personal data, yours or anyone's.
16. Appeals: write to [support e-mail]. Full rules in #rules.

**Server Guide** (part of Onboarding):

- Welcome sign: `Welcome to LunarisOT: the real map, Optional PvP. We open on Saturday 12 December 2026.`
- To-dos (4): Read the rules (#rules). Get the game (#welcome has the link). Say hi (#general). Pick your vocation (Channels & Roles).
- Resources: Start here (#welcome), Get help (#support-info), Events (#events).

Test it with your second account: join with the invite, answer the questions, accept the rules.

## Step 6: Texts to Paste

### #rules (four messages)

```
# LunarisOT Rules
These rules count in the game, on our website and here.

## Play Fair
- Play your characters yourself.
- No bots, cavebots or macros.
- Allowed: the Lunaris Client, our official client.
- CipSoft's regular 15.11 client also works; we don't offer or support it.
- The Lunaris Client's Helper is allowed.
- It may attack monsters only while you play.
- It never walks and never attacks players.
- In arenas it pauses, healing too.
- A changed client that does more is a bot.
- Up to 2 characters online at the same time.
- Play each of them yourself.

## Team Checks
- A team member may ask you to say !here.
- Say it in the game chat within 5 minutes.

## Bugs
- Using a bug on purpose gets you banned.
- What you gained with it is taken away.
- Found a bug? Post it in #bug-reports.
- Serious bugs (copying items): open a ticket.
- Never post how a bug is used.
```

```
## Names
- No names that insult others.
- No racist, sexual or hateful names.
- No staff-like names (GM, CM, God, Admin, Support).
- This counts for Discord names too.
- Staff can lock such a name in the game.
- The character waits in its temple for a new name (free).
- Staff may also delete such a character.

## Be Kind
- No harassment, hate speech or threats.
- No spam.
- No ads for other servers.
- Never pretend to be staff.
- Staff never ask for your password.

## Accounts and Trading
- Keep your password to yourself.
- A shared account is your own risk.
- No trading for real money.
- Selling or buying characters, items or gold for money is a ban.
- Every account involved is banned.
- Trades in the game are your choice.
- Staff don't return what scams take.
```

```
## Lunari and Payments
- Unspent Lunari: refund within 14 days.
- Spent Lunari, started VIP, store items: no refund.
- Founder packs: refund until the launch.
- Paid by card? Link (Stripe's checkout) may also refund it within 60 days.
- A payment problem? Write to us first.
- A bank, PayPal or Link took a payment back or refunded it? Its Lunari are taken back.
- Lunari already spent? The account is locked until it is sorted out.
- Closed in our favour? The account opens and the Lunari come back.
- Payments by e-mail only. Never post order numbers here.
- Refunds page: [website]/refunds

## PvP
- LunarisOT is Optional PvP.
- Players can't attack each other outside arenas.
```

```
## If You Break a Rule
- Staff decide by how serious it is.
- A warning, a ban for some days, or a permanent ban.
- A ban covers the whole account.
- Bans are listed on [website]/bans

## Reports
- Report a player in the game: !report name, reason
- From level 20, up to 5 players a day.
- Only the team sees reports.

## Discord
- English in the main channels.
- Keep each channel on its topic.
- Never post personal data, yours or anyone's.
- Discord's Terms and Community Guidelines apply.

## Appeals
- Write to [support e-mail] with your character name.
- Staff answer every appeal.
- Full rules: [website]/rules
```

These say the same as the website's Server Rules, Terms and Refunds pages (setup/trust-pages.php, owner
decision D18; Server Rules v2, 2026-10-03). When those pages change, change these too. Both call the Lunaris Client
our official client (D32), say CipSoft's 15.11 client still works but is not offered or supported (D104, 2026-10-14), and say the Helper may attack monsters only while
the player is at the keyboard (D43, D46: it stops by itself after 5 minutes without keyboard or mouse). The website
says more (what the Helper may do, the team check, how to report); these are the short version.
`deploy/tests/p5_rules_page.php` checks that both name the clients the same way.

### #welcome

```
# Welcome to LunarisOT
Real map. Fair play. No wipes.
Optional PvP, client 15.11.
We open <t:1797051600:F> (<t:1797051600:R>).

## Join in 3 Steps
1. Make an account: [website]/account/create
2. Get the game: [website]/downloads
3. Log in with your e-mail and play.

## Find Your Way
- Rules: #rules
- News: #announcements
- Players online: #server-status
- Questions: #help
- Account, payments, appeals: #support-info
```

`<t:1797051600:F>` shows Saturday 12 December 2026, 00:00 US Eastern in each reader's own time.

### #support-info

```
# Support
We answer every e-mail and ticket within 24 hours, every day.
Everything in one place: [website]/support

## Questions About the Game
Ask in #help. Tutors and players answer.

## A Problem Only Staff Can Solve
Open a ticket in #open-a-ticket.
Only you and staff see it.

## Account, Payments, Refunds, Appeals
Write to [support e-mail].
Never post order numbers, e-mails or passwords here.

## Found a Bug?
Post it in #bug-reports.
A bug that copies items or gold: open a ticket instead.

Staff never ask for your password.
```

### #open-a-ticket (pin it)

```
# Open a Ticket
1. Open the Threads list at the top of this channel.
2. Press Create and pick Private Thread.
3. Name it: your character and the topic.
   Example: Alice Moon - lost item
4. Write what happened. Add pictures if they help.

Only you and staff see your ticket.
Account, payment and refund questions go by e-mail: [support e-mail].
```

## Step 7: Support Without a Bot

- A ticket is a private thread in #open-a-ticket. Only its maker and staff with Manage Threads see it.
- Admin, Community Manager and Gamemaster have Manage Threads: they see every ticket.
- Tutors don't: tickets can be about accounts.
- Staff look at the thread list of #open-a-ticket at least twice a day. Discord does not ping anyone for a new private thread.
- Answer in the thread. When it is solved: close it and lock it.
- Never ask for a password. Accounts, payments, refunds and appeals: by e-mail only.
- Test it with your second account before the server opens.
- If tickets get busy, a ticket bot later (an owner decision).

## Step 8: The Five Webhooks (the Bridge)

The website posts to Discord through five webhooks, one per channel.

| Webhook name | Channel | What it posts |
|---|---|---|
| LunarisOT News | #announcements | Website news: the title, a short text, a link. A normal post (no role ping). |
| LunarisOT Deaths | #deaths | Deaths from level 150, up to 10 in one message. Silent. |
| Hall of Fame | #hall-of-fame | Who did something first. Edited when a GM voids a first. Silent. |
| Server Status | #server-status | ONE message with the players online, edited when the number changes (at most every 5 minutes). |
| Staff Reports | #staff-reports | The weekly economy summary (after Monday's snapshot), anti-bot flags to review, notes about the bridge. |

Names may not contain "discord" or "clyde": Discord refuses them. Every post shows the name LunarisOT.

**Make each webhook:**

1. Server Settings > Integrations > Webhooks > New Webhook.
2. Name it (the table), pick its channel, give it the moon picture.
3. Press Copy Webhook URL.
4. Paste it into the settings file, between the quotes of its line (`'news' => '...'`).

**The settings file** (template: deploy/discord.example.php):

- On the server: `/opt/tibiaot/discord.local.php`. install.sh makes it once and never overwrites it.
  Open it with `sudo nano /opt/tibiaot/discord.local.php`, paste, save with Ctrl+O, Enter, Ctrl+X.
- On this PC: `discord.local.php` next to the website folder (copy deploy\discord.example.php there first).
- When all five are in: set `'enabled' => true` and `'site_url' => '[website]'`.

**A webhook address is a password.** Anyone who has it can post in that channel as LunarisOT.

- Never paste it in chat, Discord, a ticket, a screenshot or git. The file is git-ignored.
- If one leaks: delete that webhook (Integrations > Webhooks > the webhook > Delete Webhook), make a new one, paste the new address.

**Check, then let it run:**

1. See what it would send, without sending anything:
   `sudo -u www-data php /var/www/tibiaot/plugins/lunaris-discord/bridge.php --once --dry-run`
2. Cron starts it every minute (install.sh sets that up). While `'enabled' => false` it does nothing.
3. The first run posts only the players-online message. Old news, deaths, firsts and flags are not posted.
4. To post the latest news once: `sudo -u www-data php /var/www/tibiaot/plugins/lunaris-discord/bridge.php --once --backfill-news 1`
5. What it did: `/var/www/tibiaot/system/logs/discord.log` (one line per post; a quiet minute writes nothing).

**Good to know:**

- Never put a webhook address into the game server's config.lua: `discordWebhookURL` stays empty.
  The game retries a failed post every second, forever, and posts every death of any level.
  Discord then blocks the server's address, and that would stop the website's posts too.
- If you remake the Server Status webhook, delete the old players-online message by hand.
  A new webhook can't edit the old one's message; the bridge posts a new one.
- The bridge stops using a webhook Discord says is gone, and tells #staff-reports.
  Make a new webhook and paste its address: it starts again by itself.

**What the bridge promises:**

- It pings nobody: never @everyone, @here or a role.
- Deaths, Hall of Fame posts and the online count are silent: no phone notification.
- A few messages a minute per channel at most; it waits when Discord asks it to.
- It never posts IP addresses, e-mail addresses, account numbers or order numbers.
- Staff characters and test accounts never appear.
- Each thing is posted once. Beta Hall of Fame records (before the launch) are never posted.
- If Discord blocks the server, it stops for 60 minutes and tells #staff-reports.

## Step 9: The Website's Invite

1. In #welcome: Invite People > Edit invite link.
2. Expire after: **Never**. Max number of uses: **No limit**. Generate a New Link. Copy it.
3. Give it to the website's Discord button.
4. Open it once a day in a private browser window: a dead invite on the website loses players.

A custom address (discord.gg/lunarisot) needs Boost Level 3: later.

## Launch Week (Saturday 12 to Saturday 19 December 2026)

- Verification: High. Back to Medium after.
- A raid: Server Settings > Invites > Pause Invites, then look at #mod-log.
- Beta deaths in #deaths: clear the channel at the launch (a new channel and a new webhook is quickest).

## Later

- **Portuguese and Spanish:** add the Language question, the roles Português and Español and their hidden
  categories. The English rules stay the binding text; pin a translation in each category. The bridge stays in English.
- **Discovery** (Discord's server search): Community on, 2FA for moderators, at least 8 weeks old, 1,000 members.
  The earliest is 8 weeks after the Discord server is created. Discord's rules ask to respect others' brands:
  a fan server can be refused.
- **Founder role:** by hand for now.
- **A ticket bot**, if tickets get busy.

## To Confirm (D-W5, D-W6)

- Deaths from level 150.
- Verification Medium, High in launch week.
- Tickets: private threads, no bot.
- News: a plain post. Staff press Publish to send it to following servers (Discord allows 10 an hour).
- The staff role names: Admin, Community Manager, Gamemaster, Tutor.
- Who holds Manage Webhooks: you and one admin.

## For Staff and Claude: How the Bridge Works

- Files: `website/plugins/lunaris-discord/` (`bridge.php`, `lib/`), settings template `deploy/discord.example.php`.
- A command-line job: cron runs `bridge.php --once` every minute as www-data. A web request gets an empty 404.
- It reads the website's database settings (website/config.local.php) and only reads game tables.
- It writes two tables of its own, made by itself: `lunaris_discord_sent` (one row per thing posted, written
  before the call, so nothing posts twice) and `lunaris_discord_state` (cursors, the online message, pauses).
  *Correction (the website stability 2 chat, 2026-10-21; cloud T4's improvement 10): "nothing posts twice" holds once
  Discord has answered. A call that gets no answer (the 10 s timeout, `Discord.php`'s RETRY; a crash in between) is
  tried again in a later run, so a post Discord took without its answer arriving shows twice: delivery is at least
  once, never lost. Discord's webhooks have no key that would let a retry be recognised.*
- One run at a time (a database lock); a run stops starting calls after 40 seconds.
- Sending: `/api/v10/` addresses, `?wait=true`, `allowed_mentions` on every post and edit, 2 s between calls to one
  webhook, small caps per run, Discord's waits respected, 404/401/403 switch a webhook off until its address changes,
  a refused post is never sent again, a Cloudflare page or 20 errors in 10 minutes stop everything for 60 minutes.
- Test (a local Discord stand-in, a scratch database, about 3 minutes): `tools\php\php.exe deploy\tests\p5_discord_bridge.php`.
- Start over completely (all feeds start at the newest rows again):
  `DROP TABLE lunaris_discord_sent, lunaris_discord_state;` (the bridge makes them again).

## Sources (checked 2026-10-02)

Discord's developer docs:

- Webhooks: https://docs.discord.com/developers/resources/webhook
- Messages, embeds, limits, allowed mentions, flags: https://docs.discord.com/developers/resources/message
- Rate limits: https://docs.discord.com/developers/topics/rate-limits
- Error codes: https://docs.discord.com/developers/topics/opcodes-and-status-codes
- Permissions: https://docs.discord.com/developers/topics/permissions
- API versions, message formatting, timestamps: https://docs.discord.com/developers/reference
- Change log (rate-limit waits in seconds since API v8): https://docs.discord.com/developers/change-log
- Guilds, verification levels, onboarding: https://docs.discord.com/developers/resources/guild
- AutoMod: https://docs.discord.com/developers/resources/auto-moderation
- Channels, forums, threads: https://docs.discord.com/developers/resources/channel

Discord Help Center:

- Community servers: https://support.discord.com/hc/en-us/articles/360047132851-Enabling-Your-Community-Server
- Onboarding: https://support.discord.com/hc/en-us/articles/11074987197975-Community-Onboarding-FAQ
- Server Guide: https://support.discord.com/hc/en-us/articles/13497665141655-Server-Guide-FAQ
- Rules Screening: https://support.discord.com/hc/en-us/articles/1500000466882-Rules-Screening-FAQ
- AutoMod: https://support.discord.com/hc/en-us/articles/4421269296535-AutoMod-FAQ
- Raids: https://support.discord.com/hc/en-us/articles/10989121220631-How-to-Protect-Your-Server-from-Raids-101
- Verification levels: https://support.discord.com/hc/en-us/articles/216679607-Verification-Levels
- Announcement channels: https://support.discord.com/hc/en-us/articles/360032008192-Announcement-Channel-FAQ
- Forum channels: https://support.discord.com/hc/en-us/articles/6208479917079-Forum-Channels-FAQ
- Threads: https://support.discord.com/hc/en-us/articles/4403205878423-Threads-FAQ
- Slowmode: https://support.discord.com/hc/en-us/articles/360016150952-Slowmode-FAQ
- Webhooks: https://support.discord.com/hc/en-us/articles/228383668-Intro-to-Webhooks
- Roles and permissions: https://support.discord.com/hc/en-us/articles/214836687-Discord-Roles-and-Permissions
- Discovery: https://support.discord.com/hc/en-us/articles/360030843331-Enabling-Server-Discovery
- Invites: https://support.discord.com/hc/en-us/articles/208866998
- Custom invite link: https://support.discord.com/hc/en-us/articles/115001542132

Discord's community guides: https://discord.com/community/channel-categories-and-names ,
https://discord.com/community/developing-server-rules , https://discord.com/community/permissions-on-discord-discord .

Discord staff answers on GitHub: https://github.com/discord/discord-api-docs/issues/4043 (hidden per-channel limit;
follow Retry-After), https://github.com/discord/discord-api-docs/issues/4413 (edit limit 30046),
https://github.com/discord/discord-api-docs/issues/2474 (allowed_mentions is not kept on an edit).

Other OT servers (layout, roles, voice rooms): https://discord.com/servers/rubinot-1069690873178226819 ,
https://www.gunzodus.net/support .
