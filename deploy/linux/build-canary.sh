#!/usr/bin/env bash
# LunarisOT's own Canary for Linux (engine chat K, 2026-10-07; LAUNCH-PLAN Phase 6 row "Our own Canary build on the VPS",
# deploy/WHEEL-ENGINE-PLAN.md section 5). Canary v3.6.1's source (the bundle's canary-src.zip) with every diff of
# deploy/canary/fixes applied in the order of their MANIFEST.sha256 (the order deploy\canary\build-canary.ps1 applies them
# on Windows), built with Canary's own linux-release preset and vcpkg at Canary's pinned baseline. Canary compiles its
# core with -march=native, so the exe fits the processor it is built on: build it on the machine that runs it.
# install.sh's step "Our Canary build" runs this as the user tibiaot-build: it refuses to run as root.
# Downloads: only the files the list (canary-build-downloads.txt) names, each checked by its SHA-512, and vcpkg's registry
# at the list's pinned commit. vcpkg itself may fetch nothing (X_VCPKG_ASSET_SOURCES x-block-origin): anything it would
# want beyond the list stops the build with vcpkg's own message.
#   bash build-canary.sh --src <canary-src.zip> --fixes <folder with the *.diff and MANIFEST.sha256> \
#     --downloads <canary-build-downloads.txt> --work <folder> [--jobs N]
# Re-runs: unchanged inputs (the source, the diffs, the list, this script, the compilers) build nothing; changed ones
# rebuild only what changed (the stage keeps unchanged files as they are, times included). The last line of the output
# is "canary built <exe> <sha256>" or "canary unchanged <exe> <sha256>"; any failure exits 1 with the reason.
set -euo pipefail

SRC="" FIXES="" DOWNLOADS="" WORK="" JOBS=""
while [[ $# -gt 0 ]]; do
	case "$1" in
		--src) SRC="${2:-}"; shift 2 ;;
		--fixes) FIXES="${2:-}"; shift 2 ;;
		--downloads) DOWNLOADS="${2:-}"; shift 2 ;;
		--work) WORK="${2:-}"; shift 2 ;;
		--jobs) JOBS="${2:-}"; shift 2 ;;
		*) echo "build-canary: unknown option $1" >&2; exit 2 ;;
	esac
done

say() { printf 'build-canary: %s\n' "$*"; }
die() { printf 'build-canary: %s\n' "$*" >&2; exit 1; }
sha256_of() { sha256sum < "$1" | cut -d' ' -f1; }
sha512_of() { sha512sum < "$1" | cut -d' ' -f1; }

[[ $EUID -ne 0 ]] || die "runs as a normal user, never root (install.sh runs it as tibiaot-build)"
[[ -f "$SRC" && -d "$FIXES" && -f "$DOWNLOADS" && -n "$WORK" ]] || die "usage: --src <zip> --fixes <folder> --downloads <list> --work <folder> [--jobs N]"
# (patchelf too: without it vcpkg would download its own, which this build may not)
for tool in cmake ninja g++ git curl unzip sha256sum sha512sum cmp pkg-config tar python3 patchelf; do
	command -v "$tool" >/dev/null || die "missing tool: $tool (install.sh installs the build packages)"
done
SRC="$(realpath "$SRC")" FIXES="$(realpath "$FIXES")" DOWNLOADS="$(realpath "$DOWNLOADS")"
mkdir -p "$WORK"
WORK="$(realpath "$WORK")"
mkdir -p "$WORK/downloads" "$WORK/archives" "$WORK/logs"
if [[ -z "$JOBS" ]]; then
	# one compile per 3 GB of free memory (Canary's unity chunks are large), at most one per processor
	mem_gb=$(awk '/MemAvailable/ {print int($2 / 1048576)}' /proc/meminfo 2>/dev/null || echo 4)
	JOBS=$(( mem_gb / 3 ))
	(( JOBS > $(nproc) )) && JOBS=$(nproc)
	(( JOBS < 1 )) && JOBS=1
fi
[[ "$JOBS" =~ ^[0-9]+$ && "$JOBS" -ge 1 ]] || die "--jobs must be a number"

