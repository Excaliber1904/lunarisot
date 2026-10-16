#!/usr/bin/env bash
# Sol T3-01: full restore entry point, synthetic SQL and stand-ins only; no service or DB access.
# Usage: bash deploy/tests/sol_t3_restore_services.sh <restore.sh>
# Run by deploy/tests/sol-t3-ops-check.ps1 (in tools-suite.ps1). Brought in by the Sol steward chat for T3 (2026-10-16):
# its temp folder under $TMPDIR, and the steward's checks after "The steward's checks" (every start tried; what a failed
# stop left stopped; then the three adversarial reviews': one restore at a time, cron's running jobs, PHP-FPM by its name
# and every running one, a service running again, Canary's stop result, a restore that did not finish, signals).
# Quoted checks are evaluated by check(); rc is read by those expressions.
# shellcheck disable=SC2016,SC2034
set -euo pipefail
RESTORE="$(realpath "${1:?give restore.sh}")"
T="$(mktemp -d "${TMPDIR:-/tmp}/sol-t3-services.XXXXXX")"
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/tmp" "$T/backups"
export TMPDIR="$T/tmp" CALLS="$T/calls" TIBIAOT_ROOT="$T/root"
export TIBIAOT_BACKUP_DIR="$T/backups" TIBIAOT_DB_NAME=canary TIBIAOT_SKIP_ROOT_CHECK=1
# Bundle packaging normalizes CRLF; reproduce that without running a build.
sed 's/\r$//' "$RESTORE" > "$T/restore.sh"

cat > "$T/bin/systemctl" <<'EOF'
#!/usr/bin/env bash
printf 'systemctl %s\n' "$*" >> "$CALLS"
[[ -z "${T_PIDFILE:-}" ]] || echo "$$" > "$T_PIDFILE"
# a slow call (a game server saving while it stops), to be cut short by a signal as Ctrl-C ends systemctl
if [[ "$*" == "${SLOW_CALL:-}" || "$*" == "${SLOW_CALL2:-}" ]]; then sleep "${SLOW_SECONDS:-2}"; fi
[[ "$*" != "${FAIL_SERVICE:-}" ]] || exit 71
case "$1" in
    list-units)
        [[ "${FAIL_LIST:-0}" == 0 ]] || exit 1
        [[ -z "${FAIL_LIST_AFTER_DUMP:-}" || ! -e "${T_FPMFLAG:-/nonexistent}" ]] || exit 1
        # as systemd prints it: without --plain a failed unit's line starts with a status mark (FPM_MARK)
        mark=''
        [[ " $* " == *' --plain '* ]] || mark="${FPM_MARK:-}"
        state="${FPM_STATE:-active}"
        [[ -z "${T_FPMFLAG:-}" || ! -e "$T_FPMFLAG" ]] || state=active # started by someone since the dump
        echo "${mark}php8.3-fpm.service loaded $state running PHP-FPM"
        [[ -z "${FPM_SECOND:-}" ]] || echo "$FPM_SECOND loaded active running PHP-FPM"
        ;;
    is-active)
        unit="${*: -1}" # (the unit is the last word: is-active --quiet <unit> too)
        if [[ "$unit" == "${UP_SERVICE:-}" || ( "$unit" == "${UP_AFTER_IMPORT:-}" && -e "${T_UPFLAG:-/nonexistent}" ) ]]; then
            echo active
        else
            echo inactive
            exit 3
        fi
        ;;
    show) echo "${CANARY_RESULT:-success}" ;;
esac
exit 0
EOF
cat > "$T/bin/flock" <<'EOF'
#!/usr/bin/env bash
printf 'flock %s\n' "$*" >> "$CALLS"
[[ "${FLOCK_BUSY:-0}" == 0 ]]
EOF
cat > "$T/bin/mariadb-dump" <<'EOF'
#!/usr/bin/env bash
echo dump >> "$CALLS"
[[ -z "${T_FPMFLAG:-}" ]] || : > "$T_FPMFLAG"
printf 'CREATE TABLE `accounts` (`id` int);\nCREATE TABLE `players` (`id` int);\n'
if [[ -n "${DUMP_SLEEP:-}" ]]; then echo "$$" > "$T_PIDFILE"; sleep "$DUMP_SLEEP"; fi
[[ "${FAIL_DUMP:-0}" == 0 ]] || exit 72
printf -- '-- Dump completed on synthetic-date\n'
EOF
cat > "$T/bin/mariadb" <<'EOF'
#!/usr/bin/env bash
query='' previous=''
for arg in "$@"; do
    [[ "$previous" != -e ]] || query="$arg"
    previous="$arg"
