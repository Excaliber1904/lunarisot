package main

import (
	"fmt"
	"image"
	"image/color"
	"math"
	"path/filepath"
	"sort"
	"strings"
	"time"
)

type bst struct {
	o, c, both, gd, hd, nd, oOnly, cOnly, oOnlyLand, cOnlyLand, oLand, cLand, cHouse int32
	oW, cW, oWOnly, cWOnly                                                     int32 // walkable tiles; walkable here but not walkable (or missing) in the other map
}

func bkey(x, y, z int) uint64 { return uint64(z)<<40 | uint64(x>>5)<<20 | uint64(y>>5) }
func bdec(k uint64) (int, int, int) {
	return int(k>>20&0xFFFFF) * 32, int(k&0xFFFFF) * 32, int(k >> 40)
}

func isLand(f, col uint8) bool {
	if f&fE == 0 {
		return false
	}
	return !(col == waterCol && f&(fCommon|fH) == 0)
}

func walk(g uint16, f uint8) bool { return f&fE != 0 && g != 0 && f&fUnpass == 0 }

func (m *fmap) walkable(x, y, z int) bool {
	g, _, f, _ := m.tile(x, y, z)
	return walk(g, f)
}

func blockStats(a, b *fmap) map[uint64]*bst {
	bl := map[uint64]*bst{}
	get := func(x, y, z int) *bst {
		k := bkey(x, y, z)
		s := bl[k]
		if s == nil {
			s = &bst{}
			bl[k] = s
		}
		return s
	}
	a.forEach(func(x, y, z int, c *fchunk, i int) {
		s := get(x, y, z)
		s.o++
		land := isLand(c.f[i], c.c[i])
		if land {
			s.oLand++
		}
		g2, h2, f2, _ := b.tile(x, y, z)
		if walk(c.g[i], c.f[i]) {
			s.oW++
			if !walk(g2, f2) {
				s.oWOnly++
			}
		}
		if f2&fE != 0 {
			s.both++
			if g2 != c.g[i] {
				s.gd++
			}
			if h2 != c.h[i] {
				s.hd++
			}
			if b.hn(x, y, z) != c.n[i] {
				s.nd++
			}
		} else {
			s.oOnly++
			if land {
				s.oOnlyLand++
			}
		}
	})
	b.forEach(func(x, y, z int, c *fchunk, i int) {
		s := get(x, y, z)
		s.c++
		land := isLand(c.f[i], c.c[i])
		if land {
			s.cLand++
		}
		if walk(c.g[i], c.f[i]) {
			s.cW++
			if !a.walkable(x, y, z) {
				s.cWOnly++
			}
		}
		if !a.has(x, y, z) {
			s.cOnly++
			if land {
				s.cOnlyLand++
			}
			if c.f[i]&fH != 0 {
				s.cHouse++
			}
		}
	})
	return bl
}

type region struct {
	x0, y0, x1, y1 int
	floors         map[int]int
	total          int
	blocks         []uint64
}

func (r *region) floorList() []int {
	var fl []int
	for z := range r.floors {
		fl = append(fl, z)
	}
	sort.Ints(fl)
	return fl
}

func clusters(bl map[uint64]*bst, sel func(s *bst) int, thr int) []*region {
	type bk struct{ x, y, z int }
	set := map[bk]int{}
	for k, s := range bl {
		if v := sel(s); v >= thr {
			x, y, z := bdec(k)
			set[bk{x >> 5, y >> 5, z}] = v
		}
	}
	seen := map[bk]bool{}
	var regs []*region
	for b := range set {
		if seen[b] {
			continue
		}
		q := []bk{b}
		seen[b] = true
		r := &region{x0: b.x, y0: b.y, x1: b.x, y1: b.y, floors: map[int]int{}}
		for len(q) > 0 {
			c := q[0]
			q = q[1:]
			r.x0, r.y0, r.x1, r.y1 = min(r.x0, c.x), min(r.y0, c.y), max(r.x1, c.x), max(r.y1, c.y)
			r.floors[c.z] += set[c]
			r.total += set[c]
			r.blocks = append(r.blocks, bkey(c.x*32, c.y*32, c.z))
			for dy := -1; dy <= 1; dy++ {
				for dx := -1; dx <= 1; dx++ {
					n := bk{c.x + dx, c.y + dy, c.z}
					if _, ok := set[n]; ok && !seen[n] {
						seen[n] = true
						q = append(q, n)
					}
				}
			}
		}
		regs = append(regs, r)
	}
	// merge across floors when boxes overlap
	for changed := true; changed; {
		changed = false
		for i := 0; i < len(regs) && !changed; i++ {
			for j := i + 1; j < len(regs); j++ {
				a, b := regs[i], regs[j]
				if a.x0 <= b.x1 && b.x0 <= a.x1 && a.y0 <= b.y1 && b.y0 <= a.y1 {
					a.x0, a.y0, a.x1, a.y1 = min(a.x0, b.x0), min(a.y0, b.y0), max(a.x1, b.x1), max(a.y1, b.y1)
					for z, n := range b.floors {
						a.floors[z] += n
					}
					a.total += b.total
					a.blocks = append(a.blocks, b.blocks...)
					regs = append(regs[:j], regs[j+1:]...)
					changed = true
					break
				}
			}
		}
	}
	for _, r := range regs {
		r.x0, r.y0, r.x1, r.y1 = r.x0*32, r.y0*32, r.x1*32+31, r.y1*32+31
	}
	sort.Slice(regs, func(i, j int) bool { return regs[i].total > regs[j].total })
	return regs
}

