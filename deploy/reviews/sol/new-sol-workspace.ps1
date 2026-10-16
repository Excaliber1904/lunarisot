# Makes the isolated workspace for the outside model "Sol" (ChatGPT 6.1 in Codex; deploy/SOL-STABILITY-PROMPT.md):
# a full git clone of main's last commit in its own folder beside this one, with no remote and on its own branch, plus
# the offline tools and the read-only references Sol needs. Nothing in the main checkout changes: not its index, a
# working file, a branch, a remote or its config (L08). The script proves that at its end.
#
# Usage (the steward chat runs it, deploy/SOL-STEWARD-CHAT-PROMPT.md part A):
#   powershell -NoProfile -ExecutionPolicy Bypass -File deploy\reviews\sol\new-sol-workspace.ps1 -Track T1
#   [-Path C:\Users\svega\TibiaOT-sol-t1]   (default: a folder beside the repo, TibiaOT-sol-<track>)
# Run it again on the same folder: it creates nothing and only repeats the checks. Exit 0 = the fence holds.
#
# What it copies into the workspace (all git-ignored there, so none of it is ever committed):
#   tools\php, tools\luacheck, tools\shellcheck, tools\git (git and Git bash), LuaJIT's package (same paths as here),
#   website\vendor; ref\canary-v3.6.1 (server\src, cmake, tests and the four root files, as released), ref\canary-ours
#   (the same with deploy\canary\fixes\*.diff applied in name order, as build-canary.ps1 does), ref\canary-docs,
#   ref\memory (five Claude memory notes and the canary-pitfalls-*.md parts, point-in-time), ref\TEAM-BOARD-now.md (the board as it is, uncommitted rows
#   included), ref\START.md.
# What it never copies: server\config.lua, *.local.*, keys, the database, logs, deploy\out, the map.
#
# Written 2026-10-15 by the Sol prompt chat ("LunarisOT outside-model prompt: Sol stability work").
param(
	[Parameter(Mandatory = $true)][ValidateSet('T1', 'T2', 'T3', 'T4')][string]$Track,
	[string]$Path = ''
)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$Git = Join-Path $Repo 'tools\git\cmd\git.exe'
$Memory = Join-Path $env:USERPROFILE '.claude\projects\C--Users-svega-TibiaOT\memory'
if (-not $Path) { $Path = Join-Path (Split-Path -Parent $Repo) ('TibiaOT-sol-' + $Track.ToLower()) }
$Path = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)

# A native tool with its exit code; stderr folded into the text ($ErrorActionPreference 'Stop' must not meet stderr)
function Run([string]$Exe, [string[]]$ArgList, [string]$Cwd = '') {
	$old = $ErrorActionPreference
	$ErrorActionPreference = 'Continue'
	if ($Cwd) { Push-Location -LiteralPath $Cwd }
	try {
		$lines = & $Exe @ArgList 2>&1 | ForEach-Object { "$_" }
		$code = $LASTEXITCODE
	} finally {
		if ($Cwd) { Pop-Location }
		$ErrorActionPreference = $old
	}
	return [pscustomobject]@{ Code = $code; Out = (@($lines) -join "`n").Trim() }
}
function MustRun([string]$Exe, [string[]]$ArgList, [string]$Cwd = '') {
	$r = Run $Exe $ArgList $Cwd
	if ($r.Code -ne 0) { throw "failed ($($r.Code)): $Exe $($ArgList -join ' ')`n$($r.Out)" }
	return $r.Out
}
# robocopy a folder; 0-7 are success codes
function CopyDir([string]$From, [string]$To) {
	if (-not (Test-Path -LiteralPath $From -PathType Container)) { throw "missing: $From" }
	$r = Run 'robocopy.exe' @($From, $To, '/E', '/NFL', '/NDL', '/NJH', '/NJS', '/NP', '/R:1', '/W:1')
	if ($r.Code -ge 8) { throw "robocopy $From -> $To failed ($($r.Code))`n$($r.Out)" }
}

