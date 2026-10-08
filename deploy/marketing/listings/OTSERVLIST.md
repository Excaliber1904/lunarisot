# otservlist.org: Our Listing

The biggest list (`../research/LISTS.md`). Listing is free; the paid spots are in `../ADS-PLAN.md` (D-L8).

## When

- **Add the server on Sat 14 Nov 2026** (the beta), as soon as its status port answers. A server can be listed
  before it opens: the title says when.
- **Keep the status port answering while the server is closed** (30 Nov to 4 Dec, 7 Dec to the launch): close logins
  with `/closeserver` instead of stopping Canary (`../../LAUNCH-DAY.md`). Lists hide or delete servers that stay
  offline.
- **Change the title at the launch** (Sat 12 Dec, after "We Are Live").
- **Before listing, Phase 6 checks what our status port reports** (players online, per IP, idle and exercise-training
  players) against otservlist's rules: at most 4 characters per IP counted, no idle or training players. A wrong
  count is an IP ban (tracker finding, Phase 7 launch kit).

## The Fields

| Field | Value | Notes |
|---|---|---|
| Server address | `[server address]` | The domain the VPS answers on (the website's, `install.sh --domain`) |
| Port | `7171` | The status port (`install.sh` sets `statusProtocolPort = 7171`) |
| Title, before the launch (at most 20 characters) | `LunarisOT · 12 Dec` | 18 characters |
| Title, from the launch | `LunarisOT · No Wipes` | 20 characters |
| Type | Non-PvP (nPVP) | Our Optional PvP: no player attacks outside arenas |
| Version | Filled in by the list from the status port | It will show **[15.1]** (otservlist rounds 15.11 to one decimal); the description says 15.11 |
| Experience | `80` if the field takes one number | The highest stage (levels 9-50), as RubinOT lists the same table. The description's first lines give the whole table: never "x80" alone in our own words |
| Country | United States | Hosted in the US (East) |
| Website | `[website]` | |

## Description

Paste as plain text. Every number is in `../FACTS.md`.

```
LunarisOT: the real map, Optional PvP, client 15.11. English-speaking, hosted in the US (East).
Opens Saturday 12 December 2026, 00:00 US Eastern (Fri 21:00 US Pacific, Sat 02:00 Brasília, Sat 06:00 Warsaw).

RATES
- Experience by level: x50 (1-8), x80 (9-50), x60 (51-100), x40 (101-150), x30 (151-200), x15 (201-300), x12 (301-400), then slower to x1 from level 1401
- +50% experience up to level 50
- Skills and magic level x10 at the start, down to x2
- Loot x1
- Premium free for everyone, all blessings free up to level 50

WHAT YOU GET
- Quests, NPCs and bosses built to match the real game, more restored every week; every change listed with its reason
- Moon Hunts: 64 hunts with Moon Marks and a shop no coins can buy
- Hall of Fame: the first to every level mark, 244 bosses and ten classic quests
- An event every weekend from January, the Full Moon every month
- Two clients, one account: the Lunaris Client (our official client and the recommended one, with its own Wheel of Destiny and a Helper that attacks only while you play) and the Standard Client (Classic Experience: the regular 15.11 client)

FAIR PLAY
- Bots and cavebots banned, up to 2 characters online per person
- VIP adds more experience, a little extra power and comfort
- No wipes after the launch

Website: [website]
Discord: [invite]

PT-BR: Servidor em inglês, aberto a todos. Abre no sábado, 12 de dezembro, às 02:00 (horário de Brasília).
ES: Servidor en inglés, abierto a todos. Abre el viernes 11 de diciembre a las 23:00 (hora de Ciudad de México).

LunarisOT is a fan-made server, not affiliated with CipSoft GmbH.
```
