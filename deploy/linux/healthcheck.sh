#!/usr/bin/env bash
# TibiaOT health check, every minute from cron (install.sh writes /etc/cron.d/tibiaot):
#   the game ports 7171 and 7172 accept connections, the login server answers (its "cacheinfo" request: it reads the
#   database, nobody logs in), the website answers 200, MariaDB answers, enough free disk, Canary's memory, the last
#   backup and the last restore drill; and Canary stopping by itself (a crash, the out-of-memory killer: systemd's
#   journal), which is posted once per stop even though systemd starts it again within seconds. The Lunaris Client's
#   problem reports too: a new kind of crash at once, a count of the day's reports once every 24 hours.
# A check that fails twice in a row posts ONCE to the STAFF Discord webhook in /etc/tibiaot/monitor.conf (made once by
# install.sh and never overwritten; empty = nothing is posted, changes are still logged; never Canary's public
# discordWebhookURL), and once more when it recovers. The game ports count as failed only after being closed for
# GAME_GRACE_SECONDS (a restart or the 06:00 server save takes 1-3 minutes), so a crash that doesn't come back, a crash
# loop or a hang is reported, a normal restart is not. If Discord can't be reached the post is tried again next minute;
# a post Discord refuses (4xx other than 429) is logged and not tried again, so it never holds back later alerts.
# Every change is logged to /var/log/tibiaot-health.log.
#   healthcheck.sh            one run (cron)
#   healthcheck.sh --status   prints every check now (`tibiaot health`); posts nothing, changes nothing
# Test overrides (deploy/tests/healthcheck-check.ps1): TIBIAOT_HEALTH_CONF, TIBIAOT_HEALTH_STATE, TIBIAOT_HEALTH_LOG,
# TIBIAOT_SITE_ENV, TIBIAOT_PROC, TIBIAOT_BACKUP_DIR, TIBIAOT_REPORTS_DIR.
set -uo pipefail # no -e: one failing check must not stop the others

MODE=run
case "${1:-}" in
	"") ;;
	--status) MODE=status ;;
	*) echo "usage: healthcheck.sh [--status]" >&2; exit 2 ;;
esac

CONF="${TIBIAOT_HEALTH_CONF:-/etc/tibiaot/monitor.conf}"
STATE="${TIBIAOT_HEALTH_STATE:-/var/lib/tibiaot-health}"
LOG="${TIBIAOT_HEALTH_LOG:-/var/log/tibiaot-health.log}"
SITE_ENV="${TIBIAOT_SITE_ENV:-/etc/tibiaot/site.env}"
PROC="${TIBIAOT_PROC:-/proc}"
BACKUPS="${TIBIAOT_BACKUP_DIR:-/opt/tibiaot/backups}"

# Settings (monitor.conf may change any of them)
STAFF_WEBHOOK=""
SERVER_LABEL="LunarisOT"
DISK_MIN_FREE_PERCENT=10
CANARY_MAX_MEMORY_PERCENT=80
GAME_GRACE_SECONDS=300
BACKUP_MAX_AGE_HOURS=26
GAME_PORTS="7171 7172"
LOGIN_URL="http://127.0.0.1:8088/login.php"
WEBSITE_URL="" # empty: http://<DOMAIN>/ from site.env, asked on this machine (redirects to HTTPS followed)
DISK_PATHS="/ /opt/tibiaot"
REPORTS_DIR="/opt/tibiaot/login-server/reports" # the Lunaris Client's problem reports (the login server's REPORTS_DIR)
DOMAIN=""
# shellcheck source=/dev/null
[[ -r "$SITE_ENV" ]] && . "$SITE_ENV"
# shellcheck source=/dev/null
[[ -r "$CONF" ]] && . "$CONF"

mkdir -p "$STATE"
if [[ "$MODE" == run ]] && command -v flock >/dev/null; then
	exec 9> "$STATE/lock"
	flock -n 9 || exit 0 # the previous minute's run is still busy
