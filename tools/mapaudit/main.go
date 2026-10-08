// mapaudit: checks every map position the datapack refers to against the maps.
//
//	cd tools\mapaudit && ..\go\bin\go.exe build -o mapaudit.exe .
//	mapaudit.exe <world dir> <datapack dir> <core data dir> <client assets dir> <out dir>
//	(e.g. server\data-otservbr-global\world server\data-otservbr-global server\data client\assets logs\mapaudit)
//
// Loads the main map, the maps loaded at runtime (quests, world changes, annual events) and the custom maps
// in world/custom, then classifies each referenced position (Lua Position literals, NPC/monster spawns, house
// entrances, town temples, waypoints, teleport destinations): on the main map (walkable / blocked / no
// ground), only on a runtime map, only on a disabled custom map, or on no map at all. Writes issues-*.txt and
// map-ids.tsv (items with action/unique ids) to <out dir>.
//
// Custom maps follow Canary's rules (Game::loadCustomMaps): every world/custom/*.otbm except names starting
// with '#' or equal to the main map's name, at most 50, and only while toggleMapCustom is true (read from the
// config.lua next to the datapack, else config.lua.dist; MAPCUSTOM=0/1 overrides). A tile in an active custom
// map replaces the main map's tile, so positions there are classified on it ("custom:<map>:ok"). Their spawn
// files (named in the map's header) are checked too, and their house tiles reported (houses don't work there).
//
// Also writes, for the quest audit (tools/quest-audit): all-map-ids.tsv (every action/unique id on every map),
// teleports.tsv (every teleport of every map with its destination's status), appearances.tsv (client object
// flags: on-top order, container, market category, unpassable, multiuse) and custom-maps.tsv (each custom map, active
// or why not).
// SQUARES=<file> (one x,y,z per line): also squares.tsv, each of those squares as the server has it (the map that
// holds it and its status) with the item ids on it, bottom first (the quest audit's squares of position Actions).
//
// Extra modes (environment variables):
//	FIND=id,id       print every position of these item ids
//	TEXTFIND=words   print every item whose text (a book's, a sign's) contains these words
//	DUMP=x,y,z;...   print the items on these tiles
//	DUMPBOX=x1,y1,x2,y2,z1[,z2]  print the items on every tile of that box and exit
//	BOX=x1,y1,x2,y2,z  print a walkability map of that box ('.' walkable, '#' blocked, ' ' no tile) and exit
package main

import (
	"bufio"
	"encoding/binary"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"
)

const (
	nodeStart = 0xFE
	nodeEnd   = 0xFF
	escape    = 0xFD

	stExists  = 1
	stGround  = 2
	stBlocked = 4
	stHouse   = 8
	stPZ      = 16
)

// ---------------------------------------------------------------- tile store (8x8 blocks)

type block [64]uint8
type store map[uint64]*block

func key(x, y, z int) (uint64, int) {
	return uint64(x>>3)<<32 | uint64(y>>3)<<8 | uint64(z), (y&7)<<3 | (x & 7)
}

func (s store) get(x, y, z int) uint8 {
	k, i := key(x, y, z)
	if b := s[k]; b != nil {
		return b[i]
	}
	return 0
}

func (s store) set(x, y, z int, v uint8) {
	k, i := key(x, y, z)
	b := s[k]
	if b == nil {
		b = &block{}
		s[k] = b
	}
	b[i] |= v
}

// ---------------------------------------------------------------- appearances (unpassable items)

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

// appInfo: the client object flags Canary's item type comes from (Items::loadFromProtobuf): on-top order (clip 1,
// bottom 2, top 3), the container flag, the market category (the item type when present) and multiuse (the client's
// "use with": without it a use hands the script no target, lesson L66).
type appInfo struct {
	top       int
	container bool
	market    int
	multiuse  bool
}

var appearances = map[uint16]appInfo{}

