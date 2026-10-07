#!/usr/bin/env bash
# Runs deploy/linux/backup.sh and restore.sh with stand-ins for mariadb-dump, mariadb, systemctl and rclone (scripts
# on the PATH that record what they were asked) in a made-up server folder: the dump check, the secrets archive, the
# 14 days, the off-site copy (encrypted, decryptable), the refusals, and the real restore's order of steps and its
# failure path. Nothing touches a database. deploy/tests/backup-restore-check.ps1 runs it; the restore drill on the
# real database is deploy/tests/restore-drill.ps1.
#   bash backup-restore-check.sh <backup.sh> <restore.sh>
set -uo pipefail
BACKUP="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
RESTORE="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"
failed=0
check() { if [[ "$1" == 0 ]]; then echo "PASS $2"; else echo "FAIL $2"; failed=$((failed + 1)); fi; }
ok() { "$@" >/dev/null 2>&1 && echo 0 || echo 1; }

T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
FAKE="$T/root" BIN="$T/bin" CALLS="$T/calls.log" REMOTE="$T/remote"
mkdir -p "$BIN" "$REMOTE" "$FAKE/etc/tibiaot" "$FAKE/opt/tibiaot/server" "$FAKE/opt/tibiaot/login-server" "$FAKE/var/www/tibiaot"
export CALLS REMOTE

# --- stand-ins ---
cat > "$BIN/mariadb-dump" <<'EOF'
#!/usr/bin/env bash
echo "mariadb-dump $*" >> "$CALLS"
printf -- '-- MariaDB dump 10.19  Distrib 10.11.8-MariaDB, for debian-linux-gnu (x86_64)\n--\n-- Host: localhost    Database: canary\n'
printf 'CREATE TABLE `accounts` (`id` int);\nINSERT INTO `accounts` VALUES (1);\nCREATE TABLE `players` (`id` int);\n'
[[ "${FAKE_DUMP:-ok}" == short ]] && exit 0
printf -- '-- Dump completed on 2026-10-04  6:20:01\n'
EOF
cat > "$BIN/mariadb" <<'EOF'
#!/usr/bin/env bash
q=""
for a in "$@"; do [[ "$prev" == -e ]] && q="$a"; prev="$a"; done
if [[ -n "$q" ]]; then
	echo "mariadb -e $q" >> "$CALLS"
	[[ "$q" == *information_schema.tables* ]] && echo "${FAKE_TABLES:-2}"
	exit 0
fi
lines=$(wc -l)
echo "mariadb import $* ($lines lines)" >> "$CALLS"
[[ -n "${FAKE_IMPORT_FAIL:-}" ]] && exit 1
exit 0
EOF
cat > "$BIN/systemctl" <<'EOF'
#!/usr/bin/env bash
echo "systemctl $*" >> "$CALLS"
[[ "$1" == list-units ]] && echo "php8.3-fpm.service loaded active running The PHP 8.3 FastCGI Process Manager"
exit 0
EOF
cat > "$BIN/rclone" <<'EOF'
#!/usr/bin/env bash
echo "rclone $*" >> "$CALLS"
args=()
for a in "$@"; do [[ "$a" == --* ]] || args+=("$a"); done
case "${args[0]}" in
	copyto) dst="${args[2]#test:bucket/}"; cp "${args[1]}" "$REMOTE/$dst" ;;
	delete) ;;
