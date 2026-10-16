# Sol T3 steward kickoff

Use the existing T3 steward chat. Model: Opus 5.5, **max** while reviewing/importing T3-01 and T3-03 (destructive restore and disaster-recovery data loss); **high** for T3-02 and records. No new chat is required just to receive this handoff.

Paste into that chat:

```text
Sol T3 is done in C:\Users\svega\TibiaOT-sol-t3, branch sol/t3-20261015, base d41e201fb5881c732c7b39d08f52b49eb35271af. Read deploy/reviews/sol/t3/SUMMARY.md, FINDINGS.md and LOG.md, then follow deploy/SOL-STEWARD-CHAT-PROMPT.md against current main. The three separate fix commits are 15489ded (T3-01), 2144b170 (T3-02) and 63343751 (T3-03). Treat all findings as claims to verify, including the Critical severity assigned to permanent website-upload loss under QUALITY-STANDARDS.md.

Recheck current ownership before touching install.sh, backup.sh, restore.sh or DEPLOY.md. Keep the Sol records word for word as the steward protocol requires. Run each new path-parameterized offline test against current main before applying the fix; it must fail for its named reason, then pass after. Their headers name the runner: coordinate with the quality gate chat to register them in tools-suite.ps1; Sol was forbidden to edit that held runner. Independent adversarial review is required for T3-01/T3-03 before main, in addition to Sol's own passes. Preserve one finding per house commit and the Sol-Finding provenance.

Sol ran no server, DB, bot, port, network or paid tool. Git Bash and git index writes needed narrowly scoped Windows sandbox exceptions; the test work remained in the isolated folder. Do not treat synthetic harnesses as systemd, real rclone/R2 or database crash validation. The existing backup/restore regression passed 53/53; website 37/37, hardening 48/48, release 10/10; 55 tracked settings matched replay output. Shellcheck is clean for changed shell files. Read SUMMARY.md for the exact Ubuntu/scratch recovery tests still needed and five unproven leads. Prioritize PHP-FPM unit discovery and overlapping backup runs if continuing the audit; they are not fixed or proven by these commits.

The planned VPS deploy chat must wait for your verdicts and integration before using these operations files. Do not deploy or change live state merely to accept this handoff. Give the owner your verdicts, records and the appropriate next kickoff under D103.
```

Scheduling and shared resources:

- T3-01 and T3-03: one steward sequence; they share backup/restore regression and DEPLOY.md. No parallel edits to those files.
- T3-02: same sequence is simplest because install.sh is expected to acquire other owners. Its scratch website tests use no server or DB.
- Independent reviewers may read the diffs beside other tracks; edits and commits remain coordinated by the steward.
- Actual systemd/metadata/recovery validation uses a disposable Ubuntu instance and synthetic data. Any real VPS/database operation remains under the existing deploy protocol and owner's authorization.
- The already-planned VPS deploy chat: Opus 5.5 / high, after steward acceptance, kickoff `deploy/VPS-DEPLOY-CHAT-PROMPT.md`; its own scope and permissions apply.