// tight bbox of tiles selected by fn inside a region
func tight(r *region, fn func(x, y, z int) bool) (int, int, int, int) {
	x0, y0, x1, y1 := 1<<30, 1<<30, -1, -1
	for z := range r.floors {
		for y := r.y0; y <= r.y1; y++ {
			for x := r.x0; x <= r.x1; x++ {
				if fn(x, y, z) {
					x0, y0, x1, y1 = min(x0, x), min(y0, y), max(x1, x), max(y1, y)
				}
			}
		}
	}
	return x0, y0, x1, y1
}

func (c *cipAll) regionNames(r *region, bl map[uint64]*bst, sel func(s *bst) int) string {
	w := map[string]int{}
	det := map[string]string{}
	for _, k := range r.blocks {
		x, y, z := bdec(k)
		n, d := c.name(x+16, y+16, z)
		w[n] += sel(bl[k])
		if strings.HasPrefix(d, "NPC") && det[n] == "" {
			det[n] = d
		}
	}
	type kv struct {
		n string
		v int
	}
	var l []kv
	for n, v := range w {
		l = append(l, kv{n, v})
	}
	sort.Slice(l, func(i, j int) bool { return l[i].v > l[j].v })
	var s []string
	for i, e := range l {
		if i >= 4 {
			break
		}
		x := e.n
		if det[e.n] != "" {
			x += " {" + det[e.n] + "}"
		}
		s = append(s, fmt.Sprintf("%s (%d%%)", x, e.v*100/max(1, r.total)))
	}
	return strings.Join(s, "; ")
}

// ---------------------------------------------------------------- spawns in a box

type spawnSet struct {
	mons []ourNpc
	npcs []ourNpc
}

func (s *spawnSet) in(list []ourNpc, x0, y0, x1, y1 int, floors map[int]int) map[string]int {
	o := map[string]int{}
	for _, n := range list {
		if n.x >= x0 && n.x <= x1 && n.y >= y0 && n.y <= y1 {
			if floors == nil || floors[n.z] > 0 {
				o[n.name]++
			}
		}
	}
	return o
}

func topNames(m map[string]int, k int) string {
	type kv struct {
		n string
		v int
	}
	var l []kv
	for n, v := range m {
		l = append(l, kv{n, v})
	}
	sort.Slice(l, func(i, j int) bool { return l[i].v > l[j].v || l[i].v == l[j].v && l[i].n < l[j].n })
	var s []string
	for i, e := range l {
		if i >= k {
			s = append(s, fmt.Sprintf("+%d more", len(l)-k))
			break
		}
		s = append(s, fmt.Sprintf("%s x%d", e.n, e.v))
	}
	return strings.Join(s, ", ")
}

// ---------------------------------------------------------------- rendering

func tileRGB(m *fmap, x, y, z int) color.RGBA {
	_, _, f, col := m.tile(x, y, z)
	if f&fE == 0 {
		return color.RGBA{0, 0, 0, 255}
	}
	if col == 255 || col == 0 {
		return color.RGBA{110, 110, 110, 255}
	}
	return palRGB(col)
}

func diffRGB(a, b *fmap, x, y, z int) color.RGBA {
	_, _, f1, c1 := a.tile(x, y, z)
	_, _, f2, c2 := b.tile(x, y, z)
	e1, e2 := f1&fE != 0, f2&fE != 0
	switch {
	case e1 && e2:
		if a.hn(x, y, z) == b.hn(x, y, z) {
			if !isLand(f1, c1) {
				return color.RGBA{0, 40, 80, 255}
			}
			return color.RGBA{0, 110, 0, 255}
		}
		return color.RGBA{230, 200, 0, 255}
	case e2:
		if !isLand(f2, c2) {
			return color.RGBA{120, 40, 60, 255}
		}
		return color.RGBA{255, 40, 40, 255}
	case e1:
		if !isLand(f1, c1) {
			return color.RGBA{40, 60, 120, 255}
		}
		return color.RGBA{60, 120, 255, 255}
	}
	return color.RGBA{0, 0, 0, 255}
}

func cipRGB(c *cipAll, x, y, z int) color.RGBA {
	if z > 7 || !cin(x, y) {
		return color.RGBA{30, 0, 30, 255}
	}
	v := c.mm[z][cj(x, y)]
	if v == cipBlnk {
		return color.RGBA{0, 0, 0, 255}
	}
	return palRGB(v)
}

