// minimapgen: the Lunaris Client's static minimap, made from our own server map (client chat 2, 2026-10-07; the owner's
// decision: the whole map on every floor from a character's first login, like RubinOT's client, drawn from our own
// map so that it matches the game; staff rooms and areas not yet open stay off it).
//
//	cd tools\minimapgen && ..\go\bin\go.exe build -o minimapgen.exe .   (GOPROXY=off: its one library is in tools\gopath)
//	minimapgen.exe <world dir> <datapack dir> <client assets dir> <hidden areas file> <out dir>
//	(e.g. server\data-otservbr-global\world server\data-otservbr-global client\assets deploy\ltc\minimap\hidden-areas.tsv
//	logs\minimap)
//
// It reads the main map and the custom maps Canary loads (world/custom, the same rules as tools/mapaudit: a custom
// map's square replaces the main map's), gives every square the colour the Lunaris Client gives a square it has seen
// (CipSoft's automap rule, tileColour: the topmost thing with an automap colour in the order the client draws them,
// ground, borders, bottom things, plain items lying there, top things; our client does the same since
// deploy/ltc/cxx/c11-minimap-static-under-seen.diff, where OTClient 4.1 left the plain items out), leaves out the hidden
// areas, and writes CipSoft's static map format, which the client draws by file name (OTClient's
// src/client/satellitemap.cpp):
//
//	minimap-32-<x/32>-<y/32>-<z>-<sha256>.bmp.lzma  512 x 512 squares, one pixel a square
//	minimap-64-...                                  1024 x 1024 squares, 2 x 2 squares a pixel (for zooming out)
//
// Each file is a 32-byte header (zeros, then 70 0A FA 80 40 and the length of what follows as a varint), then an
// LZMA-alone stream of a 512 x 512, 32-bit BMP whose transparent pixels are squares with nothing to draw. The chunks
// lie on CipSoft's own grid (origin 31872, 30976). manifest.tsv lists them. The same map always gives the same files.
//
// Modes (environment variables):
//
//	AT=x,y,z;...         print these squares' colours and items, then exit
//	ASCII=x1,y1,x2,y2,z  print that box of one floor as letters, then exit (' ' no square, '.' no colour)
//	COMPARE=1            also compare floors 0-7 with CipSoft's 15.11 minimap files in the assets dir
//	INSPECT=1            print what CipSoft's minimap files hold (their format and colours), then exit
//	ITEMS=id,...         print how the client stacks these items and their automap colours, then exit
package main

import (
	"bufio"
	"bytes"
	"crypto/sha256"
	"encoding/binary"
	"encoding/json"
	"errors"
	"fmt"
	"image"
	"image/color"
	"image/png"
	"io"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"

	"github.com/ulikunitz/xz/lzma"
)

// CipSoft's grid: their static map files start at these squares
const (
	gridX = 31872
	gridY = 30976
)

// water: the automap colour of the sea (51, 102, 153)
const water = 51

// ---------------------------------------------------------------- protobuf (the client's appearances)

func readVarint(b []byte, i int) (uint64, int, error) {
	var v uint64
	for shift := uint(0); shift < 64; shift += 7 {
		if i >= len(b) {
			return 0, i, errors.New("truncated varint")
		}
		c := b[i]
		i++
		v |= uint64(c&0x7F) << shift
		if c < 0x80 {
			return v, i, nil
		}
	}
	return 0, i, errors.New("varint overflow")
}

func fields(b []byte, fn func(num, wire int, v uint64, data []byte)) {
	for i := 0; i < len(b); {
		k, n, err := readVarint(b, i)
		if err != nil {
			return
		}
		i = n
		num, wire := int(k>>3), int(k&7)
		switch wire {
		case 0:
			v, n, err := readVarint(b, i)
			if err != nil {
				return
			}
			i = n
			fn(num, wire, v, nil)
		case 2:
			l, n, err := readVarint(b, i)
			if err != nil || n+int(l) > len(b) {
				return
			}
			fn(num, wire, 0, b[n:n+int(l)])
			i = n + int(l)
		case 5:
			i += 4
		case 1:
			i += 8
		default:
			return
		}
	}
}

// obj: how the client stacks an object (OTClient's Thing::getStackPriority: 0 ground, 1 ground border, 2 bottom,
// 3 top, 5 a plain item) and its automap colour (0 = none)
type obj struct {
	prio  int8
	color uint8
}

var objs = map[uint16]obj{}

// loadAppearances reads every object of the client's appearances (catalog-content.json's "appearances" files), with
// the flags as OTClient's ThingType::applyAppearanceFlags reads them: bank (1) = ground, clip (2, true) = ground
// border, bottom (3) and top (4) by presence, automap (30) = its colour (field 1).
func loadAppearances(assets string) {
	raw, err := os.ReadFile(filepath.Join(assets, "catalog-content.json"))
	must(err)
	var catalog []struct{ Type, File string }
	must(json.Unmarshal(raw, &catalog))
	for _, e := range catalog {
		if e.Type != "appearances" {
			continue
		}
		app, err := os.ReadFile(filepath.Join(assets, e.File))
		must(err)
		fields(app, func(num, wire int, _ uint64, data []byte) {
			if num != 1 || wire != 2 { // Appearances.object
				return
			}
			var id uint64
			ground, clip, bottom, top := false, false, false, false
			var color uint64
			fields(data, func(n2, w2 int, v2 uint64, d2 []byte) {
				if n2 == 1 && w2 == 0 {
					id = v2
				}
				if n2 == 3 && w2 == 2 { // flags
					fields(d2, func(n3, w3 int, v3 uint64, d3 []byte) {
						switch {
						case n3 == 1 && w3 == 2:
							ground = true
						case n3 == 2 && w3 == 0:
							clip = v3 != 0
						case n3 == 3:
							bottom = true
						case n3 == 4:
							top = true
						case n3 == 30 && w3 == 2:
							fields(d3, func(n4, w4 int, v4 uint64, _ []byte) {
								if n4 == 1 && w4 == 0 {
									color = v4
								}
							})
						}
					})
				}
			})
			o := obj{prio: 5}
			switch {
			case ground:
				o.prio = 0
			case clip:
				o.prio = 1
			case bottom:
				o.prio = 2
			case top:
				o.prio = 3
			}
			if color > 0 && color < 216 { // OTClient's Color::from8bit draws 0 and 216+ as nothing
				o.color = uint8(color)
			}
			objs[uint16(id)] = o
		})
	}
}

