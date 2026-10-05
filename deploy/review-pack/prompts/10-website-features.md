# Area 10: Website features: pages, GM tools, the Discord bridge and rankings

**Why now:** the website is the first thing players see (it goes public the week of 18 Oct 2026), and its busiest
pages (rankings, characters, who is online) are the easiest to overload.

## What is in this zip

Our website plugins: `lunaris-site` (landing, Server Info, support, trust pages and more), `lunaris-rankings`
(highscores and the Hall of Fame), `lunaris-events` (the event calendar), `lunaris-gm` (GM tools and their audit log),
`lunaris-discord` (the bridge that posts to Discord), and `lunaris-client` (downloads). Also our theme
(`website/templates/tibiacom/`: Twig, PHP, CSS and JS), the changelog, FAQ and trust-page content, the website plan,
the Discord setup, the page-check and crawl test scripts.

## Reading order

1. `website/plugins/lunaris-gm/`
2. `website/plugins/lunaris-discord/`
3. `website/plugins/lunaris-rankings/`
4. `website/plugins/lunaris-site/`, `lunaris-events/`, `lunaris-client/`
5. `website/templates/tibiacom/index.php`, then the rest of the theme
6. `deploy/WEBSITE-PLAN.md`, `deploy/DISCORD.md`, the rest

## Part A: hunt for

- GM tools: the audit log's integrity, and whether each tool does what it says. Their security (who may open them,
  CSRF on every action, player text escaped) was reviewed with zip 03 (round 2, 2026-10-05): skip it here.
- The Discord bridge: secrets, and injection into Discord messages from player-controlled text (`@everyone`
  mentions, markdown and links in character or guild names).
- XSS from player-controlled data (character names, comments, guild names) on rankings, character and other pages.
- Privacy: the character page's privacy switches honored everywhere (every page, feed and JSON endpoint).
- Load: queries on big tables without indexes or limits, pages that rebuild on every visit, cache stampedes, any
  page a visitor could refresh to slow the server down.

## Part B: improvements we would like your view on

- Page speed and SEO for the landing and Server Info pages (CSS weight, images, caching headers).
- The path from landing to account, download and first login: where players drop off and how to fix it.
- Features players expect on top Open Tibia websites (compare with RubinOT and other leading servers if you know
  them), and accessibility and phone layout.

## Out of scope here

Accounts and login (zip 03, which also reviewed the GM tools' security), payments (zip 02).
