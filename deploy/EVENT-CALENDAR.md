# Event calendar (GM guide)

LunarisOT's weekend events (owner decision D20, option B). The calendar lives in
`data/json/eventscheduler/events.json` (edit `deploy/server-overrides/data/json/eventscheduler/events.json` and copy it
to `server/`). Canary reads it at every start, so events switch at the daily server save (06:00 server time, US
Eastern). The login server reads it on every request, so the client's event calendar shows changes at once.

Players see the same file in the game (`!events`, and a line at login while an event is on), on the website's Event
Schedule (`/events`, and the "today" box) and in the client (Event Schedule and Hint panel on the login screen).

Check every change with `powershell -ExecutionPolicy Bypass -File deploy\tests\p3_event_calendar.ps1`.

## The rotation

Every event runs from Friday's server save to Monday's (`starthour`/`endhour` `"06:00"`). The one exception is the
"LunarisOT Launch" entry: it starts at the launch itself, Sat 12 Dec 2026 at `"00:00"` (owner, 2026-10-02: the website
counts down to that moment; it has no in-game effects, and Canary reads it at the start the launch begins with).

| Weekend of the month | Event |
|---|---|
| 1st | The big one, alternating: **Double XP & Skill** (every second month), **Rapid Respawn 5x** (the months between) |
| 2nd | **Double Bestiary** (bestiary and bosstiary kills count double, respawn 1.5x) |
| 3rd | **Fast Exercise** (exercise weapons twice as fast) |
| 4th | **Forge Time** (forge success 70% instead of 50%) |
| 5th (when there is one) | **Fast Respawn 2x** |

Double XP only about once every two months, like real Tibia, so levels do not inflate on a server that never wipes.
Real Tibia's extras: an extended **Holiday Double XP & Skill** from 23 December to the server save after the 27th, and
the **Full Moon** from the server save of the 12th to the server save of the 15th of every month (Grimvale's
were-creatures), with its own one-day **Feroxa** entry on the 13th (the client shows one text on every day of an event, so the Full Moon's text must not name a day). Add both a year ahead.

**Double Loot** only as compensation after a long unplanned downtime (like CipSoft): name the event
"... Compensation" (the check refuses loot bonuses otherwise).

## Keeping it planned ahead

Players must always see what is coming. Keep the weekend events planned **at least 6 weeks ahead** and the Full Moon
and Feroxa entries **at least 3 months ahead** (planned now: weekends to 8 March 2027, Full Moon to December 2027). The
server logs a warning at every start when the weekends run out within 6 weeks (`[EventCalendar] weekend events are
only planned until ...`), and `p3_event_calendar.ps1` fails. Add the next month at the start of each month.

## Adding a month

Copy an entry of the same kind and change `startdate`/`enddate`. Dates are **month/day/year** (`"02/05/2027"` is
5 February), exactly as Canary reads them. The client's Event Schedule shows no dates, so every description starts with them, exactly like this: `Fri 5 Feb 06:00 to Mon 8 Feb 06:00 (US Eastern). ` (a one-day event: `Sat 13 Feb, from 06:00 (US Eastern). `), then one or two short, plain sentences (at most 200 letters in all; the client shows it as a tooltip), then a blank line and always the same ending: `\n\nSee every event: click the Event Schedule for the calendar, or open Events on the website.`

| `ingame` key | Effect |
|---|---|
| `exprate: 200` | +100% experience, added like real Tibia's bonus (next to XP boost and low-level bonus) |
| `skillrate: 200` | Skills and magic level twice as fast, also offline training; not fishing |
| `spawnrate: 500` / `200` / `150` | Map spawns 5x / 2x / 1.5x faster (raid monsters are not affected; quest-room bosses that respawn from the map are, the engine cannot leave them out) |
| `doublebestiary`, `doublebosstiary: true` | Kills count double in the bestiary / bosstiary |
| `fastexercise: true` | Exercise weapons twice as fast (VIP's 10% on top) |
| `forgechance: 120` | Forge success +20 points (50% -> 70%) |

Do not use `bosscooldown`: Canary only changes the timer shown in the Cyclopedia, not the real cooldowns. Two events at
the same time must not set the same key (Canary applies only the first).
