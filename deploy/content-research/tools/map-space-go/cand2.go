package main

import (
	"fmt"
	"math"
	"sort"
	"strings"
)

type boxLabel struct {
	label          string
	x0, y0, x1, y1 int
}

func dpSquares(blocked []bool) []int {
	sq := make([]int, CW*CH)
	for cy := 0; cy < CH; cy++ {
		for cx := 0; cx < CW; cx++ {
			i := cy*CW + cx
			if blocked[i] {
				continue
			}
			v := 1
			if cx > 0 && cy > 0 {
				v = 1 + min(sq[i-1], sq[i-CW], sq[i-CW-1])
			}
			sq[i] = v
		}
	}
	return sq
}

// bestSquares: squares of `side` cells, free with a clearance ring of `clear` cells, ranked by score (low first),
// picked greedily without overlapping each other's clearance ring.
func bestSquares(blocked []bool, side, clear int, accept func(c cand) bool, score func(c cand) float64, n int) []cand {
	sq := dpSquares(blocked)
	E := side + 2*clear
	type sc struct {
		c cand
		s float64
	}
	var all []sc
	for i, v := range sq {
		if v < E {
			continue
		}
		cx, cy := i%CW, i/CW
		c := cand{cx - E + 1 + clear, cy - E + 1 + clear, cx - clear, cy - clear, side}
		if accept != nil && !accept(c) {
			continue
		}
		all = append(all, sc{c, score(c)})
	}
	sort.Slice(all, func(i, j int) bool { return all[i].s < all[j].s })
	var out []cand
	for _, a := range all {
		ok := true
		for _, o := range out {
			if a.c.cx0 <= o.cx1+clear && a.c.cx1 >= o.cx0-clear && a.c.cy0 <= o.cy1+clear && a.c.cy1 >= o.cy0-clear {
				ok = false
				break
			}
		}
		if ok {
			out = append(out, a.c)
			if len(out) >= n {
				break
			}
		}
	}
	return out
}

func (w *W) cipStats(x0, y0, x1, y1 int) (float64, float64, float64) {
	var cw, cl, cn, t int
	for y := y0; y <= y1; y++ {
		for x := x0; x <= x1; x++ {
			t++
			switch p := w.cip[7][idx(x, y)]; {
			case p == cipNone:
				cn++
			case p == water:
				cw++
			default:
				cl++
			}
		}
	}
	return pct(cw, t), pct(cl, t), pct(cn, t)
}

func (w *W) surfaceStats(x0, y0, x1, y1 int) (land, sea, void float64) {
	var l, s, v, t int
	for y := y0; y <= y1; y++ {
		for x := x0; x <= x1; x++ {
			j := idx(x, y)
			t++
			switch {
			case w.mask[j]&(1<<7) != 0 && w.sea7[j]:
				s++
			case w.mask[j]&0xFF != 0:
				l++
			default:
				v++
			}
		}
	}
	return pct(l, t), pct(s, t), pct(v, t)
}

func (w *W) underStats(x0, y0, x1, y1 int) string {
	var n [16]int
	t := 0
	for y := y0; y <= y1; y++ {
		for x := x0; x <= x1; x++ {
			t++
			mk := w.mask[idx(x, y)]
			for z := 8; z < 16; z++ {
				if mk&(1<<z) != 0 {
					n[z]++
				}
			}
		}
	}
	var s []string
	for z := 8; z < 16; z++ {
		if n[z] > 0 {
			s = append(s, fmt.Sprintf("z%d %.0f%%", z, pct(n[z], t)))
		}
	}
	if len(s) == 0 {
		return "none"
	}
	return strings.Join(s, " ")
}

