#!/usr/bin/env bash
# Restores a TibiaOT database backup (made by backup.sh). Run as root on the VPS:
#
#   sudo /opt/tibiaot/setup/restore.sh --dry-run latest         only checks the file (gzip test, "Dump completed")
#   sudo /opt/tibiaot/setup/restore.sh --drill latest           the restore drill: into the scratch database
#                                                               tibiaot_restore_drill, compared and dropped again; the
#                                                               game keeps running, the live database is only read
#   sudo /opt/tibiaot/setup/restore.sh --yes <file>             the real restore (below)
#
# <file>: a dump in /opt/tibiaot/backups (canary-*.sql.gz or pre-restore-*.sql.gz), "latest" (the newest canary-*),
# or an off-site copy (*.sql.gz.enc, decrypted with /etc/tibiaot/offsite.key; keep that key off the server too).
#
# The real restore refuses without --yes. It checks the file, stops cron (MyAAC's jobs, the Discord bridge, the health
# check), the game server (which saves every player first), the login server and the website's PHP, writes a safety
# dump of the database as they left it (backups/pre-restore-<time>.sql.gz; if that fails, everything is started again
# and nothing was changed), replaces the database with the dump, checks it and starts everything again. If a later step
# fails it leaves the services stopped and says how to go back (the safety dump).
# deploy/DEPLOY.md, "Restore" and "Restore drill". Test overrides (deploy/tests/backup-restore-check.ps1):
# TIBIAOT_BACKUP_DIR, TIBIAOT_ROOT, TIBIAOT_DB_NAME, TIBIAOT_MYSQL_DEFAULTS, TIBIAOT_OFFSITE_KEY, TIBIAOT_DRILL_DB,
# TIBIAOT_SKIP_ROOT_CHECK.
set -euo pipefail

ROOT="${TIBIAOT_ROOT:-}"
DIR="${TIBIAOT_BACKUP_DIR:-$ROOT/opt/tibiaot/backups}"
KEY="${TIBIAOT_OFFSITE_KEY:-$ROOT/etc/tibiaot/offsite.key}"
DRILL_DB="${TIBIAOT_DRILL_DB:-tibiaot_restore_drill}"
DB="${TIBIAOT_DB_NAME:-}"
if [[ -z "$DB" && -r "$ROOT/etc/tibiaot/credentials.env" ]]; then
	DB="$(sed -n 's/^DB_NAME=//p' "$ROOT/etc/tibiaot/credentials.env" | head -n 1)"
fi
DB="${DB:-canary}"
MYSQL_OPTS=()
[[ -n "${TIBIAOT_MYSQL_DEFAULTS:-}" ]] && MYSQL_OPTS=(--defaults-extra-file="$TIBIAOT_MYSQL_DEFAULTS")
# The tables whose content is compared by checksum in the drill (the rest by row count)
KEY_TABLES="accounts players player_items player_depotitems player_storage houses guilds lunaris_payments lunaris_coin_ledger myaac_news"

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
usage() { sed -n '2,13p' "$0"; exit 2; }
sql() { mariadb "${MYSQL_OPTS[@]}" -N -B "$@"; }

MODE="" FILE=""
while [[ $# -gt 0 ]]; do
	case "$1" in
		--dry-run) MODE=check ;;
		--drill) MODE=drill ;;
		--yes) MODE=restore ;;
		-h | --help) usage ;;
		-*) die "unknown option $1 (see --help)" ;;
		*) FILE="$1" ;;
	esac
	shift
done
[[ -n "$MODE" && -n "$FILE" ]] || { echo "Give --dry-run, --drill or --yes and a dump file (or: latest)." >&2; usage; }
if [[ "$MODE" != check && -z "${TIBIAOT_SKIP_ROOT_CHECK:-}" ]]; then
	[[ $EUID -eq 0 ]] || die "run as root: sudo $0 ..."
fi
[[ "$DRILL_DB" =~ ^[A-Za-z0-9_]+$ && "$DB" =~ ^[A-Za-z0-9_]+$ ]] || die "odd database name"
[[ "$DRILL_DB" != "$DB" ]] || die "the drill database must not be the live one ($DB)"

