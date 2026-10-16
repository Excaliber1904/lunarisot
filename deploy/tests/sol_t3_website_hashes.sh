#!/usr/bin/env bash
# Sol T3-02: replay only install.sh's website functions on scratch folders.
# Usage: bash deploy/tests/sol_t3_website_hashes.sh <install.sh>
# Run by deploy/tests/sol-t3-ops-check.ps1 (in tools-suite.ps1). Brought in by the Sol steward chat for T3 (2026-10-16):
# its temp folder under $TMPDIR, and the last check (a cache file of the live site gone during the scan) added.
# Checks are evaluated by check(); shellcheck cannot see those variable reads.
# shellcheck disable=SC2016,SC2034
set -euo pipefail
INSTALL="$(realpath "${1:?give install.sh}")"
T="$(mktemp -d "${TMPDIR:-/tmp}/sol-t3-website.XXXXXX")"
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/tmp"
export TMPDIR="$T/tmp" REAL_SHA REAL_FIND
REAL_SHA="$(command -v sha1sum)" REAL_FIND="$(command -v find)"
sed 's/\r$//' "$INSTALL" | sed -n '/^# --- website sync/,/^# --- end of website sync ---/p' > "$T/block.sh"
[[ -s "$T/block.sh" ]] || { echo 'FAIL website block missing'; exit 1; }
cat > "$T/run.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
die() { echo "ERROR: $*" >&2; exit 1; }
warn() { echo "WARNING: $*"; }
# shellcheck source=/dev/null
. "$1"
sync_website "$2" "$3" "$4"
EOF
cat > "$T/bin/sha1sum" <<'EOF'
#!/usr/bin/env bash
if [[ "$PWD" == "${FAIL_ROOT:-}" && "${FAIL_KIND:-}" == vanish ]]; then
    rc=0
    for f in "$@"; do
        if [[ "$f" == ./system/cache/* ]]; then echo "sha1sum: $f: No such file or directory" >&2; rc=1; else "$REAL_SHA" "$f"; fi
    done
    exit "$rc"
fi
if [[ "$PWD" == "${FAIL_ROOT:-}" && "${FAIL_KIND:-}" == hash* ]]; then
    [[ "$FAIL_KIND" != hash-partial ]] || "$REAL_SHA" "$1"
    echo 'synthetic sha1sum read failure' >&2
    exit 74
fi
exec "$REAL_SHA" "$@"
EOF
cat > "$T/bin/find" <<'EOF'
#!/usr/bin/env bash
if [[ "$PWD" == "${FAIL_ROOT:-}" && "${FAIL_KIND:-}" == find ]]; then
    echo 'synthetic directory scan failure' >&2
    exit 75
fi
exec "$REAL_FIND" "$@"
EOF
chmod +x "$T/bin/"*
export PATH="$T/bin:$PATH"
checks=0 fails=0
check() {
    checks=$((checks + 1))
    if eval "$2"; then echo "PASS $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi
}
setup() {
    root="$T/$1"
    src="$root/release" dst="$root/installed" keep="$root/backup"
    mkdir -p "$src" "$dst"
    printf 'old index\n' > "$dst/a-index.php"
    printf 'old other\n' > "$dst/z-other.php"
    printf 'obsolete\n' > "$dst/obsolete.php"
    printf 'synthetic local settings\n' > "$dst/config.local.php"
    printf 'new index\n' > "$src/a-index.php"
    printf 'new other\n' > "$src/z-other.php"
}
snapshot() { (cd "$dst" && "$REAL_FIND" . -type f -print0 | sort -z | xargs -0 "$REAL_SHA"); }
run() {
    rc=0
    bash "$T/run.sh" "$T/block.sh" "$src" "$dst" "$keep" > "$root/out" 2>&1 || rc=$?
}
setup control
run
check 'normal sync updates files and removes obsolete code' '[[ $rc == 0 && $(cat "$dst/a-index.php") == "new index" && ! -e "$dst/obsolete.php" ]]'
check 'normal sync keeps the old copies and local settings' '[[ $(cat "$keep/replaced/a-index.php") == "old index" && $(cat "$keep/removed/obsolete.php") == obsolete && $(cat "$dst/config.local.php") == "synthetic local settings" ]]'
run
check 'normal sync is idempotent' '[[ $rc == 0 ]] && grep -q "Website: 0 new, 0 changed, 0 removed" "$root/out"'

# Empty successful inventories are distinct from failed inventories.
setup empty-destination
mv "$dst" "$root/saved-installed"
mkdir -p "$dst"
run
check 'a valid empty destination receives the release' '[[ $rc == 0 && $(cat "$dst/a-index.php") == "new index" && ! -e "$keep" ]]'
setup empty-source
mv "$src" "$root/saved-release"
mkdir -p "$src"
run
check 'a valid empty release still removes obsolete code' '[[ $rc == 0 && ! -e "$dst/a-index.php" && -f "$keep/removed/a-index.php" && -f "$dst/config.local.php" ]]'

for side in source destination; do
    for kind in hash hash-partial find; do
        setup "$side-$kind"
        before="$(snapshot)"
        if [[ "$side" == source ]]; then export FAIL_ROOT="$src"; else export FAIL_ROOT="$dst"; fi
        export FAIL_KIND="$kind"
        run
        after="$(snapshot)"
        check "$side $kind failure aborts sync" '[[ $rc != 0 ]]'
        check "$side $kind failure leaves installed files byte-identical" '[[ "$before" == "$after" ]]'
        check "$side $kind failure makes no replacement/removal backup" '[[ ! -e "$keep" ]]'
        check "$side $kind failure names the failed inventory" 'grep -q "ERROR: Website: could not hash" "$root/out"'
        unset FAIL_ROOT FAIL_KIND
    done
done

# The steward's check: the live site renames its template cache files (Twig writes a temp file, then renames it), so a
# file of the server's own folders can go between find and sha1sum; that must not stop the update
setup vanish
mkdir -p "$dst/system/cache/twig"
printf 'compiled\n' > "$dst/system/cache/twig/tmp-renamed.php"
export FAIL_ROOT="$dst" FAIL_KIND=vanish
run
check 'a cache file gone during the scan does not stop the update' '[[ $rc == 0 && $(cat "$dst/a-index.php") == "new index" && -f "$dst/system/cache/twig/tmp-renamed.php" ]]'
unset FAIL_ROOT FAIL_KIND
echo "$checks checks, $fails failed"
((fails == 0))
