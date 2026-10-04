package main

// Full streaming OTBM reader (research only). Keeps per tile: ground id, a commutative hash of all
// top-level item ids, flags and the minimap colour. Counts every item id (nested included), house tiles,
// towns, waypoints and items with action/unique ids or teleport destinations.

import (
	"bufio"
	"encoding/binary"
	"fmt"
	"os"
)

type fchunk struct {
	g [65536]uint16
	h [65536]uint32
	n [65536]uint32 // hash of name-normalised ids (variants with the same items.xml name count as equal)
	f [65536]uint8
	c [65536]uint8
}

const (
	fE      = 1
	fH      = 2
	fPZ     = 4
	fCommon = 8
	fMark   = 16
	fZone   = 32
	fUnpass = 64
)

type town struct {
	name    string
	x, y, z int
}

type special struct {
	x, y, z    int
	id         uint16
	aid, uid   int
	tx, ty, tz int
}

type fmap struct {
	name                                  string
	ver, w, h, imaj, imin                 uint32
	desc                                  []string
	monFile, npcFile, houseFile, zoneFile string
	floors                                [16]map[uint32]*fchunk
	count                                 [16]int
	minX, minY, maxX, maxY                [16]int
	ids                                   []int64
	idFirst                               map[uint16][3]int
	houseTiles                            map[uint32]int
	houseFirst                            map[uint32][3]int
	towns                                 map[int]town
	waypoints                             map[string][3]int
	specials                              []special
	nodes, items, attrStops               int
	// optional hook: called for each tile accepted by hookFilter with all top-level item ids
	hookFilter func(x, y, z int) bool
	hook       func(x, y, z int, items []uint16)
}

func newFmap(name string) *fmap {
	m := &fmap{name: name, ids: make([]int64, 65536), idFirst: map[uint16][3]int{}, houseTiles: map[uint32]int{}, houseFirst: map[uint32][3]int{}, towns: map[int]town{}, waypoints: map[string][3]int{}}
	for z := 0; z < 16; z++ {
		m.floors[z] = map[uint32]*fchunk{}
		m.minX[z], m.minY[z] = 1<<30, 1<<30
		m.maxX[z], m.maxY[z] = -1, -1
	}
	return m
}

func ckey(x, y int) uint32 { return uint32(x>>8)<<16 | uint32(y>>8) }
func cidx(x, y int) int    { return (y&255)<<8 | (x & 255) }

func (m *fmap) chunk(x, y, z int) *fchunk {
	if z < 0 || z > 15 || x < 0 || y < 0 {
		return nil
	}
	return m.floors[z][ckey(x, y)]
}

func (m *fmap) flags(x, y, z int) uint8 {
	c := m.chunk(x, y, z)
	if c == nil {
		return 0
	}
	return c.f[cidx(x, y)]
}

func (m *fmap) has(x, y, z int) bool { return m.flags(x, y, z)&fE != 0 }

func (m *fmap) tile(x, y, z int) (g uint16, h uint32, f, col uint8) {
	c := m.chunk(x, y, z)
	if c == nil {
		return 0, 0, 0, 255
	}
	i := cidx(x, y)
	return c.g[i], c.h[i], c.f[i], c.c[i]
}

func (m *fmap) mark(x, y, z int) {
	if c := m.chunk(x, y, z); c != nil {
		c.f[cidx(x, y)] |= fMark
	}
}

var canon []uint16

func (m *fmap) hn(x, y, z int) uint32 {
	c := m.chunk(x, y, z)
	if c == nil {
		return 0
	}
	return c.n[cidx(x, y)]
}

func mix(id uint16) uint32 {
	h := uint32(id)*0x9E3779B1 + 0x7F4A7C15
	h ^= h >> 15
	h *= 0x85EBCA77
	h ^= h >> 13
	return h
}

type fparser struct {
	r    *bufio.Reader
	buf  []byte
	m    *fmap
	apps map[uint16]appInfo
	// current tile
	tx, ty, tz int
	tItems     []uint16
	tFlags     uint8
	inTile     bool
}

func (p *fparser) rb() byte {
	b, err := p.r.ReadByte()
	must(err)
	return b
}