// tileColour: the minimap colour of a square with these items (in the map file's order), as CipSoft's automap gives it:
// of the things on the square, the topmost with an automap colour, in the order the client draws them: the ground,
// its borders, the bottom things, the items lying there, the top things. Within a kind the later one lies on top (Canary
// keeps a square's first ground only, and its other things in the file's order, sorted by kind). Measured against
// CipSoft's own 15.11 minimap files (floors 0-7, COMPARE=1): leaving the lying items out (OTClient 4.1's rule) matched
// 87.83% of the squares, counting them between the bottom and the top things 88.67% (fences and railings red as walls,
// not the floor's grey); the rest are places where our map differs from 15.11's. The client's own rule for a square it
// sees is made the same (deploy/ltc/cxx/c11-minimap-static-under-seen.diff).
func tileColour(ids []uint16) uint8 { return colourOf(ids, true) }

// colourOf: tileColour, or with lying = false OTClient 4.1's own rule (the lying items left out; LYING mode)
func colourOf(ids []uint16, lying bool) uint8 {
	groundSeen := false
	var groundColour, best uint8
	bestRank := -1
	for _, id := range ids {
		o, ok := objs[id]
		if !ok {
			continue
		}
		if o.prio == 0 {
			if !groundSeen {
				groundSeen = true
				groundColour = o.color
			}
			continue
		}
		// ranks: border 2, bottom 4, a lying item 5, top 6
		rank := int(o.prio) * 2
		if o.prio == 5 {
			if !lying {
				continue
			}
			rank = 5
		}
		if o.color != 0 && rank >= bestRank {
			bestRank, best = rank, o.color
		}
	}
	if bestRank >= 0 {
		return best
	}
	return groundColour
}

// ---------------------------------------------------------------- squares (64 x 64 blocks a floor)

type block struct {
	colour [4096]uint8
	exists [4096]bool
}

type store map[uint64]*block

func key(x, y, z int) (uint64, int) {
	return uint64(z)<<40 | uint64(y>>6)<<20 | uint64(x>>6), (y&63)<<6 | (x & 63)
}

func (s store) set(x, y, z int, c uint8) {
	k, i := key(x, y, z)
	b := s[k]
	if b == nil {
		b = &block{}
		s[k] = b
	}
	b.colour[i] = c
	b.exists[i] = true
}

func (s store) get(x, y, z int) (uint8, bool) {
	k, i := key(x, y, z)
	if b := s[k]; b != nil {
		return b.colour[i], b.exists[i]
	}
	return 0, false
}

// ---------------------------------------------------------------- OTBM

const (
	nodeStart = 0xFE
	nodeEnd   = 0xFF
	escape    = 0xFD
)

type pos struct{ x, y, z int }

func (p pos) String() string { return fmt.Sprintf("%d,%d,%d", p.x, p.y, p.z) }

type mapFile struct {
	file   string
	buf    []byte
	tiles  store
	count  int
	header map[int]string
	keep   map[pos][]uint16 // AT: the items of these squares
}

func readU16(b []byte, i int) int { return int(binary.LittleEndian.Uint16(b[i:])) }

// node reads one node and its children; on a tile, items collects the tile's own items (not what is inside them)
func (m *mapFile) node(p int, ax, ay, az int, items *[]uint16) int {
	p++
	typ := m.buf[p]
	p++
	var data []byte
	for {
		b := m.buf[p]
		if b == escape {
			data = append(data, m.buf[p+1])
			p += 2
			continue
		}
		if b == nodeStart || b == nodeEnd {
			break
		}
		data = append(data, b)
		p++
	}
	var mine []uint16
	var at pos
	tile := false
	switch typ {
	case 2: // MAP_DATA: header attributes, each a byte and a u16-long string
		for i := 0; i+3 <= len(data); {
			attr, l := int(data[i]), readU16(data, i+1)
			if i+3+l > len(data) {
				break
			}
			m.header[attr] = string(data[i+3 : i+3+l])
			i += 3 + l
		}
	case 4: // TILE_AREA
		ax, ay, az = readU16(data, 0), readU16(data, 2), int(data[4])
	case 5, 14: // TILE, HOUSETILE
		tile = true
		at = pos{ax + int(data[0]), ay + int(data[1]), az}
		i := 2
		if typ == 14 {
			i += 4 // the house id
		}
		for i < len(data) {
			attr := data[i]
			i++
			switch attr {
			case 3: // tile flags
				i += 4
			case 9: // an item by its id (the ground, as the map editor writes it)
				mine = append(mine, uint16(readU16(data, i)))
				i += 2
			default:
				i = len(data)
			}
		}
	case 6: // ITEM: on a tile, one of its items (its own children are what is inside it)
		if items != nil && len(data) >= 2 {
			*items = append(*items, uint16(readU16(data, 0)))
		}
	}
	for m.buf[p] == nodeStart {
		if tile {
			p = m.node(p, ax, ay, az, &mine)
		} else {
			p = m.node(p, ax, ay, az, nil)
		}
	}
	if m.buf[p] != nodeEnd {
		panic(fmt.Sprintf("%s: expected a node end at %d", m.file, p))
	}
	if tile {
		m.count++
		m.tiles.set(at.x, at.y, at.z, tileColour(mine))
		if _, ok := m.keep[at]; ok {
			m.keep[at] = mine
		}
	}
	return p + 1
}

