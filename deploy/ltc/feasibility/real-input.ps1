# Real Windows input for the Lunaris Client's window, shared by the runners that type and click as a player does
# (keys-run.ps1, deep-run.ps1; client chat, 2026-10-05). Dot-source it, then call Invoke-RealInput for each request of a
# test mod ("DO <n> <action> <args>" in the client's log). Every input is a Windows message to the client's window, as a
# keyboard or a mouse gives it; nothing sets a field's text or calls a client function by script.
#   click X Y | rclick X Y | dblclick X Y | move X Y   a left click, a right click, a double-click (0.1 s apart), the mouse
#                                                      moved there (for a tooltip or a hover); window coordinates
#   wheel X Y N         the mouse wheel N notches at X Y (N < 0: towards the player, scrolling down)
#   drag X1 Y1 X2 Y2    the left button pressed at X1 Y1, moved in steps, let go at X2 Y2
#   posttype HEX        keys posted to the window's queue: Windows' own TranslateMessage in the client's loop makes the
#                       letters (keys with no Shift only)
#   type HEX            each letter with its real key, Shift held where the keyboard needs it; a letter with no key on
#                       this keyboard (an accented one on a US keyboard) comes as Windows' character message alone, as
#                       after a dead key or Alt+0233
#   key NAME            one key with its modifiers held: tab, enter, escape, backspace, delete, space, up, down, left,
#                       right, home, end, pageup, pagedown, insert, f1..f12, a..z, 0..9, each with ctrl+, shift+ or
#                       alt+ in front (e.g. ctrl+a, shift+tab, alt+h, ctrl+shift+f1)
#   hold NAME MS        one key (no modifiers) held down MS milliseconds, then let go: the client repeats it meanwhile
#   clip HEX            the text on the clipboard (a runner puts the owner's clipboard text back at the end)
#   shot NAME           the window's picture into <shots>\NAME.png
#   moving X Y W H      how many different pictures that part of the window shows in a second (8 looks, 125 ms apart)
#   pixels X Y W H [PX PY]...  what that part of the window shows: "nonblack=<share of its pixels not near black>
#                       colours=<how many colours>" and, for each point PX PY, " at=r,g,b;r,g,b..." (the window's picture)
#   grab X Y W H NAME   that part of the window's picture, as it is, into <shots>\grab-NAME.png
#   align NAME1 NAME2   how two grabs line up: "best=dx,dy share=<s> at0=<s> n=<pixels>", the shift of the second (-2..2
#                       each way) where the most of the first's lit pixels (not near black) have the same colour there;
#                       share: the part that does not, at that shift and with none (at0); n: the lit pixels compared
# HEX is the text as hex of the client's Latin-1 letters.

