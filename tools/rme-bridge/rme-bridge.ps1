# Drives Canary's Map Editor v4.0 (tools\rme-4.0\) from PowerShell, for map chats (C2 map chat, 2026-10-05).
# Dot-source it:  . tools\rme-bridge\rme-bridge.ps1
#
#   Install-RmeBridge                 copy lunaris_bridge.lua into the editor's scripts folder (then start the editor, or
#                                     run Invoke-RmeMenu Scripts,'Reload Scripts' if it is already open)
#   Invoke-RmeLua '<lua>'             run Lua inside the editor (its API: app, Brushes, Items, map, tile...) and return
#                                     @{ ok; err; ret; out } (out = what print() wrote; ret = the chunk's return value)
#   Invoke-RmeMenu File,Save          click a menu item (by the labels the menu shows, without '&' and shortcuts)
#   Get-RmeMenu                       list every menu item (path and id)
#   Save-RmeShot <png> [-Size w,h]    capture the editor's window (PrintWindow, so the OpenGL view is included)
#
# How: the editor runs Lua only from its Scripts menu (scripts\*.lua beside the exe). Our script there runs
# scripts\lunaris_bridge\cmd.lua and saves its result as scripts\lunaris_bridge\out.json; this file writes cmd.lua and
# posts the menu's WM_COMMAND to the editor's window (no focus or typing needed, the editor may sit in the
# background). The editor's Lua has no io library: files are reached only relative to its scripts folder (cmd) or its
# working directory (out.json), so the editor must run from its own folder (scripts\map-editor.ps1 does that).
# Never use this on the main map's real file: scripts\map-editor.ps1 -MainMap opens a read-only copy (D-QC3).

$script:RmeDir = Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'tools\rme-4.0\canary-map-editor-v4.0-windows'
$script:RmeSeq = [int](Get-Date -UFormat %s) % 1000000

