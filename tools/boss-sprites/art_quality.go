package main

// art quality: how cleanly a sprite is drawn, measured the same way for our frames and for CipSoft's own outfits
// (S1d, 2026-10-07; deploy/BOSS-SPRITES.md section 8). The owner found Antirra Grayhound's outline "more pixelated" than
// the game's own sprites; measured against 51 of CipSoft's outlined, drawn boss looks, her front and back were outside
// their range on the silhouette measures below, and the cause was our clean-up (a lean that shifted finished pixel rows,
// then an outline added around every bump), not the drafts. `art check` warns on these for every outfit direction, and
// `art quality` prints them for our frames and for real outfits (the reference).
//
// The checked measures (per frame; a direction's standing or walking frames are averaged):
//   zigzag   % of row-to-row silhouette steps that reverse direction: a ragged 1-px back-and-forth edge (S1b's measure)
//   turns    sharp turns (90 degrees or more) per 100 steps along the outer contour
//   tips     spike ends (a drawn pixel with one drawn 4-neighbour) per 100 edge pixels
//   notches  1-px dents (an empty pixel with 3 or 4 drawn 4-neighbours) per 100 edge pixels
//   thin     % of drawn pixels 1 px wide (both sides empty along an axis)
//   noise    % of drawn pixels unlike all 8 neighbours and 30 or more apart from their mean brightness (it reads at 1x)
//   doubled  % of outline pixels inside a 2 x 2 block of outline (a thick corner)
// Information only (they follow the design more than the drawing): contrast (mean brightness difference of
// 4-neighbours), specks (% unlike all 4-neighbours), grain (mean distance to the 3 x 3 median inside the figure) and
// flat (% of pixels in same-colour clusters of 4 or more).
//
// The limits are the 95th percentile of the reference set (deploy/BOSS-SPRITES.md section 8; the study's numbers in
// deploy/content-research/S1-boss-research.md section 10):
// the standing frames of every direction of CipSoft's boss looks that are outlined (85% or more of the outer edge
// near-black), drawn (200 colours a frame or fewer) and 40 px or taller (51 looks, 204 directions); their walking
// frames give nearly the same numbers. One measure over its limit is a note: 22% of those directions pass one, the
// spiky and tattered designs most. A direction over two or more limits is a warning ("rougher than 95% of CipSoft's
// drawn bosses on N measures"): 10% of the reference directions get one (Shadowpelt, the Ancient Spawn of Morgathla,
// the Dread Maiden, the lich's crown facing east); Antirra's S1b set (84e1bd89) got five: her front and back standing,
// her front, back and east walking (S1d, 2026-10-07).

import (
	"fmt"
	"image"
	"image/color"
	"math"
	"path/filepath"
	"sort"
	"strings"
)

type quality struct {
	zigzag, turns, tips, notches, thin, noise, doubled float64
	contrast, specks, grain, flat                      float64
	px, colours                                        int
}

// qualityLimit: a checked measure, its limit and what a warning says
type qualityLimit struct {
	name  string
	limit float64
	value func(q quality) float64
	what  string
}

var qualityLimits = []qualityLimit{
	{"zigzag", 11, func(q quality) float64 { return q.zigzag }, "a ragged silhouette (zigzag %.1f%%)"},
	{"turns", 14.5, func(q quality) float64 { return q.turns }, "a jagged outline (%.1f sharp turns per 100 steps)"},
	{"tips", 5.5, func(q quality) float64 { return q.tips }, "1-px spike tips (%.1f per 100 edge pixels)"},
	{"notches", 9.5, func(q quality) float64 { return q.notches }, "1-px notches (%.1f per 100 edge pixels)"},
	{"thin", 1.5, func(q quality) float64 { return q.thin }, "1-px thin parts (%.1f%%)"},
	{"noise", 10.5, func(q quality) float64 { return q.noise }, "stray noise pixels (%.1f%%)"},
	{"doubled", 0.5, func(q quality) float64 { return q.doubled }, "doubled outline corners (%.1f%%)"},
}

// qGrid: a frame copied to a 0-based grid (sprites cut from a sheet keep the sheet's coordinates); drawn = alpha 128+
type qGrid struct {
	w, h int
	c    []color.NRGBA
	o    []bool
}