func loadMap(file string, keep map[pos][]uint16) *mapFile {
	buf, err := os.ReadFile(file)
	must(err)
	m := &mapFile{file: file, buf: buf, tiles: store{}, header: map[int]string{}, keep: keep}
	m.node(4, 0, 0, 0, nil)
	m.buf = nil
	return m
}

// ---------------------------------------------------------------- custom maps (tools/mapaudit's rules)

var (
	reToggle  = regexp.MustCompile(`(?m)^\s*toggleMapCustom\s*=\s*(true|false)\b`)
	reMapName = regexp.MustCompile(`(?m)^\s*mapName\s*=\s*"([^"]+)"`)
)

// customMaps: the world/custom maps Canary loads (Game::loadCustomMaps): toggleMapCustom on (config.lua beside the
// datapack, else config.lua.dist; MAPCUSTOM=0/1 overrides), name order, at most 50, no '#' names, not the main map's
func customMaps(world, datapack string) (files []string, why string, mainName string) {
	server := filepath.Dir(filepath.Clean(datapack))
	on, mainName, why := false, "otservbr", "no config.lua found"
	for _, name := range []string{"config.lua", "config.lua.dist"} {
		raw, err := os.ReadFile(filepath.Join(server, name))
		if err != nil {
			continue
		}
		if m := reMapName.FindSubmatch(raw); m != nil {
			mainName = string(m[1])
		}
		if m := reToggle.FindSubmatch(raw); m != nil {
			on, why = string(m[1]) == "true", name
		}
		break
	}
	if v := os.Getenv("MAPCUSTOM"); v != "" {
		on, why = v == "1" || strings.EqualFold(v, "true"), "MAPCUSTOM="+v
	}
	if !on {
		return nil, why, mainName
	}
	entries, _ := os.ReadDir(filepath.Join(world, "custom"))
	for _, e := range entries {
		name := strings.TrimSuffix(e.Name(), ".otbm")
		if e.IsDir() || filepath.Ext(e.Name()) != ".otbm" || strings.HasPrefix(name, "#") || name == mainName {
			continue
		}
		if len(files) == 50 {
			break
		}
		files = append(files, filepath.Join(world, "custom", e.Name()))
	}
	return files, why, mainName
}

// ---------------------------------------------------------------- hidden areas

type area struct {
	x1, y1, x2, y2, z1, z2 int
	paint                  uint8 // 0: nothing is drawn there; else every square of the map there takes this colour
	why                    string
}

// hidden-areas.tsv: x1 y1 x2 y2 z1 z2 paint why (tabs or spaces); paint is "-" (nothing drawn) or an automap colour
// (1-215) that every square of the map in the box takes, so that a closed area looks like the rock around it and
// gives away no rooms; '#' starts a comment line
func loadHidden(file string) []area {
	raw, err := os.ReadFile(file)
	must(err)
	var out []area
	for n, line := range strings.Split(string(raw), "\n") {
		line = strings.TrimSpace(line)
		if line == "" || strings.HasPrefix(line, "#") {
			continue
		}
		f := strings.Fields(line)
		if f[0] == "map" { // (a custom map's line: loadMapRules)
			continue
		}
		if len(f) < 8 {
			panic(fmt.Sprintf("%s:%d: x1 y1 x2 y2 z1 z2 paint why", file, n+1))
		}
		v := make([]int, 6)
		for i := range v {
			x, err := strconv.Atoi(f[i])
			if err != nil {
				panic(fmt.Sprintf("%s:%d: %q is not a number", file, n+1, f[i]))
			}
			v[i] = x
		}
		if v[0] > v[2] || v[1] > v[3] || v[4] > v[5] || v[4] < 0 || v[5] > 15 {
			panic(fmt.Sprintf("%s:%d: the box is the wrong way round or off the floors 0-15", file, n+1))
		}
		paint := 0
		if f[6] != "-" {
			p, err := strconv.Atoi(f[6])
			if err != nil || p < 1 || p > 215 {
				panic(fmt.Sprintf("%s:%d: paint is - or a colour 1-215, not %q", file, n+1, f[6]))
			}
			paint = p
		}
		out = append(out, area{v[0], v[1], v[2], v[3], v[4], v[5], uint8(paint), strings.Join(f[7:], " ")})
	}
	return out
}

// the list's "map <file> shown|hidden <why>" lines: what the minimap does with each custom map ("hidden": its squares are
// left out, the main map's stay where it changes them)
func loadMapRules(file string) map[string]string {
	raw, err := os.ReadFile(file)
	must(err)
	rules := map[string]string{}
	for n, line := range strings.Split(string(raw), "\n") {
		f := strings.Fields(strings.TrimSpace(line))
		if len(f) == 0 || f[0] != "map" {
			continue
		}
		if len(f) < 4 || (f[2] != "shown" && f[2] != "hidden") {
			panic(fmt.Sprintf("%s:%d: map <file> shown|hidden <why>", file, n+1))
		}
		rules[f[1]] = f[2]
	}
	return rules
}

// ---------------------------------------------------------------- CipSoft's static map files

// the container: 32 bytes (zeros, then the marker and the length of the rest as a varint), then the LZMA stream
func wrap(stream []byte) []byte {
	tail := []byte{0x70, 0x0A, 0xFA, 0x80, 0x40}
	for v := uint64(len(stream)); ; {
		c := byte(v & 0x7F)
		v >>= 7
		if v != 0 {
			tail = append(tail, c|0x80)
			continue
		}
		tail = append(tail, c)
		break
	}
	hdr := make([]byte, 32)
	copy(hdr[32-len(tail):], tail)
	return append(hdr, stream...)
}

