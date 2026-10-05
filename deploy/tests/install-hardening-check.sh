#!/usr/bin/env bash
# Replays install.sh's ownership block (between "# --- ownership" and "# --- end of ownership ---") with chown and chmod
# stood in for (they record what they were told), works out who owns each path in the end, and checks that nothing
# root runs can be changed by the game's own user (tibiaot), that PHP can still read what it needs, and that the
# secrets are no wider open than needed. Then checks install.sh's other hardening by its text. Prints PASS/FAIL;
# deploy/tests/install-hardening-check.ps1 runs it.
#   bash install-hardening-check.sh <install.sh>
set -uo pipefail
INSTALL="$1"
failed=0
check() { if [[ "$1" == 0 ]]; then echo "PASS $2"; else echo "FAIL $2"; failed=$((failed + 1)); fi; }
ok() { "$@" >/dev/null 2>&1 && echo 0 || echo 1; }

T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
BASE="$T/opt/tibiaot" SERVER="$T/opt/tibiaot/server"
mkdir -p "$SERVER" "$BASE/login-server" "$BASE/setup" "$BASE/backups" "$BASE/creatureimages/assets"
touch "$SERVER/config.lua" "$SERVER/key.pem" "$BASE/login-server/.env" "$BASE/payments.local.php" "$BASE/discord.local.php" "$BASE/setup/backup.sh"

