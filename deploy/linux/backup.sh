#!/usr/bin/env bash
# Daily TibiaOT backup (cron 06:20, right after the 06:00 server save; install.sh writes /etc/cron.d/tibiaot):
#   /opt/tibiaot/backups/canary-YYYY-MM-DD-HHMM.sql.gz    the database (checked: gzip test and the dump's last line)
#   /opt/tibiaot/backups/secrets-YYYY-MM-DD-HHMM.tar.gz   the VPS-only settings and secrets (config.lua, credentials,
#                                                         payment and Discord settings, the login server's .env, key.pem)
# Both chmod 600, kept 14 days. A backup on the same disk won't survive losing the VPS: with an off-site destination in
# /etc/tibiaot/offsite.conf (made once by install.sh, empty = off) both are also encrypted with /etc/tibiaot/offsite.key
# and copied there with rclone (deploy/DEPLOY.md, "Backups"). The result goes to backups/last-backup.status, which the
# health check reads. Restore: deploy/linux/restore.sh (installed as /opt/tibiaot/setup/restore.sh).
#
# For tests on another machine (deploy/tests/backup-restore-check.ps1) every path can be moved with environment
# variables: TIBIAOT_BACKUP_DIR, TIBIAOT_ROOT (where etc/ opt/ var/ are), TIBIAOT_DB_NAME, TIBIAOT_MYSQL_DEFAULTS (a
# MariaDB option file for the client tools), TIBIAOT_OFFSITE_CONF, TIBIAOT_OFFSITE_KEY, TIBIAOT_BACKUP_STAMP.
set -euo pipefail

ROOT="${TIBIAOT_ROOT:-}"
DIR="${TIBIAOT_BACKUP_DIR:-$ROOT/opt/tibiaot/backups}"
KEEP_DAYS=14
CONF="${TIBIAOT_OFFSITE_CONF:-$ROOT/etc/tibiaot/offsite.conf}"
KEY="${TIBIAOT_OFFSITE_KEY:-$ROOT/etc/tibiaot/offsite.key}"
DB="${TIBIAOT_DB_NAME:-}"
if [[ -z "$DB" && -r "$ROOT/etc/tibiaot/credentials.env" ]]; then
	DB="$(sed -n 's/^DB_NAME=//p' "$ROOT/etc/tibiaot/credentials.env" | head -n 1)"
fi
DB="${DB:-canary}"
MYSQL_OPTS=()
[[ -n "${TIBIAOT_MYSQL_DEFAULTS:-}" ]] && MYSQL_OPTS=(--defaults-extra-file="$TIBIAOT_MYSQL_DEFAULTS")
# The VPS-only files worth keeping (relative to $ROOT/; missing ones are skipped)
SECRET_FILES=(
	etc/tibiaot/credentials.env etc/tibiaot/admin-ips etc/tibiaot/offsite.conf etc/tibiaot/offsite.key etc/tibiaot/monitor.conf
	opt/tibiaot/server/config.lua opt/tibiaot/server/key.pem opt/tibiaot/login-server/.env
	opt/tibiaot/payments.local.php opt/tibiaot/discord.local.php var/www/tibiaot/config.local.php
)

umask 077
mkdir -p "$DIR"
STAMP="${TIBIAOT_BACKUP_STAMP:-$(date +%Y-%m-%d-%H%M)}"
FILE="$DIR/canary-$STAMP.sql.gz"
SECRETS="$DIR/secrets-$STAMP.tar.gz"
STATUS="$DIR/last-backup.status"
status() { # <result> <details>: one small file the health check reads
	printf 'time=%s\nresult=%s\ndatabase=%s\nsecrets=%s\noffsite=%s\n' "$(date +%s)" "$1" "${FILE##*/}" "${SECRETS##*/}" "$2" > "$STATUS.tmp"
	mv "$STATUS.tmp" "$STATUS"
}
fail() { status failed "$*"; echo "ERROR: $*" >&2; exit 1; }

# --- the database: one consistent snapshot (InnoDB), then checked before it replaces anything
mariadb-dump "${MYSQL_OPTS[@]}" --single-transaction --quick --routines --triggers --default-character-set=utf8mb4 "$DB" | gzip > "$FILE.tmp" \
	|| { rm -f "$FILE.tmp"; fail "mariadb-dump failed"; }
gzip -t "$FILE.tmp" || { rm -f "$FILE.tmp"; fail "the dump is not a valid gzip file"; }
gzip -dc "$FILE.tmp" | tail -n 1 | grep -q '^-- Dump completed' || { rm -f "$FILE.tmp"; fail "the dump has no 'Dump completed' line (cut short)"; }
mv "$FILE.tmp" "$FILE"
chmod 600 "$FILE"

# --- the secrets: a separate archive, so a database copy shared for debugging never carries them
present=()
for f in "${SECRET_FILES[@]}"; do [[ -f "$ROOT/$f" ]] && present+=("$f"); done
if ((${#present[@]})); then
	tar -czf "$SECRETS.tmp" -C "${ROOT:-/}" "${present[@]}" || { rm -f "$SECRETS.tmp"; fail "the secrets archive failed"; }
	mv "$SECRETS.tmp" "$SECRETS"
	chmod 600 "$SECRETS"
else
	SECRETS=""
fi

# --- keep 14 days on this disk (the pre-restore safety dumps of restore.sh too)
find "$DIR" -maxdepth 1 -type f \( -name 'canary-*.sql.gz' -o -name 'secrets-*.tar.gz' -o -name 'pre-restore-*.sql.gz' \) -mtime +"$KEEP_DAYS" -delete

# --- off-site (optional): encrypted copies with rclone
OFFSITE_REMOTE="" OFFSITE_KEEP_DAYS=30
# shellcheck source=/dev/null
[[ -r "$CONF" ]] && . "$CONF"
offsite="off"
if [[ -n "$OFFSITE_REMOTE" ]]; then
	if ! command -v rclone >/dev/null; then
		offsite="failed: rclone is not installed"
	elif [[ ! -s "$KEY" ]]; then
		offsite="failed: no key in $KEY"
	else
		offsite="ok"
		for f in "$FILE" ${SECRETS:+"$SECRETS"}; do
			if ! openssl enc -aes-256-cbc -pbkdf2 -iter 200000 -salt -pass stdin -in "$f" -out "$f.enc" < "$KEY"; then
				offsite="failed: encrypting ${f##*/}"
			elif ! rclone copyto --quiet "$f.enc" "$OFFSITE_REMOTE/${f##*/}.enc"; then
				offsite="failed: copying ${f##*/} to $OFFSITE_REMOTE"
			fi
			rm -f "$f.enc"
		done
		if [[ "$offsite" == ok && "$OFFSITE_KEEP_DAYS" =~ ^[1-9][0-9]*$ ]]; then
			rclone delete --quiet --min-age "${OFFSITE_KEEP_DAYS}d" --include '*.enc' "$OFFSITE_REMOTE" \
				|| offsite="ok (pruning old copies failed)"
		fi
	fi
fi
if [[ "$offsite" == failed* ]]; then
	status partial "$offsite"
	echo "$FILE"
	echo "WARNING: off-site copy $offsite" >&2
	exit 2
fi
status ok "$offsite"
echo "$FILE"
