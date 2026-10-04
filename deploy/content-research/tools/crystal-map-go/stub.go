package main

import (
	"fmt"
	"path/filepath"
	"sort"
	"strings"
)

func spawnsMain() {}

func spawnCompare(O, C *fmap, cip *cipAll, oMons, oNpcs, cMons, cNpcs []ourNpc) {
	group := func(l []ourNpc) map[string][]ourNpc {
		m := map[string][]ourNpc{}
		for _, n := range l {
			k := strings.ToLower(n.name)
			m[k] = append(m[k], n)
		}
		return m
	}
	oN, cN := group(oNpcs), group(cNpcs)
	cLua, cFiles := luaNames(filepath.Join(c417, `data-global\npc`), reNpcName)
	oLua, oFiles := luaNames(filepath.Join(filepath.Dir(world), "npc"), reNpcName)
	cipN := map[string]bool{}
	for _, n := range cip.cd.npcs {
		cipN[strings.ToLower(n.name)] = true
	}
	P("\n== K1. NPC names placed in Crystal's world-npc.xml but not in ours (%d Crystal names, %d ours)", len(cN), len(oN))
	var keys []string
	for k := range cN {
		if _, ok := oN[k]; !ok {
			keys = append(keys, k)
		}
	}
	sort.Strings(keys)
	P("count: %d", len(keys))
	P("name | positions | area | in CipSoft map.dat | our tile there | Crystal Lua (file) | our Lua by name | our file of same name")
	for _, k := range keys {
		l := cN[k]
		var ps []string
		for i, n := range l {
			if i >= 3 {
				ps = append(ps, fmt.Sprintf("+%d", len(l)-3))
				break
			}
			ps = append(ps, fmt.Sprintf("%d,%d,%d", n.x, n.y, n.z))
		}
		an, _ := cip.name(l[0].x, l[0].y, l[0].z)
		cf := cLua[k]
		cfb := ""
		if cf != "" {
			cfb = strings.TrimSuffix(filepath.Base(cf), ".lua")
		}
		ol := oLua[k] != ""
		of := cfb != "" && oFiles[strings.ToLower(cfb)]
		rel := "-"
		if cf != "" {
			rel, _ = filepath.Rel(filepath.Join(c417, "data-global"), cf)
		}
		P("%s | %s | %s | %v | %v | %s | %v | %v", l[0].name, strings.Join(ps, " "), an, yn(cipN[k]), yn(O.has(l[0].x, l[0].y, l[0].z)), rel, yn(ol), yn(of))
	}
	_ = cFiles
	var rev []string
	for k, l := range oN {
		if _, ok := cN[k]; !ok {
			rev = append(rev, fmt.Sprintf("%s (%d,%d,%d)", l[0].name, l[0].x, l[0].y, l[0].z))
		}
	}
	sort.Strings(rev)
	P("\nNPC names placed in ours but not in Crystal: %d: %s", len(rev), strings.Join(rev, "; "))

	// monsters
	cML, _ := luaNames(filepath.Join(c417, `data-global\monster`), reMonName)
	oML, _ := luaNames(filepath.Join(filepath.Dir(world), "monster"), reMonName)
	oM, cM := group(oMons), group(cMons)
	P("\n== K2. Monster names spawned by Crystal but never by us")
	var mk []string
	for k := range cM {
		if _, ok := oM[k]; !ok {
			mk = append(mk, k)
		}
	}
	sort.Slice(mk, func(i, j int) bool { return len(cM[mk[i]]) > len(cM[mk[j]]) })
	for _, k := range mk {
		l := cM[k]
		an, _ := cip.name(l[0].x, l[0].y, l[0].z)
		P("   %s x%d first %d,%d,%d (%s) | our monster Lua: %v | Crystal Lua: %v", l[0].name, len(l), l[0].x, l[0].y, l[0].z, an, yn(oML[k] != ""), yn(cML[k] != ""))
	}
	var omk []string
	for k, l := range oM {
		if _, ok := cM[k]; !ok {
			omk = append(omk, fmt.Sprintf("%s x%d", l[0].name, len(l)))
		}
	}
	sort.Strings(omk)
	P("Monster names spawned by us but not by Crystal: %d: %s", len(omk), strings.Join(omk, "; "))

	// spawn areas
	bl := map[uint64]*bst{}
	add := func(l []ourNpc, crystal bool) {
		for _, n := range l {
			k := bkey(n.x, n.y, n.z)
			s := bl[k]
			if s == nil {
				s = &bst{}
				bl[k] = s
			}
			if crystal {
				s.c++
			} else {
				s.o++
			}
		}
	}
	add(oMons, false)
	add(cMons, true)
	for _, side := range []struct {
		t       string
		crystal bool
	}{{"K3. Monster spawn areas only in Crystal (blocks with >= 3 Crystal monsters and none of ours)", true}, {"K4. Monster spawn areas only in ours", false}} {
		sel := func(s *bst) int {
			if side.crystal && s.o == 0 {
				return int(s.c)
			}
			if !side.crystal && s.c == 0 {
				return int(s.o)
			}
			return 0
		}
		regs := clusters(bl, sel, 3)
		tot := 0
		for _, r := range regs {
			tot += r.total
		}
		P("\n== %s: %d clusters, %d monsters", side.t, len(regs), tot)
		for i, r := range regs {
			if i >= 40 {
				break
			}
			src := cMons
			if !side.crystal {
				src = oMons
			}
			names := map[string]int{}
			for _, n := range src {
				if n.x >= r.x0 && n.x <= r.x1 && n.y >= r.y0 && n.y <= r.y1 && r.floors[n.z] > 0 {
					if s := bl[bkey(n.x, n.y, n.z)]; s != nil && sel(s) > 0 {
						names[n.name]++
					}
				}
			}
			// do we have tiles where these Crystal monsters stand?
			tilesO, tot2 := 0, 0
			if side.crystal {
				for _, n := range cMons {
					if s := bl[bkey(n.x, n.y, n.z)]; s != nil && sel(s) > 0 && n.x >= r.x0 && n.x <= r.x1 && n.y >= r.y0 && n.y <= r.y1 {
						tot2++
						if O.has(n.x, n.y, n.z) {
							tilesO++
						}
					}
				}
			}
			extra := ""
			if side.crystal {
				extra = fmt.Sprintf(" | our tile under %s of them", pc(tilesO, tot2))
			}
			P("%2d. %d monsters box %d,%d - %d,%d floors %v | %s%s\n    names: %s", i+1, r.total, r.x0, r.y0, r.x1, r.y1, r.floorList(), topNames(names, 8), extra, cip.regionNames(r, bl, sel))
		}
	}
	// other xml versions
	for _, f := range []string{filepath.Join(ext, `4.1.7`), filepath.Join(cmain, `data-global\world`)} {
		m, n := spawnFiles(f, "world")
		P("\nspawn xml in %s: %d monsters, %d npcs", f, len(m), len(n))
		nn := group(n)
		var add, rem []string
		for k, l := range nn {
			if _, ok := cN[k]; !ok {
				add = append(add, l[0].name)
			}
		}
		for k, l := range cN {
			if _, ok := nn[k]; !ok {
				rem = append(rem, l[0].name)
			}
		}
		sort.Strings(add)
		sort.Strings(rem)
		P("   NPC names here but not in the 4.1.7 git folder xml: %s", strings.Join(add, ", "))
		P("   NPC names in the 4.1.7 git folder xml but not here: %s", strings.Join(rem, ", "))
	}
}