done
if [[ -n "$query" ]]; then
    printf 'sql %s\n' "$query" >> "$CALLS"
    case "$query" in
        *table_name*) echo 0 ;;
        *information_schema.tables*) echo 2 ;;
    esac
else
    cat > /dev/null
    echo import >> "$CALLS"
    [[ -z "${IMPORT_SLEEP:-}" ]] || sleep "$IMPORT_SLEEP"
    [[ -z "${UP_AFTER_IMPORT:-}" ]] || : > "$T_UPFLAG"
    [[ "${FAIL_IMPORT:-0}" == 0 ]] || exit 75
fi
EOF
chmod +x "$T/bin/"*
export PATH="$T/bin:$PATH"
printf 'CREATE TABLE `accounts` (`id` int);\nCREATE TABLE `players` (`id` int);\n-- Dump completed on synthetic-date\n' | gzip > "$T/input.sql.gz"

fails=0 checks=0
check() {
    checks=$((checks + 1))
    if eval "$2"; then echo "PASS $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi
}
run() {
    : > "$CALLS"
    rc=0
    bash "$T/restore.sh" --yes "$T/input.sql.gz" > "$T/out" 2>&1 || rc=$?
}

# Control reaches the actual drop/import/end-sessions/restart path.
run
check 'normal restore succeeds' '[[ $rc == 0 ]] && grep -q "^Done\." "$T/out"'
check 'normal restore stops all writers before its safety dump' '[[ $(grep -n "^dump$" "$CALLS" | cut -d: -f1) -gt $(grep -n "^systemctl stop php8.3-fpm.service$" "$CALLS" | cut -d: -f1) ]]'
check 'normal restore imports and restarts cron' 'grep -qx import "$CALLS" && grep -qx "systemctl start cron" "$CALLS"'

for service in cron tibiaot-canary tibiaot-login php8.3-fpm.service; do
    export FAIL_SERVICE="stop $service"
    run
    check "failed stop $service aborts" '[[ $rc != 0 ]]'
    check "failed stop $service never dumps or replaces the database" '! grep -Eq "^dump$|^import$|DROP DATABASE" "$CALLS"'
    check "failed stop $service names the failed operation" 'grep -qF "ERROR: systemctl $FAIL_SERVICE failed" "$T/out"'
    check "failed stop $service never starts services or claims success" '! grep -q "^systemctl start " "$CALLS" && ! grep -q "^Done\." "$T/out"'
done
unset FAIL_SERVICE

for service in php8.3-fpm.service tibiaot-login tibiaot-canary cron; do
    export FAIL_SERVICE="start $service"
    run
    check "failed start $service aborts without Done" '[[ $rc != 0 ]] && ! grep -q "^Done\." "$T/out"'
    check "failed start $service names the failed operation" 'grep -qF "ERROR: systemctl $FAIL_SERVICE failed" "$T/out"'
done
unset FAIL_SERVICE

export FAIL_DUMP=1
run
check 'failed safety dump still restarts all services' '[[ $rc != 0 ]] && [[ $(grep -c "^systemctl start " "$CALLS") == 4 ]]'
check 'failed safety dump never replaces the database' '! grep -Eq "^import$|DROP DATABASE" "$CALLS"'
export FAIL_SERVICE='start tibiaot-login'
run
check 'failed recovery restart reports its failure' '[[ $rc != 0 ]] && grep -qF "ERROR: systemctl start tibiaot-login failed" "$T/out"'
check 'failed recovery restart never claims everything started' '! grep -q "everything was started again" "$T/out"'
check 'failed recovery restart still says nothing was changed' 'grep -q "nothing was changed" "$T/out"'
unset FAIL_DUMP

# The steward's checks: one service that does not start keeps none of the others down, and a failed stop says what the
# restore already stopped
export FAIL_SERVICE='start php8.3-fpm.service'
run
check 'failed start of the first service still starts the other three' '[[ $rc != 0 ]] && [[ $(grep -c "^systemctl start " "$CALLS") == 4 ]] && grep -qx "systemctl start tibiaot-canary" "$CALLS"'
check 'failed start after the import names the service and keeps the safety dump' 'grep -q "did not start" "$T/out" && grep -q "pre-restore-" "$T/out"'
export FAIL_SERVICE='stop tibiaot-login'
run
check 'failed stop names what is already stopped' 'grep -qF "sudo systemctl start cron tibiaot-canary" "$T/out"'
export FAIL_SERVICE='stop cron'
run
check 'failed first stop prints no start command' '! grep -q "Stopped so far" "$T/out"'
unset FAIL_SERVICE