func (p *fparser) props() byte {
	p.buf = p.buf[:0]
	for {
		b := p.rb()
		switch b {
		case 0xFD:
			p.buf = append(p.buf, p.rb())
		case 0xFE, 0xFF:
			return b
		default:
			p.buf = append(p.buf, b)
		}
	}
}

func le16(b []byte, i int) int { return int(binary.LittleEndian.Uint16(b[i:])) }

// readItemAttrs parses the attribute list after an item id (lenient: stops on unknown attributes)
func (p *fparser) readItemAttrs(d []byte, i int, id uint16, x, y, z int) {
	var s special
	found := false
	str := func() bool {
		if i+2 > len(d) {
			return false
		}
		l := le16(d, i)
		i += 2 + l
		return i <= len(d)
	}
	for i < len(d) {
		a := d[i]
		i++
		ok := true
		switch a {
		case 4:
			s.aid = le16(d, i)
			i += 2
			found = true
		case 5:
			s.uid = le16(d, i)
			i += 2
			found = true
		case 8:
			s.tx, s.ty, s.tz = le16(d, i), le16(d, i+2), int(d[i+4])
			i += 5
			found = true
		case 6, 7, 19, 24, 25, 26, 34:
			ok = str()
		case 10, 22:
			i += 2
		case 12, 14, 15, 17, 33, 32:
			i++
		case 16, 18, 20, 21, 23, 27, 28, 29, 30, 31:
			i += 4
		default:
			ok = false
		}
		if !ok || i > len(d) {
			p.m.attrStops++
			break
		}
	}
	if found {
		s.x, s.y, s.z, s.id = x, y, z, id
		p.m.specials = append(p.m.specials, s)
	}
}

func (p *fparser) countID(id uint16, x, y, z int) {
	if p.m.ids[id] == 0 {
		p.m.idFirst[id] = [3]int{x, y, z}
	}
	p.m.ids[id]++
	p.m.items++
}

type fctx struct {
	ax, ay, az int
	itemDepth  int // -1 not in item
}

func (p *fparser) finishTile() {
	m := p.m
	x, y, z := p.tx, p.ty, p.tz
	k := ckey(x, y)
	c := m.floors[z][k]
	if c == nil {
		c = &fchunk{}
		m.floors[z][k] = c
	}
	i := cidx(x, y)
	var g uint16
	var h, hn uint32
	col := uint8(255)
	f := p.tFlags | fE
	for _, id := range p.tItems {
		a := p.apps[id]
		if a.ground && g == 0 {
			g = id
		}
		h += mix(id)
		if canon != nil {
			hn += mix(canon[id])
		} else {
			hn += mix(id)
		}
		if a.stack {
			if a.hasMap && a.color != 0 {
				col = a.color
			}
		} else {
			f |= fCommon
		}
		if a.unpass {
			f |= fUnpass
		}
	}
	if c.f[i]&fE == 0 {
		m.count[z]++
		if x < m.minX[z] {
			m.minX[z] = x
		}
		if y < m.minY[z] {
			m.minY[z] = y
		}
		if x > m.maxX[z] {
			m.maxX[z] = x
		}
		if y > m.maxY[z] {
			m.maxY[z] = y
		}
	}
	c.g[i], c.h[i], c.f[i], c.c[i], c.n[i] = g, h, f, col, hn
	if m.hook != nil && m.hookFilter(x, y, z) {
		cp := append([]uint16(nil), p.tItems...)
		m.hook(x, y, z, cp)
	}
}

