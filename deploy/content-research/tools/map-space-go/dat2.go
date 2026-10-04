package main

import (
	"fmt"
	"math"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

// region (type 1) -> children (type 2) via field 4; subarea mask id == area id; NPC field 3 == area id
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

func (cd *cipData) regionName(aid int) string {
	par := cd.parents()
	a := cd.areas[aid]
	if a == nil {
		return "?"
	}
	if a.typ == 1 {
		return a.name
	}
	if r := cd.areas[par[aid]]; r != nil {
		return r.name + " / " + a.name
	}
	return a.name
}

func datMain() {
	cd := loadCipData(false)
	par := cd.parents()
	var sb strings.Builder
	fmt.Fprintf(&sb, "bounds %v areas %d subarea masks %d npcs %d\n", cd.bounds, len(cd.areas), len(cd.subs), len(cd.npcs))
	ours := loadOurNpcs(allNpcXml()...)
	byName := map[string][]ourNpc{}
	for _, n := range ours {
		k := strings.ToLower(n.name)
		byName[k] = append(byName[k], n)
	}
	scripts := npcScriptNames()
	fmt.Fprintf(&sb, "our npc spawns (all *-npc.xml) %d (distinct names %d), npc scripts %d\n", len(ours), len(byName), len(scripts))

	type agg struct {
		npcs                 int
		missing, noScr, far  []string
	}
	reg := map[int]*agg{}
	area := map[int]*agg{}
	get := func(m map[int]*agg, k int) *agg {
		if m[k] == nil {
			m[k] = &agg{}
		}
		return m[k]
	}
	var missingAll []string
	totalMissing := 0
	for _, n := range cd.npcs {
		a := cd.areas[n.sub]
		rid := n.sub
		if a != nil && a.typ == 2 {
			rid = par[n.sub]
		}
		ra, aa := get(reg, rid), get(area, n.sub)
		ra.npcs++
		aa.npcs++
		k := strings.ToLower(n.name)
		if len(byName[k]) == 0 {
			totalMissing++
			ra.missing = append(ra.missing, n.name)
			aa.missing = append(aa.missing, n.name)
			if !scripts[k] {
				ra.noScr = append(ra.noScr, n.name)
			}
			missingAll = append(missingAll, fmt.Sprintf("%-30s %5d,%5d,%2d  %-45s script=%v", n.name, n.x, n.y, n.z, cd.regionName(n.sub), scripts[k]))
		} else {
			best := math.MaxFloat64
			for _, o := range byName[k] {
				d := math.Hypot(float64(o.x-n.x), float64(o.y-n.y)) + 50*math.Abs(float64(o.z-n.z))
				best = math.Min(best, d)
			}
			if best > 30 {
				ra.far = append(ra.far, fmt.Sprintf("%s(%.0f)", n.name, best))
			}
		}
	}
	fmt.Fprintf(&sb, "CipSoft NPC entries %d, entries whose name has no spawn in our xml: %d\n\n", len(cd.npcs), totalMissing)

	fmt.Fprintln(&sb, "REGIONS (type 1): id | name | hidden | child areas | label pos | NPC entries | missing in our xml (names) | missing w/o npc script | far (>30 tiles) from our spawn")
	ids := make([]int, 0)
	for id := range cd.areas {
		ids = append(ids, id)
	}
	sort.Ints(ids)
	for _, id := range ids {
		a := cd.areas[id]
		if a.typ != 1 {
			continue
		}
		g := get(reg, id)
		fmt.Fprintf(&sb, "%d | %s | %d | %d | %d,%d,%d | %d | %d: %s | %d | %d: %s\n", a.id, a.name, a.hidden, len(a.subs), a.pos[0], a.pos[1], a.pos[2], g.npcs,
			len(g.missing), strings.Join(dedup(g.missing), ", "), len(g.noScr), len(g.far), strings.Join(g.far, ", "))
	}
	fmt.Fprintln(&sb, "\nAREAS (type 2): id | name | region | has mask | label pos | NPC entries | missing")
	for _, id := range ids {
		a := cd.areas[id]
		if a.typ == 1 {
			continue
		}
		g := get(area, id)
		r := "-"
		if p := cd.areas[par[id]]; p != nil {
			r = p.name
		}
		_, mask := cd.subs[id]
		fmt.Fprintf(&sb, "%d | %s | %s | %v | %d,%d,%d | %d | %s\n", a.id, a.name, r, mask, a.pos[0], a.pos[1], a.pos[2], g.npcs, strings.Join(dedup(g.missing), ", "))
	}
	sort.Strings(missingAll)
	fmt.Fprintln(&sb, "\nALL CIPSOFT NPC ENTRIES WITH NO SPAWN OF THAT NAME IN OUR *-npc.xml:")
	fmt.Fprintln(&sb, strings.Join(missingAll, "\n"))
	os.WriteFile(filepath.Join(work, "dat-areas-npcs.txt"), []byte(sb.String()), 0o644)
	fmt.Print(sb.String()[:min(len(sb.String()), 6000)])
}