// unwrap: the BMP inside one of CipSoft's files (the size field after the LZMA properties is not the BMP's size in
// theirs: OTClient sets it to "unknown", and so does this)
func unwrap(raw []byte) ([]byte, error) {
	i := 0
	for i < len(raw) && raw[i] == 0 {
		i++
	}
	if i+5 > len(raw) || !bytes.Equal(raw[i:i+4], []byte{0x70, 0x0A, 0xFA, 0x80}) {
		return nil, errors.New("not CipSoft's header")
	}
	i += 5
	for i < len(raw) && raw[i]&0x80 != 0 {
		i++
	}
	i++
	if i != 32 || i+13 > len(raw) {
		return nil, fmt.Errorf("the header is %d bytes, not 32", i)
	}
	hdr := make([]byte, 13)
	copy(hdr, raw[i:i+5])
	binary.LittleEndian.PutUint64(hdr[5:], ^uint64(0))
	r, err := lzma.NewReader(io.MultiReader(bytes.NewReader(hdr), bytes.NewReader(raw[i+13:])))
	if err != nil {
		return nil, err
	}
	return io.ReadAll(r)
}

// bmp: a 512 x 512, 32-bit, top-down BMP (BI_RGB; OTClient's parseBmp takes the fourth byte as alpha)
func bmp(px []byte) []byte {
	const w, h = 512, 512
	var b bytes.Buffer
	size := 54 + w*h*4
	b.WriteString("BM")
	binary.Write(&b, binary.LittleEndian, uint32(size))
	binary.Write(&b, binary.LittleEndian, uint32(0))
	binary.Write(&b, binary.LittleEndian, uint32(54))
	binary.Write(&b, binary.LittleEndian, uint32(40))
	binary.Write(&b, binary.LittleEndian, int32(w))
	binary.Write(&b, binary.LittleEndian, int32(-h))
	binary.Write(&b, binary.LittleEndian, uint16(1))
	binary.Write(&b, binary.LittleEndian, uint16(32))
	binary.Write(&b, binary.LittleEndian, uint32(0))
	binary.Write(&b, binary.LittleEndian, uint32(w*h*4))
	binary.Write(&b, binary.LittleEndian, int32(2835))
	binary.Write(&b, binary.LittleEndian, int32(2835))
	binary.Write(&b, binary.LittleEndian, uint32(0))
	binary.Write(&b, binary.LittleEndian, uint32(0))
	b.Write(px)
	return b.Bytes()
}

func compress(data []byte) []byte {
	var out bytes.Buffer
	cfg := lzma.WriterConfig{Properties: &lzma.Properties{LC: 3, LP: 0, PB: 2}, DictCap: 1 << 21, EOSMarker: true}
	w, err := cfg.NewWriter(&out)
	must(err)
	_, err = w.Write(data)
	must(err)
	must(w.Close())
	return out.Bytes()
}

// the 6 x 6 x 6 colour cube of Tibia's automap (OTClient's Color::from8bit)
func rgb(c uint8) (r, g, b uint8) {
	return uint8(int(c) / 36 % 6 * 51), uint8(int(c) / 6 % 6 * 51), uint8(int(c) % 6 * 51)
}

func to8bit(r, g, b uint8) uint8 { return r/51*36 + g/51*6 + b/51 }

func floorDiv(a, b int) int {
	q := a / b
	if (a%b != 0) && ((a < 0) != (b < 0)) {
		q--
	}
	return q
}

// ---------------------------------------------------------------- main

func must(err error) {
	if err != nil {
		panic(err)
	}
}

func atoi(s string) int { v, _ := strconv.Atoi(strings.TrimSpace(s)); return v }

