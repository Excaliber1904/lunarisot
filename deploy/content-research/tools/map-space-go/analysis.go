package main

import (
	"fmt"
	"image"
	"image/color"
	"math"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"time"
)

const (
	WX0, WY0 = 30720, 30720
	WW, WH   = 3840, 3328
	CS       = 8 // cell size
	CW, CH   = WW / CS, WH / CS
	cipBlank = 254
	cipNone  = 253
	water    = 51
)

type W struct {
	mask  []uint16 // main map floor bits
	col   [8][]uint8
	sea7  []bool
	house []bool
	rt    []uint16 // runtime maps floor bits
	cus   []uint16 // custom map floor bits
	cip   [8][]uint8
	towns []named
	harb  []named
	cd    *cipData
	rtBox []namedBox
}

type named struct {
	name string
	x, y int
}

type namedBox struct {
	name           string
	x0, y0, x1, y1 int
	floors         string
}

func idx(x, y int) int { return (y-WY0)*WW + (x - WX0) }
func inW(x, y int) bool  { return x >= WX0 && y >= WY0 && x < WX0+WW && y < WY0+WH }

func fillMask(m *tmap, dst []uint16, w *W, main bool) {
	for z := 0; z < 16; z++ {
		for k, c := range m.floors[z] {
			cx, cy := int(k>>16)*256, int(k&0xFFFF)*256
			for i, v := range c {
				if v&tExists == 0 {
					continue
				}
				x, y := cx+(i&255), cy+(i>>8)
				if !inW(x, y) {
					continue
				}
				j := idx(x, y)
				dst[j] |= 1 << z
				if main && z < 8 {
					w.col[z][j] = uint8(v & 0xFF)
				}
				if main && z == 7 {
					w.sea7[j] = v&0xFF == water && v&tCommon == 0 && v&tHouse == 0
				}
				if main && v&tHouse != 0 {
					w.house[j] = true
				}
			}
		}
	}
}

func loadCip(w *W) map[int]map[uint8]int {
	hist := map[int]map[uint8]int{}
	for z := 0; z < 8; z++ {
		w.cip[z] = make([]uint8, WW*WH)
		for i := range w.cip[z] {
			w.cip[z][i] = cipNone
		}
		hist[z] = map[uint8]int{}
	}
	for _, f := range listMM() {
		if f.scale != 32 {
			continue
		}
		raw, err := os.ReadFile(f.path)
		must(err)
		out, err := decodeCip(raw)
		must(err)
		bi, err := parseBMP(out)
		must(err)
		ox, oy := f.bx*32, f.by*32
		for py := 0; py < bi.h; py++ {
			for px := 0; px < bi.w; px++ {
				x, y := ox+px, oy+py
				if !inW(x, y) {
					continue
				}
				c := bi.pixel(out, px, py)
				var p uint8
				if c.A == 0 {
					p = cipBlank
				} else {
					p = rgbToPal(c)
				}
				w.cip[f.z][idx(x, y)] = p
				hist[f.z][p]++
			}
		}
	}
	return hist
}

func harbourName(n string) bool {
	if strings.HasPrefix(n, "Captain ") {
		return true
	}
	switch n {
	case "Jack Fate", "Charles", "Petros", "Karith", "Brodrosch", "Pemaret", "Maris", "Lorek", "Old Adall", "Ferryman Kamil", "Thorgrin", "Gurbasch", "Imbul", "Harlow", "Buddel", "Sebastian", "Kamil", "Hal", "Dalbrect", "Gewen", "Rapanaio", "Shalmar", "Tarak":
		return true
	}
	return false
}

func loadWorld() *W {
	t0 := time.Now()
	apps := loadApps(nil)
	w := &W{mask: make([]uint16, WW*WH), rt: make([]uint16, WW*WH), cus: make([]uint16, WW*WH), sea7: make([]bool, WW*WH), house: make([]bool, WW*WH)}
	for z := 0; z < 8; z++ {
		w.col[z] = make([]uint8, WW*WH)
		for i := range w.col[z] {
			w.col[z][i] = 255
		}
	}
	m := loadOTBM(filepath.Join(world, "otservbr.otbm"), apps)
	fillMask(m, w.mask, w, true)
	for n, t := range m.towns {
		w.towns = append(w.towns, named{n, t[0], t[1]})
	}
	sort.Slice(w.towns, func(i, j int) bool { return w.towns[i].name < w.towns[j].name })
	for _, p := range otherMaps() {
		o := loadOTBM(p, apps)
		rel, _ := filepath.Rel(world, p)
		dst := w.rt
		if strings.HasPrefix(rel, "custom") {
			dst = w.cus
		}
		fillMask(o, dst, w, false)
		// exact bbox per cluster (32-block clusters) inside the window, merged over floors
		type key struct{ x0, y0, x1, y1 int }
		boxes := map[key]*namedBox{}
		var order []key
		for z := 0; z < 16; z++ {
			if o.count[z] == 0 {
				continue
			}
			for _, cl := range blockClusters(o, z) {
				if !inW(cl[0], cl[1]) || !inW(cl[2], cl[3]) {
					continue
				}
				// exact tile bbox inside this cluster on this floor
				x0, y0, x1, y1 := 1<<30, 1<<30, -1, -1
				for y := cl[1]; y <= cl[3]; y++ {
					for x := cl[0]; x <= cl[2]; x++ {
						if o.get(x, y, z)&tExists != 0 {
							x0, y0, x1, y1 = min(x0, x), min(y0, y), max(x1, x), max(y1, y)
						}
					}
				}
				if x1 < 0 {
					continue
				}
				// merge with an overlapping box of the same map
				merged := false
				for _, k := range order {
					b := boxes[k]
					if x0 <= b.x1+32 && x1 >= b.x0-32 && y0 <= b.y1+32 && y1 >= b.y0-32 {
						b.x0, b.y0, b.x1, b.y1 = min(b.x0, x0), min(b.y0, y0), max(b.x1, x1), max(b.y1, y1)
						if !strings.Contains(","+b.floors+",", fmt.Sprintf(",%d,", z)) {
							b.floors += fmt.Sprintf(",%d", z)
						}
						merged = true
						break
					}
				}
				if !merged {
					k := key{x0, y0, x1, y1}
					boxes[k] = &namedBox{filepath.ToSlash(rel), x0, y0, x1, y1, fmt.Sprint(z)}
					order = append(order, k)
				}
			}
		}
		for _, k := range order {
			w.rtBox = append(w.rtBox, *boxes[k])
		}
	}
	for _, n := range loadOurNpcs(allNpcXml()...) {
		if harbourName(n.name) && inW(n.x, n.y) {
			w.harb = append(w.harb, named{n.name, n.x, n.y})
		}
	}
	fmt.Printf("world loaded in %.1fs\n", time.Since(t0).Seconds())
	return w
}

