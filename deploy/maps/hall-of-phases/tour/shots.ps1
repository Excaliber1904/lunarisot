# Tour pictures (C2 map chat, 2026-10-05): the client draws the 15 x 11 squares of its map at a scale that is not a
# whole number (3.3 at 1163 pixels high), without smoothing; this samples the middle of every source pixel back to the
# game's own size (32 pixels a square: 480 x 352) and scales that up 2x or 3x without smoothing, and lays pictures out
# on contact sheets for review.
#   . deploy\maps\hall-of-phases\tour\shots.ps1
#   ConvertTo-GamePixels <map crop png> <out png> [-Scale 2]      (map crop = run-tour.ps1's map\ folder)
#   New-ContactSheet <png files> <out png> [-Columns 4]           (each picture at 1x, its name under it)
Add-Type -AssemblyName System.Drawing
if (-not ('HopShots' -as [type])) {
	Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
public static class HopShots {
	// the map content: 15 x 11 squares of 32 pixels, scaled to the panel's height and centred across its width
	public static Bitmap ToGame(Bitmap src, int cols, int rows, int scale) {
		int w = cols * 32, h = rows * 32;
		double s = (double)src.Height / h;
		double ox = (src.Width - w * s) / 2.0;
		var outBmp = new Bitmap(w * scale, h * scale, PixelFormat.Format32bppArgb);
		var sd = src.LockBits(new Rectangle(0, 0, src.Width, src.Height), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
		var od = outBmp.LockBits(new Rectangle(0, 0, outBmp.Width, outBmp.Height), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
		int[] sp = new int[src.Width * src.Height];
		Marshal.Copy(sd.Scan0, sp, 0, sp.Length);
		int[] op = new int[outBmp.Width * outBmp.Height];
		for (int j = 0; j < h; j++) {
			int sy = Math.Min(src.Height - 1, (int)((j + 0.5) * s));
			for (int i = 0; i < w; i++) {
				int sx = Math.Min(src.Width - 1, Math.Max(0, (int)(ox + (i + 0.5) * s)));
				int c = sp[sy * src.Width + sx];
				for (int dy = 0; dy < scale; dy++)
					for (int dx = 0; dx < scale; dx++)
						op[(j * scale + dy) * outBmp.Width + i * scale + dx] = c;
			}
		}
		Marshal.Copy(op, 0, od.Scan0, op.Length);
		src.UnlockBits(sd);
		outBmp.UnlockBits(od);
		return outBmp;
	}
}
'@
}

function ConvertTo-GamePixels([string]$Path, [string]$Out, [int]$Scale = 1) {
	$src = New-Object Drawing.Bitmap $Path
	try {
		$bmp = [HopShots]::ToGame($src, 15, 11, $Scale)
		$bmp.Save($Out, [Drawing.Imaging.ImageFormat]::Png)
		$bmp.Dispose()
	} finally { $src.Dispose() }
	$Out
}

function New-ContactSheet([string[]]$Files, [string]$Out, [int]$Columns = 4) {
	$w, $h, $label = 480, 352, 18
	$rows = [math]::Ceiling($Files.Count / $Columns)
	$sheet = New-Object Drawing.Bitmap ($Columns * ($w + 4)), ($rows * ($h + $label + 4))
	$g = [Drawing.Graphics]::FromImage($sheet)
	$g.Clear([Drawing.Color]::FromArgb(30, 30, 30))
	$font = New-Object Drawing.Font('Arial', 10)
	$i = 0
	foreach ($f in $Files) {
		$x = ($i % $Columns) * ($w + 4)
		$y = [math]::Floor($i / $Columns) * ($h + $label + 4)
		$src = New-Object Drawing.Bitmap $f
		$one = [HopShots]::ToGame($src, 15, 11, 1)
		$g.DrawImageUnscaled($one, $x, $y)
		$one.Dispose(); $src.Dispose()
		$g.DrawString([IO.Path]::GetFileNameWithoutExtension($f), $font, [Drawing.Brushes]::White, $x + 2, $y + $h + 1)
		$i++
	}
	$g.Dispose()
	$sheet.Save($Out, [Drawing.Imaging.ImageFormat]::Png)
	$sheet.Dispose()
	$Out
}
