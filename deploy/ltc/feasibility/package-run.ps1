# Part A's test (client chat 3, 2026-10-07; deploy/CLIENT-BETA-CHAT-PROMPT.md): both client packages ship only what the
# client's catalog names, the map files the clients read by name, the catalog and assets.json with its .sha256; never a
# boss install's lunaris-* or *.s1tmp files, nor CipSoft's base appearances and staticdata once the catalog names ours
# (deploy\ltc\client-assets.ps1, used by deploy\ltc\build-ltc.ps1 and deploy\build-bundle.ps1).
#
# A scratch copy of client\ (the personal folders left out, as the bundle does) gets the boss tool's own test install:
# outfit 4999, item 64999, effect 1099, race 10999 (tools\boss-sprites build -test with no sources, install -allow-test;
# no server file, its backup kept in the work folder), plus assets\lunaris-test.txt. Then:
#   1. the Lunaris Client: build-ltc.ps1 -ClientDir <scratch> -Out <work>\ltc (a test build, its own settings folder);
#      its data\things\1511 against the catalog;
#   2. the Standard Client: build-bundle.ps1's staging lines (from "$cs = " up to its config.ini step, taken from the
#      script and run as they are, with the scratch copy as the client) into <work>\std; its assets\ against the catalog,
#      and no lunaris-* or *.s1tmp file anywhere in it;
#   3. the stops: a leftover <name>.s1tmp (in assets\ and in the root), a lunaris-install.lock, a file the catalog names
#      gone, a catalog entry naming a lunaris-* file, a map file gone that assets.json lists: build-ltc.ps1 stops at its
#      start with its line for each (and build-bundle.ps1 for the first, before it builds anything).
# -Old <commit>: the same steps 1-2 with that commit's scripts (build-ltc.ps1 from git, its one client folder line
# pointed at the scratch copy, run whole from deploy\ltc; build-bundle.ps1's staging lines from git with "$R\client"
# pointed at it), plus x.s1tmp in assets\: the old code ships the extras and stops for nothing, so this run fails there.
#   4. the Standard Client from the staged package starts and loads its assets (offline; -SkipStart leaves it out).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\package-run.ps1 [-Work deploy\out\cc3\package]
#     [-Old <commit>] [-Exe C:\ltcb\bin\otclient_gl_x64.exe] [-SkipStart]
# Then the Lunaris Client build starts and signs in: keys-run.ps1 -Client <work>\ltc\LunarisClient. The Standard Client's
# character list is a step by hand (deploy/PATCHES.md, the Lunaris Client rows): CipSoft's client takes no test login.
param([string]$Work = '', [string]$Old = '', [string]$Exe = 'C:\ltcb\bin\otclient_gl_x64.exe', [switch]$SkipStart)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
if (-not $Work) { $Work = "$R\deploy\out\cc3\package" }
$Work = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Work)
# a scratch folder of its own: never the repository's client\ (the Standard Client, and a boss install's place)
if (-not $Work.StartsWith("$R\deploy\out\", [StringComparison]::OrdinalIgnoreCase)) { throw "-Work must be a folder under $R\deploy\out" }
$git = "$R\tools\git\cmd\git.exe"
$boss = "$R\tools\boss-sprites\boss-sprites.exe"
foreach ($f in $git, $boss, $Exe) { if (-not (Test-Path $f)) { throw "missing $f" } }
$scratch = "$Work\client"
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }

# runs a script in its own PowerShell (its native tools' stderr then never turns into errors here); its output and exit
function Invoke-Child([string]$script, [string[]]$arguments, [string]$name) {
	$all = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $script) + $arguments
	$p = Start-Process -FilePath powershell.exe -ArgumentList $all -RedirectStandardOutput "$Work\$name.out" -RedirectStandardError "$Work\$name.err" -NoNewWindow -PassThru
	$null = $p.Handle # (or ExitCode stays empty)
	$p.WaitForExit()
	$text = ((Get-Content "$Work\$name.out", "$Work\$name.err" -ErrorAction SilentlyContinue) -join "`n")
	return [pscustomobject]@{ Exit = $p.ExitCode; Text = $text }
}