func loadUnpassable(assets string) map[uint16]bool {
	raw, err := os.ReadFile(filepath.Join(assets, "catalog-content.json"))
	must(err)
	var catalog []struct{ Type, File string }
	must(json.Unmarshal(raw, &catalog))
	unpass := map[uint16]bool{}
	for _, e := range catalog {
		if e.Type != "appearances" {
			continue
		}
		app, err := os.ReadFile(filepath.Join(assets, e.File))
		must(err)
		fields(app, func(num, wire int, _ uint64, data []byte) {
			if num != 1 || wire != 2 {
				return
			}
			var id uint64
			blocked := false
			info := appInfo{}
			clip, bottom, top := false, false, false
			fields(data, func(n2, w2 int, v2 uint64, d2 []byte) {
				if n2 == 1 && w2 == 0 {
					id = v2
				}
				if n2 == 3 && w2 == 2 {
					fields(d2, func(n3, w3 int, v3 uint64, d3 []byte) {
						switch {
						case n3 == 13: // unpass
							blocked = true
						case n3 == 2 && w3 == 0:
							clip = v3 != 0
						case n3 == 3 && w3 == 0:
							bottom = v3 != 0
						case n3 == 4 && w3 == 0:
							top = v3 != 0
						case n3 == 5 && w3 == 0 && v3 != 0: // container
							info.container = true
						case n3 == 9 && w3 == 0 && v3 != 0: // multiuse ("use with")
							info.multiuse = true
						case n3 == 36 && w3 == 2: // market: field 1 = category
							fields(d3, func(n4, w4 int, v4 uint64, _ []byte) {
								if n4 == 1 && w4 == 0 {
									info.market = int(v4)
								}
							})
						}
					})
				}
			})
			if blocked {
				unpass[uint16(id)] = true
			}
			switch { // the same order as Items::loadFromProtobuf
			case clip:
				info.top = 1
			case top:
				info.top = 3
			case bottom:
				info.top = 2
			}
			appearances[uint16(id)] = info
		})
	}
	return unpass
}

// ---------------------------------------------------------------- OTBM

type pos struct{ x, y, z int }

func (p pos) String() string { return fmt.Sprintf("%d,%d,%d", p.x, p.y, p.z) }

type teleport struct {
	id       uint16
	src, dst pos
	mapFile  string
}

type idItem struct {
	id       uint16
	at       pos
	aid, uid uint16
}

type otbm struct {
	file       string
	buf        []byte
	tiles      store
	unpass     map[uint16]bool
	teleports  []teleport
	ids        []idItem
	towns      map[string]pos
	waypoints  map[string]pos
	tileCount  int
	houseTiles int
	header     map[int]string   // MAP_DATA attributes: 1 description, 11 monster file, 13 house file, 23 npc file, 24 zone file
	inside     *pos             // while reading a container's contents: the tile it stands on
	onSquares  map[pos][]uint16 // SQUARES: the items on those squares, bottom first (not a container's contents)
}

func readU16(b []byte, i int) int { return int(binary.LittleEndian.Uint16(b[i:])) }

func (m *otbm) node(p int, ax, ay, az int, cur *pos) int {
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

	var me *pos
	switch typ {
	case 2: // MAP_DATA: header attributes, each a byte + a u16-length string (IOMap::parseMapDataAttributes)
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
		t := pos{ax + int(data[0]), ay + int(data[1]), az}
		m.tileCount++
		m.tiles.set(t.x, t.y, t.z, stExists)
		i := 2
		if typ == 14 {
			m.tiles.set(t.x, t.y, t.z, stHouse)
			m.houseTiles++
			i += 4
		}
		for i < len(data) {
			attr := data[i]
			i++
			switch attr {
			case 3:
				if i+4 <= len(data) && data[i]&1 != 0 { // TILESTATE_PROTECTIONZONE
					m.tiles.set(t.x, t.y, t.z, stPZ)
				}
				i += 4
			case 9:
				m.addItem(t, uint16(readU16(data, i)))
				i += 2
			default:
				i = len(data)
			}
		}
		me = &t
	case 6: // ITEM
		if len(data) >= 2 {
			id := uint16(readU16(data, 0))
			if cur != nil {
				m.addItem(*cur, id)
				m.itemAttrs(*cur, id, data[2:], false)
			} else if m.inside != nil { // inside a container on the map: only for DUMP/DUMPBOX and TEXTFIND
				if (dumpTiles[*m.inside] || inDumpBox(*m.inside)) && strings.HasSuffix(m.file, "otservbr.otbm") {
					fmt.Printf("TILE %s   inside: item %d\n", *m.inside, id)
				}
				m.itemAttrs(*m.inside, id, data[2:], true)
			}
		}
	case 13: // TOWN
		if len(data) >= 6 {
			l := readU16(data, 4)
			name := string(data[6 : 6+l])
			q := 6 + l
			m.towns[name] = pos{readU16(data, q), readU16(data, q+2), int(data[q+4])}
		}
	case 16: // WAYPOINT
		if len(data) >= 2 {
			l := readU16(data, 0)
			name := string(data[2 : 2+l])
			q := 2 + l
			m.waypoints[name] = pos{readU16(data, q), readU16(data, q+2), int(data[q+4])}
		}
	}

	child := cur
	if me != nil {
		child = me
	}
	outer := typ == 6 && cur != nil // a container on a tile: its contents (any depth) belong to that tile
	if outer {
		m.inside = cur
	}
	for m.buf[p] == nodeStart {
		if typ == 6 {
			p = m.node(p, ax, ay, az, nil) // container contents
		} else {
			p = m.node(p, ax, ay, az, child)
		}
	}
	if outer {
		m.inside = nil
	}
	if m.buf[p] != nodeEnd {
		panic(fmt.Sprintf("%s: expected node end at %d", m.file, p))
	}
	return p + 1
}

