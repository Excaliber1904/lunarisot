package main

import (
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

// cutMain: feasibility numbers for cutting real areas out of Crystal's map into a custom map (no files written)
func cutMain() {
	apps := loadApps(nil)
	names := itemNames(`C:\Users\svega\TibiaOT\server\data\items\items.xml`)
	cn := itemNames(filepath.Join(c417, `data\items\items.xml`))
	O := loadFull(filepath.Join(world, "otservbr.otbm"), apps, nil)
	type src struct {
		label string
		m     *fmap
	}
	C := loadFull(filepath.Join(ext, `4.1.7\world.otbm`), apps, nil)
	S := loadFull(filepath.Join(ext, `main\maps\summer-update-2025.otbm`), apps, nil)
	// our own runtime/custom maps overlapping? list boxes of our other maps for collision checks
	var others []*fmap
	var otherNames []string
	for _, p := range otherMapsOurs() {
		others = append(others, loadFull(p, apps, nil))
		rel, _ := filepath.Rel(world, p)
		otherNames = append(otherNames, rel)
	}
	type box struct {
		name           string
		s              src
		x0, y0, x1, y1 int
		z0, z1         int
	}
	boxes := []box{
		{"A. Norcferatu Fortress + dungeons + Vengoth parts (Crystal 4.1.7)", src{"Crystal 4.1.7", C}, 32801, 31360, 32975, 31532, 0, 15},
		{"B. Book World / inkborn hunts under Port Hope-Meriana (Crystal 4.1.7)", src{"Crystal 4.1.7", C}, 32480, 32480, 32703, 32671, 7, 13},
		{"C. Edron inkborn hunt z8-12 (summer-update-2025.otbm, Crystal main only)", src{"summer-update-2025", S}, 33152, 31744, 33471, 31903, 8, 12},
		{"C'. Carlin underground (summer-update-2025.otbm)", src{"summer-update-2025", S}, 32320, 31712, 32607, 31839, 8, 11},
		{"C''. Liberty Bay underground z12-15 (summer-update-2025.otbm)", src{"summer-update-2025", S}, 32128, 32800, 32351, 32927, 12, 15},
	}
	for _, b := range boxes {
		P("\n== %s  box %d,%d - %d,%d z%d-%d", b.name, b.x0, b.y0, b.x1, b.y1, b.z0, b.z1)
		M := b.s.m
		var tiles, house, zone, walkC, walkO, both, same, oursOnlyIn, replaceDiff int
		var edge, edgeDiff, edgeWalkJoin int
		houses := map[uint32]bool{}
		for z := b.z0; z <= b.z1; z++ {
			for y := b.y0; y <= b.y1; y++ {
				for x := b.x0; x <= b.x1; x++ {
					fc := M.flags(x, y, z)
					fo := O.flags(x, y, z)
					ec, eo := fc&fE != 0, fo&fE != 0
					if ec {
						tiles++
						if fc&fH != 0 {
							house++
						}
						if fc&fZone != 0 {
							zone++
						}
						if M.walkable(x, y, z) {
							walkC++
						}
					}
					if O.walkable(x, y, z) {
						walkO++
					}
					if ec && eo {
						both++
						if M.hn(x, y, z) == O.hn(x, y, z) {
							same++
						} else {
							replaceDiff++
						}
					} else if eo {
						oursOnlyIn++
					}
					if x == b.x0 || x == b.x1 || y == b.y0 || y == b.y1 {
						edge++
						if ec != eo || (ec && M.hn(x, y, z) != O.hn(x, y, z)) {
							edgeDiff++
						}
						// a walkable source tile on the edge whose outside neighbour in ours is walkable
						if M.walkable(x, y, z) {
							for _, d := range [][2]int{{-1, 0}, {1, 0}, {0, -1}, {0, 1}} {
								nx, ny := x+d[0], y+d[1]
								if nx < b.x0 || nx > b.x1 || ny < b.y0 || ny > b.y1 {
									if O.walkable(nx, ny, z) {
										edgeWalkJoin++
										break
									}
								}
							}
						}
					}
				}
			}
		}
		_ = houses
		P("source tiles %d (walkable %d; ours walkable in box %d); tiles in both %d: same item names %d, would change %d; ours-only tiles left untouched %d", tiles, walkC, walkO, both, same, replaceDiff, oursOnlyIn)
		P("house tiles in source %d; tiles carrying zone ids %d", house, zone)
		P("box edge tiles %d: differing from ours %d; walkable source edge tiles touching walkable ours outside %d", edge, edgeDiff, edgeWalkJoin)
		// specials inside
		var aids, uids, tele, teleOut int
		aidSet := map[int]int{}
		uidSet := map[int]int{}
		for _, s := range M.specials {
			if s.x < b.x0 || s.x > b.x1 || s.y < b.y0 || s.y > b.y1 || s.z < b.z0 || s.z > b.z1 {
				continue
			}
			if s.aid > 0 {
				aids++
				aidSet[s.aid]++
			}
			if s.uid > 0 {
				uids++
				uidSet[s.uid]++
			}
			if s.tx > 0 {
				tele++
				if s.tx < b.x0 || s.tx > b.x1 || s.ty < b.y0 || s.ty > b.y1 || s.tz < b.z0 || s.tz > b.z1 {
					teleOut++
				}
			}
		}
		// uids that collide with uids in our map
		ourUID := map[int]bool{}
		ourAID := map[int]bool{}
		for _, s := range O.specials {
			if s.uid > 0 {
				ourUID[s.uid] = true
			}
			if s.aid > 0 {
				ourAID[s.aid] = true
			}
		}
		col := 0
		for u := range uidSet {
			if ourUID[u] {
				col++
			}
		}
		newAid := 0
		var na []int
		for a := range aidSet {
			if !ourAID[a] {
				newAid++
				na = append(na, a)
			}
		}
		sort.Ints(na)
		if len(na) > 25 {
			na = na[:25]
		}
		P("items with action id %d (%d distinct, %d not used anywhere in our map: %v), unique id %d (%d distinct, %d also used in our map), teleports %d (%d lead outside the box)", aids, len(aidSet), newAid, na, uids, len(uidSet), col, tele, teleOut)
		// item ids used in box tiles vs our items.xml
		idc := map[uint16]int{}
		loadIDs := func() {}
		_ = loadIDs
		for z := b.z0; z <= b.z1; z++ {
			for y := b.y0; y <= b.y1; y++ {
				for x := b.x0; x <= b.x1; x++ {
					if g, _, f, _ := M.tile(x, y, z); f&fE != 0 && g != 0 {
						idc[g]++
					}
				}
			}
		}
		var noName []string
		unknown := 0
		for id, n := range idc {
			if _, ok := apps[id]; !ok {
				unknown++
			}
			if names[int(id)] == "" {
				noName = append(noName, fmt.Sprintf("%d(x%d%s)", id, n, map[bool]string{true: ",named in Crystal", false: ""}[cn[int(id)] != ""]))
			}
		}
		sort.Strings(noName)
		P("ground ids used %d, unknown to our appearances %d, without a name in our items.xml %d: %s", len(idc), unknown, len(noName), strings.Join(first(noName, 30), " "))
		// overlap with our runtime/custom maps
		for k, om := range others {
			n := 0
			for z := b.z0; z <= b.z1; z++ {
				for y := b.y0; y <= b.y1; y++ {
					for x := b.x0; x <= b.x1; x++ {
						if om.has(x, y, z) && M.has(x, y, z) {
							n++
						}
					}
				}
			}
			if n > 0 {
				P("overlaps our runtime/custom map %s on %d tiles", otherNames[k], n)
			}
		}
	}
	paths := map[*fmap]string{C: filepath.Join(ext, `4.1.7\world.otbm`), S: filepath.Join(ext, `main\maps\summer-update-2025.otbm`)}
	for _, b := range boxes {
		ids := map[uint16]int{}
		bb := b
		loadFull(paths[b.s.m], apps, func(m *fmap) {
			m.hookFilter = func(x, y, z int) bool {
				return x >= bb.x0 && x <= bb.x1 && y >= bb.y0 && y <= bb.y1 && z >= bb.z0 && z <= bb.z1
			}
			m.hook = func(x, y, z int, items []uint16) {
				for _, id := range items {
					ids[id]++
				}
			}
		})
		var l []string
		noBoth := 0
		for id, n := range ids {
			if names[int(id)] == "" && cn[int(id)] != "" {
				l = append(l, fmt.Sprintf("%d %q x%d", id, cn[int(id)], n))
			}
			if names[int(id)] == "" && cn[int(id)] == "" {
				noBoth++
			}
		}
		sort.Strings(l)
		P("\n%s: %d distinct top-level item ids; named in Crystal's items.xml but not in ours: %d: %s; unnamed in both: %d", b.name, len(ids), len(l), strings.Join(first(l, 40), "; "), noBoth)
	}
	// all ids in the summer map / Crystal map missing from our items.xml
	for _, mm := range []*fmap{C, S} {
		miss := 0
		for id, n := range mm.ids {
			if n > 0 && names[id] == "" && cn[id] != "" {
				miss++
			}
		}
		P("\n%s: item ids that Crystal's items.xml names but ours does not: %d", mm.name, miss)
	}
}

func first(s []string, n int) []string {
	if len(s) > n {
		return append(s[:n:n], fmt.Sprintf("+%d more", len(s)-n))
	}
	return s
}

func otherMapsOurs() []string {
	var out []string
	filepath.Walk(world, func(p string, info os.FileInfo, err error) error {
		if err == nil && !info.IsDir() && strings.HasSuffix(p, ".otbm") && filepath.Dir(p) != world {
			out = append(out, p)
		}
		return nil
	})
	sort.Strings(out)
	return out
}
