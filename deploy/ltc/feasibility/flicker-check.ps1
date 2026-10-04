# Does the Lunaris Client flicker? (client launch chat, 2026-10-04; the owner: "why is there some intermittent
# flickering in the client? i noticed it while you were doing your tests"). Starts a test build, sizes its window to
# 1280 x 800, waits for the login screen, then watches the window's inside as the screen shows it (screen captures,
# which never touch the client) and looks for blinks: a part of the picture that changes for one capture and comes
# straight back, after one or two captures (a still screen or a moving one never does that). Three rounds of -Seconds:
#   A. the client left alone;
#   B. the same, while the window is also pictured with PrintWindow every 250 ms, as launch-preview.ps1 does;
#   C. the control: the window hidden for 60 ms every 2 s, blinks the check must find (else its zeros mean nothing).
# A blink in B only: our test harness's pictures cause it, not the client. Blinks are saved as pictures (the capture
# before, the blink, the next and the one after). Never the owner's copy.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\flicker-check.ps1 -Client deploy\out\forge\LunarisClient
# Output: logs\flicker-<time>\ (summary.txt, blink-*.png).
param([Parameter(Mandatory = $true)][string]$Client, [int]$Seconds = 40, [int]$WaitLogin = 25)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$Client = (Resolve-Path $Client).Path
if ($Client.TrimEnd('\') -eq "$R\deploy\out\LunarisClient") { throw 'not the owner''s copy: give a test build (-Out a folder of its own)' }
$exe = "$Client\LunarisClient.exe"
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
$out = "$R\logs\flicker-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $out | Out-Null

Add-Type -AssemblyName System.Drawing
if (-not ('LunarisFlicker' -as [type])) {
	Add-Type -ReferencedAssemblies System.Drawing @'
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class LunarisFlicker {
	[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
	[DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
	[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
	[DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
	[DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
	[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
	[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
	[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
	public struct RECT { public int Left, Top, Right, Bottom; }
	public struct POINT { public int X, Y; }
	// the window's inside as the screen shows it
	public static Bitmap Screen(IntPtr h) {
		RECT r; GetClientRect(h, out r);
		POINT p = new POINT(); ClientToScreen(h, ref p);
		int w = Math.Max(1, r.Right - r.Left), ht = Math.Max(1, r.Bottom - r.Top);
		Bitmap b = new Bitmap(w, ht, PixelFormat.Format32bppArgb);
		using (Graphics g = Graphics.FromImage(b)) g.CopyFromScreen(p.X, p.Y, 0, 0, new Size(w, ht), CopyPixelOperation.SourceCopy);
		return b;
	}
	// a picture of the window by PrintWindow (its inside, full content), as launch-preview.ps1 takes them
	public static void Poke(IntPtr h) {
		RECT r; GetClientRect(h, out r);
		using (Bitmap b = new Bitmap(Math.Max(1, r.Right), Math.Max(1, r.Bottom), PixelFormat.Format32bppArgb))
		using (Graphics g = Graphics.FromImage(b)) {
			IntPtr dc = g.GetHdc();
			try { PrintWindow(h, dc, 3); } finally { g.ReleaseHdc(dc); }
		}
	}
	// each tile's mean red, green and blue in a cols x rows grid (every second pixel)
	public static double[] Tiles(Bitmap b, int cols, int rows) {
		BitmapData d = b.LockBits(new Rectangle(0, 0, b.Width, b.Height), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
		try {
			byte[] px = new byte[d.Stride * b.Height];
			Marshal.Copy(d.Scan0, px, 0, px.Length);
			double[] s = new double[cols * rows * 3]; int[] n = new int[cols * rows];
			for (int y = 0; y < b.Height; y += 2) {
				int ty = Math.Min(rows - 1, y * rows / b.Height);
				for (int x = 0; x < b.Width; x += 2) {
					int t = ty * cols + Math.Min(cols - 1, x * cols / b.Width), i = y * d.Stride + 4 * x;
					s[3 * t] += px[i + 2]; s[3 * t + 1] += px[i + 1]; s[3 * t + 2] += px[i]; n[t]++;
				}
			}
			for (int t = 0; t < cols * rows; t++) for (int c = 0; c < 3; c++) s[3 * t + c] /= Math.Max(1, n[t]);
			return s;
		} finally { b.UnlockBits(d); }
	}
	static double Diff(double[] a, double[] b, int t) {
		return (Math.Abs(a[3 * t] - b[3 * t]) + Math.Abs(a[3 * t + 1] - b[3 * t + 1]) + Math.Abs(a[3 * t + 2] - b[3 * t + 2])) / 3;
	}
	// tiles that changed from a to b and came straight back in c (a blink of one capture), or changed from a to b, held in
	// c and came back in d (two captures); and the biggest such change
	public static int Blinks(double[] a, double[] b, double[] c, double[] d, double big, double small, out double most) {
		int count = 0; most = 0;
		for (int t = 0; t < a.Length / 3; t++) {
			double ab = Diff(a, b, t), bc = Diff(b, c, t), ac = Diff(a, c, t);
			if (ab > big && bc > big && ac < small) { count++; most = Math.Max(most, Math.Min(ab, bc)); continue; }
			if (d != null) {
				double cd = Diff(c, d, t), ad = Diff(a, d, t);
				if (ab > big && bc < small && cd > big && ad < small) { count++; most = Math.Max(most, Math.Min(ab, cd)); }
			}
		}
		return count;
	}
	public static double Mean(double[] a) { double s = 0; foreach (double v in a) s += v; return s / a.Length; }
	[DllImport("user32.dll")] public static extern bool ShowWindowAsync(IntPtr h, int cmd);
	// the control: the window hidden for hideMs every periodMs, for durationMs (blinks the check must find)
	public static void Control(IntPtr h, int periodMs, int hideMs, int durationMs) {
		System.Threading.Thread t = new System.Threading.Thread(() => {
			System.Diagnostics.Stopwatch sw = System.Diagnostics.Stopwatch.StartNew();
			while (sw.ElapsedMilliseconds + periodMs < durationMs) {
				System.Threading.Thread.Sleep(periodMs);
				ShowWindowAsync(h, 0);
				System.Threading.Thread.Sleep(hideMs);
				ShowWindowAsync(h, 8);
			}
		});
		t.IsBackground = true;
		t.Start();
	}
}
'@
}
[void][LunarisFlicker]::SetProcessDPIAware()

$p = Start-Process -FilePath $exe -WorkingDirectory $Client -PassThru
try {
	for ($i = 0; $i -lt 80 -and $p.MainWindowHandle -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 250; $p.Refresh() }
	$h = $p.MainWindowHandle
	if ($h -eq [IntPtr]::Zero) { throw 'the client showed no window' }
	# 1280 x 800 inside, near the top left of the screen, in front
	Start-Sleep -Milliseconds 800
	[void][LunarisFlicker]::ShowWindow($h, 9)
	$wr = New-Object LunarisFlicker+RECT; $cr = New-Object LunarisFlicker+RECT
	[void][LunarisFlicker]::GetWindowRect($h, [ref]$wr); [void][LunarisFlicker]::GetClientRect($h, [ref]$cr)
	$extraW = ($wr.Right - $wr.Left) - $cr.Right; $extraH = ($wr.Bottom - $wr.Top) - $cr.Bottom
	[void][LunarisFlicker]::SetWindowPos($h, [IntPtr]::Zero, 40, 40, 1280 + $extraW, 800 + $extraH, 0x0040)
	[void][LunarisFlicker]::SetForegroundWindow($h)
	Start-Sleep -Seconds $WaitLogin

	$summary = New-Object Collections.Generic.List[string]
	$saved = 0
	# C, the control: the window hidden for 60 ms every 2 s (about 20 blinks the check must find)
	foreach ($round in @(@('A', 'the client left alone', 'none'), @('B', 'with PrintWindow pictures every 250 ms', 'poke'), @('C', 'control: the window hidden 60 ms every 2 s', 'control'))) {
		[void][LunarisFlicker]::SetForegroundWindow($h)
		Start-Sleep -Milliseconds 500
		$frames = 0; $blinkFrames = 0; $blinkTiles = 0; $worst = 0.0
		$prev = @(); $bitmaps = @()
		$clock = [Diagnostics.Stopwatch]::StartNew(); $lastPoke = -1000
		if ($round[2] -eq 'control') { [LunarisFlicker]::Control($h, 2000, 60, $Seconds * 1000) }
		while ($clock.ElapsedMilliseconds -lt $Seconds * 1000) {
			if ($round[2] -eq 'poke' -and $clock.ElapsedMilliseconds - $lastPoke -ge 250) { [LunarisFlicker]::Poke($h); $lastPoke = $clock.ElapsedMilliseconds }
			$bmp = [LunarisFlicker]::Screen($h)
			$tiles = [LunarisFlicker]::Tiles($bmp, 32, 20)
			$frames++
			if ($frames -eq 1) { $bmp.Save("$out\sample-$($round[0]).png") }
			$prev += , $tiles; $bitmaps += $bmp
			if ($prev.Count -gt 4) { $prev = $prev[1..4]; $bitmaps[0].Dispose(); $bitmaps = $bitmaps[1..4] }
			if ($prev.Count -eq 4) {
				$most = 0.0
				$n = [LunarisFlicker]::Blinks($prev[0], $prev[1], $prev[2], $prev[3], 12, 4, [ref]$most)
				if ($n -gt 0) {
					$blinkFrames++; $blinkTiles += $n; $worst = [Math]::Max($worst, $most)
					if ($saved -lt 12) {
						$stamp = '{0}-{1:00000}' -f $round[0], $clock.ElapsedMilliseconds
						for ($i = 0; $i -lt 4; $i++) { $bitmaps[$i].Save("$out\blink-$stamp-$i.png") }
						$saved++
					}
				}
			}
		}
		foreach ($b in $bitmaps) { $b.Dispose() }
		Start-Sleep -Milliseconds 200
		[void][LunarisFlicker]::ShowWindow($h, 5)
		$fps = [Math]::Round($frames / $clock.Elapsed.TotalSeconds, 1)
		$summary.Add(("round {0} ({1}): {2} captures in {3} s ({4} a second); blinks in {5} captures, {6} tiles, the biggest {7:N1} of 255" -f $round[0], $round[1], $frames, $Seconds, $fps, $blinkFrames, $blinkTiles, $worst))
	}
	[IO.File]::WriteAllLines("$out\summary.txt", [string[]]$summary, (New-Object Text.UTF8Encoding $false))
	$summary
} finally {
	if (-not $p.HasExited) {
		[void]$p.CloseMainWindow()
		if (-not $p.WaitForExit(10000)) { $p.Kill() }
	}
}
"Results in $out"
