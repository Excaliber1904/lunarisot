package main

import (
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"time"
)

func mmWorld() {}

// runtime maps (quest / world_changes / annual_events) and custom
func otherMaps() []string {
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

// blockStats: 32x32-block clusters of a map per floor
func blockClusters(m *tmap, z int) [][4]int {
	type bk struct{ x, y int }
	set := map[bk]bool{}
	for k, c := range m.floors[z] {
		cx, cy := int(k>>16), int(k&0xFFFF)
		for i, v := range c {
			if v&tExists != 0 {
				x, y := cx*256+(i&255), cy*256+(i>>8)
				set[bk{x >> 5, y >> 5}] = true
			}
		}
	}
	// connected components with 8-neighbourhood and gap tolerance of 2 blocks
	seen := map[bk]bool{}
	var out [][4]int
	for b := range set {
		if seen[b] {
			continue
		}
		q := []bk{b}
		seen[b] = true
		r := [4]int{b.x, b.y, b.x, b.y}
		for len(q) > 0 {
			c := q[0]
			q = q[1:]
			r[0], r[1], r[2], r[3] = min(r[0], c.x), min(r[1], c.y), max(r[2], c.x), max(r[3], c.y)
			for dy := -3; dy <= 3; dy++ {
				for dx := -3; dx <= 3; dx++ {
					n := bk{c.x + dx, c.y + dy}
					if set[n] && !seen[n] {
						seen[n] = true
						q = append(q, n)
					}
				}
			}
		}
		out = append(out, [4]int{r[0] * 32, r[1] * 32, r[2]*32 + 31, r[3]*32 + 31})
	}
	sort.Slice(out, func(i, j int) bool { return out[i][0] < out[j][0] || out[i][0] == out[j][0] && out[i][1] < out[j][1] })
	return out
}

func otbmMain() {
	t0 := time.Now()
	apps := loadApps(nil)
	fmt.Printf("appearances: %d (%.1fs)\n", len(apps), time.Since(t0).Seconds())
	m := loadOTBM(filepath.Join(world, "otservbr.otbm"), apps)
	fmt.Printf("main map loaded %.1fs header %dx%d towns %d waypoints %d\n", time.Since(t0).Seconds(), m.hdrW, m.hdrH, len(m.towns), len(m.waypoints))
	total := 0
	for z := 0; z < 16; z++ {
		total += m.count[z]
		fmt.Printf("z%02d tiles %9d bbox %d,%d - %d,%d\n", z, m.count[z], m.minX[z], m.minY[z], m.maxX[z], m.maxY[z])
		for _, c := range blockClusters(m, z) {
			if c[0] < 31000 || c[1] < 30000 || c[2] > 35000 || c[3] > 34000 {
				fmt.Printf("      outlier cluster %v\n", c)
			}
		}
	}
	fmt.Printf("total %d\n", total)
	for _, p := range otherMaps() {
		o := loadOTBM(p, apps)
		rel, _ := filepath.Rel(world, p)
		fmt.Printf("%s\n", rel)
		for z := 0; z < 16; z++ {
			if o.count[z] > 0 {
				fmt.Printf("   z%02d %7d bbox %d,%d - %d,%d clusters %v\n", z, o.count[z], o.minX[z], o.minY[z], o.maxX[z], o.maxY[z], blockClusters(o, z))
			}
		}
	}
	names := make([]string, 0)
	for n, t := range m.towns {
		names = append(names, fmt.Sprintf("%3d %-22s %d,%d,%d", t[3], n, t[0], t[1], t[2]))
	}
	sort.Strings(names)
	fmt.Println(strings.Join(names, "\n"))
}


