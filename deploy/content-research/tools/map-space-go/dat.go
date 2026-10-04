package main

import (
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"strings"
)

type cipArea struct {
	id, typ  int
	name     string
	subs     []int
	pos      [3]int
	hidden   int
	npcs     int
	missing  []string
	noScript []string
	moved    []string
}

type cipSub struct {
	id, f1, x, y, z, w, h int
	file                  string
	area                  int
	mask                  []bool
}

type cipNpc struct {
	name    string
	x, y, z int
	sub     int
}

type cipData struct {
	areas  map[int]*cipArea
	subs   map[int]*cipSub
	npcs   []cipNpc
	bounds [6]int
}

func pos3(b []byte) [3]int {
	var p [3]int
	fields(b, func(n, w int, v uint64, _ []byte) {
		if n >= 1 && n <= 3 {
			p[n-1] = int(v)
		}
	})
	return p
}

func loadCipData(withMasks bool) *cipData {
	m, _ := filepath.Glob(filepath.Join(assets, "map-*.dat"))
	raw, err := os.ReadFile(m[0])
	must(err)
	cd := &cipData{areas: map[int]*cipArea{}, subs: map[int]*cipSub{}}
	fields(raw, func(num, wire int, v uint64, d []byte) {
		switch num {
		case 1:
			a := &cipArea{}
			fields(d, func(n, w int, v uint64, dd []byte) {
				switch n {
				case 1:
					a.id = int(v)
				case 2:
					a.name = string(dd)
				case 3:
					a.typ = int(v)
				case 4:
					if w == 0 {
						a.subs = append(a.subs, int(v))
					} else { // packed
						for i := 0; i < len(dd); {
							x, n2, err := readVarint(dd, i)
							if err != nil {
								break
							}
							a.subs = append(a.subs, int(x))
							i = n2
						}
					}
				case 5:
					a.pos = pos3(dd)
				case 6:
					a.hidden = int(v)
				}
			})
			cd.areas[a.id] = a
		case 2:
			var n cipNpc
			fields(d, func(f, w int, v uint64, dd []byte) {
				switch f {
				case 1:
					n.name = string(dd)
				case 2:
					p := pos3(dd)
					n.x, n.y, n.z = p[0], p[1], p[2]
				case 3:
					n.sub = int(v)
				}
			})
			cd.npcs = append(cd.npcs, n)
		case 3:
			s := &cipSub{area: -1}
			fields(d, func(f, w int, v uint64, dd []byte) {
				switch f {
				case 1:
					s.f1 = int(v)
				case 2:
					p := pos3(dd)
					s.x, s.y, s.z = p[0], p[1], p[2]
				case 3:
					s.file = string(dd)
				case 4:
					s.w = int(v)
				case 5:
					s.h = int(v)
				case 6:
					s.id = int(v)
				}
			})
			cd.subs[s.id] = s
		case 4:
			p := pos3(d)
			cd.bounds[0], cd.bounds[1], cd.bounds[2] = p[0], p[1], p[2]
		case 5:
			p := pos3(d)
			cd.bounds[3], cd.bounds[4], cd.bounds[5] = p[0], p[1], p[2]
		}
	})
	for _, a := range cd.areas {
		for _, s := range a.subs {
			if cd.subs[s] != nil {
				cd.subs[s].area = a.id
			}
		}
	}
	if withMasks {
		for _, s := range cd.subs {
			raw, err := os.ReadFile(filepath.Join(assets, s.file))
			if err != nil {
				continue
			}
			out, err := decodeCip(raw)
			if err != nil {
				continue
			}
			bi, err := parseBMP(out)
			if err != nil {
				continue
			}
			s.mask = make([]bool, bi.w*bi.h)
			s.w, s.h = bi.w, bi.h
			for y := 0; y < bi.h; y++ {
				for x := 0; x < bi.w; x++ {
					c := bi.pixel(out, x, y)
					s.mask[y*bi.w+x] = c.A > 0 && c.R > 0
				}
			}
		}
	}
	return cd
}

type ourNpc struct {
	name    string
	x, y, z int
}

var reNpcAttr = regexp.MustCompile(`(\w+)="([^"]*)"`)

func loadOurNpcs(files ...string) []ourNpc {
	var out []ourNpc
	for _, f := range files {
		raw, err := os.ReadFile(f)
		if err != nil {
			continue
		}
		var cx, cy, cz int
		for _, line := range strings.Split(string(raw), "\n") {
			a := map[string]string{}
			for _, m := range reNpcAttr.FindAllStringSubmatch(line, -1) {
				a[m[1]] = m[2]
			}
			if _, ok := a["centerx"]; ok {
				cx, cy, cz = atoi(a["centerx"]), atoi(a["centery"]), atoi(a["centerz"])
				continue
			}
			if a["name"] != "" && a["x"] != "" {
				out = append(out, ourNpc{a["name"], cx + atoi(a["x"]), cy + atoi(a["y"]), cz})
			}
		}
	}
	return out
}

func atoi(s string) int {
	n, neg := 0, false
	for i, c := range s {
		if i == 0 && c == '-' {
			neg = true
			continue
		}
		if c < '0' || c > '9' {
			break
		}
		n = n*10 + int(c-'0')
	}
	if neg {
		return -n
	}
	return n
}

func npcScriptNames() map[string]bool {
	re := regexp.MustCompile(`internalNpcName\s*=\s*"([^"]+)"`)
	out := map[string]bool{}
	filepath.Walk(filepath.Join(filepath.Dir(world), "npc"), func(p string, info os.FileInfo, err error) error {
		if err != nil || info.IsDir() || !strings.HasSuffix(p, ".lua") {
			return nil
		}
		raw, _ := os.ReadFile(p)
		for _, m := range re.FindAllStringSubmatch(string(raw), -1) {
			out[strings.ToLower(m[1])] = true
		}
		return nil
	})
	return out
}

func allNpcXml() []string {
	var files []string
	filepath.Walk(world, func(p string, info os.FileInfo, err error) error {
		if err == nil && !info.IsDir() && strings.HasSuffix(p, "-npc.xml") {
			files = append(files, p)
		}
		return nil
	})
	return files
}

//DATMAIN
func dedup(s []string) []string {
	m := map[string]int{}
	var order []string
	for _, x := range s {
		if m[x] == 0 {
			order = append(order, x)
		}
		m[x]++
	}
	out := make([]string, 0, len(order))
	for _, x := range order {
		if m[x] > 1 {
			out = append(out, fmt.Sprintf("%s x%d", x, m[x]))
		} else {
			out = append(out, x)
		}
	}
	return out
}
