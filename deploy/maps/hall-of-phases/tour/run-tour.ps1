# The Hall of Phases tour (C2 map chat, 2026-10-05): the Lunaris Client logs in Bot Tester 8 and takes a screenshot
# of every view the server test deploy/tests/al0_tour.lua moves it to (pass 1 in full light: the named views and a
# cover of every walkable square; pass 2 with a light spell's light; the wing with the moon's road). The pictures,
# named by their views and cropped to the map, land in logs\hop-tour-<stamp>\ (full window: full\, map only: map\).
#   powershell -ExecutionPolicy Bypass -File deploy\maps\hall-of-phases\tour\run-tour.ps1 [-Client <folder>] [-Test al0_tour_web]
# (-Test al0_tour_web: only the website's views, deploy/tests/al0_tour_web.lua)
# (-Test al_staged: C3's staged pictures, deploy/tests/al_staged.lua, with its party: -Bots 3. The client keeps the
#  health bars on and the game's own light, hides the names (the test names never show), and takes a burst of frames
#  where the camera faces east: each burst becomes an animated GIF in gif\ (deploy/marketing/banners/
#  finish.php, GD only))
# Needs Canary started with /test (deploy\tests\run.ps1 -Restart once) and the Hall of Phases map loaded. The
# credentials file the client reads exists for the run only and is deleted at the end (never printed); the module is
# removed from the client folder again.
param([string]$Client = '', [ValidateSet('al0_tour', 'al0_tour_web', 'al_staged')][string]$Test = 'al0_tour', [int]$Bots = 0)
$ErrorActionPreference = 'Stop'
$R = (Resolve-Path "$PSScriptRoot\..\..\..\..").Path
$client = if ($Client) { (Resolve-Path $Client).Path } else { "$R\deploy\out\LunarisClient" }
$exe = "$client\LunarisClient.exe"
if (-not (Test-Path $exe)) { throw "The Lunaris Client is not built at $client (deploy\ltc\build-ltc.ps1)" }
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
$logName = if ($compact) { "$compact.log" } else { 'lunarisclient.log' }
. "$R\deploy\ltc\feasibility\client-key-check.ps1"
Assert-ClientGameKey $client ''
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$out = "$R\logs\hop-tour-$stamp"
New-Item -ItemType Directory -Force "$out\full", "$out\map" | Out-Null

function Invoke-Sql([string]$query) {
	$pw = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary canary --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
}
function Get-OurClient { Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe } }
function Get-CanaryLog { Get-ChildItem "$R\logs\canary-2*.log" -Exclude *.err.log -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 1 }
function Read-LogFrom($path, [long]$from) {
	$fs = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
	try {
		if ($from -gt $fs.Length) { $from = 0 }
		[void]$fs.Seek($from, [IO.SeekOrigin]::Begin)
		return (New-Object IO.StreamReader($fs)).ReadToEnd()
	} finally { $fs.Dispose() }
}

if (Get-OurClient) { throw 'The Lunaris Client is already running from this folder' }
if ((Invoke-Sql "SELECT COUNT(*) FROM players_online po JOIN players p ON p.id = po.player_id WHERE p.name = 'Bot Tester 8'") -ne '0') { throw 'Bot Tester 8 is online' }

$mod = "$client\mods\lunaris_tour"
New-Item -ItemType Directory -Force $mod | Out-Null
Copy-Item "$PSScriptRoot\lunaris_tour.otmod", "$PSScriptRoot\tour.lua" $mod -Force
$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
$staged = if ($Test -eq 'al_staged') { "staged`n" } else { '' }
[IO.File]::WriteAllText("$mod\creds.txt", "@bot8`n$botPassword`nBot Tester 8`n$staged", (New-Object Text.UTF8Encoding $false))
$botPassword = $null
Remove-Item "$client\$logName" -ErrorAction SilentlyContinue

