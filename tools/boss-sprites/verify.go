package main

// verify: a build (or an installed client) is checked against its base the hard way (and was itself reviewed
// adversarially, 2026-10-07, for checks that could never fail):
//   - CipSoft's appearances and staticdata are byte-identical prefixes of ours; what follows parses as our records only,
//     in our id ranges, none already CipSoft's, every id list still sorted, the test ids only in a test build;
//   - every record has all of its source's frame groups and frames, at most 4096 sprites, every frame decodes back
//     from our sheets to its source PNG exactly, and the whole record is byte for byte what its source gives now (the
//     sources are required: a record without a source fails, and so does a source missing from the build);
//   - every race is byte for byte what its source gives now, and looks like one of this build's outfits;
//   - every one of our sheets decodes under CipSoft's strict pixel rule and every file name carries its own SHA-256;
//   - the catalog names our two files exactly once, lists our sheets with their ranges and, without them, is the base's
//     text byte for byte; assets.json parses, its .sha256 matches, and it lists our files with their true hash and size.
// diff: two appearances files record by record (added, removed, changed), to prove nothing else changed.

import (
	"bytes"
	"fmt"
	"image"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

type checker struct {
	fails  []string
	notes  []string
	checks int
}

func (c *checker) ok(cond bool, format string, a ...any) {
	c.checks++
	if !cond {
		c.fails = append(c.fails, fmt.Sprintf(format, a...))
	}
}

func (c *checker) note(format string, a ...any) { c.notes = append(c.notes, fmt.Sprintf(format, a...)) }

// verifyBinary: our appearances, staticdata and sheets (data: their bytes by name) against base b and the sources
func verifyBinary(c *checker, m *manifest, data map[string][]byte, b *base, specs []*objectSpec) {
	c.ok(checkOurNames(m) == nil, "the manifest names files that are not ours")
	c.ok(m.Base.Appearances == b.appName && m.Base.Staticdata == b.sdName, "the build's base (%s, %s) is not this base (%s, %s)", m.Base.Appearances, m.Base.Staticdata, b.appName, b.sdName)
	c.ok(len(m.SheetRanges) == len(m.Files.Sheets), "the manifest lists %d sheets and %d ranges", len(m.Files.Sheets), len(m.SheetRanges))
	for n, d := range data {
		c.ok(strings.Contains(n, sha(d)), "%s: its name does not carry its SHA-256", n)
	}

	// appearances
	app := data[m.Files.Appearances]
	c.ok(len(app) > len(b.appBytes) && bytes.Equal(app[:len(b.appBytes)], b.appBytes), "CipSoft's appearances are not an unchanged prefix of ours")
	ourRecords := map[string][]byte{}
	ourOutfits := map[int]bool{}
	if len(app) > len(b.appBytes) {
		tail, err := parseFields(app[len(b.appBytes):])
		c.ok(err == nil, "our appended records do not parse: %v", err)
		for _, f := range tail {
			kind := map[int]string{1: "object", 2: "outfit", 3: "effect"}[f.num]
			c.ok(kind != "" && f.wire == 2, "an appended field %d (wire %d) is not an object, outfit or effect", f.num, f.wire)
			if kind == "" {
				continue
			}
			id, err := recordID(f.data)
			c.ok(err == nil, "an appended %s has no id", kind)
			r := idRanges[kind]
			c.ok(id >= r[0] && id <= r[1], "%s %d is outside our range %d-%d", kind, id, r[0], r[1])
			c.ok(id != r[1] || m.Test, "%s %d is the TEST id, in a build that is not a test build", kind, id)
			k := fmt.Sprintf("%s %d", kind, id)
			c.ok(ourRecords[k] == nil, "%s appended twice", k)
			ourRecords[k] = f.data
			if kind == "outfit" {
				ourOutfits[id] = true
			}
		}
	}
	all, _, err := idsOf(app)
	c.ok(err == nil, "our appearances do not parse: %v", err)
	baseIDs, baseFlags, _ := idsOf(b.appBytes)
	if all != nil {
		for num, kind := range map[int]string{1: "object", 2: "outfit", 3: "effect"} {
			c.ok(len(all[num]) == len(baseIDs[num])+countKind(ourRecords, kind), "%s count: %d, expected CipSoft's %d plus ours", kind, len(all[num]), len(baseIDs[num]))
		}
	}
	c.ok(sortedKinds(app), "an id list is no longer sorted (the Standard Client may rely on it)")
	for _, o := range m.Objects {
		c.ok(ourRecords[fmt.Sprintf("%s %d", o.Kind, o.ID)] != nil, "the manifest's %s %d is not in the appearances", o.Kind, o.ID)
	}
	c.ok(len(m.Objects) == len(ourRecords), "the manifest lists %d objects, the appearances add %d", len(m.Objects), len(ourRecords))

	// staticdata
	type raceRec struct {
		num  int
		data []byte
	}
	ourRaces := map[int]raceRec{}
	if m.Files.Staticdata != b.sdName {
		sd := data[m.Files.Staticdata]
		c.ok(len(sd) > len(b.sdBytes) && bytes.Equal(sd[:len(b.sdBytes)], b.sdBytes), "CipSoft's staticdata is not an unchanged prefix of ours")
		if len(sd) > len(b.sdBytes) {
			tail, err := parseFields(sd[len(b.sdBytes):])
			c.ok(err == nil, "our races do not parse: %v", err)
			for _, f := range tail {
				c.ok(f.wire == 2 && (f.num == 1 || f.num == 4), "an appended staticdata field %d is not a creature or a boss", f.num)
				cf, _ := parseFields(f.data)
				id, _ := firstVarint(cf, 1)
				r := idRanges["race"]
				c.ok(int(id) >= r[0] && int(id) <= r[1], "race %d is outside our range", id)
				c.ok(int(id) != r[1] || m.Test, "race %d is the TEST race, in a build that is not a test build", id)
				c.ok(ourRaces[int(id)].data == nil, "race %d appended twice", id)
				ourRaces[int(id)] = raceRec{f.num, f.data}
				look, _ := firstData(cf, 3)
				lf, _ := parseFields(look)
				lt, _ := firstVarint(lf, 1)
				c.ok(ourOutfits[int(lt)], "race %d looks like outfit %d, which is not one of this build's outfits", id, lt)
			}
		}
	}

	// sheets
	sheetImgs := map[int]*image.NRGBA{}
	type rng struct{ first, last, st int }
	var ours []rng
	for i, s := range m.Files.Sheets {
		if i >= len(m.SheetRanges) {
			break
		}
		r := m.SheetRanges[i]
		img, err := decodeSheet(data[s], true)
		c.ok(err == nil, "%s: %v", s, err)
		if err == nil {
			sheetImgs[r[1]] = img
		}
		w, h := spriteDims(r[0])
		c.ok(r[0] == 0 || r[0] == 3, "%s: sheet type %d (ours are 0 or 3)", s, r[0])
		c.ok(r[2]-r[1]+1 <= (sheetSize/w)*(sheetSize/h) && r[2] >= r[1], "%s: range %d-%d does not fit its sheet", s, r[1], r[2])
		ours = append(ours, rng{r[1], r[2], r[0]})
	}
	sort.Slice(ours, func(i, j int) bool { return ours[i].first < ours[j].first })
	for i := 1; i < len(ours); i++ {
		c.ok(ours[i].first == ours[i-1].last+1, "our sprite ids are not contiguous at %d", ours[i].first)
	}
	if len(ours) > 0 {
		c.ok(ours[0].first == spriteStart, "our sprite ids start at %d, not %d", ours[0].first, spriteStart)
	}
	sprite := func(id int) (*image.NRGBA, int, bool) {
		for _, r := range ours {
			if id >= r.first && id <= r.last {
				img := sheetImgs[r.first]
				if img == nil {
					return nil, 0, false
				}
				w, h := spriteDims(r.st)
				k := id - r.first
				x, y := (k%(sheetSize/w))*w, (k/(sheetSize/w))*h
				return img.SubImage(image.Rect(x, y, x+w, y+h)).(*image.NRGBA), w, true
			}
		}
		return nil, 0, false
	}

	// every record against its source: the groups, the frame count, every frame's pixels, and the whole record as the
	// source encodes it now (a build older than a change of flags, frame times, name or pictures is refused)
	byKey := map[string]*objectSpec{}
	for _, s := range specs {
		byKey[fmt.Sprintf("%s %d", s.Kind, s.ID)] = s
	}
	compared, expected := 0, 0
	for k, rec := range ourRecords {
		groups := recordGroups(rec)
		total := 0
		for _, g := range groups {
			total += len(g)
		}
		c.ok(total <= 4096, "%s has %d sprites (the Lunaris Client stops loading every appearance above 4096)", k, total)
		s := byKey[k]
		c.ok(s != nil, "%s has no source (deploy/assets/lunaris/<name>/object.json, or -test for the test objects)", k)
		if s == nil {
			continue
		}
		shapes := len(groups) == len(s.groups)
		c.ok(shapes, "%s has %d frame groups, its source %d", k, len(groups), len(s.groups))
		for gi, g := range groups {
			if gi >= len(s.groups) {
				break
			}
			sg := s.groups[gi]
			expected += sg.phases * sg.px
			if len(g) != sg.phases*sg.px {
				shapes = false
			}
			c.ok(len(g) == sg.phases*sg.px, "%s group %d has %d sprites, its source %d", k, gi, len(g), sg.phases*sg.px)
			for i, id := range g {
				img, size, found := sprite(id)
				c.ok(found, "%s uses sprite %d, which is in none of our sheets", k, id)
				c.ok(!found || size == s.Size, "%s: sprite %d is %d px, its source %d px", k, id, size, s.Size)
				p, d := i/sg.px, i%sg.px
				if !found || p >= sg.phases || size != s.Size {
					continue
				}
				c.ok(samePixels(img, sg.frames[p][d]), "%s group %d phase %d direction %d differs from its source", k, gi, p, d)
				compared++
			}
		}
		if shapes {
			want, err := encodeRecord(s, groups, baseFlags)
			c.ok(err == nil && bytes.Equal(want, rec), "%s: its record differs from what its source gives now (flags, frame times, name or boxes changed since the build?)", k)
		}
	}
	c.ok(compared == expected, "%d of %d frames compared with their sources", compared, expected)
	// every source is in the build, with its race exactly as the source gives it now; no race without a source
	raced := map[int]bool{}
	for _, s := range specs {
		k := fmt.Sprintf("%s %d", s.Kind, s.ID)
		c.ok(ourRecords[k] != nil, "%s (%s) is not in the build: the build is older than the sources", k, s.slug)
		// the source's flags as a build checks them (the L4 review, 2026-10-07: a build made by an exe from before a
		// check, or by hand, verifies and installs only if its sources pass today's checks)
		flagErr := checkFlags(s, baseIDs[1], baseFlags)
		c.ok(flagErr == nil, "%s (%s): %v", k, s.slug, flagErr)
		if s.Race == nil {
			continue
		}
		raced[s.Race.ID] = true
		want := 1
		if s.Race.Boss {
			want = 4
		}
		r, ok := ourRaces[s.Race.ID]
		c.ok(ok && r.num == want && bytes.Equal(r.data, encodeRace(s.Race, s.ID)), "race %d (%s) differs from what its source gives now", s.Race.ID, s.slug)
	}
	for id := range ourRaces {
		c.ok(raced[id], "race %d has no source", id)
	}
	c.note("%d of our records, %d sheets, sprites %d-%d, %d frames compared with their sources", len(ourRecords), len(ours), m.Sprites[0], m.Sprites[1], compared)
}

// verifyBuild: a build folder (everything inside it) against base b and the sources
func verifyBuild(dir string, b *base, specs []*objectSpec) *checker {
	c := &checker{}
	m, data, err := readBuild(dir)
	c.ok(err == nil, "the build folder: %v", err)
	if err != nil {
		return c
	}
	verifyBinary(c, m, data, b, specs)
	srv, err := readServerCopy(dir, m)
	c.ok(err == nil, "%v", err)
	verifyServerCopy(c, m, data[m.Files.Appearances], b, specs, srv)
	cat, err := os.ReadFile(filepath.Join(dir, "catalog-content.json"))
	c.ok(err == nil, "catalog-content.json: %v", err)
	at, _ := os.ReadFile(filepath.Join(dir, "assets.json"))
	ash, _ := os.ReadFile(filepath.Join(dir, "assets.json.sha256"))
	verifyTexts(c, string(cat), string(at), string(ash), m, b, data)
	return c
}

// verifyInstalled: an installed client folder against its base (as resolveBase rebuilds it) and the sources
func verifyInstalled(root string, specs []*objectSpec) *checker {
	c := &checker{}
	b, err := resolveBase(root)
	c.ok(err == nil, "%v", err)
	if err != nil || b.prev == nil {
		c.ok(b != nil && b.prev != nil, "nothing of ours is installed in %s", root)
		return c
	}
	m, data, err := readBuild(assetsDir(root))
	c.ok(err == nil, "the installed files: %v", err)
	if err != nil {
		return c
	}
	verifyBinary(c, m, data, b, specs)
	cat, _ := os.ReadFile(filepath.Join(assetsDir(root), "catalog-content.json"))
	at, _ := os.ReadFile(filepath.Join(root, "assets.json"))
	ash, _ := os.ReadFile(filepath.Join(root, "assets.json.sha256"))
	verifyTexts(c, string(cat), string(at), string(ash), m, b, data)
	srv, foreign, err := serverFiles(m, root)
	c.ok(err == nil, "the server files: %v", err)
	if foreign {
		c.note("the manifest was written for another client folder (this one is a copy?): its server files are not checked here")
	}
	// what the server files must hold: the clients' appearances, or the server's copy the sources give now (R12),
	// which the installed manifest must name (the copy itself is never kept in the client)
	app := data[m.Files.Appearances]
	want, _, err := serverAppearances(app, len(b.appBytes), specs)
	c.ok(err == nil, "the server's copy: %v", err)
	if err != nil {
		want = app
	}
	wantName := ""
	if !bytes.Equal(want, app) {
		wantName = "appearances-" + sha(want) + ".dat"
	}
	c.ok(m.Files.ServerAppearances == wantName, "the installed manifest's server copy is %q, the sources give %q now (serverMarket changed since the install?): build and install", m.Files.ServerAppearances, wantName)
	c.ok(strings.Join(m.ServerMarketOff, ",") == strings.Join(offKeys(specs), ","), "the installed manifest keeps Market trading off the server for [%s], the sources for [%s]: build and install", strings.Join(m.ServerMarketOff, ", "), strings.Join(offKeys(specs), ", "))
	for _, s := range srv {
		cur, err := os.ReadFile(s.path)
		c.ok(err == nil && bytes.Equal(cur, want), "the server file %s is not the server's copy of our appearances", s.path)
	}
	return c
}

func countKind(recs map[string][]byte, kind string) int {
	n := 0
	for k := range recs {
		if strings.HasPrefix(k, kind+" ") {
			n++
		}
	}
	return n
}

func sortedKinds(app []byte) bool {
	fs, err := parseFields(app)
	if err != nil {
		return false
	}
	last := map[int]int{}
	for _, f := range fs {
		if f.wire != 2 || f.num < 1 || f.num > 4 {
			continue
		}
		id, err := recordID(f.data)
		if err != nil || id < last[f.num] {
			return false
		}
		last[f.num] = id
	}
	return true
}

// recordGroups: the sprite ids of each frame group of a record, in order
func recordGroups(rec []byte) [][]int {
	fs, _ := parseFields(rec)
	var out [][]int
	for _, f := range fs {
		if f.num != 2 || f.wire != 2 {
			continue
		}
		g, _ := parseFields(f.data)
		si, _ := firstData(g, 3)
		sf, _ := parseFields(si)
		var ids []int
		for _, x := range sf {
			if x.num == 5 && x.wire == 0 {
				ids = append(ids, int(x.v))
			}
		}
		out = append(out, ids)
	}
	return out
}

func samePixels(a, b *image.NRGBA) bool {
	w, h := a.Bounds().Dx(), a.Bounds().Dy()
	if w != b.Bounds().Dx() || h != b.Bounds().Dy() {
		return false
	}
	for y := 0; y < h; y++ {
		for x := 0; x < w; x++ {
			p := a.NRGBAAt(a.Bounds().Min.X+x, a.Bounds().Min.Y+y)
			q := b.NRGBAAt(b.Bounds().Min.X+x, b.Bounds().Min.Y+y)
			if (p.A == 0) != (q.A == 0) || (p.A != 0 && (p.R != q.R || p.G != q.G || p.B != q.B)) {
				return false
			}
		}
	}
	return true
}

// diffAppearances: every record of a against b, by kind and id
func diffAppearances(a, b []byte) ([]string, error) {
	load := func(x []byte) (map[string][]byte, error) {
		fs, err := parseFields(x)
		if err != nil {
			return nil, err
		}
		m := map[string][]byte{}
		for _, f := range fs {
			if f.wire != 2 {
				continue
			}
			if f.num == 5 {
				m["special"] = f.data
				continue
			}
			id, err := recordID(f.data)
			if err != nil {
				return nil, err
			}
			m[fmt.Sprintf("%s %d", map[int]string{1: "object", 2: "outfit", 3: "effect", 4: "missile"}[f.num], id)] = f.data
		}
		return m, nil
	}
	ma, err := load(a)
	if err != nil {
		return nil, err
	}
	mb, err := load(b)
	if err != nil {
		return nil, err
	}
	var added, removed, changed []string
	for k, v := range mb {
		if old, ok := ma[k]; !ok {
			added = append(added, k)
		} else if !bytes.Equal(old, v) {
			changed = append(changed, k)
		}
	}
	for k := range ma {
		if _, ok := mb[k]; !ok {
			removed = append(removed, k)
		}
	}
	sort.Strings(added)
	sort.Strings(removed)
	sort.Strings(changed)
	same := len(ma) - len(removed) - len(changed)
	return []string{
		fmt.Sprintf("records: %d before, %d after; unchanged %d", len(ma), len(mb), same),
		fmt.Sprintf("added (%d): %s", len(added), strings.Join(added, ", ")),
		fmt.Sprintf("removed (%d): %s", len(removed), strings.Join(removed, ", ")),
		fmt.Sprintf("changed (%d): %s", len(changed), strings.Join(changed, ", ")),
	}, nil
}
