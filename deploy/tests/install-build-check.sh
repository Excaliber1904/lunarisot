#!/usr/bin/env bash
# Checks deploy/linux/build-canary.sh and install.sh's block "our Canary build" (engine chat K, 2026-10-07) in the portable
# Git bash, with stand-ins for everything that would download, compile or need root: curl serves files from a local
# folder, git fakes vcpkg's registry (its "apply" is the real git), cmake writes an exe whose bytes follow the staged
# source, apt-get/useradd/chown do nothing, runuser/nice/ionice just run the command. deploy\tests\install-build-check.ps1
# makes the inputs (a small Canary-shaped source zip, two diffs, a diff that does not apply, a download list and the
# files it names) and runs this:
#   bash install-build-check.sh <work folder> <install.sh> <build-canary.sh>
# Prints PASS/FAIL lines; exit 1 when any check failed.
set -uo pipefail

W="$1" INSTALL="$2" BUILD="$3"
fails=0
check() { if eval "$2"; then echo "PASS $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi; }
sha() { sha256sum < "$1" | cut -d' ' -f1; }
# MANIFEST.sha256 as the bundle writes it: "<sha256>  <name>" per line (Git bash's sha256sum would write "<sha256> *<name>")
manifest() {
	local dir="$1" name
	shift
	for name in "$@"; do printf '%s  %s\n' "$(sha "$dir/$name")" "$name"; done > "$dir/MANIFEST.sha256"
}
mtime() { stat -c %Y "$1"; }

# --- the stand-ins ---
STUBS="$W/stubs"
mkdir -p "$STUBS"
REAL_GIT="$(command -v git)"
cat > "$STUBS/curl" <<'EOF'
#!/usr/bin/env bash
# curl -fsSL ... -o <dest> <url>: the file named like the URL's last part from $FAKE_NET; every call counted
dest="" url=""
while [[ $# -gt 0 ]]; do case "$1" in -o) dest="$2"; shift 2 ;; http*) url="$1"; shift ;; *) shift ;; esac; done
echo "$url" >> "$FAKE_LOG/curl.calls"
src="$FAKE_NET/${url##*/}"
[[ -f "$src" ]] || exit 22
cp "$src" "$dest"
EOF
cat > "$STUBS/git" <<EOF
#!/usr/bin/env bash
# vcpkg's registry: init/fetch/checkout/rev-parse in a "-C <dir>" are faked; everything else (apply) is the real git
if [[ "\${1:-}" == init ]]; then mkdir -p "\${@: -1}"; exit 0; fi
if [[ "\${1:-}" == -C ]]; then
	dir="\$2"; shift 2
	case "\$1" in
		fetch) echo "\${@: -1}" > "\$dir/.fake-fetched"; mkdir -p "\$dir/scripts"
			printf 'VCPKG_GLIBC_SHA=%s\n' "\$FAKE_GLIBC_SHA" > "\$dir/scripts/vcpkg-tool-metadata.txt"; exit 0 ;;
		checkout) cp "\$dir/.fake-fetched" "\$dir/.fake-head"; exit 0 ;;
		rev-parse) [[ -f "\$dir/.fake-head" ]] || exit 128; cat "\$dir/.fake-head"; exit 0 ;;
	esac
fi
exec "$REAL_GIT" "\$@"
EOF
cat > "$STUBS/cmake" <<'EOF'
#!/usr/bin/env bash
# --version; --preset: the build folder; --build: an exe whose bytes follow the staged source (a #! first line: Git bash
# counts only such files as executable). Configure and build calls are counted.
case "${1:-}" in
	--version) echo "cmake version 3.28.3 (stand-in)"; exit 0 ;;
	--preset) echo "cmake $*" >> "$FAKE_LOG/cmake.calls"; mkdir -p build/linux-release; : > build/linux-release/build.ninja; exit 0 ;;
	--build) echo "cmake $*" >> "$FAKE_LOG/cmake.calls"; mkdir -p build/linux-release/bin
		{ echo '#!/bin/sh'; find src -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum | sha256sum; } > build/linux-release/bin/canary
		exit 0 ;;
