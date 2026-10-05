# Area 03: Website core: accounts, login, admin and security

**Why now:** the website goes public the week of 18 Oct 2026. Accounts made there are the same accounts players log
into the game with.

## What is in this zip

MyAAC's core (`website/system/`: router, pages, account management, guilds, forum, character pages, settings,
validators, CSRF and rate limits) without its third-party database library (POT, the `OTS_*` classes: ask if you need
a file from it), MyAAC's admin panel (`website/admin/`), our security plugin (`lunaris-security`: security headers,
the ALTCHA captcha), two small account plugins, the theme's account templates and entry page, the database setup
(`setup/myaac-bootstrap.php`), the security tests, and the list of our MyAAC changes (`tracker/PATCHES-website.md`).

Note: the game server checks the same account passwords, so the way passwords are stored is shared between the
website, the Go login server and the engine.

## Reading order

1. `tracker/PATCHES-website.md` (what we changed and why)
2. `website/index.php`, `website/common.php`, `website/system/init.php`, `router.php`, `routes.php`, `functions.php`
3. `website/system/login.php`, `logout.php`, `website/system/pages/account/` (create, login, lost account, change
   password and e-mail, recovery key, two-factor)
4. `website/system/src/` (`CsrfToken.php`, `RateLimit.php`, `Validator.php`, `CreateCharacter.php`, `Settings.php`)
5. `website/plugins/lunaris-security/`
6. `website/system/pages/guilds/`, `pages/forum/`, `pages/characters.php`
7. `website/admin/`
8. everything else

## Part A: hunt for

- Authentication: login, sessions (fixation, lifetime, cookie flags), "remember me", two-factor (`rfc6238.php`),
  brute force and account enumeration.
- Password storage and comparison (how strong, and whether it can be improved without breaking game logins).
- Account recovery: lost account, recovery key, e-mail change and e-mail verification bypasses.
- CSRF on every form that changes something; XSS in Twig templates (`|raw`, player-controlled names, guild text,
  forum posts); SQL injection in raw queries; open redirects.
- Uploads (guild logos and anything else): type checks, storage location, execution.
- IDOR: editing another player's guild, characters or posts by changing an ID.
- Captcha and rate-limit bypasses for account creation (bots mass-creating accounts).
- The admin panel: who can reach it, how admin rights are checked on every action.
- Information leaks: error pages, debug output, version banners.

## Part B: improvements we would like your view on

- Account security players would notice: login alerts by e-mail, a recent-logins list, nudges to turn on two-factor.
- A safe upgrade path for password hashing that keeps game logins working.
- Performance of the most-visited pages (queries per page, caching).
- Anything that makes signing up and getting into the game smoother.

## Out of scope here

The payments plugin (zip 02), the game login (zip 04), our feature plugins and theme (zip 10).
