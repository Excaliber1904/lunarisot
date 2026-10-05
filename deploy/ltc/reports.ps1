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
# A copy keeps the server's rule: its day folders and index lines older than 90 days are deleted at every run.
# Everything a report brings is printed as safe text (control letters as '?', long fields cut): a report is written by
# whoever sent it (security review, 2026-10-04).
param([string]$Dir = '', [string]$Show = '', [int]$Days = 14, [int]$LogLines = 60)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $Dir) { $Dir = "$R\login-server\reports" }
if (-not (Test-Path -LiteralPath $Dir)) { throw "no reports folder at $Dir" }
$Dir = (Resolve-Path -LiteralPath $Dir).Path
$symbols = Join-Path $env:USERPROFILE 'LunarisOT-symbols'

# text from a report as it may be printed: no control letters (C0, DEL, C1: they can drive a terminal), cut at $max
function Safe([string]$text, [int]$max = 300) {
	# (the marks that turn text right to left as well: U+202A-U+202E, U+2066-U+2069; made from their codes, the script being
	# read in the ANSI code page)
	$marks = [string][char]0x202A + '-' + [char]0x202E + [char]0x2066 + '-' + [char]0x2069
	$clean = [regex]::Replace("$text", ('[\x00-\x08\x0B-\x1F\x7F-\x9F' + $marks + ']'), '?')
	if ($clean.Length -gt $max) { $clean = $clean.Substring(0, $max) + '...' }
	return $clean
}

# a copy of the reports (not the login server's own folder, which prunes itself) keeps 90 days too
if ($Dir.TrimEnd('\') -ne "$R\login-server\reports") {
	$oldest = (Get-Date).ToUniversalTime().AddDays(-90).ToString('yyyy-MM-dd')
	foreach ($day in Get-ChildItem -LiteralPath $Dir -Directory | Where-Object { $_.Name -match '^\d{4}-\d\d-\d\d$' -and $_.Name -lt $oldest }) {
		Remove-Item -LiteralPath $day.FullName -Recurse -Force
	}
	foreach ($index in Get-ChildItem -LiteralPath $Dir -Filter 'index-*.tsv' -File) {
		$lines = [IO.File]::ReadAllLines($index.FullName)
		$kept = @($lines | Where-Object { $_.Length -ge 10 -and $_.Substring(0, 10) -ge $oldest })
		if ($kept.Count -eq 0) { Remove-Item -LiteralPath $index.FullName -Force }
		elseif ($kept.Count -ne $lines.Count) { [IO.File]::WriteAllLines($index.FullName, [string[]]$kept, (New-Object Text.UTF8Encoding $false)) }
	}
}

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
			$time = [datetime]::MinValue
			if ($f.Count -lt 5 -or -not [datetime]::TryParse($f[0], [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AdjustToUniversal, [ref]$time)) { continue }
			$rows += [pscustomobject]@{ Time = $time; Id = $f[1]; Kind = $f[2]; Build = $f[3]; Signature = $f[4]; Where = $(if ($f.Count -gt 5) { $f[5] } else { '' }); Words = $(if ($f.Count -gt 6) { $f[6] } else { '' }) }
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
	if ($Show -notmatch '^LR-[0-9A-Za-z]{6}$') { throw "a report number looks like LR-XXXXXX" }
	$file = Find-Report $Show.ToUpperInvariant()
	$r = [IO.File]::ReadAllText($file.FullName, [Text.Encoding]::UTF8) | ConvertFrom-Json
	"Report $(Safe $r.id 20), $(Safe $r.kind 20), received $(Safe $r.received 40) (sender $(Safe $r.sender 20))"
	"  client: $(($r.client.PSObject.Properties | ForEach-Object { "$(Safe $_.Name 40) $(Safe $_.Value 260)" }) -join '; ')"
	"  system: $(($r.system.PSObject.Properties | ForEach-Object { "$(Safe $_.Name 40) $(Safe $_.Value 260)" }) -join '; ')"
	if ($r.session) {
		# (a time only when it is one: 2001 to 9999)
		"  session: $(($r.session.PSObject.Properties | ForEach-Object { $v = $_.Value -as [long]; "$(Safe $_.Name 40) $(if ($null -ne $v -and $v -gt 1000000000 -and $v -le 253402300799) { [DateTimeOffset]::FromUnixTimeSeconds($v).UtcDateTime.ToString('u') } else { Safe $_.Value 40 })" }) -join '; ')"
	}
	if ($r.text) { ''; 'The player wrote:'; ($r.text -split "`n") | ForEach-Object { "  $(Safe $_ 2000)" } }
	if ($r.crash) {
		''
		"Crash (signature $(Safe $r.signature 40)$(if ($r.dump) { ", minidump $(Safe $r.dump 40)" })):"
		$pdb = if ($r.crash -match '(?m)^exe pdb: ([0-9A-Fa-f]{33,40})\s*$') { $Matches[1] } else { '' }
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
			# our exe's frames: the kept PDB's name and source line in place of what the player's PC found (usually nothing)
			if ($loaded -and $line -match '^(\s+\d+ |address: )(((LunarisClient|otclient_gl_x64|otclient_dx_x64)\.exe)\+0x([0-9a-fA-F]{1,16}))') {
				$name = [LunarisSymbols]::Name([Convert]::ToUInt64($Matches[5], 16))
				if ($name) { "  $($Matches[1])$($Matches[2])   $name" } else { "  $(Safe $line)" }
			} else { "  $(Safe $line)" }
		}
	}
	if ($r.log) {
		$lines = @($r.log -split "`n" | Where-Object { $_ -ne '' })
		$errors = @($lines | Where-Object { $_ -match '\[error\]|\[warning\]|ERROR:|attempt to|stack traceback' })
		''
		"The log's errors and warnings ($($errors.Count)):"
		$errors | Select-Object -Last 30 | ForEach-Object { "  $(Safe $_ 1000)" }
		''
		"The log's last $LogLines lines (of $($lines.Count)):"
		$lines | Select-Object -Last $LogLines | ForEach-Object { "  $(Safe $_ 1000)" }
	}
	return
}

