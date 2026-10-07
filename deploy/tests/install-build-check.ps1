# Checks deploy/linux/build-canary.sh and install.sh's block "our Canary build" (deploy/tests/install-build-check.sh, in
# the portable Git bash; engine chat K, 2026-10-07; LAUNCH-PLAN Phase 6 "Our own Canary build on the VPS"): stand-ins for
# curl, cmake, the compiler, apt and the build user, the real git apply. Makes a small Canary-shaped source zip, two
# diffs that apply to it and one that does not, a download list (vcpkg-commit and three files) and the files it names,
# then runs the .sh: a diff that does not apply stops it; an unchanged build is skipped; a changed one replaces the exe
# and keeps the one before; a failed one leaves the exe it had.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\install-build-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$work = Join-Path ([IO.Path]::GetTempPath()) 'lunaris-install-build'
if (Test-Path $work) { Remove-Item -LiteralPath $work -Recurse -Force }
New-Item -ItemType Directory -Force "$work\fixes", "$work\net" | Out-Null
$utf8 = New-Object Text.UTF8Encoding $false
function Write-Lf([string]$path, [string]$text) { [IO.File]::WriteAllText($path, ($text -replace "`r`n", "`n"), $utf8) }
function Copy-Lf([string]$src, [string]$dst) { Write-Lf $dst ([IO.File]::ReadAllText($src).TrimStart([char]0xFEFF)) }
Copy-Lf "$R\deploy\linux\install.sh" "$work\install.sh"
Copy-Lf "$R\deploy\linux\build-canary.sh" "$work\build-canary.sh"
Copy-Lf "$R\deploy\tests\install-build-check.sh" "$work\check.sh"

# the source: canary-3.6.1/ with the parts the build reads, and a datapack the stage must leave out
$commit = 'cd61e1e26a038e82d6550a3ebbe0fbbfe7da78e3'
$files = [ordered]@{
	'canary-3.6.1/CMakeLists.txt' = "cmake_minimum_required(VERSION 3.22)`n"
	'canary-3.6.1/CMakePresets.json' = "{ `"version`": 3 }`n"
	'canary-3.6.1/vcpkg.json' = "{`n  `"name`": `"canary`",`n  `"builtin-baseline`": `"$commit`"`n}`n"
	'canary-3.6.1/vcpkg-configuration.json' = "{}`n"
	'canary-3.6.1/cmake/x.cmake' = "# x`n"
	'canary-3.6.1/tests/t.cpp' = "// t`n"
	'canary-3.6.1/src/main.cpp' = "int main() {`n`treturn 0;`n}`n"
	'canary-3.6.1/src/kv/kv.cpp' = "// kv`nint kv() {`n`treturn 1;`n}`n"
	'canary-3.6.1/data/readme.txt' = "the datapack`n"
}
Add-Type -AssemblyName System.IO.Compression
$stream = [IO.File]::Open("$work\canary-src.zip", 'Create')
$zip = New-Object IO.Compression.ZipArchive($stream, [IO.Compression.ZipArchiveMode]::Create)
try {
	foreach ($name in $files.Keys) {
		$entry = $zip.CreateEntry($name)
		# (a release's files are older than any build made from them)
		$entry.LastWriteTime = New-Object DateTimeOffset 2020, 1, 1, 0, 0, 0, ([TimeSpan]::Zero)
		$writer = New-Object IO.StreamWriter($entry.Open(), $utf8)
		$writer.Write($files[$name])
		$writer.Dispose()
	}
} finally {
	$zip.Dispose()
	$stream.Dispose()
}

# two diffs that apply, one that does not (its context is not in the source)
Write-Lf "$work\fixes\k99a-kv.diff" "diff --git a/src/kv/kv.cpp b/src/kv/kv.cpp`n--- a/src/kv/kv.cpp`n+++ b/src/kv/kv.cpp`n@@ -1,4 +1,5 @@`n // kv`n+// LunarisOT k99a`n int kv() {`n `treturn 1;`n }`n"
Write-Lf "$work\fixes\k99b-main.diff" "diff --git a/src/main.cpp b/src/main.cpp`n--- a/src/main.cpp`n+++ b/src/main.cpp`n@@ -1,3 +1,4 @@`n+// LunarisOT k99b`n int main() {`n `treturn 0;`n }`n"
Write-Lf "$work\bad.diff" "diff --git a/src/main.cpp b/src/main.cpp`n--- a/src/main.cpp`n+++ b/src/main.cpp`n@@ -1,3 +1,4 @@`n+// LunarisOT k99c`n int main(int argc) {`n `treturn argc;`n }`n"

# the download list: three files, served by the curl stand-in from net\ by the URL's last part
$downloads = @(
	@('vcpkg-glibc', 'https://github.com/microsoft/vcpkg-tool/releases/download/2026-05-27/vcpkg-glibc', "a stand-in for vcpkg's program`n"),
	@('ninja-linux-1.13.2.zip', 'https://github.com/ninja-build/ninja/releases/download/v1.13.2/ninja-linux.zip', "a stand-in for ninja`n"),
	@('zeux-pugixml-v1.16.tar.gz', 'https://github.com/zeux/pugixml/archive/v1.16.tar.gz', "a stand-in for pugixml's source`n")
)
$list = @('# the test list of deploy\tests\install-build-check.ps1', "vcpkg-commit $commit")
foreach ($d in $downloads) {
	$net = "$work\net\$(($d[1] -split '/')[-1])"
	Write-Lf $net $d[2]
	$list += '{0} {1} {2} {3}' -f $d[0], (Get-FileHash $net -Algorithm SHA512).Hash.ToLower(), (Get-Item $net).Length, $d[1]
}
Write-Lf "$work\downloads.txt" (($list -join "`n") + "`n")

$posix = { param([string]$p) '/' + $p.Substring(0, 1).ToLower() + $p.Substring(2).Replace('\', '/') }
Push-Location $work
try {
	$out = & "$R\tools\git\bin\bash.exe" check.sh (& $posix $work) (& $posix "$work\install.sh") (& $posix "$work\build-canary.sh")
	$code = $LASTEXITCODE
} finally { Pop-Location }
$out | ForEach-Object { Write-Host $_ }
$fails = @($out | Where-Object { $_ -like 'FAIL *' }).Count
$passes = @($out | Where-Object { $_ -like 'PASS *' }).Count
if ($code -ne 0 -or $fails -gt 0 -or $passes -eq 0) { Write-Host "install-build-check: $passes passed, $fails failed (exit $code; files in $work)"; exit 1 }
Remove-Item -LiteralPath $work -Recurse -Force
Write-Host "install-build-check: $passes passed"