fi
NOW="$(date +%s)"
declare -A result=() detail=()
ORDER=()
set_check() { # <key> <ok|fail|wait|skip> <detail>
	[[ -n "${result[$1]+x}" ]] || ORDER+=("$1")
	result["$1"]="$2"
	detail["$1"]="$3"
}
port_open() { timeout 3 bash -c "exec 3<>/dev/tcp/127.0.0.1/$1" 2>/dev/null; }

# --- the game ports: failed only after being closed for the grace time
for p in $GAME_PORTS; do
	key="port_$p"
	if port_open "$p"; then
		[[ "$MODE" == run ]] && rm -f "$STATE/$key.down"
		set_check "$key" ok "game port $p accepts connections"
	else
		since="$NOW"
		[[ -f "$STATE/$key.down" ]] && since="$(<"$STATE/$key.down")"
		[[ "$MODE" == run && ! -f "$STATE/$key.down" ]] && echo "$NOW" > "$STATE/$key.down"
		down=$((NOW - since))
		if ((down >= GAME_GRACE_SECONDS)); then
			set_check "$key" fail "game port $p has been closed for $((down / 60)) minutes (since $(date -d "@$since" +%H:%M))"
		else
			set_check "$key" wait "game port $p closed for ${down} s (a restart takes 1-3 minutes)"
		fi
	fi
done

# --- the login server (the client's login webservice), end to end: it reads the players online from the database
reply="$(curl -s -m 5 -X POST -H 'Content-Type: application/json' --data '{"type":"cacheinfo"}' "$LOGIN_URL" 2>/dev/null || true)"
if [[ "$reply" == *'"playersonline"'* ]]; then
	online="$(sed -n 's/.*"playersonline":\([0-9]*\).*/\1/p' <<<"$reply")"
	set_check login ok "the login server answers (${online:-?} players online)"
else
	set_check login fail "the login server does not answer (${LOGIN_URL})"
fi

# --- the website
url="$WEBSITE_URL"
resolve=()
if [[ -z "$url" && -n "$DOMAIN" ]]; then
	url="http://$DOMAIN/"
	resolve=(--resolve "$DOMAIN:80:127.0.0.1" --resolve "$DOMAIN:443:127.0.0.1")
fi
if [[ -n "$url" ]]; then
	code="$(curl -s -o /dev/null -m 15 -L --max-redirs 3 -w '%{http_code}' "${resolve[@]}" "$url" 2>/dev/null || true)"
	if [[ "$code" == 200 ]]; then
		set_check website ok "the website answers 200"
	else
		set_check website fail "the website answers ${code:-nothing} instead of 200"
	fi
else
	set_check website skip "no domain known (site.env)"
fi

# --- MariaDB
if mariadb-admin --connect-timeout=5 ping >/dev/null 2>&1; then
	set_check database ok "MariaDB answers"
else
	set_check database fail "MariaDB does not answer"
fi

# --- disk space (each filesystem once: / and /opt/tibiaot are usually the same disk)
declare -A seen_fs=()
for d in $DISK_PATHS; do
	[[ -d "$d" ]] || continue
	fs="" used=""
	read -r fs used < <(df -P "$d" 2>/dev/null | awk 'NR == 2 {sub(/%/, "", $5); print $1, $5}')
	[[ "${used:-}" =~ ^[0-9]+$ && -z "${seen_fs[$fs]+x}" ]] || continue
	seen_fs["$fs"]=1
	key="disk_${d//[^A-Za-z0-9]/_}"
	if ((100 - used < DISK_MIN_FREE_PERCENT)); then
		set_check "$key" fail "only $((100 - used))% of the disk is free at $d (the warning starts below ${DISK_MIN_FREE_PERCENT}%)"
	else
		set_check "$key" ok "$((100 - used))% free at $d"
	fi
done

