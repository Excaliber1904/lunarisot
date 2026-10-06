# Typing with REAL key presses on the Lunaris Client's login screen and character list (client chat, 2026-10-05; the
# owner could not type into the login fields: deploy/CLIENT-DEEP-DIVE.md part A). Every older client test signed in by
# script (it set the fields' text and called the login), so none could see that no key reached the new screens; this one
# never does. The test mod keys_test\ asks for each input with "[KEYS] DO <n> <action> <args>" in the client's log; this
# runner gives it to the client's window as Windows would, then writes <n> into the mod's ack.txt:
#   click X Y      a left click at window coordinates (mouse move, button down, button up)
#   dblclick X Y   two such clicks 0.1 s apart (a double-click)
#   posttype HEX   keys posted to the window's queue: Windows' own TranslateMessage in the client's loop makes the
#                  letters (keys with no Shift only)
#   type HEX       each letter with its real key, Shift held where the keyboard needs it (the client reads Shift and Ctrl
#                  from Windows' key state, so they are really held for its keyboard thread); a letter with no key on
#                  this keyboard (an accented one on a US keyboard) comes as Windows' character message alone, as after a
#                  dead key or Alt+0233
#   typesecret     the test account's password, typed the same way (it never shows in the log)
#   key NAME       tab, shift+tab, enter, escape, backspace, ctrl+a, ctrl+v, up, down
#   clip HEX       the text on the clipboard (the owner's clipboard text is put back at the end)
#   shot NAME      the window's picture into logs\keys-run\<time>\NAME.png
#   moving X Y W H how many different pictures that part of the window shows in a second (answered in ack.txt)
#   collected      the test account's VIP ends and its first character takes its daily reward (for the second login)
# The test account (id 120, '@keys', two characters) is made for the run with a new random password and removed at the
# end; nobody's real account or password is used. No game server test runs (no run.ps1); the client stops at the
# character list.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\keys-run.ps1 -Client deploy\out\keys\LunarisClient
#     [-Width 1280 -Height 800]   (the window's size: 1280 x 800 is the smallest layout step, 2560 x 1400 a large one)
param([Parameter(Mandatory = $true)][string]$Client, [int]$Width = 1280, [int]$Height = 800)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$client = (Resolve-Path $Client).Path
$exe = "$client\LunarisClient.exe"
if (-not (Test-Path $exe)) { throw "no Lunaris Client at $client" }
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
if ($compact -eq 'lunarisclient') { throw 'a test build only (build-ltc.ps1 -SettingsName ...): this one shares the players'' settings' }
$logFile = "$client\$compact.log"
$shots = "$R\logs\keys-run\$(Get-Date -Format 'yyyyMMdd-HHmmss')"
$latin1 = [Text.Encoding]::GetEncoding(28591)

