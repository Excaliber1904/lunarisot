# The Lunaris Client's problem reports (client launch chat, 2026-10-04; the login server's /client-report keeps them:
# deploy/login-server-overrides/src/api/client_report.go; the client sends them: modules/client_reports). For triage:
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\reports.ps1 [-Dir <reports folder>] [-Days 14]
#     the summary: reports by kind and day, crashes grouped by cause (signature) with how many, since when, which builds
#     and a few report numbers; the newest problem reports with their first words
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\reports.ps1 -Show LR-XXXXXX [-Dir <reports folder>]
#     one report: the client, the system, the player's words, the crash with each frame turned into a function name and
#     source line (our kept PDB of that exe, by the "exe pdb" line: %USERPROFILE%\LunarisOT-symbols\<pdb id>\, filled by
#     deploy\ltc\build-otc.ps1), and the end of the log with its errors marked
# -Dir: the local login server's reports (login-server\reports) by default; on the VPS they are in
# /opt/tibiaot/login-server/reports (copy them here with scp, e.g. into logs\reports, and pass -Dir logs\reports).
param([string]$Dir = '', [string]$Show = '', [int]$Days = 14, [int]$LogLines = 60)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $Dir) { $Dir = "$R\login-server\reports" }
if (-not (Test-Path -LiteralPath $Dir)) { throw "no reports folder at $Dir" }
$Dir = (Resolve-Path -LiteralPath $Dir).Path
$symbols = Join-Path $env:USERPROFILE 'LunarisOT-symbols'

# --- function names for module+offset frames, from a PDB (Windows' own dbghelp)
if (-not ('LunarisSymbols' -as [type])) {
	Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
public static class LunarisSymbols {
	[DllImport("dbghelp.dll", SetLastError = true, CharSet = CharSet.Unicode)]
	static extern bool SymInitializeW(IntPtr process, string searchPath, bool invade);
	[DllImport("dbghelp.dll", SetLastError = true, CharSet = CharSet.Unicode)]
	static extern ulong SymLoadModuleExW(IntPtr process, IntPtr file, string image, string module, ulong baseOfDll, uint size, IntPtr data, uint flags);
	[DllImport("dbghelp.dll", SetLastError = true)]
	static extern bool SymFromAddr(IntPtr process, ulong address, out ulong displacement, IntPtr symbol);
	[DllImport("dbghelp.dll", SetLastError = true)]
	static extern bool SymGetLineFromAddr64(IntPtr process, ulong address, out uint displacement, ref Line64 line);
	[DllImport("dbghelp.dll")]
	static extern uint SymSetOptions(uint options);
	[DllImport("dbghelp.dll")]
	static extern bool SymCleanup(IntPtr process);
	[StructLayout(LayoutKind.Sequential)]
	public struct Line64 { public uint SizeOfStruct; public IntPtr Key; public uint LineNumber; public IntPtr FileName; public ulong Address; }
	static readonly IntPtr Handle = new IntPtr(0x4C4E5359);
	const ulong Base = 0x140000000;
	static bool loaded;
	public static string Load(string exe, string folder) {
		if (loaded) { SymCleanup(Handle); loaded = false; }
		SymSetOptions(0x2 | 0x10 | 0x40); // undecorated names, line numbers, no prompts
		if (!SymInitializeW(Handle, folder, false)) return "SymInitialize failed: " + Marshal.GetLastWin32Error();
		loaded = true;
		if (SymLoadModuleExW(Handle, IntPtr.Zero, exe, null, Base, 0, IntPtr.Zero, 0) == 0) return "the PDB did not load: " + Marshal.GetLastWin32Error();
		return "";
	}
	public static string Name(ulong offset) {
		IntPtr buffer = Marshal.AllocHGlobal(88 + 2000);
		try {
			for (int i = 0; i < 88 + 2000; i++) Marshal.WriteByte(buffer, i, 0);
			Marshal.WriteInt32(buffer, 0, 88);      // SYMBOL_INFO.SizeOfStruct
			Marshal.WriteInt32(buffer, 80, 1000);   // MaxNameLen
			ulong displacement;
			if (!SymFromAddr(Handle, Base + offset, out displacement, buffer)) return null;
			int length = Marshal.ReadInt32(buffer, 76); // NameLen
			string name = Marshal.PtrToStringAnsi(new IntPtr(buffer.ToInt64() + 84), Math.Min(length, 1000));
			string text = name + "+0x" + displacement.ToString("x");
			Line64 line = new Line64();
			line.SizeOfStruct = (uint)Marshal.SizeOf(typeof(Line64));
			uint lineDisplacement;
			if (SymGetLineFromAddr64(Handle, Base + offset, out lineDisplacement, ref line)) {
				string file = Marshal.PtrToStringAnsi(line.FileName) ?? "";
				int cut = file.LastIndexOf("\\src\\", StringComparison.OrdinalIgnoreCase);
				text += "  (" + (cut >= 0 ? file.Substring(cut + 1) : file) + ":" + line.LineNumber + ")";
			}
			return text;
		} finally { Marshal.FreeHGlobal(buffer); }
	}
}
'@
}

function Read-Index {
	$rows = @()
	foreach ($file in Get-ChildItem -LiteralPath $Dir -Filter 'index-*.tsv' -ErrorAction SilentlyContinue | Sort-Object Name) {
		foreach ($line in [IO.File]::ReadAllLines($file.FullName)) {
			$f = $line -split "`t"
			if ($f.Count -lt 5) { continue }
			$rows += [pscustomobject]@{ Time = [datetime]::Parse($f[0]).ToUniversalTime(); Id = $f[1]; Kind = $f[2]; Build = $f[3]; Signature = $f[4]; Where = $(if ($f.Count -gt 5) { $f[5] } else { '' }); Words = $(if ($f.Count -gt 6) { $f[6] } else { '' }) }
		}
	}
	return $rows
}