func (w *W) usedIsland(j int) bool {
	mk := w.mask[j]
	if w.rt[j] != 0 || w.cus[j] != 0 {
		return true
	}
	if mk&^(1<<7) != 0 {
		return true
	}
	if mk&(1<<7) != 0 && !w.sea7[j] {
		return true
	}
	return false
}

func (w *W) usedUnder(j int) bool {
	return (w.mask[j]|w.rt[j]|w.cus[j])&0xFF00 != 0
}

// cell grids
func cellGrid(f func(j int) bool) []bool {
	g := make([]bool, CW*CH)
	for cy := 0; cy < CH; cy++ {
		for cx := 0; cx < CW; cx++ {
			u := false
			for dy := 0; dy < CS && !u; dy++ {
				base := (cy*CS+dy)*WW + cx*CS
				for dx := 0; dx < CS; dx++ {
					if f(base + dx) {
						u = true
						break
					}
				}
			}
			g[cy*CW+cx] = u
		}
	}
	return g
}

// chebyshev distance (cells) to nearest used cell
func distTransform(used []bool) []int {
	d := make([]int, CW*CH)
	q := make([]int, 0, CW*CH)
	for i := range d {
		if used[i] {
			d[i] = 0
			q = append(q, i)
		} else {
			d[i] = 1 << 20
		}
	}
	for h := 0; h < len(q); h++ {
		i := q[h]
		cx, cy := i%CW, i/CW
		for dy := -1; dy <= 1; dy++ {
			for dx := -1; dx <= 1; dx++ {
				nx, ny := cx+dx, cy+dy
				if nx < 0 || ny < 0 || nx >= CW || ny >= CH {
					continue
				}
				n := ny*CW + nx
				if d[n] > d[i]+1 {
					d[n] = d[i] + 1
					q = append(q, n)
				}
			}
		}
	}
	return d
}

type cand struct {
	cx0, cy0, cx1, cy1 int // cells inclusive
	sq                 int
}

func (c cand) tiles() (int, int, int, int) {
	return WX0 + c.cx0*CS, WY0 + c.cy0*CS, WX0 + c.cx1*CS + CS - 1, WY0 + c.cy1*CS + CS - 1
}

// greedy largest free squares
func greedySquares(blocked []bool, minCells, margin, maxN int, accept func(c cand) bool) []cand {
	taken := make([]bool, len(blocked))
	copy(taken, blocked)
	var out []cand
	sq := make([]int, CW*CH)
	for len(out) < maxN {
		best, bi := 0, -1
		for cy := 0; cy < CH; cy++ {
			for cx := 0; cx < CW; cx++ {
				i := cy*CW + cx
				if taken[i] {
					sq[i] = 0
					continue
				}
				v := 1
				if cx > 0 && cy > 0 {
					v = 1 + min(sq[i-1], sq[i-CW], sq[i-CW-1])
				}
				sq[i] = v
				if v > best {
					best, bi = v, i
				}
			}
		}
		if best < minCells {
			break
		}
		cx1, cy1 := bi%CW, bi/CW
		c := cand{cx1 - best + 1, cy1 - best + 1, cx1, cy1, best}
		ok := accept == nil || accept(c)
		if ok {
			out = append(out, c)
		}
		m := margin
		if !ok {
			m = 0
		}
		for y := c.cy0 - m; y <= c.cy1+m; y++ {
			for x := c.cx0 - m; x <= c.cx1+m; x++ {
				if x >= 0 && y >= 0 && x < CW && y < CH {
					taken[y*CW+x] = true
				}
			}
		}
	}
	return out
}

// grow a square to a maximal rectangle on free cells
func grow(c cand, blocked []bool) cand {
	free := func(x0, y0, x1, y1 int) bool {
		if x0 < 0 || y0 < 0 || x1 >= CW || y1 >= CH {
			return false
		}
		for y := y0; y <= y1; y++ {
			for x := x0; x <= x1; x++ {
				if blocked[y*CW+x] {
					return false
				}
			}
		}
		return true
	}
	for changed := true; changed; {
		changed = false
		if free(c.cx0-1, c.cy0, c.cx0-1, c.cy1) {
			c.cx0--
			changed = true
		}
		if free(c.cx1+1, c.cy0, c.cx1+1, c.cy1) {
			c.cx1++
			changed = true
		}
		if free(c.cx0, c.cy0-1, c.cx1, c.cy0-1) {
			c.cy0--
			changed = true
		}
		if free(c.cx0, c.cy1+1, c.cx1, c.cy1+1) {
			c.cy1++
			changed = true
		}
	}
	return c
}