esac
EOF
chmod +x "$BIN"/*
export PATH="$BIN:$PATH"

# --- a made-up server ---
for f in etc/tibiaot/credentials.env opt/tibiaot/server/config.lua opt/tibiaot/server/key.pem opt/tibiaot/login-server/.env opt/tibiaot/payments.local.php var/www/tibiaot/config.local.php; do
	printf 'secret of %s\n' "$f" > "$FAKE/$f"
done
printf 'DB_NAME=canary\n' >> "$FAKE/etc/tibiaot/credentials.env"
export TIBIAOT_ROOT="$FAKE"
DIR="$FAKE/opt/tibiaot/backups"

# ======================================================================== backup.sh
out="$(TIBIAOT_BACKUP_STAMP=2026-10-04-0620 bash "$BACKUP" 2>&1)"; code=$?
dump="$(find "$DIR" -name 'canary-*.sql.gz' | head -n 1)"
secrets="$(find "$DIR" -name 'secrets-*.tar.gz' | head -n 1)"
check "$(ok test "$code" -eq 0 -a -n "$dump")" "backup.sh writes a database dump ($code: $out)"
check "$(ok grep -q -- '--single-transaction' "$CALLS")" 'the dump is one consistent snapshot (--single-transaction)'
check "$(ok grep -q 'mariadb-dump .* canary$' "$CALLS")" 'it dumps the database named in credentials.env'
check "$(ok gzip -t "$dump")" 'the dump is a valid gzip file'
check "$(ok test ! -e "$dump.tmp")" 'no half-written file is left'
listed="$(tar -tzf "$secrets" | sort | tr '\n' ' ')"
check "$(ok test "$listed" = 'etc/tibiaot/credentials.env opt/tibiaot/login-server/.env opt/tibiaot/payments.local.php opt/tibiaot/server/config.lua opt/tibiaot/server/key.pem var/www/tibiaot/config.local.php ')" "the secrets archive holds the server's own files that exist ($listed)"
check "$(ok bash -c "tar -xzOf '$secrets' opt/tibiaot/server/key.pem | grep -q 'secret of opt/tibiaot/server/key.pem'")" "the archive's files are the server's (key.pem read back)"
check "$(ok grep -qx 'result=ok' "$DIR/last-backup.status")" 'the status file says ok'
check "$(ok grep -qx 'offsite=off' "$DIR/last-backup.status")" '... and off-site is off (no destination set)'
check "$(ok grep -qx "database=${dump##*/}" "$DIR/last-backup.status")" '... and names the dump'

# a dump cut short is refused and never replaces a good one
FAKE_DUMP=short TIBIAOT_BACKUP_STAMP=2026-10-04-0621 bash "$BACKUP" >/dev/null 2>&1; code=$?
check "$(ok test "$code" -ne 0)" "a dump without its 'Dump completed' line fails ($code)"
check "$(ok test "$(find "$DIR" -name 'canary-*.sql.gz' | wc -l)" -eq 1)" '... it is not kept, the good dump stays'
check "$(ok grep -qx 'result=failed' "$DIR/last-backup.status")" '... and the status file says failed'

# 14 days: older backups go, newer stay, other files are never touched
for f in canary-2026-09-01-0620.sql.gz secrets-2026-09-01-0620.tar.gz pre-restore-2026-09-01-120000.sql.gz notes.txt; do
	echo old > "$DIR/$f"; touch -d '20 days ago' "$DIR/$f"
done
echo recent > "$DIR/canary-2026-09-25-0620.sql.gz"; touch -d '9 days ago' "$DIR/canary-2026-09-25-0620.sql.gz"
mkdir -p "$DIR/website-20260901-120000"; touch -d '20 days ago' "$DIR/website-20260901-120000"
TIBIAOT_BACKUP_STAMP=2026-10-04-0622 bash "$BACKUP" >/dev/null 2>&1
check "$(ok test ! -e "$DIR/canary-2026-09-01-0620.sql.gz" -a ! -e "$DIR/secrets-2026-09-01-0620.tar.gz" -a ! -e "$DIR/pre-restore-2026-09-01-120000.sql.gz")" 'dumps, secrets and safety dumps older than 14 days are deleted'
check "$(ok test -e "$DIR/canary-2026-09-25-0620.sql.gz")" 'a 9-day-old dump stays'
check "$(ok test -e "$DIR/notes.txt" -a -d "$DIR/website-20260901-120000")" "other files in the folder are not touched (website update copies are install.sh's)"