func main() {
	args := os.Args[1:]
	if len(args) < 3 {
		fmt.Fprintln(os.Stderr, "minimapgen <world dir> <datapack dir> <client assets dir> [<hidden areas file> <out dir>]")
		os.Exit(2)
	}
	world, datapack, assets := args[0], args[1], args[2]

	if os.Getenv("INSPECT") != "" {
		inspect(assets)
		return
	}

	loadAppearances(assets)
	coloured := 0
	for _, o := range objs {
		if o.color != 0 {
			coloured++
		}
	}
	fmt.Printf("objects: %d, %d with an automap colour\n", len(objs), coloured)
	// ITEMS=id,...: how the client stacks each item (kind: 0 ground, 1 border, 2 bottom, 3 top, 5 a plain item) and its
	// automap colour, then exit
	if v := os.Getenv("ITEMS"); v != "" {
		for _, s := range strings.Split(v, ",") {
			id := uint16(atoi(s))
			o, ok := objs[id]
			r, g, b := rgb(o.color)
			fmt.Printf("ITEM %d known=%v kind=%d colour=%d rgb=%d,%d,%d\n", id, ok, o.prio, o.color, r, g, b)
		}
		return
	}

	keep := map[pos][]uint16{}
	// LYING=x1,y1,x2,y2,z: the squares of that box whose colour comes from an item lying there (OTClient 4.1 showed another)
	lyingBox := strings.Split(os.Getenv("LYING"), ",")
	if len(lyingBox) == 5 {
		for y := atoi(lyingBox[1]); y <= atoi(lyingBox[3]); y++ {
			for x := atoi(lyingBox[0]); x <= atoi(lyingBox[2]); x++ {
				keep[pos{x, y, atoi(lyingBox[4])}] = nil
			}
		}
	}
	var at []pos
	for _, s := range strings.Split(os.Getenv("AT"), ";") {
		c := strings.Split(s, ",")
		if len(c) == 3 {
			p := pos{atoi(c[0]), atoi(c[1]), atoi(c[2])}
			keep[p] = nil
			at = append(at, p)
		}
	}

	customs, why, mainName := customMaps(world, datapack)
	// the custom maps the minimap may show (the list's "map" lines; the owner, 2026-10-07: our own areas show once they
	// are open to players): with the list given, a custom map it does not name stops the run, so a new area never shows
	// on every player's minimap by itself
	if len(args) >= 4 {
		rules := loadMapRules(args[3])
		var shown []string
		for _, f := range customs {
			name := filepath.Base(f)
			switch rules[name] {
			case "shown":
				shown = append(shown, f)
			case "hidden":
				fmt.Printf("custom map %s: left off the minimap (%s)\n", name, args[3])
			default:
				fmt.Fprintf(os.Stderr, "the custom map %s is not in %s: add a line \"map %s shown <why>\" once its area is open to players, or \"map %s hidden <why>\" until then\n", name, args[3], name, name)
				os.Exit(3)
			}
		}
		customs = shown
	}
	mp := loadMap(filepath.Join(world, mainName+".otbm"), keep)
	fmt.Printf("main map %s.otbm: %d squares\n", mainName, mp.count)
	fmt.Printf("custom maps (%s): %d\n", why, len(customs))
	for _, f := range customs {
		c := loadMap(f, keep)
		// a custom map's square replaces the main map's whole square (the last map loaded wins)
		for k, b := range c.tiles {
			for i := 0; i < 4096; i++ {
				if b.exists[i] {
					z, by, bx := int(k>>40), int(k>>20&0xFFFFF), int(k&0xFFFFF)
					mp.tiles.set(bx<<6|i&63, by<<6|i>>6, z, b.colour[i])
				}
			}
		}
		fmt.Printf("  %s: %d squares\n", filepath.Base(f), c.count)
	}

	if len(lyingBox) == 5 {
		for p, ids := range keep {
			if a, b := colourOf(ids, true), colourOf(ids, false); a != b {
				fmt.Printf("LYING %s colour=%d (OTClient 4.1: %d)\n", p, a, b)
			}
		}
		return
	}
	if len(at) > 0 && len(args) < 5 {
		printAt(mp, at, keep)
		return
	}

	if box := strings.Split(os.Getenv("ASCII"), ","); len(box) == 5 {
		x1, y1, x2, y2, z := atoi(box[0]), atoi(box[1]), atoi(box[2]), atoi(box[3]), atoi(box[4])
		for y := y1; y <= y2; y++ {
			var row strings.Builder
			for x := x1; x <= x2; x++ {
				c, ok := mp.tiles.get(x, y, z)
				switch {
				case !ok:
					row.WriteByte(' ')
				case c == 0:
					row.WriteByte('.')
				default:
					row.WriteByte("0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"[int(c)%62])
				}
			}
			fmt.Printf("%5d %s\n", y, row.String())
		}
		return
	}

	if os.Getenv("FAR") != "" {
		// FAR=1: every square outside the world (x 31360-34400, y 30464-33500), by 64 x 64 region, then exit
		type box struct{ x1, y1, x2, y2, n int }
		regions := map[[3]int]*box{}
		for k, b := range mp.tiles {
			z, by, bx := int(k>>40), int(k>>20&0xFFFFF), int(k&0xFFFFF)
			for i := 0; i < 4096; i++ {
				if !b.exists[i] {
					continue
				}
				x, y := bx<<6|i&63, by<<6|i>>6
				if x >= 31360 && x <= 34400 && y >= 30464 && y <= 33500 {
					continue
				}
				r := regions[[3]int{x >> 6, y >> 6, z}]
				if r == nil {
					r = &box{x1: x, y1: y, x2: x, y2: y}
					regions[[3]int{x >> 6, y >> 6, z}] = r
				}
				r.x1, r.y1, r.x2, r.y2, r.n = min(r.x1, x), min(r.y1, y), max(r.x2, x), max(r.y2, y), r.n+1
			}
		}
		keys := make([][3]int, 0, len(regions))
		for k := range regions {
			keys = append(keys, k)
		}
		sort.Slice(keys, func(i, j int) bool {
			if keys[i][2] != keys[j][2] {
				return keys[i][2] < keys[j][2]
			}
			if keys[i][1] != keys[j][1] {
				return keys[i][1] < keys[j][1]
			}
			return keys[i][0] < keys[j][0]
		})
		for _, k := range keys {
			r := regions[k]
			fmt.Printf("FAR floor %2d: %d,%d-%d,%d %d squares\n", k[2], r.x1, r.y1, r.x2, r.y2, r.n)
		}
		return
	}
	if len(args) < 5 {
		fmt.Fprintln(os.Stderr, "the hidden areas file and the out dir are needed to write the files")
		os.Exit(2)
	}
	hidden := loadHidden(args[3])
	outDir := args[4]

	// the open sea: our map has no squares far out at sea, where CipSoft's has water. The client draws such a gap on
	// floor 7 in its own blue (39,76,165; SatelliteMap::drawStaticMinimap), not Tibia's water (51,102,153), so every
	// coast would show a seam: a floor-7 square our map lacks takes water where CipSoft's 15.11 minimap shows water
	sea := 0
	seaFiles, _ := filepath.Glob(filepath.Join(assets, "minimap-32-*-07-*.bmp.lzma"))
	for _, f := range seaFiles {
		c, err := readCip(f)
		if err != nil {
			panic(fmt.Sprintf("%s: %v", filepath.Base(f), err))
		}
		for y := 0; y < 512; y++ {
			for x := 0; x < c.w; x++ {
				o := (y*512 + x) * 4
				if c.pix[o+3] == 0 || to8bit(c.pix[o], c.pix[o+1], c.pix[o+2]) != water {
					continue
				}
				if _, ok := mp.tiles.get(c.x+x, c.y+y, 7); !ok {
					mp.tiles.set(c.x+x, c.y+y, 7, water)
					sea++
				}
			}
		}
	}
	fmt.Printf("open sea filled with water on floor 7: %d squares (from %d of CipSoft's files)\n", sea, len(seaFiles))

	for _, a := range hidden {
		changed := 0
		// (only the map's own blocks: a box may span the whole map)
		for k, b := range mp.tiles {
			z, bx, by := int(k>>40), int(k&0xFFFFF)<<6, int(k>>20&0xFFFFF)<<6
			if z < a.z1 || z > a.z2 || bx > a.x2 || bx+63 < a.x1 || by > a.y2 || by+63 < a.y1 {
				continue
			}
			for i := 0; i < 4096; i++ {
				x, y := bx|i&63, by|i>>6
				if b.exists[i] && x >= a.x1 && x <= a.x2 && y >= a.y1 && y <= a.y2 && b.colour[i] != a.paint {
					b.colour[i] = a.paint
					changed++
				}
			}
		}
		what := "nothing drawn"
		if a.paint != 0 {
			what = fmt.Sprintf("painted %d", a.paint)
		}
		fmt.Printf("hidden: %d,%d-%d,%d floors %d-%d, %s: %d squares (%s)\n", a.x1, a.y1, a.x2, a.y2, a.z1, a.z2, what, changed, a.why)
	}

	if len(at) > 0 {
		// (with the hidden areas file: the colours the client is given, after the sea and the hidden areas)
		printAt(mp, at, keep)
		return
	}

	// PREVIEW=x1,y1,x2,y2,z[,scale]: that box as a PNG in the out dir (each square scale x scale pixels), then exit
	if v := strings.Split(os.Getenv("PREVIEW"), ","); len(v) >= 5 {
		x1, y1, x2, y2, z := atoi(v[0]), atoi(v[1]), atoi(v[2]), atoi(v[3]), atoi(v[4])
		scale := 2
		if len(v) == 6 {
			scale = max(1, atoi(v[5]))
		}
		img := image.NewNRGBA(image.Rect(0, 0, (x2-x1+1)*scale, (y2-y1+1)*scale))
		for y := y1; y <= y2; y++ {
			for x := x1; x <= x2; x++ {
				c, _ := mp.tiles.get(x, y, z)
				col := color.NRGBA{0, 0, 0, 255}
				if c != 0 {
					r, g, b := rgb(c)
					col = color.NRGBA{r, g, b, 255}
				}
				for dy := 0; dy < scale; dy++ {
					for dx := 0; dx < scale; dx++ {
						img.SetNRGBA((x-x1)*scale+dx, (y-y1)*scale+dy, col)
					}
				}
			}
		}
		must(os.MkdirAll(outDir, 0o755))
		name := filepath.Join(outDir, fmt.Sprintf("preview-%d-%d-%d.png", z, x1, y1))
		f, err := os.Create(name)
		must(err)
		must(png.Encode(f, img))
		must(f.Close())
		fmt.Printf("wrote %s\n", name)
		return
	}

	// what each floor holds
	type floorInfo struct{ squares, coloured, x1, y1, x2, y2 int }
	floors := map[int]*floorInfo{}
	for k, b := range mp.tiles {
		z, by, bx := int(k>>40), int(k>>20&0xFFFFF), int(k&0xFFFFF)
		f := floors[z]
		if f == nil {
			f = &floorInfo{x1: 1 << 30, y1: 1 << 30}
			floors[z] = f
		}
		for i := 0; i < 4096; i++ {
			if !b.exists[i] {
				continue
			}
			f.squares++
			if b.colour[i] == 0 {
				continue
			}
			f.coloured++
			x, y := bx<<6|i&63, by<<6|i>>6
			f.x1, f.y1 = min(f.x1, x), min(f.y1, y)
			f.x2, f.y2 = max(f.x2, x), max(f.y2, y)
		}
	}
	for z := 0; z <= 15; z++ {
		if f := floors[z]; f != nil {
			fmt.Printf("floor %2d: %8d squares, %8d with a colour, x %d-%d, y %d-%d\n", z, f.squares, f.coloured, f.x1, f.x2, f.y1, f.y2)
		}
	}

	must(os.MkdirAll(outDir, 0o755))
	old, _ := filepath.Glob(filepath.Join(outDir, "minimap-*.bmp.lzma"))
	for _, f := range old {
		must(os.Remove(f))
	}
	var manifest []string
	total, files := 0, 0
	for _, lod := range []int{32, 64} {
		per := lod / 32 // squares a pixel, each way
		span := 512 * per
		chunks := map[[3]int]bool{}
		for k, b := range mp.tiles {
			z, by, bx := int(k>>40), int(k>>20&0xFFFFF), int(k&0xFFFFF)
			for i := 0; i < 4096; i++ {
				if b.colour[i] == 0 {
					continue
				}
				x, y := bx<<6|i&63, by<<6|i>>6
				chunks[[3]int{gridX + floorDiv(x-gridX, span)*span, gridY + floorDiv(y-gridY, span)*span, z}] = true
			}
		}
		keys := make([][3]int, 0, len(chunks))
		for c := range chunks {
			keys = append(keys, c)
		}
		sort.Slice(keys, func(i, j int) bool {
			a, b := keys[i], keys[j]
			if a[2] != b[2] {
				return a[2] < b[2]
			}
			if a[1] != b[1] {
				return a[1] < b[1]
			}
			return a[0] < b[0]
		})
		for _, c := range keys {
			px := make([]byte, 512*512*4)
			n := 0
			for py := 0; py < 512; py++ {
				for pxX := 0; pxX < 512; pxX++ {
					var col uint8
					if per == 1 {
						col, _ = mp.tiles.get(c[0]+pxX, c[1]+py, c[2])
					} else {
						// 2 x 2 squares: the colour most of them have, nothing (0) counting as one too, so that a coast or a
						// cave's edge does not grow by a square when zoomed out (ties: a colour before nothing, then the
						// first in reading order)
						var seen [4]uint8
						var count [4]int
						m := 0
						for dy := 0; dy < per; dy++ {
							for dx := 0; dx < per; dx++ {
								v, _ := mp.tiles.get(c[0]+pxX*per+dx, c[1]+py*per+dy, c[2])
								j := 0
								for j < m && seen[j] != v {
									j++
								}
								if j == m {
									seen[m] = v
									m++
								}
								count[j]++
							}
						}
						bestJ := -1
						for j := 0; j < m; j++ {
							if bestJ < 0 || count[j] > count[bestJ] || (count[j] == count[bestJ] && seen[bestJ] == 0 && seen[j] != 0) {
								bestJ = j
							}
						}
						if bestJ >= 0 {
							col = seen[bestJ]
						}
					}
					if col == 0 {
						continue
					}
					n++
					r, g, b := rgb(col)
					o := (py*512 + pxX) * 4
					px[o], px[o+1], px[o+2], px[o+3] = b, g, r, 255
				}
			}
			if n == 0 {
				continue
			}
			file := wrap(compress(bmp(px)))
			sum := sha256.Sum256(file)
			name := fmt.Sprintf("minimap-%d-%04d-%04d-%02d-%x.bmp.lzma", lod, c[0]/32, c[1]/32, c[2], sum)
			must(os.WriteFile(filepath.Join(outDir, name), file, 0o644))
			manifest = append(manifest, fmt.Sprintf("%s\t%d\t%d\t%d\t%d\t%d\t%d", name, lod, c[0], c[1], c[2], n, len(file)))
			total += len(file)
			files++
		}
	}
	must(os.WriteFile(filepath.Join(outDir, "manifest.tsv"), []byte("file\tlod\tx\ty\tz\tpixels\tbytes\n"+strings.Join(manifest, "\n")+"\n"), 0o644))
	fmt.Printf("wrote %d files, %.1f MB, in %s\n", files, float64(total)/1048576, outDir)

	if os.Getenv("COMPARE") != "" {
		compare(assets, mp.tiles)
	}
}