var (
	findIDs    = map[uint16]bool{}
	textFind   = os.Getenv("TEXTFIND") // print every item whose text contains this
	dumpTiles  = map[pos]bool{}
	dumpBox    []int // x1,y1,x2,y2,z1,z2 (DUMPBOX)
	squareList []pos // SQUARES, in the file's order
	squareSet  = map[pos]bool{}
)

func inDumpBox(t pos) bool {
	return len(dumpBox) == 6 && t.x >= dumpBox[0] && t.x <= dumpBox[2] && t.y >= dumpBox[1] && t.y <= dumpBox[3] &&
		t.z >= dumpBox[4] && t.z <= dumpBox[5]
}

func (m *otbm) addItem(t pos, id uint16) {
	if findIDs[id] {
		fmt.Printf("FOUND item %d at %s in %s\n", id, t, filepath.Base(m.file))
	}
	if (dumpTiles[t] || inDumpBox(t)) && strings.HasSuffix(m.file, "otservbr.otbm") {
		fmt.Printf("TILE %s item %d unpass=%v\n", t, id, m.unpass[id])
	}
	if squareSet[t] {
		m.onSquares[t] = append(m.onSquares[t], id)
	}
	v := uint8(stGround) // the first item on a tile is its ground
	if m.tiles.get(t.x, t.y, t.z)&stGround != 0 {
		v = 0
	}
	if m.unpass[id] {
		v |= stBlocked
	}
	m.tiles.set(t.x, t.y, t.z, v)
}

func (m *otbm) itemAttrs(at pos, id uint16, d []byte, content bool) {
	var aid, uid uint16
	for i := 0; i < len(d); {
		attr := d[i]
		i++
		switch attr {
		case 4:
			aid = uint16(readU16(d, i))
			i += 2
		case 5:
			uid = uint16(readU16(d, i))
			i += 2
		case 8:
			if !content {
				m.teleports = append(m.teleports, teleport{id, at, pos{readU16(d, i), readU16(d, i+2), int(d[i+4])}, m.file})
			}
			i += 5
		case 1, 6, 7, 19: // strings
			if attr == 6 && textFind != "" && i+2+readU16(d, i) <= len(d) { // TEXTFIND: an item's text
				if s := string(d[i+2 : i+2+readU16(d, i)]); strings.Contains(s, textFind) {
					fmt.Printf("TEXT item %d at %s in %s: %.80q\n", id, at, filepath.Base(m.file), s)
				}
			}
			i += 2 + readU16(d, i)
		case 10, 22:
			i += 2
		case 12, 14, 15, 17:
			i++
		case 16, 18, 20, 21:
			i += 4
		default:
			i = len(d)
		}
	}
	if !content && (aid != 0 || uid != 0) {
		m.ids = append(m.ids, idItem{id, at, aid, uid})
	}
}

func loadMap(file string, unpass map[uint16]bool) *otbm {
	buf, err := os.ReadFile(file)
	must(err)
	m := &otbm{file: file, buf: buf, tiles: store{}, unpass: unpass, towns: map[string]pos{}, waypoints: map[string]pos{}, header: map[int]string{}, onSquares: map[pos][]uint16{}}
	m.node(4, 0, 0, 0, nil)
	m.buf = nil
	return m
}

// ---------------------------------------------------------------- references

type ref struct {
	at     pos
	source string // file:line or description
	kind   string // lua, spawn-monster, spawn-npc, house, teleport, temple, waypoint
}

var (
	rePosition = regexp.MustCompile(`Position\s*\(\s*(\d{3,5})\s*,\s*(\d{3,5})\s*,\s*(\d{1,2})\s*\)`)
	reXYZ      = regexp.MustCompile(`\bx\s*=\s*(\d{3,5})\s*,\s*y\s*=\s*(\d{3,5})\s*,\s*z\s*=\s*(\d{1,2})\b`)
	reAttr     = regexp.MustCompile(`(\w+)="([^"]*)"`)
)

func luaRefs(root, rel string) []ref {
	var out []ref
	_ = filepath.Walk(root, func(path string, info os.FileInfo, err error) error {
		if err != nil || info.IsDir() || !strings.HasSuffix(path, ".lua") {
			return nil
		}
		f, err := os.Open(path)
		if err != nil {
			return nil
		}
		defer f.Close()
		sc := bufio.NewScanner(f)
		sc.Buffer(make([]byte, 1<<20), 1<<24)
		line := 0
		name, _ := filepath.Rel(rel, path)
		for sc.Scan() {
			line++
			text := sc.Text()
			if strings.HasPrefix(strings.TrimSpace(text), "--") {
				continue
			}
			for _, re := range []*regexp.Regexp{rePosition, reXYZ} {
				for _, m := range re.FindAllStringSubmatch(text, -1) {
					x, _ := strconv.Atoi(m[1])
					y, _ := strconv.Atoi(m[2])
					z, _ := strconv.Atoi(m[3])
					if z > 15 || x < 100 || y < 100 {
						continue
					}
					out = append(out, ref{pos{x, y, z}, fmt.Sprintf("%s:%d", filepath.ToSlash(name), line), "lua"})
				}
			}
		}
		return nil
	})
	return out
}

