#!/usr/bin/env bash
# Replays deploy/linux/install.sh's block "the release's server files" into a server folder, as the VPS's install does
# (the release build chat, 2026-10-07; deploy/tests/release-server-run.ps1 runs it on Canary's stock files):
#   bash release-server-install.sh <install.sh (LF)> <server folder> <bundle folder> <base folder>
set -euo pipefail
INSTALL="$1"
code="$(sed -n "/^# --- the release's server files/,/^# --- end of the release's server files ---/p" "$INSTALL")"
[[ -n "$code" ]] || { echo "the block \"the release's server files\" was not found in install.sh" >&2; exit 1; }
# (die, SERVER, BUNDLE and BASE are used by install.sh's block, run by eval)
# shellcheck disable=SC2034,SC2329
die() { echo "ERROR: $*" >&2; exit 1; }
# shellcheck disable=SC2034
SERVER="$2" BUNDLE="$3" BASE="$4"
eval "$code"
