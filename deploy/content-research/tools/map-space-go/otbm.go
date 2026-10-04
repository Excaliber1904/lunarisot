package main

import (
	"bufio"
	"encoding/binary"
	"fmt"
	"os"
)

// tile value: bit15 exists, bits0-7 minimap colour (255 = none), bit8 has common (non-stack) items,
// bit9 house tile, bit10 pz
const (
	tExists = 1 << 15
	tCommon = 1 << 8
	tHouse  = 1 << 9
	tPZ     = 1 << 10
)

type chunk [256 * 256]uint16

type floorMap map[uint32]*chunk

type tmap struct {
	name      string
	floors    [16]floorMap
	count     [16]int
	minX      [16]int
	minY      [16]int
	maxX      [16]int
	maxY      [16]int
	towns     map[string][4]int // id-less: name -> x,y,z,townid
	waypoints map[string][3]int
	hdrW, hdrH int
}

func newTmap(name string) *tmap {
	m := &tmap{name: name, towns: map[string][4]int{}, waypoints: map[string][3]int{}}
	for z := 0; z < 16; z++ {
		m.floors[z] = floorMap{}
		m.minX[z], m.minY[z] = 1<<30, 1<<30
		m.maxX[z], m.maxY[z] = -1, -1
	}
	return m
}

func (m *tmap) get(x, y, z int) uint16 {
	if z < 0 || z > 15 || x < 0 || y < 0 {
		return 0
	}
	c := m.floors[z][uint32(x>>8)<<16|uint32(y>>8)]
	if c == nil {
		return 0
	}
	return c[(y&255)<<8|(x&255)]
}

func (m *tmap) ptr(x, y, z int) *uint16 {
	k := uint32(x>>8)<<16 | uint32(y>>8)
	c := m.floors[z][k]
	if c == nil {
		c = &chunk{}
		m.floors[z][k] = c
	}
	return &c[(y&255)<<8|(x&255)]
}

type otbmParser struct {
	r    *bufio.Reader
	buf  []byte
	m    *tmap
	apps map[uint16]appInfo
}

func (p *otbmParser) rb() byte {
	b, err := p.r.ReadByte()
	must(err)
	return b
}

func (p *otbmParser) props() byte {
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

func u16(b []byte, i int) int { return int(binary.LittleEndian.Uint16(b[i:])) }

type tctx struct {
	ax, ay, az int
	tile       *uint16
	inItem     bool
}

func (p *otbmParser) addItem(t *uint16, id uint16) {
	a := p.apps[id]
	if a.stack {
		if a.hasMap && a.color != 0 {
			*t = (*t &^ 0xFF) | uint16(a.color)
		}
	} else {
		*t |= tCommon
	}
}

func (p *otbmParser) node(ctx tctx) {
	typ := p.rb()
	term := p.props()
	d := p.buf
	child := ctx
	switch typ {
	case 4: // TILE_AREA
		child.ax, child.ay, child.az = u16(d, 0), u16(d, 2), int(d[4])
	case 5, 14: // TILE, HOUSETILE
		x, y, z := ctx.ax+int(d[0]), ctx.ay+int(d[1]), ctx.az
		t := p.m.ptr(x, y, z)
		*t = tExists | 0xFF
		m := p.m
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
		i := 2
		if typ == 14 {
			*t |= tHouse
			i += 4
		}
		for i < len(d) {
			attr := d[i]
			i++
			switch attr {
			case 3:
				if i+4 <= len(d) && d[i]&1 != 0 {
					*t |= tPZ
				}
				i += 4
			case 9:
				p.addItem(t, uint16(u16(d, i)))
				i += 2
			default:
				i = len(d)
			}
		}
		child.tile = t
	case 6: // ITEM
		if ctx.tile != nil && !ctx.inItem && len(d) >= 2 {
			p.addItem(ctx.tile, uint16(u16(d, 0)))
		}
		child.inItem = true
	case 13: // TOWN
		if len(d) >= 6 {
			id := int(binary.LittleEndian.Uint32(d))
			l := u16(d, 4)
			name := string(d[6 : 6+l])
			q := 6 + l
			p.m.towns[name] = [4]int{u16(d, q), u16(d, q+2), int(d[q+4]), id}
		}
	case 16: // WAYPOINT
		if len(d) >= 2 {
			l := u16(d, 0)
			name := string(d[2 : 2+l])
			q := 2 + l
			p.m.waypoints[name] = [3]int{u16(d, q), u16(d, q+2), int(d[q+4])}
		}
	case 0: // root
		if len(d) >= 8 {
			p.m.hdrW, p.m.hdrH = u16(d, 4), u16(d, 6)
		}
	}
	for term == 0xFE {
		p.node(child)
		term = p.rb()
	}
	if term != 0xFF {
		panic(fmt.Sprintf("bad node end %x", term))
	}
}

func loadOTBM(path string, apps map[uint16]appInfo) *tmap {
	f, err := os.Open(path)
	must(err)
	defer f.Close()
	r := bufio.NewReaderSize(f, 1<<20)
	// 4-byte identifier then 0xFE root
	var id [4]byte
	_, err = r.Read(id[:])
	must(err)
	p := &otbmParser{r: r, m: newTmap(path), apps: apps}
	if b := p.rb(); b != 0xFE {
		panic("no root node")
	}
	p.node(tctx{})
	return p.m
}
