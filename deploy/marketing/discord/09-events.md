# 09 #events: Events of the First Two Months

- **Channel:** #events (read-only). **Ping:** @Event pings. **When:** the day before an event starts (Thursday for a
  weekend event), and the Full Moon on the 11th.
- Every date, time and effect comes from the calendar (`server/data/json/eventscheduler/events.json`, checked by
  `check-facts.php`). When a month is added to the calendar (`deploy/EVENT-CALENDAR.md`), add its posts here from the
  template at the end.

## Full Moon and Feroxa (post Fri 11 Dec; again on the 11th of each month)

```
# Full Moon Over Grimvale
<t:1797073200:F> to <t:1797332400:F>
The full moon rises over Grimvale, and its bandits turn into were-creatures.
**Feroxa** awaits on Sunday: <t:1797159600:F>.
```

## Holiday Double XP & Skill (post Tue 22 Dec)

```
# Holiday Double XP & Skill
<t:1798023600:F> to <t:1798455600:F>
- +100% experience
- Skills and magic level twice as fast, offline training too (not fishing)
Merry hunting from the LunarisOT team!
```

## Double Bestiary (post Thu 31 Dec)

```
# Double Bestiary
<t:1798801200:F> to <t:1799060400:F>
- Bestiary and Bosstiary kills count double
- Respawn 1.5 times faster
A good weekend to finish those charms.
```

## Rapid Respawn (post Thu 7 Jan)

```
# Rapid Respawn
<t:1799406000:F> to <t:1799665200:F>
- Monsters respawn 5 times faster
Bring supplies: the hunts don't wait.
```

## Full Moon in January (post Mon 11 Jan)

```
# Full Moon Over Grimvale
<t:1799751600:F> to <t:1800010800:F>
The were-creatures are back. **Feroxa** awaits: <t:1799838000:F>.
```

## Fast Exercise (post Thu 14 Jan)

```
# Fast Exercise
<t:1800010800:F> to <t:1800270000:F>
- Exercise weapons train twice as fast (VIP's 10% on top)
```

## Forge Time (post Thu 21 Jan)

```
# Forge Time
<t:1800615600:F> to <t:1800874800:F>
- Forge success 70% instead of 50%
```

## Fast Respawn (post Thu 28 Jan)

```
# Fast Respawn
<t:1801220400:F> to <t:1801479600:F>
- Monsters respawn twice as fast
```

## Double XP & Skill (post Thu 4 Feb)

```
# Double XP & Skill
<t:1801825200:F> to <t:1802084400:F>
- +100% experience
- Skills and magic level twice as fast, offline training too (not fishing)
Our first regular Double XP weekend: it comes about every two months.
```

## Template for a New Event

Get the start and end as Discord timestamps: `tools\php\php.exe deploy\marketing\fill.php --timestamp "2027-03-05 06:00"`
(US Eastern) prints `<t:...:F>`. Then:

```
# {Event Name}
<t:{start}:F> to <t:{end}:F>
- {what it does, from EVENT-CALENDAR.md's table}
```