// printAt: AT's answer, one line a square: AT x,y,z square=<on our map> colour=<n> rgb=<r,g,b> items=<id(kind colour)...>
func printAt(mp *mapFile, at []pos, keep map[pos][]uint16) {
	for _, p := range at {
		c, ok := mp.tiles.get(p.x, p.y, p.z)
		r, g, b := rgb(c)
		var items []string
		for _, id := range keep[p] {
			o := objs[id]
			items = append(items, fmt.Sprintf("%d(k%d c%d)", id, o.prio, o.color))
		}
		fmt.Printf("AT %s square=%v colour=%d rgb=%d,%d,%d items=%s\n", p, ok, c, r, g, b, strings.Join(items, " "))
	}
}
// ---------------------------------------------------------------- CipSoft's files: what they hold, and ours beside them

var reName = regexp.MustCompile(`^minimap-(\d+)-(\d+)-(\d+)-(\d+)-[0-9a-f]+\.bmp\.lzma$`)

type cipChunk struct {
	lod, x, y, z int
	w            int    // its width: the files at the east edge of CipSoft's map are narrower than 512
	pix          []byte // 512 x 512 RGBA, top row first (what lies past the width stays transparent)
	format       string
}

func readCip(file string) (*cipChunk, error) {
	m := reName.FindStringSubmatch(filepath.Base(file))
	if m == nil {
		return nil, errors.New("not a minimap file name")
	}
	raw, err := os.ReadFile(file)
	if err != nil {
		return nil, err
	}
	data, err := unwrap(raw)
	if err != nil && len(data) < 54 {
		return nil, err
	}
	if len(data) < 54 || data[0] != 'B' || data[1] != 'M' {
		return nil, errors.New("not a BMP")
	}
	off := int(binary.LittleEndian.Uint32(data[10:]))
	w := int(int32(binary.LittleEndian.Uint32(data[18:])))
	h := int(int32(binary.LittleEndian.Uint32(data[22:])))
	bpp := int(binary.LittleEndian.Uint16(data[28:]))
	comp := int(binary.LittleEndian.Uint32(data[30:]))
	top := h < 0
	if top {
		h = -h
	}
	c := &cipChunk{lod: atoi(m[1]), x: atoi(m[2]) * 32, y: atoi(m[3]) * 32, z: atoi(m[4]),
		format: fmt.Sprintf("%dx%d %dbpp compression %d %s", w, h, bpp, comp, map[bool]string{true: "top-down", false: "bottom-up"}[top])}
	if w < 1 || w > 512 || h != 512 || (bpp != 32 && bpp != 24) {
		return c, errors.New("unexpected format " + c.format)
	}
	c.w = w
	bytesPP := bpp / 8
	stride := (w*bytesPP + 3) &^ 3
	masks := [4]uint32{0x00FF0000, 0x0000FF00, 0x000000FF, 0xFF000000}
	if comp == 3 && len(data) >= 66 {
		masks[0] = binary.LittleEndian.Uint32(data[54:])
		masks[1] = binary.LittleEndian.Uint32(data[58:])
		masks[2] = binary.LittleEndian.Uint32(data[62:])
		masks[3] = ^(masks[0] | masks[1] | masks[2])
	}
	shift := func(m uint32) uint {
		s := uint(0)
		for m != 0 && m&1 == 0 {
			m >>= 1
			s++
		}
		return s
	}
	c.pix = make([]byte, 512*512*4)
	for y := 0; y < h; y++ {
		sy := h - 1 - y
		if top {
			sy = y
		}
		for x := 0; x < w; x++ {
			p := off + sy*stride + x*bytesPP
			if p+bytesPP > len(data) {
				continue
			}
			var r, g, b, a uint8
			if bytesPP == 4 {
				v := binary.LittleEndian.Uint32(data[p:])
				r, g, b = uint8((v&masks[0])>>shift(masks[0])), uint8((v&masks[1])>>shift(masks[1])), uint8((v&masks[2])>>shift(masks[2]))
				a = uint8((v & masks[3]) >> shift(masks[3]))
				if comp == 0 {
					r, g, b, a = data[p+2], data[p+1], data[p], data[p+3]
				}
			} else {
				r, g, b, a = data[p+2], data[p+1], data[p], 255
			}
			o := (y*512 + x) * 4
			c.pix[o], c.pix[o+1], c.pix[o+2], c.pix[o+3] = r, g, b, a
		}
	}
	return c, nil
}