func nearest(list []named, x, y int) (named, float64) {
	best, bd := named{}, math.MaxFloat64
	for _, n := range list {
		d := math.Hypot(float64(n.x-x), float64(n.y-y))
		if d < bd {
			best, bd = n, d
		}
	}
	return best, bd
}

// distance from point to rectangle (0 inside)
func rectDist(x, y, x0, y0, x1, y1 int) float64 {
	dx := max(x0-x, 0, x-x1)
	dy := max(y0-y, 0, y-y1)
	return math.Hypot(float64(dx), float64(dy))
}

func nearestRect(list []named, x0, y0, x1, y1 int) (named, float64) {
	best, bd := named{}, math.MaxFloat64
	for _, n := range list {
		d := rectDist(n.x, n.y, x0, y0, x1, y1)
		if d < bd {
			best, bd = n, d
		}
	}
	return best, bd
}

func (w *W) cipLabels() []named {
	var out []named
	for _, a := range w.cd.areas {
		if a.pos[2] == 7 && a.pos[0] > 0 {
			out = append(out, named{a.name, a.pos[0], a.pos[1]})
		}
	}
	return out
}

func analysisMain() {
	w := loadWorld()
	w.cd = loadCipData(true)
	hist := loadCip(w)
	var rep strings.Builder
	P := func(f string, a ...any) { fmt.Fprintf(&rep, f, a...) }

	// ---------------------------------------------------------------- CipSoft histogram sanity
	P("## CipSoft minimap colour histogram (scale-32 tiles, palette index: count) per floor\n")
	for z := 0; z < 8; z++ {
		type kv struct {
			k uint8
			v int
		}
		var l []kv
		for k, v := range hist[z] {
			l = append(l, kv{k, v})
		}
		sort.Slice(l, func(i, j int) bool { return l[i].v > l[j].v })
		var s []string
		for i := 0; i < min(8, len(l)); i++ {
			c := palRGB(l[i].k)
			if l[i].k >= 216 {
				s = append(s, fmt.Sprintf("%d(blank):%d", l[i].k, l[i].v))
			} else {
				s = append(s, fmt.Sprintf("%d(%d,%d,%d):%d", l[i].k, c.R, c.G, c.B, l[i].v))
			}
		}
		P("z%d: %s\n", z, strings.Join(s, "  "))
	}

	// ---------------------------------------------------------------- footprint per floor in window
	P("\n## Footprint inside window x %d-%d, y %d-%d\n", WX0, WX0+WW-1, WY0, WY0+WH-1)
	var occ strings.Builder
	for z := 0; z < 16; z++ {
		n, x0, y0, x1, y1 := 0, 1<<30, 1<<30, -1, -1
		sea := 0
		for y := 0; y < WH; y++ {
			for x := 0; x < WW; x++ {
				j := y*WW + x
				if w.mask[j]&(1<<z) != 0 {
					n++
					x0, y0, x1, y1 = min(x0, x), min(y0, y), max(x1, x), max(y1, y)
					if z == 7 && w.sea7[j] {
						sea++
					}
				}
			}
		}
		if n == 0 {
			P("z%02d: 0 tiles\n", z)
			continue
		}
		P("z%02d: %8d tiles (sea-only %d) bbox %d,%d - %d,%d\n", z, n, sea, x0+WX0, y0+WY0, x1+WX0, y1+WY0)
		// 32x32 block grid
		fmt.Fprintf(&occ, "\nFLOOR %d  (one char = 32x32 tiles; columns from x=%d, rows from y=%d; ' ' empty, '.' <10%%, 'o' <50%%, '#' >=50%%; floor 7: '~' all sea)\n", z, WX0, WY0)
		fmt.Fprintf(&occ, "      ")
		for bx := 0; bx < WW/32; bx++ {
			if bx%8 == 0 {
				s := fmt.Sprint(WX0 + bx*32)
				fmt.Fprintf(&occ, "%-8s", s[:5])
			}
		}
		fmt.Fprintln(&occ)
		for by := 0; by < WH/32; by++ {
			fmt.Fprintf(&occ, "%5d ", WY0+by*32)
			for bx := 0; bx < WW/32; bx++ {
				cnt, nsea := 0, 0
				for dy := 0; dy < 32; dy++ {
					for dx := 0; dx < 32; dx++ {
						j := (by*32+dy)*WW + bx*32 + dx
						if w.mask[j]&(1<<z) != 0 {
							cnt++
							if z == 7 && w.sea7[j] {
								nsea++
							}
						}
					}
				}
				ch := byte(' ')
				land := cnt - nsea
				switch {
				case cnt == 0:
				case z == 7 && land == 0:
					ch = '~'
				case land*10 < 1024:
					ch = '.'
				case land*2 < 1024:
					ch = 'o'
				default:
					ch = '#'
				}
				occ.WriteByte(ch)
			}
			occ.WriteByte('\n')
		}
	}
	os.WriteFile(filepath.Join(work, "occupancy-32.txt"), []byte(occ.String()), 0o644)

	P("\n## Runtime / custom maps inside the window (all must stay clear)\n")
	for _, b := range w.rtBox {
		P("- %s: %d,%d - %d,%d floors %s\n", b.name, b.x0, b.y0, b.x1, b.y1, b.floors)
	}

	// ---------------------------------------------------------------- images
	// real coverage of CipSoft's minimap files (floor 7)
	cipB := [6]int{1 << 30, 1 << 30, 0, -1, -1, 7}
	for y := 0; y < WH; y++ {
		for x := 0; x < WW; x++ {
			if w.cip[7][y*WW+x] != cipNone {
				cipB[0], cipB[1], cipB[3], cipB[4] = min(cipB[0], x+WX0), min(cipB[1], y+WY0), max(cipB[3], x+WX0), max(cipB[4], y+WY0)
			}
		}
	}
	P("\nCipSoft minimap files actually cover x %d-%d, y %d-%d (floors 0-7); map.dat bounds say %v\n", cipB[0], cipB[3], cipB[1], cipB[4], w.cd.bounds)
	reserved := make([]bool, WW*WH) // real CipSoft content we lack (+ margin): keep clear for future imports
	reserve := func(x0, y0, x1, y1 int) {
		for y := max(y0, WY0); y <= min(y1, WY0+WH-1); y++ {
			for x := max(x0, WX0); x <= min(x1, WX0+WW-1); x++ {
				reserved[idx(x, y)] = true
			}
		}
	}
	for _, n := range w.cd.npcs {
		if inW(n.x, n.y) && w.mask[idx(n.x, n.y)]&(1<<n.z) == 0 {
			reserve(n.x-48, n.y-48, n.x+48, n.y+48)
		}
	}
	drawCommon := func(img *image.RGBA) {
		for x := 0; x < WW; x++ {
			for y := 0; y < WH; y++ {
				if (x+WX0)%256 == 0 || (y+WY0)%256 == 0 {
					c := img.RGBAAt(x, y)
					img.SetRGBA(x, y, color.RGBA{uint8(min(255, int(c.R)/2+60)), uint8(min(255, int(c.G)/2+60)), uint8(min(255, int(c.B)/2+60)), 255})
				}
			}
		}
		for x := 0; x < WW; x += 256 {
			if (x+WX0)%512 == 0 {
				text(img, x+3, 3, fmt.Sprint(x+WX0), 3, color.RGBA{255, 255, 255, 255})
			}
		}
		for y := 0; y < WH; y += 256 {
			if (y+WY0)%512 == 0 {
				text(img, 3, y+3, fmt.Sprint(y+WY0), 3, color.RGBA{255, 255, 255, 255})
			}
		}
		rect(img, cipB[0]-WX0, cipB[1]-WY0, cipB[3]-WX0, cipB[4]-WY0, color.RGBA{255, 255, 0, 255}, 2)
		for _, b := range w.rtBox {
			c := color.RGBA{255, 0, 255, 255}
			if strings.HasPrefix(b.name, "custom") {
				c = color.RGBA{0, 255, 255, 255}
			}
			rect(img, b.x0-WX0, b.y0-WY0, b.x1-WX0, b.y1-WY0, c, 2)
		}
		for _, t := range w.towns {
			if inW(t.x, t.y) {
				cross(img, t.x-WX0, t.y-WY0, 6, color.RGBA{255, 255, 255, 255})
			}
		}
	}

	ours7 := image.NewRGBA(image.Rect(0, 0, WW, WH))
	for y := 0; y < WH; y++ {
		for x := 0; x < WW; x++ {
			j := y*WW + x
			c := color.RGBA{0, 0, 0, 255}
			if w.mask[j]&(1<<7) != 0 {
				c = palRGB(w.col[7][j])
			}
			ours7.SetRGBA(x, y, c)
		}
	}
	drawCommon(ours7)
	savePNG(ours7, "ours-floor7.png")
	savePNG(half(ours7), "ours-floor7-half.png")

	cip7 := image.NewRGBA(image.Rect(0, 0, WW, WH))
	for y := 0; y < WH; y++ {
		for x := 0; x < WW; x++ {
			p := w.cip[7][y*WW+x]
			c := color.RGBA{0, 0, 0, 255}
			if p < 216 {
				c = palRGB(p)
			} else if p == cipBlank {
				c = color.RGBA{40, 0, 40, 255}
			}
			cip7.SetRGBA(x, y, c)
		}
	}
	drawCommon(cip7)
	savePNG(cip7, "cipsoft-floor7.png")
	savePNG(half(cip7), "cipsoft-floor7-half.png")

	// any-floor categorical
	usedI := cellGrid(w.usedIsland)
	usedU := cellGrid(w.usedUnder)
	anyImg := image.NewRGBA(image.Rect(0, 0, WW, WH))
	for y := 0; y < WH; y++ {
		for x := 0; x < WW; x++ {
			j := y*WW + x
			mk := w.mask[j]
			surf := mk&0xFF != 0 && !(mk&0xFF == 1<<7 && w.sea7[j])
			under := mk&0xFF00 != 0
			sea := mk&(1<<7) != 0 && w.sea7[j]
			var c color.RGBA
			switch {
			case surf && under:
				c = color.RGBA{240, 220, 120, 255}
			case surf:
				c = color.RGBA{60, 170, 60, 255}
			case under && sea:
				c = color.RGBA{230, 90, 40, 255}
			case under:
				c = color.RGBA{200, 60, 160, 255}
			case sea:
				c = color.RGBA{25, 50, 110, 255}
			default:
				c = color.RGBA{0, 0, 0, 255}
			}
			if w.rt[j] != 0 {
				c = color.RGBA{255, 0, 255, 255}
			}
			if w.cus[j] != 0 {
				c = color.RGBA{0, 255, 255, 255}
			}
			anyImg.SetRGBA(x, y, c)
		}
	}
	drawCommon(anyImg)
	savePNG(anyImg, "ours-anyfloor.png")

	// underground heat (floors 8-15)
	ug := image.NewRGBA(image.Rect(0, 0, WW, WH))
	for y := 0; y < WH; y++ {
		for x := 0; x < WW; x++ {
			j := y*WW + x
			n := 0
			for z := 8; z < 16; z++ {
				if w.mask[j]&(1<<z) != 0 {
					n++
				}
			}
			c := color.RGBA{0, 0, 0, 255}
			if w.mask[j]&(1<<7) != 0 {
				if w.sea7[j] {
					c = color.RGBA{10, 25, 55, 255}
				} else {
					c = color.RGBA{45, 55, 45, 255}
				}
			}
			if n > 0 {
				v := uint8(min(255, 70+n*23))
				c = color.RGBA{v, uint8(int(v) * 2 / 3), 30, 255}
			}
			if w.rt[j]&0xFF00 != 0 {
				c = color.RGBA{255, 0, 255, 255}
			}
			ug.SetRGBA(x, y, c)
		}
	}
	drawCommon(ug)
	savePNG(ug, "ours-underground-8-15.png")

	// diff floor 7
	diff := image.NewRGBA(image.Rect(0, 0, WW, WH))
	for y := 0; y < WH; y++ {
		for x := 0; x < WW; x++ {
			j := y*WW + x
			p := w.cip[7][j]
			cipLand := p < 216 && p != water && p != 0
			cipKnown := p != cipNone
			ourLand := w.mask[j]&(1<<7) != 0 && w.col[7][j] != water
			ourAny := w.mask[j]&(1<<7) != 0
			var c color.RGBA
			switch {
			case cipLand && ourLand:
				c = color.RGBA{70, 110, 70, 255}
			case cipLand && !ourLand:
				c = color.RGBA{255, 40, 40, 255}
			case !cipLand && ourLand && cipKnown:
				c = color.RGBA{60, 160, 255, 255}
			case !cipLand && ourLand:
				c = color.RGBA{150, 150, 255, 255}
			case ourAny || p == water:
				c = color.RGBA{15, 30, 60, 255}
			default:
				c = color.RGBA{0, 0, 0, 255}
			}
			diff.SetRGBA(x, y, c)
		}
	}
	drawCommon(diff)
	savePNG(diff, "diff-floor7.png")
	savePNG(half(diff), "diff-floor7-half.png")

	// ---------------------------------------------------------------- missing regions (CipSoft land, ours absent), floors 0-7
	labels := w.cipLabels()
	areaAt := func(x, y int) []int {
		var ids []int
		for _, s := range w.cd.subs {
			if s.mask == nil || x < s.x || y < s.y || x >= s.x+s.w || y >= s.y+s.h {
				continue
			}
			if s.mask[(y-s.y)*s.w+(x-s.x)] {
				ids = append(ids, s.id)
			}
		}
		return ids
	}
	type comp struct {
		z                  int
		x0, y0, x1, y1     int
		cells, cipPx, ours int
		names              map[int]int
	}
	for _, mode := range []string{"missing", "extra"} {
		P("\n## %s regions (8x8 cells; %s)\n", strings.ToUpper(mode[:1])+mode[1:], map[string]string{
			"missing": "CipSoft 15.11 minimap shows land/structures, our .otbm has (almost) nothing on that floor",
			"extra":   "our .otbm has land/structures where CipSoft's minimap shows only water or blank"}[mode])
		for z := 7; z >= 0; z-- {
			flag := make([]bool, CW*CH)
			cpx := make([]int, CW*CH)
			opx := make([]int, CW*CH)
			for cy := 0; cy < CH; cy++ {
				for cx := 0; cx < CW; cx++ {
					a, b := 0, 0
					for dy := 0; dy < CS; dy++ {
						for dx := 0; dx < CS; dx++ {
							j := (cy*CS+dy)*WW + cx*CS + dx
							p := w.cip[z][j]
							if p < 216 && p != water && p != 0 {
								a++
							}
							if w.mask[j]&(1<<z) != 0 && w.col[z][j] != water {
								b++
							}
						}
					}
					i := cy*CW + cx
					cpx[i], opx[i] = a, b
					if mode == "missing" {
						flag[i] = a >= 8 && b*5 < a
					} else {
						known := w.cip[z][(cy*CS)*WW+cx*CS] != cipNone
						flag[i] = known && b >= 8 && a*5 < b
					}
				}
			}
			seen := make([]bool, CW*CH)
			var comps []comp
			for i := range flag {
				if !flag[i] || seen[i] {
					continue
				}
				c := comp{z: z, x0: 1 << 30, y0: 1 << 30, x1: -1, y1: -1, names: map[int]int{}}
				q := []int{i}
				seen[i] = true
				for h := 0; h < len(q); h++ {
					k := q[h]
					cx, cy := k%CW, k/CW
					c.cells++
					c.cipPx += cpx[k]
					c.ours += opx[k]
					c.x0, c.y0, c.x1, c.y1 = min(c.x0, cx), min(c.y0, cy), max(c.x1, cx), max(c.y1, cy)
					for dy := -2; dy <= 2; dy++ {
						for dx := -2; dx <= 2; dx++ {
							nx, ny := cx+dx, cy+dy
							if nx < 0 || ny < 0 || nx >= CW || ny >= CH {
								continue
							}
							n := ny*CW + nx
							if flag[n] && !seen[n] {
								seen[n] = true
								q = append(q, n)
							}
						}
					}
				}
				minCells := 12
				if z != 7 {
					minCells = 20
				}
				if c.cells < minCells {
					continue
				}
				// sample area names on floor 7 masks
				if z == 7 || true {
					for _, k := range q {
						cx, cy := k%CW, k/CW
						for _, id := range areaAt(WX0+cx*CS+4, WY0+cy*CS+4) {
							c.names[id]++
						}
					}
				}
				comps = append(comps, c)
				if mode == "missing" {
					reserve(WX0+c.x0*CS-48, WY0+c.y0*CS-48, WX0+c.x1*CS+CS-1+48, WY0+c.y1*CS+CS-1+48)
				}
			}
			sort.Slice(comps, func(i, j int) bool {
				if mode == "missing" {
					return comps[i].cipPx > comps[j].cipPx
				}
				return comps[i].ours > comps[j].ours
			})
			if len(comps) == 0 {
				continue
			}
			P("\nFloor %d: %d regions\n", z, len(comps))
			for k, c := range comps {
				if k >= 40 {
					P("  ... %d more\n", len(comps)-40)
					break
				}
				x0, y0 := WX0+c.x0*CS, WY0+c.y0*CS
				x1, y1 := WX0+c.x1*CS+CS-1, WY0+c.y1*CS+CS-1
				type kv struct {
					id, n int
				}
				var nl []kv
				for id, n := range c.names {
					nl = append(nl, kv{id, n})
				}
				sort.Slice(nl, func(i, j int) bool { return nl[i].n > nl[j].n })
				var ns []string
				for i := 0; i < min(4, len(nl)); i++ {
					ns = append(ns, fmt.Sprintf("%s (%d%%)", w.cd.regionName(nl[i].id), nl[i].n*100/c.cells))
				}
				lab, ld := nearestRect(labels, x0, y0, x1, y1)
				P("  - %d,%d - %d,%d (%dx%d), CipSoft land px %d, ours %d, centre %d,%d | areas: %s | nearest label: %s (%.0f)\n",
					x0, y0, x1, y1, x1-x0+1, y1-y0+1, c.cipPx, c.ours, (x0+x1)/2, (y0+y1)/2, strings.Join(ns, "; "), lab.name, ld)
			}
		}
	}

	// ---------------------------------------------------------------- per-area coverage (floor 7)
	P("\n## Per-area floor-7 coverage (CipSoft area masks; land px in mask vs. our land tiles there), areas below 85%%\n")
	type cov struct {
		id, cip, ours int
	}
	var covs []cov
	for _, s := range w.cd.subs {
		if s.mask == nil {
			continue
		}
		c := cov{id: s.id}
		for y := 0; y < s.h; y++ {
			for x := 0; x < s.w; x++ {
				if !s.mask[y*s.w+x] {
					continue
				}
				X, Y := s.x+x, s.y+y
				if !inW(X, Y) {
					continue
				}
				j := idx(X, Y)
				p := w.cip[7][j]
				if p < 216 && p != water && p != 0 {
					c.cip++
					if w.mask[j]&(1<<7) != 0 && w.col[7][j] != water {
						c.ours++
					}
				}
			}
		}
		covs = append(covs, c)
	}
	sort.Slice(covs, func(i, j int) bool {
		return float64(covs[i].ours)/float64(max(1, covs[i].cip)) < float64(covs[j].ours)/float64(max(1, covs[j].cip))
	})
	for _, c := range covs {
		if c.cip < 200 {
			continue
		}
		pct := c.ours * 100 / c.cip
		if pct >= 85 {
			continue
		}
		s := w.cd.subs[c.id]
		P("- %s (area %d, mask %d,%d %dx%d): %d%% of %d CipSoft land px present\n", w.cd.regionName(c.id), c.id, s.x, s.y, s.w, s.h, pct, c.cip)
		reserve(s.x-32, s.y-32, s.x+s.w+32, s.y+s.h+32)
	}
	cipLandAny := func(j int) bool {
		for z := 0; z < 8; z++ {
			if p := w.cip[z][j]; p < 216 && p != water {
				return true
			}
		}
		return false
	}
	resCells := cellGrid(func(j int) bool { return reserved[j] })
	resSurf := cellGrid(cipLandAny)
	usedI2 := make([]bool, CW*CH)
	usedU2 := make([]bool, CW*CH)
	usedIraw := cellGrid(w.usedIsland)
	usedUraw := cellGrid(w.usedUnder)
	nres := 0
	for i := range usedI2 {
		usedI2[i] = usedIraw[i] || resCells[i] || resSurf[i]
		usedU2[i] = usedUraw[i] || resCells[i]
		if resCells[i] {
			nres++
		}
	}
	P("\nReserved for real CipSoft content we lack (missing regions, low-coverage area masks, NPC spots with no tile; +32..48 margin): %d cells of 8x8\n", nres)

	// ---------------------------------------------------------------- island candidates
	distI := distTransform(usedI)
	P("\n## Island candidates: free on ALL floors (only plain floor-7 sea water or nothing), no runtime/custom map tiles; greedy largest squares >= 152 tiles\n")
	isl := greedySquares(usedI, 19, 6, 40, nil)
	type scored struct {
		c                          cand
		r                          cand
		seaPct, voidPct            float64
		ringSea, ringVoid, ringUse float64
		cipWater, cipLand, cipNo   float64
		cipBlankPct                float64
		clear                      int
		town, harb, lab            named
		dt, dh, dl                 float64
		inCip                      bool
	}
	var sc []scored
	for _, c := range isl {
		r := grow(c, usedI)
		x0, y0, x1, y1 := c.tiles()
		s := scored{c: c, r: r}
		var nsea, nvoid, tot, cw, cl, cn, cb int
		for y := y0; y <= y1; y++ {
			for x := x0; x <= x1; x++ {
				j := idx(x, y)
				tot++
				if w.sea7[j] {
					nsea++
				} else if w.mask[j] == 0 {
					nvoid++
				}
				switch p := w.cip[7][j]; {
				case p == cipNone:
					cn++
				case p == cipBlank || p == 0:
					cb++
				case p == water:
					cw++
				default:
					cl++
				}
			}
		}
		s.seaPct, s.voidPct = pct(nsea, tot), pct(nvoid, tot)
		s.cipWater, s.cipLand, s.cipNo, s.cipBlankPct = pct(cw, tot), pct(cl, tot), pct(cn, tot), pct(cb, tot)
		var rs, rv, ru, rt int
		for y := y0 - 48; y <= y1+48; y++ {
			for x := x0 - 48; x <= x1+48; x++ {
				if x >= x0 && x <= x1 && y >= y0 && y <= y1 {
					continue
				}
				rt++
				if !inW(x, y) {
					rv++
					continue
				}
				j := idx(x, y)
				switch {
				case w.usedIsland(j):
					ru++
				case w.sea7[j]:
					rs++
				default:
					rv++
				}
			}
		}
		s.ringSea, s.ringVoid, s.ringUse = pct(rs, rt), pct(rv, rt), pct(ru, rt)
		s.clear = 1 << 30
		for cy := c.cy0; cy <= c.cy1; cy++ {
			for cx := c.cx0; cx <= c.cx1; cx++ {
				s.clear = min(s.clear, distI[cy*CW+cx])
			}
		}
		cxm, cym := (x0+x1)/2, (y0+y1)/2
		s.town, s.dt = nearestRect(w.towns, x0, y0, x1, y1)
		s.harb, s.dh = nearestRect(w.harb, x0, y0, x1, y1)
		s.lab, s.dl = nearest(labels, cxm, cym)
		s.inCip = x0 >= cipB[0] && x1 <= cipB[3] && y0 >= cipB[1] && y1 <= cipB[4]
		sc = append(sc, s)
	}
	for i, s := range sc {
		x0, y0, x1, y1 := s.c.tiles()
		rx0, ry0, rx1, ry1 := s.r.tiles()
		P("I%d: square %d,%d - %d,%d (%d tiles), max free rect %d,%d - %d,%d (%dx%d); inside: sea %.0f%% void %.0f%%; ring48: sea %.0f%% void %.0f%% used %.0f%%; clearance to nearest used tile ~%d tiles; CipSoft z7: water %.0f%% land %.0f%% blank %.0f%% no-data %.0f%% (inside CipSoft bounds: %v); nearest town %s %.0f; harbour NPC %s %.0f; nearest CipSoft label %s %.0f\n",
			i+1, x0, y0, x1, y1, x1-x0+1, rx0, ry0, rx1, ry1, rx1-rx0+1, ry1-ry0+1, s.seaPct, s.voidPct, s.ringSea, s.ringVoid, s.ringUse, (s.clear-1)*CS, s.cipWater, s.cipLand, s.cipBlankPct, s.cipNo, s.inCip, s.town.name, s.dt, s.harb.name, s.dh, s.lab.name, s.dl)
	}

	// ---------------------------------------------------------------- underground candidates
	P("\n## Underground candidates: free on floors 8-15 (main + runtime + custom maps)\n")
	ugc := greedySquares(usedU, 19, 4, 60, nil)
	distU := distTransform(usedU)
	type ugs struct {
		c, r           cand
		town           named
		dt             float64
		land, sea, vd  float64
		clear          int
	}
	var us []ugs
	for _, c := range ugc {
		x0, y0, x1, y1 := c.tiles()
		u := ugs{c: c, r: grow(c, usedU)}
		u.town, u.dt = nearestRect(w.towns, x0, y0, x1, y1)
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
		u.land, u.sea, u.vd = pct(l, t), pct(s, t), pct(v, t)
		u.clear = 1 << 30
		for cy := c.cy0; cy <= c.cy1; cy++ {
			for cx := c.cx0; cx <= c.cx1; cx++ {
				u.clear = min(u.clear, distU[cy*CW+cx])
			}
		}
		us = append(us, u)
	}
	sort.Slice(us, func(i, j int) bool { return us[i].dt < us[j].dt })
	for i, u := range us {
		x0, y0, x1, y1 := u.c.tiles()
		rx0, ry0, rx1, ry1 := u.r.tiles()
		P("U%d: square %d,%d - %d,%d (%d tiles), max free rect %d,%d - %d,%d (%dx%d); surface above: land %.0f%% sea %.0f%% void %.0f%%; nearest town %s %.0f tiles; clearance %d\n",
			i+1, x0, y0, x1, y1, x1-x0+1, rx0, ry0, rx1, ry1, rx1-rx0+1, ry1-ry0+1, u.land, u.sea, u.vd, u.town.name, u.dt, (u.clear-1)*CS)
	}
	// per town: nearest free underground square >= 160 tiles under LAND
	P("\n## Per town: nearest underground-free square (>=160 tiles, floors 8-15 empty) whose surface is mostly land\n")
	need := 20
	sqU := make([]int, CW*CH)
	for cy := 0; cy < CH; cy++ {
		for cx := 0; cx < CW; cx++ {
			i := cy*CW + cx
			if usedU[i] {
				continue
			}
			v := 1
			if cx > 0 && cy > 0 {
				v = 1 + min(sqU[i-1], sqU[i-CW], sqU[i-CW-1])
			}
			sqU[i] = v
		}
	}
	landCell := cellGrid(func(j int) bool { return w.mask[j]&0xFF != 0 && !(w.mask[j]&0xFF == 1<<7 && w.sea7[j]) })
	ps := make([]int, (CW+1)*(CH+1))
	for cy := 0; cy < CH; cy++ {
		for cx := 0; cx < CW; cx++ {
			v := 0
			if landCell[cy*CW+cx] {
				v = 1
			}
			ps[(cy+1)*(CW+1)+cx+1] = v + ps[cy*(CW+1)+cx+1] + ps[(cy+1)*(CW+1)+cx] - ps[cy*(CW+1)+cx]
		}
	}
	landSum := func(c cand) int {
		return ps[(c.cy1+1)*(CW+1)+c.cx1+1] - ps[c.cy0*(CW+1)+c.cx1+1] - ps[(c.cy1+1)*(CW+1)+c.cx0] + ps[c.cy0*(CW+1)+c.cx0]
	}
	for _, t := range w.towns {
		if !inW(t.x, t.y) {
			continue
		}
		best := -1.0
		var bc cand
		for i, v := range sqU {
			if v < need {
				continue
			}
			cx, cy := i%CW, i/CW
			c := cand{cx - need + 1, cy - need + 1, cx, cy, need}
			x0, y0, x1, y1 := c.tiles()
			d := rectDist(t.x, t.y, x0, y0, x1, y1)
			if best >= 0 && d >= best {
				continue
			}
			if landSum(c)*2 >= need*need {
				best, bc = d, c
			}
		}
		if best >= 0 {
			x0, y0, x1, y1 := bc.tiles()
			P("- %s (temple %d,%d): %d,%d - %d,%d, %.0f tiles from temple\n", t.name, t.x, t.y, x0, y0, x1, y1, best)
		} else {
			P("- %s: none\n", t.name)
		}
	}

	// CipSoft NPCs (real positions) underground inside our underground-free cells: real content we lack
	P("\n## CipSoft NPC positions on floors 8-15 where our map has no tile (real underground content missing)\n")
	for _, n := range w.cd.npcs {
		if n.z < 8 || !inW(n.x, n.y) {
			continue
		}
		if w.mask[idx(n.x, n.y)]&(1<<n.z) == 0 {
			P("- %s %d,%d,%d (%s)\n", n.name, n.x, n.y, n.z, w.cd.regionName(n.sub))
		}
	}
	P("\n## CipSoft NPC positions on floors 0-7 where our map has no tile\n")
	for _, n := range w.cd.npcs {
		if n.z >= 8 || !inW(n.x, n.y) {
			continue
		}
		if w.mask[idx(n.x, n.y)]&(1<<n.z) == 0 {
			P("- %s %d,%d,%d (%s)\n", n.name, n.x, n.y, n.z, w.cd.regionName(n.sub))
		}
	}

	// candidates image
	more := moreCandidates(w, usedI2, usedU2, P, labels, cipB, resCells, resSurf)
	ci := image.NewRGBA(anyImg.Bounds())
	copy(ci.Pix, anyImg.Pix)
	for _, b := range more {
		c := color.RGBA{255, 40, 40, 255}
		switch b.label[0] {
		case 'S':
			c = color.RGBA{0, 230, 255, 255}
		case 'T':
			c = color.RGBA{255, 255, 255, 255}
		case 'G':
			c = color.RGBA{60, 255, 60, 255}
		}
		rect(ci, b.x0-WX0, b.y0-WY0, b.x1-WX0, b.y1-WY0, c, 4)
		ty := b.y0 - WY0 + 8
		if b.label[0] == 'G' {
			ty = b.y1 - WY0 - 40
		}
		text(ci, b.x0-WX0+8, ty, b.label, 6, c)
	}
	savePNG(ci, "candidates.png")
	savePNG(half(ci), "candidates-half.png")
	_ = sc
	_ = us

	// coarse any-floor ASCII map, 1 char = 64x64 tiles, candidate labels overlaid
	P("\n## Any-floor overview, 1 char = 64x64 tiles (x from %d, y from %d). '#': surface land; 'o': underground below sea/void only; '~': plain sea, nothing else; '.': nothing on any floor; 'R': runtime/custom map\n", WX0, WY0)
	grid := make([][]byte, WH/64)
	for by := range grid {
		grid[by] = make([]byte, WW/64)
		for bx := range grid[by] {
			var land, under, sea, rt int
			for dy := 0; dy < 64; dy += 2 {
				for dx := 0; dx < 64; dx += 2 {
					j := (by*64+dy)*WW + bx*64 + dx
					mk := w.mask[j]
					switch {
					case w.rt[j] != 0 || w.cus[j] != 0:
						rt++
					case mk&0xFF != 0 && !(mk&0xFF == 1<<7 && w.sea7[j]):
						land++
					case mk&0xFF00 != 0:
						under++
					case mk != 0:
						sea++
					}
				}
			}
			ch := byte('.')
			switch {
			case rt > 40:
				ch = 'R'
			case land > 100:
				ch = '#'
			case under > 100:
				ch = 'o'
			case sea > 100:
				ch = '~'
			case land+under+rt > 0:
				ch = ','
			}
			grid[by][bx] = ch
		}
	}
	for _, b := range more {
		cx, cy := ((b.x0+b.x1)/2-WX0)/64, ((b.y0+b.y1)/2-WY0)/64
		if cy >= 0 && cy < len(grid) && cx >= 0 && cx+len(b.label) <= len(grid[0]) {
			copy(grid[cy][cx:], b.label)
		}
	}
	for by := range grid {
		P("%5d %s\n", WY0+by*64, string(grid[by]))
	}
	P("\n## Towns (temple)\n")
	for _, t := range w.towns {
		P("- %s %d,%d\n", t.name, t.x, t.y)
	}
	P("\n## Harbour NPCs used for distances\n")
	for _, h := range w.harb {
		P("- %s %d,%d\n", h.name, h.x, h.y)
	}
	os.WriteFile(filepath.Join(work, "analysis.txt"), []byte(rep.String()), 0o644)
	fmt.Println("done")
}

func pct(a, b int) float64 {
	if b == 0 {
		return 0
	}
	return float64(a) * 100 / float64(b)
}
