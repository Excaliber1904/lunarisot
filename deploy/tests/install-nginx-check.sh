#!/usr/bin/env bash
# Runs install.sh's own nginx writer (write_nginx, cut from install.sh) with test values and writes the site file it
# would install to <output>. deploy/tests/install-nginx-check.ps1 checks the result.
#   bash install-nginx-check.sh <install.sh> <output file> <yes|no: certificate present> [file with admin allow lines]
set -euo pipefail
INSTALL="$1" OUT="$2" HTTPS="$3" ADMIN_ALLOW=""
if [[ -n "${4:-}" ]]; then ADMIN_ALLOW="$(cat "$4")"$'\n'; fi
DOMAIN=play.example.com WEB=/var/www/tibiaot PHP_SOCK=/run/php/php8.3-fpm.sock
export DOMAIN WEB PHP_SOCK HTTPS ADMIN_ALLOW
nginx() { :; }
ln() { :; }
rm() { :; }
code="$(sed -n '/^write_nginx() {/,/^} # end of write_nginx/p' "$INSTALL")"
[[ -n "$code" ]] || { echo "write_nginx not found in install.sh" >&2; exit 1; }
code="${code//\/etc\/nginx\/sites-available\/tibiaot/$OUT}"
eval "$code"
write_nginx