# a script run as a caller that captures its errors runs it (& script 2>&1 | Out-File, under 'Stop'): a tool's stderr line
# must not stop the build (lesson L19; S2's report, client chat 3, 2026-10-07). Its output and exit code, as Invoke-Child
function Invoke-Captured([string]$script, [string[]]$arguments, [string]$name) {
	# (a parameter's name as it is, a value quoted: '-ClientDir' in quotes is a value, not the parameter)
	$quoted = ($arguments | ForEach-Object { if ($_ -match '^-[A-Za-z]\w*$') { $_ } else { "'" + $_.Replace("'", "''") + "'" } }) -join ' '
	$command = "`$ErrorActionPreference = 'Stop'; & '$($script.Replace("'", "''"))' $quoted 2>&1 | Out-File '$Work\$name.out' -Encoding utf8"
	$p = Start-Process -FilePath powershell.exe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', $command) `
		-RedirectStandardOutput "$Work\$name.caller.out" -RedirectStandardError "$Work\$name.caller.err" -NoNewWindow -PassThru
	$null = $p.Handle # (or ExitCode stays empty)
	$p.WaitForExit()
	$text = ((Get-Content "$Work\$name.out", "$Work\$name.caller.out", "$Work\$name.caller.err" -ErrorAction SilentlyContinue) -join "`n")
	return [pscustomobject]@{ Exit = $p.ExitCode; Text = $text }
}

# a file as a commit has it, byte for byte (git's own output into the file: PowerShell's > would re-encode it)
function Save-GitBlob([string]$rev, [string]$path, [string]$to) {
	$p = Start-Process -FilePath $git -ArgumentList @('-C', $R, 'cat-file', 'blob', "${rev}:$path") -RedirectStandardOutput $to -RedirectStandardError "$to.err" -NoNewWindow -PassThru
	$null = $p.Handle
	$p.WaitForExit()
	if ($p.ExitCode -ne 0 -or -not (Test-Path $to) -or (Get-Item $to).Length -eq 0) { throw "git cat-file blob ${rev}:$path failed: $(Get-Content "$to.err" -Raw)" }
	Remove-Item "$to.err" -Force
}

# --- the scratch copy with a test install -------------------------------------------------------------------------
Write-Host "scratch copy: $scratch"
$personal = 'cache', 'characterdata', 'crashdump', 'log', 'minimap', 'screenshots' | ForEach-Object { "$R\client\$_" }
robocopy "$R\client" $scratch /MIR /NFL /NDL /NJH /NJS /NP /XF clientoptions.json /XD @personal | Out-Null
if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE)" }
# (the real client must be as CipSoft made it or as an install left it, never half done)
foreach ($f in @(Get-ChildItem "$R\client", "$R\client\assets" -File | Where-Object { $_.Name -like '*.s1tmp' }) + @(Get-Item "$R\client\assets\lunaris-install.lock" -ErrorAction SilentlyContinue)) {
	if ($f) { throw "the repository's client folder holds $($f.FullName): a boss install is running or was cut off; test later" }
}
if (Test-Path "$Work\build") { Remove-Item "$Work\build" -Recurse -Force }
# the build from the real sources (S1d, 220a0111: an install refuses a build that lacks an object the client has
# installed, so a build from an empty folder no longer installs once anything is installed). deploy\assets\lunaris holds
# other chats' art folders too, committed or not (S2's regalia-*), so this scratch build follows their state; a held boss
# stays out by the tool's own rule
$sources = "$R\deploy\assets\lunaris"
# (no 2>&1 on these: Windows PowerShell turns a native tool's stderr line into a stopping error under 'Stop')
Push-Location $R
try {
	$out = & $boss build -test -client $scratch -src $sources -out "$Work\build"
	if ($LASTEXITCODE -ne 0) { $out | Select-Object -Last 10 | ForEach-Object { Write-Host "  $_" }; throw 'boss-sprites build -test failed' }
	$out = & $boss install -out "$Work\build" -client $scratch -src $sources -backup "$Work\backups" -allow-test
	if ($LASTEXITCODE -ne 0) { $out | Select-Object -Last 10 | ForEach-Object { Write-Host "  $_" }; throw 'boss-sprites install -allow-test failed' }
	$out | Where-Object { "$_" -match '^(added|written) ' } | ForEach-Object { Write-Host "  install: $_" }
} finally {
	Pop-Location
}
[IO.File]::WriteAllText("$scratch\assets\lunaris-test.txt", "a file named like the install tool's own files: it never ships`n")

