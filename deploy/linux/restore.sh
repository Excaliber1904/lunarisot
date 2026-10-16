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
# check; the jobs already running end first, 3 minutes at most), the game server (which saves every player first), the
# login server and the website's PHP, writes a safety dump of the database as they left it
# (backups/pre-restore-<time>.sql.gz), replaces the database with the dump, checks it and starts everything again.
# Nothing is changed when a service does not stop, a cron job still runs, a stopped service runs again before the
# database is replaced, or the safety dump fails (then everything is started again, unless a restore before this one
# did not finish: backups/restore-unfinished). If a later step fails it leaves the services stopped and says how to go
# back (the safety dump). A service systemd refuses to start is named and the restore ends without "Done"; one that
# starts and then fails shows in sudo tibiaot status and health. One backup, restore or drill at a time
# (backups/.backup-restore.lock). A restore that did not finish leaves backups/restore-unfinished (below).
# deploy/DEPLOY.md, "Restore" and "Restore drill". Test overrides (deploy/tests/backup-restore-check.ps1,
# deploy/tests/sol-t3-ops-check.ps1): TIBIAOT_BACKUP_DIR, TIBIAOT_ROOT, TIBIAOT_DB_NAME, TIBIAOT_MYSQL_DEFAULTS,
# TIBIAOT_OFFSITE_KEY, TIBIAOT_DRILL_DB, TIBIAOT_SKIP_ROOT_CHECK, TIBIAOT_CRON_WAIT.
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

die() { HANDLED=1; printf 'ERROR: %s\n' "$*" >&2; exit 1; } # (HANDLED: the real restore's exit trap, below)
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
# LunarisOT (Sol T3-01's reviews): one backup, restore or drill at a time (backup.sh takes the same lock, Sol T3-03); a
# second restore would mix its DROP and import with the first one's. A restore is refused at once; the weekly drill (a
# cron job) waits. (flock is in every Ubuntu; the tests' Git bash has none.)
if [[ "$MODE" != check ]] && command -v flock > /dev/null; then
	(umask 077; mkdir -p "$DIR")
	exec 9>> "$DIR/.backup-restore.lock"
	if [[ "$MODE" == drill ]]; then
		# (it waits 30 minutes at most, and not for a restore: a restore stops cron and waits for cron's jobs, this
		# drill among them, so a drill that sees cron stopped gives the lock up)
		waited=0
		until flock -w 10 9; do
			waited=$((waited + 10))
			systemctl is-active --quiet cron 2> /dev/null || die "cron is stopped (a restore is running?): the drill did not run"
			((waited < 1800)) || die "a backup or restore has held the lock for 30 minutes: the drill did not run"
		done
	else
		flock -n 9 || die "a backup, restore or drill is running; wait for it to end (the lock: $DIR/.backup-restore.lock)"
	fi