# The adversarial reviews' checks (2026-10-16). One backup, restore or drill at a time: a restore is refused at once,
# the drill (a cron job) waits for the lock
export FLOCK_BUSY=1
run
check 'a second restore while one runs changes nothing' '[[ $rc != 0 ]] && ! grep -q "^systemctl stop" "$CALLS" && grep -q "a backup, restore or drill is running" "$T/out"'
: > "$CALLS"
rc=0
bash "$T/restore.sh" --drill "$T/input.sql.gz" > "$T/out" 2>&1 || rc=$?
check 'the drill waits for the lock, gives it up to a restore (cron stopped), and does nothing then' '[[ $rc != 0 ]] && grep -qx "flock -w 10 9" "$CALLS" && ! grep -q "^sql DROP" "$CALLS" && grep -q "cron is stopped (a restore is running?): the drill did not run" "$T/out"'
unset FLOCK_BUSY

# cron's unit stops cron alone: the jobs it started run on in its control group, and the restore waits for them
procs="$T/root/sys/fs/cgroup/system.slice/cron.service/cgroup.procs"
mkdir -p "${procs%/*}"
printf '4242\n4243\n' > "$procs"
export TIBIAOT_CRON_WAIT=2
run
check 'cron jobs still running end the restore before the game stops' '[[ $rc != 0 ]] && ! grep -Eq "^dump$|^import$|^systemctl stop tibiaot-canary$" "$CALLS" && grep -q "ps -fp 4242,4243" "$T/out" && grep -qF "sudo systemctl start cron" "$T/out"'
(sleep 1; : > "$procs") &
export TIBIAOT_CRON_WAIT=20
run
wait
check 'cron jobs that end in time: the restore waits for them, then goes on' '[[ $rc == 0 ]] && grep -qx import "$CALLS"'

# Stopped by a signal (Ctrl-C, a dropped session) while it waits for cron's jobs: cron is started again, nothing else
# was touched; while the database is replaced: nothing is started, and the way back is named
printf '4242\n' > "$procs"
export TIBIAOT_CRON_WAIT=30
: > "$CALLS"
rc=0
bash "$T/restore.sh" --yes "$T/input.sql.gz" > "$T/out" 2>&1 &
pid=$!
for _ in $(seq 1 50); do grep -qx "systemctl stop cron" "$CALLS" && break; sleep 0.2; done
sleep 0.5
kill -TERM "$pid" 2> /dev/null || true # (the old code may have ended already)
wait "$pid" || rc=$?
check 'stopped by a signal while waiting for cron: cron started again, the database untouched' '[[ $rc != 0 ]] && grep -qx "systemctl start cron" "$CALLS" && ! grep -Eq "^dump$|^import$" "$CALLS"'
rm -f "$procs"
unset TIBIAOT_CRON_WAIT
export IMPORT_SLEEP=2
: > "$CALLS"
rc=0
bash "$T/restore.sh" --yes "$T/input.sql.gz" > "$T/out" 2>&1 &
pid=$!
for _ in $(seq 1 50); do grep -qx import "$CALLS" && break; sleep 0.2; done
kill -TERM "$pid" 2> /dev/null || true # (the old code may have ended already)
wait "$pid" || rc=$?
check 'stopped by a signal during the import: nothing started, the way back named' '[[ $rc != 0 ]] && ! grep -q "^systemctl start " "$CALLS" && ! grep -q "^Done\." "$T/out" && grep -q "ended while the database was being replaced" "$T/out" && grep -q -- "--yes .*pre-restore-" "$T/out"'
unset IMPORT_SLEEP
rm -f "$T/backups/restore-unfinished"

