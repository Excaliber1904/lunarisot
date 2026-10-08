#!/usr/bin/env bash
# Replays install.sh's block "the release's server files" (the release build chat, 2026-10-07; the owner's D101) in a
# scratch folder: a held file an earlier bundle shipped is moved out of the server into backups (never deleted), the
# bundle's server files go on top, OTServBR's own custom map is turned off by '#', and a second run changes nothing; a
# release-held.txt with a path outside the server stops the install with nothing moved. Also: no host value in
# install.sh turns toggleMapCustom off again (until 2026-10-07 one did, and the Hall of Phases never loaded on the VPS).
# Prints PASS/FAIL; deploy/tests/install-release-check.ps1 runs it.
#   bash install-release-check.sh <install.sh>
set -uo pipefail
INSTALL="$1"
failed=0
check() { if [[ "$1" == 0 ]]; then echo "PASS $2"; else echo "FAIL $2"; failed=$((failed + 1)); fi; }

code="$(sed -n "/^# --- the release's server files/,/^# --- end of the release's server files ---/p" "$INSTALL")"
[[ -n "$code" ]] || { echo "the block \"the release's server files\" was not found in install.sh" >&2; exit 1; }
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
# (die, SERVER, BUNDLE and BASE are used by install.sh's block, run by eval)
# shellcheck disable=SC2034,SC2329
run() {
	(
		die() { echo "ERROR: $*"; exit 1; }
		SERVER="$T/server" BUNDLE="$T/bundle" BASE="$T/base"
		eval "$code"
	)
}
mk() { mkdir -p "$(dirname "$1")" && printf '%s' "$2" >"$1"; }

# a server as an earlier bundle left it: Canary's stock files, OTServBR's custom map, a held file of ours
mk "$T/server/data/libs/systems/phase_regalia.lua" "held"
mk "$T/server/data/libs/systems/load.lua" "the old load list"
mk "$T/server/data-otservbr-global/world/custom/otservbr-custom.otbm" "OTServBR's map"
mk "$T/server/data-otservbr-global/world/custom/otservbr-custom-npc.xml" "OTServBR's NPCs"
mk "$T/server/data-otservbr-global/world/otservbr.otbm" "the real map"
# the new bundle: the release's server files and the held list (one held file is not on this server)
mk "$T/bundle/server-overrides/data/libs/systems/load.lua" "the release's load list"
mk "$T/bundle/server-overrides/data-otservbr-global/world/custom/lunaris-hall-of-phases.otbm" "our map"
printf '%s\n' "data/libs/systems/phase_regalia.lua" "data-otservbr-global/monster/quests/almanac/moonwailer.lua" >"$T/bundle/release-held.txt"

out="$(run)"; rc=$?
check "$rc" "the block runs ($out)"
check "$([[ ! -e "$T/server/data/libs/systems/phase_regalia.lua" ]] && echo 0 || echo 1)" "the held file an earlier bundle shipped is gone from the server"
kept="$(find "$T/base/backups" -path '*held-*/data/libs/systems/phase_regalia.lua' 2>/dev/null | head -n 1)"
check "$([[ -n "$kept" && "$(cat "$kept")" == "held" ]] && echo 0 || echo 1)" "it is kept in backups/held-<time>/, not deleted"
check "$([[ "$(cat "$T/server/data/libs/systems/load.lua")" == "the release's load list" ]] && echo 0 || echo 1)" "the bundle's server files go on top"
check "$([[ -f "$T/server/data-otservbr-global/world/custom/lunaris-hall-of-phases.otbm" ]] && echo 0 || echo 1)" "our own map is there"
check "$([[ ! -e "$T/server/data-otservbr-global/world/custom/otservbr-custom.otbm" && -f "$T/server/data-otservbr-global/world/custom/#otservbr-custom.otbm" && -f "$T/server/data-otservbr-global/world/custom/#otservbr-custom-npc.xml" ]] && echo 0 || echo 1)" "OTServBR's own custom map is turned off by '#'"
check "$([[ -f "$T/server/data-otservbr-global/world/otservbr.otbm" ]] && echo 0 || echo 1)" "the real map is left alone"

before="$(cd "$T/server" && find . -type f | sort | xargs sha256sum)"
out="$(run)"; rc=$?
after="$(cd "$T/server" && find . -type f | sort | xargs sha256sum)"
check "$([[ $rc == 0 && "$before" == "$after" ]] && echo 0 || echo 1)" "a second run changes nothing ($out)"

mk "$T/server/data/libs/systems/phase_regalia.lua" "held again"
printf '%s\n' "data/libs/systems/phase_regalia.lua" "../etc/passwd" >"$T/bundle/release-held.txt"
out="$(run)"; rc=$?
check "$([[ $rc != 0 && -f "$T/server/data/libs/systems/phase_regalia.lua" ]] && echo 0 || echo 1)" "a release-held.txt with a path outside the server stops the install, nothing moved ($out)"

host="$(sed -n '/^echo "Applied game settings/,/^ACCOUNTS_TABLE=/p' "$INSTALL" | grep -E '^[[:space:]]*set_lua[[:space:]]+toggleMapCustom' || true)"
check "$([[ -z "$host" ]] && echo 0 || echo 1)" "no host value turns toggleMapCustom off ($host)"

[[ $failed == 0 ]] && echo "ALL PASSED" || echo "FAILED: $failed"
exit $((failed > 0))
