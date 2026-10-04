#!/usr/bin/env bash
# Runs install.sh's own website sync (the block between "# --- website sync" and "# --- end of website sync ---", cut
# from install.sh) on test folders: a made-up installed website with files that live only on the server, and a
# made-up new bundle. Prints PASS/FAIL per check; deploy/tests/install-website-check.ps1 runs it.
#   bash install-website-check.sh <install.sh>
set -euo pipefail
INSTALL="$1"
code="$(sed -n '/^# --- website sync/,/^# --- end of website sync ---/p' "$INSTALL")"
[[ -n "$code" ]] || { echo "the website sync block was not found in install.sh" >&2; exit 1; }
warn() { printf 'WARNING: %s\n' "$*"; }
eval "$code"

failed=0
check() { # <0|1 as a command result> <text>
	if [[ "$1" == 0 ]]; then echo "PASS $2"; else echo "FAIL $2"; failed=$((failed + 1)); fi
}
ok() { "$@" >/dev/null 2>&1 && echo 0 || echo 1; } # 0 when the command succeeds
same() { [[ -f "$1" && "$(cat "$1")" == "$2" ]]; } # <file> <exact content>

T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
OLD="$T/www" NEW="$T/bundle/website" KEEP="$T/backups/website-1"
mk() { mkdir -p "$(dirname "$1")"; printf '%s' "$2" > "$1"; } # <file> <content>

# --- the server as installed (an older bundle plus what the server made or the owner set) ---
mk "$OLD/index.php" 'old index'
mk "$OLD/plugins/lunaris-site/lib/Same.php" 'unchanged code'
mk "$OLD/plugins/lunaris-site/lib/Old.php" 'code the new bundle dropped'
mk "$OLD/plugins/gone-plugin/hook.php" 'a whole plugin the new bundle dropped'
mk "$OLD/images/lunaris/moon.webp" 'old moon'
mk "$OLD/config.local.php" 'server secrets'
mk "$OLD/files/LunarisOT-client.zip" 'client download'
mk "$OLD/images/outfits/128-0.gif" 'drawn outfit'
mk "$OLD/images/guilds/default.gif" 'old default logo'
mk "$OLD/images/guilds/Moon Guard.png" 'an uploaded guild logo'
mk "$OLD/images/editor/upload1.jpg" 'an editor upload'
mk "$OLD/images/gallery/pic.jpg" 'a gallery upload'
mk "$OLD/system/cache/route.cache" 'routes'
mk "$OLD/system/cache/myaac_tibiaot_abc" 'a data cache'
mk "$OLD/system/cache/twig/ab/cdef.php" 'compiled template'
mk "$OLD/system/cache/twig/index.html" ''
mk "$OLD/system/cache/persistent/keep.txt" 'persistent cache'
mk "$OLD/system/cache/plugins/list.php" 'plugin cache'
mk "$OLD/system/cache/lunaris-downloads.json" 'download checksums'
mk "$OLD/system/logs/cron.log" 'a log'
mk "$OLD/system/php_sessions/sess_1" 'a session'
mk "$OLD/install/install.lock" 'locked'
mk "$OLD/templates/tibiacom/config.ini" 'boxes = "old"
; Our social accounts
social_discord = "https://discord.gg/OwnerSet"
social_youtube = ""
social_x = "https://x.com/owner"'

# --- the new bundle ---
mk "$NEW/index.php" 'new index'
mk "$NEW/plugins/lunaris-site/lib/Same.php" 'unchanged code'
mk "$NEW/plugins/new-plugin/page.php" 'a new plugin'
mk "$NEW/images/lunaris/moon.webp" 'new moon'
mk "$NEW/images/lunaris/a moon with spaces.png" 'a new picture'
mk "$NEW/config.local.php" 'MUST NEVER ARRIVE'
mk "$NEW/files/LunarisOT-client.zip" 'MUST NEVER ARRIVE'
mk "$NEW/images/outfits/128-0.gif" 'MUST NEVER ARRIVE'
mk "$NEW/images/guilds/default.gif" 'new default logo'
mk "$NEW/system/cache/index.html" ''
mk "$NEW/system/logs/index.html" ''
mk "$NEW/templates/tibiacom/config.ini" 'boxes = "new"
new_key = "1"
; Our social accounts
social_discord = ""
social_youtube = "https://youtube.com/@bundle"
social_tiktok = ""
social_x = ""'

out="$(sync_website "$NEW" "$OLD" "$KEEP")"
clear_website_cache "$OLD"
echo "  first run: $out"