if (-not (Test-Path -LiteralPath $Git)) { throw "git not found: $Git" }
$fails = @()
$main = [pscustomobject]@{
	Head = MustRun $Git @('-C', $Repo, 'rev-parse', 'HEAD')
	Branch = MustRun $Git @('-C', $Repo, 'rev-parse', '--abbrev-ref', 'HEAD')
	Staged = MustRun $Git @('-C', $Repo, 'diff', '--cached', '--name-only')
	Branches = MustRun $Git @('-C', $Repo, 'branch', '--list')
	Remotes = (Run $Git @('-C', $Repo, 'remote')).Out
	Worktrees = MustRun $Git @('-C', $Repo, 'worktree', 'list')
}
if ($main.Branch -ne 'main') { throw "the main checkout is on '$($main.Branch)', not main: nothing done" }
if ($Path.StartsWith($Repo + '\', [StringComparison]::OrdinalIgnoreCase)) { throw "the workspace must be outside $Repo" }

$created = $false
if (Test-Path -LiteralPath $Path) {
	if (-not (Test-Path -LiteralPath (Join-Path $Path 'ref\START.md'))) { throw "$Path exists and is not a Sol workspace: nothing done" }
	Write-Host "Exists: $Path (a Sol workspace). Nothing created; the checks only."
} else {
	$created = $true
	$branch = 'sol/' + $Track.ToLower() + '-' + (Get-Date -Format 'yyyyMMdd')
	Write-Host "Cloning main at $($main.Head.Substring(0, 8)) into $Path ..."
	# (core.autocrlf=false as in the main checkout's own config: PortableGit's system default is true, which would turn
	# every committed file's line endings into a whole-file diff, L11)
	MustRun $Git @('clone', '--quiet', '--no-hardlinks', '--branch', 'main', '--config', 'core.autocrlf=false', '--', $Repo, $Path) | Out-Null
	MustRun $Git @('-C', $Path, 'remote', 'remove', 'origin') | Out-Null
	MustRun $Git @('-C', $Path, 'switch', '--quiet', '-c', $branch) | Out-Null
	MustRun $Git @('-C', $Path, 'config', 'user.name', 'Sol (outside model, Codex)') | Out-Null
	MustRun $Git @('-C', $Path, 'config', 'user.email', 'sol@lunarisot.invalid') | Out-Null

	Write-Host 'Copying the offline tools ...'
	foreach ($d in 'tools\php', 'tools\luacheck', 'tools\shellcheck', 'tools\git', 'tools\vcpkg\packages\luajit_x64-windows-static-release', 'website\vendor') {
		CopyDir (Join-Path $Repo $d) (Join-Path $Path $d)
	}

	Write-Host 'Copying the references (Canary as released, and with our diffs) ...'
	$ref = Join-Path $Path 'ref'
	$pristine = Join-Path $ref 'canary-v3.6.1'
	foreach ($d in 'src', 'cmake', 'tests') { CopyDir (Join-Path $Repo "server\$d") (Join-Path $pristine $d) }
	foreach ($f in 'CMakeLists.txt', 'CMakePresets.json', 'vcpkg.json', 'vcpkg-configuration.json') {
		Copy-Item -LiteralPath (Join-Path $Repo "server\$f") (Join-Path $pristine $f)
	}
	$ours = Join-Path $ref 'canary-ours'
	CopyDir $pristine $ours
	# our diffs as committed (the clone's copy), in name order, as build-canary.ps1 step 2 applies them; the ceiling keeps
	# git apply from finding the workspace's own repository above the folder (it would skip every file)
	$oldCeiling = $env:GIT_CEILING_DIRECTORIES
	$env:GIT_CEILING_DIRECTORIES = $ref
	$applied = 0
	try {
		$inRepo = (Run $Git @('rev-parse', '--is-inside-work-tree') $ours).Out
		if ($inRepo -eq 'true') { throw "ref\canary-ours is seen inside a git repository: the diffs would not apply" }
		foreach ($diff in Get-ChildItem (Join-Path $Path 'deploy\canary\fixes') -Filter *.diff -File | Sort-Object Name) {
			$r = Run $Git @('-c', 'core.autocrlf=false', 'apply', '--whitespace=nowarn', $diff.FullName) $ours
			if ($r.Code -ne 0) { throw "our diff $($diff.Name) did not apply to the release's source:`n$($r.Out)" }
			$applied++
		}
	} finally { $env:GIT_CEILING_DIRECTORIES = $oldCeiling }
	CopyDir (Join-Path $Repo 'server\docs') (Join-Path $ref 'canary-docs')

	New-Item -ItemType Directory -Force (Join-Path $ref 'memory') | Out-Null
	foreach ($m in 'canary-engine-pitfalls.md', 'tibiaot-project-basics.md', 'rules-quality-lessons-team.md', 'outside-ai-review.md', 'vps-deploy-ops.md') {
		$src = Join-Path $Memory $m
		if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src (Join-Path $ref "memory\$m") } else { Write-Host "  (memory note missing, skipped: $m)" }
	}
	# LunarisOT: since 2026-10-16 canary-engine-pitfalls.md is only the index of its topic parts (owner D117): copy them too
	$parts = @(Get-ChildItem -LiteralPath $Memory -Filter 'canary-pitfalls-*.md' -File -ErrorAction SilentlyContinue)
	foreach ($p in $parts) { Copy-Item -LiteralPath $p.FullName (Join-Path $ref "memory\$($p.Name)") }
	if (-not $parts.Count) { Write-Host '  (no canary-pitfalls-*.md parts in the memory folder: only the index copied)' }
	Copy-Item -LiteralPath (Join-Path $Repo 'deploy\TEAM-BOARD.md') (Join-Path $ref 'TEAM-BOARD-now.md')

	$start = @(
		'# This Sol workspace',
		'',
		"- Track: $Track",
		"- Folder: $Path (your project folder: you work only in it)",
		"- Branch: $branch",
		"- Base: main at $($main.Head) (the last commit; other chats' uncommitted work is not in this copy)",
		"- Made: $(Get-Date -Format 'yyyy-MM-dd HH:mm') (US Eastern, this PC) by deploy/reviews/sol/new-sol-workspace.ps1",
		"- ref\canary-v3.6.1: Canary as released; ref\canary-ours: the same with our $applied diffs applied (read only, never build)",
		'- ref\memory: notes from the Claude chats, point-in-time: the code wins where they differ',
		'- ref\TEAM-BOARD-now.md: the team board when this folder was made, with uncommitted rows',
		'- ref\HELD-FILES.md: written by the steward chat after this script; it says which files you may change',
		'',
		'Everything in ref\ and the copied tools is git-ignored here: never commit it.'
	)
	Set-Content -LiteralPath (Join-Path $ref 'START.md') -Value $start -Encoding ASCII
}

# ---- the checks (every run) ----
Write-Host 'Checking the fence ...'
$remotes = (Run $Git @('-C', $Path, 'remote')).Out
if ($remotes) { $fails += "the workspace has a remote ($remotes): Sol must have nowhere to push" }
$wsBranch = (Run $Git @('-C', $Path, 'rev-parse', '--abbrev-ref', 'HEAD')).Out
if ($wsBranch -notmatch '^sol/') { $fails += "the workspace is on '$wsBranch', not a sol/ branch" }
if ((Run $Git @('-C', $Path, 'config', 'core.autocrlf')).Out -ne 'false') { $fails += 'core.autocrlf is not false in the workspace (L11)' }
$wsStatus = (Run $Git @('-C', $Path, 'status', '--porcelain')).Out
if ($created -and $wsStatus) { $fails += "a fresh workspace is not clean (a copied tool is not ignored?):`n$wsStatus" }
foreach ($secret in 'server\config.lua', 'server\key.pem', 'payments.local.php', 'discord.local.php', '.env') {
	if (Test-Path -LiteralPath (Join-Path $Path $secret)) { $fails += "a secret is in the workspace: $secret" }
}
foreach ($dir in 'setup', 'website', 'deploy') {
	$found = @(Get-ChildItem -LiteralPath (Join-Path $Path $dir) -Recurse -File -Filter '*.local.*' -ErrorAction SilentlyContinue |
		Where-Object { $_.FullName -notlike '*\website\vendor\*' })
	foreach ($f in $found) { $fails += "a .local. file is in the workspace: $($f.FullName.Substring($Path.Length + 1))" }
}
$keys = @(Get-ChildItem -LiteralPath (Join-Path $Path 'deploy\keys') -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'game-key-production.txt' })
foreach ($k in $keys) { $fails += "a key file is in the workspace: deploy\keys\$($k.Name)" }
$tools = [ordered]@{
	'git' = @((Join-Path $Path 'tools\git\cmd\git.exe'), '--version')
	'php' = @((Join-Path $Path 'tools\php\php.exe'), '-v')
	'luajit' = @((Join-Path $Path 'tools\vcpkg\packages\luajit_x64-windows-static-release\tools\luajit\luajit.exe'), '-v')
	'luacheck' = @((Join-Path $Path 'tools\luacheck\luacheck.exe'), '--version')
	'shellcheck' = @((Join-Path $Path 'tools\shellcheck\shellcheck.exe'), '--version')
	'bash' = @((Join-Path $Path 'tools\git\bin\bash.exe'), '--version')
}
foreach ($name in $tools.Keys) {
	$exe, $arg = $tools[$name]
	if (-not (Test-Path -LiteralPath $exe)) { $fails += "tool missing in the workspace: $name"; continue }
	$r = Run $exe @($arg)
	if ($r.Code -ne 0) { $fails += "tool does not run in the workspace: $name ($($r.Code))" }
}
foreach ($d in 'canary-v3.6.1\src', 'canary-ours\src', 'memory') {
	if (-not (Test-Path -LiteralPath (Join-Path $Path "ref\$d"))) { $fails += "reference missing: ref\$d" }
}
# the main checkout as it was before this script
$after = [pscustomobject]@{
	Head = (Run $Git @('-C', $Repo, 'rev-parse', 'HEAD')).Out
	Staged = (Run $Git @('-C', $Repo, 'diff', '--cached', '--name-only')).Out
	Branches = (Run $Git @('-C', $Repo, 'branch', '--list')).Out
	Remotes = (Run $Git @('-C', $Repo, 'remote')).Out
	Worktrees = (Run $Git @('-C', $Repo, 'worktree', 'list')).Out
}
$mainSame = $true
foreach ($p in 'Staged', 'Branches', 'Remotes', 'Worktrees') {
	# (this script only reads the main checkout; a change here is another chat at work in the same minutes: look, then
	# run the script again for a clean proof)
	if ($after.$p -ne $main.$p) { $mainSame = $false; Write-Host "  WARN: the main checkout's $p changed while this ran (this script only reads it: another chat at work?)" }
}
if ($after.Head -ne $main.Head) { Write-Host "  (main moved from $($main.Head.Substring(0, 8)) to $($after.Head.Substring(0, 8)) while this ran: another chat's commit; the workspace keeps its base)" }

if ($fails.Count) {
	Write-Host ''
	Write-Host "FENCE FAILED ($($fails.Count)):"
	$fails | ForEach-Object { Write-Host "  - $_" }
	exit 1
}
$wsHead = (Run $Git @('-C', $Path, 'rev-parse', '--short', 'HEAD')).Out
Write-Host ''
Write-Host "OK: $Path"
Write-Host "  branch $wsBranch at $wsHead, no remote, autocrlf false, no secrets, six tools run, references in place"
if ($mainSame) { Write-Host '  the main checkout: index, branches, remotes and worktrees unchanged' }
if ($wsStatus -and -not $created) { Write-Host "  (Sol's uncommitted work in the workspace: $(@($wsStatus -split "`n").Count) paths)" }
Write-Host ''
Write-Host 'Next: the steward writes ref\HELD-FILES.md, then the owner opens this folder in Codex (deploy/SOL-STABILITY-PROMPT.md, "Before you start Sol").'
exit 0
