package main

// The throwaway test objects (--test): drawn here in code, never CipSoft's art, on the LAST id of each LunarisOT
// range so they can never meet a real object: outfit 4999 with race 10999 "S1 Test Boss", item 64999 "s1 test plate"
// (an animated armour with Market, forge classification and light), effect 1099 (an expanding ring).

import (
	"image"
	"image/color"
)

var (
	tOutline = color.NRGBA{4, 4, 6, 255}
	tBody    = color.NRGBA{120, 70, 170, 255}
	tLight   = color.NRGBA{190, 150, 230, 255}
	tDark    = color.NRGBA{70, 35, 105, 255}
	tArrow   = color.NRGBA{250, 220, 90, 255}
	tGlow    = color.NRGBA{235, 245, 255, 255}
)

func tset(img *image.NRGBA, x, y int, c color.NRGBA) {
	if x >= 0 && y >= 0 && x < img.Bounds().Dx() && y < img.Bounds().Dy() {
		img.SetNRGBA(x, y, c)
	}
}

// outlineOutside: a 1-pixel outline around the drawn shape, outside it (CipSoft's outer outline)
func outlineOutside(img *image.NRGBA, c color.NRGBA) {
	w, h := img.Bounds().Dx(), img.Bounds().Dy()
	op := func(x, y int) bool { return x >= 0 && y >= 0 && x < w && y < h && img.NRGBAAt(x, y).A != 0 }
	var add [][2]int
	for y := 0; y < h; y++ {
		for x := 0; x < w; x++ {
			if !op(x, y) && (op(x-1, y) || op(x+1, y) || op(x, y-1) || op(x, y+1)) {
				add = append(add, [2]int{x, y})
			}
		}
	}
	for _, p := range add {
		img.SetNRGBA(p[0], p[1], c)
	}
}

// testFigure: a slab leaning 35 degrees up-left like Tibia's upright creatures, an arrow for the facing, phase pips
func testFigure(dir, phase int, walking bool) *image.NRGBA {
	img := image.NewNRGBA(image.Rect(0, 0, 64, 64))
	baseX, baseY := 47, 60
	bob := 0
	if walking && phase%2 == 1 {
		bob = 1
	}
	for hgt := 0; hgt < 34; hgt++ {
		y := baseY - hgt - bob
		cx := baseX - (hgt*7+5)/10
		half := 7
		if hgt > 26 {
			half = 5
		}
		for dx := -half; dx <= half; dx++ {
			c := tBody
			if dx < -half+3 {
				c = tLight
			} else if dx > half-3 {
				c = tDark
			}
			tset(img, cx+dx, y, c)
		}
	}
	ax, ay := baseX-10, baseY-14-bob
	for k := -3; k <= 3; k++ {
		if dir == 0 || dir == 2 {
			tset(img, ax, ay+k, tArrow)
		} else {
			tset(img, ax+k, ay, tArrow)
		}
	}
	tip := [4][2]int{{0, -4}, {4, 0}, {0, 4}, {-4, 0}}[dir]
	tset(img, ax+tip[0], ay+tip[1], tArrow)
	if walking {
		for p := 0; p <= phase; p++ {
			tset(img, 36+p*2, 62, tArrow)
		}
	}
	outlineOutside(img, tOutline)
	return img
}

// testItem: a small plate with a gleam that runs across it (phase 0 rests, as CipSoft's animated pieces do)
func testItem(phase int) *image.NRGBA {
	img := image.NewNRGBA(image.Rect(0, 0, 32, 32))
	for y := 6; y < 27; y++ {
		half := 9
		if y > 20 {
			half = 9 - (y-20)*2
		}
		for x := 16 - half; x <= 16+half; x++ {
			c := tBody
			if x+y < 26 {
				c = tLight
			} else if x+y > 40 {
				c = tDark
			}
			if phase > 0 && (x+y)/2 == 6+phase*2 {
				c = tGlow
			}
			tset(img, x, y, c)
		}
	}
	outlineOutside(img, tOutline)
	return img
}

// testRing: an expanding ring of light, the shape of a spell effect (played once)
func testRing(phase int) *image.NRGBA {
	img := image.NewNRGBA(image.Rect(0, 0, 32, 32))
	r := 3 + float64(phase)*1.4
	for y := 0; y < 32; y++ {
		for x := 0; x < 32; x++ {
			dx, dy := float64(x)-15.5, float64(y)-15.5
			d := dx*dx + dy*dy
			if d >= (r-1.2)*(r-1.2) && d <= (r+1.2)*(r+1.2) {
				c := tGlow
				if dx+dy > 0 {
					c = tLight
				}
				tset(img, x, y, c)
			}
		}
	}
	return img
}

func testSpecs() []*objectSpec {
	outfit := &objectSpec{Kind: "outfit", ID: 4999, Size: 64, slug: "_test-outfit", test: true,
		Race: &raceSpec{ID: 10999, Name: "S1 Test Boss", Boss: true}}
	idle := groupFrames{fixed: 0, px: 4, phases: 1, loop: "infinite"}
	idle.frames = [][]*image.NRGBA{{testFigure(0, 0, false), testFigure(1, 0, false), testFigure(2, 0, false), testFigure(3, 0, false)}}
	walk := groupFrames{fixed: 1, px: 4, phases: 8, loop: "infinite", durations: []int{300, 300, 300, 300, 300, 300, 300, 300}}
	for p := 0; p < 8; p++ {
		walk.frames = append(walk.frames, []*image.NRGBA{testFigure(0, p, true), testFigure(1, p, true), testFigure(2, p, true), testFigure(3, p, true)})
	}
	outfit.groups = []groupFrames{idle, walk}

	lvl, cls, slots, onServer := 300, 4, 2, true
	item := &objectSpec{Kind: "object", ID: 64999, Name: "s1 test plate", Size: 32, slug: "_test-item", test: true,
		CopyFlagsFrom: 34095, // soulmantle: take, armour slot, Market (armours), Cyclopedia, classification, imbuement slots
		Flags:         &flagsSpec{Light: &lightSpec{Level: 3, Color: 215}, MinLevel: &lvl, Classification: &cls, ImbuementSlots: &slots, Vocations: []int{1}},
		// a classified item with a Market row states whether the server trades it (R12, server.go)
		ServerMarket: &onServer}
	ig := groupFrames{fixed: 2, px: 1, phases: 9, loop: "infinite", durations: []int{2000, 100, 100, 100, 100, 100, 100, 100, 100}}
	for p := 0; p < 9; p++ {
		ig.frames = append(ig.frames, []*image.NRGBA{testItem(p)})
	}
	item.groups = []groupFrames{ig}

	effect := &objectSpec{Kind: "effect", ID: 1099, Size: 32, slug: "_test-effect", test: true,
		Flags: &flagsSpec{Light: &lightSpec{Level: 3, Color: 215}}}
	eg := groupFrames{fixed: 2, px: 1, phases: 10, loop: "once", durations: []int{60, 60, 60, 60, 60, 60, 60, 60, 60, 60}}
	for p := 0; p < 10; p++ {
		eg.frames = append(eg.frames, []*image.NRGBA{testRing(p)})
	}
	effect.groups = []groupFrames{eg}
	return []*objectSpec{outfit, item, effect}
}