if [[ "$FILE" == latest ]]; then
	FILE="$(find "$DIR" -maxdepth 1 -type f -name 'canary-*.sql.gz' | sort | tail -n 1)"
	[[ -n "$FILE" ]] || die "no canary-*.sql.gz in $DIR"
fi
[[ -f "$FILE" ]] || die "no such file: $FILE"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# An off-site copy is decrypted first (the same key backup.sh encrypts with)
if [[ "$FILE" == *.enc ]]; then
	[[ -s "$KEY" ]] || die "an encrypted copy needs the key in $KEY"
	openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -pass stdin -in "$FILE" -out "$TMP/dump.sql.gz" < "$KEY" 2>/dev/null \
		|| die "could not decrypt $FILE (wrong key?)"
	DUMP="$TMP/dump.sql.gz"
else
	DUMP="$FILE"
fi

# --- check the file: a whole gzip, a dump that finished, how many tables it makes
gzip -t "$DUMP" 2>/dev/null || die "$FILE is not a valid gzip file (damaged or cut short)"
LAST="$(gzip -dc "$DUMP" | tail -n 1)"
[[ "$LAST" == "-- Dump completed"* ]] || die "$FILE has no 'Dump completed' line at its end: the dump was cut short"
TABLES="$(gzip -dc "$DUMP" | grep -c '^CREATE TABLE ' || true)"
((TABLES > 0)) || die "$FILE creates no table"
echo "File:    $FILE ($(du -h "$FILE" | cut -f1))"
echo "Dump:    ${LAST#-- }, $TABLES tables"
if [[ "$MODE" == check ]]; then
	echo "Check:   OK (nothing was changed)"
	exit 0
fi

