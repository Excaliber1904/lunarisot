# Owner inputs: fill these in once

Written 2026-10-03 (website chat 2, D-W14 and D-W15 in `deploy/WEBSITE-PLAN.md` section 11). Each input has **one
place**. Fill it in there, and every page shows it. Until then the pages say "our support e-mail (coming before the
launch)" and show no Discord. You can do this alone, one row at a time.

**Check everything at once:** `tools\php\php.exe deploy\tests\p5_contact_info.php` (it also proves the pages work once
the inputs are set, with test values it keeps in memory).

**After a change on this PC** the website shows it within 10 minutes, or at once after
`tools\php\php.exe setup\myaac-clear-cache.php`.
**On the VPS:** `sudo TIBIAOT_WEB=/var/www/tibiaot php /opt/tibiaot/setup/myaac-clear-cache.php`.

## The inputs

| Input | Where to put it | What changes on the site | How to check |
|---|---|---|---|
| **The support e-mail** (must be a real address you read). **Set 2026-10-03: support@lunarisot.com**; the domain's mail is Google Workspace (owner, 2026-10-03): support@ is the owner's Workspace user, sender name "LunarisOT Support", DKIM and DMARC set, tested in and out | **This PC:** `deploy/config-settings.lua` line 13: `ownerEmail = "support@your-domain"`. Then run `powershell -ExecutionPolicy Bypass -File deploy\apply-config.ps1` (it copies it into `server/config.lua`; the website reads it within 2 minutes). **VPS:** the same line in the bundle's `config-settings.lua`; `install.sh` applies it on every run. | Every "our support e-mail (coming before the launch)" becomes your address as a link: the Rules (appeals; bugs while there is no Discord), Terms, Refunds, Privacy, Lost Account, the Support page and the FAQ. The game and the server lists use the same value. | `/refunds` and `/support` show the address. `p5_contact_info.php` and `p5_rules_page.php` pass. Set it **before you take real payments** (Founder packs, Refunds). |
| **The Discord invite** (never expiring: `deploy/DISCORD.md` Step 9) | **This PC:** `website/templates/tibiacom/config.ini`: `social_discord` (line 18), the whole link, for example `social_discord = "https://discord.gg/AbCd1234"`. Only a `discord.gg/...` or `discord.com/invite/...` link counts. **VPS:** before the first install, set it here (the bundle carries it); after that edit `/var/www/tibiaot/templates/tibiacom/config.ini` (`sudo nano ...`), then clear the cache (above). Re-running `install.sh` with a new bundle keeps a link set on the VPS (a link left empty there takes the bundle's; overnight chat, 2026-10-04). | The Discord button on the top bar of every page, "Join Our Discord" on the home page, the Discord link in the side box, the Rules' "Found a bug? Post it in #bug-reports", and on the Support page and in the FAQ: #help, #bug-reports and a private ticket in #open-a-ticket. | The top bar shows "Discord" on every page. `p5_contact_info.php` passes. |
| **The social links** (YouTube, TikTok, Instagram, X) | The same `config.ini`: `social_youtube` (line 19), `social_tiktok` (line 20), `social_instagram` (line 21), `social_x` (line 22). Full `https://` links. VPS: as for Discord (re-runs keep them too). | The side box "Follow Us" lists each one you set (none set: the box stays hidden). | The side box on any page. |
| **The reply time and when we answer** (D-W15: 24 hours, every day, no set hours) | **Admin > Settings > LunarisOT Support** (in the browser; this PC and the VPS each have their own): **Reply Time (Hours)** (24 now; 0 = no promise) and **When We Answer** ("every day" now; for example "every day, 10:00-22:00 US Eastern"). | The top of the Support page: "We answer every e-mail and ticket within 24 hours." and "We answer every day." | `/support`. |
| **Your team's languages** | **Admin > Settings > LunarisOT Support > Team Languages**: one line per staff character, `Name = English, Spanish`. | Each member's card on Our Team (`/team`) shows their languages. Names that are not staff are left out. | `/team`. |

## Pointers (set elsewhere)

| Input | Where | Notes |
|---|---|---|
| **The domain** (`site_url`) | `install.sh --domain play.your-domain` on the VPS writes it into `website/config.local.php`. On this PC it stays `http://localhost:8080`. | Every link and picture address uses it. Open the site only under that name (tracker Phase 5 finding (20): other names are blocked by the security policy). |
| **SMTP (sending e-mail)** | Admin > Settings > Mail, once you have the domain and a provider (SES or Brevo, D-W4). | E-mail confirmation and password resets stay off until then (D-W4); Lost Account tells players to write to the support e-mail meanwhile. Before switching mail on: the tracker row "Mail". |
| **The card marks** (Visa, Mastercard, Amex) | `website/images/payments/` (what to get and the rules: `website/images/payments/SOURCES.txt`). | Until then the card button says "Card". Tracker row "Card network marks". |

Other chats read these same places (the launch kit's `deploy/marketing/fill.php`). If an input ever moves, update this
file, `website/plugins/lunaris-site/lib/Contact.php` and tell them.