# --- Canary's memory (when it runs: a stopped game server is the ports' check)
pid="$(systemctl show -p MainPID --value tibiaot-canary 2>/dev/null || true)"
if [[ "$pid" =~ ^[1-9][0-9]*$ && -r "$PROC/$pid/status" && -r "$PROC/meminfo" ]]; then
	rss="$(awk '/^VmRSS:/ {print $2}' "$PROC/$pid/status")"
	total="$(awk '/^MemTotal:/ {print $2}' "$PROC/meminfo")"
	if [[ "$rss" =~ ^[0-9]+$ && "$total" =~ ^[1-9][0-9]*$ ]]; then
		pct=$((rss * 100 / total))
		text="Canary uses $((rss / 1024)) MB of $((total / 1024)) MB ($pct%)"
		if ((pct > CANARY_MAX_MEMORY_PERCENT)); then
			set_check memory fail "$text, more than ${CANARY_MAX_MEMORY_PERCENT}%"
		else
			set_check memory ok "$text"
		fi
	fi
fi

# --- the last backup and the last restore drill
if [[ -r "$BACKUPS/last-backup.status" ]]; then
	b_time="$(sed -n 's/^time=//p' "$BACKUPS/last-backup.status")"
	b_result="$(sed -n 's/^result=//p' "$BACKUPS/last-backup.status")"
	b_offsite="$(sed -n 's/^offsite=//p' "$BACKUPS/last-backup.status")"
	age=$(((NOW - ${b_time:-0}) / 3600))
	if [[ "$b_result" != ok ]]; then
		set_check backup fail "the last backup ended '$b_result' (off-site: ${b_offsite:-?}); see /opt/tibiaot/backups"
	elif ((age >= BACKUP_MAX_AGE_HOURS)); then
		set_check backup fail "the last backup is $age hours old"
	else
		set_check backup ok "the last backup is ${age} h old (off-site: ${b_offsite:-?})"
	fi
fi
if [[ -s "$BACKUPS/restore-drill.log" ]]; then
	last="$(tail -n 1 "$BACKUPS/restore-drill.log")"
	if [[ "$last" == "Drill:   OK"* ]]; then
		set_check drill ok "the last restore drill passed"
	else
		set_check drill fail "the last restore drill did not pass: ${last:0:150}"
	fi
fi

