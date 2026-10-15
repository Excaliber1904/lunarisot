# playtest chat B (B3, 2026-10-14): runs a probe mod (rwprobe, or -Probe fgprobe ...: chat D) in a scratch client build (no
# server), collects its pictures and log
param([Parameter(Mandatory = $true)][string]$Client, [string]$Tag = 'probe', [string]$Probe = 'rwprobe')
$ErrorActionPreference = 'Stop'
$s = Split-Path -Parent $MyInvocation.MyCommand.Path
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $s))
$work = "$R\deploy\out\lookcheck"
$exe = Join-Path $Client 'LunarisClient.exe'
if (-not (Test-Path $exe)) { throw "no client at $Client" }
$compact = [regex]::Match([IO.File]::ReadAllText("$Client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
$logFile = Join-Path $Client "$compact.log"
$mod = Join-Path $Client "mods\$Probe"
$out = "$work\$Tag"
New-Item -ItemType Directory -Force $out | Out-Null
Copy-Item "$s\$Probe" (Join-Path $Client 'mods') -Recurse -Force
if (Test-Path $logFile) { [IO.File]::WriteAllText($logFile, '') }
Remove-Item (Join-Path $Client '.lunaris-update\sessions.lua') -Force -ErrorAction SilentlyContinue
if (-not ('RwProbeWindow' -as [type])) { Add-Type 'using System; using System.Runtime.InteropServices; public class RwProbeWindow { [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd); }' }
$p = Start-Process -FilePath $exe -WorkingDirectory $Client -PassThru
try {
	for ($i = 0; $i -lt 40 -and $p.MainWindowHandle -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 250; $p.Refresh() }
	Start-Sleep -Milliseconds 500
	[void][RwProbeWindow]::ShowWindow($p.MainWindowHandle, 9)
	$deadline = (Get-Date).AddSeconds(60)
	while ((Get-Date) -lt $deadline -and -not $p.HasExited) {
		Start-Sleep 1
		if ((Test-Path $logFile) -and (Select-String -Path $logFile -Pattern '\[RWPROBE\] DONE' -Quiet)) { break }
	}
} finally {
	if (-not $p.HasExited) { $p.Kill() }
	Start-Sleep 1
	Remove-Item $mod -Recurse -Force -ErrorAction SilentlyContinue
}
Copy-Item $logFile "$out\client.log" -Force
$shots = Join-Path $env:APPDATA "lunarisot\$compact\$compact"
Get-ChildItem $shots -Filter 'rwprobe_*.png' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-3) } | Copy-Item -Destination $out
Get-ChildItem $out | Select-Object Name, Length | Format-Table -AutoSize | Out-String
