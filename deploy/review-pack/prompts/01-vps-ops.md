# Area 01: Hosting, deployment and operations

**Why now:** the server goes onto its host the week of 18 Oct 2026, and these scripts install and run everything
there. A mistake here exposes every other part.

## What is in this zip

The Linux scripts (`deploy/linux/`: `install.sh`, `backup.sh`, `restore.sh`, `healthcheck.sh` and the `tibiaot`
admin command), how the bundle is built on Windows (`deploy/build-bundle.ps1`), the config we apply on top of Canary's
defaults (`deploy/config-settings.lua` over `server/config.lua.dist`), the website's nginx and Apache samples, the
local start, stop and soak scripts (`scripts/`), the backup and restore tests, our deployment guide (`DEPLOY.md`),
the launch-day plan, the overnight ops report, and excerpts of phases 6-8 of the launch plan.

Setup in short: one Ubuntu 24.04 server runs Canary (game ports), the Go login server (HTTPS login for the clients),
nginx with PHP-FPM (the MyAAC website) and MariaDB. Cloudflare proxies the website (SSL "Full (strict)"); the game
ports are reached directly and rely on OVH's game DDoS protection. Payments arrive as Stripe and PayPal webhooks on
the website.

## Reading order

1. `deploy/linux/install.sh`
2. `deploy/linux/backup.sh`, `deploy/linux/restore.sh`, `deploy/linux/healthcheck.sh`, `deploy/linux/tibiaot`
3. `deploy/DEPLOY.md`
4. `deploy/config-settings.lua`, then the matching settings in `server/config.lua.dist`
5. `deploy/build-bundle.ps1`, `deploy/apply-config.ps1`
6. `deploy/OVERNIGHT-REPORT-2026-10-04.md`, `deploy/LAUNCH-DAY.md`, `tracker/LAUNCH-PLAN-phases-6-8.md`
7. everything else

## Part A: hunt for

- Shell safety in scripts that run as root: unquoted variables, word splitting, unsafe temp files, `curl | bash`
  patterns, missing `set -euo pipefail` where a failed step silently continues.
- Secrets: file permissions on `/etc/tibiaot/*` and anything holding passwords or keys, secrets that end up in
  logs, process lists, backups or the website's web root.
- The database: users and their privileges, remote access, what the website user can read and write.
- nginx: PHP execution in upload or cache folders, dotfiles and `.json` files served by mistake, missing headers,
  the real visitor IP behind Cloudflare (`set_real_ip_from`) and whether the origin accepts traffic that bypasses
  Cloudflare.
- The firewall and services: which ports are open, systemd units (non-root, restart policy, limits), SSH hardening.
- Backups and restore: is everything needed backed up (database, player data, website uploads, keys)? Is the
  off-site copy encrypted? Does restore really bring the server back? What happens on a full disk?
- The health check: things it would miss, and false alarms on launch night.
- Risky values in `config-settings.lua` (protection levels, rate limits, save intervals, max players).

## Part B: improvements we would like your view on

- Performance tuning for launch night (500-1,500 players at 00:00): MariaDB settings for 32 GB, Canary config
  (threads, save interval), PHP-FPM pool size, nginx caching for public pages, opcache.
- A realistic load test with what we have (`scripts/soak-test.ps1`, the local test bot): what to measure and the
  pass marks.
- Monitoring and alerts we should have on launch day, and a launch-night runbook for when things go wrong.
- Zero-downtime website updates; a cheap staging setup; a game-server crash recovery that keeps players' progress.

## Out of scope here

The website code, payments, the game scripts, the client and the engine have their own zips.