func newQGrid(img *image.NRGBA) *qGrid {
	b := img.Bounds()
	g := &qGrid{w: b.Dx(), h: b.Dy(), c: make([]color.NRGBA, b.Dx()*b.Dy()), o: make([]bool, b.Dx()*b.Dy())}
	for y := 0; y < g.h; y++ {
		for x := 0; x < g.w; x++ {
			c := img.NRGBAAt(b.Min.X+x, b.Min.Y+y)
			if c.A >= 128 {
				c.A = 255
				g.c[y*g.w+x], g.o[y*g.w+x] = c, true
			}
		}
	}
	return g
}

func (g *qGrid) op(x, y int) bool { return x >= 0 && y >= 0 && x < g.w && y < g.h && g.o[y*g.w+x] }

func (g *qGrid) at(x, y int) color.NRGBA {
	if !g.op(x, y) {
		return color.NRGBA{}
	}
	return g.c[y*g.w+x]
}

func (g *qGrid) edge(x, y int) bool {
	return g.op(x, y) && (!g.op(x-1, y) || !g.op(x+1, y) || !g.op(x, y-1) || !g.op(x, y+1))
}

func nearBlack(c color.NRGBA) bool { return max(c.R, c.G, c.B) <= 40 }

// outline pixel: on the outer edge and near-black
func (g *qGrid) outline(x, y int) bool { return g.edge(x, y) && nearBlack(g.at(x, y)) }

var dir4 = [4][2]int{{1, 0}, {-1, 0}, {0, 1}, {0, -1}}

var dir8 = [8][2]int{{1, 0}, {1, -1}, {0, -1}, {-1, -1}, {-1, 0}, {-1, 1}, {0, 1}, {1, 1}} // E NE N NW W SW S SE

// contours: the outer boundary of every 8-connected part of 12 pixels or more, as chain codes (Moore-neighbour
// tracing from the part's first pixel in scan order, stopped when it returns to the start the way it first left)
func (g *qGrid) contours() [][]int {
	comp := make([]int, g.w*g.h)
	for i := range comp {
		comp[i] = -1
	}
	var sizes []int
	for y := 0; y < g.h; y++ {
		for x := 0; x < g.w; x++ {
			if !g.op(x, y) || comp[y*g.w+x] >= 0 {
				continue
			}
			id, n := len(sizes), 0
			stack := [][2]int{{x, y}}
			comp[y*g.w+x] = id
			for len(stack) > 0 {
				p := stack[len(stack)-1]
				stack = stack[:len(stack)-1]
				n++
				for _, d := range dir8 {
					nx, ny := p[0]+d[0], p[1]+d[1]
					if g.op(nx, ny) && comp[ny*g.w+nx] < 0 {
						comp[ny*g.w+nx] = id
						stack = append(stack, [2]int{nx, ny})
					}
				}
			}
			sizes = append(sizes, n)
		}
	}
	var out [][]int
	done := make([]bool, len(sizes))
	for y := 0; y < g.h; y++ {
		for x := 0; x < g.w; x++ {
			if !g.op(x, y) {
				continue
			}
			id := comp[y*g.w+x]
			if done[id] {
				continue
			}
			done[id] = true
			if sizes[id] >= 12 {
				out = append(out, g.trace(x, y))
			}
		}
	}
	return out
}

func (g *qGrid) trace(sx, sy int) []int {
	var codes []int
	cx, cy := sx, sy
	back := 4 // the part's first pixel in scan order has an empty west neighbour
	firstOut := -1
	for steps := 0; steps < 4*g.w*g.h; steps++ {
		found := -1
		for i := 1; i <= 8; i++ { // clockwise on screen from the backtrack direction
			d := (back - i + 16) % 8
			if g.op(cx+dir8[d][0], cy+dir8[d][1]) {
				found = d
				break
			}
		}
		if found < 0 {
			return codes
		}
		if cx == sx && cy == sy {
			if firstOut == found {
				break
			}
			if firstOut < 0 {
				firstOut = found
			}
		}
		codes = append(codes, found)
		cx, cy = cx+dir8[found][0], cy+dir8[found][1]
		back = (found + 4) % 8
	}
	return codes
}

// sharpTurns: the turns of 90 degrees or more along a closed chain, and its length
func sharpTurns(codes []int) (turns, steps int) {
	n := len(codes)
	for i := 0; i < n; i++ {
		t := (codes[(i+1)%n] - codes[i] + 8) % 8
		if t > 4 {
			t -= 8
		}
		if t >= 2 || t <= -2 {
			turns++
		}
	}
	return turns, n
}