# The third review's: Ctrl-C while the game server saves and stops ends systemctl, and systemd goes on stopping it: the
# game is started again too; a second Ctrl-C while the restore starts them again changes nothing
export T_PIDFILE="$T/standin.pid" SLOW_CALL='stop tibiaot-canary' SLOW_CALL2='start tibiaot-canary' SLOW_SECONDS=3
: > "$CALLS"
rc=0
bash "$T/restore.sh" --yes "$T/input.sql.gz" > "$T/out" 2>&1 &
pid=$!
for _ in $(seq 1 50); do grep -qx "systemctl stop tibiaot-canary" "$CALLS" && break; sleep 0.2; done
sleep 0.5
kill -TERM "$pid" 2> /dev/null || true                   # Ctrl-C reaches the restore ...
kill -TERM "$(cat "$T_PIDFILE")" 2> /dev/null || true    # ... and ends its systemctl
for _ in $(seq 1 50); do grep -qx "systemctl start tibiaot-canary" "$CALLS" && break; sleep 0.2; done
sleep 0.5
kill -TERM "$pid" 2> /dev/null || true                   # a second Ctrl-C while it starts them again
wait "$pid" || rc=$?
check 'stopped by a signal while the game server stops: the game and cron are started again, despite a second signal' '[[ $rc != 0 ]] && grep -qx "systemctl start tibiaot-canary" "$CALLS" && grep -qx "systemctl start cron" "$CALLS" && ! grep -qx dump "$CALLS" && grep -q "Ctrl-C is ignored" "$T/out"'
unset SLOW_CALL SLOW_CALL2 SLOW_SECONDS
# ... and a storm of signals (a dropped session sends two at once): the game and cron are still started again
export SLOW_CALL='stop tibiaot-canary' SLOW_SECONDS=3
: > "$CALLS"
rc=0
bash "$T/restore.sh" --yes "$T/input.sql.gz" > "$T/out" 2>&1 &
pid=$!
for _ in $(seq 1 50); do grep -qx "systemctl stop tibiaot-canary" "$CALLS" && break; sleep 0.2; done
sleep 0.5
kill -TERM "$pid" 2> /dev/null || true
kill -TERM "$(cat "$T_PIDFILE")" 2> /dev/null || true
for _ in $(seq 1 20); do kill -HUP "$pid" 2> /dev/null || true; sleep 0.05; done
wait "$pid" || rc=$?
check 'a storm of signals while the game server stops: the game and cron are still started again' '[[ $rc != 0 ]] && grep -qx "systemctl start tibiaot-canary" "$CALLS" && grep -qx "systemctl start cron" "$CALLS"'
unset SLOW_CALL SLOW_SECONDS
# ... and with the terminal gone (a dropped session: every write to it fails), cron is still started again
printf '4242\n' > "$procs"
export TIBIAOT_CRON_WAIT=30
: > "$CALLS"
rc=0
bash "$T/restore.sh" --yes "$T/input.sql.gz" > /dev/null 2>&- &
pid=$!
for _ in $(seq 1 50); do grep -qx "systemctl stop cron" "$CALLS" && break; sleep 0.2; done
sleep 0.5
kill -TERM "$pid" 2> /dev/null || true # (the old code may have ended already)
wait "$pid" || rc=$?
check 'stopped by a signal with no terminal left: cron is started again' '[[ $rc != 0 ]] && grep -qx "systemctl start cron" "$CALLS"'
rm -f "$procs"
unset TIBIAOT_CRON_WAIT
# Ctrl-C during the safety dump: no cut-short safety dump is left, and what was stopped starts again
export DUMP_SLEEP=3
before="$(find "$T/backups" -name 'pre-restore-*' | wc -l)"
: > "$CALLS"
rc=0
bash "$T/restore.sh" --yes "$T/input.sql.gz" > "$T/out" 2>&1 &
pid=$!
for _ in $(seq 1 50); do grep -qx dump "$CALLS" && break; sleep 0.2; done
sleep 0.5
kill -TERM "$pid" 2> /dev/null || true
kill -TERM "$(cat "$T_PIDFILE")" 2> /dev/null || true
wait "$pid" || rc=$?
check 'stopped by a signal during the safety dump: no cut-short dump left, everything started again' '[[ $rc != 0 && $(find "$T/backups" -name "pre-restore-*" | wc -l) == "$before" ]] && grep -qx "systemctl start cron" "$CALLS" && grep -qx "systemctl start tibiaot-canary" "$CALLS"'
unset DUMP_SLEEP
# a signal while the services start again (the database restored): all of them are started
export SLOW_CALL='start tibiaot-login' SLOW_SECONDS=3
: > "$CALLS"
rc=0
bash "$T/restore.sh" --yes "$T/input.sql.gz" > "$T/out" 2>&1 &
pid=$!
for _ in $(seq 1 50); do grep -qx "systemctl start tibiaot-login" "$CALLS" && break; sleep 0.2; done
sleep 0.5
kill -TERM "$pid" 2> /dev/null || true
kill -TERM "$(cat "$T_PIDFILE")" 2> /dev/null || true
wait "$pid" || rc=$?
check 'stopped by a signal while starting again: every service is started' '[[ $rc != 0 ]] && grep -qx "systemctl start cron" "$CALLS" && [[ $(grep -c "^systemctl start tibiaot-login$" "$CALLS") == 2 ]] && [[ ! -e "$T/backups/restore-unfinished" ]]'
unset SLOW_CALL SLOW_SECONDS T_PIDFILE