# Table names and row counts of a database: "<table> <rows>" per line (base tables only)
counts() {
	local t
	for t in $(sql -e "SELECT table_name FROM information_schema.tables WHERE table_schema = '$1' AND table_type = 'BASE TABLE' ORDER BY table_name"); do
		printf '%s %s\n' "$t" "$(sql -e "SELECT COUNT(*) FROM \`$1\`.\`$t\`")"
	done
}
checksum() { # <db> <table>: CHECKSUM TABLE's number, or "-" when the table is missing
	sql -e "CHECKSUM TABLE \`$1\`.\`$2\`" 2>/dev/null | awk '{print ($2 == "NULL" || $2 == "") ? "-" : $2}'
}
# A dump as plain SQL without its comment lines (the host, the database's name and the date)
plain() { grep -v '^-- ' ; }

# --- the drill: into a scratch database, then compared and dropped
if [[ "$MODE" == drill ]]; then
	echo "Drill:   restoring into the scratch database $DRILL_DB (the live database $DB is only read)"
	trap 'sql -e "DROP DATABASE IF EXISTS \`$DRILL_DB\`" || true; rm -rf "$TMP"' EXIT
	sql -e "DROP DATABASE IF EXISTS \`$DRILL_DB\`; CREATE DATABASE \`$DRILL_DB\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
	SECONDS=0
	gzip -dc "$DUMP" | mariadb "${MYSQL_OPTS[@]}" "$DRILL_DB" || die "the restore into $DRILL_DB failed"
	echo "Restore: $SECONDS s"
	# 1. exact: dumped again with the same options, the scratch database gives the same SQL as the file
	gzip -dc "$DUMP" | plain > "$TMP/a.sql"
	mariadb-dump "${MYSQL_OPTS[@]}" --single-transaction --quick --routines --triggers --default-character-set=utf8mb4 "$DRILL_DB" | plain > "$TMP/b.sql"
	if cmp -s "$TMP/a.sql" "$TMP/b.sql"; then
		echo "REDUMP identical ($(wc -l < "$TMP/a.sql") lines of SQL)"
		redump=0
	else
		echo "REDUMP different: $(diff "$TMP/a.sql" "$TMP/b.sql" | grep -c '^[<>]') lines differ"
		diff "$TMP/a.sql" "$TMP/b.sql" | head -n 20 | cut -c1-200
		redump=1
	fi
	# 2. every table's rows, and the key tables' checksums, beside the live database's now
	counts "$DRILL_DB" | LC_ALL=C sort > "$TMP/drill.counts"
	counts "$DB" | LC_ALL=C sort > "$TMP/live.counts"
	n=$(wc -l < "$TMP/drill.counts")
	echo "TABLES $n restored, $TABLES in the dump"
	LC_ALL=C join -a 1 -a 2 -e - -o 0,1.2,2.2 "$TMP/drill.counts" "$TMP/live.counts" | while read -r t d l; do
		echo "COUNT $t $d $l"
	done
	for t in $KEY_TABLES; do
		echo "CHECKSUM $t $(checksum "$DRILL_DB" "$t") $(checksum "$DB" "$t")"
	done
	((n == TABLES)) || { echo "Drill:   FAILED ($n tables restored, $TABLES in the dump)"; exit 1; }
	((redump == 0)) || { echo "Drill:   FAILED (the restored database does not give back the same SQL)"; exit 1; }
	echo "Drill:   OK (the scratch database $DRILL_DB is dropped again)"
	exit 0
fi

# --- the real restore
systemctl_do() { systemctl "$@" || echo "WARNING: systemctl $* failed" >&2; }
PHP_FPM="$(systemctl list-units --type=service --all --no-legend 'php*-fpm.service' 2>/dev/null | awk '{print $1}' | head -n 1 || true)"
STAMP="$(date +%Y-%m-%d-%H%M%S)"
SAFETY="$DIR/pre-restore-$STAMP.sql.gz"
start_all() {
	[[ -n "$PHP_FPM" ]] && systemctl_do start "$PHP_FPM"
	systemctl_do start tibiaot-login
	systemctl_do start tibiaot-canary
	systemctl_do start cron
}
echo "Restore: $FILE into the live database $DB"
# Stopped first: Canary saves every online player when it stops, and the safety dump must have that last save
echo "Step 1:  stopping cron, the game server (it saves every player first), the login server and the website's PHP"
systemctl_do stop cron
systemctl_do stop tibiaot-canary
systemctl_do stop tibiaot-login
[[ -n "$PHP_FPM" ]] && systemctl_do stop "$PHP_FPM"
echo "Step 2:  a safety dump of the database as the game left it: $SAFETY"
if ! (umask 077; mariadb-dump "${MYSQL_OPTS[@]}" --single-transaction --quick --routines --triggers --default-character-set=utf8mb4 "$DB" | gzip > "$SAFETY") \
	|| ! gzip -dc "$SAFETY" | tail -n 1 | grep -q '^-- Dump completed'; then
	rm -f "$SAFETY" # never left where it could be taken for a good one
	start_all
	die "the safety dump failed or is incomplete: nothing was changed, everything was started again"
fi
back() {
	echo "The services stay stopped. To go back to the database as it was before this restore:" >&2
	echo "  sudo $0 --yes $SAFETY" >&2
	echo "then: sudo systemctl start ${PHP_FPM:-php-fpm} tibiaot-login tibiaot-canary cron" >&2
}
echo "Step 3:  replacing the database"
if ! sql -e "DROP DATABASE IF EXISTS \`$DB\`; CREATE DATABASE \`$DB\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"; then
	back
	die "could not recreate the database $DB"
fi
if ! gzip -dc "$DUMP" | mariadb "${MYSQL_OPTS[@]}" "$DB"; then
	back
	die "the restore failed part way"
fi
n="$(sql -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = '$DB' AND table_type = 'BASE TABLE'")"
if [[ "$n" != "$TABLES" ]]; then
	back
	die "$n tables after the restore, the dump has $TABLES"
fi
# The game's login sessions and the Lunaris Client's remembered devices come back as they were at the backup: devices
# and sessions ended since (Log Out Everywhere, a password change, a copied token) would work again, and a device used
# since holds a newer token than the backup has, which the login server takes for a copy (Astra review 04). Both start
# empty instead: every remembered device logs in with its password once.
echo "Step 4:  $n tables restored; ending the game login sessions and remembered devices of the backup"
devices=""
if [[ "$(sql -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = '$DB' AND table_name = 'lunaris_login_tokens'")" != 0 ]]; then
	devices=" DELETE FROM \`$DB\`.\`lunaris_login_tokens\`;"
fi
if ! sql -e "DELETE FROM \`$DB\`.\`account_sessions\`;$devices"; then
	back
	die "could not end the restored game login sessions and remembered devices"
fi
echo "Step 5:  starting everything again"
start_all
echo "Done. The safety dump of the database before the restore: $SAFETY"
