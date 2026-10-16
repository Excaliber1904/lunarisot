# Prompt for the payments reconciliation chat (Astra 02 B-01)

Written 2026-10-05 by the Astra 02 verify chat (the outside review of the payments; verdicts in
`deploy/reviews/astra/02-payments-verdicts.md`). The owner chose it as D79 (4): "A chat before 30 Oct", so the report
runs before live payments start. Everything the chat needs is below the line. About 3-4 hours: one PHP class, a CLI
entry and a daily timer, a card in Admin > Payments, the mock's list endpoints, tests.

*(Added 2026-10-16 by the records housekeeping chat, the prompt checklist of `deploy/QUALITY-STANDARDS.md` section 6;
the lines above and the task below are as the Astra 02 verify chat wrote them.)*

- **Model and effort:** Opus 5.5, **extra** effort, as the kickoff below says: the work is planned here, so it is
  plan-driven, not research, and the report only reads money, it never changes a balance.
- **Order:** before Fri 30 Oct (live payments, D79 (4)); it waits for no other chat's commit.
  - **Side by side** with any chat that does not hold its files. Its own: `website/plugins/lunaris-payments/` (a new
    `Reconcile.php`, a CLI entry, the admin page), `deploy/tests/payments-mock/router.php`, its tests.
  - **Shared:** `deploy/linux/install.sh` (the daily timer) and `deploy/DEPLOY.md`. On 2026-10-16 the Sol steward
    chat for T3 holds them (uncommitted fixes to the backups, the restore and the website step), and the VPS deploy
    chat uses them from Sun 18 Oct: agree by message who commits first, and build on that commit. The timer reaches the
    VPS only when `install.sh` runs again there: tell the VPS deploy chat the commit.
  - **Uses:** the local website, MariaDB (a scratch database for the tests) and the payment mock; no game server, bot
    or client.
- **Owner:** a few minutes at the start (the to-dos); then only the choices the plan leaves open (AskUserQuestion);
  PayPal's "Transaction search" permission if it is off (the owner's, in PayPal's developer dashboard); at the end, the
  first run's result on the sandbox.
- **Estimated work:** about 3-4 h (the estimate above, 2026-10-05; not split by part).

**To start the chat, paste this** (Opus 5.5, extra effort: the work is planned here, so this is plan-driven, not
research). It asks only what the plan leaves open:

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/RECONCILIATION-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, git status, the reading list), then build the reconciliation report in its order, following its rules. Money stays read-only: the report never changes a balance. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). Live payments start Fri 30 Oct 2026 (Stripe with
Managed Payments, D64, and PayPal; crypto stays off). The VPS deploy is the week of 18 Oct. Ask me with
AskUserQuestion only where this plan leaves a choice open: recommended option first, plain words. If I said I'm away
and delegated, take the recommended option and record it as "decided for the owner, to confirm".

## Why this chat

The outside review (ChatGPT 6 Astra, zip 02) proposed a daily reconciliation report (B-01): compare what the payment
providers took and gave back with what our site recorded and credited, so a payment with nothing delivered, a refund
that kept its Lunari, a Founder pack marked delivered without its Lunari, or a webhook that never arrived shows up
before a player has to write to support. The verify chat fixed the 11 problems the review found (commits in the
verdicts file) and left this report for a chat of its own.

## At the start

1. Remind me briefly of my open to-dos (`deploy/LAUNCH-PLAN.md`, "Owner to-do").
2. `ListAgents`: other chats may be working on the same tree, the local website and the one local Canary. This chat
   needs only the website and MariaDB (and the payment mock); message a busy chat before you restart anything they use.
   Stage only your own files and hunks (project memory: the blob way for `PATCHES.md` and `LAUNCH-PLAN.md`).
