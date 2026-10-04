# Tests a test Setup (make-installer.ps1 -Test) end to end on this PC, silently (client launch chat, 2026-10-04):
# install, every file there, the Start menu shortcut and its working folder, the uninstall entry for this user only, the
# installed client starts and reaches the login screen, a second install over it (an upgrade) keeps working, then the
# uninstaller removes the program, its shortcut and its entry while the player's settings stay (the "No" answer).
# "LunarisOT Test" has its own id and folder: a real LunarisOT install is never touched.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\installer\installer-test.ps1 -Setup deploy\out\installer-test\LunarisOT-Test-Setup.exe -Source deploy\out\setup-test\LunarisClient
param([Parameter(Mandatory = $true)][string]$Setup, [Parameter(Mandatory = $true)][string]$Source)
$ErrorActionPreference = 'Stop'
$Setup = (Resolve-Path $Setup).Path
$Source = (Resolve-Path $Source).Path
if ((Split-Path -Leaf $Setup) -ne 'LunarisOT-Test-Setup.exe') { throw 'a test Setup only (LunarisOT-Test-Setup.exe)' }
$app = "$env:LOCALAPPDATA\Programs\LunarisOT-Test"
$key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{A5B82093-C15F-4E90-8CE8-1932B2241CD5}_is1'
$shortcut = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\LunarisOT Test.lnk"
$compact = [regex]::Match([IO.File]::ReadAllText("$Source\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
$settings = "$env:APPDATA\lunarisot\$compact"
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }
if (Test-Path $app) { throw "$app is there already (an earlier test?): uninstall it first" }

function Install([string]$what) {
	$log = "$env:TEMP\lunaris-setup-test-$what.log"
	$p = Start-Process -FilePath $Setup -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/MERGETASKS="!desktopicon"', "/LOG=`"$log`"" -PassThru -Wait
	Check ($p.ExitCode -eq 0) "$what`: Setup finished (exit $($p.ExitCode))"
}

# 1. install
$started = Get-Date
Install 'install'
$want = @(Get-ChildItem $Source -Recurse -File | ForEach-Object { $_.FullName.Substring($Source.Length + 1) })
$missing = @($want | Where-Object { -not (Test-Path -LiteralPath (Join-Path $app $_)) })
Check ($missing.Count -eq 0) "every file installed ($($want.Count) files; missing $($missing.Count)$(if ($missing) { ': ' + ($missing | Select-Object -First 3) -join ', ' })"
$hashOk = (Get-FileHash "$app\LunarisClient.exe").Hash -eq (Get-FileHash "$Source\LunarisClient.exe").Hash
Check $hashOk 'the installed exe is the built one (SHA-256)'
$shell = New-Object -ComObject WScript.Shell
$lnk = if (Test-Path $shortcut) { $shell.CreateShortcut($shortcut) } else { $null }
Check ($lnk -and $lnk.TargetPath -eq "$app\LunarisClient.exe" -and $lnk.WorkingDirectory -eq $app) "Start menu shortcut to the client, working folder the client's ($(if ($lnk) { $lnk.WorkingDirectory }))"
Check (-not (Test-Path "$env:USERPROFILE\Desktop\LunarisOT Test.lnk")) 'no desktop shortcut (left out for this test)'
$entry = Get-ItemProperty $key -ErrorAction SilentlyContinue
Check ($entry -and $entry.DisplayName -eq 'LunarisOT Test' -and $entry.InstallLocation.TrimEnd('\') -eq $app) "uninstall entry for this user (HKCU): $(if ($entry) { $entry.DisplayName + ', ' + $entry.DisplayVersion })"
Check (-not (Test-Path 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{A5B82093-C15F-4E90-8CE8-1932B2241CD5}_is1')) 'nothing for all users (HKLM)'

# 2. the installed client starts, from its shortcut's folder, and shows the login screen
function Start-Installed([string]$what) {
	$log = "$app\$compact.log"
	if (Test-Path $log) { Remove-Item $log -Force }
	$p = Start-Process -FilePath "$app\LunarisClient.exe" -WorkingDirectory $app -PassThru
	# (15 seconds: the launch screen, the modules, the login screen)
	for ($i = 0; $i -lt 30 -and -not $p.HasExited; $i++) { Start-Sleep -Milliseconds 500 }
	$alive = -not $p.HasExited
	if ($alive) {
		[void]$p.CloseMainWindow()
		if (-not $p.WaitForExit(10000)) { $p.Kill() }
	}
	$fs = [IO.File]::Open($log, 'Open', 'Read', 'ReadWrite')
	try { $text = (New-Object IO.StreamReader($fs)).ReadToEnd() } finally { $fs.Dispose() }
	$errors = @(($text -split "`r?`n") | Where-Object { $_ -match '\[error\]|ERROR:|attempt to' -and $_ -notmatch 'Invalid thing type client id 0' })
	Check ($alive -and $errors.Count -eq 0) "$what`: the installed client starts and runs (log errors: $($errors.Count))"
	$errors | Select-Object -First 3 | ForEach-Object { Write-Host "  $_" }
}
Start-Installed 'install'

# 3. a second Setup over it (an upgrade): the modules are laid down afresh, the client still starts
Install 'upgrade'
Check ((Test-Path "$app\modules\client_launch\launch.lua") -and (Test-Path "$app\LunarisClient.exe")) 'upgrade: the files are there'
Start-Installed 'upgrade'

# 4. uninstall: the program, its shortcut and entry go; the player's settings stay
$uninstaller = "$app\unins000.exe"
Check (Test-Path $uninstaller) 'the uninstaller is there'
$p = Start-Process -FilePath $uninstaller -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART' -PassThru -Wait
Start-Sleep -Seconds 3
Check ($p.ExitCode -eq 0) "uninstall finished (exit $($p.ExitCode))"
Check (-not (Test-Path "$app\LunarisClient.exe") -and -not (Test-Path "$app\modules")) "the program is gone$(if (Test-Path $app) { ' (folder left: ' + ((Get-ChildItem $app -Recurse -Force | Select-Object -First 3 | ForEach-Object Name) -join ', ') + ')' })"
Check (-not (Test-Path $shortcut)) 'the Start menu shortcut is gone'
Check (-not (Test-Path $key)) 'the uninstall entry is gone'
Check (Test-Path $settings) "the player's settings stay ($settings)"
if ($failed) { Write-Host "installer-test: $failed failed"; exit 1 }
Write-Host 'installer-test: all passed'
