#!/usr/bin/env bash
# Replays install.sh's "Game login key" step (client launch chat, 2026-10-04) against a scratch server folder with the
# real openssl: a fresh install makes our own key; Canary's shipped OTServ key is replaced; a key matching the bundle's
# game-key.pub.txt is kept; a key that does not match it stops the install; a re-run keeps our key. Prints PASS/FAIL;
# deploy/tests/install-gamekey-check.ps1 runs it (it gives the shipped OTServ key.pem and a python3 stand-in).
#   bash install-gamekey-check.sh <install.sh> <otserv key.pem> <python3 stand-in>
set -uo pipefail
INSTALL="$1" OTKEY="$2" PY="$3"
failed=0
check() { if [[ "$1" == 0 ]]; then echo "PASS $2"; else echo "FAIL $2"; failed=$((failed + 1)); fi; }

code="$(sed -n '/^step "Game login key"/,/^echo "Game login key fingerprint/p' "$INSTALL")"
[[ -n "$code" ]] || { echo "the game key step was not found in install.sh" >&2; exit 1; }
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
# one run of the step in a subshell (die exits it); prints its output, returns its exit code
run() {
	(
		step() { :; }
		warn() { echo "WARNING: $*"; }
		die() { echo "ERROR: $*"; exit 1; }
		python3() { "$PY" "$@"; }
		SERVER="$T/server" BUNDLE="$T/bundle" BASE="$T"
		eval "$code"
	)
}
modulus() { openssl rsa -in "$T/server/key.pem" -noout -modulus 2>/dev/null | sed 's/^Modulus=//'; }
OT_MODULUS="$(sed -n 's/^OT_MODULUS="\(.*\)"$/\1/p' <<<"$code")"
mkdir -p "$T/server" "$T/bundle"

# 1. a fresh install (no key.pem): our own key
out="$(run)"; rc=$?
m1="$(modulus)"
check "$([[ $rc == 0 && ${#m1} == 256 && "$m1" != "$OT_MODULUS" ]] && echo 0 || echo 1)" "a fresh install makes its own 1024-bit key ($out)"
check "$([[ -s "$T/server/key.pub.pem" && -s "$T/server/key.pub.txt" ]] && echo 0 || echo 1)" "key.pub.pem and key.pub.txt are written"
check "$([[ "$(sed -n 's/^hex=//p' "$T/server/key.pub.txt")" == "$m1" ]] && echo 0 || echo 1)" "key.pub.txt's hex is the key's modulus"
fp="$(printf '%s' "$m1" | sha256sum | cut -c1-16)"
check "$([[ "$(sed -n 's/^fingerprint=//p' "$T/server/key.pub.txt")" == "$fp" ]] && echo 0 || echo 1)" "the fingerprint is sha256(hex)'s first 16 (as deploy/new-game-key.ps1)"
check "$(openssl pkey -pubin -in "$T/server/key.pub.pem" -noout -text 2>/dev/null | grep -q 'Public-Key: (1024 bit)' && echo 0 || echo 1)" "key.pub.pem is the 1024-bit public key"
cp "$T/server/key.pub.txt" "$T/first.pub.txt"

# 2. a re-run keeps it
out="$(run)"; rc=$?
check "$([[ $rc == 0 && "$(modulus)" == "$m1" ]] && echo 0 || echo 1)" "a re-run keeps our key"

# 3. Canary's shipped OTServ key is replaced
cp "$OTKEY" "$T/server/key.pem"
check "$([[ "$(modulus)" == "$OT_MODULUS" ]] && echo 0 || echo 1)" "the test starts from the OTServ key"
out="$(run)"; rc=$?
m3="$(modulus)"
check "$([[ $rc == 0 && ${#m3} == 256 && "$m3" != "$OT_MODULUS" ]] && echo 0 || echo 1)" "the OTServ key is replaced by our own"

# 4. the bundle carries the clients' key: a matching key.pem is kept
cp "$T/server/key.pub.txt" "$T/bundle/game-key.pub.txt"
out="$(run)"; rc=$?
check "$([[ $rc == 0 && "$(modulus)" == "$m3" ]] && echo 0 || echo 1)" "a key matching the bundle's game-key.pub.txt is kept"

# 5. ... and a key.pem that does not match it stops the install, untouched
cp "$T/first.pub.txt" "$T/bundle/game-key.pub.txt"
out="$(run)"; rc=$?
check "$([[ $rc != 0 && "$out" == *"not the game key the clients were built with"* && "$(modulus)" == "$m3" ]] && echo 0 || echo 1)" "a key.pem not matching the clients' key stops the install and stays as it is"

# 6. ... and so does a missing key.pem (a new host without the backup)
rm -f "$T/server/key.pem"
out="$(run)"; rc=$?
check "$([[ $rc != 0 && ! -f "$T/server/key.pem" ]] && echo 0 || echo 1)" "with the clients' key in the bundle, a missing key.pem stops the install (no new key)"

echo "decimal-check $(sed -n 's/^hex=//p' "$T/first.pub.txt") $(sed -n 's/^decimal=//p' "$T/first.pub.txt")"
[[ $failed == 0 ]]