func attrs(tag string) map[string]string {
	a := map[string]string{}
	for _, m := range reAttr.FindAllStringSubmatch(tag, -1) {
		a[m[1]] = m[2]
	}
	return a
}

func atoi(s string) int { v, _ := strconv.Atoi(s); return v }

func abs(v int) int {
	if v < 0 {
		return -v
	}
	return v
}

// Canary spawn XML: <monsters|npcs><monster|npc centerx centery centerz radius> <monster|npc name x y z/> ...
func spawnRefs(file, kind, rel string) []ref {
	raw, err := os.ReadFile(file)
	if err != nil {
		return nil
	}
	name, _ := filepath.Rel(rel, file)
	var out []ref
	var cx, cy, cz int
	for n, line := range strings.Split(string(raw), "\n") {
		t := strings.TrimSpace(line)
		if !strings.HasPrefix(t, "<") {
			continue
		}
		a := attrs(t)
		if _, ok := a["centerx"]; ok {
			cx, cy, cz = atoi(a["centerx"]), atoi(a["centery"]), atoi(a["centerz"])
			continue
		}
		if a["name"] != "" && a["x"] != "" {
			p := pos{cx + atoi(a["x"]), cy + atoi(a["y"]), cz} // Canary places spawns on the centre's floor
			out = append(out, ref{p, fmt.Sprintf("%s:%d %s", filepath.ToSlash(name), n+1, a["name"]), kind})
		}
	}
	return out
}

func houseRefs(file, rel string) []ref {
	raw, err := os.ReadFile(file)
	if err != nil {
		return nil
	}
	name, _ := filepath.Rel(rel, file)
	var out []ref
	for n, line := range strings.Split(string(raw), "\n") {
		a := attrs(line)
		if a["entryx"] != "" {
			p := pos{atoi(a["entryx"]), atoi(a["entryy"]), atoi(a["entryz"])}
			out = append(out, ref{p, fmt.Sprintf("%s:%d %s", filepath.ToSlash(name), n+1, a["name"]), "house"})
		}
	}
	return out
}

// ---------------------------------------------------------------- main

func must(err error) {
	if err != nil {
		panic(err)
	}
}