# new and changed code arrives
check "$(ok same "$OLD/index.php" 'new index')" 'a changed file is replaced'
check "$(ok same "$OLD/plugins/new-plugin/page.php" 'a new plugin')" 'a new file arrives (a new plugin)'
check "$(ok same "$OLD/images/lunaris/moon.webp" 'new moon')" 'a changed picture is replaced'
check "$(ok same "$OLD/images/lunaris/a moon with spaces.png" 'a new picture')" 'a file name with spaces arrives'
check "$(ok same "$OLD/plugins/lunaris-site/lib/Same.php" 'unchanged code')" 'an unchanged file stays'
check "$(ok same "$OLD/images/guilds/default.gif" 'new default logo')" "the bundle's own file in an upload folder is updated"
# what lives only on the server is never touched
check "$(ok same "$OLD/config.local.php" 'server secrets')" 'config.local.php is never overwritten'
check "$(ok same "$OLD/files/LunarisOT-client.zip" 'client download')" 'the client downloads (files/) are kept as they are'
check "$(ok same "$OLD/images/outfits/128-0.gif" 'drawn outfit')" 'drawn outfit pictures are kept'
check "$(ok same "$OLD/images/guilds/Moon Guard.png" 'an uploaded guild logo')" 'an uploaded guild logo is kept'
check "$(ok same "$OLD/images/editor/upload1.jpg" 'an editor upload')" 'an editor upload is kept'
check "$(ok same "$OLD/images/gallery/pic.jpg" 'a gallery upload')" 'a gallery upload is kept'
check "$(ok same "$OLD/system/logs/cron.log" 'a log')" 'logs are kept'
check "$(ok same "$OLD/system/php_sessions/sess_1" 'a session')" 'sessions are kept'
check "$(ok same "$OLD/install/install.lock" 'locked')" "MyAAC's install lock is kept"
# removed code goes to the backup folder, not away
check "$(ok test ! -e "$OLD/plugins/lunaris-site/lib/Old.php")" 'a file the bundle dropped is gone from the website'
check "$(ok same "$KEEP/removed/plugins/lunaris-site/lib/Old.php" 'code the new bundle dropped')" '... and kept in the backup folder (removed/)'
check "$(ok test ! -e "$OLD/plugins/gone-plugin")" "a dropped plugin's folder is gone (not left empty)"
check "$(ok same "$KEEP/removed/plugins/gone-plugin/hook.php" 'a whole plugin the new bundle dropped')" '... and its files are in the backup folder'
check "$(ok same "$KEEP/replaced/index.php" 'old index')" "a replaced file's old copy is in the backup folder (replaced/)"
check "$(ok test -d "$OLD/plugins/lunaris-site/lib")" 'folders that still hold files stay'
# the owner's links in config.ini
ini="$(cat "$OLD/templates/tibiacom/config.ini")"
check "$(ok grep -qx 'social_discord = "https://discord.gg/OwnerSet"' <<<"$ini")" "config.ini: the Discord invite set on the server is kept (the bundle's is empty)"
check "$(ok grep -qx 'social_x = "https://x.com/owner"' <<<"$ini")" 'config.ini: another link set on the server is kept'
check "$(ok grep -qx 'social_youtube = "https://youtube.com/@bundle"' <<<"$ini")" "config.ini: a link empty on the server takes the bundle's"
check "$(ok grep -qx 'boxes = "new"' <<<"$ini")" "config.ini: everything else is the bundle's (boxes)"
check "$(ok grep -qx 'new_key = "1"' <<<"$ini")" 'config.ini: a key new in the bundle arrives'
check "$(ok grep -qx 'social_tiktok = ""' <<<"$ini")" 'config.ini: an empty link stays empty'
check "$(ok test "$(grep -c '^social_' <<<"$ini")" -eq 4)" 'config.ini: each link once'
check "$(ok grep -q 'social_discord = "https://discord.gg/OwnerSet"' "$KEEP/replaced/templates/tibiacom/config.ini")" "config.ini: the server's old file is in the backup folder"
# caches cleared the way MyAAC's clearCache does for files
check "$(ok test ! -e "$OLD/system/cache/route.cache" -a ! -e "$OLD/system/cache/myaac_tibiaot_abc")" 'the route list and the data caches are cleared'
check "$(ok test ! -e "$OLD/system/cache/twig/ab/cdef.php" -a -e "$OLD/system/cache/twig/index.html")" 'compiled templates are cleared (the folder and its index.html stay)'
check "$(ok test -e "$OLD/system/cache/persistent/keep.txt" -a -e "$OLD/system/cache/plugins/list.php" -a -e "$OLD/system/cache/lunaris-downloads.json")" 'the persistent cache, the plugin cache and the download checksums stay'
check "$(ok test ! -e "$OLD/system/cache/index.html")" "the bundle's empty cache index.html is not copied into the server's cache"
# the summary line
check "$(ok grep -q '^Website: 2 new, 4 changed, 2 removed (the old copies in ' <<<"$out")" "the run says what it did: 2 new, 4 changed, 2 removed ($out)"

# a second run with the same bundle changes nothing and makes no backup folder
out2="$(sync_website "$NEW" "$OLD" "$T/backups/website-2")"
echo "  second run: $out2"
check "$(ok test "$out2" = 'Website: 0 new, 0 changed, 0 removed')" 'a second run changes nothing'
check "$(ok test ! -e "$T/backups/website-2")" 'and makes no backup folder'

# a first install's copy (cp -a) followed by a sync of the same bundle also changes nothing
FRESH="$T/fresh"
mkdir -p "$FRESH"
cp -a "$NEW/." "$FRESH/"
out3="$(sync_website "$NEW" "$FRESH" "$T/backups/website-3")"
check "$(ok test "$out3" = 'Website: 0 new, 0 changed, 0 removed')" 'right after a first install a re-run changes nothing'

if ((failed)); then echo "$failed check(s) failed"; exit 1; fi
echo 'install.sh delivers website updates on re-runs and keeps what lives only on the server'