func pct(a, b int) float64 {
	if b == 0 {
		return 0
	}
	return 100 * float64(a) / float64(b)
}

func qualityOf(img *image.NRGBA) quality {
	g := newQGrid(img)
	var q quality
	cols := map[color.NRGBA]bool{}
	var edges, outline, tips, thin, noise, specks, specksBase int
	var cd float64
	var cdN int
	for y := 0; y < g.h; y++ {
		for x := 0; x < g.w; x++ {
			if !g.op(x, y) {
				continue
			}
			c := g.at(x, y)
			q.px++
			cols[c] = true
			nb4, same4 := 0, false
			for _, d := range dir4 {
				if g.op(x+d[0], y+d[1]) {
					nb4++
					same4 = same4 || g.at(x+d[0], y+d[1]) == c
				}
			}
			if nb4 >= 2 {
				specksBase++
				if !same4 {
					specks++
				}
			}
			if nb4 == 1 {
				tips++
			}
			if (!g.op(x-1, y) && !g.op(x+1, y)) || (!g.op(x, y-1) && !g.op(x, y+1)) {
				thin++
			}
			if g.edge(x, y) {
				edges++
				if nearBlack(c) {
					outline++
				}
			}
			for _, d := range [2][2]int{{1, 0}, {0, 1}} {
				if g.op(x+d[0], y+d[1]) {
					cd += math.Abs(lum(c) - lum(g.at(x+d[0], y+d[1])))
					cdN++
				}
			}
			// noise: all 8 neighbours drawn, none of this colour, and 30 or more apart from their mean brightness
			all8, same8, sum := true, false, 0.0
			for _, d := range dir8 {
				if !g.op(x+d[0], y+d[1]) {
					all8 = false
					break
				}
				n := g.at(x+d[0], y+d[1])
				same8 = same8 || n == c
				sum += lum(n)
			}
			if all8 && !same8 && math.Abs(lum(c)-sum/8) >= 30 {
				noise++
			}
		}
	}
	if q.px == 0 {
		return q
	}
	q.colours = len(cols)
	q.tips = pct(tips, edges)
	q.thin = pct(thin, q.px)
	q.noise = pct(noise, q.px)
	q.specks = pct(specks, specksBase)
	if cdN > 0 {
		q.contrast = cd / float64(cdN)
	}
	// notches
	notches := 0
	for y := -1; y <= g.h; y++ {
		for x := -1; x <= g.w; x++ {
			if g.op(x, y) {
				continue
			}
			n := 0
			for _, d := range dir4 {
				if g.op(x+d[0], y+d[1]) {
					n++
				}
			}
			if n >= 3 {
				notches++
			}
		}
	}
	q.notches = pct(notches, edges)
	// doubled outline corners
	doubled := 0
	for y := 0; y < g.h; y++ {
		for x := 0; x < g.w; x++ {
			if !g.outline(x, y) {
				continue
			}
			for _, o := range [4][2]int{{0, 0}, {-1, 0}, {0, -1}, {-1, -1}} {
				ax, ay := x+o[0], y+o[1]
				if g.outline(ax, ay) && g.outline(ax+1, ay) && g.outline(ax, ay+1) && g.outline(ax+1, ay+1) {
					doubled++
					break
				}
			}
		}
	}
	q.doubled = pct(doubled, outline)
	// zigzag (S1b's measure): each row's leftmost and rightmost drawn pixel, the steps between rows that reverse
	var left, right []int
	for y := 0; y < g.h; y++ {
		l, r := -1, -1
		for x := 0; x < g.w; x++ {
			if g.op(x, y) {
				if l < 0 {
					l = x
				}
				r = x
			}
		}
		if l >= 0 {
			left, right = append(left, l), append(right, r)
		}
	}
	jogs, rowSteps := 0, 0
	for _, side := range [][]int{left, right} {
		prev, have := 0, false
		for i := 1; i < len(side); i++ {
			s := side[i] - side[i-1]
			rowSteps++
			if have && s != 0 && prev != 0 && (s > 0) != (prev > 0) {
				jogs++
			}
			prev, have = s, true
		}
	}
	q.zigzag = pct(jogs, rowSteps)
	// turns along the contour
	turns, steps := 0, 0
	for _, ch := range g.contours() {
		t, s := sharpTurns(ch)
		turns, steps = turns+t, steps+s
	}
	q.turns = pct(turns, steps)
	// grain and flat areas (information)
	var grain float64
	gn := 0
	for y := 0; y < g.h; y++ {
		for x := 0; x < g.w; x++ {
			if !g.op(x, y) || g.outline(x, y) {
				continue
			}
			ls := make([]float64, 0, 9)
			for dy := -1; dy <= 1; dy++ {
				for dx := -1; dx <= 1; dx++ {
					if g.op(x+dx, y+dy) {
						ls = append(ls, lum(g.at(x+dx, y+dy)))
					}
				}
			}
			if len(ls) < 9 {
				continue
			}
			sort.Float64s(ls)
			grain += math.Abs(lum(g.at(x, y)) - ls[4])
			gn++
		}
	}
	if gn > 0 {
		q.grain = grain / float64(gn)
	}
	seen := make([]bool, g.w*g.h)
	flat := 0
	for y := 0; y < g.h; y++ {
		for x := 0; x < g.w; x++ {
			if !g.op(x, y) || seen[y*g.w+x] {
				continue
			}
			c, size := g.at(x, y), 0
			stack := [][2]int{{x, y}}
			seen[y*g.w+x] = true
			for len(stack) > 0 {
				p := stack[len(stack)-1]
				stack = stack[:len(stack)-1]
				size++
				for _, d := range dir4 {
					nx, ny := p[0]+d[0], p[1]+d[1]
					if g.op(nx, ny) && !seen[ny*g.w+nx] && g.at(nx, ny) == c {
						seen[ny*g.w+nx] = true
						stack = append(stack, [2]int{nx, ny})
					}
				}
			}
			if size >= 4 {
				flat += size
			}
		}
	}
	q.flat = pct(flat, q.px)
	return q
}

