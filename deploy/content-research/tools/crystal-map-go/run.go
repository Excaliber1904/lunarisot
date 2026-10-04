package main

import (
	"fmt"
	"math"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
)

func spawnFiles(dir, prefix string) (mons, npcs []ourNpc) {
	mons = loadOurNpcs(filepath.Join(dir, prefix+"-monster.xml"))
	npcs = loadOurNpcs(filepath.Join(dir, prefix+"-npc.xml"))
	return
}

func luaNames(dir string, re *regexp.Regexp) (map[string]string, map[string]bool) {
	names := map[string]string{} // lower name -> file
	files := map[string]bool{}   // lower basename without .lua
	filepath.Walk(dir, func(p string, info os.FileInfo, err error) error {
		if err != nil || info.IsDir() || !strings.HasSuffix(p, ".lua") {
			return nil
		}
		files[strings.ToLower(strings.TrimSuffix(filepath.Base(p), ".lua"))] = true
		raw, _ := os.ReadFile(p)
		for _, m := range re.FindAllStringSubmatch(string(raw), -1) {
			names[strings.ToLower(m[1])] = p
		}
		return nil
	})
	return names, files
}

var reNpcName = regexp.MustCompile(`internalNpcName\s*=\s*"([^"]+)"`)
var reMonName = regexp.MustCompile(`Game\.createMonsterType\(\s*"([^"]+)"`)