# --- replay the ownership block
RECORDS=()
chown() { local r=0; [[ "$1" == -R ]] && { r=1; shift; }; local who="$1"; shift; for p in "$@"; do RECORDS+=("chown|$r|$who|$p"); done; }
chmod() { local m="$1"; shift; for p in "$@"; do RECORDS+=("chmod|0|$m|$p"); done; }
code="$(sed -n '/^# --- ownership/,/^# --- end of ownership ---/p' "$INSTALL")"
[[ -n "$code" ]] || { echo "the ownership block was not found in install.sh" >&2; exit 1; }
eval "$code"
owner() { # <path>: the owner the last chown that reaches it set (a -R chown reaches everything under its path)
	local rec kind r val p out="(unchanged)"
	for rec in "${RECORDS[@]}"; do
		IFS='|' read -r kind r val p <<<"$rec"
		[[ "$kind" == chown ]] || continue
		if [[ "$1" == "$p" || ($r == 1 && "$1" == "$p"/*) ]]; then out="$val"; fi
	done
	echo "$out"
}
mode() { # <path>: the mode the last chmod of it set
	local rec kind r val p out="(unchanged)"
	for rec in "${RECORDS[@]}"; do
		IFS='|' read -r kind r val p <<<"$rec"
		[[ "$kind" == chmod && "$1" == "$p" ]] && out="$val"
	done
	echo "$out"
}
is() { [[ "$1" == "$2" ]]; }
check "$(ok is "$(owner "$BASE")" root:tibiaot)" "/opt/tibiaot itself is root's (group tibiaot): the game can't rename or replace what is in it ($(owner "$BASE"))"
check "$(ok is "$(mode "$BASE")" 750)" '... 750: only root and the tibiaot group (Canary, PHP) get in'
check "$(ok is "$(owner "$BASE/setup")" root:root)" "setup/ (the scripts root's cron runs) is root's ($(owner "$BASE/setup"))"
check "$(ok is "$(owner "$BASE/setup/backup.sh")" root:root)" "... and every script in it ($(owner "$BASE/setup/backup.sh"))"
check "$(ok is "$(owner "$BASE/backups")$(mode "$BASE/backups")" root:root700)" 'backups/ is root-only (700), its files root'"'"'s too'
check "$(ok is "$(owner "$BASE/backups/canary-x.sql.gz")" root:root)" '... a dump in it is root'"'"'s (it was the game'"'"'s before)'
check "$(ok is "$(owner "$BASE/creatureimages/assets/x.dat")" root:root)" "the drawing tool PHP runs (creatureimages) is root's: the game can't swap it"
check "$(ok is "$(owner "$SERVER/data/x.lua")" tibiaot:tibiaot)" 'the game server folder stays the game'"'"'s (Canary writes there)'
check "$(ok is "$(owner "$BASE/login-server/logs/x")" tibiaot:tibiaot)" 'the login server folder stays the game user'"'"'s (its log)'
check "$(ok is "$(owner "$BASE/payments.local.php")$(mode "$BASE/payments.local.php")" root:www-data640)" 'the payment keys: root and PHP only (640), not the game'
check "$(ok is "$(owner "$BASE/discord.local.php")$(mode "$BASE/discord.local.php")" root:www-data640)" 'the Discord bridge settings: root and PHP only (640)'
check "$(ok is "$(mode "$SERVER/key.pem")" 600)" "Canary's RSA key: the game's alone (600)"
check "$(ok is "$(mode "$SERVER/config.lua")" 640)" 'config.lua: the game, and PHP through the tibiaot group (640)'
check "$(ok is "$(mode "$BASE/login-server/.env")" 640)" "the login server's .env: 640"
check "$(ok bash -c "! grep -q '^chown -R tibiaot:tibiaot \"\$BASE\"\$' '$INSTALL'")" 'no recursive chown of all of /opt/tibiaot to the game user is left'

# --- the rest, by install.sh's text
src="$(cat "$INSTALL")"
has() { grep -qF -- "$1" <<<"$src"; }
check "$(ok has 'ufw default deny incoming')" 'firewall: everything coming in is dropped unless allowed'
allowed="$(grep -oE 'for p in [0-9 ]+; do ufw allow' <<<"$src" | head -n 1)"
check "$(ok is "$allowed" 'for p in 80 443 7171 7172; do ufw allow')" "firewall: only 80, 443, 7171, 7172 (and SSH) are opened ($allowed)"
check "$(ok bash -c "! grep -qE 'ufw allow (3306|8088|9090)' <<<\"\$0\"" "$src")" 'firewall: MariaDB and the login server ports are never opened'
check "$(ok has 'bind-address = 127.0.0.1')" 'MariaDB listens on 127.0.0.1 only'
check "$(ok has 'local-infile = 0')" 'MariaDB: LOAD DATA LOCAL is off'
check "$(ok has "DROP USER IF EXISTS ''@'localhost';")" 'MariaDB: anonymous logins removed'
check "$(ok has 'LOGIN_IP=127.0.0.1')" 'the login server listens on 127.0.0.1 (nginx forwards /login.php)'
check "$(ok bash -c "grep -q '^\[sshd\]' <<<\"\$0\" && grep -q '^\[nginx-limit-req\]' <<<\"\$0\"" "$src")" 'fail2ban: the SSH jail and the nginx rate-limit jail'
check "$(ok has 'logpath = /var/log/nginx/error.log')" "fail2ban: the nginx jail reads nginx's error log (the rate-limit lines)"
check "$(ok has 'systemctl restart fail2ban || warn')" "fail2ban: a jail that can't start warns instead of stopping the install"
# the game login's failed logins (client launch chat, 2026-10-04; security review 2026-10-04): the login server's own
# file of failed logins (no request text in it), the website ports only, Cloudflare never banned
jail="$(sed -n '/^\[tibiaot-login\]/,/^EOF/p' "$INSTALL")"
check "$(ok test -n "$jail")" 'fail2ban: a jail for failed game logins'
check "$(ok grep -qF 'logpath = $BASE/login-server/logs/failed-logins.log' <<<"$jail")" "fail2ban: it reads the login server's own failed-login file (FAILED_LOGINS_LOG)"
check "$(ok has 'FAILED_LOGINS_LOG=logs/failed-logins.log')" '... the file the login server writes (.env)'
check "$(ok grep -qx 'port = http,https' <<<"$jail")" 'fail2ban: a ban takes the website and the login, never the game ports'
check "$(ok grep -qx 'findtime = 1h' <<<"$jail")" '... 20 failed logins in an hour (the login server makes them wait first)'
check "$(ok grep -qF 'ignoreip = 127.0.0.1/8 ::1 $(cloudflare_ranges' <<<"$jail")" "... never this computer or Cloudflare's ranges"
check "$(ok has 'failregex = ^\s*failed-login <HOST>\s*$')" 'fail2ban: the filter matches only the failed-login lines, from the start of the line'
check "$(ok has 'datepattern = {^LN-BEG}%%Y-%%m-%%d %%H:%%M:%%S')" '... with their date at the start'
check "$(ok bash -c "! grep -qE 'failregex = .*(Failed login|Login refused)' <<<\"\$0\"" "$src")" '... and never the main log'"'"'s text'
# the filter as fail2ban applies it: the date cut off, then the rule on the rest (<HOST> an address)
rule='^\s*failed-login ([0-9a-fA-F:.]+)\s*$'
for line in '2026-10-04 19:14:06 failed-login 203.0.113.7' '2026-10-04 19:14:06 failed-login 2001:db8::7'; do
	check "$(ok grep -qE "$rule" <<<"${line:19}")" "the rule reads '$line'"
done
check "$(ok bash -c "! grep -qE \"\$1\" <<<' x Failed login from [198.51.100.23]: x'" _ "$rule")" "... and not a line made of request text"
check "$(ok has '|| install -o tibiaot -g tibiaot -m 640 /dev/null "$BASE/login-server/logs/failed-logins.log"')" "fail2ban: the file exists before fail2ban starts (a missing one stops the jail)"
check "$(ok has '$BASE/login-server/logs/login-server.txt $BASE/login-server/logs/failed-logins.log {')" 'the login server'"'"'s logs are rotated (4 weeks)'
check "$(ok bash -c "sed -n '/location = \/client-report {/,/}/p' \"\$0\" | grep -q 'access_log off;'" "$INSTALL")" 'nginx: no access log line for a problem report (no sender address kept)'
check "$(ok has 'APT::Periodic::Unattended-Upgrade "1";')" 'security updates every day (unattended-upgrades)'
# shellcheck disable=SC2016 # needrestart's Perl line, matched as it is
check "$(ok has '$nrconf{override_rc}{qr(^tibiaot-canary)} = 0;')" 'needrestart never restarts the game server in the middle of the day'
units="$(sed -n '/tibiaot-canary.service <<EOF/,/^EOF/p; /tibiaot-login.service <<EOF/,/^EOF/p' "$INSTALL")"
check "$(ok test "$(grep -c '^User=tibiaot' <<<"$units")" -eq 2)" 'both services run as tibiaot, not root'
for s in NoNewPrivileges=true PrivateTmp=true ProtectHome=true; do
	check "$(ok test "$(grep -c "^$s" <<<"$units")" -eq 2)" "both services: $s"
done
check "$(ok bash -c "! grep -qiE 'sshd_config|PasswordAuthentication|PermitRootLogin' <<<\"\$0\"" "$src")" "SSH's own settings are not touched (a mistake there locks the owner out: DEPLOY.md has the steps)"
check "$(ok has 'real_ip_header CF-Connecting-IP;')" "nginx: the visitor's real address behind Cloudflare"

if ((failed)); then echo "$failed check(s) failed"; exit 1; fi
echo 'install.sh hardening as intended'