// meanQuality: the measures averaged over frames
func meanQuality(qs []quality) quality {
	var m quality
	if len(qs) == 0 {
		return m
	}
	for _, q := range qs {
		m.zigzag += q.zigzag
		m.turns += q.turns
		m.tips += q.tips
		m.notches += q.notches
		m.thin += q.thin
		m.noise += q.noise
		m.doubled += q.doubled
		m.contrast += q.contrast
		m.specks += q.specks
		m.grain += q.grain
		m.flat += q.flat
		m.px += q.px
		m.colours += q.colours
	}
	n := float64(len(qs))
	m.zigzag, m.turns, m.tips, m.notches, m.thin, m.noise, m.doubled = m.zigzag/n, m.turns/n, m.tips/n, m.notches/n, m.thin/n, m.noise/n, m.doubled/n
	m.contrast, m.specks, m.grain, m.flat = m.contrast/n, m.specks/n, m.grain/n, m.flat/n
	m.px, m.colours = m.px/len(qs), m.colours/len(qs)
	return m
}

func (q quality) line() string {
	return fmt.Sprintf("zigzag %4.1f  turns %4.1f  tips %3.1f  notches %4.1f  thin %3.1f  noise %4.1f  doubled %3.1f | contrast %4.1f  specks %4.1f  grain %4.1f  flat %4.1f",
		q.zigzag, q.turns, q.tips, q.notches, q.thin, q.noise, q.doubled, q.contrast, q.specks, q.grain, q.flat)
}

// qualityVerdict: the limits a direction's mean passes, as a note (one) or a warning (two or more), and whether it warns
func qualityVerdict(q quality) (string, bool) {
	var over []string
	for _, l := range qualityLimits {
		if v := l.value(q); v > l.limit {
			over = append(over, fmt.Sprintf(l.what+" over %g", v, l.limit))
		}
	}
	switch {
	case len(over) >= 2:
		return fmt.Sprintf("  ! rougher than 95%% of CipSoft's drawn bosses on %d measures: %s", len(over), strings.Join(over, "; ")), true
	case len(over) == 1:
		return "  (note: " + over[0] + ", the most for 95% of CipSoft's drawn bosses; one alone is common)", false
	}
	return "", false
}