func main() {
	args := os.Args[1:]
	for len(args) > 0 && strings.HasSuffix(strings.ToLower(args[0]), ".exe") {
		args = args[1:]
	}
	world, datapack, core, assets, outDir := args[0], args[1], args[2], args[3], args[4]
	must(os.MkdirAll(outDir, 0o755))
	// FIND=id,id,...: also print every position of these item ids
	for _, s := range strings.Split(os.Getenv("FIND"), ",") {
		if v, err := strconv.Atoi(strings.TrimSpace(s)); err == nil {
			findIDs[uint16(v)] = true
		}
	}
	// DUMP=x,y,z;x,y,z: print the items on these tiles (main map)
	dumpAt := map[pos]bool{}
	for _, s := range strings.Split(os.Getenv("DUMP"), ";") {
		c := strings.Split(s, ",")
		if len(c) == 3 {
			dumpAt[pos{atoi(c[0]), atoi(c[1]), atoi(c[2])}] = true
		}
	}
	dumpTiles = dumpAt
	// SQUARES=<file>: one x,y,z per line; squares.tsv says what stands on each (see the header)
	squaresFile := os.Getenv("SQUARES")
	if squaresFile != "" {
		raw, err := os.ReadFile(squaresFile)
		must(err)
		for _, line := range strings.Split(string(raw), "\n") {
			c := strings.Split(strings.TrimSpace(line), ",")
			if len(c) != 3 {
				continue
			}
			p := pos{atoi(c[0]), atoi(c[1]), atoi(c[2])}
			if !squareSet[p] {
				squareSet[p] = true
				squareList = append(squareList, p)
			}
		}
	}
	// DUMPBOX=x1,y1,x2,y2,z1[,z2]: print the items on every tile of that box (main map) and exit
	if c := strings.Split(os.Getenv("DUMPBOX"), ","); len(c) == 5 || len(c) == 6 {
		dumpBox = []int{atoi(c[0]), atoi(c[1]), atoi(c[2]), atoi(c[3]), atoi(c[4]), atoi(c[len(c)-1])}
		loadMap(filepath.Join(world, "otservbr.otbm"), loadUnpassable(assets))
		return
	}
	// BOX=x1,y1,x2,y2,z: after loading, print a walkability map of that box on the main map and exit
	boxArgs := strings.Split(os.Getenv("BOX"), ",")
	if len(boxArgs) == 5 {
		unpass := loadUnpassable(assets)
		m := loadMap(filepath.Join(world, "otservbr.otbm"), unpass)
		x1, y1, x2, y2, z := atoi(boxArgs[0]), atoi(boxArgs[1]), atoi(boxArgs[2]), atoi(boxArgs[3]), atoi(boxArgs[4])
		walk := 0
		for y := y1; y <= y2; y++ {
			var row strings.Builder
			for x := x1; x <= x2; x++ {
				v := m.tiles.get(x, y, z)
				switch {
				case v&stExists == 0:
					row.WriteByte(' ')
				case v&stBlocked != 0 || v&stGround == 0:
					row.WriteByte('#')
				default:
					row.WriteByte('.')
					walk++
				}
			}
			fmt.Printf("%5d %s\n", y, row.String())
		}
		fmt.Printf("walkable tiles: %d\n", walk)
		return
	}

	unpass := loadUnpassable(assets)
	fmt.Printf("unpassable item types: %d\n", len(unpass))

	mainMap := loadMap(filepath.Join(world, "otservbr.otbm"), unpass)
	fmt.Printf("main map: %d tiles, %d teleports, %d items with action/unique id, %d towns\n", mainMap.tileCount, len(mainMap.teleports), len(mainMap.ids), len(mainMap.towns))
	customOn, mainName, customWhy := customMapsEnabled(datapack)
	customs := loadCustomMaps(world, unpass, customOn, mainName)
	fmt.Printf("custom maps: toggleMapCustom = %v (%s), %d file(s)\n", customOn, customWhy, len(customs))
	for _, c := range customs {
		fmt.Printf("  %-34s %s: %d tiles, %d teleports, %d house tiles\n", c.name+".otbm", c.state, c.m.tileCount, len(c.m.teleports), c.m.houseTiles)
	}

	var runtime []*otbm
	_ = filepath.Walk(world, func(path string, info os.FileInfo, err error) error {
		if err == nil && !info.IsDir() && strings.HasSuffix(path, ".otbm") && filepath.Dir(path) != world && !strings.Contains(path, string(filepath.Separator)+"custom"+string(filepath.Separator)) {
			runtime = append(runtime, loadMap(path, unpass))
		}
		return nil
	})
	fmt.Printf("runtime maps: %d\n", len(runtime))

	inRuntime := func(p pos) string {
		for _, m := range runtime {
			if m.tiles.get(p.x, p.y, p.z)&stExists != 0 {
				rel, _ := filepath.Rel(world, m.file)
				return filepath.ToSlash(rel)
			}
		}
		return ""
	}
	classify := func(p pos) string {
		// a tile in an active custom map replaces the main map's whole tile; the last map loaded wins
		for i := len(customs) - 1; i >= 0; i-- {
			if c := customs[i]; c.active {
				if v := c.m.tiles.get(p.x, p.y, p.z); v&stExists != 0 {
					return "custom:" + c.name + ":" + tileStatus(v)
				}
			}
		}
		v := mainMap.tiles.get(p.x, p.y, p.z)
		if v&stExists != 0 {
			return "main:" + tileStatus(v)
		}
		if r := inRuntime(p); r != "" {
			return "runtime:" + r
		}
		for _, c := range customs {
			if !c.active && c.m.tiles.get(p.x, p.y, p.z)&stExists != 0 {
				return "custom-only" // only on a custom map the server does not load
			}
		}
		return "missing"
	}

	// NEAR=x,y,z;...: classify these positions (with house / protection zone) and, when one is not walkable,
	// print the nearest walkable non-house tile of the main map within 8 tiles on that floor; then exit
	if near := os.Getenv("NEAR"); near != "" {
		for _, s := range strings.Split(near, ";") {
			c := strings.Split(strings.TrimSpace(s), ",")
			if len(c) != 3 {
				continue
			}
			p := pos{atoi(c[0]), atoi(c[1]), atoi(c[2])}
			v := mainMap.tiles.get(p.x, p.y, p.z)
			line := p.String() + " " + classify(p)
			if v&stHouse != 0 {
				line += " house"
			}
			if v&stPZ != 0 {
				line += " pz"
			}
			if classify(p) != "main:ok" || v&stHouse != 0 {
				best, bestD := pos{}, 99
				for r := 1; r <= 8 && bestD == 99; r++ {
					for dy := -r; dy <= r; dy++ {
						for dx := -r; dx <= r; dx++ {
							if max(abs(dx), abs(dy)) != r {
								continue
							}
							w := mainMap.tiles.get(p.x+dx, p.y+dy, p.z)
							if w&stExists != 0 && w&stGround != 0 && w&(stBlocked|stHouse) == 0 && bestD == 99 {
								best, bestD = pos{p.x + dx, p.y + dy, p.z}, r
							}
						}
					}
				}
				if bestD < 99 {
					line += fmt.Sprintf(" -> nearest walkable %s (%d)", best, bestD)
				} else {
					line += " -> nothing walkable within 8"
				}
			}
			fmt.Println(line)
		}
		return
	}

	// SQUARES: each square as the server has it (the map classify picks, and for a runtime map its status too) and
	// the items on it there, bottom first
	if squaresFile != "" {
		var sq []string
		for _, p := range squareList {
			c := classify(p)
			var items []uint16
			switch {
			case strings.HasPrefix(c, "custom:"):
				for i := len(customs) - 1; i >= 0; i-- {
					if cm := customs[i]; cm.active && cm.m.tiles.get(p.x, p.y, p.z)&stExists != 0 {
						items = cm.m.onSquares[p]
						break
					}
				}
			case strings.HasPrefix(c, "main:"):
				items = mainMap.onSquares[p]
			case strings.HasPrefix(c, "runtime:"):
				for _, m := range runtime {
					if v := m.tiles.get(p.x, p.y, p.z); v&stExists != 0 {
						c += ":" + tileStatus(v)
						items = m.onSquares[p]
						break
					}
				}
			}
			ids := make([]string, len(items))
			for i, id := range items {
				ids[i] = strconv.Itoa(int(id))
			}
			sq = append(sq, fmt.Sprintf("%s\t%s\t%s", p, c, strings.Join(ids, ",")))
		}
		must(os.WriteFile(filepath.Join(outDir, "squares.tsv"), []byte("pos\tstatus\titems\n"+strings.Join(sq, "\n")+"\n"), 0o644))
	}

	var refs []ref
	refs = append(refs, luaRefs(datapack, filepath.Dir(datapack))...)
	refs = append(refs, luaRefs(core, filepath.Dir(core))...)
	refs = append(refs, spawnRefs(filepath.Join(world, "otservbr-monster.xml"), "spawn-monster", world)...)
	refs = append(refs, spawnRefs(filepath.Join(world, "otservbr-npc.xml"), "spawn-npc", world)...)
	refs = append(refs, houseRefs(filepath.Join(world, "otservbr-house.xml"), world)...)
	for _, t := range mainMap.teleports {
		refs = append(refs, ref{t.dst, fmt.Sprintf("teleport item %d at %s", t.id, t.src), "teleport"})
	}
	for _, m := range runtime {
		rel, _ := filepath.Rel(world, m.file)
		for _, t := range m.teleports {
			refs = append(refs, ref{t.dst, fmt.Sprintf("teleport item %d at %s in %s", t.id, t.src, filepath.ToSlash(rel)), "teleport-runtime"})
		}
	}
	for name, p := range mainMap.towns {
		refs = append(refs, ref{p, "temple of town " + name, "temple"})
	}
	for name, p := range mainMap.waypoints {
		refs = append(refs, ref{p, "waypoint " + name, "waypoint"})
	}
	// active custom maps: their spawn files (named in their header, as Canary reads them) and teleports
	var customIssues []string
	for _, c := range customs {
		if !c.active {
			continue
		}
		dir := filepath.Join(world, "custom")
		for _, f := range []struct {
			attr int
			what string
		}{{11, "monster spawn"}, {23, "npc spawn"}, {13, "house"}, {24, "zones"}} {
			name := c.m.header[f.attr]
			switch {
			case name == "" && f.attr == 24:
				customIssues = append(customIssues, fmt.Sprintf("custom/%s.otbm: the header names no zones file (Canary never clears the zones path, so it loads the previous map's zones file again for this map; set it in the map editor's Map Properties)", c.name))
			case name == "":
				customIssues = append(customIssues, fmt.Sprintf("custom/%s.otbm: the header names no %s file (Canary then looks for %s-%s.xml in the server folder, not in world/custom, and warns at startup if it isn't there; set it in the map editor's Map Properties)", c.name, f.what, c.name, map[int]string{11: "monster", 23: "npc", 13: "house"}[f.attr]))
			case !fileExists(filepath.Join(dir, name)):
				customIssues = append(customIssues, fmt.Sprintf("custom/%s.otbm: its %s file %s does not exist (a startup warning)", c.name, f.what, name))
			}
		}
		if f := c.m.header[11]; f != "" {
			refs = append(refs, spawnRefs(filepath.Join(dir, f), "spawn-monster", world)...)
		}
		if f := c.m.header[23]; f != "" {
			refs = append(refs, spawnRefs(filepath.Join(dir, f), "spawn-npc", world)...)
		}
		if c.m.houseTiles > 0 {
			customIssues = append(customIssues, fmt.Sprintf("custom/%s.otbm: %d house tiles (houses do not work in custom maps)", c.name, c.m.houseTiles))
		}
		for _, t := range c.m.teleports {
			refs = append(refs, ref{t.dst, fmt.Sprintf("teleport item %d at %s in custom/%s", t.id, t.src, c.name), "teleport-custom"})
		}
	}
	if len(customIssues) > 0 {
		sort.Strings(customIssues)
		fmt.Printf("custom map problems: %d (issues-custom.txt)\n", len(customIssues))
		must(os.WriteFile(filepath.Join(outDir, "issues-custom.txt"), []byte(strings.Join(customIssues, "\n")+"\n"), 0o644))
	}

	// summary per kind/status, and details for everything that is not plainly fine
	counts := map[string]map[string]int{}
	details := map[string][]string{}
	for _, r := range refs {
		c := classify(r.at)
		if counts[r.kind] == nil {
			counts[r.kind] = map[string]int{}
		}
		counts[r.kind][c]++
		onCustom := strings.HasPrefix(c, "custom:")
		fine := c == "main:ok" || strings.HasPrefix(c, "runtime:") || (onCustom && strings.HasSuffix(c, ":ok"))
		if r.kind == "lua" && (c == "main:blocked" || c == "main:no-ground" || (onCustom && !strings.HasSuffix(c, ":ok"))) {
			fine = true // scripts refer to walls, levers and void tiles on purpose
		}
		if !fine {
			details[r.kind] = append(details[r.kind], fmt.Sprintf("%-15s %-18s %s", c, r.at, r.source))
		}
	}
	kinds := make([]string, 0, len(counts))
	for k := range counts {
		kinds = append(kinds, k)
	}
	sort.Strings(kinds)
	for _, k := range kinds {
		fmt.Printf("%-16s", k)
		st := make([]string, 0)
		for s, n := range counts[k] {
			st = append(st, fmt.Sprintf("%s=%d", s, n))
		}
		sort.Strings(st)
		fmt.Println(strings.Join(st, "  "))
		if len(details[k]) > 0 {
			sort.Strings(details[k])
			must(os.WriteFile(filepath.Join(outDir, "issues-"+k+".txt"), []byte(strings.Join(details[k], "\n")+"\n"), 0o644))
		}
	}

	// action/unique ids on the main map, for comparison with script registrations
	var lines []string
	for _, it := range mainMap.ids {
		lines = append(lines, fmt.Sprintf("%d\t%d\t%d\t%s", it.aid, it.uid, it.id, it.at))
	}
	must(os.WriteFile(filepath.Join(outDir, "map-ids.tsv"), []byte("aid\tuid\titem\tpos\n"+strings.Join(lines, "\n")+"\n"), 0o644))

	// for the quest audit: every map's ids and teleports, with whether the server has them now ("live": the
	// main map unless an active custom map replaced that tile, an active custom map; "runtime": a map that
	// scripts load while the server runs; "off": a custom map the server does not load)
	replaced := func(p pos) bool {
		for _, c := range customs {
			if c.active && c.m.tiles.get(p.x, p.y, p.z)&stExists != 0 {
				return true
			}
		}
		return false
	}
	type mapSrc struct {
		m          *otbm
		name, live string
	}
	srcs := []mapSrc{{mainMap, "main", "live"}}
	for _, c := range customs {
		live := "off"
		if c.active {
			live = "live"
		}
		srcs = append(srcs, mapSrc{c.m, "custom/" + c.name, live})
	}
	for _, m := range runtime {
		rel, _ := filepath.Rel(world, m.file)
		srcs = append(srcs, mapSrc{m, filepath.ToSlash(rel), "runtime"})
	}
	var all, tps []string
	for _, s := range srcs {
		for _, it := range s.m.ids {
			live := s.live
			if s.name == "main" && replaced(it.at) {
				live = "replaced"
			}
			all = append(all, fmt.Sprintf("%d\t%d\t%d\t%s\t%s\t%s", it.aid, it.uid, it.id, it.at, s.name, live))
		}
		for _, t := range s.m.teleports {
			live := s.live
			if s.name == "main" && replaced(t.src) {
				live = "replaced"
			}
			// the teleport's own square on its own map: water, walls and the like mean nobody can step in
			src := "?"
			if v := s.m.tiles.get(t.src.x, t.src.y, t.src.z); v&stExists != 0 {
				src = tileStatus(v)
			}
			tps = append(tps, fmt.Sprintf("%d\t%s\t%s\t%s\t%s\t%s\t%s", t.id, t.src, t.dst, classify(t.dst), s.name, live, src))
		}
	}
	must(os.WriteFile(filepath.Join(outDir, "all-map-ids.tsv"), []byte("aid\tuid\titem\tpos\tmap\tlive\n"+strings.Join(all, "\n")+"\n"), 0o644))
	must(os.WriteFile(filepath.Join(outDir, "teleports.tsv"), []byte("item\tsrc\tdst\tdst_status\tmap\tlive\tsrc_status\n"+strings.Join(tps, "\n")+"\n"), 0o644))
	ids := make([]int, 0, len(appearances))
	for id := range appearances {
		ids = append(ids, int(id))
	}
	sort.Ints(ids)
	app := make([]string, 0, len(ids))
	for _, id := range ids {
		a := appearances[uint16(id)]
		app = append(app, fmt.Sprintf("%d\t%d\t%v\t%d\t%v\t%v", id, a.top, a.container, a.market, unpass[uint16(id)], a.multiuse))
	}
	must(os.WriteFile(filepath.Join(outDir, "appearances.tsv"), []byte("id\ttop\tcontainer\tmarket\tunpass\tmultiuse\n"+strings.Join(app, "\n")+"\n"), 0o644))
	var cm []string
	for _, c := range customs {
		cm = append(cm, fmt.Sprintf("%s\t%s\t%d\t%d\t%s\t%s\t%s\t%s", c.name, c.state, c.m.tileCount, c.m.houseTiles,
			c.m.header[11], c.m.header[23], c.m.header[13], c.m.header[24]))
	}
	must(os.WriteFile(filepath.Join(outDir, "custom-maps.tsv"), []byte("map\tstate\ttiles\thouse_tiles\tmonster_file\tnpc_file\thouse_file\tzones_file\n"+strings.Join(cm, "\n")+"\n"), 0o644))
	fmt.Printf("wrote %s\n", outDir)
}