fi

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
# LunarisOT (Sol T3-01, and its three adversarial reviews, 2026-10-16): nothing may write while the database is
# replaced. A service that does not stop, a cron job still running after 3 minutes, or a stopped service that runs
# again ends the restore before the database is touched. A service systemd refuses to start is named, the others still
# start, and the restore ends without "Done". A restore that began replacing the database and did not finish leaves
# backups/restore-unfinished (its safety dump): until a restore finishes, nothing here starts the game or the website on
# that half-restored database, and every message names that dump as the way back. Stopped by Ctrl-C or a dropped
# session before the database step, it starts again what it had stopped; during it, it says how to go back; while it
# starts the services, it starts them all.
UNFINISHED="$DIR/restore-unfinished"
STAMP="$(date +%Y-%m-%d-%H%M%S)"
SAFETY="$DIR/pre-restore-$STAMP.sql.gz"
PHASE=stop # stop: the database is untouched; replace: it is being replaced; start: it is whole again; finished
HANDLED=""     # set once a message has said what to do (die, stopped_hint, back)
SAFETY_DONE="" # set once the safety dump is whole
STOPPING=""    # a stop under way (a signal can end systemctl while systemd goes on stopping the service)
# the way back once the database step begins: the dump of the database before this restore, or before an earlier one
# this one finishes (set once, where the mark is in place)
WAY="" WAY_WHEN=""
STOPPED=()
START_FAILED=()
PHP_FPMS=() # the running PHP-FPM units (found below)
in_list() { local x="$1" y; shift; for y in "$@"; do [[ "$y" != "$x" ]] || return 0; done; return 1; }
unfinished_dump() { head -n 1 "$UNFINISHED" 2> /dev/null || true; }
unfinished_when() { date -r "$UNFINISHED" '+%Y-%m-%d %H:%M' 2> /dev/null || echo 'at an unknown time'; }
unfinished_note() {
	echo "A restore that did not finish left $UNFINISHED (written $(unfinished_when)): the database may be half" >&2
	echo "restored, and the game and the website must not start on it. The way back, to the database as it was before" >&2
	echo "that restore: sudo $0 --yes $(unfinished_dump)" >&2
	echo "(If the database has been made whole since, delete that file.)" >&2
}
stopped_hint() { # what to do about the services this restore stopped, when it ends before the database step
	HANDLED=1
	if [[ -s "$UNFINISHED" ]]; then unfinished_note; return 0; fi
	((${#STOPPED[@]} == 0)) || echo "Stopped so far; when it is safe: sudo systemctl start ${STOPPED[*]}" >&2
}
way_note() { # how WAY reads when an earlier restore did not finish
	[[ "$WAY" == "$SAFETY" ]] || echo "(That is the safety dump of a restore that did not finish before this one, written $WAY_WHEN; this one's own, $SAFETY, holds the half-restored database it left, to look at only.)"
}
back() { # the way back, when the restore ends after the database step began
	HANDLED=1
	echo "The services this restore stopped are not started again. To go back to the database as it was before:" >&2
	echo "  sudo $0 --yes $WAY" >&2
	way_note >&2
}
stop_one() {
	STOPPING="$1"
	if systemctl stop "$1"; then STOPPED+=("$1"); STOPPING=""; return 0; fi
	echo "ERROR: systemctl stop $1 failed; restore aborted before the database was touched (check the services before retrying)" >&2
	stopped_hint
	exit 1
}
start_one() { systemctl start "$1" || { echo "ERROR: systemctl start $1 failed (journalctl -u $1)" >&2; START_FAILED+=("$1"); }; }
start_all() { # every service this restore stopped is tried, in start order; fails when one did not start
	local u
	START_FAILED=()
	for u in "${PHP_FPMS[@]}" tibiaot-login tibiaot-canary cron; do
		if in_list "$u" "${STOPPED[@]}"; then start_one "$u"; fi
	done
	((${#START_FAILED[@]} == 0))
}
on_exit() { # Ctrl-C, a dropped session or an unexpected error: what no message has covered yet
	set +e                        # (a write to a closed terminal must not end this ...
	trap '' HUP INT TERM PIPE     # ... nor a second Ctrl-C; the systemctl it runs ignores them too)
	rm -rf "$TMP"
	[[ -z "$HANDLED" ]] || return 0
	case "$PHASE" in
		stop)
			[[ -n "$SAFETY_DONE" ]] || rm -f "$SAFETY"                 # never a cut-short safety dump left behind
			[[ "$(unfinished_dump)" != "$SAFETY" ]] || rm -f "$UNFINISHED" # this run's own, the database untouched
			if [[ -s "$UNFINISHED" ]]; then unfinished_note; return 0; fi
			if [[ -n "$STOPPING" ]] && ! in_list "$STOPPING" "${STOPPED[@]}"; then STOPPED+=("$STOPPING"); fi
			((${#STOPPED[@]} == 0)) && return 0
			echo "The restore ended before the database was touched; starting again what it had stopped: ${STOPPED[*]}" >&2
			echo "(a stop still under way can make this wait up to 3 minutes; Ctrl-C is ignored meanwhile)" >&2
			start_all
			;;
		replace)
			echo "The restore ended while the database was being replaced." >&2
			back
			;;
		start)
			echo "The restore ended while starting the services again (the database is restored): starting them all" >&2
			start_all
			echo "The way back to the database as it was before the restore: $WAY" >&2
			way_note >&2
			;;
	esac
	return 0
}
trap on_exit EXIT
# (a second signal at once, as a dropped session sends, must not cut on_exit short: the first one ignores the rest)
trap 'trap "" HUP INT TERM PIPE; exit 129' HUP
trap 'trap "" HUP INT TERM PIPE; exit 130' INT
trap 'trap "" HUP INT TERM PIPE; exit 143' TERM
if [[ -s "$UNFINISHED" ]]; then
	unfinished_note
	# this script never starts the game while the mark exists: a game server running now was started by hand (or by a
	# reboot), so the mark may be stale and its dump older than days of play. The operator decides.
	if systemctl is-active --quiet tibiaot-canary 2> /dev/null; then
		die "$UNFINISHED exists, but the game server is running: if the database is whole, delete that file; if it is not, stop the game server (sudo tibiaot stop); then run this again. Nothing was changed"
	fi
fi

# The website's PHP: the running PHP-FPM units, each by its name. --plain, since without it a failed unit's line starts
# with a status mark ("●", or "*" in a C locale, which `systemctl stop` would take for every unit); a stopped or failed
# one (an old version) writes nothing and is neither stopped nor started.
fpm_units() { systemctl list-units --type=service --all --no-legend --plain 'php*-fpm.service'; }
fpm_running() { # <fpm_units' lines>: the running ones' names
	local unit load active rest
	while read -r unit load active rest; do
		if [[ "$load" == loaded && "$active" =~ ^(active|activating|reloading|deactivating)$ && "$unit" =~ ^php[0-9.]+-fpm\.service$ ]]; then
			echo "$unit"
		fi
	done <<< "$1"
}
fpm_list="$(fpm_units)" || die "could not list the PHP-FPM units (systemctl list-units failed); nothing was changed"
mapfile -t PHP_FPMS < <(fpm_running "$fpm_list")
# Ubuntu's cron.service stops cron alone (KillMode=process): a job it already started (MyAAC's cron job and the Discord
# bridge write to the database; a backup) runs on in cron's control group. The restore waits for them.
CRON_PROCS="$ROOT/sys/fs/cgroup/system.slice/cron.service/cgroup.procs"
cron_jobs() { { tr '\n' ' ' < "$CRON_PROCS"; } 2> /dev/null || true; } # "pid pid ...", nothing once they ended
wait_cron_jobs() {
	local left="${TIBIAOT_CRON_WAIT:-180}" jobs
	jobs="$(cron_jobs)"
	while [[ -n "${jobs// /}" ]] && ((left > 0)); do
		if ((left % 30 == 0)); then echo "         waiting for cron's running jobs to end (processes $jobs)"; fi
		sleep 1
		left=$((left - 1))
		jobs="$(cron_jobs)"
	done
	[[ -n "${jobs// /}" ]] || return 0
	jobs="${jobs% }"
	echo "ERROR: cron's jobs still run (ps -fp ${jobs// /,}); restore aborted before the database was touched" >&2
	stopped_hint
	exit 1
}
if systemctl is-active --quiet cron 2> /dev/null && [[ ! -d "${CRON_PROCS%/*}" ]]; then
	echo "WARNING: cron's control group is not at ${CRON_PROCS%/*} (not cgroup v2?): its running jobs cannot be waited for" >&2
fi
running_again() { # stopped services that run again, and a PHP-FPM unit started since (a terminal, a package update)
	local u s
	for u in "${STOPPED[@]}"; do
		s="$(systemctl is-active "$u" 2> /dev/null || true)"
		case "$s" in inactive | failed | '') ;; *) printf '%s ' "$u" ;; esac
	done
	local list
	if ! list="$(fpm_units 2> /dev/null)"; then printf 'PHP-FPM(the-list-failed) '; return 0; fi
	for u in $(fpm_running "$list"); do
		in_list "$u" "${STOPPED[@]}" || printf '%s ' "$u"
	done
}

echo "Restore: $FILE into the live database $DB"
# Stopped first: Canary saves every online player when it stops, and the safety dump must have that last save
echo "Step 1:  stopping cron (its running jobs end first), the game server (it saves every player first), the login server and the website's PHP"
stop_one cron
wait_cron_jobs
stop_one tibiaot-canary
result="$(systemctl show -p Result --value tibiaot-canary 2> /dev/null || true)"
if [[ -n "$result" && "$result" != success ]]; then
	echo "WARNING: the game server's stop ended '$result', not 'success' (journalctl -u tibiaot-canary): the safety dump may lack its last save" >&2
fi
stop_one tibiaot-login
for unit in "${PHP_FPMS[@]}"; do stop_one "$unit"; done
echo "Step 2:  a safety dump of the database as the game left it: $SAFETY"
if ! (umask 077; mariadb-dump "${MYSQL_OPTS[@]}" --single-transaction --quick --routines --triggers --default-character-set=utf8mb4 "$DB" | gzip > "$SAFETY") \
	|| ! gzip -dc "$SAFETY" | tail -n 1 | grep -q '^-- Dump completed'; then
	rm -f "$SAFETY" # never left where it could be taken for a good one
	if [[ -s "$UNFINISHED" ]]; then
		# the database may be a half-restored one: the game and the website must not start on it
		unfinished_note
		die "the safety dump failed or is incomplete; nothing was changed and everything stays stopped (a full disk? df -h. The database gone? sudo mariadb -e 'CREATE DATABASE \`$DB\`', then run this again)"
	fi
	start_all || die "the safety dump failed or is incomplete: nothing was changed, but ${START_FAILED[*]} did not start again"
	die "the safety dump failed or is incomplete: nothing was changed, everything was started again"
fi
SAFETY_DONE=1
again="$(running_again)"
if [[ -n "$again" ]]; then
	stopped_hint
	die "${again% } runs again (started from another terminal, or by a package update?); nothing was changed: try again"
fi
if [[ ! -s "$UNFINISHED" ]] && ! printf '%s\n' "$SAFETY" > "$UNFINISHED"; then # (an older one keeps its own)
	stopped_hint
	die "could not write $UNFINISHED; nothing was changed"
fi
WAY="$(unfinished_dump)"
WAY="${WAY:-$SAFETY}"
WAY_WHEN="$(unfinished_when)"
PHASE=replace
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
again="$(running_again)"
if [[ -n "$again" ]]; then
	back
	die "${again% } ran again while the database was replaced (stop it: sudo systemctl stop ${again% }): the restored database may hold its writes"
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
rm -f "$UNFINISHED"
PHASE=start
echo "Step 5:  starting everything again"
start_all || die "the database is restored, but ${START_FAILED[*]} did not start (the way back to the database before the restore: $WAY)"
PHASE=finished
echo "Done. The way back to the database as it was before the restore: $WAY"
way_note
echo "Check that everything came up: sudo tibiaot status (the game, the login server), sudo tibiaot health (the website too)"