// renderRegion: rows = floors; columns = ours | Crystal | diff | CipSoft (z<=7)
func renderRegion(file string, x0, y0, x1, y1 int, floors []int, a, b *fmap, c *cipAll) {
	w, h := x1-x0+1, y1-y0+1
	s := 1
	for s < 4 && (s+1)*max(w, h) <= 360 {
		s++
	}
	cols := 4
	gap := 6
	W := cols*w*s + (cols-1)*gap
	H := len(floors)*h*s + (len(floors)-1)*gap
	img := image.NewRGBA(image.Rect(0, 0, W, H))
	for i := range img.Pix {
		img.Pix[i] = 255
	}
	for r, z := range floors {
		for y := 0; y < h; y++ {
			for x := 0; x < w; x++ {
				wx, wy := x0+x, y0+y
				px := [4]color.RGBA{tileRGB(a, wx, wy, z), tileRGB(b, wx, wy, z), diffRGB(a, b, wx, wy, z), cipRGB(c, wx, wy, z)}
				for col := 0; col < cols; col++ {
					for sy := 0; sy < s; sy++ {
						for sx := 0; sx < s; sx++ {
							img.SetRGBA(col*(w*s+gap)+x*s+sx, r*(h*s+gap)+y*s+sy, px[col])
						}
					}
				}
			}
		}
	}
	savePNG(img, filepath.Join("png", file))
}

// overview: 1 px = 2x2 tiles, colours from diffRGB priority (red > blue > yellow > green)
func overview(file string, a, b *fmap, zs []int, x0, y0, x1, y1 int) {
	W, H := (x1-x0+1)/2, (y1-y0+1)/2
	img := image.NewRGBA(image.Rect(0, 0, W, H))
	rank := func(c color.RGBA) int {
		switch c {
		case color.RGBA{255, 40, 40, 255}:
			return 6
		case color.RGBA{60, 120, 255, 255}:
			return 5
		case color.RGBA{230, 200, 0, 255}:
			return 4
		case color.RGBA{120, 40, 60, 255}:
			return 3
		case color.RGBA{40, 60, 120, 255}:
			return 2
		case color.RGBA{0, 110, 0, 255}:
			return 1
		case color.RGBA{0, 40, 80, 255}:
			return 0
		}
		return -1
	}
	for py := 0; py < H; py++ {
		for px := 0; px < W; px++ {
			best := color.RGBA{0, 0, 0, 255}
			br := -1
			for _, z := range zs {
				for d := 0; d < 4; d++ {
					c := diffRGB(a, b, x0+px*2+d&1, y0+py*2+d>>1, z)
					if r := rank(c); r > br {
						br, best = r, c
					}
				}
			}
			img.SetRGBA(px, py, best)
		}
	}
	for g := 0; g < W; g += 128 {
		for y := 0; y < H; y++ {
			img.SetRGBA(g, y, color.RGBA{80, 80, 80, 255})
		}
	}
	for g := 0; g < H; g += 128 {
		for x := 0; x < W; x++ {
			img.SetRGBA(x, g, color.RGBA{80, 80, 80, 255})
		}
	}
	savePNG(img, filepath.Join("png", file))
}

// ---------------------------------------------------------------- box stats

type boxRes struct {
	o, c, both, same, oOnly, cOnly, cLand, oLand, cipLand, cipO, cipC, cHouse, oW, cW, oWOnly, cWOnly int
}

func boxStats(a, b *fmap, c *cipAll, x0, y0, x1, y1, z int) boxRes {
	var r boxRes
	for y := y0; y <= y1; y++ {
		for x := x0; x <= x1; x++ {
			_, _, f1, c1 := a.tile(x, y, z)
			_, _, f2, c2 := b.tile(x, y, z)
			e1, e2 := f1&fE != 0, f2&fE != 0
			if e1 {
				r.o++
				if isLand(f1, c1) {
					r.oLand++
				}
			}
			if e2 {
				r.c++
				if isLand(f2, c2) {
					r.cLand++
				}
				if f2&fH != 0 {
					r.cHouse++
				}
			}
			if e1 && e2 {
				r.both++
				if a.hn(x, y, z) == b.hn(x, y, z) {
					r.same++
				}
			} else if e1 {
				r.oOnly++
			} else if e2 {
				r.cOnly++
			}
			w1, w2 := a.walkable(x, y, z), b.walkable(x, y, z)
			if w1 {
				r.oW++
				if !w2 {
					r.oWOnly++
				}
			}
			if w2 {
				r.cW++
				if !w1 {
					r.cWOnly++
				}
			}
			cv := c.cip(x, y, z)
			if cv == 2 || (cv == 1 && z != 7) {
				r.cipLand++
				if isLand(f1, c1) || (z != 7 && e1) {
					r.cipO++
				}
				if isLand(f2, c2) || (z != 7 && e2) {
					r.cipC++
				}
			}
		}
	}
	return r
}

func pc(a, b int) string {
	if b == 0 {
		return "-"
	}
	return fmt.Sprintf("%.0f%%", 100*float64(a)/float64(b))
}

type target struct {
	name           string
	x0, y0, x1, y1 int
	z0, z1         int
	png            bool
}

var timeStart = time.Now()

func elapsed() string { return fmt.Sprintf("%.1fs", time.Since(timeStart).Seconds()) }

var _ = math.Abs