func moreCandidates(w *W, usedI, usedU []bool, P func(string, ...any), labels []named, cipB [6]int, resCells, resSurf []bool) (out []boxLabel) {
	outside := func(x0, y0, x1, y1 int) string {
		if x1 < cipB[0] || x0 > cipB[3] || y1 < cipB[1] || y0 > cipB[4] {
			return "fully outside CipSoft minimap data"
		}
		if x0 >= cipB[0] && x1 <= cipB[3] && y0 >= cipB[1] && y1 <= cipB[4] {
			return "inside CipSoft minimap data"
		}
		return "partly inside CipSoft minimap data"
	}
	// world rectangle = floor-7 bbox (sea-filled area)
	wx0, wy0, wx1, wy1 := 31884, 30976, 34014, 33026
	travel := append(append([]named{}, w.harb...), w.towns...)

	// ---------------- E: island sites outside/at the edge, all floors free, 200x200 + 32-tile clear ring, closest to a travel NPC/temple
	P("\n## E: best island sites (200x200 tiles, nothing on ANY floor, >= 32 tiles from any existing tile; ranked by distance to the nearest travel NPC or temple)\n")
	es := bestSquares(usedI, 25, 4, nil, func(c cand) float64 {
		x0, y0, x1, y1 := c.tiles()
		_, d := nearestRect(travel, x0, y0, x1, y1)
		return d
	}, 12)
	for i, c := range es {
		x0, y0, x1, y1 := c.tiles()
		h, dh := nearestRect(w.harb, x0, y0, x1, y1)
		t, dt := nearestRect(w.towns, x0, y0, x1, y1)
		l, dl := nearest(labels, (x0+x1)/2, (y0+y1)/2)
		cw, cl, cn := w.cipStats(x0, y0, x1, y1)
		land, sea, vd := w.surfaceStats(x0, y0, x1, y1)
		r := grow(c, usedI)
		rx0, ry0, rx1, ry1 := r.tiles()
		P("E%d: %d,%d - %d,%d (centre %d,%d); surface now: sea %.0f%% void %.0f%% land %.0f%%; max free rect %d,%d - %d,%d (%dx%d); nearest travel NPC %s %.0f; nearest temple %s %.0f; nearest CipSoft label %s %.0f; CipSoft z7 minimap: water %.0f%% land %.0f%% no data %.0f%% (%s)\n",
			i+1, x0, y0, x1, y1, (x0+x1)/2, (y0+y1)/2, sea, vd, land, rx0, ry0, rx1, ry1, rx1-rx0+1, ry1-ry0+1, h.name, dh, t.name, dt, l.name, dl, cw, cl, cn, outside(x0, y0, x1, y1))
		out = append(out, boxLabel{fmt.Sprintf("E%d", i+1), x0, y0, x1, y1})
	}

	// ---------------- S: sea pockets inside the world (all floors free, mostly sea)
	P("\n## S: open-sea pockets INSIDE the world rectangle (%d,%d - %d,%d): nothing on any floor except plain sea water; largest first (min 64x64)\n", wx0, wy0, wx1, wy1)
	inWorld := func(c cand) bool {
		x0, y0, x1, y1 := c.tiles()
		if x0 < wx0 || y0 < wy0 || x1 > wx1 || y1 > wy1 {
			return false
		}
		_, sea, _ := w.surfaceStats(x0, y0, x1, y1)
		return sea >= 90
	}
	ss := greedySquares(usedI, 8, 2, 15, inWorld)
	for i, c := range ss {
		x0, y0, x1, y1 := c.tiles()
		r := grow(c, usedI)
		rx0, ry0, rx1, ry1 := r.tiles()
		h, dh := nearestRect(w.harb, x0, y0, x1, y1)
		t, dt := nearestRect(w.towns, x0, y0, x1, y1)
		l, dl := nearest(labels, (x0+x1)/2, (y0+y1)/2)
		cw, cl, cn := w.cipStats(x0, y0, x1, y1)
		P("S%d: square %d,%d - %d,%d (%d tiles), max free rect %d,%d - %d,%d (%dx%d); nearest travel NPC %s %.0f; temple %s %.0f; label %s %.0f; CipSoft z7: water %.0f%% land %.0f%% no data %.0f%%\n",
			i+1, x0, y0, x1, y1, x1-x0+1, rx0, ry0, rx1, ry1, rx1-rx0+1, ry1-ry0+1, h.name, dh, t.name, dt, l.name, dl, cw, cl, cn)
		out = append(out, boxLabel{fmt.Sprintf("S%d", i+1), x0, y0, x1, y1})
	}

	// ---------------- T: surface-only island sites inside the world (floors 0-7 free except sea; underground beneath allowed)
	usedS := cellGrid(func(j int) bool {
		mk := w.mask[j]
		if (w.rt[j]|w.cus[j])&0xFF != 0 {
			return true
		}
		if mk&0x7F != 0 {
			return true
		}
		return mk&(1<<7) != 0 && !w.sea7[j]
	})
	for i := range usedS {
		usedS[i] = usedS[i] || resCells[i] || resSurf[i]
	}
	P("\n## T: surface-only island sites inside the world (floors 0-7 hold only sea water; existing dungeons may lie BELOW on 8-15), 152x152 + 24-tile clear ring, largest first\n")
	ts := greedySquares(usedS, 25, 3, 12, func(c cand) bool {
		x0, y0, x1, y1 := c.tiles()
		// require the 24-tile ring to be free too
		for y := c.cy0 - 3; y <= c.cy1+3; y++ {
			for x := c.cx0 - 3; x <= c.cx1+3; x++ {
				if x < 0 || y < 0 || x >= CW || y >= CH || usedS[y*CW+x] {
					return false
				}
			}
		}
		return x0 >= wx0 && y0 >= wy0 && x1 <= wx1 && y1 <= wy1
	})
	if len(ts) == 0 {
		ts = greedySquares(usedS, 19, 3, 12, func(c cand) bool {
			x0, y0, x1, y1 := c.tiles()
			return x0 >= wx0 && y0 >= wy0 && x1 <= wx1 && y1 <= wy1
		})
	}
	for i, c := range ts {
		x0, y0, x1, y1 := c.tiles()
		r := grow(c, usedS)
		rx0, ry0, rx1, ry1 := r.tiles()
		h, dh := nearestRect(w.harb, x0, y0, x1, y1)
		t, dt := nearestRect(w.towns, x0, y0, x1, y1)
		l, dl := nearest(labels, (x0+x1)/2, (y0+y1)/2)
		cw, cl, cn := w.cipStats(x0, y0, x1, y1)
		P("T%d: square %d,%d - %d,%d (%d tiles), max surface-free rect %d,%d - %d,%d (%dx%d); underground beneath: %s; nearest travel NPC %s %.0f; temple %s %.0f; label %s %.0f; CipSoft z7: water %.0f%% land %.0f%% no data %.0f%%\n",
			i+1, x0, y0, x1, y1, x1-x0+1, rx0, ry0, rx1, ry1, rx1-rx0+1, ry1-ry0+1, w.underStats(x0, y0, x1, y1), h.name, dh, t.name, dt, l.name, dl, cw, cl, cn)
		out = append(out, boxLabel{fmt.Sprintf("T%d", i+1), x0, y0, x1, y1})
	}

	// ---------------- G: underground sites, floors 8-15 all free, 160x160 + 16-tile ring, ranked by distance to a temple
	P("\n## G: underground sites (160x160 tiles free on ALL floors 8-15 incl. runtime maps, >= 16 tiles from other underground tiles), ranked by distance to the nearest temple\n")
	gs := bestSquares(usedU, 20, 2, nil, func(c cand) float64 {
		x0, y0, x1, y1 := c.tiles()
		_, d := nearestRect(w.towns, x0, y0, x1, y1)
		return d
	}, 12)
	for i, c := range gs {
		x0, y0, x1, y1 := c.tiles()
		t, dt := nearestRect(w.towns, x0, y0, x1, y1)
		land, sea, vd := w.surfaceStats(x0, y0, x1, y1)
		r := grow(c, usedU)
		rx0, ry0, rx1, ry1 := r.tiles()
		P("G%d: %d,%d - %d,%d (centre %d,%d); surface above: land %.0f%% sea %.0f%% void %.0f%%; max free rect %d,%d - %d,%d (%dx%d); nearest temple %s %.0f; %s\n",
			i+1, x0, y0, x1, y1, (x0+x1)/2, (y0+y1)/2, land, sea, vd, rx0, ry0, rx1, ry1, rx1-rx0+1, ry1-ry0+1, t.name, dt, outside(x0, y0, x1, y1))
		out = append(out, boxLabel{fmt.Sprintf("G%d", i+1), x0, y0, x1, y1})
	}

	// ---------------- per town: nearest 96x96 / 128x128 underground-free square (any surface)
	P("\n## Per town: nearest square free on ALL floors 8-15 (sizes 96 and 128 tiles), any surface above\n")
	sq := dpSquares(usedU)
	for _, t := range w.towns {
		if !inW(t.x, t.y) {
			continue
		}
		line := fmt.Sprintf("- %s (%d,%d):", t.name, t.x, t.y)
		for _, need := range []int{12, 16} {
			best := math.MaxFloat64
			var bc cand
			for i, v := range sq {
				if v < need {
					continue
				}
				cx, cy := i%CW, i/CW
				c := cand{cx - need + 1, cy - need + 1, cx, cy, need}
				x0, y0, x1, y1 := c.tiles()
				if d := rectDist(t.x, t.y, x0, y0, x1, y1); d < best {
					best, bc = d, c
				}
			}
			x0, y0, x1, y1 := bc.tiles()
			land, sea, vd := w.surfaceStats(x0, y0, x1, y1)
			line += fmt.Sprintf(" %d: %d,%d-%d,%d at %.0f tiles (above: land %.0f%% sea %.0f%% void %.0f%%);", need*CS, x0, y0, x1, y1, best, land, sea, vd)
		}
		P("%s\n", line)
	}

	// ---------------- per floor underground occupancy inside the world rect + largest free square per floor
	P("\n## Per floor inside the world rectangle: share of 8x8 cells used, largest free square on that floor alone\n")
	for z := 0; z < 16; z++ {
		zz := z
		used := cellGrid(func(j int) bool { return (w.mask[j]|w.rt[j]|w.cus[j])&(1<<zz) != 0 && !(zz == 7 && w.sea7[j] && (w.rt[j]|w.cus[j])&(1<<7) == 0) })
		n, u := 0, 0
		for cy := 0; cy < CH; cy++ {
			for cx := 0; cx < CW; cx++ {
				x, y := WX0+cx*CS, WY0+cy*CS
				if x < wx0 || y < wy0 || x+CS-1 > wx1 || y+CS-1 > wy1 {
					continue
				}
				n++
				if used[cy*CW+cx] {
					u++
				}
			}
		}
		// largest free square fully inside world rect
		ins := make([]bool, CW*CH)
		for i := range ins {
			cx, cy := i%CW, i/CW
			x, y := WX0+cx*CS, WY0+cy*CS
			ins[i] = used[i] || x < wx0 || y < wy0 || x+CS-1 > wx1 || y+CS-1 > wy1
		}
		sqz := dpSquares(ins)
		b, bi := 0, 0
		for i, v := range sqz {
			if v > b {
				b, bi = v, i
			}
		}
		cx, cy := bi%CW, bi/CW
		c := cand{cx - b + 1, cy - b + 1, cx, cy, b}
		x0, y0, x1, y1 := c.tiles()
		what := ""
		if z == 7 {
			what = " (sea counted as free)"
		}
		P("z%02d: %.0f%% of cells used%s; largest free square %d tiles at %d,%d - %d,%d\n", z, pct(u, n), what, b*CS, x0, y0, x1, y1)
	}
	return out
}