# 1. the diffs: exactly those the manifest lists (the count and each file's sha256), in its order
MANIFEST="$FIXES/MANIFEST.sha256"
[[ -f "$MANIFEST" ]] || die "no MANIFEST.sha256 in $FIXES"
mapfile -t FIX_NAMES < <(awk 'NF == 2 {print $2}' "$MANIFEST")
listed="$(printf '%s\n' "${FIX_NAMES[@]}" | LC_ALL=C sort)"
present="$(find "$FIXES" -maxdepth 1 -type f -name '*.diff' -printf '%f\n' | LC_ALL=C sort)"
[[ ${#FIX_NAMES[@]} -gt 0 && "$listed" == "$present" ]] || die "the diffs in $FIXES are not the ones MANIFEST.sha256 lists (count or names differ): refused"
while read -r want name; do
	[[ "$(sha256_of "$FIXES/$name")" == "$want" ]] || die "$name differs from MANIFEST.sha256 (sha256): refused"
done < "$MANIFEST"
say "${#FIX_NAMES[@]} diffs, as MANIFEST.sha256 lists them"

# 2. nothing to do when nothing changed since the last build that went through
EXE="$WORK/stage/build/linux-release/bin/canary"
# (sed reads all of each version text: head would close the pipe early, and pipefail would end the script)
KEY="$( { sha256_of "$SRC"; cat "$MANIFEST"; sha256_of "$DOWNLOADS"; sha256_of "$0"; g++ --version | sed -n 1p; cmake --version | sed -n 1p; } | sha256sum | cut -d' ' -f1)"
if [[ -x "$EXE" && -f "$WORK/built.key" && "$(cat "$WORK/built.key")" == "$KEY" ]]; then
	say "nothing changed since the last build"
	echo "canary unchanged $EXE $(sha256_of "$EXE")"
	exit 0
fi
rm -f "$WORK/built.key"

# 3. vcpkg's registry at the list's commit (one commit, about 8 MB), then the listed files
COMMIT="$(awk '$1 == "vcpkg-commit" {print $2}' "$DOWNLOADS")"
[[ "$COMMIT" =~ ^[0-9a-f]{40}$ ]] || die "no vcpkg-commit line in $DOWNLOADS"
VC="$WORK/vcpkg"
if [[ "$(git -C "$VC" rev-parse HEAD 2>/dev/null || true)" != "$COMMIT" ]]; then
	rm -rf "$VC"
	git init -q "$VC"
	git -C "$VC" fetch -q --depth 1 https://github.com/microsoft/vcpkg "$COMMIT" || die "could not fetch vcpkg's registry at $COMMIT"
	git -C "$VC" checkout -q FETCH_HEAD
	[[ "$(git -C "$VC" rev-parse HEAD)" == "$COMMIT" ]] || die "vcpkg's registry is not at $COMMIT"
	say "vcpkg's registry at $COMMIT"
fi
fetch_listed() { # <name> <sha512> <url> <dest>
	if [[ -f "$4" && "$(sha512_of "$4")" == "$2" ]]; then
		return 0
	fi
	curl -fsSL --retry 3 --connect-timeout 15 -o "$4.part" "$3" || die "could not download $1 ($3)"
	if [[ "$(sha512_of "$4.part")" != "$2" ]]; then
		rm -f "$4.part"
		die "$1: its SHA-512 is not the listed one (the file at $3 changed): refused"
	fi
	mv -f "$4.part" "$4"
	say "downloaded $1"
}
while read -r name sha size url; do
	[[ -z "$name" || "$name" == \#* || "$name" == vcpkg-commit ]] && continue
	[[ "$sha" =~ ^[0-9a-f]{128}$ && "$size" =~ ^[0-9]+$ && "$url" == https://* ]] || die "a bad line in $DOWNLOADS: $name"
	if [[ "$name" == vcpkg-glibc ]]; then
		# the registry pins its program too: both must agree
		[[ "$(sed -n 's/^VCPKG_GLIBC_SHA=//p' "$VC/scripts/vcpkg-tool-metadata.txt")" == "$sha" ]] || die "vcpkg's program: the list and the registry's vcpkg-tool-metadata.txt disagree"
		fetch_listed "$name" "$sha" "$url" "$WORK/downloads/$name"
		install -m 755 "$WORK/downloads/$name" "$VC/vcpkg"
	else
		fetch_listed "$name" "$sha" "$url" "$WORK/downloads/$name"
	fi
done < "$DOWNLOADS"

# 4. the source with our diffs, in a fresh folder; then into the stage the build keeps (only changed files are copied)
NEW="$WORK/stage-new"
rm -rf "$NEW"
mkdir -p "$NEW"
unzip -q "$SRC" -d "$NEW"
TOP="$(find "$NEW" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
[[ -n "$TOP" && -f "$TOP/CMakePresets.json" && -d "$TOP/src" && -f "$TOP/vcpkg.json" ]] || die "$SRC is not Canary's source"
grep -Eq "\"builtin-baseline\": *\"$COMMIT\"" "$TOP/vcpkg.json" || die "Canary's vcpkg baseline is not the list's vcpkg-commit $COMMIT"
for name in "${FIX_NAMES[@]}"; do
	# (GIT_CEILING_DIRECTORIES: the source is no repository; git must not look above it)
	(cd "$TOP" && GIT_CEILING_DIRECTORIES="$NEW" git -c core.autocrlf=false apply --check --whitespace=nowarn "$FIXES/$name") \
		|| die "fix $name does not apply to this Canary: if this Canary has it, delete the .diff, else make it again"
	(cd "$TOP" && GIT_CEILING_DIRECTORIES="$NEW" git -c core.autocrlf=false apply --whitespace=nowarn "$FIXES/$name")
	(cd "$TOP" && GIT_CEILING_DIRECTORIES="$NEW" git -c core.autocrlf=false apply --reverse --check --whitespace=nowarn "$FIXES/$name") \
		|| die "fix $name did not go in"
done
say "${#FIX_NAMES[@]} diffs applied"
# (what the build reads, as deploy\canary\build-canary.ps1 stages it: the datapacks stay out)
STAGE="$WORK/stage"
PARTS=(src cmake tests CMakeLists.txt CMakePresets.json vcpkg.json vcpkg-configuration.json)
mkdir -p "$STAGE"
copied=0
for part in "${PARTS[@]}"; do
	[[ -e "$TOP/$part" ]] || die "Canary's source has no $part"
	while IFS= read -r -d '' file; do
		rel="${file#"$TOP"/}"
		if [[ ! -f "$STAGE/$rel" ]] || ! cmp -s "$file" "$STAGE/$rel"; then
			mkdir -p "$(dirname "$STAGE/$rel")"
			# (no -p: a changed file gets the time of now, so the build sees it, even one going back to the release's
			# text when a diff is taken out: the release's own time is older than the build's objects)
			cp "$file" "$STAGE/$rel"
			copied=$((copied + 1))
		fi
	done < <(find "$TOP/$part" -type f -print0)
done
removed=0
for part in "${PARTS[@]}"; do
	[[ -e "$STAGE/$part" ]] || continue
	while IFS= read -r -d '' file; do
		rel="${file#"$STAGE"/}"
		if [[ ! -f "$TOP/$rel" ]]; then
			rm -f "$file"
			removed=$((removed + 1))
		fi
	done < <(find "$STAGE/$part" -type f -print0)
done
rm -rf "$NEW"
say "the stage: $copied files new or changed, $removed gone"

# 5. configure (the first time vcpkg builds the libraries: the long part) and build
export VCPKG_ROOT="$VC" VCPKG_DOWNLOADS="$WORK/downloads" VCPKG_DEFAULT_BINARY_CACHE="$WORK/archives" VCPKG_DISABLE_METRICS=1
export X_VCPKG_ASSET_SOURCES="clear;x-block-origin"
LOG="$WORK/logs/build-$(date +%Y%m%d-%H%M%S).log"
cd "$STAGE"
started=$(date +%s)
if [[ ! -f build/linux-release/build.ninja ]]; then
	say "configuring (vcpkg builds the libraries the first time; log $LOG)"
	cmake --preset linux-release -DTOGGLE_BIN_FOLDER=ON -DOPTIONS_ENABLE_SCCACHE=OFF >> "$LOG" 2>&1 || die "configuring failed (see $LOG)"
fi
say "building with $JOBS jobs (log $LOG)"
cmake --build --preset linux-release --target canary -j "$JOBS" >> "$LOG" 2>&1 || die "the build failed (see $LOG)"
[[ -x "$EXE" ]] || die "no exe at $EXE"
printf '%s\n' "$KEY" > "$WORK/built.key"
say "built in $(( ($(date +%s) - started) / 60 )) min; the work folder holds $(du -sh "$WORK" | cut -f1)"
echo "canary built $EXE $(sha256_of "$EXE")"