function Invoke-Sql([string]$query) {
	$pw = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary canary --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
}
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }
function Read-Log {
	if (-not (Test-Path $logFile)) { return @() }
	$fs = [IO.File]::Open($logFile, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
	try { return ((New-Object IO.StreamReader($fs)).ReadToEnd() -split "`r?`n") } finally { $fs.Dispose() }
}
function Unhex([string]$h) {
	$bytes = New-Object byte[] ($h.Length / 2)
	for ($i = 0; $i -lt $bytes.Length; $i++) { $bytes[$i] = [Convert]::ToByte($h.Substring($i * 2, 2), 16) }
	return $latin1.GetString($bytes)
}

if (-not ('LtcRealInput' -as [type])) {
	Add-Type -AssemblyName System.Drawing
	Add-Type -ReferencedAssemblies System.Drawing @'
using System;
using System.Runtime.InteropServices;
using System.Threading;

// Windows input for the Lunaris Client's window, as a keyboard and a mouse give it (keys-run.ps1)
public static class LtcRealInput {
	const uint WM_KEYDOWN = 0x0100, WM_KEYUP = 0x0101, WM_CHAR = 0x0102;
	const uint WM_MOUSEMOVE = 0x0200, WM_LBUTTONDOWN = 0x0201, WM_LBUTTONUP = 0x0202;
	const uint SMTO_ABORTIFHUNG = 0x0002;
	public const int VK_BACK = 0x08, VK_TAB = 0x09, VK_RETURN = 0x0D, VK_SHIFT = 0x10, VK_CONTROL = 0x11, VK_ESCAPE = 0x1B,
		VK_PRIOR = 0x21, VK_NEXT = 0x22, VK_END = 0x23, VK_HOME = 0x24, VK_LEFT = 0x25, VK_UP = 0x26, VK_RIGHT = 0x27,
		VK_DOWN = 0x28, VK_INSERT = 0x2D, VK_DELETE = 0x2E, VK_LSHIFT = 0xA0, VK_LCONTROL = 0xA2;

	[StructLayout(LayoutKind.Sequential)]
	public struct MSG { public IntPtr hwnd; public uint message; public IntPtr wParam; public IntPtr lParam; public uint time; public int ptX; public int ptY; }
	[StructLayout(LayoutKind.Sequential)]
	public struct RECT { public int Left, Top, Right, Bottom; }
	[DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
	[DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
	[DllImport("user32.dll", SetLastError = true)] static extern bool AttachThreadInput(uint from, uint to, bool attach);
	[DllImport("user32.dll")] static extern bool GetKeyboardState(byte[] state);
	[DllImport("user32.dll")] static extern bool SetKeyboardState(byte[] state);
	[DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool PeekMessageW(out MSG m, IntPtr h, uint min, uint max, uint remove);
	[DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr SendMessageTimeoutW(IntPtr h, uint msg, IntPtr w, IntPtr l, uint flags, uint timeout, out IntPtr result);
	[DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool PostMessageW(IntPtr h, uint msg, IntPtr w, IntPtr l);
	[DllImport("user32.dll")] static extern uint MapVirtualKeyW(uint code, uint type);
	[DllImport("user32.dll")] static extern IntPtr GetKeyboardLayout(uint thread);
	[DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern short VkKeyScanExW(char c, IntPtr layout);
	[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
	[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
	[DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h, int x, int y, int w, int hh, bool repaint);
	[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
	[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);

	static IntPtr KeyLParam(int vk, bool up, bool extended) {
		long scan = MapVirtualKeyW((uint)vk, 0);
		long l = 1 | (scan << 16);
		if (extended) l |= 1L << 24;
		if (up) l |= (1L << 30) | (1L << 31);
		return new IntPtr(l);
	}
	// each message goes into the window's own procedure and is done when this returns (the next one can't overtake it)
	static void Send(IntPtr h, uint msg, IntPtr w, IntPtr l) {
		IntPtr r;
		if (SendMessageTimeoutW(h, msg, w, l, SMTO_ABORTIFHUNG, 5000, out r) == IntPtr.Zero)
			throw new Exception("the client's window did not take message 0x" + msg.ToString("x"));
	}
	// the arrows, Home, End, Insert, Delete, Page Up and Down have their own keys (the "extended" bit): without it the client
	// reads them as the number pad's
	static bool Extended(int vk) {
		return vk == VK_UP || vk == VK_DOWN || vk == VK_LEFT || vk == VK_RIGHT || vk == VK_HOME || vk == VK_END ||
			vk == VK_INSERT || vk == VK_DELETE || vk == VK_PRIOR || vk == VK_NEXT;
	}
	// Shift and Ctrl held for the client's keyboard thread while the messages go in (its window procedure reads them with
	// GetKeyState), then let go: this thread shares that thread's key state for the moment (AttachThreadInput)
	static void Held(IntPtr h, bool shift, bool ctrl, Action body) {
		uint pid;
		uint target = GetWindowThreadProcessId(h, out pid);
		uint me = GetCurrentThreadId();
		MSG m;
		PeekMessageW(out m, IntPtr.Zero, 0, 0, 0); // (a message queue of its own for this thread)
		if (!AttachThreadInput(me, target, true))
			throw new Exception("AttachThreadInput failed: " + Marshal.GetLastWin32Error());
		try {
			byte[] state = new byte[256];
			GetKeyboardState(state);
			if (shift) { state[VK_SHIFT] = 0x80; state[VK_LSHIFT] = 0x80; }
			if (ctrl) { state[VK_CONTROL] = 0x80; state[VK_LCONTROL] = 0x80; }
			SetKeyboardState(state);
			try {
				if (shift) Send(h, WM_KEYDOWN, (IntPtr)VK_SHIFT, KeyLParam(VK_SHIFT, false, false));
				if (ctrl) Send(h, WM_KEYDOWN, (IntPtr)VK_CONTROL, KeyLParam(VK_CONTROL, false, false));
				body();
				if (ctrl) Send(h, WM_KEYUP, (IntPtr)VK_CONTROL, KeyLParam(VK_CONTROL, true, false));
				if (shift) Send(h, WM_KEYUP, (IntPtr)VK_SHIFT, KeyLParam(VK_SHIFT, true, false));
			} finally {
				state[VK_SHIFT] = 0; state[VK_LSHIFT] = 0; state[VK_CONTROL] = 0; state[VK_LCONTROL] = 0;
				SetKeyboardState(state);
			}
		} finally {
			AttachThreadInput(me, target, false);
		}
	}
	static IntPtr Layout(IntPtr h) {
		uint pid;
		return GetKeyboardLayout(GetWindowThreadProcessId(h, out pid));
	}

	// a key with Shift and Ctrl as given (for Tab, Enter, Escape and Backspace Windows' own character is below 32: the
	// client drops it, so none is sent)
	public static void Key(IntPtr h, int vk, bool shift, bool ctrl) {
		bool ext = Extended(vk);
		Held(h, shift, ctrl, () => {
			Send(h, WM_KEYDOWN, (IntPtr)vk, KeyLParam(vk, false, ext));
			Send(h, WM_KEYUP, (IntPtr)vk, KeyLParam(vk, true, ext));
		});
	}
	// one letter with its own key on the client's keyboard layout, Shift held if that key needs it
	public static void TypeChar(IntPtr h, char c) {
		short scan = VkKeyScanExW(c, Layout(h));
		if (scan == -1 || (scan & 0x0600) != 0) {
			// no key for it here (or only with Ctrl or AltGr): Windows' character message alone, as a dead key, an
			// Alt+code or an input method gives it
			Send(h, WM_CHAR, (IntPtr)c, new IntPtr(1));
			return;
		}
		int vk = scan & 0xFF;
		bool shift = (scan & 0x0100) != 0;
		Held(h, shift, false, () => {
			Send(h, WM_KEYDOWN, (IntPtr)vk, KeyLParam(vk, false, false));
			Send(h, WM_CHAR, (IntPtr)c, KeyLParam(vk, false, false));
			Send(h, WM_KEYUP, (IntPtr)vk, KeyLParam(vk, true, false));
		});
	}
	// a key put in the window's queue: the client's own loop runs Windows' TranslateMessage, which makes the letter
	// (false: the letter needs Shift or has no key)
	public static bool PostLetter(IntPtr h, char c) {
		short scan = VkKeyScanExW(c, Layout(h));
		if (scan == -1 || (scan & 0xFF00) != 0)
			return false;
		int vk = scan & 0xFF;
		PostMessageW(h, WM_KEYDOWN, (IntPtr)vk, KeyLParam(vk, false, false));
		Thread.Sleep(40);
		PostMessageW(h, WM_KEYUP, (IntPtr)vk, KeyLParam(vk, true, false));
		Thread.Sleep(40);
		return true;
	}
	// a left click at window coordinates
	public static void Click(IntPtr h, int x, int y) {
		IntPtr lp = new IntPtr(((long)y << 16) | ((long)x & 0xFFFF));
		Send(h, WM_MOUSEMOVE, IntPtr.Zero, lp);
		Thread.Sleep(60);
		Send(h, WM_LBUTTONDOWN, (IntPtr)1, lp);
		Thread.Sleep(60);
		Send(h, WM_LBUTTONUP, IntPtr.Zero, lp);
	}
	[DllImport("user32.dll")] static extern bool GetClientRect(IntPtr h, out RECT r);
	// a code for what one part of the window shows (client coordinates; its own picture, not the screen's)
	public static string RegionCode(IntPtr h, int x, int y, int w, int hh) {
		RECT r;
		GetClientRect(h, out r);
		using (var bmp = new System.Drawing.Bitmap(Math.Max(1, r.Right - r.Left), Math.Max(1, r.Bottom - r.Top)))
		using (var g = System.Drawing.Graphics.FromImage(bmp)) {
			IntPtr hdc = g.GetHdc();
			PrintWindow(h, hdc, 3); // PW_CLIENTONLY | PW_RENDERFULLCONTENT
			g.ReleaseHdc(hdc);
			long code = 17;
			for (int j = Math.Max(0, y); j < y + hh && j < bmp.Height; j++)
				for (int i = Math.Max(0, x); i < x + w && i < bmp.Width; i++)
					code = unchecked(code * 31 + bmp.GetPixel(i, j).ToArgb());
			return code.ToString("x");
		}
	}
	// the window's own picture (right even when another window lies over it)
	public static void Shot(IntPtr h, string file) {
		RECT r;
		GetWindowRect(h, out r);
		using (var bmp = new System.Drawing.Bitmap(r.Right - r.Left, r.Bottom - r.Top))
		using (var g = System.Drawing.Graphics.FromImage(bmp)) {
			IntPtr hdc = g.GetHdc();
			PrintWindow(h, hdc, 2);
			g.ReleaseHdc(hdc);
			bmp.Save(file, System.Drawing.Imaging.ImageFormat.Png);
		}
	}
}
'@
}
[void][LtcRealInput]::SetProcessDPIAware()
$keys = @{
	'tab' = @([LtcRealInput]::VK_TAB, $false, $false); 'shift+tab' = @([LtcRealInput]::VK_TAB, $true, $false)
	'enter' = @([LtcRealInput]::VK_RETURN, $false, $false); 'escape' = @([LtcRealInput]::VK_ESCAPE, $false, $false)
	'backspace' = @([LtcRealInput]::VK_BACK, $false, $false); 'up' = @([LtcRealInput]::VK_UP, $false, $false)
	'down' = @([LtcRealInput]::VK_DOWN, $false, $false); 'ctrl+a' = @(0x41, $false, $true); 'ctrl+v' = @(0x56, $false, $true)
}

# the test account: made for this run, removed at the end (id 120 is kept for it; never another account's)
$accountId = 120
$email = '@keys'
$names = @('Keys Tester', 'Keys Tester Two')
$taken = Invoke-Sql "SELECT COUNT(*) FROM accounts WHERE id = $accountId AND email <> '$email'"
if ($taken -ne '0') { throw "account id $accountId belongs to another account: not touched" }
$takenNames = Invoke-Sql "SELECT COUNT(*) FROM players WHERE name IN ('$($names -join "','")') AND account_id <> $accountId"
if ($takenNames -ne '0') { throw "a character named '$($names -join "' or '")' belongs to another account" }
$rng = [Security.Cryptography.RandomNumberGenerator]::Create()
function Pick([string]$set, [int]$count) {
	$b = New-Object byte[] $count
	$rng.GetBytes($b)
	return -join ($b | ForEach-Object { $set[$_ % $set.Length] })
}
# letters, digits, signs that need Shift and the accented e, n and u (no key on a US keyboard: they come as Windows'
# character message), shuffled; the website allows any letters in a password and keeps the SHA-1 of their UTF-8
$accents = [string][char]0xE9 + [char]0xF1 + [char]0xFC
$parts = (Pick 'ABCDEFGHJKLMNPQRSTUVWXYZ' 3) + (Pick 'abcdefghijkmnopqrstuvwxyz' 4) + (Pick '23456789' 3) + (Pick '!#$%&*' 2) + $accents
$password = -join ($parts.ToCharArray() | Sort-Object { Get-Random })
$hash = (([Security.Cryptography.SHA1]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($password))) | ForEach-Object { $_.ToString('x2') }) -join ''
$runWord = (Pick 'abcdefghijkmnopqrstuvwxyz' 8)

$mod = "$client\mods\lunaris_keys_test"
$clipboard = $null
$otc = $null
try {
	# (10 days of VIP: the character list's "VIP - 10 Days Left"; no daily reward taken yet: a gift on each character)
	Invoke-Sql "DELETE FROM accounts WHERE id = $accountId; DELETE FROM account_sessions WHERE account_id = $accountId;
		INSERT INTO accounts (id, name, email, password, type, premdays, lastday, creation, created, email_verified, vip_until)
		VALUES ($accountId, 'keystester', '$email', '$hash', 1, 0, 0, UNIX_TIMESTAMP(), UNIX_TIMESTAMP(), 1, UNIX_TIMESTAMP() + 10 * 86400);
		INSERT INTO players (name, group_id, account_id, level, vocation, health, healthmax, experience, lookbody, lookfeet, lookhead, looklegs, looktype, mana, manamax, town_id, conditions, cap, sex, created) VALUES
		('$($names[0])', 1, $accountId, 20, 1, 185, 185, 98800, 106, 95, 78, 116, 130, 90, 90, 8, '', 470, 1, UNIX_TIMESTAMP()),
		('$($names[1])', 1, $accountId, 8, 2, 185, 185, 4200, 106, 95, 78, 116, 130, 90, 90, 8, '', 470, 1, UNIX_TIMESTAMP());" | Out-Null

	if (Test-Path $mod) { Remove-Item $mod -Recurse -Force }
	New-Item -ItemType Directory -Force $mod | Out-Null
	Copy-Item "$PSScriptRoot\keys_test\*" $mod -Force
	$pwHex = (($latin1.GetBytes($password)) | ForEach-Object { $_.ToString('x2') }) -join ''
	[IO.File]::WriteAllText("$mod\creds.txt", "$email`n$pwHex`n$($names[0])`n$($names[1])`n$runWord`n", (New-Object Text.UTF8Encoding $false))
	$pwHex = $null
	try { $clipboard = Get-Clipboard -Raw -ErrorAction Stop } catch { $clipboard = $null }
	if (Test-Path $logFile) { Remove-Item $logFile -Force }
	# a clean start: the test build's own settings go (a device or e-mail an earlier run remembered changes the first screen)
	# (OTClient keeps them in %APPDATA%\lunarisot\<name>\<name>\)
	Get-ChildItem (Join-Path $env:APPDATA "lunarisot\$compact") -Recurse -Filter config.otml -ErrorAction SilentlyContinue | Remove-Item -Force
	New-Item -ItemType Directory -Force $shots | Out-Null

	$otc = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
	for ($i = 0; $i -lt 60 -and $otc.MainWindowHandle -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 250; $otc.Refresh() }
	$h = $otc.MainWindowHandle
	if ($h -eq [IntPtr]::Zero) { throw 'the client window did not appear' }
	Start-Sleep -Milliseconds 500
	# a -Width x -Height window (a first start opens maximized: back to a normal window first, 9 = SW_RESTORE)
	[void][LtcRealInput]::ShowWindow($h, 9)
	[void][LtcRealInput]::MoveWindow($h, $(if ($Width -gt 2000) { 0 } else { 40 }), $(if ($Height -gt 1200) { 0 } else { 40 }), $Width, $Height, $true)

	$done = @{}
	$deadline = (Get-Date).AddSeconds(300)
	while ((Get-Date) -lt $deadline -and -not $otc.HasExited) {
		Start-Sleep -Milliseconds 150
		$lines = Read-Log
		foreach ($m in ($lines | Select-String '\[KEYS\] DO (\d+) (\S+)(?: (.*))?$')) {
			$n = [int]$m.Matches[0].Groups[1].Value
			if ($done.ContainsKey($n)) { continue }
			$done[$n] = $true
			$action = $m.Matches[0].Groups[2].Value
			$arg = $m.Matches[0].Groups[3].Value.Trim()
			switch ($action) {
				'click' { $xy = $arg -split ' '; [LtcRealInput]::Click($h, [int]$xy[0], [int]$xy[1]) }
				'dblclick' { $xy = $arg -split ' '; [LtcRealInput]::Click($h, [int]$xy[0], [int]$xy[1]); Start-Sleep -Milliseconds 100; [LtcRealInput]::Click($h, [int]$xy[0], [int]$xy[1]) }
				'posttype' { foreach ($c in (Unhex $arg).ToCharArray()) { if (-not [LtcRealInput]::PostLetter($h, $c)) { throw "posttype: '$c' needs Shift or has no key" } } }
				'type' { foreach ($c in (Unhex $arg).ToCharArray()) { [LtcRealInput]::TypeChar($h, $c) } }
				'typesecret' { foreach ($c in $password.ToCharArray()) { [LtcRealInput]::TypeChar($h, $c) } }
				'key' {
					$k = $keys[$arg]
					if (-not $k) { throw "unknown key '$arg'" }
					[LtcRealInput]::Key($h, $k[0], $k[1], $k[2])
				}
				'clip' {
					$text = Unhex $arg
					for ($t = 0; $t -lt 10; $t++) {
						try { Set-Clipboard -Value $text -ErrorAction Stop; Start-Sleep -Milliseconds 300; if ((Get-Clipboard -Raw) -eq $text) { break } } catch { Start-Sleep -Milliseconds 300 }
					}
				}
				'shot' { [LtcRealInput]::Shot($h, "$shots\$arg.png") }
				'collected' {
					# the account's VIP ends and the first character takes its daily reward (storage 13412 = the last server save,
					# as the game sets it: the later of global storage 14110 and today's or yesterday's globalServerSaveTime)
					$save = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^globalServerSaveTime\s*=\s*"([^"]*)"').Groups[1].Value
					$hms = @(($save -split ':') | ForEach-Object { [int]$_ }) + @(0, 0, 0)
					$at = (Get-Date).Date.AddHours($hms[0]).AddMinutes($hms[1]).AddSeconds($hms[2])
					if ($at -gt (Get-Date)) { $at = $at.AddDays(-1) }
					$last = [DateTimeOffset]::new($at).ToUnixTimeSeconds()
					$stored = Invoke-Sql ('SELECT `value` FROM `global_storage` WHERE `key` = ''14110''')
					if ($stored -match '^\d+$' -and [int64]$stored -gt $last) { $last = [int64]$stored }
					Invoke-Sql ('INSERT INTO `player_storage` (`player_id`, `key`, `value`) SELECT `id`, 13412, ' + $last + ' FROM `players` WHERE `account_id` = ' + $accountId + ' AND `name` = ''' + $names[0] + ''' ON DUPLICATE KEY UPDATE `value` = ' + $last + '; UPDATE `accounts` SET `vip_until` = 0 WHERE `id` = ' + $accountId + ' AND `email` = ''' + $email + '''') | Out-Null
				}
				'moving' {
					# how many different pictures that part shows in a second (8 looks, 125 ms apart)
					$v = $arg -split ' '
					$codes = @(for ($k = 0; $k -lt 8; $k++) { [LtcRealInput]::RegionCode($h, [int]$v[0], [int]$v[1], [int]$v[2], [int]$v[3]); Start-Sleep -Milliseconds 125 })
					$result = @($codes | Select-Object -Unique).Count
				}
				default { throw "unknown action '$action'" }
			}
			Write-Host "did $n $action$(if ($action -ne 'typesecret' -and $arg) { ' ' + $arg })$(if ($null -ne $result) { ' -> ' + $result })"
			[IO.File]::WriteAllText("$mod\ack.txt", "$n $result", (New-Object Text.UTF8Encoding $false))
			$result = $null
		}
		if ($lines | Select-String '\[KEYS\] DONE' -Quiet) { break }
	}
	[LtcRealInput]::Shot($h, "$shots\end.png")
} finally {
	if ($otc -and -not $otc.HasExited) {
		[void]$otc.CloseMainWindow()
		if (-not $otc.WaitForExit(10000)) { $otc.Kill() }
	}
	Remove-Item $mod -Recurse -Force -ErrorAction SilentlyContinue
	if ($null -ne $clipboard) { try { Set-Clipboard -Value $clipboard } catch {} }
	$password = $null
	# never under a character still in the game: the server would save it into rows that are gone (it drops a character
	# whose client closed within about 3 minutes)
	$online = '0'
	for ($t = 0; $t -lt 60; $t++) {
		$online = Invoke-Sql "SELECT COUNT(*) FROM players_online o JOIN players p ON p.id = o.player_id WHERE p.account_id = $accountId"
		if ($online -eq '0') { break }
		if ($t -eq 0) { Write-Host 'a test character is still in the game: waiting for the server to drop it (up to 5 minutes)' }
		Start-Sleep -Seconds 5
	}
	if ($online -ne '0') {
		Write-Host "FAIL a test character stayed in the game: the test account $accountId is left in place (remove it once the character is out)"; $failed++
	} else {
		try { Invoke-Sql "DELETE FROM accounts WHERE id = $accountId AND email = '$email'; DELETE FROM account_sessions WHERE account_id = $accountId;" | Out-Null } catch { Write-Host "FAIL the test account was not removed: $_"; $failed++ }
	}
}

$logLines = Read-Log
$lines = @($logLines | Where-Object { $_ -match '\[KEYS\] (PASS|FAIL|DONE|NOTE)' } | ForEach-Object { $_ -replace '^.*\[KEYS\] ', '' })
$lines | ForEach-Object { Write-Host $_ }
Check (@($lines | Where-Object { $_ -match '^DONE \d+ passed, 0 failed' }).Count -eq 1) 'the client test finished with no failure'
Check ((Invoke-Sql "SELECT COUNT(*) FROM accounts WHERE id = $accountId") -eq '0') 'the test account is gone again'
$errors = @($logLines | Where-Object { ($_ -match '\[error\]|LUA ERROR|ERROR:') -and $_ -notmatch 'Invalid thing type client id 0' })
Check ($errors.Count -eq 0) "no client errors in its log ($($errors.Count))"
$errors | Select-Object -First 5 | ForEach-Object { Write-Host "  $_" }
Write-Host "pictures: $shots"
if ($failed) { Write-Host "keys-run: $failed failed"; exit 1 }
Write-Host 'keys-run: all passed'
