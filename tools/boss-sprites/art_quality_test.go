package main

// art quality (S1d, 2026-10-07): each measure on a tiny shape whose answer is counted by hand, the verdict rule (one
// limit passed is a note, two or more a warning), every limit, and `art check` reporting it. The limits themselves come
// from CipSoft's drawn bosses (art_quality.go); these tests pin the arithmetic and the rules, not the art.

import (
	"image"
	"image/color"
	"image/png"
	"math"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

var (
	qBlack = color.NRGBA{0x0b, 0x09, 0x08, 255}
	qRed   = color.NRGBA{0x7a, 0x2e, 0x22, 255}
	qGrey  = color.NRGBA{0x9a, 0x96, 0x8c, 255}
	qWhite = color.NRGBA{0xef, 0xe3, 0xc8, 255}
)

// shape: a picture from rows of characters (. empty, # near-black, r red, g grey, w white)
func shape(rows ...string) *image.NRGBA {
	img := image.NewNRGBA(image.Rect(0, 0, len(rows[0]), len(rows)))
	for y, r := range rows {
		for x, ch := range r {
			switch ch {
			case '#':
				img.SetNRGBA(x, y, qBlack)
			case 'r':
				img.SetNRGBA(x, y, qRed)
			case 'g':
				img.SetNRGBA(x, y, qGrey)
			case 'w':
				img.SetNRGBA(x, y, qWhite)
			}
		}
	}
	return img
}

func near(a, b float64) bool { return math.Abs(a-b) < 0.01 }

func TestQualityMeasuresExact(t *testing.T) {
	// a 4 x 4 square: a 12-step contour with a 90-degree turn at each of its 4 corners; nothing else
	sq := qualityOf(shape("rrrr", "rrrr", "rrrr", "rrrr"))
	if !near(sq.turns, 100*4.0/12) || sq.zigzag != 0 || sq.tips != 0 || sq.notches != 0 || sq.thin != 0 || sq.noise != 0 || sq.doubled != 0 {
		t.Fatalf("4 x 4 square: %s (want turns 33.33 and nothing else)", sq.line())
	}
	// zigzag: the left edge 2,1,2,1,2 (four row steps, three reversing the one before), the right edge straight (four)
	if zz := qualityOf(shape("..rrr", ".rrrr", "..rrr", ".rrrr", "..rrr")); !near(zz.zigzag, 100*3.0/8) {
		t.Fatalf("zigzag %.2f, want 37.50", zz.zigzag)
	}
	// a 1-px spike on a 4 x 3 block: 13 pixels, 10 on the edge; the spike is the one tip and the one thin pixel
	if tip := qualityOf(shape(".r..", "rrrr", "rrrr", "rrrr")); !near(tip.tips, 100*1.0/10) || !near(tip.thin, 100*1.0/13) {
		t.Fatalf("tips %.2f (want 10.00), thin %.2f (want 7.69)", tip.tips, tip.thin)
	}
	// a 1-px dent in the top row of a 5 x 3 block: one empty pixel with 3 drawn 4-neighbours, 12 edge pixels
	if n := qualityOf(shape("rr.rr", "rrrrr", "rrrrr")); !near(n.notches, 100*1.0/12) {
		t.Fatalf("notches %.2f, want 8.33", n.notches)
	}
	// noise: a white pixel amid grey (all 8 neighbours drawn, none white, 77 brighter): 1 of 25 pixels
	if noisy := qualityOf(shape("ggggg", "ggggg", "ggwgg", "ggggg", "ggggg")); !near(noisy.noise, 100*1.0/25) {
		t.Fatalf("noise %.2f, want 4.00", noisy.noise)
	}
	// a pixel 31 brighter than its neighbours is noise, 29 brighter is not (the threshold, 30, reads at 1x)
	lighter := func(by uint8) *image.NRGBA {
		img := shape("ggg", "ggg", "ggg")
		img.SetNRGBA(1, 1, color.NRGBA{qGrey.R + by, qGrey.G + by, qGrey.B + by, 255})
		return img
	}
	if a, b := qualityOf(lighter(31)).noise, qualityOf(lighter(29)).noise; a == 0 || b != 0 {
		t.Fatalf("the noise threshold: 31 brighter %.1f (want > 0), 29 brighter %.1f (want 0)", a, b)
	}
	// doubled: a 2 x 2 block of outline sticking out of a red row (all four on the edge, all four in the block)
	if d := qualityOf(shape("##..", "##..", "rrrr")); !near(d.doubled, 100) {
		t.Fatalf("a 2 x 2 outline block: doubled %.2f, want 100", d.doubled)
	}
	// a 1-px outline around a block has no doubled corner (the corner's 2 x 2 holds a red pixel)
	if d := qualityOf(shape("####", "#rr#", "#rr#", "####")); d.doubled != 0 {
		t.Fatalf("a 1-px outline: doubled %.2f, want 0", d.doubled)
	}
}

// slanted: a figure 19 px wide leaning up-left like Tibia's tall bosses (one column per 2-3 rows), outlined, shaded in
// two bands; ragged: the same with a 1-px jitter on both sides every other row, as a lean applied to finished pixels
// left Antirra's first set
func slanted(ragged bool, x0 int) *image.NRGBA {
	img := image.NewNRGBA(image.Rect(0, 0, 64, 64))
	for y := 4; y <= 61; y++ {
		j := 0
		if ragged {
			j = y % 2
		}
		l := x0 + (y-4)*2/5 + j
		r := l + 18 - 2*j
		for x := l; x <= r; x++ {
			c := qRed
			if x < l+6 {
				c = qGrey
			}
			if x == l || x == r || y == 4 || y == 61 {
				c = qBlack
			}
			img.SetNRGBA(x, y, c)
		}
	}
	return img
}

func TestQualityCleanSlantedFigureHasNoWarning(t *testing.T) {
	q := qualityOf(slanted(false, 30))
	if v, w := qualityVerdict(q); w || v != "" {
		t.Fatalf("a clean slanted figure: %s%s", q.line(), v)
	}
}

func TestQualityRaggedFigureWarns(t *testing.T) {
	q := qualityOf(slanted(true, 30))
	v, w := qualityVerdict(q)
	if !w || !strings.Contains(v, "a ragged silhouette (zigzag") || !strings.Contains(v, "rougher than 95% of CipSoft's drawn bosses") {
		t.Fatalf("a ragged figure did not warn: %s%s", q.line(), v)
	}
}

func TestQualityVerdict(t *testing.T) {
	if v, w := qualityVerdict(quality{}); w || v != "" {
		t.Fatalf("nothing over a limit: %q %v", v, w)
	}
	// one measure over its limit is a note, never a warning (22% of CipSoft's own directions pass one)
	if v, w := qualityVerdict(quality{noise: 20}); w || !strings.Contains(v, "note: stray noise pixels (20.0%) over 10.5") {
		t.Fatalf("one limit: %q %v", v, w)
	}
	// two are a warning, naming both
	v, w := qualityVerdict(quality{noise: 20, doubled: 3})
	if !w || !strings.Contains(v, "on 2 measures") || !strings.Contains(v, "stray noise pixels (20.0%)") || !strings.Contains(v, "doubled outline corners (3.0%)") {
		t.Fatalf("two limits: %q %v", v, w)
	}
}

func TestQualityLimits(t *testing.T) {
	// every limit as measured from CipSoft's drawn bosses (the 95th percentile), passed only above it: each measure just
	// over its limit beside one other measure over warns; exactly at its limit it is not counted
	want := map[string]float64{"zigzag": 11, "turns": 14.5, "tips": 5.5, "notches": 9.5, "thin": 1.5, "noise": 10.5, "doubled": 0.5}
	if len(qualityLimits) != len(want) {
		t.Fatalf("%d limits, want %d", len(qualityLimits), len(want))
	}
	set := func(q *quality, name string, v float64) {
		switch name {
		case "zigzag":
			q.zigzag = v
		case "turns":
			q.turns = v
		case "tips":
			q.tips = v
		case "notches":
			q.notches = v
		case "thin":
			q.thin = v
		case "noise":
			q.noise = v
		case "doubled":
			q.doubled = v
		default:
			t.Fatalf("unknown measure %q", name)
		}
	}
	for _, l := range qualityLimits {
		if want[l.name] != l.limit {
			t.Fatalf("%s: limit %g, want %g", l.name, l.limit, want[l.name])
		}
		other := "doubled"
		if l.name == "doubled" {
			other = "noise"
		}
		var over, at quality
		set(&over, l.name, l.limit+0.5)
		set(&over, other, want[other]+1)
		set(&at, l.name, l.limit)
		set(&at, other, want[other]+1)
		if v, w := qualityVerdict(over); !w {
			t.Fatalf("%s at %g with %s over: no warning (%q)", l.name, l.limit+0.5, other, v)
		}
		if v, w := qualityVerdict(at); w {
			t.Fatalf("%s exactly at its limit %g counted as over (%q)", l.name, l.limit, v)
		}
		if l.value(over) != l.limit+0.5 {
			t.Fatalf("%s: the limit reads another measure", l.name)
		}
	}
}

func TestCheckFramesReportsQuality(t *testing.T) {
	// an outfit whose south standing frame is ragged and the other directions clean
	dir := t.TempDir()
	for _, d := range dirNames {
		f, err := os.Create(filepath.Join(dir, "idle-"+d+"-0.png"))
		if err != nil {
			t.Fatal(err)
		}
		if err := png.Encode(f, slanted(d == "s", 38)); err != nil {
			t.Fatal(err)
		}
		f.Close()
	}
	lines, warn, err := checkFrames(dir)
	if err != nil {
		t.Fatal(err)
	}
	var s, n string
	for _, l := range lines {
		if strings.HasPrefix(l, "quality s idle:") {
			s = l
		}
		if strings.HasPrefix(l, "quality n idle:") {
			n = l
		}
	}
	if warn < 1 || !strings.Contains(s, "rougher than 95% of CipSoft's drawn bosses") || n == "" || strings.Contains(n, "rougher") {
		t.Fatalf("checkFrames: %d warnings\n%s", warn, strings.Join(lines, "\n"))
	}
}
