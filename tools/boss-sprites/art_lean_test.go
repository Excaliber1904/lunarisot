package main

// art lean (S1d, 2026-10-07): the lean shears at 8x through an edge-aware scaler instead of shifting finished pixel rows.
// Shifting rows doubled Antirra Grayhound's ragged edge (lesson L42); on drawn round shapes the clean lean must stay far
// smoother, never rougher, and keep the canvas rule.

import (
	"image"
	"image/color"
	"math"
	"strings"
	"testing"
)

// leanRows: the lean before S1d (each finished row shifted by round(k * height)), kept here as the baseline
func leanRows(src *image.NRGBA, k float64, baseRow int) *image.NRGBA {
	b := src.Bounds()
	if baseRow < 0 {
		for y := b.Dy() - 1; y >= 0 && baseRow < 0; y-- {
			for x := 0; x < b.Dx(); x++ {
				if src.NRGBAAt(x, y).A != 0 {
					baseRow = y
					break
				}
			}
		}
	}
	out := image.NewNRGBA(b)
	for y := 0; y < b.Dy(); y++ {
		s := int(math.Round(k * float64(baseRow-y)))
		for x := 0; x < b.Dx(); x++ {
			if c := src.NRGBAAt(x, y); c.A != 0 && x-s >= 0 {
				out.SetNRGBA(x-s, y, c)
			}
		}
	}
	return out
}

// disc: a drawn round shape of radius r (a 1-px near-black ring, a lit and a dark band)
func disc(r int) *image.NRGBA {
	img := image.NewNRGBA(image.Rect(0, 0, 64, 64))
	cx, cy := 44, 40
	for y := 0; y < 64; y++ {
		for x := 0; x < 64; x++ {
			d2 := (x-cx)*(x-cx) + (y-cy)*(y-cy)
			if d2 > r*r {
				continue
			}
			c := qRed
			if x < cx-2 {
				c = color.NRGBA{0xa8, 0x4a, 0x36, 255}
			}
			if d2 > (r-1)*(r-1) {
				c = qBlack
			}
			img.SetNRGBA(x, y, c)
		}
	}
	return img
}

func TestLeanCleanerThanShiftingRows(t *testing.T) {
	// 16 shapes and leans (radius 8-14, k 0.35-0.5, as tall bosses lean): shifting rows scored 338.8 in all, the clean
	// lean 28.8 and never worse; a plain 8x upscale instead of EPX gave 233.6, the centre offset alone 115.7
	var rows, clean float64
	for _, r := range []int{8, 10, 12, 14} {
		for _, k := range []float64{0.35, 0.4, 0.45, 0.5} {
			src := disc(r)
			c, err := lean(src, k, -1)
			if err != nil {
				t.Fatal(err)
			}
			qr, qc := qualityOf(leanRows(src, k, -1)), qualityOf(c)
			a, b := qr.zigzag+qr.tips+qr.notches, qc.zigzag+qc.tips+qc.notches
			if b > a {
				t.Fatalf("radius %d, k %.2f: the clean lean is rougher (%.1f) than shifting rows (%.1f)", r, k, b, a)
			}
			rows, clean = rows+a, clean+b
			if n := opaqueCount(c); n < opaqueCount(src)*9/10 || n > opaqueCount(src)*11/10 {
				t.Fatalf("radius %d, k %.2f: %d pixels after the lean, %d before", r, k, n, opaqueCount(src))
			}
		}
	}
	if clean > rows/4 {
		t.Fatalf("the clean lean scored %.1f, shifting rows %.1f: want a quarter or less", clean, rows)
	}
}

func opaqueCount(img *image.NRGBA) int {
	n := 0
	for i := 3; i < len(img.Pix); i += 4 {
		if img.Pix[i] >= 128 {
			n++
		}
	}
	return n
}

func TestLeanOffsetAndCanvas(t *testing.T) {
	if _, used, err := leanOffset(disc(10), 0.4, -1, 6); err != nil || used != 6 {
		t.Fatalf("an asked offset: used %d, err %v", used, err)
	}
	// a drawing at the left edge leaves the canvas when leaned up-left
	img := image.NewNRGBA(image.Rect(0, 0, 64, 64))
	for y := 10; y <= 60; y++ {
		img.SetNRGBA(2, y, qRed)
	}
	if _, err := lean(img, 0.5, -1); err == nil || !strings.Contains(err.Error(), "leaves the canvas") {
		t.Fatalf("a drawing leaving the canvas: %v", err)
	}
}
