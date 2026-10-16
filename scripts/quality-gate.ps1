# The quality gate: one command for every chat before a commit (CLAUDE.md section 5; deploy/QUALITY-GATE-CHAT-PROMPT.md).
#   powershell -ExecutionPolicy Bypass -File scripts\quality-gate.ps1               the staged files (git diff --cached)
#   powershell -ExecutionPolicy Bypass -File scripts\quality-gate.ps1 -Files a.lua,b.php    these files
#   powershell -ExecutionPolicy Bypass -File scripts\quality-gate.ps1 -Since <commit>       changed since that commit
#   powershell -ExecutionPolicy Bypass -File scripts\quality-gate.ps1 -All                 everything (before a hand-over)
#   ... -Quick              only the fast checks (under 10 s together)
#   ... -Go                 also the Go tests (the login server, boss-sprites), each in a scratch copy, never downloading
#   ... -Only luacheck,tables   only the checks named (records, storage, quest-audit, lua-syntax, php-syntax, luacheck,
#                           shellcheck, overrides, orphans, tables, tools-suite, offline-tests, client, facts, go)
#   ... -ListServerTier     print what needs a server, a bot, a client or the owner, with its command; runs nothing
#   ... -Suggest            print the server-tier tests the files in scope need (staged, -Files or -Since), from the
#                           area rules, the tests committed with each file and the runners (tools\improvement\test-map.php);
#                           runs nothing (the improvement loop chat, 2026-10-16)
#   ... -All -WriteBaseline  write luacheck's and shellcheck's baselines (tools\quality-gate\*-baseline.txt) from today's
#                           warnings: in the commit that fixes some, or after make-globals.php changed the globals
# The checks, in order: record numbers (L25), storages, the quest audit, Lua syntax (LuaJIT), PHP syntax, luacheck,
# shellcheck, every override equal to its server\ copy in git's index and on disk (L12), every test named by a runner
# (a warning until R1 groups them, L06), the records' tables keep their shape (L22), tools-suite.ps1, the offline tests
# in no other runner, the Lunaris Client's offline checks (when deploy\out\LunarisClient exists), the marketing facts.
# The Lua, PHP and luacheck checks look at the files in scope; the others always look at everything they cover.
# A failure listed in deploy\tests\quality-gate-known.txt (with its tracker reference) is reported as known; a new one
# makes the exit code 1. Each check's output: logs\quality-gate-<stamp>\, the summary in its report.txt.
# It never starts, stops or reloads a server, never logs a character in, never uses a bot or a client window, never
# stages, resets or checks out anything (the git index is shared, L08), never reads deploy\out but the client checks'
# read-only look, and writes only into logs\quality-gate-<stamp>\ (its children's TMP and TEMP point there).
# Measured on this PC, 2026-10-15: -All without -Go about 75 s (tools-suite starts first and runs beside the other
# checks, and is most of it: 46 s, its run.ps1 test 26 s); -Quick 8 s;
# -Go adds about 21 s. The one exception to "only into logs\": -Go's tests get a TMP of their own under the system's
# temporary folder (boss-sprites' tests need one outside any repository), removed after the run.
# The gate's own test: deploy\tests\tools_quality_gate.php (in tools-suite.ps1); after changing a check, also
# tools\php\php.exe tools\quality-gate\mutation-check.php (each check broken on purpose: the test must fail).
[CmdletBinding(PositionalBinding = $false)]
param([string[]]$Files = @(), [string]$Since = '', [switch]$All, [switch]$Quick, [switch]$Go, [string[]]$Only = @(), [switch]$ListServerTier, [switch]$WriteBaseline, [switch]$Suggest)
$R = Split-Path -Parent $PSScriptRoot
$php = "$R\tools\php\php.exe"
$gate = "$R\tools\quality-gate\gate.php"
if ($ListServerTier) {
	& $php $gate '--list-server-tier'
	exit $LASTEXITCODE
}
$out = "$R\logs\quality-gate-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force "$out\tmp" | Out-Null
$gateArgs = @("--out=$out")
# (powershell -File passes "a,b" as one word: split it here)
$fileList = @($Files | ForEach-Object { $_ -split '[,;]' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$onlyList = @($Only | ForEach-Object { $_ -split '[,;]' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
if ($All) { $gateArgs += '--all' }
elseif ($fileList.Count) { $gateArgs += "--files=$($fileList -join ';')" }
elseif ($Since) { $gateArgs += "--since=$Since" }
if ($Suggest) { $gateArgs += '--suggest' }
if ($Quick) { $gateArgs += '--quick' }
if ($Go) { $gateArgs += '--go' }
if ($WriteBaseline) { if (-not $All) { throw '-WriteBaseline needs -All (a baseline is of every file)' }; $gateArgs += '--write-baseline' }
if ($onlyList.Count) { $gateArgs += "--only=$($onlyList -join ',')" }
# (no pipe and no redirection: the checks' own output goes to the stamped folder)
& $php $gate @gateArgs
exit $LASTEXITCODE
