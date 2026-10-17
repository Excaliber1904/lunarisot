# Cloud T2 findings: our Lua datapack (the stability classes)

Base `1ce50bcf`. Format of `deploy/SOL-STABILITY-PROMPT.md` section 6; IDs `T2-01`, `T2-02`, ...

## Findings

(none proven yet)

## Candidates

(the survey is under way)

## Rejected

- Event names registered twice (CreatureEvent, GlobalEvent, EventCallback, TalkAction) over `server/data` and
  `server/data-otservbr-global`: none (`rg --no-ignore -o` of each constructor's name, `uniq -d`; the only repeat is
  `UniqueCallbackName` in `eventcallbacks/README.md`, not a script).
- SQL built with `'%s'` in our files (`economy.lua`, `anti_bot.lua`, `hireling.lua`): each value is a date string the
  code makes, a fixed outcome word, or a list of numbers; no player text reaches them.

## Improvements

(none yet)