# --- Canary stopping by itself: systemd starts it again within seconds (Restart=always), so the game ports are back
# before their grace time ends and only the journal tells. A normal stop (the 06:00 server save, systemctl stop) ends
# with exit 0 and writes no "Failed with result" line; a crash, the out-of-memory killer or a hang killed by systemd do.
canary_stops() { # <since epoch>: "<HH:MM> (<why>)" for each unexpected stop of tibiaot-canary from then until $NOW
	journalctl -u tibiaot-canary --since "@$1" --until "@$NOW" -o short-iso --no-pager -q 2>/dev/null | awk '
		{ t = substr($1, 12, 5) }
		/Main process exited, / { w = $0; sub(/.*Main process exited, /, "", w); why = w; next }
		/killed by the OOM killer/ { why = "killed by the out-of-memory killer"; next }
		/Failed with result / {
			r = $0; sub(/.*Failed with result /, "", r); sub(/\.$/, "", r)
			print t " (" (why != "" ? why : "result " r) ")"; why = ""
		}'
}
stops=()
if command -v journalctl >/dev/null; then
	if [[ "$MODE" == status ]]; then
		mapfile -t stops < <(canary_stops $((NOW - 86400)))
		if ((${#stops[@]})); then
			set_check canary_stops fail "Canary stopped by itself ${#stops[@]} time(s) in the last 24 hours (the last at ${stops[-1]})"
		else
			set_check canary_stops ok "Canary has not stopped by itself in the last 24 hours"
		fi
	else
		since="$(cat "$STATE/journal.since" 2>/dev/null || true)"
		[[ "$since" =~ ^[0-9]+$ ]] || since="$NOW" # the first run reports nothing from before it
		mapfile -t stops < <(canary_stops "$since")
	fi
fi

# --- the Lunaris Client's problem reports (client launch chat, 2026-10-04; deploy/PLAYER-REPORTS.md): a crash of a kind
# not seen before is posted at once with its report number, build and place (where acting on it starts); once every 24
# hours one line counts the day's reports. The login server keeps them (index-<month>.tsv: time, number, kind, build,
# signature, place, words). The first run posts nothing from before it.
REPORTS_DIR="${TIBIAOT_REPORTS_DIR:-$REPORTS_DIR}"
report_lines=() reports_newest="" reports_day_due=0
rm -f "$STATE/reports.seen.pending"
if [[ -d "$REPORTS_DIR" ]]; then
	if [[ "$MODE" == status ]]; then
		since="$(date -u -d "@$((NOW - 86400))" '+%Y-%m-%dT%H:%M:%SZ')"
		counts="$(cat "$REPORTS_DIR"/index-*.tsv 2>/dev/null | awk -F'\t' -v s="$since" '$1 > s { n[$3]++; t++ } END { out = (t ? t : 0) " in the last 24 hours"; for (k in n) out = out ", " k " " n[k]; print out }')"
		set_check reports ok "client reports: $counts"
	elif [[ ! -f "$STATE/reports.last" ]]; then
		date -u -d "@$NOW" '+%Y-%m-%dT%H:%M:%SZ' > "$STATE/reports.last"
		echo "$NOW" > "$STATE/reports.day"
		touch "$STATE/reports.seen"
	else
		last="$(<"$STATE/reports.last")"
		reports_newest="$last"
		touch "$STATE/reports.seen"
		# (the tabs become \037 so an empty column stays a column: read merges tabs in a row; "-" is an empty column too)
		new_kinds=0
		while IFS=$'\037' read -r time id kind build signature where _; do
			[[ "$time" > "$last" ]] || continue
			[[ "$time" > "$reports_newest" ]] && reports_newest="$time"
			if [[ "$kind" == crash ]] && ! grep -qxF "$signature" "$STATE/reports.seen" "$STATE/reports.seen.pending" 2>/dev/null; then
				echo "$signature" >> "$STATE/reports.seen.pending"
				new_kinds=$((new_kinds + 1))
				[[ "$build" == - || -z "$build" ]] && build="unknown"
				[[ "$where" == - ]] && where=""
				# at most 5 named in one post (anyone can send reports: a flood of made-up kinds stays one short post)
				((new_kinds <= 5)) && report_lines+=("New kind of client crash: report $id, build $build, at ${where:-an unknown place} (deploy\\ltc\\reports.ps1 -Show $id)")
			fi
		done < <(cat "$REPORTS_DIR"/index-*.tsv 2>/dev/null | LC_ALL=C sort | tr '\t' '\037')
		((new_kinds > 5)) && report_lines+=("... and $((new_kinds - 5)) more new kinds of client crash (deploy\\ltc\\reports.ps1 for the summary)")
		day_last="$(cat "$STATE/reports.day" 2>/dev/null || echo 0)"
		[[ "$day_last" =~ ^[0-9]+$ ]] || day_last=0
		if ((NOW - day_last >= 86400)); then
			reports_day_due=1
			since="$(date -u -d "@$((NOW - 86400))" '+%Y-%m-%dT%H:%M:%SZ')"
			counts="$(cat "$REPORTS_DIR"/index-*.tsv 2>/dev/null | awk -F'\t' -v s="$since" '$1 > s { n[$3]++; t++ } END { if (t) { out = t " (" ; sep = ""; for (k in n) { out = out sep k " " n[k]; sep = ", " } print out ")" } }')"
			[[ -n "$counts" ]] && report_lines+=("Client reports in the last 24 hours: $counts (deploy\\ltc\\reports.ps1 for the summary)")
		fi
	fi
fi
# (the reports' state moves on once what they bring is posted, or when nothing is to be posted)
reports_done() {
	if [[ -n "$reports_newest" ]]; then echo "$reports_newest" > "$STATE/reports.last"; fi
	if [[ -f "$STATE/reports.seen.pending" ]]; then cat "$STATE/reports.seen.pending" >> "$STATE/reports.seen"; rm -f "$STATE/reports.seen.pending"; fi
	if ((reports_day_due)); then echo "$NOW" > "$STATE/reports.day"; fi
}

if [[ "$MODE" == status ]]; then
	for k in "${ORDER[@]}"; do printf '%-6s %s\n' "${result[$k]}" "${detail[$k]}"; done
	exit 0
fi

# --- changes: a problem after two failed runs in a row (the game ports: after their grace time), a recovery once
problems=() recoveries=() p_keys=() r_keys=()
for k in "${ORDER[@]}"; do
	case "${result[$k]}" in
		ok)
			if [[ -f "$STATE/$k.alerted" ]]; then
				recoveries+=("Recovered: ${detail[$k]}")
				r_keys+=("$k")
			fi
			rm -f "$STATE/$k.fails"
			;;
		fail)
			n=1
			[[ -f "$STATE/$k.fails" ]] && n=$(($(<"$STATE/$k.fails") + 1))
			echo "$n" > "$STATE/$k.fails"
			if [[ ! -f "$STATE/$k.alerted" ]] && { ((n >= 2)) || [[ "$k" == port_* ]]; }; then
				problems+=("Problem: ${detail[$k]}")
				p_keys+=("$k")
			fi
			;;
	esac
done
# each unexpected stop is posted once (the journal is read again from where the last posted run ended)
for s in "${stops[@]}"; do
	problems+=("Problem: Canary stopped by itself at $s; systemd started it again (details: sudo journalctl -u tibiaot-canary -n 200)")
done
for line in "${report_lines[@]}"; do problems+=("$line"); done
if ((${#problems[@]} + ${#recoveries[@]} == 0)); then
	echo "$NOW" > "$STATE/journal.since"
	reports_done
	exit 0
fi

host="$(hostname 2>/dev/null || echo server)"
log() { printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$LOG"; }
for line in "${problems[@]}" "${recoveries[@]}"; do log "$line"; done
posted=1
if [[ -n "$STAFF_WEBHOOK" ]]; then
	if [[ "$STAFF_WEBHOOK" =~ ^https://(discord\.com|discordapp\.com|ptb\.discord\.com|canary\.discord\.com)/api/webhooks/[0-9]+/[A-Za-z0-9_-]+$ || -n "${TIBIAOT_HEALTH_TEST_WEBHOOK:-}" ]]; then
		text="**$SERVER_LABEL health** ($host)"
		for line in "${problems[@]}" "${recoveries[@]}"; do text+=$'\n'"$line"; done
		# printable ASCII and newlines only, cut BEFORE it is escaped (security review, 2026-10-04: a control letter from a
		# report, or a cut inside an escape, made the JSON invalid; Discord refused it, and every later alert waited
		# behind it for good)
		text="$(printf '%s' "$text" | LC_ALL=C tr -cd '\n\040-\176' | head -c 1900)"
		json="$(printf '%s' "$text" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | awk 'BEGIN { ORS = "" } { if (NR > 1) print "\\n"; print }')"
		code="$(curl -s -o /dev/null -m 10 -w '%{http_code}' -H 'Content-Type: application/json' \
			--data "{\"content\":\"$json\",\"allowed_mentions\":{\"parse\":[]}}" "$STAFF_WEBHOOK" 2>/dev/null || true)"
		if [[ "$code" == 4?? && "$code" != 429 ]]; then
			# Discord refuses this post as it is (or the webhook is gone): sending it again every minute would hold back
			# every later alert, so it is only logged
			log "Discord refused the post ($code): not tried again (check STAFF_WEBHOOK in $CONF if this repeats)"
		elif [[ "$code" != 2?? ]]; then
			posted=0
			log "Discord post failed ($code): tried again next minute"
		fi
	else
		log "STAFF_WEBHOOK in $CONF is not a Discord webhook address: nothing posted"
	fi
fi
if ((posted)); then
	for k in "${p_keys[@]}"; do touch "$STATE/$k.alerted"; done
	for k in "${r_keys[@]}"; do rm -f "$STATE/$k.alerted"; done
	echo "$NOW" > "$STATE/journal.since"
	reports_done
fi
