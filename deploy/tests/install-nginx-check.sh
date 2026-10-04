#!/usr/bin/env bash
# Runs install.sh's own nginx writer (the block from "# --- nginx site" to the end of write_nginx, cut from
# install.sh: Cloudflare's ranges and write_nginx) with test values and writes the site file it would install to
# <output>. curl is stood in for: without [cloudflare list file] Cloudflare can't be read (the known copy is used),
# with it that file is what Cloudflare answers. deploy/tests/install-nginx-check.ps1 checks the result.
#   bash install-nginx-check.sh <install.sh> <output file> <yes|no: certificate present> [file with admin allow lines] [cloudflare list file]
set -euo pipefail
INSTALL="$1" OUT="$2" HTTPS="$3" ADMIN_ALLOW="" CF_LIST="${5:-}"
if [[ -n "${4:-}" && "${4:-}" != - ]]; then ADMIN_ALLOW="$(cat "$4")"$'\n'; fi
DOMAIN=play.example.com WEB=/var/www/tibiaot PHP_SOCK=/run/php/php8.3-fpm.sock
export DOMAIN WEB PHP_SOCK HTTPS ADMIN_ALLOW CF_LIST
nginx() { :; }
ln() { :; }
rm() { :; }
curl() { # Cloudflare's lists: the test file's IPv4 or IPv6 lines, or nothing (as if it could not be reached)
	[[ -n "$CF_LIST" ]] || return 22
	case "${*: -1}" in
		*ips-v4) grep '\.' "$CF_LIST" ;;
		*ips-v6) grep ':' "$CF_LIST" ;;
	esac
}
code="$(sed -n '/^# --- nginx site/,/^} # end of write_nginx/p' "$INSTALL")"
[[ -n "$code" ]] || { echo "the nginx block was not found in install.sh" >&2; exit 1; }
code="${code//\/etc\/nginx\/sites-available\/tibiaot/$OUT}"
eval "$code"
write_nginx
