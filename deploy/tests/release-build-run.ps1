# The release build's proof (the release build chat, 2026-10-07; the owner's D93, D99, D100, D101;
# deploy/RELEASE-BUILD-CHAT-PROMPT.md part D). deploy\build-bundle.ps1 builds the VPS bundle and both client packages
# (-Domain release-test.invalid, the test key, the test update channel) from a scratch copy of client\ and of the
# committed server files, both carrying all our content as they do today; then:
#   - nothing held reaches any artifact: the bundle's server files and creature pictures, the Standard Client's zip, the
#     Lunaris Client's zips, the update feed's upload folder (tools\boss-sprites release-check, deploy\release\
#     release-datapack.php check), the bundle's release-held.txt and install.sh, the Hall of Phases in;
#   - the build stops and packs nothing when a held piece is let in on purpose (five ways: the custom creatures still
#     spawned, a held global smuggled in, an item id of ours, a paused source launched, a client whose install record is
#     lost);
#   - the owner's copy deploy\out\LunarisClient, the feed deploy\out\update, deploy\out\tibiaot-bundle.tar.gz, client\'s
#     assets and both server appearances files are unchanged (hashes before and after).
# build-bundle.ps1 never runs in place: the runner copies it into a scratch tree (junctions to the repository's folders it
# only reads; its deploy\out is scratch), so -Old <commit> runs that commit's build-bundle.ps1 just as safely: the same
# checks then fail (the test fails on today's scripts). Until C5's rework (deploy/quest-chats/C5-ALMANAC-REAL-CREATURES.md)
# the committed Almanac still spawns its custom creatures: the runner then applies a C5 stand-in to its scratch copy only
# (real creatures by name; never committed, never shipped) and says so; once the committed files pass, it takes them as
# they are.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\release-build-run.ps1 [-Scratch <folder>] [-Old <commit>] [-Keep]
# Run by deploy\tests\release-suite.ps1. About 5-10 minutes. Never pipe it into Select-Object -First (its clean-up would
# not run). Exit code 1 on a failure.
param([string]$Scratch = '', [string]$Old = '', [switch]$Keep)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$git = "$R\tools\git\cmd\git.exe"
$php = "$R\tools\php\php.exe"
$boss = "$R\tools\boss-sprites\boss-sprites.exe"
if (-not $Scratch) { $Scratch = "$R\deploy\out\release-chat\run" }
$Scratch = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Scratch)
$list = "$R\deploy\release\release-list.json"
$script:failed = 0
function Check([bool]$ok, [string]$text) {
	if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ }
}
# a native tool's output lines and exit code (no stopping error on its stderr: lesson L19)
function Invoke-Native([string]$exe, [string[]]$arguments) {
	$saved = $ErrorActionPreference
	$ErrorActionPreference = 'Continue'
	try { $lines = @(& $exe @arguments 2>&1 | ForEach-Object { "$_" }) } finally { $ErrorActionPreference = $saved }
	return [pscustomobject]@{ Lines = $lines; Exit = $LASTEXITCODE }
}
# a folder's files and their SHA-256, as one hash (missing: "missing")
function Get-TreeHash([string]$dir) {
	if (-not (Test-Path -LiteralPath $dir)) { return 'missing' }
	if (-not (Get-Item -LiteralPath $dir).PSIsContainer) { return (Get-FileHash -LiteralPath $dir -Algorithm SHA256).Hash }
	$root = (Resolve-Path -LiteralPath $dir).Path
	$lines = Get-ChildItem -LiteralPath $root -Recurse -File -Force | Sort-Object FullName | ForEach-Object { $_.FullName.Substring($root.Length) + ' ' + (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
	$bytes = [Text.Encoding]::UTF8.GetBytes(($lines -join "`n"))
	return ([Security.Cryptography.SHA256]::Create().ComputeHash($bytes) | ForEach-Object { $_.ToString('x2') }) -join ''
}
# what the run must leave as it found it
$protected = @("$R\deploy\out\LunarisClient", "$R\deploy\out\update", "$R\deploy\out\tibiaot-bundle.tar.gz", "$R\deploy\out\tibiaot-bundle.tar.gz.sha256",
	"$R\server\data\items\appearances.dat", "$R\deploy\server-overrides\data\items\appearances.dat", "$R\client\assets", "$R\client\assets.json", "$R\client\assets.json.sha256")
Write-Host "Hashing what must stay unchanged (the owner's client copy, the feed, the bundle, client\'s assets, the server files)..."
$before = @{}
foreach ($p in $protected) { $before[$p] = Get-TreeHash $p }

# ---- the scratch inputs ----
# the junctions the scratch tree makes (to folders of the repository it only reads): each removed alone with rmdir,
# which takes away the link itself, never what it points to; nothing ever recurses into them
$junctions = @('tree\_downloads', 'tree\setup', 'tree\website', 'tree\tools', 'tree\server', 'tree\otclient', 'tree\client',
	'tree\deploy\canary', 'tree\deploy\bundle', 'tree\deploy\ltc', 'tree\deploy\assets', 'tree\deploy\linux', 'tree\deploy\server-overrides')
function Remove-ScratchLinks {
	foreach ($j in $junctions) {
		$item = Get-Item -LiteralPath "$Scratch\$j" -Force -ErrorAction SilentlyContinue
		if ($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { cmd /c rmdir "`"$Scratch\$j`"" }
	}
}
function Clear-Scratch {
	if (-not (Test-Path $Scratch)) { return }
	# (only a folder this runner made: its marker)
	if (-not (Test-Path "$Scratch\release-build-run.txt")) { throw "$Scratch exists and is not this runner's folder: choose another -Scratch" }
	Remove-ScratchLinks
	if (Test-Path "$Scratch\tree") {
		# (any other link left: refused, never deleted through)
		# (dir says "File Not Found" on stderr when there is none: no stopping error for that, lesson L19)
		$savedPref = $ErrorActionPreference
		$ErrorActionPreference = 'Continue'
		try { $links = @(cmd /c dir /s /b /al "`"$Scratch\tree`"" 2>$null | Where-Object { $_ -and "$_" -notmatch 'File Not Found' }) } finally { $ErrorActionPreference = $savedPref }
		if ($links.Count) { throw "$($links[0]) is a link this runner does not know: take it away by hand (rmdir), then run again" }
	}
	cmd /c rmdir /s /q "`"$Scratch`""
	if (Test-Path $Scratch) { throw "could not clear $Scratch" }
}
Clear-Scratch
New-Item -ItemType Directory -Force $Scratch | Out-Null
[IO.File]::WriteAllText("$Scratch\release-build-run.txt", "deploy\tests\release-build-run.ps1's scratch folder: it replaces it.`n")
try {
	Write-Host "Scratch copy of client\ (all our content, as today)..."
	robocopy "$R\client" "$Scratch\client" /MIR /NFL /NDL /NJH /NJS /NP | Out-Null
	if ($LASTEXITCODE -ge 8) { throw "robocopy of client\ failed ($LASTEXITCODE)" }
	Write-Host "Scratch copy of the committed server files (all our content, as today)..."
	New-Item -ItemType Directory -Force "$Scratch\datapack-today" | Out-Null
	$a = Invoke-Native $git @('-C', $R, 'archive', '--format=tar', '-o', "$Scratch\datapack.tar", 'HEAD:deploy/server-overrides')
	if ($a.Exit -ne 0) { throw "git archive failed: $($a.Lines -join ' ')" }
	tar -xf "$Scratch\datapack.tar" -C "$Scratch\datapack-today"
	if ($LASTEXITCODE -ne 0) { throw 'tar failed' }
	Check (Test-Path "$Scratch\datapack-today\data\libs\systems\phase_regalia.lua") 'the scratch server files carry our held content (the Phase Regalia), as today'
	Check (@(Get-ChildItem "$Scratch\client\assets" -Filter 'sprites-*' | Where-Object { $_.Name -in @((Get-Content "$R\client\assets\lunaris-assets.json" -Raw | ConvertFrom-Json).files.sheets) }).Count -gt 0) 'the scratch client carries our installed objects (the Phase Regalia), as today'

	# the C5 stand-in, only while the committed Almanac still names its custom creatures
	$serverApp = "$R\server\data\items\appearances.dat"
	$probe = Invoke-Native $php @("$R\deploy\release\release-datapack.php", 'build', '--list', $list, '--out', "$Scratch\probe", '--server-appearances', $serverApp, '--source', "dir:$Scratch\datapack-today")
	$datapack = "$Scratch\datapack-today"
	if ($probe.Exit -ne 0) {
		Write-Host "C5's rework is not in the committed files yet: the runner's scratch copy gets a C5 stand-in (real creatures by name; test only)"
		$datapack = "$Scratch\datapack-c5"
		robocopy "$Scratch\datapack-today" $datapack /MIR /NFL /NDL /NJH /NJS /NP | Out-Null
		$standIn = @(
			@('data-otservbr-global\world\custom\lunaris-hall-of-phases-monster.xml', 'name="Moonbound Werehyaena"', 'name="Werehyaena"', 23),
			@('data-otservbr-global\world\custom\lunaris-hall-of-phases-monster.xml', 'name="Moonbound Shaman"', 'name="Werehyaena Shaman"', 16),
			@('data-otservbr-global\world\custom\lunaris-hall-of-phases-monster.xml', 'name="Phase Keeper"', 'name="Lich"', 12),
			@('data-otservbr-global\world\custom\lunaris-hall-of-phases-monster.xml', 'name="Moonwailer"', 'name="Banshee"', 9),
			@('data\libs\systems\moon_hunts.lua', 'creatures = { "moonbound werehyaena", "moonbound shaman", "phase keeper", "moonwailer" }', 'creatures = { "werehyaena", "werehyaena shaman", "lich", "banshee" }', 1),
			@('data-otservbr-global\lib\quests\almanac_fight.lua', 'name = "Antirra Grayhound",', 'name = "Ghazbaran",', 1),
			@('data-otservbr-global\lib\quests\almanac_fight.lua', 'fullMoonType = "Antirra Grayhound Full Moon",', 'fullMoonType = "Ghazbaran",', 1),
			@('data-otservbr-global\lib\quests\almanac_fight.lua', 'bound = "Bound Werehyaena",', 'bound = "Werehyaena",', 1),
			@('data-otservbr-global\lib\quests\almanac_fight.lua', 'race = 10001, -- her Bosstiary race (an archfoe)', 'race = 312, -- (the stand-in: Ghazbaran''s Bosstiary race)', 1),
			@('data-otservbr-global\lib\quests\almanac_hall.lua', 'A.ECHO = "antirra''s echo"', 'A.ECHO = "ghost"', 1)
		)
		foreach ($s in $standIn) {
			$f = "$datapack\$($s[0])"
			$text = [IO.File]::ReadAllText($f)
			$n = ([regex]::Matches($text, [regex]::Escape($s[1]))).Count
			if ($n -ne $s[3]) { throw "the C5 stand-in no longer fits $($s[0]) ($($s[1]): $n, not $($s[3])): C5 changed the files; update the stand-in or drop it" }
			[IO.File]::WriteAllText($f, $text.Replace($s[1], $s[2]), (New-Object Text.UTF8Encoding $false))
		}
	} else {
		Write-Host "The committed server files pass as they are (C5's rework is in): no stand-in"
	}

	# ---- the scratch tree: the build scripts, and junctions to what they only read ----
	$tree = "$Scratch\tree"
	New-Item -ItemType Directory -Force "$tree\deploy", "$tree\deploy\keys" | Out-Null
	foreach ($j in '_downloads', 'setup', 'website', 'tools', 'server', 'otclient') { New-Item -ItemType Junction -Path "$tree\$j" -Target "$R\$j" | Out-Null }
	New-Item -ItemType Junction -Path "$tree\client" -Target "$Scratch\client" | Out-Null
	foreach ($j in 'canary', 'bundle', 'ltc', 'assets') { New-Item -ItemType Junction -Path "$tree\deploy\$j" -Target "$R\deploy\$j" | Out-Null }
	if (-not $Old) { New-Item -ItemType Junction -Path "$tree\deploy\linux" -Target "$R\deploy\linux" | Out-Null }
	foreach ($f in 'config-settings.lua', 'SERVER-INFO.md', 'payments.example.php', 'discord.example.php', 'patch-standard-client.ps1') { Copy-Item "$R\deploy\$f" "$tree\deploy\$f" }
	# the test game key: this PC's server key (a test key file in the scratch tree, never at deploy\keys' production path)
	Copy-Item "$R\server\key.pub.txt" "$tree\deploy\keys\test-game-key.txt"
	if ($Old) {
		# today's scripts: that commit's build-bundle.ps1 and install.sh (it reads deploy\server-overrides in place)
		New-Item -ItemType Directory -Force "$tree\deploy\linux" | Out-Null
		foreach ($f in Get-ChildItem "$R\deploy\linux" -File) { Copy-Item $f.FullName "$tree\deploy\linux\$($f.Name)" }
		foreach ($rel in 'deploy/build-bundle.ps1', 'deploy/linux/install.sh') {
			$show = Invoke-Native $git @('-C', $R, 'show', "${Old}:$rel")
			if ($show.Exit -ne 0) { throw "git show ${Old}:$rel failed" }
			[IO.File]::WriteAllText("$tree\$($rel.Replace('/', '\'))", (($show.Lines -join "`n") + "`n"), (New-Object Text.UTF8Encoding $false))
		}
		New-Item -ItemType Junction -Path "$tree\deploy\server-overrides" -Target $datapack | Out-Null
		Write-Host "Today's scripts: build-bundle.ps1 and install.sh of $Old"
	} else {
		Copy-Item "$R\deploy\build-bundle.ps1" "$tree\deploy\build-bundle.ps1"
		New-Item -ItemType Directory -Force "$tree\deploy\release" | Out-Null
		foreach ($f in Get-ChildItem "$R\deploy\release" -File) { Copy-Item $f.FullName "$tree\deploy\release\$($f.Name)" }
	}

	# one build-bundle.ps1 run of the scratch tree, its output in a log; its exit code
	function Invoke-Bundle([string]$name, [string[]]$more) {
		$log = "$Scratch\$name.log"
		$p = Start-Process -FilePath 'powershell.exe' -ArgumentList (@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$tree\deploy\build-bundle.ps1`"") + $more) -RedirectStandardOutput $log -RedirectStandardError "$log.err" -NoNewWindow -PassThru
		# (Windows PowerShell gives no ExitCode unless the process handle was taken while it ran)
		$null = $p.Handle
		$p.WaitForExit()
		return $p.ExitCode
	}

	# ---- the build ----
	$out = "$tree\deploy\out"
	# an earlier build's files at the names that are uploaded (the adversarial review's M1): the build moves them aside
	New-Item -ItemType Directory -Force $out | Out-Null
	$staleNames = @('tibiaot-bundle.tar.gz', 'LunarisOT-client.zip', 'LunarisClient-4.1-windows.zip')
	foreach ($n in $staleNames) { [IO.File]::WriteAllText("$out\$n", 'an earlier build (stale)') }
	if ($Old) {
		$code = Invoke-Bundle 'build' @()
		Write-Host "  today's build-bundle.ps1: exit $code"
		# today's -Domain would sign a stable release with stable-a: its Standard Client package instead, by the same
		# function it calls (deploy\ltc\client-assets.ps1 New-StandardClientStage of client\)
		. "$R\deploy\ltc\client-assets.ps1"
		$null = New-StandardClientStage -Client "$Scratch\client" -To "$Scratch\old-standard\LunarisOT-client"
	} else {
		$code = Invoke-Bundle 'build' @('-Out', "`"$out`"", '-DatapackSource', "`"dir:$datapack`"", '-Domain', 'release-test.invalid', '-GameKeyFile', "`"$tree\deploy\keys\test-game-key.txt`"", '-UpdateChannel', 'test')
		Write-Host "  build-bundle.ps1: exit $code"
	}
	Check ($code -eq 0) "the build finishes ($Scratch\build.log)"
	# (each build folder by name first: PowerShell 5.1 lists nothing for "<out>\build-*\previous" -File)
	$moved = @(Get-ChildItem $out -Directory -Filter 'build-*' | ForEach-Object { Get-ChildItem "$($_.FullName)\previous" -File -ErrorAction SilentlyContinue } | Where-Object { $_.Name -in $staleNames })
	$stale = @($staleNames | Where-Object { (Test-Path "$out\$_") -and [IO.File]::ReadAllText("$out\$_") -eq 'an earlier build (stale)' })
	Check ($moved.Count -eq $staleNames.Count -and $stale.Count -eq 0) "the earlier build's files at the upload names are moved aside, none left there ($($moved.Count) moved, $($stale.Count) left)"

	# ---- nothing held reaches any artifact ----
	$x = "$Scratch\x"
	New-Item -ItemType Directory -Force "$x\bundle" | Out-Null
	tar -xzf "$out\tibiaot-bundle.tar.gz" -C "$x\bundle"
	$b = "$x\bundle\tibiaot-bundle"
	$bundleApp = "$b\server-overrides\data\items\appearances.dat"
	Check (Test-Path $bundleApp) "the bundle carries the release's server appearances (data\items\appearances.dat)"
	$c = Invoke-Native $boss @('release-check', '-list', $list, '-src', "$R\deploy\assets\lunaris", '-server', $bundleApp, '-assets', "$b\creatureimages\assets", '-files', "$b\creatureimages")
	Check ($c.Exit -eq 0) "the bundle's creature pictures and server appearances hold nothing held ($(@($c.Lines | Where-Object { $_ -match 'HELD' }).Count) held)"
	$c = Invoke-Native $php @("$R\deploy\release\release-datapack.php", 'check', '--list', $list, '--dir', "$b\server-overrides")
	Check ($c.Exit -eq 0) "the bundle's server files hold nothing held ($(($c.Lines | Select-Object -First 1)))"
	$held = if (Test-Path "$b\release-held.txt") { @([IO.File]::ReadAllLines("$b\release-held.txt") | Where-Object { $_ }) } else { @() }
	Check ($held -contains 'data/libs/systems/phase_regalia.lua' -and $held -contains 'data-otservbr-global/monster/quests/almanac/antirra_grayhound.lua' -and $held.Count -eq 10) "the bundle's release-held.txt names the 10 held files ($($held.Count))"
	$install = if (Test-Path "$b\install.sh") { [IO.File]::ReadAllText("$b\install.sh") } else { '' }
	Check ($install -notmatch '(?m)^\s*set_lua toggleMapCustom false' -and $install.Contains("# --- the release's server files")) "the bundle's install.sh turns custom maps on and moves held files out"
	Check (Test-Path "$b\server-overrides\data-otservbr-global\world\custom\lunaris-hall-of-phases.otbm") 'the Hall of Phases is in the bundle (D99)'
	if ($Old) {
		$c = Invoke-Native $boss @('release-check', '-list', $list, '-src', "$R\deploy\assets\lunaris", '-server', $bundleApp, '-assets', "$Scratch\old-standard\LunarisOT-client\assets", '-files', "$Scratch\old-standard\LunarisOT-client")
		Check ($c.Exit -eq 0) "today's Standard Client package holds nothing held ($(@($c.Lines | Where-Object { $_ -match 'HELD' }).Count) held)"
	} else {
		New-Item -ItemType Directory -Force "$x\standard" | Out-Null
		tar -xf "$out\LunarisOT-client.zip" -C "$x\standard"
		$c = Invoke-Native $boss @('release-check', '-list', $list, '-src', "$R\deploy\assets\lunaris", '-server', $bundleApp, '-assets', "$x\standard\LunarisOT-client\assets", '-files', "$x\standard\LunarisOT-client")
		Check ($c.Exit -eq 0) "the Standard Client's zip holds nothing held ($(@($c.Lines | Where-Object { $_ -match 'HELD' }).Count) held)"
		Check (-not (Get-ChildItem "$x\standard" -Recurse -File -Filter 'clientoptions.json')) 'the Standard Client''s zip holds no personal settings'
		$zips = @(Get-ChildItem $out -Filter 'LunarisClient-*-windows.zip')
		Check ($zips.Count -ge 1) "the Lunaris Client's zip is made ($($zips.Name -join ', '))"
		foreach ($z in $zips) {
			$zx = "$x\$($z.BaseName)"
			New-Item -ItemType Directory -Force $zx | Out-Null
			tar -xf $z.FullName -C $zx
			$c = Invoke-Native $boss @('release-check', '-list', $list, '-src', "$R\deploy\assets\lunaris", '-server', $bundleApp, '-assets', "$zx\LunarisClient\data\things\1511", '-files', "$zx\LunarisClient")
			Check ($c.Exit -eq 0) "$($z.Name) holds nothing held ($(@($c.Lines | Where-Object { $_ -match 'HELD' }).Count) held)"
		}
		# the release check's stamp (deploy\ltc\release-stamp.ps1: what release-update.ps1 -Channel stable and a release
		# Setup ask for) beside the built client, matching its game files
		. "$R\deploy\ltc\release-stamp.ps1"
		$stampWhy = 'it matches'
		try { $null = Assert-ReleaseStamp "$out\LunarisClient" } catch { $stampWhy = "$($_.Exception.Message)" }
		Check ($stampWhy -eq 'it matches') "the release check's stamp lies beside the built Lunaris Client ($stampWhy)"
		$up = "$out\update-upload"
		$ok = Test-Path "$up\test\release.json"
		$objs = 0; $things = 0; $bad = @()
		if ($ok) {
			$env1 = [IO.File]::ReadAllText("$up\test\release.json") | ConvertFrom-Json
			$pl = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($env1.payload)) | ConvertFrom-Json
			$named = @{}
			foreach ($l in $pl.lists.PSObject.Properties) {
				foreach ($e in ([IO.File]::ReadAllText("$up\lists\$($l.Value.sha256).json") | ConvertFrom-Json).files) {
					$named[$e.h] = $true
					if ($e.p.StartsWith('data/things/1511/')) {
						$things++
						$zf = "$x\$($zips[0].BaseName)\LunarisClient\" + $e.p.Replace('/', '\')
						if (-not (Test-Path -LiteralPath $zf) -or (Get-FileHash -LiteralPath $zf -Algorithm SHA256).Hash.ToLower() -ne $e.h) { $bad += $e.p }
					}
				}
			}
			$objs = @(Get-ChildItem "$up\objects" -File).Count
			$extra = @(Get-ChildItem "$up\objects" -File | Where-Object { -not $named.ContainsKey($_.Name) })
			Check ($extra.Count -eq 0) "the feed's upload folder holds only the objects its release names ($objs objects, $($extra.Count) others)"
		}
		Check ($ok -and $things -gt 100 -and $bad.Count -eq 0) "the feed's upload folder: every game file it names is the zip's ($things game files, $($bad.Count) different)"
		Check ((Test-Path "$out\update") -and -not (Test-Path "$out\update\stable")) 'the test build signed only the test channel (no stable release in its scratch feed)'
	}

	# ---- the build stops when a held piece is let in on purpose (the new build only: today's has no check) ----
	if (-not $Old) {
		$letIn = @(
			@{ Name = 'the custom creatures still spawned (no C5 rework)'; Datapack = "$Scratch\datapack-today"; Edit = $null; List = $list; Client = $null; Expect = 'the held creature "moonbound' },
			@{ Name = 'a held global smuggled in under another file name'; Datapack = 'copy'; Edit = { param($d) [IO.File]::WriteAllText("$d\data\libs\systems\moon_regalia.lua", "PhaseRegalia = {}`n") }; List = $list; Client = $null; Expect = 'the held global PhaseRegalia is defined' },
			@{ Name = 'an item id of ours in items.xml'; Datapack = 'copy'; Edit = { param($d) $x2 = [IO.File]::ReadAllText("$d\data\items\items.xml"); [IO.File]::WriteAllText("$d\data\items\items.xml", $x2.Replace('</items>', "`t<item id=`"64030`" name=`"moon trinket`"/>`n</items>")) }; List = $list; Client = $null; Expect = 'item 64030 is ours and not launched' },
			@{ Name = 'a paused source launched (regalia-zenith-helm, D93)'; Datapack = $datapack; Edit = $null; List = 'paused'; Client = $null; Expect = 'keeps out (D93)' },
			@{ Name = 'a client whose install record is lost (our objects look like CipSoft''s)'; Datapack = $datapack; Edit = $null; List = $list; Client = 'lost'; Expect = 'no lunaris-assets.json says what was installed' }
		)
		$i = 0
		foreach ($case in $letIn) {
			$i++
			$dp = $case.Datapack
			if ($dp -eq 'copy') {
				$dp = "$Scratch\letin-$i-datapack"
				robocopy $datapack $dp /MIR /NFL /NDL /NJH /NJS /NP | Out-Null
				& $case.Edit $dp
			}
			# (an earlier build's bundle at the name that is uploaded: a stopped build must not leave it there either)
			New-Item -ItemType Directory -Force "$Scratch\letin-$i" | Out-Null
			[IO.File]::WriteAllText("$Scratch\letin-$i\tibiaot-bundle.tar.gz", 'an earlier build (stale)')
			$args2 = @('-Out', "`"$Scratch\letin-$i`"", '-DatapackSource', "`"dir:$dp`"")
			if ($case.List -eq 'paused') {
				# (the list as it is plus one launched source, written by PHP so every other value stays exactly as it was)
				[IO.File]::WriteAllText("$Scratch\paused.php", '<?php $l = json_decode(file_get_contents($argv[1]), true); $l["launch"][0]["sources"] = ["regalia-zenith-helm"]; file_put_contents($argv[2], json_encode($l, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES));')
				& $php "$Scratch\paused.php" $list "$Scratch\list-paused.json"
				if ($LASTEXITCODE -ne 0) { throw 'the paused list could not be written' }
				$args2 += @('-ReleaseList', "`"$Scratch\list-paused.json`"")
			}
			if ($case.Client -eq 'lost') {
				$lost = "$Scratch\client-lost"
				robocopy "$Scratch\client" $lost /MIR /NFL /NDL /NJH /NJS /NP | Out-Null
				[IO.File]::Delete("$lost\assets\lunaris-assets.json")
				$args2 += @('-ClientDir', "`"$lost`"")
			}
			$code = Invoke-Bundle "letin-$i" $args2
			$packed = @(Get-ChildItem "$Scratch\letin-$i" -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.gz', '.zip' })
			$log = (@(Get-Content "$Scratch\letin-$i.log", "$Scratch\letin-$i.log.err" -ErrorAction SilentlyContinue) -join "`n")
			Check ($code -ne 0 -and $packed.Count -eq 0 -and $log.Contains($case.Expect)) "the build stops, nothing packed: $($case.Name), for its own reason ($($case.Expect)) (exit $code; $Scratch\letin-$i.log)"
		}

		# ---- a git:HEAD build reads the list as the commit has it (the adversarial review's M2) ----
		# the scratch tree's working copy of the list launches a paused source (as another chat's unsaved edit could); a
		# build of the commit (git:HEAD, no -ReleaseList) must not see it: no "keeps out (D93)" refusal, and its list is
		# the commit's, byte for byte. (Until C5's rework is committed, that build then stops on the Almanac's creatures.)
		$treeList = "$tree\deploy\release\release-list.json"
		$savedList = [IO.File]::ReadAllBytes($treeList)
		try {
			& $php "$Scratch\paused.php" $list $treeList
			if ($LASTEXITCODE -ne 0) { throw 'the paused list could not be written' }
			$code = Invoke-Bundle 'from-git' @('-Out', "`"$Scratch\from-git`"", '-DatapackSource', 'git:HEAD')
			$log = (@(Get-Content "$Scratch\from-git.log", "$Scratch\from-git.log.err" -ErrorAction SilentlyContinue) -join "`n")
			$taken = @(Get-ChildItem "$Scratch\from-git\build-*\from-git\deploy\release\release-list.json" -ErrorAction SilentlyContinue)
			$show = Invoke-Native $git @('-C', $R, 'show', 'HEAD:deploy/release/release-list.json')
			$same = $taken.Count -eq 1 -and $show.Exit -eq 0 -and ([IO.File]::ReadAllText($taken[0].FullName) -replace "`r`n", "`n").TrimEnd() -eq ($show.Lines -join "`n").TrimEnd()
			Check ($log.Contains('as HEAD has them') -and -not $log.Contains('keeps out (D93)') -and $same) "a git:HEAD build reads the release list as the commit has it, not the working copy's (exit $code; $Scratch\from-git.log)"
		} finally {
			[IO.File]::WriteAllBytes($treeList, $savedList)
		}

		# ---- build-ltc.ps1's own check stops a client whose game files hold something held ----
		# (the scratch copy of client\, all our content in it, as build-ltc's -ClientDir; a test build into scratch)
		$app = @(Get-ChildItem $out -Directory -Filter 'build-*' | ForEach-Object { "$($_.FullName)\release\server\appearances.dat" } | Where-Object { Test-Path $_ })
		$ltcOut = "$Scratch\ltc-held"
		$ltcLog = "$Scratch\ltc-held.log"
		$p = Start-Process -FilePath 'powershell.exe' -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$R\deploy\ltc\build-ltc.ps1`"", '-Out', "`"$ltcOut`"", '-ClientDir', "`"$Scratch\client`"",
			'-LoginUrl', 'http://127.0.0.1:8088/login', '-SettingsName', 'lunarisclient-relheld', '-Exe', 'C:\ltcb\bin\otclient_gl_x64.exe', '-Channel', 'test', '-ReleaseList', "`"$list`"", '-ReleaseServer', "`"$($app[0])`"") -RedirectStandardOutput $ltcLog -RedirectStandardError "$ltcLog.err" -NoNewWindow -PassThru
		$null = $p.Handle
		$p.WaitForExit()
		$text = (@(Get-Content $ltcLog, "$ltcLog.err" -ErrorAction SilentlyContinue) -join "`n")
		Check ($app.Count -eq 1 -and $p.ExitCode -ne 0 -and $text.Contains("the release check found held content in the Lunaris Client's game files") -and $text.Contains('object:64000') -and
			-not (Test-Path "$ltcOut\LunarisClient-4.1-windows.zip") -and -not (Test-Path "$ltcOut\LunarisClient.release-check.json")) "build-ltc.ps1 stops a client that holds held objects: no zip, no stamp (exit $($p.ExitCode); $ltcLog)"
	}
} finally {
	# ---- what must be unchanged ----
	foreach ($p in $protected) {
		Check ((Get-TreeHash $p) -eq $before[$p]) "unchanged: $p"
	}
	if (-not $Keep) {
		Clear-Scratch
	} else {
		# kept for a look, but never with links into the repository's real folders, nor with an installable bundle built on
		# the C5 stand-in under its real name (the adversarial review's M3, 2026-10-08)
		Remove-ScratchLinks
		# (only the build outputs' own folders, none recursed into, none a link: never through to the real deploy\out)
		$outs = @("$Scratch\tree\deploy\out", "$Scratch\from-git") + @(Get-ChildItem $Scratch -Directory -Filter 'letin-*' -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^letin-\d+$' } | ForEach-Object { $_.FullName })
		foreach ($o in $outs) {
			$item = Get-Item -LiteralPath $o -Force -ErrorAction SilentlyContinue
			if (-not $item -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { continue }
			foreach ($b in Get-ChildItem -LiteralPath $o -File -Filter 'tibiaot-bundle.tar.gz*') {
				Rename-Item -LiteralPath $b.FullName -NewName ('TEST-ONLY-' + $b.Name)
			}
		}
		[IO.File]::WriteAllText("$Scratch\TEST-ONLY.txt", "Test output of deploy\tests\release-build-run.ps1: never upload or install anything here (its server files may carry the C5 stand-in, real creatures put in by name, which the owner never approved).`n")
		Write-Host "Kept: $Scratch (its links removed, its bundles renamed TEST-ONLY-*)"
	}
}
if ($script:failed) { Write-Host "release-build-run: $($script:failed) failed"; exit 1 }
Write-Host 'release-build-run: all passed'
