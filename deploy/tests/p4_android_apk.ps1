# Phase 4 (Android, deploy/ltc/ANDROID.md): checks a built Lunaris Client APK without a phone: our signature, name,
# package id and version, the phones it runs on, the game package inside (our server address, our helpers, no bot, our
# own Wheel of Destiny window without OTClient's, no proprietary fonts, our 15.11 graphics, no sounds: owner D34),
# stored for the app's in-memory load, and its checksum file.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p4_android_apk.ps1 [-Sounds] [-Apk <file>] [-LoginUrl http://127.0.0.1:8088/login]
# Two downloads (owner, 2026-10-01): LunarisClient-<version>-android.apk without the sounds (the default here) and
# LunarisClient-<version>-android-sounds.apk with them (-Sounds).
param(
	[string]$Apk = '',
	[switch]$Sounds,
	[string]$LoginUrl = 'http://127.0.0.1:8088/login',
	[string]$CertSha256 = 'd78e764c0fb436a09fcf5b802ce41113002d30a67e7957e4324aefc3405310b2'
)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $Apk) { $Apk = "$R\deploy\out\LunarisClient-4.1-android$(if ($Sounds) { '-sounds' }).apk" }
$buildTools = "$R\tools\android-sdk\build-tools\36.1.0"
$env:JAVA_HOME = "$R\tools\jdk17"
$env:PATH = "$R\tools\jdk17\bin;$env:PATH"
$failed = 0
function Check([bool]$ok, [string]$text) {
	Write-Host ("{0} {1}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $text)
	if (-not $ok) { $script:failed++ }
}
function Run([string]$exe, [string[]]$arguments) {
	$out = [IO.Path]::GetTempFileName()
	$p = Start-Process -FilePath $exe -ArgumentList $arguments -RedirectStandardOutput $out -RedirectStandardError "$out.err" -NoNewWindow -Wait -PassThru
	$text = Get-Content $out
	Remove-Item $out, "$out.err" -Force
	return @{ code = $p.ExitCode; lines = $text }
}

Check (Test-Path $Apk) "the APK exists ($Apk)"
if (-not (Test-Path $Apk)) { exit 1 }
$hash = (Get-FileHash $Apk -Algorithm SHA256).Hash.ToLower()
$sumLine = if (Test-Path "$Apk.sha256") { (Get-Content "$Apk.sha256" -Raw).Trim() } else { '' }
Check ($sumLine -eq "$hash  $(Split-Path -Leaf $Apk)") "the .sha256 file matches the APK ($hash)"
$mb = (Get-Item $Apk).Length / 1MB
$limit = if ($Sounds) { 300 } else { 200 }
Check ($mb -lt $limit) ("size {0:N1} MB (graphics inside{1}; under {2} MB)" -f $mb, $(if ($Sounds) { ', sounds too' } else { ', no sounds' }), $limit)

$verify = Run "$buildTools\apksigner.bat" @('verify', '--verbose', '--print-certs', "`"$Apk`"")
Check ($verify.code -eq 0) 'apksigner verify: the signature is valid'
Check (($verify.lines -match "Signer #1 certificate SHA-256 digest: $CertSha256").Count -eq 1) 'signed with the LunarisOT key (certificate SHA-256 d78e764c...)'
Check (($verify.lines -match 'Verified using v2 scheme \(APK Signature Scheme v2\): true').Count -eq 1) 'APK Signature Scheme v2 (Android 7+ checks it)'

$badging = (Run "$buildTools\aapt2.exe" @('dump', 'badging', "`"$Apk`"")).lines
Check (($badging -match "^package: name='com\.lunarisot\.client' versionCode='\d+' versionName='4\.1-lunaris-\d+'").Count -eq 1) ("package and version: " + (($badging | Where-Object { $_ -like 'package:*' }) -replace " platformBuild.*", ''))
Check (($badging -match "^application-label:'Lunaris Client'$").Count -eq 1) 'the app is called "Lunaris Client"'
Check (($badging -match "^minSdkVersion:'21'$").Count -eq 1) 'runs on Android 5 (API 21) and newer'
Check (($badging -match "^native-code: 'arm64-v8a'$").Count -eq 1) '64-bit ARM phones (arm64-v8a)'
Check (($badging -match "^application-icon-\d+:'res/mipmap-[^']*/ic_launcher\.(png|xml)'$").Count -ge 1) 'our launcher icon (ic_launcher)'

Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::OpenRead($Apk)
try {
	# the start-up change (owner D57): our class, called by the app's start, unpacks a new package after an update
	$dexText = ''
	foreach ($dex in @($zip.Entries | Where-Object { $_.FullName -match '^classes\d*\.dex$' })) {
		$ms = New-Object IO.MemoryStream
		$s = $dex.Open(); $s.CopyTo($ms); $s.Dispose()
		$dexText += [Text.Encoding]::ASCII.GetString($ms.ToArray())
	}
	Check ($dexText.Contains('Lcom/otclient/LunarisStartup;') -and $dexText.Contains('refreshGameData') -and $dexText.Contains('lunaris-version.txt')) 'the app unpacks a new game package after an update (LunarisStartup, D57)'
	Check ($dexText.Contains('waitForGameThread')) 'the start-up race fixed: the app waits for the game thread before nativeInit (every start after the first crashed on the emulator)'
	$data = $zip.GetEntry('assets/data.zip')
	Check ($null -ne $data) 'assets/data.zip (the game package)'
	Check ($data.CompressedLength -eq $data.Length) 'the game package is stored, not compressed again (the app reads it whole into memory)'
	Check ($null -ne ($zip.Entries | Where-Object { $_.FullName -like 'res/*ic_launcher_foreground.png' })) 'the adaptive icon foreground (our moon)'
	$tmp = [IO.Path]::GetTempFileName()
	[IO.Compression.ZipFileExtensions]::ExtractToFile($data, $tmp, $true)
} finally { $zip.Dispose() }
$inner = [IO.Compression.ZipFile]::OpenRead($tmp)
try {
	$names = $inner.Entries | ForEach-Object { $_.FullName }
	# the package's last entry: the version it belongs to (the app compares it at start, D57)
	$versionCode = [regex]::Match(($badging -join "`n"), "versionCode='(\d+)'").Groups[1].Value
	$last = $inner.Entries[$inner.Entries.Count - 1]
	$markerText = if ($last.FullName -eq 'lunaris-version.txt') { $r2 = New-Object IO.StreamReader ($last.Open()); $r2.ReadToEnd().Trim(); $r2.Dispose() } else { '' }
	Check ($markerText -ne '' -and $markerText -eq $versionCode) "the package ends with lunaris-version.txt = the version code ($markerText, app $versionCode)"
	$reader = New-Object IO.StreamReader ($inner.GetEntry('init.lua').Open())
	$init = $reader.ReadToEnd()
	$reader.Dispose()
	Check ($init.Contains("status = `"$LoginUrl`"")) "init.lua: our login server ($LoginUrl)"
	Check ($init.Contains('g_app.setName("Lunaris Client")')) 'init.lua: the window and settings are "Lunaris Client"'
	Check ($init -match 'clientAssets = \{\s*enabled = false') 'init.lua: no download of game files from a third-party repository'
	Check (-not ($names -like 'mods/game_bot/*')) 'no bot (vBot: cavebot, targeting; D6)'
	$helperFiles = 'helpers.otmod', 'settings.lua', 'presence.lua', 'engine.lua', 'window.lua', 'helper_data.lua', 'helpers.otui', 'helper_styles.otui' | ForEach-Object { "modules/game_lunaris_helpers/$_" }
	$helperMissing = @($helperFiles | Where-Object { $names -notcontains $_ }) + @('data/styles/41-lunaris-controls.otui', 'data/images/lunaris/helper_on.png', 'data/images/lunaris/window.png' | Where-Object { $names -notcontains $_ })
	Check ($helperMissing.Count -eq 0) ('the Helper (D43, D46, D47): its module, controls and art' + $(if ($helperMissing.Count) { '; missing ' + ($helperMissing -join ', ') } else { '' }))
	# our own Wheel of Destiny window (D52); OTClient's module and its pictures are under a proprietary licence and stay
	# out; the wheel's original icons are unpacked from the Standard Client at build time (owner D56)
	$wheel = $inner.GetEntry('modules/game_wheel/wheel.lua')
	$wheelText = if ($wheel) { (New-Object IO.StreamReader ($wheel.Open())).ReadToEnd() } else { '' }
	$wheelFiles = 'wheel.otmod', 'wheel.lua', 'wheel.otui', 'wheel.mobile.otui', 'wheel_styles.otui', 'wheel_data.lua', 'wheel_model.lua', 'wheel_protocol.lua', 'wheel_codec.lua', 'wheel_view.lua', 'wheel_canvas.lua', 'wheel_atelier.lua', 'wheel_workshop.lua', 'wheel_presets.lua', 'wheel_texts.lua', 'wheel_ui.lua', 'wheel_cip.lua', 'wheel_icons.lua', 'wheel_geometry_361.lua', 'wheel_geometry_431.lua', 'wheel_geometry_523.lua' | ForEach-Object { "modules/game_wheel/$_" }
	$wheelMissing = @($wheelFiles | Where-Object { $names -notcontains $_ })
	Check ($wheelText -match 'Lunaris Client: the Wheel of Destiny window' -and $wheelMissing.Count -eq 0) ('the Wheel of Destiny window is our own (D52)' + $(if ($wheelMissing.Count) { '; missing ' + ($wheelMissing -join ', ') } else { '' }))
	Check (-not ($names -like 'data/images/game/wheel/*') -and -not ($names -contains 'data/json/SkillwheelStringsJsonLibrary.json')) 'no pictures or texts of OTClient''s proprietary wheel'
	$cip = @($names -like 'data/images/lunaris/wheel/cip/*.png').Count
	Check ($cip -eq 14) "the wheel's original icons (D56): $cip of 14"
	# only Lato Bold, the login screen's font (owner's pick 2026-10-02, SIL Open Font License), with its licence beside it
	$otherFonts = @($names -like 'data/fonts/*.ttf' | Where-Object { $_ -ne 'data/fonts/ttf/lato-bold.ttf' })
	Check ($otherFonts.Count -eq 0) ('no TrueType fonts but Lato Bold (Microsoft and unknown licences dropped)' + $(if ($otherFonts.Count) { ': ' + ($otherFonts -join ', ') } else { '' }))
	Check (($names -notcontains 'data/fonts/ttf/lato-bold.ttf') -or ($names -contains 'data/fonts/ttf/Lato-OFL.txt')) 'Lato Bold comes with its licence (data/fonts/ttf/Lato-OFL.txt)'
	if ($Sounds) {
		Check (($names -like 'data/sounds/1511/*').Count -gt 100) 'the game sounds (data/sounds/1511)'
	} else {
		Check (-not ($names -like 'data/sounds/*')) 'no sounds (the recommended, smaller download)'
	}
	Check (($names -like 'data/things/1511/appearances-*.dat').Count -eq 1 -and ($names -contains 'data/things/1511/assets.json')) 'our 15.11 game graphics (data/things/1511)'
	Check ($names -contains 'LICENSES.txt') 'the licence notes (LICENSES.txt)'
	Check (-not ($names -contains 'LunarisClient.exe')) 'no Windows program inside'
	Write-Host ("  game package: {0} files, {1:N1} MB" -f $names.Count, ((Get-Item $tmp).Length / 1MB))
} finally {
	$inner.Dispose()
	Remove-Item $tmp -Force
}
Write-Host $(if ($failed -eq 0) { 'DONE all passed' } else { "DONE $failed failed" })
exit $(if ($failed -eq 0) { 0 } else { 1 })
