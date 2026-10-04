# The Lunaris Client on the Android emulator (LunarisPhone, D53), one step per call (wheel chat, 2026-10-03). Works with
# a test APK that carries the phone test mod (build-ltc.ps1 -TestMods deploy\ltc\feasibility\phone_test), and the
# emulator running with root (the google_apis image: `adb root`).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\phone.ps1 -Do <step> [arguments]
#     install -Apk <file>          adb install -r (keeps the app's data, as an update does)
#     start / stop                 starts the app (and waits -Wait seconds) / stops it
#     files                        the app's files: settings folder, game_data's version file, a few game files
#     login [-Account @bot7 -Character "Bot Tester 7"]   our servers through adb reverse; the account's password is read
#                                  from setup\bot-accounts.local.sql into a file on the phone (never printed), removed
#                                  again once the character is in the game
#     lua -Code "<Lua>"            runs Lua in the client (the mod's cmd.txt) and prints its "[PHONE]" lines
#     tap -X <ui> -Y <ui>          a tap at UI coordinates (the client's own; converted with its screen line)
#     tapid -Name <widget id>      a tap on the middle of the shown widget with that id (its place read just before)
#     hold -X <ui> -Y <ui> [-Ms]   a long press (OTClient turns a still press of about 0.5 s into a right click)
#     drag -X -Y -X2 -Y2 [-Ms]     a finger drag between UI coordinates
#     shot -Name <name>            a picture of the phone's screen into -Dir (default logs\phone-<date>)
#     logcat                       errors of the app since it started (crashes, Lua errors in the client's log)
param(
	[Parameter(Mandatory = $true)][ValidateSet('install', 'start', 'stop', 'files', 'login', 'lua', 'tap', 'tapid', 'hold', 'drag', 'shot', 'logcat')][string]$Do,
	[string]$Apk = '',
	[string]$Code = '',
	[double]$X = 0, [double]$Y = 0, [double]$X2 = 0, [double]$Y2 = 0, [int]$Ms = 1500,
	[string]$Name = 'screen',
	[string]$Dir = '',
	[string]$Account = '@bot7',
	[string]$Character = 'Bot Tester 7',
	[int]$Wait = 20,
	[string]$Settings = 'lunarisclient-wheel'
)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$adbExe = "$R\tools\android-sdk\platform-tools\adb.exe"
$package = 'com.lunarisot.client'
$files = "/data/data/$package/files"
$mod = "$files/game_data/mods/lunaris_phone_test"
$logFile = "$files/game_data/$Settings.log"
if (-not $Dir) { $Dir = "$R\logs\phone-$(Get-Date -Format 'yyyyMMdd')" }
$tmp = [IO.Path]::GetTempPath()