3. Read: `website/plugins/lunaris-payments/lib/Payments.php` (the tables at the top, `processEvent`, `apply`,
   `record`), `lib/providers/Stripe.php`, `PayPal.php`, `admin-pages/payments.php`, `deploy/tests/p5_payments_logic.php`
   (how it tests on a scratch database), `deploy/tests/payments-mock/router.php`, `deploy/linux/install.sh` (the
   systemd units and timers it already makes: backups, the health check), `deploy/DEPLOY.md` ("Payments",
   "Monitoring"), `deploy/reviews/astra/02-payments-verdicts.md`.

*(Added 2026-10-16 by the records housekeeping chat, the prompt checklist; items 1-3 above are as written:)*

4. **The tools of today:** read the to-dos with `tools\php\php.exe tools\improvement\records-view.php --owner-todo`
   (one line each); title your session "LunarisOT payments reconciliation" and add your row to `deploy/TEAM-BOARD.md`
   (owns and uses: the header's "Order"); message the chats that hold `install.sh` (CLAUDE.md section 2's format). The
   "blob way" of item 2 is now `tools\php\php.exe tools\git-stage-rows.php <edits.json>` (CLAUDE.md section 2).
5. **Also read:** `CLAUDE.md` (the rules for every chat; sections 3-5 for money); the index of `deploy/LESSONS.md` and
   L01-L05; memory `payments-providers` and `tibiaot-project-basics`.
6. **This prompt is a snapshot of 2026-10-05:** check every file, function and table it names against today's code
   before you rely on it. Checked 2026-10-16: the files of item 3 exist; `Payments.php` has `config()`, `processEvent`,
   `apply`, `record` and `recordProblem`; the plugin's own `Http` class is `lib/Http.php`; `Reconcile.php` and a
   `bin/` folder do not exist yet.

## What to build

### 1. `Reconcile` (PHP, in the payments plugin): read-only checks

`website/plugins/lunaris-payments/lib/Reconcile.php`, one public method that returns a list of findings (kind, payment
id, order, account, amounts, a plain sentence) for a period (default: the last 3 days, so a missed day is caught):

- **Internal (no provider call):**
  - a payment `paid` or `part_refunded` with `coins_credited` 0 that is not a Founder pack (money taken, nothing
    credited);
  - a Founder pack delivered (`lunaris_founders.delivered_at` > 0) whose payment has `coins_credited` 0;
  - `refund_coins` + `dispute_coins` greater than `coins_credited`; `refunded_cents` greater than `amount_cents`;
  - a payment `locked` = 1 whose account has no payment lock in `account_bans` (or the other way round: a payment
    lock with no payment holding it);
  - the ledger (`lunaris_coin_ledger`) against the payments: every credited payment has its `purchase` row, every
    refund and chargeback its row;
  - problem rows from the webhooks: `retry` and `error` (since the verify chat's fix they have rows of their own,
    `Payments::recordProblem`), `unknown_order`, `amount_mismatch`, and payments in `review` older than a day.