function Find-Report([string]$id) {
	$hit = Get-ChildItem -LiteralPath $Dir -Recurse -Filter "$id.json" -ErrorAction SilentlyContinue | Select-Object -First 1
	if (-not $hit) { throw "no report $id in $Dir" }
	return $hit
}

if ($Show) {
	$file = Find-Report $Show.ToUpperInvariant()
	$r = [IO.File]::ReadAllText($file.FullName, [Text.Encoding]::UTF8) | ConvertFrom-Json
	"Report $($r.id), $($r.kind), received $($r.received) (sender $($r.sender))"
	"  client: $(($r.client.PSObject.Properties | ForEach-Object { "$($_.Name) $($_.Value)" }) -join '; ')"
	"  system: $(($r.system.PSObject.Properties | ForEach-Object { "$($_.Name) $($_.Value)" }) -join '; ')"
	if ($r.session) { "  session: $(($r.session.PSObject.Properties | ForEach-Object { "$($_.Name) $(if ($_.Value -gt 1000000000) { [DateTimeOffset]::FromUnixTimeSeconds($_.Value).UtcDateTime.ToString('u') } else { $_.Value })" }) -join '; ')" }
	if ($r.text) { ''; 'The player wrote:'; "  $($r.text -replace "`n", "`n  ")" }
	if ($r.crash) {
		''
		"Crash (signature $($r.signature)$(if ($r.dump) { ", minidump $($r.dump)" })):"
		$pdb = if ($r.crash -match '(?m)^exe pdb: (\S+)') { $Matches[1] } else { '' }
		$loaded = $false
		if ($pdb -and $pdb -ne 'unknown') {
			$folder = Join-Path $symbols $pdb
			$exe = Get-ChildItem -LiteralPath $folder -Filter '*.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
			if ($exe) {
				$why = [LunarisSymbols]::Load($exe.FullName, $folder)
				if ($why) { "  ($why)" } else { $loaded = $true }
			} else { "  (no kept PDB for this exe: $folder; the frames stay as offsets)" }
		}
		foreach ($line in ($r.crash -split "`n")) {
			if ($loaded -and $line -match '^(\s+\d+ |address: )((LunarisClient|otclient_gl_x64|otclient_dx_x64)\.exe)\+0x([0-9a-fA-F]+)') {
				$name = [LunarisSymbols]::Name([Convert]::ToUInt64($Matches[4], 16))
				"  $line$(if ($name) { "   $name" })"
			} else { "  $line" }
		}
	}
	if ($r.log) {
		$lines = @($r.log -split "`n" | Where-Object { $_ -ne '' })
		$errors = @($lines | Where-Object { $_ -match '\[error\]|\[warning\]|ERROR:|attempt to|stack traceback' })
		''
		"The log's errors and warnings ($($errors.Count)):"
		$errors | Select-Object -Last 30 | ForEach-Object { "  $_" }
		''
		"The log's last $LogLines lines (of $($lines.Count)):"
		$lines | Select-Object -Last $LogLines | ForEach-Object { "  $_" }
	}
	return
}

# --- the summary
$rows = @(Read-Index | Where-Object { $_.Time -ge (Get-Date).ToUniversalTime().AddDays(-$Days) })
"Reports in $Dir, the last $Days days: $($rows.Count)"
if (-not $rows.Count) { return }
''
'By kind:'
$rows | Group-Object Kind | Sort-Object Count -Descending | ForEach-Object { "  {0,-8} {1}" -f $_.Name, $_.Count }
''
'By day:'
$rows | Group-Object { $_.Time.ToString('yyyy-MM-dd') } | Sort-Object Name | ForEach-Object { "  {0}  {1}" -f $_.Name, ($_.Group | Group-Object Kind | ForEach-Object { "$($_.Name) $($_.Count)" }) -join ', ' }
$crashes = @($rows | Where-Object { $_.Kind -eq 'crash' })
if ($crashes.Count) {
	''
	'Crashes by cause (most first):'
	foreach ($g in $crashes | Group-Object Signature | Sort-Object Count -Descending) {
		$first = ($g.Group | Sort-Object Time | Select-Object -First 1).Time.ToString('yyyy-MM-dd HH:mm')
		$last = ($g.Group | Sort-Object Time | Select-Object -Last 1).Time.ToString('yyyy-MM-dd HH:mm')
		$builds = ($g.Group | Select-Object -ExpandProperty Build -Unique) -join ', '
		$ids = ($g.Group | Sort-Object Time -Descending | Select-Object -First 3 -ExpandProperty Id) -join ' '
		"  {0} x{1}  at {2}" -f $g.Name, $g.Count, $g.Group[0].Where
		"      first $first, last $last; builds: $builds; e.g. $ids"
	}
}
$closed = @($rows | Where-Object { $_.Kind -eq 'closed' })
if ($closed.Count) {
	''
	"Closes that were not normal: $($closed.Count) (builds: $(($closed | Group-Object Build | ForEach-Object { "$($_.Name) x$($_.Count)" }) -join ', '))"
}
$problems = @($rows | Where-Object { $_.Kind -eq 'problem' } | Sort-Object Time -Descending)
if ($problems.Count) {
	''
	"Problem reports (newest first, $($problems.Count)):"
	$problems | Select-Object -First 15 | ForEach-Object { "  {0}  {1}  {2}" -f $_.Time.ToString('MM-dd HH:mm'), $_.Id, $_.Words }
}
''
'One report in full: deploy\ltc\reports.ps1 -Show <number>'