if (-not ('RmeWin32' -as [type])) {
	Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class RmeWin32 {
	[DllImport("user32.dll")] public static extern IntPtr GetMenu(IntPtr hWnd);
	[DllImport("user32.dll")] public static extern int GetMenuItemCount(IntPtr hMenu);
	[DllImport("user32.dll")] public static extern IntPtr GetSubMenu(IntPtr hMenu, int nPos);
	[DllImport("user32.dll")] public static extern uint GetMenuItemID(IntPtr hMenu, int nPos);
	[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetMenuString(IntPtr hMenu, uint uIDItem, StringBuilder lpString, int nMaxCount, uint uFlag);
	[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
	[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hwnd, IntPtr hdcBlt, uint nFlags);
	[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
	[DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr hWnd, int X, int Y, int nWidth, int nHeight, bool bRepaint);
	[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
	[DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr hWnd);
	[DllImport("user32.dll")] public static extern uint GetMenuState(IntPtr hMenu, uint uId, uint uFlags);
	[StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
	public const uint MF_BYPOSITION = 0x400;
	public const uint WM_COMMAND = 0x0111;
}
'@
}

function Install-RmeBridge {
	$scripts = Join-Path $script:RmeDir 'scripts'
	if (-not (Test-Path $scripts)) { throw "The map editor is not installed ($script:RmeDir)" }
	New-Item -ItemType Directory -Force (Join-Path $scripts 'lunaris_bridge') | Out-Null
	Copy-Item (Join-Path $PSScriptRoot 'lunaris_bridge.lua') (Join-Path $scripts 'lunaris_bridge.lua') -Force
	Copy-Item (Join-Path $PSScriptRoot 'lunaris_lib.lua') (Join-Path $scripts 'lunaris_bridge\lunaris_lib.lua') -Force
}

# several editors may run (e.g. the main map read-only beside a custom map): $global:RmeTitle picks the one whose
# window title contains it (the map's file name), else the only one
function Get-RmeWindow {
	$all = @(Get-Process -Name 'canary-map-editor-x64' -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 })
	if ($global:RmeTitle) { $all = @($all | Where-Object { $_.MainWindowTitle -like "*$($global:RmeTitle)*" }) }
	if ($all.Count -eq 0) { throw 'The map editor is not running (start it with scripts\map-editor.ps1)' + $(if ($global:RmeTitle) { " or no window shows '$($global:RmeTitle)'" }) }
	if ($all.Count -gt 1) { throw "Several editors are open: set `$global:RmeTitle to part of the map's file name" }
	$all[0].MainWindowHandle
}

function Get-RmeMenu {
	$h = Get-RmeWindow
	$out = New-Object System.Collections.Generic.List[object]
	$walk = {
		param($menu, $prefix)
		$n = [RmeWin32]::GetMenuItemCount($menu)
		for ($i = 0; $i -lt $n; $i++) {
			$sb = New-Object System.Text.StringBuilder 256
			[void][RmeWin32]::GetMenuString($menu, [uint32]$i, $sb, 256, [RmeWin32]::MF_BYPOSITION)
			$label = ($sb.ToString() -split "`t")[0] -replace '&', ''
			if (-not $label) { continue }
			$sub = [RmeWin32]::GetSubMenu($menu, $i)
			$path = if ($prefix) { "$prefix > $label" } else { $label }
			if ($sub -ne [IntPtr]::Zero) { & $walk $sub $path }
			else {
				$checked = ([RmeWin32]::GetMenuState($menu, [uint32]$i, [RmeWin32]::MF_BYPOSITION) -band 8) -ne 0
				$out.Add([pscustomobject]@{ Path = $path; Id = [RmeWin32]::GetMenuItemID($menu, $i); Checked = $checked })
			}
		}
	}
	& $walk ([RmeWin32]::GetMenu($h)) ''
	$out
}

function Invoke-RmeMenu([string[]]$Path) {
	$want = ($Path -join ' > ')
	$item = Get-RmeMenu | Where-Object { $_.Path -eq $want } | Select-Object -First 1
	if (-not $item) { throw "No menu item '$want'" }
	$h = Get-RmeWindow
	if (-not [RmeWin32]::IsWindowEnabled($h)) { throw 'The editor shows a dialog (its window is disabled): close it first' }
	[void][RmeWin32]::PostMessage($h, [RmeWin32]::WM_COMMAND, [IntPtr]($item.Id -band 0xFFFF), [IntPtr]::Zero)
}

# copies a map build's Lua files (and the border table) into the editor's scripts folder, where bridge commands can
# load them: loadfile("maps/<Name>/<file>.lua")
function Copy-RmeScripts([string]$From, [string]$Name) {
	$to = Join-Path $script:RmeDir "scripts\lunaris_bridge\maps\$Name"
	New-Item -ItemType Directory -Force $to | Out-Null
	Copy-Item (Join-Path $From '*.lua') $to -Force
	Copy-Item (Join-Path $PSScriptRoot 'border_table.lua') $to -Force
}

# set a checkable menu item (View > Show lights...) on or off; returns whether it changed
function Set-RmeToggle([string[]]$Path, [bool]$On) {
	$want = ($Path -join ' > ')
	$item = Get-RmeMenu | Where-Object { $_.Path -eq $want } | Select-Object -First 1
	if (-not $item) { throw "No menu item '$want'" }
	if ($item.Checked -eq $On) { return $false }
	Invoke-RmeMenu $Path
	Start-Sleep -Milliseconds 200
	$true
}

function Invoke-RmeLua([string]$Code, [int]$TimeoutSec = 120, [switch]$NoThrow) {
	$dir = Join-Path $script:RmeDir 'scripts\lunaris_bridge'
	$outFile = Join-Path $script:RmeDir 'scripts\lunaris_bridge\out.json'
	if (-not (Test-Path (Join-Path $script:RmeDir 'scripts\lunaris_bridge.lua'))) { throw 'Run Install-RmeBridge first' }
	$script:RmeSeq++
	$seq = $script:RmeSeq
	[IO.File]::WriteAllText((Join-Path $dir 'cmd.lua'), "BRIDGE_SEQ = $seq`n" + $Code, (New-Object System.Text.UTF8Encoding $false))
	Invoke-RmeMenu 'Scripts', 'Lunaris Bridge'
	$deadline = (Get-Date).AddSeconds($TimeoutSec)
	while ((Get-Date) -lt $deadline) {
		Start-Sleep -Milliseconds 150
		if (-not (Test-Path $outFile)) { continue }
		try { $r = [IO.File]::ReadAllText($outFile) | ConvertFrom-Json } catch { continue }
		if ($r.seq -ne $seq) { continue }
		if (-not $r.ok -and -not $NoThrow) { throw ("Lua error: " + $r.err + "`n" + (($r.out) -join "`n")) }
		return $r
	}
	throw "No answer from the editor within $TimeoutSec s (a dialog open? the script menu missing?)"
}

# the editor's own View > Take Screenshot (the map view only, exact pixels) centred on x,y,z, saved as $File
function Save-RmeView([int[]]$At, [string]$File, [int]$TimeoutSec = 30) {
	$shots = Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'logs\rme-screens'
	if ($At) { [void](Invoke-RmeLua ("app.setCameraPosition({0}, {1}, {2}); app.refresh()" -f $At[0], $At[1], $At[2])); Start-Sleep -Milliseconds 600 }
	$before = @(Get-ChildItem $shots -File -ErrorAction SilentlyContinue | ForEach-Object FullName)
	Invoke-RmeMenu 'View', 'Take Screenshot'
	$deadline = (Get-Date).AddSeconds($TimeoutSec)
	while ((Get-Date) -lt $deadline) {
		Start-Sleep -Milliseconds 300
		$new = Get-ChildItem $shots -File -ErrorAction SilentlyContinue | Where-Object { $before -notcontains $_.FullName } | Select-Object -First 1
		if ($new) {
			Start-Sleep -Milliseconds 300
			Move-Item $new.FullName $File -Force
			return $File
		}
	}
	throw 'No screenshot appeared (a dialog open?)'
}

function Save-RmeShot([string]$File, [int[]]$Size) {
	$h = Get-RmeWindow
	if ($Size) { [void][RmeWin32]::ShowWindow($h, 1); [void][RmeWin32]::MoveWindow($h, 0, 0, $Size[0], $Size[1], $true); Start-Sleep -Milliseconds 700 }
	$r = New-Object RmeWin32+RECT
	[void][RmeWin32]::GetWindowRect($h, [ref]$r)
	Add-Type -AssemblyName System.Drawing
	$bmp = New-Object System.Drawing.Bitmap -ArgumentList ($r.Right - $r.Left), ($r.Bottom - $r.Top)
	$g = [System.Drawing.Graphics]::FromImage($bmp)
	$dc = $g.GetHdc()
	[void][RmeWin32]::PrintWindow($h, $dc, 2)
	$g.ReleaseHdc($dc)
	$g.Dispose()
	$bmp.Save($File, [System.Drawing.Imaging.ImageFormat]::Png)
	$bmp.Dispose()
	$File
}