# --- the summary
$rows = @(Read-Index | Where-Object { $_.Time -ge (Get-Date).ToUniversalTime().AddDays(-$Days) })
"Reports in $Dir, the last $Days days: $($rows.Count)"
if (-not $rows.Count) { return }
''
'By kind:'
$rows | Group-Object Kind | Sort-Object Count -Descending | ForEach-Object { "  {0,-8} {1}" -f (Safe $_.Name 20), $_.Count }
''
'By day:'
$rows | Group-Object { $_.Time.ToString('yyyy-MM-dd') } | Sort-Object Name | ForEach-Object { "  {0}  {1}" -f $_.Name, (($_.Group | Group-Object Kind | ForEach-Object { "$(Safe $_.Name 20) $($_.Count)" }) -join ', ') }
$crashes = @($rows | Where-Object { $_.Kind -eq 'crash' })
if ($crashes.Count) {
	''
	'Crashes by cause (most first):'
	foreach ($g in $crashes | Group-Object Signature | Sort-Object Count -Descending) {
		$first = ($g.Group | Sort-Object Time | Select-Object -First 1).Time.ToString('yyyy-MM-dd HH:mm')
		$last = ($g.Group | Sort-Object Time | Select-Object -Last 1).Time.ToString('yyyy-MM-dd HH:mm')
		$builds = ($g.Group | Select-Object -ExpandProperty Build -Unique | ForEach-Object { Safe $_ 40 }) -join ', '
		$ids = ($g.Group | Sort-Object Time -Descending | Select-Object -First 3 -ExpandProperty Id | ForEach-Object { Safe $_ 20 }) -join ' '
		"  {0} x{1}  at {2}" -f (Safe $g.Name 40), $g.Count, (Safe $g.Group[0].Where 60)
		"      first $first, last $last; builds: $builds; e.g. $ids"
	}
}
$closed = @($rows | Where-Object { $_.Kind -eq 'closed' })
if ($closed.Count) {
	''
	"Closes that were not normal: $($closed.Count) (builds: $(($closed | Group-Object Build | ForEach-Object { "$(Safe $_.Name 40) x$($_.Count)" }) -join ', '))"
}
$problems = @($rows | Where-Object { $_.Kind -eq 'problem' } | Sort-Object Time -Descending)
if ($problems.Count) {
	''
	"Problem reports (newest first, $($problems.Count)):"
	$problems | Select-Object -First 15 | ForEach-Object { "  {0}  {1}  {2}" -f $_.Time.ToString('MM-dd HH:mm'), (Safe $_.Id 20), (Safe $_.Words 100) }
}
''
'One report in full: deploy\ltc\reports.ps1 -Show <number>'