# PHP-FPM by its name, the running ones only: a failed unit's status mark ("●", or "*" in a C locale) is never taken for
# a unit, and a failed one (nothing of it runs) is neither stopped nor started
export FPM_MARK='● ' FPM_STATE=failed
run
check 'a failed PHP-FPM: its status mark never taken for a unit, nothing stopped or started' '[[ $rc == 0 ]] && ! grep -q "^systemctl stop ●" "$CALLS" && ! grep -q "^systemctl st[a-z]* php8.3-fpm.service" "$CALLS"'
export FPM_MARK='* '
run
check 'in a C locale the status mark is never taken for every unit' '[[ $rc == 0 ]] && ! grep -qF "systemctl stop *" "$CALLS"'
unset FPM_MARK FPM_STATE
# ... every running PHP-FPM unit, not only the first (two PHP versions after an upgrade)
export FPM_SECOND=php8.4-fpm.service
run
check 'every PHP-FPM unit is stopped before the safety dump and started again' '[[ $rc == 0 ]] && grep -qx "systemctl start php8.4-fpm.service" "$CALLS" && grep -qx "systemctl stop php8.4-fpm.service" "$CALLS" && [[ $(grep -n "^dump$" "$CALLS" | cut -d: -f1) -gt $(grep -n "^systemctl stop php8.4-fpm.service$" "$CALLS" | cut -d: -f1) ]]'
unset FPM_SECOND
# ... one started by someone during the restore (a package update) ends it before the database is touched
export FPM_STATE=inactive T_FPMFLAG="$T/fpmflag"
rm -f "$T_FPMFLAG"
run
check 'a PHP-FPM started during the restore ends it before the database step' '[[ $rc != 0 ]] && ! grep -q "DROP DATABASE" "$CALLS" && grep -q "php8.3-fpm.service runs again" "$T/out"'
unset FPM_STATE T_FPMFLAG
rm -f "$T/fpmflag"
# ... and a list systemd cannot give ends the restore before anything is stopped
export FAIL_LIST=1
run
check 'no PHP-FPM list: refused before anything is stopped' '[[ $rc != 0 ]] && ! grep -q "^systemctl stop" "$CALLS" && grep -q "could not list the PHP-FPM units" "$T/out"'
unset FAIL_LIST
# ... and a list that fails later (after the safety dump) counts as one running again: refused before the database
export FAIL_LIST_AFTER_DUMP=1 T_FPMFLAG="$T/fpmflag"
rm -f "$T_FPMFLAG"
run
check 'a PHP-FPM list that fails during the restore ends it before the database step' '[[ $rc != 0 ]] && ! grep -q "DROP DATABASE" "$CALLS" && grep -q "PHP-FPM(the-list-failed)" "$T/out"'
unset FAIL_LIST_AFTER_DUMP T_FPMFLAG
rm -f "$T/fpmflag"

# A stopped service that runs again (another terminal, a package update): before the database step nothing changes;
# during the import, no "Done" and the way back named
export UP_SERVICE=tibiaot-login
run
check 'a service running again before the database step changes nothing' '[[ $rc != 0 ]] && grep -qx dump "$CALLS" && ! grep -q "DROP DATABASE" "$CALLS" && grep -q "tibiaot-login runs again" "$T/out"'
unset UP_SERVICE
export UP_AFTER_IMPORT=tibiaot-canary T_UPFLAG="$T/upflag"
run
check 'a service running again during the import: no Done, the way back named' '[[ $rc != 0 ]] && grep -qx import "$CALLS" && ! grep -q "^Done\." "$T/out" && grep -q "tibiaot-canary ran again while the database was replaced" "$T/out" && grep -q -- "--yes .*pre-restore-" "$T/out"'
unset UP_AFTER_IMPORT
rm -f "$T_UPFLAG" "$T/backups/restore-unfinished"