func inspect(assets string) {
	files, _ := filepath.Glob(filepath.Join(assets, "minimap-*.bmp.lzma"))
	formats := map[string]int{}
	alphas := map[uint8]int{}
	offCube := 0
	colours := map[uint8]int{}
	for _, f := range files {
		c, err := readCip(f)
		if err != nil {
			fmt.Printf("%s: %v\n", filepath.Base(f), err)
			continue
		}
		formats[c.format]++
		for i := 0; i < len(c.pix); i += 4 {
			r, g, b, a := c.pix[i], c.pix[i+1], c.pix[i+2], c.pix[i+3]
			alphas[a]++
			if a == 0 {
				continue
			}
			if r%51 != 0 || g%51 != 0 || b%51 != 0 {
				offCube++
				continue
			}
			colours[to8bit(r, g, b)]++
		}
	}
	fmt.Printf("files: %d\n", len(files))
	for f, n := range formats {
		fmt.Printf("format %s: %d\n", f, n)
	}
	fmt.Printf("alpha values: %v\n", alphas)
	fmt.Printf("pixels off the 6x6x6 colour cube: %d\n", offCube)
	type kv struct {
		c uint8
		n int
	}
	var list []kv
	for c, n := range colours {
		list = append(list, kv{c, n})
	}
	sort.Slice(list, func(i, j int) bool { return list[i].n > list[j].n })
	fmt.Print("colours: ")
	for _, e := range list {
		fmt.Printf("%d:%d ", e.c, e.n)
	}
	fmt.Println()
}