// qualityChecks: for an outfit's frames (idle-/walk-<n|e|s|w>-<phase>.png), each direction's standing and walking
// frames measured and averaged; a warning where a direction passes two or more limits
func qualityChecks(imgs map[string]*image.NRGBA) ([]string, int) {
	type key struct{ group, dir string }
	by := map[key][]quality{}
	for name, img := range imgs {
		m := outfitFrameName.FindStringSubmatch(name)
		if m == nil {
			continue
		}
		k := key{m[1], m[2]}
		by[k] = append(by[k], qualityOf(img))
	}
	var lines []string
	warn := 0
	for _, dn := range dirNames {
		for _, gr := range []string{"idle", "walk"} {
			qs := by[key{gr, dn}]
			if len(qs) == 0 {
				continue
			}
			q := meanQuality(qs)
			v, w := qualityVerdict(q)
			if w {
				warn++
			}
			lines = append(lines, fmt.Sprintf("quality %s %s: %s%s", dn, gr, q.line(), v))
		}
	}
	return lines, warn
}

// qualityFrame: one measured frame of `art quality`, with where it came from
type qualityFrame struct {
	src, group, dir string
	phase           int
	q               quality
}

const qualityCSVHeader = "source,group,dir,phase,px,colours,zigzag,turns,tips,notches,thin,noise,doubled,contrast,specks,grain,flat"

func (f qualityFrame) csv() string {
	q := f.q
	return fmt.Sprintf("%s,%s,%s,%d,%d,%d,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%.2f,%.1f",
		f.src, f.group, f.dir, f.phase, q.px, q.colours, q.zigzag, q.turns, q.tips, q.notches, q.thin, q.noise,
		q.doubled, q.contrast, q.specks, q.grain, q.flat)
}

// qualityOfOutfit: every standing and walking frame of a real outfit (layer 0, no addons, every direction)
func qualityOfOutfit(a *assetSet, id int) ([]qualityFrame, error) {
	rec := a.records[fmt.Sprintf("outfit %d", id)]
	if rec == nil {
		return nil, fmt.Errorf("no outfit %d in this asset set", id)
	}
	var out []qualityFrame
	for gi, g := range parseGroups(rec) {
		if gi > 1 {
			break
		}
		group := []string{"idle", "walk"}[gi]
		for d := 0; d < min(4, g.px); d++ {
			for p := 0; p < g.phases(); p++ {
				f, err := a.frame(g, d, p)
				if err != nil {
					return nil, err
				}
				out = append(out, qualityFrame{fmt.Sprintf("outfit %d", id), group, dirNames[d], p, qualityOf(f)})
			}
		}
	}
	return out, nil
}

// qualityOfFolder: our frames (idle-/walk-<n|e|s|w>-<phase>.png); any other PNG is measured as its own source
func qualityOfFolder(dir string) ([]qualityFrame, error) {
	names, err := filepath.Glob(filepath.Join(dir, "*.png"))
	if err != nil {
		return nil, err
	}
	sort.Strings(names)
	var out []qualityFrame
	for _, n := range names {
		img, err := readAnyPNG(n)
		if err != nil {
			return nil, fmt.Errorf("%s: %w", filepath.Base(n), err)
		}
		f := qualityFrame{src: filepath.Base(dir), group: "png", dir: "-", q: qualityOf(img)}
		if m := outfitFrameName.FindStringSubmatch(filepath.Base(n)); m != nil {
			f.group, f.dir = m[1], m[2]
			fmt.Sscanf(m[3], "%d", &f.phase)
		} else {
			f.src += "/" + strings.TrimSuffix(filepath.Base(n), ".png")
		}
		out = append(out, f)
	}
	return out, nil
}

// qualityReport: per source, group and direction, the mean measures and the warnings (`art quality`)
func qualityReport(frames []qualityFrame) ([]string, int) {
	type key struct{ src, group, dir string }
	var order []key
	by := map[key][]quality{}
	for _, f := range frames {
		k := key{f.src, f.group, f.dir}
		if _, ok := by[k]; !ok {
			order = append(order, k)
		}
		by[k] = append(by[k], f.q)
	}
	var lines []string
	warn := 0
	for _, k := range order {
		q := meanQuality(by[k])
		v, w := qualityVerdict(q)
		if w {
			warn++
		}
		lines = append(lines, fmt.Sprintf("%s %s %s (%d): %s%s", k.src, k.group, k.dir, len(by[k]), q.line(), v))
	}
	return lines, warn
}