if (-not ('LtcRealInput' -as [type])) {
	Add-Type -AssemblyName System.Drawing
	Add-Type -ReferencedAssemblies System.Drawing @'
using System;
using System.Runtime.InteropServices;
using System.Threading;

// Windows input for the Lunaris Client's window, as a keyboard and a mouse give it (real-input.ps1)
public static class LtcRealInput {
	const uint WM_KEYDOWN = 0x0100, WM_KEYUP = 0x0101, WM_CHAR = 0x0102, WM_SYSKEYDOWN = 0x0104, WM_SYSKEYUP = 0x0105;
	const uint WM_MOUSEMOVE = 0x0200, WM_LBUTTONDOWN = 0x0201, WM_LBUTTONUP = 0x0202, WM_RBUTTONDOWN = 0x0204,
		WM_RBUTTONUP = 0x0205, WM_MOUSEWHEEL = 0x020A, WM_CLOSE = 0x0010;
	const uint SMTO_ABORTIFHUNG = 0x0002;
	public const int VK_BACK = 0x08, VK_TAB = 0x09, VK_RETURN = 0x0D, VK_SHIFT = 0x10, VK_CONTROL = 0x11, VK_MENU = 0x12,
		VK_ESCAPE = 0x1B, VK_SPACE = 0x20, VK_PRIOR = 0x21, VK_NEXT = 0x22, VK_END = 0x23, VK_HOME = 0x24, VK_LEFT = 0x25,
		VK_UP = 0x26, VK_RIGHT = 0x27, VK_DOWN = 0x28, VK_INSERT = 0x2D, VK_DELETE = 0x2E, VK_F1 = 0x70, VK_LSHIFT = 0xA0,
		VK_LCONTROL = 0xA2, VK_LMENU = 0xA4;

	[StructLayout(LayoutKind.Sequential)]
	public struct MSG { public IntPtr hwnd; public uint message; public IntPtr wParam; public IntPtr lParam; public uint time; public int ptX; public int ptY; }
	[StructLayout(LayoutKind.Sequential)]
	public struct RECT { public int Left, Top, Right, Bottom; }
	[StructLayout(LayoutKind.Sequential)]
	public struct POINT { public int X, Y; }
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
	[DllImport("user32.dll")] static extern bool ClientToScreen(IntPtr h, ref POINT p);
	[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
	[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
	[DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h, int x, int y, int w, int hh, bool repaint);
	[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
	[DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
	[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);

	static IntPtr KeyLParam(int vk, bool up, bool extended, bool alt) {
		long scan = MapVirtualKeyW((uint)vk, 0);
		long l = 1 | (scan << 16);
		if (extended) l |= 1L << 24;
		if (alt) l |= 1L << 29; // the context code: Alt is down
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
	// Shift, Ctrl and Alt held for the client's keyboard thread while the messages go in (its window procedure reads them
	// from their own key messages and with GetKeyState), then let go: this thread shares that thread's key state for the
	// moment (AttachThreadInput). With Alt, Windows sends system keys (WM_SYSKEYDOWN), as it does for a real Alt.
	static void Held(IntPtr h, bool shift, bool ctrl, bool alt, Action body) {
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
			if (alt) { state[VK_MENU] = 0x80; state[VK_LMENU] = 0x80; }
			SetKeyboardState(state);
			try {
				if (shift) Send(h, WM_KEYDOWN, (IntPtr)VK_SHIFT, KeyLParam(VK_SHIFT, false, false, false));
				if (ctrl) Send(h, WM_KEYDOWN, (IntPtr)VK_CONTROL, KeyLParam(VK_CONTROL, false, false, false));
				if (alt) Send(h, WM_SYSKEYDOWN, (IntPtr)VK_MENU, KeyLParam(VK_MENU, false, false, true));
				body();
				if (alt) Send(h, WM_SYSKEYUP, (IntPtr)VK_MENU, KeyLParam(VK_MENU, true, false, false));
				if (ctrl) Send(h, WM_KEYUP, (IntPtr)VK_CONTROL, KeyLParam(VK_CONTROL, true, false, false));
				if (shift) Send(h, WM_KEYUP, (IntPtr)VK_SHIFT, KeyLParam(VK_SHIFT, true, false, false));
			} finally {
				state[VK_SHIFT] = 0; state[VK_LSHIFT] = 0; state[VK_CONTROL] = 0; state[VK_LCONTROL] = 0;
				state[VK_MENU] = 0; state[VK_LMENU] = 0;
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

	// a key with Shift, Ctrl and Alt as given (for Tab, Enter, Escape and Backspace Windows' own character is below 32: the
	// client drops it, so none is sent; for a letter key with Ctrl or Alt Windows makes no letter either)
	public static void Key(IntPtr h, int vk, bool shift, bool ctrl, bool alt) {
		bool ext = Extended(vk);
		uint down = alt && !ctrl ? WM_SYSKEYDOWN : WM_KEYDOWN, up = alt && !ctrl ? WM_SYSKEYUP : WM_KEYUP;
		Held(h, shift, ctrl, alt, () => {
			Send(h, down, (IntPtr)vk, KeyLParam(vk, false, ext, alt));
			Send(h, up, (IntPtr)vk, KeyLParam(vk, true, ext, alt));
		});
	}
	// a key held down for some time (the client makes its own repeats while it is down), then let go
	public static void Hold(IntPtr h, int vk, int millis) {
		bool ext = Extended(vk);
		Send(h, WM_KEYDOWN, (IntPtr)vk, KeyLParam(vk, false, ext, false));
		Thread.Sleep(millis);
		Send(h, WM_KEYUP, (IntPtr)vk, KeyLParam(vk, true, ext, false));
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
		Held(h, shift, false, false, () => {
			Send(h, WM_KEYDOWN, (IntPtr)vk, KeyLParam(vk, false, false, false));
			Send(h, WM_CHAR, (IntPtr)c, KeyLParam(vk, false, false, false));
			Send(h, WM_KEYUP, (IntPtr)vk, KeyLParam(vk, true, false, false));
		});
	}
	// a key put in the window's queue: the client's own loop runs Windows' TranslateMessage, which makes the letter
	// (false: the letter needs Shift or has no key)
	public static bool PostLetter(IntPtr h, char c) {
		short scan = VkKeyScanExW(c, Layout(h));
		if (scan == -1 || (scan & 0xFF00) != 0)
			return false;
		int vk = scan & 0xFF;
		PostMessageW(h, WM_KEYDOWN, (IntPtr)vk, KeyLParam(vk, false, false, false));
		Thread.Sleep(40);
		PostMessageW(h, WM_KEYUP, (IntPtr)vk, KeyLParam(vk, true, false, false));
		Thread.Sleep(40);
		return true;
	}
	static IntPtr Point(int x, int y) {
		return new IntPtr(((long)(y & 0xFFFF) << 16) | ((long)x & 0xFFFF));
	}
	// the mouse moved to window coordinates (no button)
	public static void Move(IntPtr h, int x, int y) {
		Send(h, WM_MOUSEMOVE, IntPtr.Zero, Point(x, y));
	}
	// a left click at window coordinates
	public static void Click(IntPtr h, int x, int y) {
		IntPtr lp = Point(x, y);
		Send(h, WM_MOUSEMOVE, IntPtr.Zero, lp);
		Thread.Sleep(60);
		Send(h, WM_LBUTTONDOWN, (IntPtr)1, lp);
		Thread.Sleep(60);
		Send(h, WM_LBUTTONUP, IntPtr.Zero, lp);
	}
	// a right click at window coordinates
	public static void RightClick(IntPtr h, int x, int y) {
		IntPtr lp = Point(x, y);
		Send(h, WM_MOUSEMOVE, IntPtr.Zero, lp);
		Thread.Sleep(60);
		Send(h, WM_RBUTTONDOWN, (IntPtr)2, lp);
		Thread.Sleep(60);
		Send(h, WM_RBUTTONUP, IntPtr.Zero, lp);
	}
	// the wheel, notches > 0 away from the player (up); Windows gives the wheel's place in screen coordinates
	public static void Wheel(IntPtr h, int x, int y, int notches) {
		Send(h, WM_MOUSEMOVE, IntPtr.Zero, Point(x, y));
		Thread.Sleep(60);
		POINT p = new POINT { X = x, Y = y };
		ClientToScreen(h, ref p);
		int step = notches > 0 ? 120 : -120;
		for (int i = 0; i < Math.Abs(notches); i++) {
			long w = ((long)(step & 0xFFFF)) << 16;
			Send(h, WM_MOUSEWHEEL, new IntPtr(w), Point(p.X, p.Y));
			Thread.Sleep(80);
		}
	}
	// the left button pressed at one place, the mouse moved in 8 steps with the button held, let go at the other
	public static void Drag(IntPtr h, int x1, int y1, int x2, int y2) {
		Send(h, WM_MOUSEMOVE, IntPtr.Zero, Point(x1, y1));
		Thread.Sleep(60);
		Send(h, WM_LBUTTONDOWN, (IntPtr)1, Point(x1, y1));
		Thread.Sleep(80);
		for (int i = 1; i <= 8; i++) {
			Send(h, WM_MOUSEMOVE, (IntPtr)1, Point(x1 + (x2 - x1) * i / 8, y1 + (y2 - y1) * i / 8));
			Thread.Sleep(40);
		}
		Thread.Sleep(80);
		Send(h, WM_LBUTTONUP, IntPtr.Zero, Point(x2, y2));
	}
	// the window's close button (Windows' WM_CLOSE, posted as the title bar's X does)
	public static void Close(IntPtr h) {
		PostMessageW(h, WM_CLOSE, IntPtr.Zero, IntPtr.Zero);
	}
	// the client area's own picture (right even when another window lies over it). PrintWindow now and then hands back a
	// blank, all-white picture (a frame caught while the client presents one): such a picture is taken again, up to 5 times
	static System.Drawing.Bitmap CaptureClient(IntPtr h) {
		RECT r;
		GetClientRect(h, out r);
		int cw = Math.Max(1, r.Right - r.Left), ch = Math.Max(1, r.Bottom - r.Top);
		for (int attempt = 0; ; attempt++) {
			var bmp = new System.Drawing.Bitmap(cw, ch);
			using (var g = System.Drawing.Graphics.FromImage(bmp)) {
				IntPtr hdc = g.GetHdc();
				PrintWindow(h, hdc, 3); // PW_CLIENTONLY | PW_RENDERFULLCONTENT
				g.ReleaseHdc(hdc);
			}
			bool blank = true;
			for (int j = 0; j < 12 && blank; j++)
				for (int i = 0; i < 12 && blank; i++)
					if (bmp.GetPixel((cw - 1) * i / 11, (ch - 1) * j / 11).ToArgb() != -1)
						blank = false;
			if (!blank || attempt >= 4)
				return bmp;
			bmp.Dispose();
			Thread.Sleep(30);
		}
	}
	// a code for what one part of the window shows (client coordinates; its own picture, not the screen's)
	public static string RegionCode(IntPtr h, int x, int y, int w, int hh) {
		using (var bmp = CaptureClient(h)) {
			long code = 17;
			for (int j = Math.Max(0, y); j < y + hh && j < bmp.Height; j++)
				for (int i = Math.Max(0, x); i < x + w && i < bmp.Width; i++)
					code = unchecked(code * 31 + bmp.GetPixel(i, j).ToArgb());
			return code.ToString("x");
		}
	}
	// what one part of the window's picture shows (client coordinates): the share of its pixels that are not near black,
	// how many colours it has, and the colour at each point given (x, y pairs; "-" for a point outside the picture)
	public static string Pixels(IntPtr h, int x, int y, int w, int hh, int[] points) {
		using (var bmp = CaptureClient(h)) {
			long total = 0, lit = 0;
			var colours = new System.Collections.Generic.HashSet<int>();
			for (int j = Math.Max(0, y); j < y + hh && j < bmp.Height; j++)
				for (int i = Math.Max(0, x); i < x + w && i < bmp.Width; i++) {
					var c = bmp.GetPixel(i, j);
					total++;
					if (c.R + c.G + c.B > 48) lit++;
					colours.Add(c.ToArgb());
				}
			var sb = new System.Text.StringBuilder();
			sb.Append("nonblack=").Append(total > 0 ? ((double)lit / total).ToString("0.000", System.Globalization.CultureInfo.InvariantCulture) : "0");
			sb.Append(" colours=").Append(colours.Count);
			if (points.Length >= 2) {
				sb.Append(" at=");
				for (int k = 0; k + 1 < points.Length; k += 2) {
					if (k > 0) sb.Append(';');
					int px = points[k], py = points[k + 1];
					if (px < 0 || py < 0 || px >= bmp.Width || py >= bmp.Height) { sb.Append('-'); continue; }
					var c = bmp.GetPixel(px, py);
					sb.Append(c.R).Append(',').Append(c.G).Append(',').Append(c.B);
				}
			}
			return sb.ToString();
		}
	}
	// one part of the window's picture saved as it is (client coordinates; black outside the picture)
	public static void Grab(IntPtr h, int x, int y, int w, int hh, string file) {
		using (var bmp = CaptureClient(h))
		using (var crop = new System.Drawing.Bitmap(Math.Max(1, w), Math.Max(1, hh))) {
			for (int j = 0; j < crop.Height; j++)
				for (int i = 0; i < crop.Width; i++) {
					int px = x + i, py = y + j;
					crop.SetPixel(i, j, px >= 0 && py >= 0 && px < bmp.Width && py < bmp.Height ? bmp.GetPixel(px, py) : System.Drawing.Color.Black);
				}
			crop.Save(file, System.Drawing.Imaging.ImageFormat.Png);
		}
	}
	// how two grabs line up: each shift (dx, dy) of the second, -range..range, against the first's lit pixels (not near
	// black; the same pixels for every shift: none nearer the edge than range + 2); a pixel differs when its three
	// channels together differ by more than tol. The best shift is the one where the fewest differ (no shift first)
	public static string Align(string fileA, string fileB, int range, int tol) {
		using (var a = new System.Drawing.Bitmap(fileA))
		using (var b = new System.Drawing.Bitmap(fileB)) {
			int w = Math.Min(a.Width, b.Width), hh = Math.Min(a.Height, b.Height), edge = range + 2;
			var ca = new System.Drawing.Color[w, hh];
			var cb = new System.Drawing.Color[w, hh];
			for (int j = 0; j < hh; j++)
				for (int i = 0; i < w; i++) { ca[i, j] = a.GetPixel(i, j); cb[i, j] = b.GetPixel(i, j); }
			int n = 0;
			var differ = new int[2 * range + 1, 2 * range + 1];
			for (int j = edge; j < hh - edge; j++)
				for (int i = edge; i < w - edge; i++) {
					var c = ca[i, j];
					if (c.R + c.G + c.B <= 48) continue;
					n++;
					for (int dy = -range; dy <= range; dy++)
						for (int dx = -range; dx <= range; dx++) {
							var d = cb[i + dx, j + dy];
							if (Math.Abs(c.R - d.R) + Math.Abs(c.G - d.G) + Math.Abs(c.B - d.B) > tol) differ[dx + range, dy + range]++;
						}
				}
			int bx = 0, by = 0;
			for (int dy = -range; dy <= range; dy++)
				for (int dx = -range; dx <= range; dx++)
					if (differ[dx + range, dy + range] < differ[bx + range, by + range]) { bx = dx; by = dy; }
			var inv = System.Globalization.CultureInfo.InvariantCulture;
			Func<int, string> share = k => (n > 0 ? (double)k / n : 1.0).ToString("0.000", inv);
			return "best=" + bx + "," + by + " share=" + share(differ[bx + range, by + range]) + " at0=" + share(differ[range, range]) + " n=" + n;
		}
	}
	// one part of the window's picture saved, 4x larger (to see what moved there)
	public static void RegionSave(IntPtr h, int x, int y, int w, int hh, string file) {
		using (var bmp = CaptureClient(h))
		using (var crop = new System.Drawing.Bitmap(Math.Max(1, w) * 4, Math.Max(1, hh) * 4))
		using (var cg = System.Drawing.Graphics.FromImage(crop)) {
			cg.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.NearestNeighbor;
			cg.PixelOffsetMode = System.Drawing.Drawing2D.PixelOffsetMode.Half;
			cg.DrawImage(bmp, new System.Drawing.Rectangle(0, 0, w * 4, hh * 4), new System.Drawing.Rectangle(x, y, w, hh), System.Drawing.GraphicsUnit.Pixel);
			crop.Save(file, System.Drawing.Imaging.ImageFormat.Png);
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
$script:realLatin1 = [Text.Encoding]::GetEncoding(28591)

function ConvertFrom-RealHex([string]$h) {
	$bytes = New-Object byte[] ($h.Length / 2)
	for ($i = 0; $i -lt $bytes.Length; $i++) { $bytes[$i] = [Convert]::ToByte($h.Substring($i * 2, 2), 16) }
	return $script:realLatin1.GetString($bytes)
}

# "ctrl+shift+f1" -> the key's code and its modifiers
function Get-RealKey([string]$name) {
	$parts = $name.ToLowerInvariant() -split '\+'
	$shift = $parts -contains 'shift'; $ctrl = $parts -contains 'ctrl'; $alt = $parts -contains 'alt'
	$key = $parts[-1]
	$named = @{
		'tab' = 0x09; 'enter' = 0x0D; 'escape' = 0x1B; 'backspace' = 0x08; 'delete' = 0x2E; 'space' = 0x20; 'up' = 0x26
		'down' = 0x28; 'left' = 0x25; 'right' = 0x27; 'home' = 0x24; 'end' = 0x23; 'pageup' = 0x21; 'pagedown' = 0x22; 'insert' = 0x2D
	}
	if ($named.ContainsKey($key)) { $vk = $named[$key] }
	elseif ($key -match '^f([1-9]|1[0-2])$') { $vk = 0x6F + [int]$Matches[1] }
	elseif ($key -match '^[a-z0-9]$') { $vk = [int][char]$key.ToUpperInvariant() }
	else { throw "unknown key '$name'" }
	return @($vk, $shift, $ctrl, $alt)
}

# one request of a test mod; returns its answer ("moving", "pixels", "grab" and "align" answer) or $null. $secret: the text
# "typesecret" types (never logged); $shots: the folder for "shot" and "grab"
function Invoke-RealInput([IntPtr]$h, [string]$action, [string]$arg, [string]$secret = '', [string]$shots = '') {
	$xy = @($arg -split ' ' | Where-Object { $_ -ne '' } | ForEach-Object { $_ })
	switch ($action) {
		'click' { [LtcRealInput]::Click($h, [int]$xy[0], [int]$xy[1]) }
		'rclick' { [LtcRealInput]::RightClick($h, [int]$xy[0], [int]$xy[1]) }
		'dblclick' { [LtcRealInput]::Click($h, [int]$xy[0], [int]$xy[1]); Start-Sleep -Milliseconds 100; [LtcRealInput]::Click($h, [int]$xy[0], [int]$xy[1]) }
		'move' { [LtcRealInput]::Move($h, [int]$xy[0], [int]$xy[1]) }
		'wheel' { [LtcRealInput]::Wheel($h, [int]$xy[0], [int]$xy[1], [int]$xy[2]) }
		'drag' { [LtcRealInput]::Drag($h, [int]$xy[0], [int]$xy[1], [int]$xy[2], [int]$xy[3]) }
		'posttype' { foreach ($c in (ConvertFrom-RealHex $arg).ToCharArray()) { if (-not [LtcRealInput]::PostLetter($h, $c)) { throw "posttype: '$c' needs Shift or has no key" } } }
		'type' { foreach ($c in (ConvertFrom-RealHex $arg).ToCharArray()) { [LtcRealInput]::TypeChar($h, $c) } }
		'typesecret' { foreach ($c in $secret.ToCharArray()) { [LtcRealInput]::TypeChar($h, $c) } }
		'key' { $k = Get-RealKey $arg; [LtcRealInput]::Key($h, $k[0], $k[1], $k[2], $k[3]) }
		'hold' { $k = Get-RealKey $xy[0]; [LtcRealInput]::Hold($h, $k[0], [int]$xy[1]) }
		'clip' {
			$text = ConvertFrom-RealHex $arg
			for ($t = 0; $t -lt 10; $t++) {
				try { Set-Clipboard -Value $text -ErrorAction Stop; Start-Sleep -Milliseconds 300; if ((Get-Clipboard -Raw) -eq $text) { break } } catch { Start-Sleep -Milliseconds 300 }
			}
		}
		'shot' { [LtcRealInput]::Shot($h, (Join-Path $shots "$arg.png")) }
		'moving' {
			$codes = @(for ($k = 0; $k -lt 8; $k++) { [LtcRealInput]::RegionCode($h, [int]$xy[0], [int]$xy[1], [int]$xy[2], [int]$xy[3]); Start-Sleep -Milliseconds 125 })
			$distinct = @($codes | Select-Object -Unique).Count
			# (diagnosis: $env:LTC_MOVING_FRAMES = a folder keeps 4 crops, 4x larger, of a part that moved where nothing should)
			if ($env:LTC_MOVING_FRAMES -and $distinct -gt 1) {
				New-Item -ItemType Directory -Force $env:LTC_MOVING_FRAMES | Out-Null
				$stamp = Get-Date -Format 'HHmmss'
				for ($k = 0; $k -lt 4; $k++) { [LtcRealInput]::RegionSave($h, [int]$xy[0], [int]$xy[1], [int]$xy[2], [int]$xy[3], (Join-Path $env:LTC_MOVING_FRAMES "moving-$stamp-$($xy -join '_')-$k.png")); Start-Sleep -Milliseconds 150 }
			}
			return [string]$distinct
		}
		'pixels' {
			$points = [int[]]@($xy | Select-Object -Skip 4 | ForEach-Object { [int]$_ })
			return [LtcRealInput]::Pixels($h, [int]$xy[0], [int]$xy[1], [int]$xy[2], [int]$xy[3], $points)
		}
		'grab' {
			if ($xy[4] -notmatch '^[A-Za-z0-9-]+$') { throw "grab: a plain name, not '$($xy[4])'" }
			[LtcRealInput]::Grab($h, [int]$xy[0], [int]$xy[1], [int]$xy[2], [int]$xy[3], (Join-Path $shots "grab-$($xy[4]).png"))
			return 'saved'
		}
		'align' {
			$files = @($xy[0], $xy[1] | ForEach-Object { if ($_ -notmatch '^[A-Za-z0-9-]+$') { throw "align: a plain name, not '$_'" }; Join-Path $shots "grab-$_.png" })
			return [LtcRealInput]::Align($files[0], $files[1], 2, 24)
		}
		default { throw "unknown action '$action'" }
	}
	return $null
}
