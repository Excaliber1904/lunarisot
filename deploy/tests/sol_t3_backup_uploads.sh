#!/usr/bin/env bash
# Sol T3-03: backup directory-based website state, extract it and decrypt the off-site copy.
# Usage: bash deploy/tests/sol_t3_backup_uploads.sh <backup.sh>
# Only synthetic project folders; mariadb-dump and rclone are stand-ins, no DB/network access.
# Run by deploy/tests/sol-t3-ops-check.ps1 (in tools-suite.ps1). Brought in by the Sol steward chat for T3 (2026-10-16),
# after its adversarial review: the pictures in their own archive (uploads-<stamp>.tar.gz, never in the secrets one),
# the temp folder under $TMPDIR, and the checks after "The steward's checks" (tar's exit 1 on each archive, a failed
# pictures archive still sends the database off-site, one backup at a time).
# shellcheck disable=SC2016,SC2034 # check() evaluates the quoted expressions.
set -euo pipefail
BACKUP="$(realpath "${1:?give backup.sh}")"
T="$(mktemp -d "${TMPDIR:-/tmp}/sol-t3-uploads.XXXXXX")"
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/tmp" "$T/remote" "$T/root/etc/tibiaot" "$T/root/opt/tibiaot/backups"
export TMPDIR="$T/tmp" REMOTE="$T/remote" TIBIAOT_ROOT="$T/root"
export TIBIAOT_BACKUP_DIR="$T/root/opt/tibiaot/backups" TIBIAOT_DB_NAME=canary
export TIBIAOT_OFFSITE_CONF="$T/root/etc/tibiaot/offsite.conf" TIBIAOT_OFFSITE_KEY="$T/root/etc/tibiaot/offsite.key"
export OPENSSL_CONF="$T/openssl.cnf"
export REAL_TAR
REAL_TAR="$(command -v tar)"
unset TIBIAOT_MYSQL_DEFAULTS
: > "$OPENSSL_CONF"
sed 's/\r$//' "$BACKUP" > "$T/backup.sh"
cat > "$T/bin/mariadb-dump" <<'EOF'
#!/usr/bin/env bash
printf 'CREATE TABLE `accounts` (`id` int);\n-- Dump completed on synthetic-date\n'
EOF
cat > "$T/bin/rclone" <<'EOF'
#!/usr/bin/env bash
mode="$1"
shift
[[ "${1:-}" != --quiet ]] || shift
case "$mode" in
    copyto) cp "$1" "$REMOTE/${2##*/}" ;;
    delete) : > "$REMOTE.pruned" ;;
    *) exit 77 ;;
esac
EOF
# tar as it is, unless FAIL_ARCHIVE names one archive (secrets or uploads): "1" writes a partial file and exits 73 (a
# failure), "changed" makes the archive and exits 1 as GNU tar does when a file changed or went while it was read
cat > "$T/bin/tar" <<'EOF'
#!/usr/bin/env bash
if [[ "$1" == -czf && -n "${FAIL_ARCHIVE:-}" && "${2##*/}" == "${FAIL_ON:-uploads}"-* ]]; then
    if [[ "$FAIL_ARCHIVE" == 1 ]]; then
        printf 'synthetic partial archive\n' > "$2"
        exit 73
    fi
    "$REAL_TAR" "$@"
    echo 'tar: a file changed as we read it' >&2
    exit 1
fi
exec "$REAL_TAR" "$@"
EOF
cat > "$T/bin/flock" <<'EOF'
#!/usr/bin/env bash
[[ "${FLOCK_BUSY:-0}" == 0 ]]
EOF
chmod +x "$T/bin/"*
export PATH="$T/bin:$PATH"
printf 'DB_NAME=canary\n' > "$T/root/etc/tibiaot/credentials.env"
printf 'synthetic-encryption-passphrase\n' > "$TIBIAOT_OFFSITE_KEY"
printf 'OFFSITE_REMOTE="synthetic:bucket"\nOFFSITE_KEEP_DAYS=0\n' > "$TIBIAOT_OFFSITE_CONF"

files=('images/guilds/Moon Guard.png' 'images/editor/nested/post-image.bin' 'images/gallery/player-picture.jpg')
for file in "${files[@]}"; do
    mkdir -p "$T/root/var/www/tibiaot/$(dirname "$file")"
    printf 'synthetic upload %s\000\377\n' "$file" > "$T/root/var/www/tibiaot/$file"