func (p *fparser) node(ctx fctx) {
	typ := p.rb()
	term := p.props()
	d := p.buf
	p.m.nodes++
	child := ctx
	tileNode := false
	switch typ {
	case 0, 1: // root: version, w, h, items major, minor
		if len(d) >= 16 {
			p.m.ver = binary.LittleEndian.Uint32(d)
			p.m.w, p.m.h = uint32(le16(d, 4)), uint32(le16(d, 6))
			p.m.imaj = binary.LittleEndian.Uint32(d[8:])
			p.m.imin = binary.LittleEndian.Uint32(d[12:])
		}
	case 2: // map data attributes
		for i := 0; i < len(d); {
			a := d[i]
			i++
			if i+2 > len(d) {
				break
			}
			l := le16(d, i)
			s := string(d[i+2 : i+2+l])
			i += 2 + l
			switch a {
			case 1:
				p.m.desc = append(p.m.desc, s)
			case 11:
				p.m.monFile = s
			case 13:
				p.m.houseFile = s
			case 23:
				p.m.npcFile = s
			case 24:
				p.m.zoneFile = s
			default:
				p.m.desc = append(p.m.desc, fmt.Sprintf("attr%d=%s", a, s))
			}
		}
	case 4: // tile area
		child.ax, child.ay, child.az = le16(d, 0), le16(d, 2), int(d[4])
	case 5, 14: // tile, house tile
		x, y, z := ctx.ax+int(d[0]), ctx.ay+int(d[1]), ctx.az
		p.tx, p.ty, p.tz = x, y, z
		p.tItems = p.tItems[:0]
		p.tFlags = 0
		p.inTile = true
		tileNode = true
		i := 2
		if typ == 14 {
			hid := binary.LittleEndian.Uint32(d[2:])
			if p.m.houseTiles[hid] == 0 {
				p.m.houseFirst[hid] = [3]int{x, y, z}
			}
			p.m.houseTiles[hid]++
			p.tFlags |= fH
			i += 4
		}
		for i < len(d) {
			attr := d[i]
			i++
			switch attr {
			case 3:
				if i+4 <= len(d) && d[i]&1 != 0 {
					p.tFlags |= fPZ
				}
				i += 4
			case 9:
				id := uint16(le16(d, i))
				p.countID(id, x, y, z)
				p.tItems = append(p.tItems, id)
				i += 2
			default:
				i = len(d)
			}
		}
		child.itemDepth = 0
	case 6: // item
		if len(d) >= 2 {
			id := uint16(le16(d, 0))
			p.countID(id, p.tx, p.ty, p.tz)
			if p.inTile && ctx.itemDepth == 0 {
				p.tItems = append(p.tItems, id)
			}
			p.readItemAttrs(d, 2, id, p.tx, p.ty, p.tz)
		}
		child.itemDepth = ctx.itemDepth + 1
	case 19: // tile zone
		p.tFlags |= fZone
	case 13: // town
		if len(d) >= 6 {
			id := int(binary.LittleEndian.Uint32(d))
			l := le16(d, 4)
			name := string(d[6 : 6+l])
			q := 6 + l
			p.m.towns[id] = town{name, le16(d, q), le16(d, q+2), int(d[q+4])}
		}
	case 16: // waypoint
		if len(d) >= 2 {
			l := le16(d, 0)
			name := string(d[2 : 2+l])
			q := 2 + l
			p.m.waypoints[name] = [3]int{le16(d, q), le16(d, q+2), int(d[q+4])}
		}
	}
	for term == 0xFE {
		p.node(child)
		term = p.rb()
	}
	if term != 0xFF {
		panic(fmt.Sprintf("bad node end %x", term))
	}
	if tileNode {
		p.finishTile()
		p.inTile = false
	}
}

func loadFull(path string, apps map[uint16]appInfo, prep func(m *fmap)) *fmap {
	f, err := os.Open(path)
	must(err)
	defer f.Close()
	r := bufio.NewReaderSize(f, 4<<20)
	var id [4]byte
	_, err = r.Read(id[:])
	must(err)
	m := newFmap(path)
	if prep != nil {
		prep(m)
	}
	p := &fparser{r: r, m: m, apps: apps}
	if b := p.rb(); b != 0xFE {
		panic("no root node")
	}
	p.node(fctx{itemDepth: -1})
	return m
}

func (m *fmap) total() int {
	t := 0
	for z := 0; z < 16; z++ {
		t += m.count[z]
	}
	return t
}

// forEach calls fn for every existing tile
func (m *fmap) forEach(fn func(x, y, z int, c *fchunk, i int)) {
	for z := 0; z < 16; z++ {
		for k, c := range m.floors[z] {
			cx, cy := int(k>>16)*256, int(k&0xFFFF)*256
			for i := 0; i < 65536; i++ {
				if c.f[i]&fE != 0 {
					fn(cx+(i&255), cy+(i>>8), z, c, i)
				}
			}
		}
	}
}