# what must ship, worked out here on its own (not with the helper under test): every file the catalog names, the map
# files, the catalog; and what must not: the base files the catalog stopped naming (the install's manifest names them),
# the tool's files, the test file
$catalog = Get-Content "$scratch\assets\catalog-content.json" -Raw | ConvertFrom-Json
$named = @{}
foreach ($e in $catalog) { $named[[string]$e.file] = $true }
$realCatalog = Get-Content "$R\client\assets\catalog-content.json" -Raw | ConvertFrom-Json
$real = @{}
foreach ($e in $realCatalog) { $real[[string]$e.file] = $true }
$manifest = Get-Content "$scratch\assets\lunaris-assets.json" -Raw | ConvertFrom-Json
$base = @($manifest.base.appearances, $manifest.base.staticdata | Where-Object { $_ })
$ours = @($named.Keys | Where-Object { -not $real.ContainsKey($_) })
$maps = @(Get-ChildItem "$scratch\assets" -File | Where-Object { $_.Name -match '^(minimap|satellite|subarea)-.+\.bmp\.lzma$' } | ForEach-Object { $_.Name })
$never = @('lunaris-assets.json', 'lunaris-test.txt') + $base
Write-Host ("the test install: {0} files the catalog names, {1} map files; new: {2}; must stay out: {3}" -f $named.Count, $maps.Count, ($ours -join ', '), ($never -join ', '))
Check ($base.Count -eq 2 -and @($base | Where-Object { $named.ContainsKey($_) -or -not (Test-Path "$scratch\assets\$_") }).Count -eq 0 -and $ours.Count -ge 4) 'the test install left CipSoft''s base appearances and staticdata unnamed beside its own (the case a boss install makes)'

# a package's assets folder against the catalog (-Root: assets.json and its .sha256 in the same folder; -Mine: the
# Lunaris Client's own minimap files in place of CipSoft's)
function Test-Assets([string]$dir, [string]$label, [switch]$Root, [switch]$Mine) {
	if (-not (Test-Path $dir)) { Check $false "$label`: no folder $dir"; return }
	$files = @{}
	foreach ($f in Get-ChildItem $dir -File -Recurse -Force) { $files[$f.FullName.Substring($dir.Length + 1)] = $true }
	$missing = @($named.Keys | Where-Object { -not $files.ContainsKey($_) -and -not ($Mine -and $_ -like 'minimap-*') })
	Check ($missing.Count -eq 0) "$label`: every file the catalog names is there ($($named.Count); missing $($missing.Count): $(($missing | Select-Object -First 3) -join ', '))"
	Check (@($ours | Where-Object { -not $files.ContainsKey($_) }).Count -eq 0) "$label`: the install's new appearances, staticdata and sheets are there"
	Check (@($maps | Where-Object { -not ($Mine -and $_ -like 'minimap-*') -and -not $files.ContainsKey($_) }).Count -eq 0) "$label`: the map files are there$(if ($Mine) { ' (satellite, subarea; the minimap is our own)' })"
	$shipped = @($never | Where-Object { $files.ContainsKey($_) })
	Check ($shipped.Count -eq 0) "$label`: none of the files that must stay out ($(if ($shipped.Count) { 'shipped: ' + ($shipped -join ', ') } else { 'none shipped' }))"
	$tool = @($files.Keys | Where-Object { (Split-Path $_ -Leaf) -like 'lunaris-*' -or $_ -like '*.s1tmp' })
	Check ($tool.Count -eq 0) "$label`: no lunaris-* or *.s1tmp file ($($tool -join ', '))"
	$allowed = @{ 'catalog-content.json' = $true }
	if ($Root) { $allowed['assets.json'] = $true; $allowed['assets.json.sha256'] = $true }
	$extra = @($files.Keys | Where-Object { -not $named.ContainsKey($_) -and -not $allowed.ContainsKey($_) -and $_ -notmatch '^(minimap|satellite|subarea)-.+\.bmp\.lzma$' })
	Check ($extra.Count -eq 0) "$label`: nothing else ($($extra.Count) other files: $(($extra | Select-Object -First 4) -join ', '))"
}