done
mkdir -p "$T/root/var/www/tibiaot/system/cache" "$T/root/var/www/tibiaot/images/outfits"
printf 'regenerable cache\n' > "$T/root/var/www/tibiaot/system/cache/unneeded.txt"
printf 'regenerable outfit\n' > "$T/root/var/www/tibiaot/images/outfits/unneeded.gif"
export TIBIAOT_BACKUP_STAMP=2031-01-01-0620
rc=0
bash "$T/backup.sh" > "$T/out" 2>&1 || rc=$?
archive="$TIBIAOT_BACKUP_DIR/uploads-$TIBIAOT_BACKUP_STAMP.tar.gz"
secrets="$TIBIAOT_BACKUP_DIR/secrets-$TIBIAOT_BACKUP_STAMP.tar.gz"
checks=0 fails=0
check() {
    checks=$((checks + 1))
    if eval "$2"; then echo "PASS $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi
}
check 'backup succeeds with populated upload directories' '[[ $rc == 0 ]] && gzip -t "$archive"'
tar -tzf "$archive" > "$T/inventory" 2> /dev/null || true
mkdir -p "$T/restored"
tar -xzf "$archive" -C "$T/restored" 2> /dev/null || true
for file in "${files[@]}"; do
    check "local archive includes $file" 'grep -qxF "var/www/tibiaot/$file" "$T/inventory"'
    check "local restore reproduces $file byte for byte" 'cmp -s "$T/root/var/www/tibiaot/$file" "$T/restored/var/www/tibiaot/$file"'
done
check 'regenerable caches and outfits stay out of the archive' '! grep -Eq "var/www/tibiaot/(system/cache|images/outfits)/" "$T/inventory"'
check 'the pictures and the secrets stay in separate archives' 'tar -tzf "$secrets" | grep -qx "etc/tibiaot/credentials.env" && ! tar -tzf "$secrets" | grep -q "^var/www/tibiaot/images/" && ! grep -q "^etc/" "$T/inventory"'
check 'backup status confirms encrypted off-site copying' 'grep -qx "offsite=ok" "$TIBIAOT_BACKUP_DIR/last-backup.status" && grep -qx "uploads=${archive##*/}" "$TIBIAOT_BACKUP_DIR/last-backup.status"'
openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -pass stdin -in "$REMOTE/${archive##*/}.enc" -out "$T/offsite.tar.gz" < "$TIBIAOT_OFFSITE_KEY" 2> "$T/openssl.err" || true
check 'off-site decrypt returns the exact local archive' 'cmp -s "$archive" "$T/offsite.tar.gz"'
mkdir -p "$T/offsite-restored"
tar -xzf "$T/offsite.tar.gz" -C "$T/offsite-restored" 2> /dev/null || true
for file in "${files[@]}"; do
    check "off-site restore reproduces $file byte for byte" 'cmp -s "$T/root/var/www/tibiaot/$file" "$T/offsite-restored/var/www/tibiaot/$file"'
done

# A new installation need not have any of the three upload folders yet.
mv "$T/root/var/www/tibiaot/images" "$T/saved-images"
export TIBIAOT_BACKUP_STAMP=2031-01-01-0621
rc=0
bash "$T/backup.sh" > "$T/empty-out" 2>&1 || rc=$?
check 'missing upload directories do not prevent a backup' '[[ $rc == 0 ]] && grep -qx "result=ok" "$TIBIAOT_BACKUP_DIR/last-backup.status"'
check 'ordinary VPS settings are still backed up' 'tar -tzf "$TIBIAOT_BACKUP_DIR/secrets-$TIBIAOT_BACKUP_STAMP.tar.gz" | grep -qx "etc/tibiaot/credentials.env"'
mv "$T/saved-images" "$T/root/var/www/tibiaot/images"

# The pictures' archive fails part way: never published or uploaded, the day "failed", the earlier archive kept (even
# one older than the 14 days: then the newest pictures there are), and nothing pruned off-site that day
touch -d '20 days ago' "$archive"
rm -f "$REMOTE.pruned"
printf 'OFFSITE_REMOTE="synthetic:bucket"\nOFFSITE_KEEP_DAYS=30\n' > "$TIBIAOT_OFFSITE_CONF" # (0 never prunes: L31)
export TIBIAOT_BACKUP_STAMP=2031-01-01-0622 FAIL_ARCHIVE=1 FAIL_ON=uploads
rc=0
bash "$T/backup.sh" > "$T/failed-out" 2>&1 || rc=$?
printf 'OFFSITE_REMOTE="synthetic:bucket"\nOFFSITE_KEEP_DAYS=0\n' > "$TIBIAOT_OFFSITE_CONF"
check 'partial upload archive fails the backup status' '[[ $rc != 0 ]] && grep -qx "result=failed" "$TIBIAOT_BACKUP_DIR/last-backup.status"'
check 'partial upload archive is neither published nor uploaded' '[[ ! -e "$TIBIAOT_BACKUP_DIR/uploads-$TIBIAOT_BACKUP_STAMP.tar.gz" && ! -e "$TIBIAOT_BACKUP_DIR/uploads-$TIBIAOT_BACKUP_STAMP.tar.gz.tmp" && ! -e "$REMOTE/uploads-$TIBIAOT_BACKUP_STAMP.tar.gz.enc" ]]'
check 'archive failure preserves the previous good archive' 'cmp -s "$archive" "$T/offsite.tar.gz"'
check 'archive failure prunes nothing off-site that day' '[[ ! -e "$REMOTE.pruned" ]]'