# Canary's stop that did not end in success (killed at its timeout, a crash during its last save): named
run
check 'a normal stop of the game server warns of nothing' '[[ $rc == 0 ]] && ! grep -q "WARNING: the game server" "$T/out"'
export CANARY_RESULT=timeout
run
check 'a game server killed at its stop timeout is named' '[[ $rc == 0 ]] && grep -q "stop ended .timeout., not .success." "$T/out"'
unset CANARY_RESULT

# A restore that did not finish: its mark keeps the first safety dump; then every message names that dump as the way
# back, nothing starts the game or the website on the half-restored database, and a finished restore clears the mark
export FAIL_IMPORT=1
run
first="$(grep -o 'pre-restore-[0-9-]*\.sql\.gz' "$T/out" | head -n 1 || true)"
check 'a failed import leaves the services stopped and marks the restore unfinished' '[[ $rc != 0 && -n "$first" ]] && ! grep -q "^systemctl start " "$CALLS" && grep -q "$first" "$T/backups/restore-unfinished" && ! grep -q "^then: sudo systemctl start" "$T/out"'
unset FAIL_IMPORT
# a mark while the game server runs (started by hand, or by a reboot): the mark may be stale, so nothing is stopped
export UP_SERVICE=tibiaot-canary
run
check 'a mark while the game server runs: refused, nothing stopped, the mark kept' '[[ $rc != 0 ]] && ! grep -q "^systemctl stop" "$CALLS" && grep -q "exists, but the game server is running" "$T/out" && [[ -s "$T/backups/restore-unfinished" ]]'
unset UP_SERVICE
export FAIL_DUMP=1
run
check 'after an unfinished restore a failed safety dump starts nothing' '[[ $rc != 0 ]] && ! grep -q "^systemctl start " "$CALLS" && grep -q "did not finish" "$T/out" && grep -q "written 20[0-9-]* [0-9:]*" "$T/out"'
unset FAIL_DUMP
export UP_SERVICE=tibiaot-login
run
check 'after an unfinished restore an abort before the database step names that dump, never a start command' '[[ $rc != 0 ]] && grep -q -- "--yes .*$first" "$T/out" && ! grep -q "Stopped so far" "$T/out"'
unset UP_SERVICE
sleep 1 # (a safety dump's name has the second)
export FAIL_IMPORT=1
run
check 'a second failed import gives the first restore'"'"'s safety dump as the way back' '[[ $rc != 0 ]] && grep -A1 "To go back" "$T/out" | grep -q -- "--yes .*$first" && grep -q "holds the half-restored database" "$T/out"'
unset FAIL_IMPORT
run
check 'a restore that finishes clears the mark' '[[ $rc == 0 && ! -e "$T/backups/restore-unfinished" ]]'
check 'a restore that finishes an unfinished one names the first one'"'"'s safety dump as the way back' 'grep -q "^Done\. .*$first" "$T/out" && grep -q "holds the half-restored database" "$T/out"'
run
check 'the next restore names its own safety dump again' '[[ $rc == 0 ]] && ! grep -q "^Done\. .*$first" "$T/out" && ! grep -q "half-restored" "$T/out"'
# a signal during step 5 of a restore that finishes an unfinished one: the unfinished one's safety dump is still named
export FAIL_IMPORT=1
run
second="$(grep -o 'pre-restore-[0-9-]*\.sql\.gz' "$T/out" | head -n 1 || true)"
unset FAIL_IMPORT
sleep 1 # (a safety dump's name has the second)
export T_PIDFILE="$T/standin.pid" SLOW_CALL='start tibiaot-login' SLOW_SECONDS=3
: > "$CALLS"
rc=0
bash "$T/restore.sh" --yes "$T/input.sql.gz" > "$T/out" 2>&1 &
pid=$!
for _ in $(seq 1 50); do grep -qx "systemctl start tibiaot-login" "$CALLS" && break; sleep 0.2; done
sleep 0.5
kill -TERM "$pid" 2> /dev/null || true
kill -TERM "$(cat "$T_PIDFILE")" 2> /dev/null || true
wait "$pid" || rc=$?
check 'a signal while starting again after an unfinished restore: its safety dump is still named' '[[ $rc != 0 && -n "$second" ]] && sed -n "/^Step 5/,\$p" "$T/out" | grep -q "$second" && [[ ! -e "$T/backups/restore-unfinished" ]]'
unset SLOW_CALL SLOW_SECONDS T_PIDFILE

echo "$checks checks, $fails failed"
((fails == 0))
