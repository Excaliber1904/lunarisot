package main

// art check's outfit checks (S1b, 2026-10-07, lesson L37): where the base stands, one size in every direction, an even
// walk. A clean synthetic outfit passes; each fault alone is warned about; the real check reads them from a folder.

import (
	"fmt"
	"image"
	"image/color"
	"image/png"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// synthFrame: a 64 x 64 frame with an upright block from x0 to x1 (rows 12-61); its two colours alternate in 8-row
// bands, shifted by the phase, so every walking step changes every pixel the same way
func synthFrame(x0, x1, phase int) *image.NRGBA {
	img := image.NewNRGBA(image.Rect(0, 0, 64, 64))
	cols := []color.NRGBA{{0x7a, 0x2e, 0x22, 255}, {0xc9, 0xc6, 0xbd, 255}}
	for y := 12; y <= 61; y++ {
		for x := x0; x <= x1; x++ {
			img.SetNRGBA(x, y, cols[(y/8+phase)%2])
		}
	}
	return img
}

// synthOutfit: idle-<d>-0 and walk-<d>-0..7 for every direction; change(d, phase) may alter a direction's block
func synthOutfit(change func(d string, phase int) (x0, x1, shown int)) map[string]*image.NRGBA {
	out := map[string]*image.NRGBA{}
	for _, d := range dirNames {
		x0, x1, _ := change(d, -1)
		out[fmt.Sprintf("idle-%s-0.png", d)] = synthFrame(x0, x1, 0)
		for p := 0; p < 8; p++ {
			x0, x1, shown := change(d, p)
			out[fmt.Sprintf("walk-%s-%d.png", d, p)] = synthFrame(x0, x1, shown)
		}
	}
	return out
}

func clean(d string, phase int) (int, int, int) { return 38, 61, phase }

func TestOutfitChecksPassACleanOutfit(t *testing.T) {
	lines, warn := outfitChecks(synthOutfit(clean))
	if warn != 0 {
		t.Fatalf("a clean outfit gave %d warnings:\n%s", warn, strings.Join(lines, "\n"))
	}
	if len(lines) != 4 || !strings.Contains(lines[2], "outfit s: base x 38-61") || !strings.Contains(lines[2], "walk steps 100-100%") {
		t.Fatalf("unexpected lines:\n%s", strings.Join(lines, "\n"))
	}
}

func TestOutfitChecksWarnABaseInTheNextSquare(t *testing.T) {
	lines, warn := outfitChecks(synthOutfit(func(d string, p int) (int, int, int) {
		if d == "s" {
			return 23, 46, p // as Antirra's first set: the base from x 23
		}
		return clean(d, p)
	}))
	if warn != 1 || !strings.Contains(strings.Join(lines, "\n"), "outfit s: base x 23-46") || !strings.Contains(strings.Join(lines, "\n"), "reaches into the next square (from x 23") {
		t.Fatalf("want one warning for south's base, got %d:\n%s", warn, strings.Join(lines, "\n"))
	}
}

func TestOutfitChecksWarnADirectionThatShrinks(t *testing.T) {
	lines, warn := outfitChecks(synthOutfit(func(d string, p int) (int, int, int) {
		if d == "e" {
			return 44, 61, p // 18 px wide against 24: 75% of the mass
		}
		return clean(d, p)
	}))
	if warn != 1 || !strings.Contains(strings.Join(lines, "\n"), "outfit: e has") {
		t.Fatalf("want one warning for east's size, got %d:\n%s", warn, strings.Join(lines, "\n"))
	}
	// 20 px against 24 (83%) is within the standard
	if _, w := outfitChecks(synthOutfit(func(d string, p int) (int, int, int) {
		if d == "e" {
			return 42, 61, p
		}
		return clean(d, p)
	})); w != 0 {
		t.Fatalf("83%% of the mass warned (%d)", w)
	}
}

func TestOutfitChecksWarnAWalkThatPauses(t *testing.T) {
	lines, warn := outfitChecks(synthOutfit(func(d string, p int) (int, int, int) {
		if d == "w" && p == 3 {
			return 38, 61, 2 // frame 3 repeats frame 2: a step of 0%
		}
		return clean(d, p)
	}))
	if warn != 1 || !strings.Contains(strings.Join(lines, "\n"), "outfit w: base x 38-61, ") || !strings.Contains(strings.Join(lines, "\n"), "the walk pauses or lurches (steps 0-100%") {
		t.Fatalf("want one warning for west's walk, got %d:\n%s", warn, strings.Join(lines, "\n"))
	}
}

func TestCheckFramesReportsTheOutfitChecks(t *testing.T) {
	dir := t.TempDir()
	for name, img := range synthOutfit(func(d string, p int) (int, int, int) {
		if d == "s" {
			return 23, 46, p
		}
		return clean(d, p)
	}) {
		f, err := os.Create(filepath.Join(dir, name))
		if err != nil {
			t.Fatal(err)
		}
		if err := png.Encode(f, img); err != nil {
			t.Fatal(err)
		}
		f.Close()
	}
	lines, _, err := checkFrames(dir)
	if err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(strings.Join(lines, "\n"), "reaches into the next square (from x 23") {
		t.Fatalf("checkFrames left out the outfit checks:\n%s", strings.Join(lines, "\n"))
	}
}