# The steward's checks (2026-10-16). A failed pictures archive still sends the day's database and secrets off-site:
check 'a failed pictures archive still sends the database and the secrets off-site' '[[ -e "$REMOTE/canary-$TIBIAOT_BACKUP_STAMP.sql.gz.enc" && -e "$REMOTE/secrets-$TIBIAOT_BACKUP_STAMP.tar.gz.enc" ]]'
# GNU tar's exit 1 (a file changed or went while it was read): the pictures' archive is kept, the day ok with a note ...
export TIBIAOT_BACKUP_STAMP=2031-01-01-0623 FAIL_ARCHIVE=changed FAIL_ON=uploads
rc=0
bash "$T/backup.sh" > "$T/changed-out" 2>&1 || rc=$?
check 'a picture changed while read still makes a good backup' '[[ $rc == 0 ]] && grep -qx "result=ok" "$TIBIAOT_BACKUP_DIR/last-backup.status" && grep -q "a picture changed while it was read" "$TIBIAOT_BACKUP_DIR/last-backup.status"'
check 'a picture changed while read keeps the pictures archive' 'tar -tzf "$TIBIAOT_BACKUP_DIR/uploads-$TIBIAOT_BACKUP_STAMP.tar.gz" | grep -qxF "var/www/tibiaot/images/guilds/Moon Guard.png"'
# ... but not the secrets' (a settings file cut short while read would be kept padded with zeros): strict, as before
export TIBIAOT_BACKUP_STAMP=2031-01-01-0624 FAIL_ARCHIVE=changed FAIL_ON=secrets
rc=0
bash "$T/backup.sh" > "$T/secrets-changed-out" 2>&1 || rc=$?
check 'a settings file changed while read fails the secrets archive' '[[ $rc != 0 ]] && grep -qx "result=failed" "$TIBIAOT_BACKUP_DIR/last-backup.status" && [[ ! -e "$TIBIAOT_BACKUP_DIR/secrets-$TIBIAOT_BACKUP_STAMP.tar.gz" ]]'
unset FAIL_ARCHIVE FAIL_ON
# One backup, restore or drill at a time: a backup while one of them holds the lock writes no backup, and says so in
# the status (the health check reads it; a backup that runs writes its own at its end)
export TIBIAOT_BACKUP_STAMP=2031-01-01-0625 FLOCK_BUSY=1
rc=0
bash "$T/backup.sh" > "$T/busy-out" 2>&1 || rc=$?
check 'a second backup while one runs writes no backup and says so' '[[ $rc != 0 ]] && [[ ! -e "$TIBIAOT_BACKUP_DIR/canary-$TIBIAOT_BACKUP_STAMP.sql.gz" ]] && grep -qx "result=failed" "$TIBIAOT_BACKUP_DIR/last-backup.status" && grep -q "refused: a backup, restore or drill held the lock" "$TIBIAOT_BACKUP_DIR/last-backup.status"'
unset FLOCK_BUSY
# No backup of a half-restored database: while a restore has not finished (restore.sh's mark), the day fails
printf '%s\n' "$TIBIAOT_BACKUP_DIR/pre-restore-2031-01-01-062500.sql.gz" > "$TIBIAOT_BACKUP_DIR/restore-unfinished"
export TIBIAOT_BACKUP_STAMP=2031-01-01-0626
rc=0
bash "$T/backup.sh" > "$T/unfinished-out" 2>&1 || rc=$?
check 'no backup while a restore has not finished' '[[ $rc != 0 ]] && grep -qx "result=failed" "$TIBIAOT_BACKUP_DIR/last-backup.status" && grep -q "a restore did not finish" "$TIBIAOT_BACKUP_DIR/last-backup.status" && [[ ! -e "$TIBIAOT_BACKUP_DIR/canary-$TIBIAOT_BACKUP_STAMP.sql.gz" ]]'
check 'a run that kept nothing names no file in the status' 'grep -qx "database=" "$TIBIAOT_BACKUP_DIR/last-backup.status" && grep -qx "secrets=" "$TIBIAOT_BACKUP_DIR/last-backup.status" && grep -qx "uploads=" "$TIBIAOT_BACKUP_DIR/last-backup.status"'
rm -f "$TIBIAOT_BACKUP_DIR/restore-unfinished"

echo "$checks checks, $fails failed"
((fails == 0))
