#!/usr/bin/env bash
# Daily TibiaOT database backup: /opt/tibiaot/backups/canary-YYYY-MM-DD-HHMM.sql.gz, kept 14 days.
# Copy these off the server now and then (e.g. with scp) - a backup on the same disk won't survive losing the VPS.
set -euo pipefail

DIR=/opt/tibiaot/backups
KEEP_DAYS=14
mkdir -p "$DIR"
FILE="$DIR/canary-$(date +%Y-%m-%d-%H%M).sql.gz"

mariadb-dump --single-transaction --quick --default-character-set=utf8mb4 canary | gzip > "$FILE.tmp"
mv "$FILE.tmp" "$FILE"
chmod 600 "$FILE"
find "$DIR" -name 'canary-*.sql.gz' -mtime +"$KEEP_DAYS" -delete
echo "$FILE"
