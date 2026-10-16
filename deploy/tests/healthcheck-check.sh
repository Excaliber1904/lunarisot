#!/usr/bin/env bash
# Runs deploy/linux/healthcheck.sh against fake endpoints: PHP's built-in web server stands in for the website, the
# login server, a staff Discord webhook and the two game ports (one router, by port), stand-ins for mariadb-admin, df,
# systemctl and journalctl, and a made-up /proc. Checks every check's result, "twice in a row", the game ports' grace
# time, one post per problem and one per recovery, several changes in one message, a Discord outage (tried again),
# Canary stopping by itself (one post per crash, none for a normal stop), and no posts without a webhook.
# deploy/tests/healthcheck-check.ps1 runs it.
#   bash healthcheck-check.sh <healthcheck.sh> <php.exe>
set -uo pipefail
HC="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
PHP="$2"
failed=0
check() { if [[ "$1" == 0 ]]; then echo "PASS $2"; else echo "FAIL $2"; failed=$((failed + 1)); fi; }
ok() { "$@" >/dev/null 2>&1 && echo 0 || echo 1; }

T="$(mktemp -d)"
BIN="$T/bin" FLAGS="$T/flags"
mkdir -p "$BIN" "$FLAGS" "$T/proc/4242" "$T/state" "$T/backups" "$T/disk"
PIDS=()
cleanup() { for p in "${PIDS[@]}"; do kill "$p" 2>/dev/null; done; wait 2>/dev/null; rm -rf "$T"; }
trap cleanup EXIT
export FLAGS

# --- one router for every fake endpoint (by port)
cat > "$T/router.php" <<'EOF'
<?php
$flags = getenv('FLAGS_WIN');
switch ((int)$_SERVER['SERVER_PORT']) {
	case 18081: // the website
		http_response_code((int)(@file_get_contents("$flags/web.code") ?: 200));
		echo 'website';
		break;
	case 18082: // the login server
		if (is_file("$flags/login.down")) { http_response_code(500); break; }
		header('Content-Type: application/json');
		echo '{"gamingyoutubestreams":0,"playersonline":3,"twitchstreams":0}';
		break;
	case 18083: // the staff webhook (like Discord: JSON it can't read, or a raw control letter in it, is refused with 400)
		if (is_file("$flags/discord.down")) { http_response_code(500); break; }
		$body = file_get_contents('php://input');
		if (is_file("$flags/discord.refuse") || !is_array(json_decode($body, true))) {
			file_put_contents("$flags/refused.txt", $body . "\n", FILE_APPEND);
			http_response_code(400);
			break;
		}
		file_put_contents("$flags/posts.txt", $body . "\n", FILE_APPEND);
		http_response_code(204);
		break;
	default: // the game ports: anything listening will do
		echo 'game';
}
EOF
export FLAGS_WIN; FLAGS_WIN="$(cygpath -w "$FLAGS")"
ROUTER="$(cygpath -w "$T/router.php")"
serve() { # <port>: start a listener, remember its pid in $T/pid.<port>
	"$PHP" -S "127.0.0.1:$1" "$ROUTER" >/dev/null 2>&1 &
	echo $! > "$T/pid.$1"
	PIDS+=($!)
}
unserve() { kill "$(<"$T/pid.$1")" 2>/dev/null; wait "$(<"$T/pid.$1")" 2>/dev/null; }
# a port another program holds is refused before anything starts: the checks would post to whatever listens there, and
# unserve stops only our own listeners (R1, the beta readiness chat, 2026-10-15; RUNNER-GROUPING.md section 15)
for p in 18081 18082 18083 17171 17172; do
	if "$PHP" -r "exit(@fsockopen('127.0.0.1', $p, \$e, \$s, 0.5) ? 0 : 1);"; then
		echo "FAIL port $p is free (this check talks only to listeners it started: free the port and run it again)"
		exit 1
	fi