func diffMain() {
	apps := loadApps(nil)
	{
		names := itemNames(`C:\Users\svega\TibiaOT\server\data\items\items.xml`)
		cn := itemNames(filepath.Join(c417, `data\items\items.xml`))
		canon = make([]uint16, 65536)
		first := map[string]uint16{}
		for id := 0; id < 65536; id++ {
			n := strings.ToLower(strings.TrimSpace(names[id]))
			if n == "" {
				n = strings.ToLower(strings.TrimSpace(cn[id]))
			}
			if n == "" {
				canon[id] = uint16(id)
				continue
			}
			if apps[uint16(id)].ground {
				n = "g:" + n
			}
			if f, ok := first[n]; ok {
				canon[id] = f
			} else {
				first[n] = uint16(id)
				canon[id] = uint16(id)
			}
		}
	}
	cip := loadCipAll()
	P("CipSoft data: %d areas, %d masks, %d NPC entries (%s)", len(cip.cd.areas), len(cip.cd.subs), len(cip.cd.npcs), elapsed())
	O := loadFull(filepath.Join(world, "otservbr.otbm"), apps, nil)
	C := loadFull(filepath.Join(ext, `4.1.7\world.otbm`), apps, nil)
	P("maps loaded (%s): ours %d tiles, Crystal 4.1.7 %d tiles", elapsed(), O.total(), C.total())
	cMons, cNpcs := spawnFiles(filepath.Join(c417, `data-global\world`), "world")
	oMons, oNpcs := spawnFiles(world, "otservbr")
	cSp := &spawnSet{cMons, cNpcs}
	oSp := &spawnSet{oMons, oNpcs}
	P("spawns: ours %d monsters / %d npcs; Crystal 4.1.7 (git folder xml) %d monsters / %d npcs", len(oMons), len(oNpcs), len(cMons), len(cNpcs))

	// ------------------------------------------------ A. per floor
	bl := blockStats(O, C)
	P("\n== A. Per floor: tiles, both, identical content, only ours, only Crystal (land = not plain sea)")
	var fz [16]bst
	same := [16]int{}
	for k, s := range bl {
		_, _, z := bdec(k)
		f := &fz[z]
		f.o += s.o
		f.c += s.c
		f.both += s.both
		f.hd += s.hd
		f.nd += s.nd
		f.gd += s.gd
		f.oOnly += s.oOnly
		f.oW += s.oW
		f.cW += s.cW
		f.oWOnly += s.oWOnly
		f.cWOnly += s.cWOnly
		f.cOnly += s.cOnly
		f.oOnlyLand += s.oOnlyLand
		f.cOnlyLand += s.cOnlyLand
		same[z] += int(s.both - s.hd)
	}
	P("z  | ours | Crystal | both | identical item ids | same item names (variants ignored) | ground id differs | only ours (land) | only Crystal (land) | walkable ours / Crystal | walkable only ours / only Crystal")
	for z := 0; z < 16; z++ {
		f := fz[z]
		sn := int(f.both - f.nd)
		P("%2d | %d | %d | %d | %d (%s) | %d (%s) | %d | %d (%d) | %d (%d) | %d / %d | %d / %d", z, f.o, f.c, f.both, same[z], pc(same[z], int(f.both)), sn, pc(sn, int(f.both)), f.gd, f.oOnly, f.oOnlyLand, f.cOnly, f.cOnlyLand, f.oW, f.cW, f.oWOnly, f.cWOnly)
	}

	// ------------------------------------------------ B. overviews
	ox0, oy0, ox1, oy1 := 31744, 30848, 34175, 33151
	overview("overview-z7.png", O, C, []int{7}, ox0, oy0, ox1, oy1)
	overview("overview-z0-6.png", O, C, []int{0, 1, 2, 3, 4, 5, 6}, ox0, oy0, ox1, oy1)
	overview("overview-z8-15.png", O, C, []int{8, 9, 10, 11, 12, 13, 14, 15}, ox0, oy0, ox1, oy1)
	P("\noverviews written (%s): png/overview-z7.png, overview-z0-6.png, overview-z8-15.png; 1 px = 2x2 tiles from %d,%d; grid every 256 tiles", elapsed(), ox0, oy0)

	// ------------------------------------------------ C. clusters
	printClusters := func(title string, sel func(s *bst) int, thr, n int, crystalSide bool) []*region {
		regs := clusters(bl, sel, thr)
		P("\n== %s (blocks with >= %d tiles; %d clusters)", title, thr, len(regs))
		for i, r := range regs {
			if i >= n {
				break
			}
			var fl []string
			for _, z := range r.floorList() {
				fl = append(fl, fmt.Sprintf("z%d:%d", z, r.floors[z]))
			}
			tx0, ty0, tx1, ty1 := tight(r, func(x, y, z int) bool {
				w1, w2 := O.walkable(x, y, z), C.walkable(x, y, z)
				if crystalSide {
					return w2 && !w1
				}
				return w1 && !w2
			})
			// CipSoft truth on z<=7 and houses
			cipL, cipW, cipN, house := 0, 0, 0, 0
			for z := range r.floors {
				for y := ty0; y <= ty1; y++ {
					for x := tx0; x <= tx1; x++ {
						_, _, f1, _ := O.tile(x, y, z)
						_, _, f2, _ := C.tile(x, y, z)
						w1, w2 := O.walkable(x, y, z), C.walkable(x, y, z)
						var hit bool
						var hf uint8
						if crystalSide {
							hit, hf = w2 && !w1, f2
						} else {
							hit, hf = w1 && !w2, f1
						}
						if !hit {
							continue
						}
						if hf&fH != 0 {
							house++
						}
						if z <= 7 {
							switch cip.cip(x, y, z) {
							case 2:
								cipL++
							case 1:
								if z == 7 {
									cipW++
								} else {
									cipL++
								}
							default:
								cipN++
							}
						}
					}
				}
			}
			sp := cSp
			if !crystalSide {
				sp = oSp
			}
			mons := sp.in(sp.mons, tx0, ty0, tx1, ty1, r.floors)
			npcs := sp.in(sp.npcs, tx0, ty0, tx1, ty1, r.floors)
			P("%2d. %d tiles  box %d,%d - %d,%d  floors %s", i+1, r.total, tx0, ty0, tx1, ty1, strings.Join(fl, " "))
			P("    names: %s", cip.regionNames(r, bl, sel))
			if cipL+cipW+cipN > 0 {
				P("    CipSoft z0-7 under these tiles: land %d, sea %d, no data %d", cipL, cipW, cipN)
			}
			if house > 0 {
				P("    house tiles: %d", house)
			}
			if len(mons) > 0 {
				P("    monsters spawned there: %s", topNames(mons, 8))
			}
			if len(npcs) > 0 {
				P("    NPCs there: %s", topNames(npcs, 10))
			}
		}
		return regs
	}
	cRegs := printClusters("C1. Walkable in Crystal, not walkable or missing in ours", func(s *bst) int { return int(s.cWOnly) }, 16, 60, true)
	oRegs := printClusters("C2. Walkable in ours, not walkable or missing in Crystal", func(s *bst) int { return int(s.oWOnly) }, 16, 30, false)
	seaRegs := clusters(bl, func(s *bst) int { return int(s.cOnly - s.cOnlyLand) }, 64)
	P("\n== C3. Plain-sea tiles only in Crystal: %d clusters", len(seaRegs))
	for i, r := range seaRegs {
		if i >= 12 {
			break
		}
		P("   %d tiles box %d,%d - %d,%d floors %v", r.total, r.x0, r.y0, r.x1, r.y1, r.floorList())
	}
	_ = oRegs

	// previews for the top Crystal-only clusters
	for i, r := range cRegs {
		if i >= 14 {
			break
		}
		tx0, ty0, tx1, ty1 := tight(r, func(x, y, z int) bool {
			return C.walkable(x, y, z) && !O.walkable(x, y, z)
		})
		fl := r.floorList()
		if len(fl) > 4 {
			sort.Slice(fl, func(a, b int) bool { return r.floors[fl[a]] > r.floors[fl[b]] })
			fl = fl[:4]
			sort.Ints(fl)
		}
		m := 12
		renderRegion(fmt.Sprintf("conly-%02d-%d-%d.png", i+1, tx0, ty0), tx0-m, ty0-m, tx1+m, ty1+m, fl, O, C, cip)
	}
	P("\npreviews (%s): png/conly-NN-x-y.png (rows = floors listed, most-different first 4; columns: ours | Crystal | diff | CipSoft)", elapsed())

	// ------------------------------------------------ D. CipSoft area masks
	P("\n== D. CipSoft area masks (floor-7 footprint): share of CipSoft land present in ours vs Crystal")
	P("area | z7 CipSoft land px | ours | Crystal | z0-6 CipSoft px in footprint | ours | Crystal")
	type arow struct {
		name                       string
		l7, o7, c7, lu, ou, cu     int
	}
	var rows []arow
	for _, s := range cip.cd.subs {
		if s.mask == nil {
			continue
		}
		var r arow
		r.name = fmt.Sprintf("%d %s", s.id, cip.areaName(s.id))
		for py := 0; py < s.h; py++ {
			for px := 0; px < s.w; px++ {
				if !s.mask[py*s.w+px] {
					continue
				}
				x, y := s.x+px, s.y+py
				if !cin(x, y) || int(cip.area[cj(x, y)]) != s.id {
					continue
				}
				if cip.cip(x, y, 7) == 2 {
					r.l7++
					_, _, f1, c1 := O.tile(x, y, 7)
					_, _, f2, c2 := C.tile(x, y, 7)
					if isLand(f1, c1) {
						r.o7++
					}
					if isLand(f2, c2) {
						r.c7++
					}
				}
				for z := 0; z < 7; z++ {
					if cip.cip(x, y, z) != 0 {
						r.lu++
						if O.has(x, y, z) {
							r.ou++
						}
						if C.has(x, y, z) {
							r.cu++
						}
					}
				}
			}
		}
		rows = append(rows, r)
	}
	sort.Slice(rows, func(i, j int) bool {
		di := float64(rows[i].c7-rows[i].o7)/float64(max(1, rows[i].l7)) + float64(rows[i].cu-rows[i].ou)/float64(max(1, rows[i].lu))
		dj := float64(rows[j].c7-rows[j].o7)/float64(max(1, rows[j].l7)) + float64(rows[j].cu-rows[j].ou)/float64(max(1, rows[j].lu))
		return di > dj
	})
	for _, r := range rows {
		low := r.o7*100 < r.l7*97 || r.ou*100 < r.lu*95 || r.c7 != r.o7 || r.cu != r.ou
		if low {
			P("%s | %d | %s | %s | %d | %s | %s", r.name, r.l7, pc(r.o7, r.l7), pc(r.c7, r.l7), r.lu, pc(r.ou, r.lu), pc(r.cu, r.lu))
		}
	}

	// ------------------------------------------------ E. CipSoft NPC positions
	P("\n== E. CipSoft NPC positions (map.dat): tile present in ours / Crystal; NPC of that name placed within 30 tiles")
	near := func(list []ourNpc, n cipNpc) bool {
		for _, s := range list {
			if strings.EqualFold(s.name, n.name) && s.z == n.z && math.Abs(float64(s.x-n.x)) <= 30 && math.Abs(float64(s.y-n.y)) <= 30 {
				return true
			}
		}
		return false
	}
	var tO, tC, nO, nC int
	byArea := map[string][]string{}
	for _, n := range cip.cd.npcs {
		ho, hc := O.has(n.x, n.y, n.z), C.has(n.x, n.y, n.z)
		so, sc := near(oNpcs, n), near(cNpcs, n)
		if ho {
			tO++
		}
		if hc {
			tC++
		}
		if so {
			nO++
		}
		if sc {
			nC++
		}
		if !ho || (!so && sc) {
			k := cip.areaName(n.sub)
			byArea[k] = append(byArea[k], fmt.Sprintf("%s %d,%d,%d [tile ours %v / Crystal %v; placed ours %v / Crystal %v]", n.name, n.x, n.y, n.z, yn(ho), yn(hc), yn(so), yn(sc)))
		}
	}
	P("entries %d: tile ours %d, Crystal %d; NPC placed nearby ours %d, Crystal %d", len(cip.cd.npcs), tO, tC, nO, nC)
	var ak []string
	for k := range byArea {
		ak = append(ak, k)
	}
	sort.Strings(ak)
	for _, k := range ak {
		P("  %s:", k)
		for _, s := range byArea[k] {
			P("     %s", s)
		}
	}

	// ------------------------------------------------ F. named targets
	targets := []target{
		{"Temple of Light", 31900, 31965, 32041, 32113, 0, 15, true},
		{"Norcferatu Fortress", 32886, 31390, 32977, 31473, 0, 7, true},
		{"Norcferatu Dungeons", 32860, 31400, 32965, 31515, 8, 15, true},
		{"Blue Valley", 33500, 31370, 33695, 31545, 0, 15, true},
		{"Upper Roshamuul z6", 33560, 32256, 33663, 32335, 5, 7, true},
		{"Nargor z6", 31890, 32790, 31945, 32913, 5, 7, true},
		{"Oramond Mountain Hideout z6", 33505, 31795, 33615, 31878, 5, 7, true},
		{"The Cube", 33800, 32470, 33960, 32550, 13, 15, true},
		{"Grotto of the Lost A", 32020, 31350, 32100, 31430, 14, 15, true},
		{"Grotto of the Lost B / Dwelling", 32390, 31090, 32460, 31170, 14, 15, true},
		{"Temporal Tides", 33290, 30976, 33370, 31020, 14, 15, true},
		{"Boss Lairs", 33360, 31390, 33460, 31530, 14, 15, true},
		{"Book World", 32490, 32470, 32590, 32570, 7, 9, true},
		{"The Dark Void", 32850, 31500, 32930, 31570, 9, 11, true},
		{"A Sleeping Dragon", 33210, 31180, 33275, 31245, 9, 11, true},
		{"Menesto (Dawnport)", 32040, 31815, 32110, 31880, 12, 14, true},
		{"Thais underground NPCs", 32150, 32180, 32320, 32330, 8, 11, false},
	}
	// CipSoft-area based boxes
	for _, an := range []string{"Bounac", "Dream Labyrinth", "Rascacoon", "Trail to Rascacoon", "Candia", "Silvertides", "Moonfall", "Book World", "azzilon - events", "Azzilon Castle", "Temple of the Moon Goddess", "Great Pearl Fan Reef", "Murmuring Wilderness", "Silent Waters", "Fading Isles", "Emerald Gardens", "Sparkling Lagoon", "Stardance Mountains", "Oskayaat", "Oskayaat Undercity", "Podzilla Maw", "Vengoth Mountain Caves", "Deeper Ingol", "Ingol", "Grotto of the Lost", "Temporal Tides", "The Cube", "Norcferatu Dungeons", "Kazordoon Dwarf Mines"} {
		id := cip.areaByName(an)
		if id == 0 {
			P("area %q not found", an)
			continue
		}
		x0, y0, x1, y1, z0, z1 := 1<<30, 1<<30, -1, -1, 15, 0
		if s := cip.cd.subs[id]; s != nil && s.mask != nil {
			x0, y0, x1, y1, z0, z1 = s.x, s.y, s.x+s.w-1, s.y+s.h-1, 0, 7
		}
		for _, n := range cip.cd.npcs {
			if n.sub == id {
				x0, y0, x1, y1 = min(x0, n.x-20), min(y0, n.y-20), max(x1, n.x+20), max(y1, n.y+20)
				z0, z1 = min(z0, n.z-1), max(z1, n.z+1)
			}
		}
		if x1 < 0 {
			P("area %q has neither mask nor NPCs", an)
			continue
		}
		targets = append(targets, target{"area: " + cip.areaName(id), x0, y0, x1, y1, max(0, z0), min(15, z1), false})
	}
	P("\n== F. Named places: per floor tiles ours / Crystal / both / identical / only ours / only Crystal; CipSoft-land coverage (z0-7)")
	for _, t := range targets {
		P("-- %s  box %d,%d - %d,%d z%d-%d", t.name, t.x0, t.y0, t.x1, t.y1, t.z0, t.z1)
		var fl []int
		var bestZ []struct{ z, d int }
		for z := t.z0; z <= t.z1; z++ {
			r := boxStats(O, C, cip, t.x0, t.y0, t.x1, t.y1, z)
			if r.o == 0 && r.c == 0 {
				continue
			}
			extra := ""
			if r.cipLand > 0 {
				extra = fmt.Sprintf("  CipSoft land %d: ours %s, Crystal %s", r.cipLand, pc(r.cipO, r.cipLand), pc(r.cipC, r.cipLand))
			}
			extra += fmt.Sprintf("  walkable %d / %d (only ours %d, only Crystal %d)", r.oW, r.cW, r.oWOnly, r.cWOnly)
			if r.cHouse > 0 {
				extra += fmt.Sprintf("  Crystal house tiles %d", r.cHouse)
			}
			P("   z%-2d %6d / %6d / %6d / %6d / %6d / %6d%s", z, r.o, r.c, r.both, r.same, r.oOnly, r.cOnly, extra)
			fl = append(fl, z)
			bestZ = append(bestZ, struct{ z, d int }{z, r.cWOnly + r.oWOnly + (r.both-r.same)/4})
		}
		mons := cSp.in(cSp.mons, t.x0, t.y0, t.x1, t.y1, nil)
		npcs := cSp.in(cSp.npcs, t.x0, t.y0, t.x1, t.y1, nil)
		omons := oSp.in(oSp.mons, t.x0, t.y0, t.x1, t.y1, nil)
		onpcs := oSp.in(oSp.npcs, t.x0, t.y0, t.x1, t.y1, nil)
		P("   Crystal spawns: %d monsters (%s); NPCs: %s", sum(mons), topNames(mons, 6), topNames(npcs, 12))
		P("   our spawns:     %d monsters (%s); NPCs: %s", sum(omons), topNames(omons, 6), topNames(onpcs, 12))
		if t.png && len(fl) > 0 {
			sort.Slice(bestZ, func(a, b int) bool { return bestZ[a].d > bestZ[b].d })
			var pz []int
			for i, b := range bestZ {
				if i >= 4 || b.d == 0 {
					break
				}
				pz = append(pz, b.z)
			}
			if len(pz) == 0 {
				pz = fl[:1]
			}
			sort.Ints(pz)
			fn := "target-" + strings.NewReplacer(" ", "-", "/", "-").Replace(strings.ToLower(t.name)) + ".png"
			renderRegion(fn, t.x0, t.y0, t.x1, t.y1, pz, O, C, cip)
			P("   preview png/%s floors %v", fn, pz)
		}
	}

	// ------------------------------------------------ G. content differences where both have tiles
	contentDiff(O, C, bl, apps, cip)

	// ------------------------------------------------ H. extra maps
	extras := map[string]*fmap{}
	var exOrder []string
	for _, p := range []string{`main\maps\summer-update-2025.otbm`, `main\maps\blue_valley.otbm`, `main\maps\newheaven.otbm`, `main\maps\winter-update-2025.otbm`} {
		k := strings.TrimSuffix(filepath.Base(p), ".otbm")
		extras[k] = extraCoverage(filepath.Join(ext, p), O, C, apps, cip)
		exOrder = append(exOrder, k)
	}

	// ------------------------------------------------ I. Crystal 4.1.7 vs main
	M := loadFull(filepath.Join(ext, `main\world.otbm`), apps, nil)
	bm := blockStats(C, M)
	for _, side := range []struct {
		t   string
		sel func(s *bst) int
	}{{"I1. Land in Crystal 4.1.7 but not in main (removed in main)", func(s *bst) int { return int(s.oOnlyLand) }}, {"I2. Land in Crystal main but not in 4.1.7 (added in main)", func(s *bst) int { return int(s.cOnlyLand) }}} {
		regs := clusters(bm, side.sel, 16)
		tot := 0
		for _, r := range regs {
			tot += r.total
		}
		P("\n== %s: %d clusters, %d tiles", side.t, len(regs), tot)
		for i, r := range regs {
			if i >= 25 {
				break
			}
			P("%2d. %d tiles box %d,%d - %d,%d floors %v  names: %s", i+1, r.total, r.x0, r.y0, r.x1, r.y1, r.floorList(), cip.regionNames(r, bm, side.sel))
		}
	}
	var same2, both2 int
	for _, s := range bm {
		both2 += int(s.both)
		same2 += int(s.both - s.hd)
	}
	P("4.1.7 vs main: tiles in both %d, identical item sets %d (%s)", both2, same2, pc(same2, both2))
	extras["crystal-main-world"] = M
	exOrder = append(exOrder, "crystal-main-world")
	P("\n== J. CipSoft NPC positions with no tile in ours: which other maps have a tile there")
	for _, n := range cip.cd.npcs {
		if O.has(n.x, n.y, n.z) {
			continue
		}
		var hv []string
		if C.has(n.x, n.y, n.z) {
			hv = append(hv, "crystal-4.1.7")
		}
		for _, k := range exOrder {
			if extras[k].has(n.x, n.y, n.z) {
				hv = append(hv, k)
			}
		}
		P("   %-26s %d,%d,%-2d %-40s in: %s", n.name, n.x, n.y, n.z, cip.areaName(n.sub), strings.Join(hv, ", "))
	}
	M = nil

	spawnCompare(O, C, cip, oMons, oNpcs, cMons, cNpcs)
}