// compare: floors 0-7 against CipSoft's LOD-32 files (where both have a square); the 30 regions of 64 x 64 squares with
// the most differences are listed (another map there, or a colour rule)
func compare(assets string, tiles store) {
	files, _ := filepath.Glob(filepath.Join(assets, "minimap-32-*.bmp.lzma"))
	same, diff, onlyOurs, onlyTheirs := 0, 0, 0, 0
	regions := map[[3]int]int{}
	pairs := map[[2]uint8]int{}
	examples := map[[2]uint8][]string{}
	for _, f := range files {
		c, err := readCip(f)
		if err != nil {
			fmt.Printf("%s: %v\n", filepath.Base(f), err)
			continue
		}
		for y := 0; y < 512; y++ {
			for x := 0; x < c.w; x++ {
				o := (y*512 + x) * 4
				var theirs uint8
				if c.pix[o+3] != 0 {
					theirs = to8bit(c.pix[o], c.pix[o+1], c.pix[o+2])
				}
				ours, _ := tiles.get(c.x+x, c.y+y, c.z)
				switch {
				case ours == 0 && theirs == 0:
				case ours == theirs:
					same++
				case ours == 0:
					onlyTheirs++
					regions[[3]int{(c.x + x) >> 6, (c.y + y) >> 6, c.z}]++
				case theirs == 0:
					onlyOurs++
					regions[[3]int{(c.x + x) >> 6, (c.y + y) >> 6, c.z}]++
				default:
					diff++
					pair := [2]uint8{ours, theirs}
					pairs[pair]++
					if len(examples[pair]) < 4 && pairs[pair]%97 == 1 {
						examples[pair] = append(examples[pair], fmt.Sprintf("%d,%d,%d", c.x+x, c.y+y, c.z))
					}
					regions[[3]int{(c.x + x) >> 6, (c.y + y) >> 6, c.z}]++
				}
			}
		}
	}
	all := same + diff + onlyOurs + onlyTheirs
	fmt.Printf("compare with CipSoft's 15.11 minimap (floors 0-7, %d files): %d squares with a colour on either; the same %d (%.2f%%), another colour %d, only ours %d, only theirs %d\n",
		len(files), all, same, 100*float64(same)/float64(max(all, 1)), diff, onlyOurs, onlyTheirs)
	type kv struct {
		k [3]int
		n int
	}
	var list []kv
	for k, n := range regions {
		list = append(list, kv{k, n})
	}
	sort.Slice(list, func(i, j int) bool { return list[i].n > list[j].n })
	w := bufio.NewWriter(os.Stdout)
	for i, e := range list {
		if i == 30 {
			break
		}
		fmt.Fprintf(w, "  region %d,%d floor %d (64 x 64 from there): %d squares differ\n", e.k[0]<<6, e.k[1]<<6, e.k[2], e.n)
	}
	type pk struct {
		k [2]uint8
		n int
	}
	var plist []pk
	for k, n := range pairs {
		plist = append(plist, pk{k, n})
	}
	sort.Slice(plist, func(i, j int) bool { return plist[i].n > plist[j].n })
	fmt.Fprint(w, "  colour pairs (ours>theirs:count): ")
	for i, e := range plist {
		if i == 25 {
			break
		}
		fmt.Fprintf(w, "%d>%d:%d ", e.k[0], e.k[1], e.n)
	}
	fmt.Fprintln(w)
	for i, e := range plist {
		if i == 8 {
			break
		}
		fmt.Fprintf(w, "  e.g. %d>%d at %s\n", e.k[0], e.k[1], strings.Join(examples[e.k], "; "))
	}
	w.Flush()
}