// ---------------------------------------------------------------- custom maps

type customMap struct {
	m      *otbm
	name   string // the file name without .otbm
	active bool
	state  string // "active", or why the server does not load it
}

var (
	reToggle  = regexp.MustCompile(`(?m)^\s*toggleMapCustom\s*=\s*(true|false)\b`)
	reMapName = regexp.MustCompile(`(?m)^\s*mapName\s*=\s*"([^"]+)"`)
)

// customMapsEnabled reads toggleMapCustom and mapName as Canary would: MAPCUSTOM=0/1 overrides the switch; else
// the config.lua next to the datapack (server/config.lua), else config.lua.dist.
func customMapsEnabled(datapack string) (bool, string, string) {
	server := filepath.Dir(filepath.Clean(datapack))
	on, mapName, why := false, "otservbr", "no config.lua found"
	for _, name := range []string{"config.lua", "config.lua.dist"} {
		raw, err := os.ReadFile(filepath.Join(server, name))
		if err != nil {
			continue
		}
		if m := reMapName.FindSubmatch(raw); m != nil {
			mapName = string(m[1])
		}
		if m := reToggle.FindSubmatch(raw); m != nil {
			on, why = string(m[1]) == "true", name
		}
		break
	}
	if v := os.Getenv("MAPCUSTOM"); v != "" {
		on, why = v == "1" || strings.EqualFold(v, "true"), "MAPCUSTOM="+v
	}
	return on, mapName, why
}