$log = Get-CanaryLog
$mark = $log.Length
$helper = $null
try {
	$runArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$R\deploy\tests\run.ps1", '-Seconds', '420')
	if ($Bots -gt 0) { $runArgs += @('-Bots', "$Bots") }
	$helper = Start-Process powershell.exe -ArgumentList ($runArgs + @($Test)) `
		-RedirectStandardOutput "$out\server-helper.txt" -RedirectStandardError "$out\server-helper.err.txt" -WindowStyle Hidden -PassThru
	$deadline = (Get-Date).AddSeconds(90)
	while ((Get-Date) -lt $deadline -and -not (Read-LogFrom $log.FullName $mark).Contains("[test $Test] START")) { Start-Sleep -Milliseconds 500 }
	if (-not (Read-LogFrom $log.FullName $mark).Contains("[test $Test] START")) { throw "the server test did not start (Canary without /test? run deploy\tests\run.ps1 -Restart once)" }
	$otc = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
	# the mouse off the map (the client marks the square under it)
	Add-Type -AssemblyName System.Windows.Forms
	[System.Windows.Forms.Cursor]::Position = New-Object System.Drawing.Point 0, 0
	$deadline = (Get-Date).AddSeconds(480)
	while ((Get-Date) -lt $deadline) {
		Start-Sleep 3
		$text = Read-LogFrom $log.FullName $mark
		if ($text.Contains("[test $Test] DONE")) { break }
		if ($otc.HasExited) { Write-Host 'the client exited early'; break }
	}
	# (the server logs the character out at the end and the client closes itself; give it the time)
	for ($i = 0; $i -lt 10 -and -not $otc.HasExited; $i++) { Start-Sleep 1 }
} finally {
	try { Remove-Item "$mod\creds.txt" -ErrorAction SilentlyContinue } catch {}
	try { Get-OurClient | Stop-Process -Force -ErrorAction SilentlyContinue } catch {}
	Start-Sleep 2
	try { Remove-Item $mod -Recurse -Force -ErrorAction SilentlyContinue } catch {}
	try { if ($helper) { $helper | Wait-Process -Timeout 30 -ErrorAction SilentlyContinue } } catch {}
	# the tour wears the empty item 2187 as its outfit and puts the character's own back before it logs it out; after
	# an interrupted run the seed outfit (setup/bot-accounts.local.sql) is written back once it is out of the game
	try {
		for ($i = 0; $i -lt 20 -and (Invoke-Sql "SELECT COUNT(*) FROM players_online po JOIN players p ON p.id = po.player_id WHERE p.name = 'Bot Tester 8'") -ne '0'; $i++) { Start-Sleep 2 }
		Invoke-Sql "UPDATE players SET looktype = 130, lookhead = 78, lookbody = 106, looklegs = 116, lookfeet = 95 WHERE name = 'Bot Tester 8' AND looktype <> 130"
	} catch { Write-Host "Bot Tester 8's outfit not checked: $_" }
}

# the client's log and its screenshots; each VIEW of the server test is matched to the first later SHOT at its square
Copy-Item "$client\$logName" "$out\client.log" -ErrorAction SilentlyContinue
$clientLog = if (Test-Path "$out\client.log") { [IO.File]::ReadAllText("$out\client.log") } else { '' }
$writeDir = [regex]::Match($clientLog, '\[TOUR\] start; write dir (.+?)\r?\n').Groups[1].Value.Trim()
$shots = @()
foreach ($m in [regex]::Matches($clientLog, '\[TOUR\] SHOT (\d+) (\S+) at (\d+),(\d+),(\d+) light (\S+) map (\S+)')) {
	$shots += [pscustomobject]@{ N = [int]$m.Groups[1].Value; File = $m.Groups[2].Value; Pos = "$($m.Groups[3].Value),$($m.Groups[4].Value),$($m.Groups[5].Value)"; Map = $m.Groups[7].Value; Used = $false }
}
$views = @()
foreach ($m in [regex]::Matches((Read-LogFrom $log.FullName $mark), 'VIEW (\d+) (\S+) (\d+,\d+,\d+) (\d+)')) {
	$views += [pscustomobject]@{ N = [int]$m.Groups[1].Value; Name = $m.Groups[2].Value; Pos = $m.Groups[3].Value; Light = [int]$m.Groups[4].Value }
}
Add-Type -AssemblyName System.Drawing
$k = 0
$missing = @()
foreach ($v in $views) {
	while ($k -lt $shots.Count -and $shots[$k].Pos -ne $v.Pos) { $k++ }
	if ($k -ge $shots.Count) { $missing += $v.Name; $k = 0; continue }
	$s = $shots[$k]; $k++
	$src = Get-ChildItem $writeDir -Recurse -Filter $s.File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
	if (-not $src) { $missing += $v.Name; continue }
	$name = '{0:D3}_{1}' -f $v.N, $v.Name
	Copy-Item $src.FullName "$out\full\$name.png"
	$c = $s.Map -split ','
	if ($c.Count -eq 4) {
		$img = [Drawing.Image]::FromFile($src.FullName)
		try {
			$rect = New-Object Drawing.Rectangle ([int]$c[0]), ([int]$c[1]), ([int]$c[2]), ([int]$c[3])
			$bmp = New-Object Drawing.Bitmap $rect.Width, $rect.Height
			$g = [Drawing.Graphics]::FromImage($bmp)
			$g.DrawImage($img, (New-Object Drawing.Rectangle 0, 0, $rect.Width, $rect.Height), $rect, [Drawing.GraphicsUnit]::Pixel)
			$g.Dispose()
			$bmp.Save("$out\map\$name.png", [Drawing.Imaging.ImageFormat]::Png)
			$bmp.Dispose()
		} finally { $img.Dispose() }
	}
}
# the bursts (staged pictures, the camera facing east): each one's frames cropped to the map, sampled to the game's
# own pixels (shots.ps1) and joined into a GIF that loops (deploy/marketing/banners/finish.php, GD only), 1x and 2x,
# named by the view at its square
$bursts = @{}
foreach ($m in [regex]::Matches($clientLog, '\[TOUR\] BURST (\d+) (\d+) (\S+) at (\d+),(\d+),(\d+) map (\S+)')) {
	$id = [int]$m.Groups[1].Value
	if (-not $bursts.ContainsKey($id)) { $bursts[$id] = @() }
	$bursts[$id] += [pscustomobject]@{ Frame = [int]$m.Groups[2].Value; File = $m.Groups[3].Value; Pos = "$($m.Groups[4].Value),$($m.Groups[5].Value),$($m.Groups[6].Value)"; Map = $m.Groups[7].Value }
}
if ($bursts.Count -gt 0) {
	. "$PSScriptRoot\shots.ps1"
	New-Item -ItemType Directory -Force "$out\gif" | Out-Null
	foreach ($id in ($bursts.Keys | Sort-Object)) {
		$list = @($bursts[$id] | Sort-Object Frame)
		$viewName = ($views | Where-Object { $_.Pos -eq $list[0].Pos } | Select-Object -First 1).Name
		if (-not $viewName) { $viewName = "burst_$id" }
		$dir = "$out\burst\$viewName"
		New-Item -ItemType Directory -Force $dir | Out-Null
		$one = @(); $two = @()
		foreach ($f in $list) {
			$src = Get-ChildItem $writeDir -Recurse -Filter $f.File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
			$c = $f.Map -split ','
			if (-not $src -or $c.Count -ne 4) { continue }
			$img = [Drawing.Image]::FromFile($src.FullName)
			try {
				$rect = New-Object Drawing.Rectangle ([int]$c[0]), ([int]$c[1]), ([int]$c[2]), ([int]$c[3])
				$bmp = New-Object Drawing.Bitmap $rect.Width, $rect.Height
				$g = [Drawing.Graphics]::FromImage($bmp)
				$g.DrawImage($img, (New-Object Drawing.Rectangle 0, 0, $rect.Width, $rect.Height), $rect, [Drawing.GraphicsUnit]::Pixel)
				$g.Dispose()
				$crop = '{0}\map_{1:D2}.png' -f $dir, $f.Frame
				$bmp.Save($crop, [Drawing.Imaging.ImageFormat]::Png)
				$bmp.Dispose()
			} finally { $img.Dispose() }
			$one += ConvertTo-GamePixels $crop ('{0}\1x_{1:D2}.png' -f $dir, $f.Frame) -Scale 1
			$two += ConvertTo-GamePixels $crop ('{0}\2x_{1:D2}.png' -f $dir, $f.Frame) -Scale 2
		}
		if ($one.Count -gt 0) {
			& "$R\tools\php\php.exe" "$R\deploy\marketing\banners\finish.php" gif "$out\gif\$viewName-1x.gif" 15 480 352 1 @one | Out-Null
			& "$R\tools\php\php.exe" "$R\deploy\marketing\banners\finish.php" gif "$out\gif\$viewName.gif" 15 960 704 1 @two | Out-Null
			Write-Host ("burst {0}: {1} frames -> gif\{0}.gif" -f $viewName, $one.Count)
		}
	}
}
Write-Host ("views {0}, shots {1}, saved {2}, missing {3}" -f $views.Count, $shots.Count, (Get-ChildItem "$out\full").Count, $missing.Count)
if ($missing) { Write-Host ('missing: ' + ($missing -join ', ')) }
$clientErrors = @([regex]::Matches($clientLog, '(?m)^.*\[error\].*$') | Where-Object { $_.Value -notmatch 'Invalid thing type client id 0' })
Write-Host ("client log errors: {0}" -f $clientErrors.Count)
$clientErrors | Select-Object -First 10 | ForEach-Object { Write-Host "  $($_.Value)" }
Select-String -Path "$out\server-helper.txt" -Pattern "$Test\] (PASS|FAIL|DONE)" | ForEach-Object { Write-Host $_.Line }
Write-Host "Results in $out"
