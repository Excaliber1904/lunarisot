# Area 06: Engine changes (C++ on Canary v3.6.1)

**Why now:** these diffs run inside the game server process. A crash takes everyone offline, and a duplication bug
ruins the economy for good (no wipes after launch).

## What is in this zip

All of our C++ diffs on Canary v3.6.1 (`deploy/canary/fixes/*.diff`, applied in name order by `build-canary.ps1`):
`00-upstream-*` (fixes we took from newer Canary), `a*`-`d*` (the Wheel of Destiny), `e*` (the Exaltation Forge:
packets, sessions, checks, conversions, hardening) and `f*` (login: kick after auth, livestream sessions, log hygiene,
game key). `wide-context/engine-all-fixes.diff` shows the same changes with more surrounding code (the release's files
compared with the files after every diff). Also our audit and plan for the Forge and Wheel, and the change log's
engine section (`tracker/PATCHES-engine.md`), with one row per diff explaining why.

Canary v3.6.1's full source is public (github.com/opentibiabr/canary, tag v3.6.1). Ask for any file you need.

## Reading order

1. `tracker/PATCHES-engine.md`
2. `deploy/FORGE-ENGINE-AUDIT.md`
3. `deploy/canary/fixes/e*.diff` together with `wide-context/engine-all-fixes.diff`
4. `deploy/canary/fixes/f*.diff`, then `a*`, `b*`, `c*`, `d*`, `00-upstream-*`
5. `deploy/WHEEL-ENGINE-PLAN.md`, the build scripts

## Part A: hunt for

- Values from client packets used without checks: indexes, counts, item IDs, tiers, amounts (overflow, underflow,
  out of bounds), above all in `e03`, `e05`, `e14` and `e15`.
- Duplication: forge fusion, transfer and conversion paths where a failure or disconnect leaves both the inputs and
  the result, or takes the price without delivering; gems and wheel points that can be gained twice.
- Save and load consistency (`a02`, `a08`): a crash or kick between two steps, partial saves.
- Memory safety: null pointers, use-after-free with `shared_ptr` and `weak_ptr` (`e06`'s weak cache), iterator
  invalidation, buffer copies (`e13`).
- Threads: the dispatcher thread vs async database tasks, and data shared between them.
- Login (`f01`-`f04`): kicked or half-authenticated sessions that still act, livestream sessions mixing up players.
- Our fixes conflicting with each other, or with Lua scripts that expect the old behaviour.

## Part B: improvements we would like your view on

- Small engine-side guardrails worth adding (for example a per-player packet rate limit, or extra logging around
  item creation and deletion to catch duplication early).
- Upstream Canary fixes after v3.6.1 we should take (name the PR or commit if you know it).
- Hot-path performance problems visible in the code shown.

## Out of scope here

Lua game scripts (zip 07), the login server (zip 04).