done
for p in 18081 18082 18083 17171 17172; do serve "$p"; done
for _ in $(seq 1 50); do curl -s -o /dev/null http://127.0.0.1:18081/ && break; sleep 0.2; done
for p in 18081 18082 18083 17171 17172; do # (a listener that could not take its port has ended)
	if ! kill -0 "$(<"$T/pid.$p")" 2>/dev/null; then echo "FAIL our listener on port $p is running"; exit 1; fi
done

# --- stand-ins
cat > "$BIN/mariadb-admin" <<'EOF'
#!/usr/bin/env bash
[[ -f "$FLAGS/db.down" ]] && exit 1
echo "mysqld is alive"
EOF
cat > "$BIN/df" <<'EOF'
#!/usr/bin/env bash
echo "Filesystem 1024-blocks Used Available Capacity Mounted on"
echo "/dev/vda1 41152736 1000 1000 $(cat "$FLAGS/disk.used" 2>/dev/null || echo 40)% /"
EOF
cat > "$BIN/systemctl" <<'EOF'
#!/usr/bin/env bash
[[ "$*" == *MainPID* ]] && echo 4242
EOF
cat > "$BIN/journalctl" <<'EOF'
#!/usr/bin/env bash
# the lines of $FLAGS/journal.txt ("<epoch> <message>") from --since @X to --until @Y, as -o short-iso prints them
since=0 until=9999999999
while [[ $# -gt 0 ]]; do
	case "$1" in
		--since) since="${2#@}"; shift ;;
		--until) until="${2#@}"; shift ;;
	esac
	shift
done
[[ -f "$FLAGS/journal.txt" ]] || exit 0
while read -r t msg; do
	if ((t >= since && t <= until)); then printf '%s vps1 systemd[1]: %s\n' "$(date -d "@$t" +%Y-%m-%dT%H:%M:%S%z)" "$msg"; fi