function Adb([string[]]$arguments) {
	$out = Join-Path $tmp ('adb-' + [guid]::NewGuid().ToString('N') + '.txt')
	$p = Start-Process -FilePath $adbExe -ArgumentList $arguments -RedirectStandardOutput $out -RedirectStandardError "$out.err" -NoNewWindow -Wait -PassThru
	$text = [IO.File]::ReadAllText($out) + [IO.File]::ReadAllText("$out.err")
	[IO.File]::Delete($out); [IO.File]::Delete("$out.err")
	if ($p.ExitCode -ne 0) { throw "adb $($arguments -join ' ') failed: $text" }
	return $text
}
function Push-Text([string]$devicePath, [string]$content) {
	$local = Join-Path $tmp ('push-' + [guid]::NewGuid().ToString('N') + '.txt')
	[IO.File]::WriteAllText($local, $content, (New-Object Text.UTF8Encoding $false))
	try { Adb @('push', "`"$local`"", $devicePath) | Out-Null } finally { [IO.File]::Delete($local) }
	Adb @('shell', "chmod 644 $devicePath") | Out-Null
}
# (no log yet right after an update unpacks the game files: an empty text, not a failure, or `login` stopped before
# it removed the password file)
function Get-Log { return Adb @('shell', "cat $logFile 2>/dev/null; true") }
# the client's screen line ("[PHONE] screen ui W H window W H") and the window's place on the phone (the camera
# cut-out shifts it): device = left + ui * scale
function Get-Screen {
	Push-Text "$mod/cmd.txt" ("-- " + [guid]::NewGuid() + "`nscreen()")
	Start-Sleep -Milliseconds 1200
	$line = ((Get-Log) -split "`n" | Select-String '\[PHONE\] screen ui (\d+) (\d+) window (\d+) (\d+)' | Select-Object -Last 1)
	if (-not $line) { throw 'the client did not answer (is the test build running?)' }
	$m = $line.Matches[0].Groups
	$frame = [regex]::Match((Adb @('shell', 'dumpsys window windows')), "$package/com\.otclient\.MainActivity[\s\S]*?frame=\[(\d+),(\d+)\]\[(\d+),(\d+)\]")
	return @{ uiW = [double]$m[1].Value; uiH = [double]$m[2].Value; winW = [double]$m[3].Value; winH = [double]$m[4].Value; left = [double]$frame.Groups[1].Value; top = [double]$frame.Groups[2].Value }
}
function To-Device($s, [double]$ux, [double]$uy) {
	return @([int]($s.left + $ux * $s.winW / $s.uiW), [int]($s.top + $uy * $s.winH / $s.uiH))
}

switch ($Do) {
	'install' {
		if (-not (Test-Path $Apk)) { throw "no APK at $Apk" }
		Adb @('install', '-r', "`"$((Resolve-Path $Apk).Path)`"") | Write-Host
		(Adb @('shell', "dumpsys package $package")) -split "`n" | Select-String 'versionCode|lastUpdateTime|firstInstallTime' | ForEach-Object { $_.Line.Trim() }
	}
	'start' {
		Adb @('root') | Out-Null
		Adb @('logcat', '-c') | Out-Null
		Adb @('shell', "am start -n $package/com.otclient.MainActivity") | Write-Host
		Start-Sleep -Seconds $Wait
		Adb @('shell', "pidof $package") | ForEach-Object { "pid $($_.Trim())" }
	}
	'stop' { Adb @('shell', "am force-stop $package") | Out-Null; 'stopped' }
	'files' {
		Adb @('shell', "ls -la $files; echo ---; cat $files/game_data/lunaris-version.txt 2>&1; echo ---; stat -c '%y %s %n' $files/game_data/init.lua $files/game_data/modules/game_wheel/wheel.lua $files/.$Settings/config.otml 2>&1; md5sum $files/game_data/modules/game_wheel/wheel.lua $files/.$Settings/config.otml 2>&1; echo ---; ls $files/game_data/mods 2>&1")
	}
	'login' {
		Adb @('root') | Out-Null
		foreach ($port in 8088, 7171, 7172, 8080) { Adb @('reverse', "tcp:$port", "tcp:$port") | Out-Null }
		$pw = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
		if (-not $pw) { throw 'no test password in setup\bot-accounts.local.sql' }
		Push-Text "$mod/creds.txt" "$Account`n$pw`n$Character`n"
		$pw = $null
		Adb @('shell', "am force-stop $package") | Out-Null
		Adb @('logcat', '-c') | Out-Null
		Adb @('shell', "am start -n $package/com.otclient.MainActivity") | Out-Null
		$entered = $false
		for ($i = 0; $i -lt 60 -and -not $entered; $i++) {
			Start-Sleep -Seconds 2
			$entered = ((Get-Log) -match '\[PHONE\] entered the world')
		}
		Adb @('shell', "rm -f $mod/creds.txt") | Out-Null
		if ($entered) { "$Character is in the game (the password file is removed)" } else { (Get-Log) -split "`n" | Select-String '\[PHONE\]|ERROR|error' | Select-Object -Last 10 | ForEach-Object { $_.Line }; throw 'not in the game after 120 s (the password file is removed)' }
	}
	'lua' {
		$before = ((Get-Log) -split "`n").Count
		Push-Text "$mod/cmd.txt" ("-- " + [guid]::NewGuid() + "`n" + $Code)
		for ($i = 0; $i -lt 30; $i++) {
			Start-Sleep -Milliseconds 500
			$lines = @((Get-Log) -split "`n" | Select-Object -Skip ([Math]::Max(0, $before - 1)))
			if ($lines -match '\[PHONE\] cmd (done|error)') { break }
		}
		$lines | Select-String '\[PHONE\]|LUA ERROR|ERROR' | ForEach-Object { $_.Line -replace '^\[[^\]]+\] \[warning\] ', '' }
	}
	'tap' {
		$s = Get-Screen
		$d = To-Device $s $X $Y
		Adb @('shell', "input tap $($d[0]) $($d[1])") | Out-Null
		"tap at UI $X,$Y = phone $($d[0]),$($d[1])"
	}
	'tapid' {
		$before = ((Get-Log) -split "`n").Count
		Push-Text "$mod/cmd.txt" ("-- " + [guid]::NewGuid() + "`nlocal w = rootWidget:recursiveGetChildById('$Name') geo('$Name', w) return 1")
		$line = $null
		for ($i = 0; $i -lt 20 -and -not $line; $i++) {
			Start-Sleep -Milliseconds 400
			$line = @((Get-Log) -split "`n" | Select-Object -Skip ([Math]::Max(0, $before - 1)) | Select-String "\[PHONE\] geo $Name (-?\d+) (-?\d+) (\d+) (\d+) shown") | Select-Object -Last 1
		}
		if (-not $line) { throw "no shown widget '$Name'" }
		$g = $line.Matches[0].Groups
		$ux = [double]$g[1].Value + [double]$g[3].Value / 2
		$uy = [double]$g[2].Value + [double]$g[4].Value / 2
		$s = Get-Screen
		$d = To-Device $s $ux $uy
		Adb @('shell', "input tap $($d[0]) $($d[1])") | Out-Null
		"tap on $Name at UI $ux,$uy"
	}
	'hold' {
		$s = Get-Screen
		$d = To-Device $s $X $Y
		Adb @('shell', "input motionevent DOWN $($d[0]) $($d[1]); sleep $([Math]::Round($Ms / 1000.0, 2)); input motionevent UP $($d[0]) $($d[1])") | Out-Null
		"held UI $X,$Y for $Ms ms"
	}
	'drag' {
		# (a finger that moves at once: a still start turns into OTClient's long press and loses the drag)
		$s = Get-Screen
		$a = To-Device $s $X $Y
		$b = To-Device $s $X2 $Y2
		$steps = 12
		$moves = for ($i = 1; $i -le $steps; $i++) { "input motionevent MOVE $([int]($a[0] + ($b[0] - $a[0]) * $i / $steps)) $([int]($a[1] + ($b[1] - $a[1]) * $i / $steps)); sleep $([Math]::Round($Ms / 1000.0 / $steps, 3))" }
		Adb @('shell', ("input motionevent DOWN $($a[0]) $($a[1]); sleep 0.12; input motionevent MOVE $($a[0] + 12) $($a[1] + 6); sleep 0.1; " + ($moves -join '; ') + "; sleep 0.4; input motionevent UP $($b[0]) $($b[1])")) | Out-Null
		"drag from UI $X,$Y to $X2,$Y2 in about $Ms ms"
	}
	'shot' {
		New-Item -ItemType Directory -Force $Dir | Out-Null
		Adb @('shell', "screencap -p /sdcard/lunaris-shot.png") | Out-Null
		Adb @('pull', '/sdcard/lunaris-shot.png', "`"$Dir\$Name.png`"") | Out-Null
		Adb @('shell', 'rm -f /sdcard/lunaris-shot.png') | Out-Null
		"saved $Dir\$Name.png"
	}
	'logcat' {
		$appPid = (Adb @('shell', "pidof $package")).Trim()
		$all = Adb @('logcat', '-d', '-v', 'brief')
		$mine = @($all -split "`n" | Where-Object { $appPid -and $_ -match "\(\s*$appPid\)" })
		$bad = @($mine | Where-Object { $_ -match '^(E|F)/' -or $_ -match 'FATAL|SIGSEGV|crash' })
		"app pid $($appPid): $($mine.Count) log lines, $($bad.Count) errors"
		$bad | Select-Object -First 15
		$lua = @((Get-Log) -split "`n" | Select-String 'LUA ERROR|\[error\]' | Where-Object { $_.Line -notmatch 'Invalid thing type client id 0' })
		"client log: $($lua.Count) errors"
		$lua | Select-Object -First 10 | ForEach-Object { $_.Line }
	}
}