# build-bundle.ps1's staging lines, as the script has them (from "$cs = " up to its config.ini step), run with the
# scratch copy as the client folder; returns the staged folder
function Invoke-StandardStage([string]$bundleText, [string]$to) {
	$lines = $bundleText -split "`r?`n"
	$from = [Array]::FindIndex($lines, [Predicate[string]] { param($l) $l -match '^\s*\$cs = "\$Out\\build-\$Stamp\\LunarisOT-client"' })
	$end = [Array]::FindIndex($lines, [Predicate[string]] { param($l) $l -match '^\s*\$ini = \[IO\.File\]::ReadAllText\(' })
	if ($from -lt 0 -or $end -le $from) { throw 'build-bundle.ps1 has no staging lines between "$cs = " and its config.ini step' }
	$segment = ($lines[$from..($end - 1)] -join "`n").Replace('"$R\client', '"$ClientDir')
	# (the client folder by both names: build-bundle.ps1 stages the release copy, $releaseClient, since the release build
	# chat, 2026-10-08; before, $ClientDir)
	$Out = $to; $Stamp = 'test'; $ClientDir = $scratch; $releaseClient = $scratch
	if (Test-Path "$to\build-test") { Remove-Item "$to\build-test" -Recurse -Force }
	. ([scriptblock]::Create($segment))
	return "$to\build-test\LunarisOT-client"
}

