#!/usr/bin/env bash
# Runs install.sh's own settings code (set_lua + the config-settings.lua loop, cut from install.sh) on a copy of
# Canary's stock config.lua.dist, like a fresh VPS install. deploy/tests/install-settings-check.ps1 then compares
# the result with deploy/config-settings.lua.
#   bash install-settings-check.sh <install.sh> <config-settings.lua (LF)> <config.lua.dist> <output config.lua>
set -euo pipefail
INSTALL="$1" SETTINGS="$2" SERVER="$(mktemp -d)"
cp "$3" "$SERVER/config.lua.dist"
die() { echo "ERROR: $*" >&2; exit 1; }
SERVER_NAME="$(sed -nE 's/^serverName[[:space:]]*=[[:space:]]*"([^"]*)".*/\1/p' "$SETTINGS" | head -n 1)"
[[ -n "$SERVER_NAME" ]] || die "serverName not found in config-settings.lua"
# shellcheck disable=SC2016 # a sed address that matches install.sh's text, "$SERVER" included
eval "$(sed -n '/^\[\[ -f "\$SERVER\/config.lua" \]\] || cp/,/^echo "Applied game settings/p' "$INSTALL")"
set_lua serverName "\"$SERVER_NAME\"" # as install.sh does after the loop
cp "$SERVER/config.lua" "$4"
echo "serverName=$SERVER_NAME"