done < "$FLAGS/journal.txt"
EOF
chmod +x "$BIN"/*
export PATH="$BIN:$PATH"
printf 'Name:\tcanary\nVmRSS:\t2097152 kB\n' > "$T/proc/4242/status"
printf 'MemTotal:\t8388608 kB\n' > "$T/proc/meminfo"
printf 'time=%s\nresult=ok\ndatabase=canary-x.sql.gz\nsecrets=secrets-x.tar.gz\noffsite=off\n' "$(date +%s)" > "$T/backups/last-backup.status"
printf 'REDUMP identical\nDrill:   OK (the scratch database tibiaot_restore_drill is dropped again)\n' > "$T/backups/restore-drill.log"
cat > "$T/monitor.conf" <<EOF
STAFF_WEBHOOK="http://127.0.0.1:18083/api/webhooks/1/test"
GAME_PORTS="17171 17172"
LOGIN_URL="http://127.0.0.1:18082/login.php"
WEBSITE_URL="http://127.0.0.1:18081/"
DISK_PATHS="$T/disk"
EOF
export TIBIAOT_HEALTH_CONF="$T/monitor.conf" TIBIAOT_HEALTH_STATE="$T/state" TIBIAOT_HEALTH_LOG="$T/health.log" \
	TIBIAOT_SITE_ENV="$T/none.env" TIBIAOT_PROC="$T/proc" TIBIAOT_BACKUP_DIR="$T/backups" TIBIAOT_HEALTH_TEST_WEBHOOK=1
run() { bash "$HC"; }
posts() { if [[ -f "$FLAGS/posts.txt" ]]; then grep -c . "$FLAGS/posts.txt" || true; else echo 0; fi; }
lastpost() { tail -n 1 "$FLAGS/posts.txt" 2>/dev/null; }

# ======================================================================== all well
st="$(bash "$HC" --status)"
while IFS= read -r line; do echo "  $line"; done <<<"$st"
check "$(ok test "$(grep -c '^ok ' <<<"$st")" -eq 10)" '--status: ten checks, all ok (2 ports, login, website, database, disk, memory, backup, drill, Canary not stopping by itself)'
check "$(ok grep -q '^ok     the login server answers (3 players online)' <<<"$st")" 'the login server check reads the players online (cacheinfo)'
check "$(ok grep -q '^ok     Canary uses 2048 MB of 8192 MB (25%)' <<<"$st")" "Canary's memory is read from its process"
run; run
check "$(ok test "$(posts)" -eq 0)" 'nothing is posted while all is well'

# ======================================================================== a game port: the grace time
unserve 17172
run
check "$(ok test "$(posts)" -eq 0 -a -f "$T/state/port_17172.down")" 'a closed game port is not reported at once (a restart takes 1-3 minutes)'
run
check "$(ok test "$(posts)" -eq 0)" '... nor a minute later'
echo $(($(date +%s) - 400)) > "$T/state/port_17172.down"
run
check "$(ok test "$(posts)" -eq 1)" 'closed for longer than the grace time (5 minutes): one post'
check "$(ok grep -q 'Problem: game port 17172 has been closed for 6 minutes' <<<"$(lastpost)")" '... saying which port and for how long'
check "$(ok grep -q '"allowed_mentions":{"parse":\[\]}' <<<"$(lastpost)")" '... with no mentions allowed (nobody is pinged by accident)'
run; run
check "$(ok test "$(posts)" -eq 1)" 'still closed: no second post'
serve 17172
sleep 1
run
check "$(ok test "$(posts)" -eq 2)" 'open again: one more post'
check "$(ok grep -q 'Recovered: game port 17172 accepts connections' <<<"$(lastpost)")" '... saying it recovered'
check "$(ok test ! -e "$T/state/port_17172.down")" '... and the down time is forgotten'
run
check "$(ok test "$(posts)" -eq 2)" 'nothing more after that'

# ======================================================================== the website: twice in a row
echo 500 > "$FLAGS/web.code"
run
check "$(ok test "$(posts)" -eq 2)" 'the website failing once: not posted yet'
run
check "$(ok test "$(posts)" -eq 3)" 'failing twice in a row: one post'
check "$(ok grep -q 'Problem: the website answers 500 instead of 200' <<<"$(lastpost)")" '... with the answer it got'
run
check "$(ok test "$(posts)" -eq 3)" 'still failing: no second post'
echo 200 > "$FLAGS/web.code"
run
check "$(ok grep -q 'Recovered: the website answers 200' <<<"$(lastpost)")" 'back to 200: one recovery post'
echo 500 > "$FLAGS/web.code"; run; echo 200 > "$FLAGS/web.code"; run
check "$(ok test "$(posts)" -eq 4)" 'one failed run between good ones is never posted'

# ======================================================================== two problems in one message
touch "$FLAGS/login.down" "$FLAGS/db.down"
run; run
check "$(ok test "$(posts)" -eq 5)" 'the login server and MariaDB failing together: one message'
check "$(ok bash -c "grep -q 'Problem: the login server does not answer' <<<'$(lastpost)' && grep -q 'Problem: MariaDB does not answer' <<<'$(lastpost)'")" '... naming both'
check "$(ok grep -q '\*\*LunarisOT health\*\*' <<<"$(lastpost)")" '... under the server label'
rm -f "$FLAGS/login.down" "$FLAGS/db.down"
run
check "$(ok test "$(posts)" -eq 6)" 'both back: one recovery message'

# ======================================================================== Discord unreachable: tried again
touch "$FLAGS/discord.down"
echo 503 > "$FLAGS/web.code"
run; run
check "$(ok test "$(posts)" -eq 6)" 'Discord down: nothing arrives'
check "$(ok grep -q 'Discord post failed (500): tried again next minute' "$T/health.log")" '... the log says the post failed'
rm -f "$FLAGS/discord.down"
run
check "$(ok test "$(posts)" -eq 7)" 'Discord back: the problem is posted then'
check "$(ok grep -q 'Problem: the website answers 503' <<<"$(lastpost)")" '... the right problem'
echo 200 > "$FLAGS/web.code"; run

# ======================================================================== memory, disk, backups, the drill
printf 'Name:\tcanary\nVmRSS:\t7600000 kB\n' > "$T/proc/4242/status"
run; run
check "$(ok grep -q 'Problem: Canary uses 7421 MB of 8192 MB (90%), more than 80%' <<<"$(lastpost)")" "Canary's memory above 80% of the machine's: posted"
printf 'Name:\tcanary\nVmRSS:\t2097152 kB\n' > "$T/proc/4242/status"; run
echo 95 > "$FLAGS/disk.used"
run; run
check "$(ok grep -q 'Problem: only 5% of the disk is free' <<<"$(lastpost)")" 'free disk below 10%: posted'
echo 40 > "$FLAGS/disk.used"; run
printf 'time=%s\nresult=partial\noffsite=failed: rclone is not installed\n' "$(date +%s)" > "$T/backups/last-backup.status"
run; run
check "$(ok grep -q "Problem: the last backup ended 'partial' (off-site: failed: rclone is not installed)" <<<"$(lastpost)")" 'a backup without its off-site copy: posted, with the reason'
printf 'time=%s\nresult=ok\noffsite=off\n' "$(date +%s)" > "$T/backups/last-backup.status"; run # recovered first
printf 'time=%s\nresult=ok\noffsite=off\n' "$(($(date +%s) - 30 * 3600))" > "$T/backups/last-backup.status"
run; run
check "$(ok grep -q 'the last backup is 30 hours old' "$FLAGS/posts.txt")" 'no backup for 30 hours: posted'
printf 'time=%s\nresult=ok\noffsite=off\n' "$(date +%s)" > "$T/backups/last-backup.status"; run
printf 'REDUMP different: 3 lines differ\nDrill:   FAILED (the restored database does not give back the same SQL)\n' > "$T/backups/restore-drill.log"
run; run
check "$(ok grep -q 'Problem: the last restore drill did not pass: Drill:   FAILED' <<<"$(lastpost)")" 'a failed restore drill: posted'
printf 'Drill:   OK\n' > "$T/backups/restore-drill.log"; run

# ======================================================================== Canary stopping by itself (systemd restarts it)
J="$FLAGS/journal.txt"
now=$(date +%s)
echo $((now - 120)) > "$T/state/journal.since"
echo "$((now - 100)) tibiaot-canary.service: Deactivated successfully." >> "$J"
n="$(posts)"
run
check "$(ok test "$(posts)" -eq "$n")" 'a normal stop (the server save, systemctl stop): nothing is posted'
echo $((now - 60)) > "$T/state/journal.since"
echo "$((now - 30)) tibiaot-canary.service: Main process exited, code=killed, status=11/SEGV" >> "$J"
echo "$((now - 30)) tibiaot-canary.service: Failed with result 'signal'." >> "$J"
run
check "$(ok test "$(posts)" -eq $((n + 1)))" 'a crash (systemd started it again at once, the ports never closed for long): one post'
check "$(ok grep -q "Problem: Canary stopped by itself at $(date -d "@$((now - 30))" +%H:%M) (code=killed, status=11/SEGV); systemd started it again" <<<"$(lastpost)")" '... with the time and how it ended'
run; run
check "$(ok test "$(posts)" -eq $((n + 1)))" '... posted once, not every minute'
touch "$FLAGS/discord.down"
now=$(date +%s)
echo $((now - 10)) > "$T/state/journal.since"
echo "$((now - 5)) tibiaot-canary.service: A process of this unit has been killed by the OOM killer." >> "$J"
echo "$((now - 5)) tibiaot-canary.service: Failed with result 'oom-kill'." >> "$J"
run
check "$(ok test "$(posts)" -eq $((n + 1)))" 'killed for memory while Discord is down: nothing arrives yet'
rm -f "$FLAGS/discord.down"
run
check "$(ok grep -q 'Problem: Canary stopped by itself at .* (killed by the out-of-memory killer)' <<<"$(lastpost)")" '... Discord back: posted then, with the reason'
run
check "$(ok test "$(posts)" -eq $((n + 2)))" '... once'
st="$(bash "$HC" --status)"
check "$(ok grep -q '^fail   Canary stopped by itself 2 time(s) in the last 24 hours (the last at .* (killed by the out-of-memory killer))' <<<"$st")" "--status counts the last 24 hours' stops"
check "$(ok test "$(posts)" -eq $((n + 2)))" '... and posts nothing'
rm -f "$J"

# ======================================================================== the Lunaris Client's problem reports
RD="$T/reports"
mkdir -p "$RD"
export TIBIAOT_REPORTS_DIR="$RD"
IDX="$RD/index-$(date -u +%Y-%m).tsv"
iso() { date -u -d "@$1" '+%Y-%m-%dT%H:%M:%SZ'; }
report() { # <seconds from now> <number> <kind> <signature> <place>
	printf '%s\t%s\t%s\t2026-10-04 abc123\t%s\t%s\twords\n' "$(iso $(($(date +%s) + $1)))" "$2" "$3" "$4" "$5" >> "$IDX"
}
n="$(posts)"
report -3600 LR-AAAAAA crash crash-aaaaaaaaaa 'LunarisClient.exe+0x10'
run
check "$(ok test "$(posts)" -eq "$n" -a -f "$T/state/reports.last")" 'reports: the first run posts nothing from before it'
report 5 LR-BBBBBB crash crash-bbbbbbbbbb 'LunarisClient.exe+0x20'
run
check "$(ok test "$(posts)" -eq $((n + 1)))" 'reports: a new kind of crash is posted at once'
check "$(ok grep -q 'New kind of client crash: report LR-BBBBBB, build 2026-10-04 abc123, at LunarisClient.exe+0x20' <<<"$(lastpost)")" '... with its number, build and place'
run
check "$(ok test "$(posts)" -eq $((n + 1)))" '... once'
report 6 LR-CCCCCC crash crash-bbbbbbbbbb 'LunarisClient.exe+0x20'
report 7 LR-DDDDDD problem problem ''
report 8 LR-EEEEEE closed closed ''
run
check "$(ok test "$(posts)" -eq $((n + 1)))" 'reports: the same kind again, a problem report, a close: no post (the day count has them)'
touch "$FLAGS/discord.down"
report 9 LR-FFFFFF crash crash-ffffffffff 'ntdll.dll+0x30'
run
check "$(ok test "$(posts)" -eq $((n + 1)))" 'reports: a new kind while Discord is down: nothing arrives yet'
rm -f "$FLAGS/discord.down"
run
check "$(ok grep -q 'report LR-FFFFFF.*at ntdll.dll+0x30' <<<"$(lastpost)")" '... Discord back: posted then'
run
check "$(ok test "$(posts)" -eq $((n + 2)))" '... once'
echo $(($(date +%s) - 90000)) > "$T/state/reports.day"
run
check "$(ok bash -c "grep -q 'Client reports in the last 24 hours: 6 (' <<<'$(lastpost)' && grep -q 'crash 4' <<<'$(lastpost)' && grep -q 'problem 1' <<<'$(lastpost)' && grep -q 'closed 1' <<<'$(lastpost)'")" 'reports: once every 24 hours, the day'"'"'s count by kind'
run
check "$(ok test "$(posts)" -eq $((n + 3)))" '... not again for 24 hours'
st="$(bash "$HC" --status)"
check "$(ok grep -q '^ok     client reports: 6 in the last 24 hours' <<<"$st")" 'reports: --status counts them'
# security review 2026-10-04: a report's text can't break the post (a control letter, an empty column)
n="$(posts)"
printf '%s\tLR-KKKKKK\tcrash\t2026-10-04 abc123\tcrash-kkkkkkkkkk\t\033]8;;https://evil.example\007x\t-\n' "$(iso $(($(date +%s) + 10)))" >> "$IDX"
run
check "$(ok test "$(posts)" -eq $((n + 1)))" 'reports: a control letter in a report'"'"'s place still makes a post Discord takes'
check "$(ok bash -c "! grep -q \$'\\033' \"\$0\"" "$FLAGS/posts.txt")" '... and no control letter reaches Discord'
printf '%s\tLR-GGGGGG\tcrash\t\tcrash-gggggggggg\tLunarisClient.exe+0x77\t-\n' "$(iso $(($(date +%s) + 11)))" >> "$IDX"
run
check "$(ok grep -q 'report LR-GGGGGG, build unknown, at LunarisClient.exe+0x77' <<<"$(lastpost)")" 'reports: an empty build column stays a column'
for i in 1 2 3 4 5 6 7; do report $((11 + i)) "LR-HHHHH$i" crash "crash-hhhhhhhhh$i" "LunarisClient.exe+0x$i"; done
run
check "$(ok test "$(posts)" -eq $((n + 3)))" 'reports: seven new kinds at once: one post'
check "$(ok bash -c "test \$(grep -o 'New kind of client crash' <<<\"\$0\" | wc -l) -eq 5 && grep -q 'and 2 more new kinds of client crash' <<<\"\$0\"" "$(lastpost)")" '... naming five, counting the rest'
touch "$FLAGS/discord.refuse"
report 20 LR-JJJJJJ crash crash-jjjjjjjjjj 'LunarisClient.exe+0x99'
run
check "$(ok grep -q 'Discord refused the post (400): not tried again' "$T/health.log")" 'reports: a post Discord refuses is logged'
refused="$(grep -c . "$FLAGS/refused.txt")"
run
check "$(ok test "$(grep -c . "$FLAGS/refused.txt")" -eq "$refused")" '... and not sent again every minute (later alerts are not held back)'
rm -f "$FLAGS/discord.refuse"
unset TIBIAOT_REPORTS_DIR

# ======================================================================== without a webhook, and with a wrong one
n="$(posts)"
sed -i 's|^STAFF_WEBHOOK=.*|STAFF_WEBHOOK=""|' "$T/monitor.conf"
echo 500 > "$FLAGS/web.code"; run; run; run
check "$(ok test "$(posts)" -eq "$n")" 'no webhook set: nothing is posted'
check "$(ok test "$(grep -c 'Problem: the website answers 500' "$T/health.log")" -ge 1)" '... the problem is still logged'
logged="$(grep -c 'Problem: the website answers 500' "$T/health.log")"
run
check "$(ok test "$(grep -c 'Problem: the website answers 500' "$T/health.log")" -eq "$logged")" '... once, not every minute'
echo 200 > "$FLAGS/web.code"; run
sed -i 's|^STAFF_WEBHOOK=.*|STAFF_WEBHOOK="https://example.com/hook"|' "$T/monitor.conf"
echo 500 > "$FLAGS/web.code"
TIBIAOT_HEALTH_TEST_WEBHOOK="" bash "$HC"; TIBIAOT_HEALTH_TEST_WEBHOOK="" bash "$HC"
check "$(ok grep -q 'is not a Discord webhook address: nothing posted' "$T/health.log")" 'a webhook that is not Discord: refused and logged'
check "$(ok bash -c "! grep -v '^[[:space:]]*#' '$HC' | grep -qi 'discordWebhookURL\|config.lua'")" "it never reads Canary's public discordWebhookURL (config.lua)"

if ((failed)); then echo "$failed check(s) failed"; exit 1; fi
echo 'healthcheck.sh works as intended'