// loadCustomMaps loads every world/custom/*.otbm (name order, as Windows lists them) and marks the ones Canary
// loads (Game::loadCustomMaps): the switch on, at most 50, names not starting with '#' and not the main map's.
func loadCustomMaps(world string, unpass map[uint16]bool, enabled bool, mainName string) []customMap {
	dir := filepath.Join(world, "custom")
	entries, err := os.ReadDir(dir)
	if err != nil {
		return nil
	}
	var out []customMap
	loaded := 0
	for _, e := range entries {
		if e.IsDir() || filepath.Ext(e.Name()) != ".otbm" {
			continue
		}
		name := strings.TrimSuffix(e.Name(), ".otbm")
		c := customMap{m: loadMap(filepath.Join(dir, e.Name()), unpass), name: name}
		switch {
		case !enabled:
			c.state = "off (toggleMapCustom = false)"
		case loaded >= 50:
			c.state = "ignored (more than 50 custom maps)"
		case strings.HasPrefix(name, "#"):
			c.state = "disabled ('#' name)"
		case name == mainName:
			c.state = "skipped (the main map's name)"
		default:
			c.state, c.active = "active", true
			loaded++
		}
		out = append(out, c)
	}
	return out
}

func tileStatus(v uint8) string {
	switch {
	case v&stGround == 0:
		return "no-ground"
	case v&stBlocked != 0:
		return "blocked"
	}
	return "ok"
}

func fileExists(path string) bool {
	st, err := os.Stat(path)
	return err == nil && !st.IsDir()
}