# off-site: encrypted copies with rclone, decryptable with the key, old ones pruned
head -c 48 /dev/urandom | base64 > "$FAKE/etc/tibiaot/offsite.key"
printf 'OFFSITE_REMOTE="test:bucket"\nOFFSITE_KEEP_DAYS=30\n' > "$FAKE/etc/tibiaot/offsite.conf"
: > "$CALLS"
out="$(TIBIAOT_BACKUP_STAMP=2026-10-04-0623 bash "$BACKUP" 2>&1)"; code=$?
dump="$DIR/canary-2026-10-04-0623.sql.gz"
secrets="$DIR/secrets-2026-10-04-0623.tar.gz"
check "$(ok test "$code" -eq 0 -a -f "$REMOTE/${dump##*/}.enc" -a -f "$REMOTE/${secrets##*/}.enc")" "off-site: the dump and the secrets arrive as .enc files ($code)"
check "$(ok bash -c "! cmp -s '$dump' '$REMOTE/${dump##*/}.enc'")" 'off-site: what leaves the server is encrypted (not the plain dump)'
openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -pass stdin -in "$REMOTE/${dump##*/}.enc" -out "$T/back.sql.gz" < "$FAKE/etc/tibiaot/offsite.key" 2>/dev/null
check "$(ok cmp -s "$dump" "$T/back.sql.gz")" 'off-site: the key decrypts the copy to the exact dump'
check "$(ok grep -q 'rclone delete --quiet --min-age 30d' "$CALLS")" 'off-site: copies older than 30 days are pruned'
check "$(ok grep -qx 'offsite=ok' "$DIR/last-backup.status")" 'off-site: the status file says ok'
check "$(ok test -z "$(find "$DIR" -name '*.enc')")" 'off-site: no encrypted temp file is left on the server'
check "$(ok grep -q 'secret of opt/tibiaot/server/key.pem' <(tar -xzOf "$secrets" etc/tibiaot/offsite.key opt/tibiaot/server/key.pem 2>/dev/null))" 'the secrets archive now holds the off-site settings and key too'

# off-site set but rclone missing: the local backup is kept, the status says partial, the exit code is 2
mv "$BIN/rclone" "$T/rclone.off"
TIBIAOT_BACKUP_STAMP=2026-10-04-0624 bash "$BACKUP" >/dev/null 2>&1; code=$?
check "$(ok test "$code" -eq 2)" "off-site failing: exit 2 ($code)"
check "$(ok grep -qx 'result=partial' "$DIR/last-backup.status")" '... the status says partial'
check "$(ok grep -q 'offsite=failed: rclone is not installed' "$DIR/last-backup.status")" '... and why'
mv "$T/rclone.off" "$BIN/rclone"
rm -f "$FAKE/etc/tibiaot/offsite.conf"

# ======================================================================== restore.sh
good="$DIR/canary-2026-10-04-0624.sql.gz"
out="$(bash "$RESTORE" --dry-run "$good" 2>&1)"; code=$?
check "$(ok test "$code" -eq 0)" "--dry-run accepts a good dump ($code)"
check "$(ok grep -q 'Dump completed on 2026-10-04  6:20:01, 2 tables' <<<"$out")" '--dry-run names the dump time and counts its tables'
check "$(ok grep -q 'nothing was changed' <<<"$out")" '--dry-run changes nothing'
out="$(bash "$RESTORE" --dry-run latest 2>&1)"
check "$(ok grep -q "File:    $good" <<<"$out")" '"latest" is the newest canary-*.sql.gz'
FAKE_DUMP=short mariadb-dump x | gzip > "$T/short.sql.gz"
out="$(bash "$RESTORE" --dry-run "$T/short.sql.gz" 2>&1)"; code=$?
check "$(ok test "$code" -ne 0)" "--dry-run refuses a dump that was cut short ($code)"
check "$(ok grep -q 'cut short' <<<"$out")" '... and says so'
head -c 100 "$good" > "$T/broken.sql.gz"
out="$(bash "$RESTORE" --dry-run "$T/broken.sql.gz" 2>&1)"; code=$?
check "$(ok test "$code" -ne 0)" "--dry-run refuses a damaged gzip file ($code)"
out="$(bash "$RESTORE" --dry-run "$REMOTE/$(basename "$(find "$REMOTE" -name 'canary-*.enc' | head -n 1)")" 2>&1)"; code=$?
check "$(ok test "$code" -eq 0)" "--dry-run decrypts an off-site copy with the key and checks it ($code)"
head -c 48 /dev/urandom | base64 > "$T/wrong.key"
out="$(TIBIAOT_OFFSITE_KEY="$T/wrong.key" bash "$RESTORE" --dry-run "$(find "$REMOTE" -name 'canary-*.enc' | head -n 1)" 2>&1)"; code=$?
check "$(ok test "$code" -ne 0)" "an off-site copy with the wrong key is refused ($code)"
out="$(bash "$RESTORE" "$good" 2>&1)"; code=$?
check "$(ok test "$code" -eq 2)" "without --dry-run, --drill or --yes it only shows how to use it ($code)"
out="$(bash "$RESTORE" --yes "$good" 2>&1)"; code=$?
if [[ $EUID -ne 0 ]]; then
	check "$(ok grep -q 'run as root' <<<"$out")" "the real restore refuses a user who is not root ($code)"
fi
out="$(TIBIAOT_SKIP_ROOT_CHECK=1 TIBIAOT_DRILL_DB=canary bash "$RESTORE" --drill "$good" 2>&1)"; code=$?
check "$(ok grep -q 'must not be the live one' <<<"$out")" "the drill refuses to use the live database as its scratch database ($code)"

# the real restore: its steps in order
: > "$CALLS"
out="$(TIBIAOT_SKIP_ROOT_CHECK=1 bash "$RESTORE" --yes "$good" 2>&1)"; code=$?
check "$(ok test "$code" -eq 0)" "--yes restores ($code)"
check "$(ok grep -q '^mariadb-dump .*--single-transaction.* canary$' "$CALLS")" 'the safety dump is one consistent snapshot of the live database'
order="$(grep -oE 'systemctl (stop|start) [a-z0-9.-]+|mariadb-dump|mariadb -e DROP DATABASE|mariadb import|mariadb -e DELETE FROM' "$CALLS" | tr '\n' ',')"
check "$(ok test "$order" = 'systemctl stop cron,systemctl stop tibiaot-canary,systemctl stop tibiaot-login,systemctl stop php8.3-fpm.service,mariadb-dump,mariadb -e DROP DATABASE,mariadb import,mariadb -e DELETE FROM,systemctl start php8.3-fpm.service,systemctl start tibiaot-login,systemctl start tibiaot-canary,systemctl start cron,')" "stop cron, game (it saves), login, PHP; then the safety dump; replace; end the backup's logins; start them again ($order)"
# shellcheck disable=SC2016 # the backticks are SQL's, matched as they are
check "$(ok grep -q 'DELETE FROM `canary`.`account_sessions`; DELETE FROM `canary`.`lunaris_login_tokens`;' "$CALLS")" "the backup's game login sessions and remembered devices end before anything starts (Astra review 04)"
check "$(ok test -n "$(find "$DIR" -name 'pre-restore-*.sql.gz')")" 'the safety dump is kept in the backups folder'
# shellcheck disable=SC2016 # the backticks are SQL's, matched as they are
check "$(ok grep -q 'DROP DATABASE IF EXISTS `canary`; CREATE DATABASE `canary`' "$CALLS")" 'the live database is recreated before the import'

# a safety dump that fails: nothing is dropped and everything is started again
: > "$CALLS"
out="$(TIBIAOT_SKIP_ROOT_CHECK=1 FAKE_DUMP=short bash "$RESTORE" --yes "$good" 2>&1)"; code=$?
check "$(ok test "$code" -ne 0)" "a safety dump cut short stops the restore ($code)"
check "$(ok bash -c "! grep -q 'DROP DATABASE' '$CALLS' && ! grep -q 'mariadb import' '$CALLS'")" '... the live database is not touched'
started="$(grep -oE 'systemctl start [a-z0-9.-]+' "$CALLS" | tr '\n' ',')"
check "$(ok test "$started" = 'systemctl start php8.3-fpm.service,systemctl start tibiaot-login,systemctl start tibiaot-canary,systemctl start cron,')" "... everything is started again ($started)"
check "$(ok grep -q 'nothing was changed' <<<"$out")" '... and it says nothing was changed'
bad=0
for f in "$DIR"/pre-restore-*.sql.gz; do [[ -e "$f" ]] || continue; gzip -dc "$f" | tail -n 1 | grep -q '^-- Dump completed' || bad=$((bad + 1)); done
check "$(ok test "$bad" -eq 0)" "... and the incomplete safety dump is not kept ($bad)"

# a failed import leaves everything stopped and says how to go back
: > "$CALLS"
out="$(TIBIAOT_SKIP_ROOT_CHECK=1 FAKE_IMPORT_FAIL=1 bash "$RESTORE" --yes "$good" 2>&1)"; code=$?
check "$(ok test "$code" -ne 0)" "a failed import fails the restore ($code)"
check "$(ok bash -c "! grep -q 'systemctl start' '$CALLS'")" '... the services stay stopped'
check "$(ok grep -q 'pre-restore-.*sql.gz' <<<"$out")" '... and it names the safety dump to go back to'
# a table missing after the import is caught too
: > "$CALLS"
out="$(TIBIAOT_SKIP_ROOT_CHECK=1 FAKE_TABLES=1 bash "$RESTORE" --yes "$good" 2>&1)"; code=$?
check "$(ok test "$code" -ne 0)" "fewer tables after the import than in the dump: refused, services stay stopped ($code)"

if ((failed)); then echo "$failed check(s) failed"; exit 1; fi
echo 'backup.sh and restore.sh work as intended'