- **Against the providers (their APIs, read-only):**
  - Stripe: the charges, refunds and disputes of the period (`/v1/charges`, `/v1/refunds`, `/v1/disputes` with
    `created[gte]`, paginated): each succeeded charge has a credited payment (by `payment_intent` =
    `provider_payment_id`), each refund's total matches `refunded_cents`, each dispute matches `chargeback` (or its
    outcome). With Managed Payments Stripe is the merchant of record: check in Stripe's API reference which objects
    our account sees (the charge belongs to our account; the tax is Stripe's) before relying on a field.
  - PayPal: the Transaction Search API (`/v1/reporting/transactions`) for the captures and refunds of the period. It
    needs the "Transaction search" permission on the REST app: if it is off, say so in the report and add one line to
    the Owner to-do (turning it on is the owner's, in PayPal's developer dashboard).
  - Money totals per day: gross taken, refunded, disputed, as the providers and as we see them; fees and taxes
    shown apart (they are not ours to credit).
- Never changes anything: no balance, no status, no lock. It only reports.

### 2. Where it shows

- **Admin > Payments**: a "Reconciliation" card at the top of the list view: the last run's time, the number of
  findings by kind, each finding as a row with a link to its payment; a "Run now" button (super admins, CSRF, at most
  once a minute).
- **A daily run on the VPS**: a CLI entry (`website/plugins/lunaris-payments/bin/reconcile.php` or the plugin's
  existing CLI pattern if there is one) and a systemd timer made by `install.sh` like the backup timer (once a day,
  after the server save; its log in the payments log). When there are findings, the health check's Discord webhook
  (`/etc/tibiaot/monitor.conf`, DEPLOY.md "Monitoring") gets one short line ("Payments: 2 things to check in Admin >
  Payments"), never personal data or amounts per player.
- The run's result is kept in one small table or the database config (the last run's time and findings), so the card
  shows it without calling the providers on every page view.

### 3. Tests

- `deploy/tests/p5_payments_logic.php` (or a new `p5_reconcile.php` on the same scratch-database pattern): each
  internal check with a row made to fail it, and a clean set that gives no finding.
- The mock (`deploy/tests/payments-mock/router.php`): list endpoints for Stripe's charges, refunds and disputes and
  PayPal's transaction search, so the provider checks run against the mock (a charge we never credited, a refund we
  never saw, a dispute we missed).
- The admin card on the local site (`scripts/page-check.ps1` at 1280 and 375 px if it is a page change).

## Rules

- Read-only towards money (the report never edits balances or statuses).
- Keys only from the payments config (`Payments::config()`); the live keys exist only on the VPS. Never print or log a
  key; the report shows no card data or e-mail addresses beyond what Admin > Payments already shows.
- No new downloads or libraries: the plugin's own `Http` class.
- House rules: `deploy/PATCHES.md` rows, one commit per part with its test, tracker rows for anything left over,
  player-facing words none (this is admin tooling: plain labelled English in the panel).
- When done: the tracker's row "Astra 02 B-01" to done, a session-log row, and tell me what the first run on the
  sandbox showed.

## At the end

*(Added 2026-10-16 by the records housekeeping chat, the prompt checklist; "When done" above stays the task's list.)*

- Before each commit: `scripts\quality-gate.ps1` on the staged files (`-Suggest` names the server-tier tests they
  need); an adversarial review of the diff when it changes `Payments.php`, a provider class or anything that writes to
  the payment tables (CLAUDE.md section 5, the Critical class).
- The records: numbers taken right before staging, `tools\php\php.exe tools\records-check.php` before and after; a
  lesson for anything that slipped (CLAUDE.md section 6); the four findings below marked where they stand, and their
  chats told.
- The board row to "Finished"; the VPS deploy chat told the commit that adds the timer.
- The next chats (CLAUDE.md section 2, D103): each with its model, effort, a prompt file and a paste-ready kickoff, or
  "none needed" with the reason.

## Added 2026-10-16 by the improvement loop chat (the owner's D116)

The owner gave this chat these tracker findings, which had no living owner (`deploy/IMPROVEMENT-LOOP-2026-10.md` part
B.3; the subagent's reasons in `deploy/IMPROVEMENT-LOOP-2026-10-UNOWNED.md`). Check each against today's code first (it
may be fixed or moved since it was written), then fix it with a test that fails on the old code, or record why not;
mark it where it stands (`CLAUDE.md` section 2):

- `Findings (Phase 5 chat 1)` (6): PayPal webhooks: certificate chain not checked; fetch the capture before crediting.
- `Findings (Phase 5 chat 1)` (9): one ban row per account: `/ban` overwrites a chargeback lock.
- `Findings (Astra 03 verify chat, round 2, 2026-10-05)` (2): `p5_trust_pages.php` matches `Payments.php`'s old code shape.
- `Findings (website wording review chat)` (18): Admin > Payments' note "Founder pack cancelled".
