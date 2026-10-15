# Engine chat M's test of deploy\canary\build-canary.ps1 and make-fix.ps1 (2026-10-15; deploy/ENGINE-NEXT-CHAT-PROMPT.md
# part E). It runs both scripts in a scratch repository of its own under %TEMP% (git init; the two scripts copied into
# its deploy\canary; a tiny release as its server\src, cmake and tests and the four root files; its tools\git a junction
# to ours, removed first at the end): the real deploy\canary\fixes, its stages and make-fix's base are never touched,
# and no other chat's build sees its throwaway diffs. No server, no compiler (-StageOnly). -Scripts <folder> takes the
# two scripts from there (the ones before part E, to see the test fail on them).
#   B1  a diff that is not committed stops the build before anything is copied, and the build names it (the livestream
#       viewer chat's finding (8)); before, every .diff in the folder was built in
#   B2  -WithUncommitted builds it in and names it; -Install with it is refused before anything is copied
#   B3  that diff taken out, the file it changed is the release's text again with a later time than B2's (engine chat
#       K's finding (8)); before, it got the release's own time, older than the build's objects: not compiled again
#   B4  two builds in a row with nothing changed: a file no diff touches, a file a diff changes and files a diff adds,
#       one in a folder of its own, keep their times (only what changed is compiled again); before, the changed and
#       added ones got new times
#   B5  a committed diff changed, deleted or renamed stops the build too; -Until leaves an uncommitted diff after it be
#   B6  make-fix.ps1 makes a fix while another diff is not committed (-Start names it, an edit, -Name), and the diff
#       written holds the edit and applies in order
#   B7  a stage file a cut copy left with the release's text and the release's own time (the diff that changed it
#       taken out meanwhile), and a root file the same way, get the build's time (part E's reviews); before, the copy
#       left them as they were
#   powershell -ExecutionPolicy Bypass -File deploy\tests\em_build_script.ps1 [-Scripts <folder>]
param([string]$Scripts = '')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $Scripts) { $Scripts = "$R\deploy\canary" }
$S = Join-Path $env:TEMP "lunaris-em-build-$PID"
$gitReal = "$R\tools\git\cmd\git.exe"
$fixes = "$S\deploy\canary\fixes"
$utf8 = New-Object Text.UTF8Encoding $false
$failed = 0
function Check([bool]$ok, [string]$what) {
	if (-not $ok) { $script:failed++ }
	Write-Host ("{0} {1}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $what)
}
# git in the scratch repository (its own identity for its commits)
function G {
	& $gitReal -C $S -c user.name=em-build -c user.email=em-build@localhost -c core.autocrlf=false @args
	if ($LASTEXITCODE -ne 0) { throw "git $($args -join ' ') failed" }
}
# one run of a script of the scratch repository; returns its exit code and output
$n = 0
function Invoke-Script([string]$script, [string[]]$arguments) {
	$script:n++
	$o = "$S\run$($script:n).txt"
	$p = Start-Process powershell.exe -ArgumentList (@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$S\deploy\canary\$script") + $arguments) -RedirectStandardOutput $o -RedirectStandardError "$o.err" -WindowStyle Hidden -PassThru
	$null = $p.Handle # (keeps its exit code readable)
	$p | Wait-Process
	return @{ Exit = $p.ExitCode; Text = ((@(Get-Content $o, "$o.err" -ErrorAction SilentlyContinue)) -join "`n") }
}
function Build([string[]]$extra) { return Invoke-Script 'build-canary.ps1' (@('-Out', "$S\out", '-StageOnly') + $extra) }
function Write-File([string]$path, [string]$text) {
	New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
	[IO.File]::WriteAllText($path, $text, $utf8)
}
function Time([string]$rel) { return (Get-Item -LiteralPath "$S\out\canary\$rel" -ErrorAction SilentlyContinue).LastWriteTimeUtc }
function Text([string]$rel) { return [IO.File]::ReadAllText("$S\out\canary\$rel") }
# a scratch folder's junction removed alone (a recursive removal through it would empty our own git), then the folder
function Remove-Scratch([string]$folder) {
	if (Test-Path "$folder\tools\git") { & $env:ComSpec /c "rmdir `"$folder\tools\git`"" | Out-Null }
	if (-not (Test-Path "$folder\tools\git")) { Remove-Item -LiteralPath $folder -Recurse -Force -ErrorAction SilentlyContinue }
}

# a run killed before its end left its folder and junction: removed now (only a run whose process is gone)
foreach ($old in Get-ChildItem $env:TEMP -Directory -Filter 'lunaris-em-build-*' -ErrorAction SilentlyContinue) {
	$owner = $old.Name.Substring('lunaris-em-build-'.Length) -as [int]
	if ($owner -and -not (Get-Process -Id $owner -ErrorAction SilentlyContinue)) { Remove-Scratch $old.FullName }
}
$released = [datetime]::new(2025, 1, 1, 0, 0, 0, [DateTimeKind]::Utc)
try {
	# the scratch repository: the scripts, a tiny release dated as released, two committed diffs
	New-Item -ItemType Directory -Force $fixes, "$S\tools" | Out-Null
	New-Item -ItemType Junction -Path "$S\tools\git" -Target "$R\tools\git" | Out-Null
	Copy-Item "$Scripts\build-canary.ps1", "$Scripts\make-fix.ps1" "$S\deploy\canary\"
	$release = [ordered]@{
		'src\main.cpp' = "int main() { return 0; }`n"
		'src\lib\a.hpp' = "#pragma once`n// a`nint a();`n"
		'src\lib\b.hpp' = "#pragma once`n// b`nint b();`n"
		'cmake\x.cmake' = "# x`n"
		'tests\t.txt' = "t`n"
		'CMakeLists.txt' = "# test`n"
		'CMakePresets.json' = "{}`n"
		'vcpkg.json' = "{}`n"
		'vcpkg-configuration.json' = "{}`n"
	}
	foreach ($rel in $release.Keys) {
		Write-File "$S\server\$rel" $release[$rel]
		(Get-Item -LiteralPath "$S\server\$rel").LastWriteTimeUtc = $released
	}
	Write-File "$fixes\d01-patch-a.diff" "diff --git a/src/lib/a.hpp b/src/lib/a.hpp`n--- a/src/lib/a.hpp`n+++ b/src/lib/a.hpp`n@@ -1,3 +1,3 @@`n #pragma once`n-// a`n+// a patched`n int a();`n"
	Write-File "$fixes\d02-new.diff" "diff --git a/src/lib/new.hpp b/src/lib/new.hpp`nnew file mode 100644`n--- /dev/null`n+++ b/src/lib/new.hpp`n@@ -0,0 +1 @@`n+// new`ndiff --git a/src/more/m.hpp b/src/more/m.hpp`nnew file mode 100644`n--- /dev/null`n+++ b/src/more/m.hpp`n@@ -0,0 +1 @@`n+// more`n"
	G init -q
	G add -A
	G commit -q -m 'the scratch release'
	$mainDiff = "diff --git a/src/main.cpp b/src/main.cpp`n--- a/src/main.cpp`n+++ b/src/main.cpp`n@@ -1 +1 @@`n-int main() { return 0; }`n+int main() { return 1; }`n"

	# B1: a diff not committed: refused before anything is copied, named
	Write-File "$fixes\zz-main.diff" $mainDiff
	$res = Build @()
	Check ($res.Exit -ne 0 -and $res.Text -match 'not committed in deploy\\canary\\fixes: zz-main \(\?\?\)') "B1: a diff not committed stops the build, which names it (exit $($res.Exit))"
	Check (-not (Test-Path "$S\out\canary\src")) 'B1: nothing was copied before it stopped'

	# B2: -WithUncommitted builds it in and names it; -Install with it is refused
	$res = Build @('-WithUncommitted')
	$text = if (Test-Path "$S\out\canary\src\main.cpp") { Text 'src\main.cpp' } else { '' }
	Check ($res.Exit -eq 0 -and $res.Text -match 'NOT COMMITTED \(-WithUncommitted\): zz-main \(\?\?\)' -and $text -match 'return 1') "B2: -WithUncommitted builds it in and names it (exit $($res.Exit))"
	$afterB2 = Time 'src\main.cpp'
	$res = Invoke-Script 'build-canary.ps1' @('-Out', "$S\out-install", '-WithUncommitted', '-Install')
	Check ($res.Exit -ne 0 -and $res.Text -match '-Install with a diff not committed' -and -not (Test-Path "$S\out-install\canary\src")) "B2: -Install with it is refused before anything is copied (exit $($res.Exit))"

	# B3: the diff taken out: the release's text, with a later time than B2's
	Remove-Item -LiteralPath "$fixes\zz-main.diff"
	Start-Sleep -Milliseconds 1100
	$res = Build @()
	$t3 = Time 'src\main.cpp'
	Check ($res.Exit -eq 0 -and (Text 'src\main.cpp') -match 'return 0') "B3: with the diff taken out the release's text is back (exit $($res.Exit))"
	Check ($t3 -and $afterB2 -and $t3 -gt $afterB2) "B3: and the file has a later time than B2's ($(if ($t3) { $t3.ToString('HH:mm:ss.fff') } else { 'none' }) UTC, B2's $(if ($afterB2) { $afterB2.ToString('HH:mm:ss.fff') } else { 'none' }); the release's: 2025-01-01)"

	# B4: two builds in a row, nothing changed: the times stay
	$times = @{}
	foreach ($rel in 'src\lib\b.hpp', 'src\lib\a.hpp', 'src\lib\new.hpp', 'src\more\m.hpp') { $times[$rel] = Time $rel }
	Start-Sleep -Seconds 2
	$res = Build @()
	foreach ($rel in 'src\lib\b.hpp', 'src\lib\a.hpp', 'src\lib\new.hpp', 'src\more\m.hpp') {
		$t4 = Time $rel
		Check ($res.Exit -eq 0 -and $t4 -and $t4 -eq $times[$rel]) "B4: $rel keeps its time through a build that changes nothing ($(if ($t4) { $t4.ToString('HH:mm:ss.fff') } else { 'none' }), before $(if ($times[$rel]) { $times[$rel].ToString('HH:mm:ss.fff') } else { 'none' }))"
	}

	# B5: a committed diff changed, deleted or renamed stops the build; -Until leaves a later one be
	Write-File "$fixes\d01-patch-a.diff" ([IO.File]::ReadAllText("$fixes\d01-patch-a.diff").Replace('// a patched', '// a patched twice'))
	$res = Build @()
	Check ($res.Exit -ne 0 -and $res.Text -match 'd01-patch-a \(M\)') "B5: a committed diff changed stops the build, named (exit $($res.Exit))"
	G checkout -q -- deploy/canary/fixes/d01-patch-a.diff
	Remove-Item -LiteralPath "$fixes\d02-new.diff"
	$res = Build @()
	Check ($res.Exit -ne 0 -and $res.Text -match 'd02-new \(D\)') "B5: a committed diff deleted stops the build, named (exit $($res.Exit))"
	G checkout -q -- deploy/canary/fixes/d02-new.diff
	G mv deploy/canary/fixes/d02-new.diff deploy/canary/fixes/d03-new.diff
	$res = Build @()
	Check ($res.Exit -ne 0 -and $res.Text -match 'd02-new \(R\)' -and $res.Text -match 'd03-new \(R\)') "B5: a committed diff renamed stops the build, both names given (exit $($res.Exit))"
	G mv deploy/canary/fixes/d03-new.diff deploy/canary/fixes/d02-new.diff
	Write-File "$fixes\zz-late.diff" $mainDiff
	$res = Build @('-Until', 'm')
	Check ($res.Exit -eq 0 -and $res.Text -notmatch 'zz-late' -and (Text 'src\main.cpp') -match 'return 0') "B5: -Until leaves an uncommitted diff after it be (exit $($res.Exit))"
	Remove-Item -LiteralPath "$fixes\zz-late.diff"

	# B6: make-fix.ps1 with another diff not committed
	Write-File "$fixes\c00-other.diff" "diff --git a/src/lib/b.hpp b/src/lib/b.hpp`n--- a/src/lib/b.hpp`n+++ b/src/lib/b.hpp`n@@ -1,3 +1,3 @@`n #pragma once`n-// b`n+// b other`n int b();`n"
	$res = Invoke-Script 'make-fix.ps1' @('-Start', '-Name', 'd05-fix', '-Files', 'src\main.cpp', '-Work', "$S\mf")
	Check ($res.Exit -eq 0 -and (Test-Path "$S\mf\new\src\main.cpp") -and $res.Text -match 'NOT COMMITTED \(-WithUncommitted\): c00-other \(\?\?\)') "B6: make-fix.ps1 -Start made its work copies, naming c00-other, not committed (exit $($res.Exit))"
	if (Test-Path "$S\mf\new\src\main.cpp") { [IO.File]::AppendAllText("$S\mf\new\src\main.cpp", "// d05`n", $utf8) }
	$res = Invoke-Script 'make-fix.ps1' @('-Name', 'd05-fix', '-Work', "$S\mf")
	$written = if (Test-Path "$fixes\d05-fix.diff") { [IO.File]::ReadAllText("$fixes\d05-fix.diff") } else { '' }
	Check ($res.Exit -eq 0 -and $written -match '(?m)^\+\+\+ b/src/main\.cpp$' -and $written -match '(?m)^\+// d05$' -and $res.Text -match 'applies to the originals and in order with the other fixes') "B6: make-fix.ps1 -Name wrote the diff with the edit, which applies in order (exit $($res.Exit))"
	Remove-Item -LiteralPath "$fixes\c00-other.diff", "$fixes\d05-fix.diff" -ErrorAction SilentlyContinue

	# B7: a cut copy left a.hpp with the release's text and own time; d01, which changed it, taken out meanwhile
	G rm -q -- deploy/canary/fixes/d01-patch-a.diff
	G commit -q -m 'd01 taken out'
	[IO.File]::WriteAllText("$S\out\canary\src\lib\a.hpp", $release['src\lib\a.hpp'], $utf8)
	(Get-Item -LiteralPath "$S\out\canary\src\lib\a.hpp").LastWriteTimeUtc = $released
	(Get-Item -LiteralPath "$S\out\canary\CMakeLists.txt").LastWriteTimeUtc = $released # (its text is the release's already)
	$since = (Get-Date).ToUniversalTime()
	$res = Build @()
	$t7 = Time 'src\lib\a.hpp'
	Check ($res.Exit -eq 0 -and $t7 -and $t7 -ge $since.AddMilliseconds(-50) -and (Text 'src\lib\a.hpp') -match '// a\n') "B7: a file a cut copy left with the release's own time gets the build's time ($(if ($t7) { $t7.ToString('yyyy-MM-dd HH:mm:ss') } else { 'none' }) UTC)"
	$t7r = Time 'CMakeLists.txt'
	Check ($res.Exit -eq 0 -and $t7r -and $t7r -ge $since.AddMilliseconds(-50)) "B7: a root file with the release's text and own time gets the build's time too ($(if ($t7r) { $t7r.ToString('yyyy-MM-dd HH:mm:ss') } else { 'none' }) UTC)"
} catch {
	Check $false "the run stopped: $($_.Exception.Message)"
} finally {
	Remove-Scratch $S
	Check ((Test-Path $gitReal) -and -not (Test-Path $S)) 'the scratch repository is removed, our git untouched'
}
if ($failed -eq 0) { Write-Host 'VERDICT PASS'; exit 0 }
Write-Host "VERDICT FAIL ($failed)"
exit 1