func yn(b bool) string {
	if b {
		return "yes"
	}
	return "no"
}

func sum(m map[string]int) int {
	t := 0
	for _, v := range m {
		t += v
	}
	return t
}

// ---------------------------------------------------------------- G

func contentDiff(O, C *fmap, bl map[uint64]*bst, apps map[uint16]appInfo, cip *cipAll) {
	type kb struct {
		k uint64
		s *bst
	}
	var l []kb
	for k, s := range bl {
		if s.both >= 200 {
			l = append(l, kb{k, s})
		}
	}
	sort.Slice(l, func(i, j int) bool { return l[i].s.nd > l[j].s.nd })
	// histogram of nd share
	var hist [11]int
	for _, e := range l {
		hist[int(10*e.s.nd/e.s.both)]++
	}
	P("\n== G. Content differences where both maps have tiles (blocks with >= 200 shared tiles: %d)", len(l))
	P("compared by item names (id variants such as the 12 shallow-water ids count as equal)")
	P("share of shared tiles whose item set differs, histogram 0-10%%..100%%: %v", hist)
	sel := map[uint64]bool{}
	n := 0
	for _, e := range l {
		if n >= 40 {
			break
		}
		sel[e.k] = true
		n++
	}
	collect := func(path string) map[[3]int][]uint16 {
		res := map[[3]int][]uint16{}
		loadFull(path, apps, func(m *fmap) {
			m.hookFilter = func(x, y, z int) bool { return sel[bkey(x, y, z)] }
			m.hook = func(x, y, z int, items []uint16) { res[[3]int{x, y, z}] = items }
		})
		return res
	}
	oi := collect(filepath.Join(world, "otservbr.otbm"))
	ci := collect(filepath.Join(ext, `4.1.7\world.otbm`))
	names := itemNames(`C:\Users\svega\TibiaOT\server\data\items\items.xml`)
	cn := itemNames(filepath.Join(c417, `data\items\items.xml`))
	nm := func(id uint16) string {
		if s := names[int(id)]; s != "" {
			return s
		}
		if s := cn[int(id)]; s != "" {
			return s + "*"
		}
		return "?"
	}
	// group adjacent top blocks into reported entries (keep the top 20 blocks, each reported)
	P("Top 20 blocks by number of shared tiles with a different item set (ours -> Crystal):")
	for i, e := range l {
		if i >= 20 {
			break
		}
		x0, y0, z := bdec(e.k)
		cntO, cntC := map[uint16]int{}, map[uint16]int{}
		gp := map[[2]uint16]int{}
		for y := y0; y < y0+32; y++ {
			for x := x0; x < x0+32; x++ {
				a, okA := oi[[3]int{x, y, z}]
				b, okB := ci[[3]int{x, y, z}]
				for _, id := range a {
					cntO[id]++
				}
				for _, id := range b {
					cntC[id]++
				}
				if okA && okB {
					ga, gb := uint16(0), uint16(0)
					for _, id := range a {
						if apps[id].ground {
							ga = id
							break
						}
					}
					for _, id := range b {
						if apps[id].ground {
							gb = id
							break
						}
					}
					if ga != gb {
						gp[[2]uint16{ga, gb}]++
					}
				}
			}
		}
		type kv struct {
			id uint16
			d  int
		}
		var add, rem []kv
		ids := map[uint16]bool{}
		for id := range cntO {
			ids[id] = true
		}
		for id := range cntC {
			ids[id] = true
		}
		for id := range ids {
			d := cntC[id] - cntO[id]
			if d > 0 {
				add = append(add, kv{id, d})
			} else if d < 0 {
				rem = append(rem, kv{id, -d})
			}
		}
		sort.Slice(add, func(i, j int) bool { return add[i].d > add[j].d })
		sort.Slice(rem, func(i, j int) bool { return rem[i].d > rem[j].d })
		f := func(l []kv) string {
			var s []string
			for i, e := range l {
				if i >= 6 {
					break
				}
				s = append(s, fmt.Sprintf("%d %s x%d", e.id, nm(e.id), e.d))
			}
			return strings.Join(s, "; ")
		}
		type gk struct {
			p [2]uint16
			n int
		}
		var gl []gk
		for p, c := range gp {
			gl = append(gl, gk{p, c})
		}
		sort.Slice(gl, func(i, j int) bool { return gl[i].n > gl[j].n })
		var gs []string
		for i, g := range gl {
			if i >= 3 {
				break
			}
			gs = append(gs, fmt.Sprintf("%d %s -> %d %s x%d", g.p[0], nm(g.p[0]), g.p[1], nm(g.p[1]), g.n))
		}
		an, ad := cip.name(x0+16, y0+16, z)
		P("%2d. block %d,%d,%d (%s %s): shared %d, item names differ %d (ids differ %d), ground id differs %d, only ours %d, only Crystal %d", i+1, x0, y0, z, an, ad, e.s.both, e.s.nd, e.s.hd, e.s.gd, e.s.oOnly, e.s.cOnly)
		if i < 0 {
			renderRegion(fmt.Sprintf("content-%02d-%d-%d-%d.png", i+1, x0, y0, z), x0-16, y0-16, x0+47, y0+47, []int{z}, O, C, cip)
		}
		P("    more in Crystal: %s", f(add))
		P("    more in ours:    %s", f(rem))
		if len(gs) > 0 {
			P("    ground: %s", strings.Join(gs, "; "))
		}
	}
	csel := func(s *bst) int {
		if s.both >= 200 && s.nd*4 >= s.both {
			return int(s.nd)
		}
		return 0
	}
	regs := clusters(bl, csel, 100)
	P("\nClusters of blocks where >= 25%% of shared tiles differ by item names: %d", len(regs))
	for i, r := range regs {
		if i >= 30 {
			break
		}
		P("%2d. %d differing tiles box %d,%d - %d,%d floors %v  names: %s", i+1, r.total, r.x0, r.y0, r.x1, r.y1, r.floorList(), cip.regionNames(r, bl, csel))
		if i < 15 {
			fl := r.floorList()
			if len(fl) > 2 {
				fl = fl[:2]
			}
			fn := fmt.Sprintf("contentcluster-%02d-%d-%d-%d.png", i+1, r.x0, r.y0, fl[0])
			renderRegion(fn, r.x0-8, r.y0-8, r.x1+8, r.y1+8, fl, O, C, cip)
			P("    preview png/%s", fn)
		}
	}
	// global systematic id differences
	type kv struct {
		id int
		d  int64
	}
	var gl []kv
	for id := 0; id < 65536; id++ {
		if d := C.ids[id] - O.ids[id]; d != 0 {
			gl = append(gl, kv{id, d})
		}
	}
	sort.Slice(gl, func(i, j int) bool { return gl[i].d > gl[j].d })
	P("\nWhole map: item ids used more in Crystal (top 25):")
	for i := 0; i < 25 && i < len(gl); i++ {
		P("   %6d %-30s +%d (ours %d, Crystal %d)", gl[i].id, nm(uint16(gl[i].id)), gl[i].d, O.ids[gl[i].id], C.ids[gl[i].id])
	}
	P("Whole map: item ids used more in ours (top 25):")
	for i := 0; i < 25 && i < len(gl); i++ {
		e := gl[len(gl)-1-i]
		P("   %6d %-30s %d (ours %d, Crystal %d)", e.id, nm(uint16(e.id)), e.d, O.ids[e.id], C.ids[e.id])
	}
	onlyC, onlyO := 0, 0
	for id := 0; id < 65536; id++ {
		if C.ids[id] > 0 && O.ids[id] == 0 {
			onlyC++
		}
		if O.ids[id] > 0 && C.ids[id] == 0 {
			onlyO++
		}
	}
	P("item ids used only by Crystal: %d; only by ours: %d", onlyC, onlyO)
}

