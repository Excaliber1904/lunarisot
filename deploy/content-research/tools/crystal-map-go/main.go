package main

import (
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
	"time"
)

const assets = `C:\Users\svega\TibiaOT\client\assets`
const world = `C:\Users\svega\TibiaOT\server\data-otservbr-global\world`
const crysRoot = `C:\Users\svega\TibiaOT\reference\crystalserver`
const ext = crysRoot + `\extracted`
const c417 = crysRoot + `\crystalserver-4.1.7\crystalserver-4.1.7`
const cmain = crysRoot + `\crystalserver-main\crystalserver-main`

var work = `C:\Users\svega\AppData\Local\Temp\claude\C--Users-svega-TibiaOT\e2fb42fe-7ca5-4649-8011-2b18921a59ab\scratchpad\research\I-work`

func must(err error) {
	if err != nil {
		panic(err)
	}
}

var out *os.File

func P(f string, a ...any) {
	fmt.Fprintf(out, f+"\n", a...)
}

func main() {
	var err error
	cmd := os.Args[1]
	out, err = os.Create(filepath.Join(work, "out-"+cmd+".txt"))
	must(err)
	defer out.Close()
	t0 := time.Now()
	switch cmd {
	case "meta":
		metaMain()
	case "diff":
		diffMain()
	case "cut":
		cutMain()
	case "spawns":
		spawnsMain()
	}
	P("done in %.1fs", time.Since(t0).Seconds())
	fmt.Printf("done %s in %.1fs\n", cmd, time.Since(t0).Seconds())
}

// ---------------------------------------------------------------- items.xml names

var reItem = regexp.MustCompile(`<item\s+([^>]*)>?`)
var reAttr = regexp.MustCompile(`(\w+)="([^"]*)"`)

func itemNames(path string) map[int]string {
	raw, err := os.ReadFile(path)
	must(err)
	out := map[int]string{}
	for _, m := range reItem.FindAllStringSubmatch(string(raw), -1) {
		a := map[string]string{}
		for _, kv := range reAttr.FindAllStringSubmatch(m[1], -1) {
			a[kv[1]] = kv[2]
		}
		if a["id"] != "" {
			out[atoi(a["id"])] = a["name"]
		} else if a["fromid"] != "" {
			for i := atoi(a["fromid"]); i <= atoi(a["toid"]); i++ {
				out[i] = a["name"]
			}
		}
	}
	return out
}

func describe(m *fmap) {
	P("== %s", m.name)
	P("OTBM version %d, header size %dx%d, items major %d minor %d", m.ver, m.w, m.h, m.imaj, m.imin)
	P("description: %q", m.desc)
	P("spawn file %q, npc file %q, house file %q, zone file %q", m.monFile, m.npcFile, m.houseFile, m.zoneFile)
	P("nodes %d, item occurrences %d, attr parse stops %d", m.nodes, m.items, m.attrStops)
	tot := 0
	for z := 0; z < 16; z++ {
		tot += m.count[z]
		if m.count[z] > 0 {
			P("  z%02d tiles %9d bbox %d,%d - %d,%d", z, m.count[z], m.minX[z], m.minY[z], m.maxX[z], m.maxY[z])
		}
	}
	ht := 0
	for _, n := range m.houseTiles {
		ht += n
	}
	aid, uid, tele := 0, 0, 0
	for _, s := range m.specials {
		if s.aid > 0 {
			aid++
		}
		if s.uid > 0 {
			uid++
		}
		if s.tx > 0 {
			tele++
		}
	}
	P("total tiles %d, houses %d (house tiles %d), towns %d, waypoints %d, items with aid %d, uid %d, teleports %d", tot, len(m.houseTiles), ht, len(m.towns), len(m.waypoints), aid, uid, tele)
	var ts []string
	for id, t := range m.towns {
		ts = append(ts, fmt.Sprintf("%3d %-22s %d,%d,%d", id, t.name, t.x, t.y, t.z))
	}
	sort.Strings(ts)
	P("towns:\n  %s", strings.Join(ts, "\n  "))
}

func unknownIDs(m *fmap, apps map[uint16]appInfo, names ...map[int]string) {
	type kv struct {
		id int
		n  int64
	}
	var unk []kv
	var used, occ int64
	for id, n := range m.ids {
		if n == 0 {
			continue
		}
		used++
		if _, ok := apps[uint16(id)]; !ok {
			unk = append(unk, kv{id, n})
			occ += n
		}
	}
	sort.Slice(unk, func(i, j int) bool { return unk[i].n > unk[j].n })
	P("item ids used: %d distinct; NOT in our appearances.dat: %d distinct, %d occurrences", used, len(unk), occ)
	for i, u := range unk {
		if i >= 40 {
			break
		}
		var nm []string
		for _, n := range names {
			nm = append(nm, fmt.Sprintf("%q", n[u.id]))
		}
		f := m.idFirst[uint16(u.id)]
		P("   id %6d x%-7d first at %d,%d,%d names %s", u.id, u.n, f[0], f[1], f[2], strings.Join(nm, " / "))
	}
}

func metaMain() {
	apps := loadApps(nil)
	P("appearances objects: %d", len(apps))
	ourNames := itemNames(filepath.Join(`C:\Users\svega\TibiaOT\server\data\items`, "items.xml"))
	c417Names := itemNames(filepath.Join(c417, `data\items\items.xml`))
	cmainNames := itemNames(filepath.Join(cmain, `data\items\items.xml`))
	for _, p := range []string{filepath.Join(world, "otservbr.otbm"), filepath.Join(ext, `4.1.7\world.otbm`), filepath.Join(ext, `main\world.otbm`)} {
		t := time.Now()
		m := loadFull(p, apps, nil)
		P("(loaded in %.1fs)", time.Since(t).Seconds())
		describe(m)
		unknownIDs(m, apps, ourNames, c417Names, cmainNames)
		// ids missing from our items.xml (no server-side name/attributes)
		miss, occ := 0, int64(0)
		for id, n := range m.ids {
			if n > 0 && ourNames[id] == "" {
				if _, ok := apps[uint16(id)]; ok {
					miss++
					occ += n
				}
			}
		}
		P("ids known to appearances but without a name in OUR items.xml: %d distinct, %d occurrences", miss, occ)
		m = nil
	}
	var extra []string
	filepath.Walk(filepath.Join(ext, `main\maps`), func(p string, info os.FileInfo, err error) error {
		if err == nil && strings.HasSuffix(p, ".otbm") {
			extra = append(extra, p)
		}
		return nil
	})
	extra = append(extra, filepath.Join(c417, `data-crystal\world\world.otbm`))
	for _, p := range extra {
		m := loadFull(p, apps, nil)
		describe(m)
		unknownIDs(m, apps, ourNames, c417Names, cmainNames)
	}
}
