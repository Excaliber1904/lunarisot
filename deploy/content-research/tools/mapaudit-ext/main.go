// mapaudit: checks every map position the datapack refers to against the maps.
//
//	cd tools\mapaudit && ..\go\bin\go.exe build -o mapaudit.exe .
//	mapaudit.exe <world dir> <datapack dir> <core data dir> <client assets dir> <out dir>
//	(e.g. server\data-otservbr-global\world server\data-otservbr-global server\data client\assets logs\mapaudit)
//
// Loads the main map, the maps loaded at runtime (quests, world changes, annual events) and the optional
// custom map, then classifies each referenced position (Lua Position literals, NPC/monster spawns, house
// entrances, town temples, waypoints, teleport destinations): on the main map (walkable / blocked / no
// ground), only on a runtime map, only on the custom map, or on no map at all. Writes issues-*.txt and
// map-ids.tsv (items with action/unique ids) to <out dir>.
//
// Extra modes (environment variables):
//	FIND=id,id       print every position of these item ids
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
			fields(data, func(n2, w2 int, v2 uint64, d2 []byte) {
				if n2 == 1 && w2 == 0 {
					id = v2
				}
				if n2 == 3 && w2 == 2 {
					fields(d2, func(n3, _ int, _ uint64, _ []byte) {
						if n3 == 13 { // unpass
							blocked = true
						}
					})
				}
			})
			if blocked {
				unpass[uint16(id)] = true
			}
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
	file      string
	buf       []byte
	tiles     store
	unpass    map[uint16]bool
	teleports []teleport
	ids       []idItem
	towns     map[string]pos
	waypoints map[string]pos
	tileCount int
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
	case 4: // TILE_AREA
		ax, ay, az = readU16(data, 0), readU16(data, 2), int(data[4])
	case 5, 14: // TILE, HOUSETILE
		t := pos{ax + int(data[0]), ay + int(data[1]), az}
		m.tileCount++
		m.tiles.set(t.x, t.y, t.z, stExists)
		i := 2
		if typ == 14 {
			m.tiles.set(t.x, t.y, t.z, stHouse)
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
		if cur != nil && len(data) >= 2 {
			id := uint16(readU16(data, 0))
			m.addItem(*cur, id)
			m.itemAttrs(*cur, id, data[2:])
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
	for m.buf[p] == nodeStart {
		if typ == 6 {
			p = m.node(p, ax, ay, az, nil) // container contents
		} else {
			p = m.node(p, ax, ay, az, child)
		}
	}
	if m.buf[p] != nodeEnd {
		panic(fmt.Sprintf("%s: expected node end at %d", m.file, p))
	}
	return p + 1
}

var (
	findIDs   = map[uint16]bool{}
	dumpTiles = map[pos]bool{}
	dumpBox   []int // x1,y1,x2,y2,z1,z2 (DUMPBOX)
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
	v := uint8(stGround) // the first item on a tile is its ground
	if m.tiles.get(t.x, t.y, t.z)&stGround != 0 {
		v = 0
	}
	if m.unpass[id] {
		v |= stBlocked
	}
	m.tiles.set(t.x, t.y, t.z, v)
}

func (m *otbm) itemAttrs(at pos, id uint16, d []byte) {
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
			m.teleports = append(m.teleports, teleport{id, at, pos{readU16(d, i), readU16(d, i+2), int(d[i+4])}, m.file})
			i += 5
		case 1, 6, 7, 19: // strings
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
	if aid != 0 || uid != 0 {
		m.ids = append(m.ids, idItem{id, at, aid, uid})
	}
}

func loadMap(file string, unpass map[uint16]bool) *otbm {
	buf, err := os.ReadFile(file)
	must(err)
	m := &otbm{file: file, buf: buf, tiles: store{}, unpass: unpass, towns: map[string]pos{}, waypoints: map[string]pos{}}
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
	custom := loadMap(filepath.Join(world, "custom", "otservbr-custom.otbm"), unpass)
	fmt.Printf("custom map: %d tiles, %d teleports\n", custom.tileCount, len(custom.teleports))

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
		v := mainMap.tiles.get(p.x, p.y, p.z)
		switch {
		case v&stExists != 0 && v&stGround == 0:
			return "main:no-ground"
		case v&stExists != 0 && v&stBlocked != 0:
			return "main:blocked"
		case v&stExists != 0:
			return "main:ok"
		}
		if r := inRuntime(p); r != "" {
			return "runtime:" + r
		}
		if custom.tiles.get(p.x, p.y, p.z)&stExists != 0 {
			return "custom-only"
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

	// summary per kind/status, and details for everything that is not plainly fine
	counts := map[string]map[string]int{}
	details := map[string][]string{}
	for _, r := range refs {
		c := classify(r.at)
		if counts[r.kind] == nil {
			counts[r.kind] = map[string]int{}
		}
		counts[r.kind][c]++
		fine := c == "main:ok" || strings.HasPrefix(c, "runtime:")
		if r.kind == "lua" && (c == "main:blocked" || c == "main:no-ground") {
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
	// H2 research: ids of every map (main, custom, runtime) with the map file name
	var all []string
	dumpIDs := func(m *otbm, name string) {
		for _, it := range m.ids {
			all = append(all, fmt.Sprintf("%d\t%d\t%d\t%s\t%s", it.aid, it.uid, it.id, it.at, name))
		}
	}
	dumpIDs(mainMap, "main")
	dumpIDs(custom, "custom")
	for _, m := range runtime {
		rel, _ := filepath.Rel(world, m.file)
		dumpIDs(m, filepath.ToSlash(rel))
	}
	must(os.WriteFile(filepath.Join(outDir, "all-map-ids.tsv"), []byte("aid\tuid\titem\tpos\tmap\n"+strings.Join(all, "\n")+"\n"), 0o644))
	// teleports on the main map (source, destination)
	var tps []string
	for _, t := range mainMap.teleports {
		tps = append(tps, fmt.Sprintf("%d\t%s\t%s\t%s", t.id, t.src, t.dst, classify(t.dst)))
	}
	must(os.WriteFile(filepath.Join(outDir, "main-teleports.tsv"), []byte("item\tsrc\tdst\tdst_status\n"+strings.Join(tps, "\n")+"\n"), 0o644))
	fmt.Printf("wrote %s\n", outDir)
}