// ---------------------------------------------------------------- H

func extraCoverage(path string, O, C *fmap, apps map[uint16]appInfo, cip *cipAll) *fmap {
	E := loadFull(path, apps, nil)
	bl := map[uint64]*bst{}
	// bst reuse: c = E tiles, o = present in ours, both = same names as ours, cOnly = present in Crystal,
	// hd = same names as Crystal, oOnly = E land tiles missing in both, oLand = E z<=7 tiles on CipSoft land,
	// oOnlyLand = of those, missing in ours, cLand = E land tiles
	E.forEach(func(x, y, z int, c *fchunk, i int) {
		k := bkey(x, y, z)
		s := bl[k]
		if s == nil {
			s = &bst{}
			bl[k] = s
		}
		s.c++
		e1, e2 := O.has(x, y, z), C.has(x, y, z)
		if e1 {
			s.o++
			if O.hn(x, y, z) == c.n[i] {
				s.both++
			}
		}
		if e2 {
			s.cOnly++
			if C.hn(x, y, z) == c.n[i] {
				s.hd++
			}
		}
		if walk(c.g[i], c.f[i]) {
			s.cLand++
			if !O.walkable(x, y, z) && !C.walkable(x, y, z) {
				s.oOnly++
			}
			if !O.walkable(x, y, z) {
				s.cWOnly++
			}
		}
		if z <= 7 {
			if cv := cip.cip(x, y, z); cv == 2 || (cv == 1 && z != 7) {
				s.oLand++
				if !e1 {
					s.oOnlyLand++
				}
			}
		}
	})
	regs := clusters(bl, func(s *bst) int { return int(s.c) }, 1)
	P("\n== H. %s: %d tiles in %d clusters", filepath.Base(path), E.total(), len(regs))
	P("    columns: tiles | ours: tile present / same item names | Crystal 4.1.7: present / same names | walkable tiles: total, not walkable/missing in ours, in neither map | z0-7 tiles on CipSoft 15.11 land (of those missing in ours)")
	base := strings.TrimSuffix(filepath.Base(path), ".otbm")
	for i, r := range regs {
		if i >= 30 {
			break
		}
		var t bst
		for _, k := range r.blocks {
			s := bl[k]
			t.c += s.c
			t.o += s.o
			t.both += s.both
			t.cOnly += s.cOnly
			t.hd += s.hd
			t.oOnly += s.oOnly
			t.cLand += s.cLand
			t.cWOnly += s.cWOnly
			t.oLand += s.oLand
			t.oOnlyLand += s.oOnlyLand
		}
		P("%2d. %d tiles box %d,%d - %d,%d floors %v | ours %s / %s | Crystal %s / %s | walkable %d, not walkable in ours %d, in neither map %d | CipSoft land %d (%d missing in ours) | %s", i+1, t.c, r.x0, r.y0, r.x1, r.y1, r.floorList(),
			pc(int(t.o), int(t.c)), pc(int(t.both), int(t.c)), pc(int(t.cOnly), int(t.c)), pc(int(t.hd), int(t.c)), t.cLand, t.cWOnly, t.oOnly, t.oLand, t.oOnlyLand, cip.regionNames(r, bl, func(s *bst) int { return int(s.c) }))
		if i < 6 && t.c > 1000 {
			// floors with most tiles missing in ours
			type fz struct{ z, n int }
			var fl []fz
			for z := range r.floors {
				n := 0
				for _, k := range r.blocks {
					if _, _, bz := bdec(k); bz == z {
						n += int(bl[k].c - bl[k].both)
					}
				}
				fl = append(fl, fz{z, n})
			}
			sort.Slice(fl, func(a, b int) bool { return fl[a].n > fl[b].n })
			var zs []int
			for j, f := range fl {
				if j >= 3 {
					break
				}
				zs = append(zs, f.z)
			}
			sort.Ints(zs)
			tx0, ty0, tx1, ty1 := tight(r, func(x, y, z int) bool { return E.has(x, y, z) })
			fn := fmt.Sprintf("extra-%s-%02d-%d-%d.png", base, i+1, tx0, ty0)
			renderRegion(fn, tx0-8, ty0-8, tx1+8, ty1+8, zs, O, E, cip)
			P("    preview png/%s floors %v (columns: ours | %s | diff | CipSoft)", fn, zs, base)
		}
	}
	return E
}
