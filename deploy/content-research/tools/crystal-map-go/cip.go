package main

import (
	"fmt"
	"math"
	"os"
	"sort"
	"strings"
)

// CipSoft 15.11 client map data (minimap floors 0-7, area masks, NPC positions)
const (
	CX0, CY0 = 31872, 30976
	CWd, CHt = 2144, 2048
	waterCol = 51
	cipBlnk  = 254
)

func cin(x, y int) bool { return x >= CX0 && y >= CY0 && x < CX0+CWd && y < CY0+CHt }
func cj(x, y int) int   { return (y-CY0)*CWd + (x - CX0) }

type cipAll struct {
	mm     [8][]uint8
	cd     *cipData
	par    map[int]int
	area   []int16
	npcByZ [16][]cipNpc
	labels []named
}

type named struct {
	name string
	x, y int
}

func loadCipAll() *cipAll {
	c := &cipAll{cd: loadCipData(true)}
	c.par = c.cd.parents()
	for z := 0; z < 8; z++ {
		c.mm[z] = make([]uint8, CWd*CHt)
		for i := range c.mm[z] {
			c.mm[z][i] = cipBlnk
		}
	}
	for _, f := range listMM() {
		if f.scale != 32 || f.z > 7 {
			continue
		}
		raw, err := os.ReadFile(f.path)
		must(err)
		o, err := decodeCip(raw)
		must(err)
		bi, err := parseBMP(o)
		must(err)
		ox, oy := f.bx*32, f.by*32
		for py := 0; py < bi.h; py++ {
			for px := 0; px < bi.w; px++ {
				x, y := ox+px, oy+py
				if !cin(x, y) {
					continue
				}
				col := bi.pixel(o, px, py)
				p := uint8(cipBlnk)
				if col.A != 0 {
					p = rgbToPal(col)
				}
				c.mm[f.z][cj(x, y)] = p
			}
		}
	}
	c.area = make([]int16, CWd*CHt)
	var subs []*cipSub
	for _, s := range c.cd.subs {
		if s.mask != nil {
			subs = append(subs, s)
		}
	}
	cnt := func(s *cipSub) int {
		n := 0
		for _, b := range s.mask {
			if b {
				n++
			}
		}
		return n
	}
	sort.Slice(subs, func(i, j int) bool { return cnt(subs[i]) > cnt(subs[j]) })
	for _, s := range subs {
		for py := 0; py < s.h; py++ {
			for px := 0; px < s.w; px++ {
				if s.mask[py*s.w+px] {
					x, y := s.x+px, s.y+py
					if cin(x, y) {
						c.area[cj(x, y)] = int16(s.id)
					}
				}
			}
		}
	}
	for _, n := range c.cd.npcs {
		if n.z >= 0 && n.z < 16 {
			c.npcByZ[n.z] = append(c.npcByZ[n.z], n)
		}
	}
	for _, a := range c.cd.areas {
		if a.pos[0] > 0 {
			c.labels = append(c.labels, named{c.areaName(a.id), a.pos[0], a.pos[1]})
		}
	}
	return c
}

// region (type 1) -> children (type 2) via field 4; subarea mask id == area id (from G-work dat2.go)
func (cd *cipData) parents() map[int]int {
	par := map[int]int{}
	for _, a := range cd.areas {
		if a.typ == 1 {
			for _, c := range a.subs {
				par[c] = a.id
			}
		}
	}
	return par
}

func (c *cipAll) areaName(aid int) string {
	a := c.cd.areas[aid]
	if a == nil {
		return "?"
	}
	if a.typ == 1 {
		return a.name
	}
	if r := c.cd.areas[c.par[aid]]; r != nil {
		return r.name + " / " + a.name
	}
	return a.name
}

func (c *cipAll) areaByName(n string) int {
	for id, a := range c.cd.areas {
		if strings.EqualFold(a.name, n) {
			return id
		}
	}
	return 0
}

// name returns a label for a position: nearest CipSoft NPC area on the same floor (<=40 tiles),
// else the floor-7 area mask under it, else the nearest area label (<=250 tiles).
func (c *cipAll) name(x, y, z int) (string, string) {
	best := math.MaxFloat64
	var bn *cipNpc
	if z >= 0 && z < 16 {
		for i := range c.npcByZ[z] {
			n := &c.npcByZ[z][i]
			d := math.Hypot(float64(n.x-x), float64(n.y-y))
			if d < best {
				best, bn = d, n
			}
		}
	}
	if bn != nil && best <= 40 && c.cd.areas[bn.sub] != nil {
		return c.areaName(bn.sub), fmt.Sprintf("NPC %s %.0f", bn.name, best)
	}
	if cin(x, y) {
		if a := c.area[cj(x, y)]; a != 0 {
			return c.areaName(int(a)), "mask"
		}
	}
	bl := math.MaxFloat64
	var lb named
	for _, l := range c.labels {
		d := math.Hypot(float64(l.x-x), float64(l.y-y))
		if d < bl {
			bl, lb = d, l
		}
	}
	if bl <= 250 {
		return "near " + lb.name, fmt.Sprintf("label %.0f", bl)
	}
	return "outside CipSoft data", ""
}

// cipLand reports CipSoft minimap: 0 no data/blank, 1 water, 2 land/painted
func (c *cipAll) cip(x, y, z int) int {
	if z < 0 || z > 7 || !cin(x, y) {
		return 0
	}
	v := c.mm[z][cj(x, y)]
	if v == cipBlnk {
		return 0
	}
	if v == waterCol {
		return 1
	}
	return 2
}