esac
exit 0
EOF
for tool in ninja pkg-config python3 patchelf; do printf '#!/usr/bin/env bash\nexit 0\n' > "$STUBS/$tool"; done
printf '#!/usr/bin/env bash\necho "g++ (stand-in) 13.3.0"\n' > "$STUBS/g++"
chmod +x "$STUBS"/*
export FAKE_NET="$W/net" FAKE_LOG="$W/log" FAKE_GLIBC_SHA
FAKE_GLIBC_SHA="$(sha512sum < "$FAKE_NET/vcpkg-glibc" | cut -d' ' -f1)"
mkdir -p "$FAKE_LOG"
: > "$FAKE_LOG/curl.calls"
export PATH="$STUBS:$PATH"

run_build() { # <work> -> output in $W/out.txt, its status returned
	: > "$FAKE_LOG/cmake.calls"
	bash "$BUILD" --src "$W/canary-src.zip" --fixes "$W/fixes" --downloads "$W/downloads.txt" --work "$1" --jobs 2 > "$W/out.txt" 2>&1
}
last_line() { tail -n 1 "$W/out.txt"; }
FIXES=(k99a-kv.diff k99b-main.diff)

# --- build-canary.sh ---
WORK1="$W/work1"
manifest "$W/fixes" "${FIXES[@]}"
run_build "$WORK1"; status=$?
check "a first build goes through" "[[ $status -eq 0 ]] && last_line | grep -q '^canary built '"
check "it downloaded every listed file once (3)" "[[ \$(wc -l < '$FAKE_LOG/curl.calls') -eq 3 ]]"
check "vcpkg's program is in the registry folder" "[[ -f '$WORK1/vcpkg/vcpkg' ]]"
check "both diffs are in the staged source" "grep -q 'LunarisOT k99a' '$WORK1/stage/src/kv/kv.cpp' && grep -q 'LunarisOT k99b' '$WORK1/stage/src/main.cpp'"
check "the datapack stays out of the stage" "[[ ! -e '$WORK1/stage/data' ]]"
first_sha="$(last_line | awk '{print $4}')"

run_build "$WORK1"; status=$?
check "a re-run with nothing changed builds nothing" "[[ $status -eq 0 ]] && last_line | grep -q '^canary unchanged ' && [[ ! -s '$FAKE_LOG/cmake.calls' ]]"
check "and downloads nothing more" "[[ \$(wc -l < '$FAKE_LOG/curl.calls') -eq 3 ]]"
check "it names the same exe" "[[ \"\$(last_line | awk '{print \$4}')\" == '$first_sha' ]]"

# a changed diff: only its file is copied again (a new time, so the build sees it); the other keeps its time
touch -d @978307200 "$WORK1/stage/src/main.cpp" "$WORK1/stage/src/kv/kv.cpp"
cp "$W/fixes/k99b-main.diff" "$W/k99b.saved"
sed -i 's/LunarisOT k99b/LunarisOT k99b changed/' "$W/fixes/k99b-main.diff"
manifest "$W/fixes" "${FIXES[@]}"
started=$(date +%s); run_build "$WORK1"; status=$?
check "a changed diff rebuilds" "[[ $status -eq 0 ]] && last_line | grep -q '^canary built ' && grep -q -- '--build' '$FAKE_LOG/cmake.calls'"
check "without configuring again" "! grep -q '^cmake --preset' '$FAKE_LOG/cmake.calls'"
check "the rebuilt exe differs" "[[ \"\$(last_line | awk '{print \$4}')\" != '$first_sha' ]]"
check "the changed file was copied again (a new time: the build sees it)" "[[ \$(mtime '$WORK1/stage/src/main.cpp') -ge $started ]] && grep -q 'k99b changed' '$WORK1/stage/src/main.cpp'"
check "the file no diff changed this time kept its time" "[[ \$(mtime '$WORK1/stage/src/kv/kv.cpp') -eq 978307200 ]]"

# a diff taken out: its file goes back to the release's text, with a new time (the release's own is older than the build)
touch -d @978307200 "$WORK1/stage/src/main.cpp"
manifest "$W/fixes" k99a-kv.diff
mv "$W/fixes/k99b-main.diff" "$W/k99b.out"
started=$(date +%s); run_build "$WORK1"; status=$?
check "a diff taken out rebuilds" "[[ $status -eq 0 ]] && last_line | grep -q '^canary built '"
check "its file is back to the release's text, with a new time" "! grep -q 'LunarisOT k99b' '$WORK1/stage/src/main.cpp' && [[ \$(mtime '$WORK1/stage/src/main.cpp') -ge $started ]]"
cp "$W/k99b.saved" "$W/fixes/k99b-main.diff"
rm -f "$W/k99b.out"
manifest "$W/fixes" "${FIXES[@]}"

# refusals
cp "$W/bad.diff" "$W/fixes/k99c-bad.diff"
manifest "$W/fixes" "${FIXES[@]}" k99c-bad.diff
run_build "$W/work2"; status=$?
check "a diff that does not apply stops the build, naming it" "[[ $status -ne 0 ]] && grep -q 'fix k99c-bad.diff does not apply' '$W/out.txt' && [[ ! -s '$FAKE_LOG/cmake.calls' ]]"
manifest "$W/fixes" "${FIXES[@]}"
run_build "$W/work3"; status=$?
check "a diff the manifest does not list is refused" "[[ $status -ne 0 ]] && grep -q 'not the ones MANIFEST.sha256 lists' '$W/out.txt'"
rm -f "$W/fixes/k99c-bad.diff"
manifest "$W/fixes" "${FIXES[@]}"
printf '%s  k99c-bad.diff\n' "$(sha "$W/bad.diff")" >> "$W/fixes/MANIFEST.sha256"
run_build "$W/work3"; status=$?
check "a diff the manifest lists but the folder lacks is refused" "[[ $status -ne 0 ]] && grep -q 'not the ones MANIFEST.sha256 lists' '$W/out.txt'"
manifest "$W/fixes" "${FIXES[@]}"
echo '# changed' >> "$W/fixes/k99a-kv.diff"
run_build "$W/work3"; status=$?
check "a diff that differs from the manifest is refused" "[[ $status -ne 0 ]] && grep -q 'k99a-kv.diff differs from MANIFEST.sha256' '$W/out.txt'"
sed -i '$d' "$W/fixes/k99a-kv.diff"
check "(the diff is as it was)" "(cd '$W/fixes' && sha256sum -c --quiet MANIFEST.sha256)"

cp "$FAKE_NET/v1.16.tar.gz" "$W/pugixml.saved"
echo tampered >> "$FAKE_NET/v1.16.tar.gz"
run_build "$W/work4"; status=$?
check "a download whose SHA-512 is not the listed one is refused, and not kept" "[[ $status -ne 0 ]] && grep -q 'its SHA-512 is not the listed one' '$W/out.txt' && [[ ! -e '$W/work4/downloads/zeux-pugixml-v1.16.tar.gz' && ! -e '$W/work4/downloads/zeux-pugixml-v1.16.tar.gz.part' ]]"
cp "$W/pugixml.saved" "$FAKE_NET/v1.16.tar.gz"

# --- install.sh's block (cut from the file between its markers) ---
sed -n '/^# --- our Canary build/,/^# --- end of our Canary build ---/p' "$INSTALL" > "$W/block.sh"
check "install.sh has the block" "[[ \$(wc -l < '$W/block.sh') -gt 20 ]]"
for tool in apt-get useradd chown; do printf '#!/usr/bin/env bash\nexit 0\n' > "$STUBS/$tool"; done
# id: "no such user"; runuser -u <user> -- <command...>, nice -n <n> <command...>, ionice -c <n> <command...>: run the
# command; install -o/-g: without the owner, and -d just makes the folders (Git bash can't set a folder's mode)
printf '#!/usr/bin/env bash\nexit 1\n' > "$STUBS/id"
printf '#!/usr/bin/env bash\nshift 3\nexec "$@"\n' > "$STUBS/runuser"
printf '#!/usr/bin/env bash\nshift 2\nexec "$@"\n' > "$STUBS/nice"
printf '#!/usr/bin/env bash\nshift 2\nexec "$@"\n' > "$STUBS/ionice"
cat > "$STUBS/install" <<'EOF'
#!/usr/bin/env bash
args=() dirs=0
while [[ $# -gt 0 ]]; do case "$1" in -o|-g) shift 2 ;; -d) dirs=1; shift ;; *) args+=("$1"); shift ;; esac; done
if [[ $dirs -eq 1 ]]; then
	set -- "${args[@]}"
	while [[ $# -gt 0 ]]; do case "$1" in -m) shift 2 ;; *) mkdir -p "$1"; shift ;; esac; done
	exit 0
fi
exec /usr/bin/install "${args[@]}"
EOF
chmod +x "$STUBS"/*
block_runs=0
run_block() { # <server folder> <build home> -> output in $W/block-out.txt (and block-out-<n>.txt), its status returned
	block_runs=$((block_runs + 1))
	# (the helpers and variables below are used by install.sh's block, which eval runs: shellcheck can't see that)
	# shellcheck disable=SC2329,SC2034
	(
		set -euo pipefail
		step() { echo "== $*"; }
		warn() { echo "WARNING: $*"; }
		die() { echo "ERROR: $*"; exit 1; }
		BUNDLE="$W/bundle" SERVER="$1" TMP="$W/tmp" CANARY_TAG=v3.6.1
		APT_OPTS=(-y)
		mkdir -p "$TMP" "$SERVER"
		# (the block's own folder is /var/lib/tibiaot-build on the VPS)
		eval "$(sed "s|BUILD_HOME=/var/lib/tibiaot-build|BUILD_HOME=$2|" "$W/block.sh")"
		echo "ENGINE=$CANARY_ENGINE"
	) > "$W/block-out.txt" 2>&1
	local status=$?
	cp "$W/block-out.txt" "$W/block-out-$block_runs.txt"
	return "$status"
}
mkdir -p "$W/bundle/canary-fixes"
cp "$W/fixes/k99a-kv.diff" "$W/fixes/k99b-main.diff" "$W/bundle/canary-fixes/"
manifest "$W/bundle/canary-fixes" "${FIXES[@]}"
cp "$W/canary-src.zip" "$W/bundle/"
cp "$W/downloads.txt" "$W/bundle/canary-build-downloads.txt"
cp "$BUILD" "$W/bundle/build-canary.sh"
SRV="$W/server"
run_block "$SRV" "$W/bh"; status=$?
check "a first install builds ours and puts it in" "[[ $status -eq 0 ]] && grep -q 'Installed our Canary build' '$W/block-out.txt' && [[ -x '$SRV/canary' ]]"
check "nothing is kept as 'before' on a first install" "! ls '$SRV'/canary-before-* >/dev/null 2>&1"
check "the summary names our build" "grep -q '^ENGINE=our build: v3.6.1 and 2 engine fixes' '$W/block-out.txt'"
sha_now="$(sha "$SRV/canary")"
run_block "$SRV" "$W/bh"; status=$?
check "a re-run with the same bundle builds nothing and leaves the exe" "[[ $status -eq 0 ]] && grep -q 'canary unchanged' '$W/block-out.txt' && grep -q 'installed already' '$W/block-out.txt' && [[ \$(sha '$SRV/canary') == '$sha_now' ]]"
sed -i 's/LunarisOT k99b/LunarisOT k99b v2/' "$W/bundle/canary-fixes/k99b-main.diff"
manifest "$W/bundle/canary-fixes" "${FIXES[@]}"
run_block "$SRV" "$W/bh"; status=$?
check "a changed build replaces the exe" "[[ $status -eq 0 ]] && grep -q 'Installed our Canary build' '$W/block-out.txt' && [[ \$(sha '$SRV/canary') != '$sha_now' ]]"
check "and keeps the one before, named by its checksum" "[[ -f '$SRV/canary-before-${sha_now:0:12}' && \$(sha '$SRV/canary-before-${sha_now:0:12}') == '$sha_now' ]]"
sha_now="$(sha "$SRV/canary")"
cp "$W/bad.diff" "$W/bundle/canary-fixes/k99c-bad.diff"
manifest "$W/bundle/canary-fixes" "${FIXES[@]}" k99c-bad.diff
run_block "$SRV" "$W/bh"; status=$?
check "a failed build leaves the exe it had and says so" "[[ $status -eq 0 ]] && grep -q 'OUR CANARY BUILD FAILED' '$W/block-out.txt' && [[ \$(sha '$SRV/canary') == '$sha_now' ]]"
check "the summary says our build did not go in" "grep -q '^ENGINE=THE EXE IT HAD' '$W/block-out.txt'"
run_block "$W/server2" "$W/bh2"; status=$?
check "a failed first build leaves no exe (the official release goes in next) and says so" "[[ $status -eq 0 ]] && grep -q 'official release goes in below, WITHOUT our engine fixes' '$W/block-out.txt' && [[ ! -e '$W/server2/canary' ]]"
mv "$W/bundle/build-canary.sh" "$W/build-canary.sh.away"
run_block "$SRV" "$W/bh"; status=$?
check "a bundle with canary-fixes/ but without build-canary.sh stops the install" "[[ $status -ne 0 ]] && grep -q 'Bundle incomplete: build-canary.sh missing' '$W/block-out.txt'"
mv "$W/build-canary.sh.away" "$W/bundle/build-canary.sh"

echo "--- $fails failed"
[[ $fails -eq 0 ]]