if ($Old) {
	# --- the old code (-Old): that commit's scripts on the same scratch copy, x.s1tmp in assets\ too -----------------
	[IO.File]::WriteAllText("$scratch\assets\x.s1tmp", "half of a file a crash cut off`n")
	$never += 'x.s1tmp'
	$oldLtc = "$R\deploy\ltc\build-ltc.package-run-old.ps1"
	try {
		Save-GitBlob $Old 'deploy/ltc/build-ltc.ps1' $oldLtc
		$text = [IO.File]::ReadAllText($oldLtc)
		$line = '$client = "$R\client"'
		if (([regex]::Matches($text, [regex]::Escape($line))).Count -ne 1) { throw "the old build-ltc.ps1 has no single line $line to point at the scratch copy" }
		[IO.File]::WriteAllText($oldLtc, $text.Replace($line, '$client = $env:PACKAGE_RUN_CLIENT'), (New-Object Text.UTF8Encoding $false))
		$env:PACKAGE_RUN_CLIENT = $scratch
		$run = Invoke-Child $oldLtc @('-Out', "$Work\old-ltc", '-Exe', $Exe, '-SettingsName', 'lunarisclient-pkgtest') 'old-ltc-build'
	} finally {
		$env:PACKAGE_RUN_CLIENT = $null
		Remove-Item $oldLtc -Force -ErrorAction SilentlyContinue
	}
	Check ($run.Exit -ne 0 -and $run.Text -match 's1tmp') "old build-ltc.ps1 ($Old): stops on the leftover x.s1tmp (exit $($run.Exit))"
	Test-Assets "$Work\old-ltc\LunarisClient\data\things\1511" "old build-ltc.ps1 ($Old)" -Root -Mine
	$tmpBundle = "$Work\old-build-bundle.ps1"
	Save-GitBlob $Old 'deploy/build-bundle.ps1' $tmpBundle
	$cs = Invoke-StandardStage ([IO.File]::ReadAllText($tmpBundle)) "$Work\old-std"
	Test-Assets "$cs\assets" "old build-bundle.ps1 ($Old), the Standard Client"
	$anywhere = @(Get-ChildItem $cs -Recurse -File -Force | Where-Object { $_.Name -like 'lunaris-*' -or $_.Name -like '*.s1tmp' })
	Check ($anywhere.Count -eq 0) "old build-bundle.ps1 ($Old), the Standard Client: no lunaris-* or *.s1tmp file anywhere ($($anywhere.Count))"
} else {
	# --- the new code ------------------------------------------------------------------------------------------------
	. "$R\deploy\ltc\client-assets.ps1"
	# (run as a caller that captures its errors runs it: a tool's stderr line used to stop it there, L19)
	$run = Invoke-Captured "$R\deploy\ltc\build-ltc.ps1" @('-ClientDir', $scratch, '-Out', "$Work\ltc", '-Exe', $Exe, '-SettingsName', 'lunarisclient-pkgtest') 'ltc-build'
	Check ($run.Exit -eq 0) "build-ltc.ps1 -ClientDir builds, its errors captured by the caller (exit $($run.Exit))"
	Check ($run.Text -match "assets: $($named.Count) files the catalog names, $($maps.Count) map files") 'build-ltc.ps1 says what it took from the client'
	Test-Assets "$Work\ltc\LunarisClient\data\things\1511" 'build-ltc.ps1' -Root -Mine
	$cs = Invoke-StandardStage ([IO.File]::ReadAllText("$R\deploy\build-bundle.ps1")) "$Work\std"
	Test-Assets "$cs\assets" 'build-bundle.ps1, the Standard Client'
	$anywhere = @(Get-ChildItem $cs -Recurse -File -Force | Where-Object { $_.Name -like 'lunaris-*' -or $_.Name -like '*.s1tmp' })
	Check ($anywhere.Count -eq 0) "build-bundle.ps1, the Standard Client: no lunaris-* or *.s1tmp file anywhere ($($anywhere.Count))"
	foreach ($f in 'assets.json', 'assets.json.sha256') {
		Check ((Test-Path "$cs\$f") -and (Get-FileHash "$cs\$f").Hash -eq (Get-FileHash "$scratch\$f").Hash) "build-bundle.ps1, the Standard Client: $f in its root, as the client has it"
	}
	$personal = @(Get-ChildItem $cs -Recurse -File -Force | Where-Object { $_.Name -eq 'clientoptions.json' -or $_.FullName -match '\\(characterdata|minimap|screenshots|crashdump)\\' })
	Check ($personal.Count -eq 0) 'build-bundle.ps1, the Standard Client: no personal files (clientoptions.json, characterdata, minimap, screenshots, crash dumps)'
	if (Test-Path "$Work\std-ready") { Remove-Item "$Work\std-ready" -Recurse -Force }
	Move-Item $cs "$Work\std-ready" # (kept to start it: bin\client.exe)

	# the stops: each build-ltc.ps1 run must stop at its start, with its line, and leave the last build alone
	$stamp = (Get-Item "$Work\ltc\LunarisClient-4.1-windows.zip").LastWriteTimeUtc
	function Test-Stop([string]$label, [string]$expect, [scriptblock]$break, [scriptblock]$mend, [switch]$Bundle) {
		& $break
		try {
			$run = Invoke-Child "$R\deploy\ltc\build-ltc.ps1" @('-ClientDir', $scratch, '-Out', "$Work\ltc", '-Exe', $Exe, '-SettingsName', 'lunarisclient-pkgtest') 'stop-ltc'
			# ((?s): PowerShell wraps an error's line at the console's width)
			Check ($run.Exit -ne 0 -and $run.Text -match "(?s)$expect") "build-ltc.ps1 stops: $label (exit $($run.Exit))"
			Check ((Get-Item "$Work\ltc\LunarisClient-4.1-windows.zip").LastWriteTimeUtc -eq $stamp) "build-ltc.ps1 left the last build as it was: $label"
			if ($Bundle) {
				# (into a folder of its own, never deploy\out: the owner's files are there, and a build that goes further than
				# it should acts on them; the release build chat, 2026-10-08, lesson L58)
				$bundleOut = "$Work\bundle-out"
				New-Item -ItemType Directory -Force $bundleOut | Out-Null
				$before = @(Get-ChildItem $bundleOut -Directory -Filter 'build-*' | ForEach-Object { $_.Name })
				$run = Invoke-Child "$R\deploy\build-bundle.ps1" @('-ClientDir', $scratch, '-Out', $bundleOut) 'stop-bundle'
				$made = @(Get-ChildItem $bundleOut -Directory -Filter 'build-*' | Where-Object { $before -notcontains $_.Name })
				Check ($run.Exit -ne 0 -and $run.Text -match "(?s)$expect" -and $made.Count -eq 0) "build-bundle.ps1 stops before it builds anything: $label (exit $($run.Exit), new folders $($made.Count))"
			}
		} finally {
			& $mend
		}
	}
	Test-Stop 'a leftover x.s1tmp in assets\' 'boss install is running.*x\.s1tmp' { [IO.File]::WriteAllText("$scratch\assets\x.s1tmp", "half`n") } { Remove-Item "$scratch\assets\x.s1tmp" -Force } -Bundle
	Test-Stop 'a leftover assets.json.s1tmp in the client root' 'boss install is running.*assets\.json\.s1tmp' { [IO.File]::WriteAllText("$scratch\assets.json.s1tmp", "half`n") } { Remove-Item "$scratch\assets.json.s1tmp" -Force }
	Test-Stop 'an install''s lock' 'boss install is running.*lunaris-install\.lock' { [IO.File]::WriteAllText("$scratch\assets\lunaris-install.lock", "pid 1`n") } { Remove-Item "$scratch\assets\lunaris-install.lock" -Force }
	$gone = @($named.Keys | Where-Object { $_ -like 'sprites-*' } | Sort-Object)[0]
	Test-Stop "a file the catalog names is gone ($gone)" "the catalog names $([regex]::Escape($gone)), which is not in" { Move-Item "$scratch\assets\$gone" "$Work\aside.bin" -Force } { Move-Item "$Work\aside.bin" "$scratch\assets\$gone" -Force }
	$catalogText = [IO.File]::ReadAllText("$scratch\assets\catalog-content.json")
	Test-Stop 'a catalog entry names a lunaris-* file' 'names lunaris-x\.bmp\.lzma.*never ships' {
		[IO.File]::WriteAllText("$scratch\assets\lunaris-x.bmp.lzma", "x`n")
		$i = $catalogText.IndexOf('[')
		[IO.File]::WriteAllText("$scratch\assets\catalog-content.json", $catalogText.Substring(0, $i + 1) + "`n{`"type`":`"sprite`",`"file`":`"lunaris-x.bmp.lzma`",`"spritetype`":0,`"firstspriteid`":499990,`"lastspriteid`":499991,`"area`":64}," + $catalogText.Substring($i + 1), (New-Object Text.UTF8Encoding $false))
	} {
		[IO.File]::WriteAllText("$scratch\assets\catalog-content.json", $catalogText, (New-Object Text.UTF8Encoding $false))
		Remove-Item "$scratch\assets\lunaris-x.bmp.lzma" -Force
	}
	$sat = @($maps | Where-Object { $_ -like 'satellite-*' } | Sort-Object)[0]
	Test-Stop "a map file assets.json lists is gone ($sat)" 'catalog and assets\.json .* disagree' { Move-Item "$scratch\assets\$sat" "$Work\aside.bin" -Force } { Move-Item "$Work\aside.bin" "$scratch\assets\$sat" -Force }
	Check ([IO.File]::ReadAllText("$scratch\assets\catalog-content.json") -ceq $catalogText) 'the scratch catalog is back as the install wrote it'

	# the Standard Client from the staged package starts and loads its assets (CipSoft's client writes "Asset loading
	# complete" to its log; offline, no login: the character list is the owner's step, deploy/PATCHES.md)
	if (-not $SkipStart) {
		$std = "$Work\std-ready"
		$stdExe = "$std\bin\client.exe"
		$p = Start-Process -FilePath $stdExe -WorkingDirectory "$std\bin" -PassThru
		$null = $p.Handle
		$loaded = $false
		try {
			for ($i = 0; $i -lt 120 -and -not $loaded -and -not $p.HasExited; $i++) {
				Start-Sleep -Milliseconds 500
				if (Test-Path "$std\log\client.log") {
					$fs = [IO.File]::Open("$std\log\client.log", 'Open', 'Read', 'ReadWrite')
					try { $loaded = (New-Object IO.StreamReader($fs)).ReadToEnd() -match 'Asset loading complete' } finally { $fs.Dispose() }
				}
			}
			Start-Sleep -Seconds 3
			$p.Refresh()
			Check ($loaded -and -not $p.HasExited) "the Standard Client from the staged package starts and loads its assets (""Asset loading complete""; running: $(-not $p.HasExited))"
		} finally {
			$p.Refresh()
			if (-not $p.HasExited) {
				[void]$p.CloseMainWindow()
				if (-not $p.WaitForExit(8000)) { Stop-Process -Id $p.Id -Force }
			}
		}
	}
}

if ($failed) { Write-Host "VERDICT FAIL: $failed check(s) failed"; exit 1 }
Write-Host 'VERDICT PASS'
