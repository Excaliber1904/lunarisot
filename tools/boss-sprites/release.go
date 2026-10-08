package main

// release: the client files that reach players, from the release list (deploy/release/release-list.json; the owner's
// D101, 2026-10-07; deploy/RELEASE-BUILD-CHAT-PROMPT.md part B). A release folder holds:
//   client\                 a copy of the client folder: CipSoft's base files (as resolveBase finds them under any
//                           install of ours) plus only the objects the list launches, built on that base; the personal
//                           folders and settings left out; never a lunaris-* or *.s1tmp file
//   server\appearances.dat  the server's appearances that go with it (CipSoft's when nothing is launched; else the
//                           build's server copy, server.go)
//   release.json            what it holds (no paths of this PC)
//   boss-sprites-release.txt  the marker: only a folder with it (and only these entries) is ever replaced
// Held content never goes in: a launch entry whose source carries a "hold" (in -src or the canonical sources), or one a
// "held" entry names (by source or by id: the Phase Regalia, paused by D93), is refused, as is a source that does not
// exist or is named twice. Everything else of ours that the client has installed is left out and named. The folder is
// written beside the target first, checked file by file against the client and the plan (verifyRelease), and only
// then put in place; the client and its server files are only read. With nothing launched (2026-10-07) the release
// client is the client folder as it was before any install of ours, byte for byte.

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"
)

type releaseLine struct {
	File string   `json:"file"`
	Text []string `json:"text"`
}

// releaseEntry: one entry of the list. A launch entry names what launches of ours: object sources (folders of
// deploy\assets\lunaris), custom maps, Quest Log modules and achievements of ours; a held entry what stays out: object
// sources and ids, items.xml ids, datapack files and lines, creature types, Lua globals, talkactions (read by
// tools/release/release-datapack.php)
type releaseEntry struct {
	What         string        `json:"what"`
	Decision     string        `json:"decision"`
	Sources      []string      `json:"sources"`
	Objects      []string      `json:"objects"`
	Maps         []string      `json:"maps"`
	QuestLog     []int         `json:"questLog"`
	Achievements []int         `json:"achievements"`
	Items        []string      `json:"items"`
	Files        []string      `json:"files"`
	Lines        []releaseLine `json:"lines"`
	Creatures    []string      `json:"creatures"`
	Globals      []string      `json:"globals"`
	Talkactions  []string      `json:"talkactions"`
}

type releaseMinimap struct {
	What        string   `json:"what"`
	Decision    string   `json:"decision"`
	HiddenUntil string   `json:"hiddenUntil"`
	Rows        []string `json:"rows"`
}

type releaseList struct {
	About   []string         `json:"about"`
	Stage   string           `json:"stage"`
	Launch  []releaseEntry   `json:"launch"`
	Held    []releaseEntry   `json:"held"`
	Minimap []releaseMinimap `json:"minimap"`
}

// an id range of ours: kind, first, last
type releaseIDs struct {
	kind        string
	first, last int
	entry       *releaseEntry
}

var releaseObjectPattern = regexp.MustCompile(`^(object|outfit|effect|race):(\d+)(?:-(\d+))?$`)

// parseReleaseObjects: "kind:id" or "kind:first-last", inside our ranges (spec.go idRanges)
func parseReleaseObjects(e *releaseEntry) ([]releaseIDs, error) {
	var out []releaseIDs
	for _, s := range e.Objects {
		m := releaseObjectPattern.FindStringSubmatch(s)
		if m == nil {
			return nil, fmt.Errorf("%q: name objects as kind:id or kind:first-last (object, outfit, effect or race)", s)
		}
		first, _ := strconv.Atoi(m[2])
		last := first
		if m[3] != "" {
			last, _ = strconv.Atoi(m[3])
		}
		r := idRanges[m[1]]
		if last < first || first < r[0] || last > r[1] {
			return nil, fmt.Errorf("%q: not a range inside LunarisOT's %s ids %d-%d", s, m[1], r[0], r[1])
		}
		out = append(out, releaseIDs{m[1], first, last, e})
	}
	return out, nil
}

// readReleaseList: the list, strictly: known keys only, one JSON value, a stage, every entry with what and its
// decision, the held-only fields never in a launch entry (a launch entry that names files or lines would read as if
// they launched), ids in our ranges, minimap rows that come off at a stage
func readReleaseList(path string) (*releaseList, error) {
	raw, err := os.ReadFile(path)
	if err != nil {
		return nil, fmt.Errorf("the release list: %w", err)
	}
	dec := json.NewDecoder(bytes.NewReader(raw))
	dec.DisallowUnknownFields()
	l := &releaseList{}
	if err := dec.Decode(l); err != nil {
		return nil, fmt.Errorf("the release list %s: %w", path, err)
	}
	if dec.More() {
		return nil, fmt.Errorf("the release list %s: more than one JSON value", path)
	}
	if l.Stage != "beta" && l.Stage != "launch" {
		return nil, fmt.Errorf("the release list's stage is %q: beta or launch", l.Stage)
	}
	check := func(e *releaseEntry, where string) error {
		if strings.TrimSpace(e.What) == "" || strings.TrimSpace(e.Decision) == "" {
			return fmt.Errorf("a %s entry without what it is or the decision behind it (%q, %q)", where, e.What, e.Decision)
		}
		if _, err := parseReleaseObjects(e); err != nil {
			return fmt.Errorf("%s entry %q: %w", where, e.What, err)
		}
		return nil
	}
	for i := range l.Launch {
		e := &l.Launch[i]
		if err := check(e, "launch"); err != nil {
			return nil, err
		}
		if len(e.Objects)+len(e.Items)+len(e.Files)+len(e.Lines)+len(e.Creatures)+len(e.Globals)+len(e.Talkactions) > 0 {
			return nil, fmt.Errorf("launch entry %q names objects, items, files, lines, creatures, globals or talkactions: those are held entries' (a launch entry names sources, maps, questLog, achievements)", e.What)
		}
	}
	for i := range l.Held {
		e := &l.Held[i]
		if err := check(e, "held"); err != nil {
			return nil, err
		}
		if len(e.Maps)+len(e.QuestLog) > 0 {
			return nil, fmt.Errorf("held entry %q names maps or questLog: those are launch entries' (a map or Quest Log module of ours that no launch entry names is held already)", e.What)
		}
	}
	for _, m := range l.Minimap {
		if strings.TrimSpace(m.What) == "" || strings.TrimSpace(m.Decision) == "" || m.HiddenUntil != "launch" || len(m.Rows) == 0 {
			return nil, fmt.Errorf("minimap entry %q: what, decision, hiddenUntil \"launch\" and its rows", m.What)
		}
	}
	return l, nil
}

const releaseMarker = "boss-sprites-release.txt"

// what a release copy of a client folder leaves out: the assets (written from the plan) and CipSoft's personal folders
// (cache, characters, crash dumps, logs, the explored minimap, screenshots; client-assets.ps1 leaves the same out of
// the Standard Client's zip), assets.json and its .sha256 (written from the plan), the login settings
var releaseSkipDirs = map[string]bool{"assets": true, "cache": true, "characterdata": true, "crashdump": true, "log": true, "minimap": true, "screenshots": true}
var releaseSkipFiles = map[string]bool{"assets.json": true, "assets.json.sha256": true, "conf/clientoptions.json": true}

// the map files the clients read by name, which the catalog may not list (client-assets.ps1's pattern)
var releaseMapFile = regexp.MustCompile(`^(minimap|satellite|subarea)-[^\\/]+\.bmp\.lzma$`)

// releaseSkip: whether rel (slashes, relative to the client folder) stays out of the copy (assets aside: they are
// written from the plan)
func releaseSkip(rel string, dir bool) bool {
	low := strings.ToLower(rel)
	if !strings.Contains(low, "/") && dir && releaseSkipDirs[low] {
		return true
	}
	return !dir && releaseSkipFiles[low]
}

// releasePlan: what a release folder holds, worked out before anything is written
type releasePlan struct {
	list     *releaseList
	listSha  string
	b        *base
	specs    []*objectSpec
	res      *buildOut // nil when nothing is launched
	catalog  string    // the release client's texts
	assets   string
	app, sd  []byte // the release client's appearances and staticdata
	server   []byte // the server's appearances
	ours     map[string][]byte // our files in the release client's assets (none when nothing is launched)
	baseFile []string          // the client's files copied into the release's assets (the base catalog's and the map files)
	other    []string          // the client's files outside assets copied (slashes, relative)
	launched []string          // "kind:id (source)"
	leftOut  []string          // installed objects left out, and why
}

// heldIDs: the entry of the list that holds kind:id, or nil
func heldIDs(l *releaseList, kind string, id int) *releaseEntry {
	for i := range l.Held {
		ids, _ := parseReleaseObjects(&l.Held[i])
		for _, r := range ids {
			if r.kind == kind && id >= r.first && id <= r.last {
				return &l.Held[i]
			}
		}
	}
	return nil
}

// planRelease: the release of client from the list, from src's sources (and the canonical sources' holds)
func planRelease(listPath, client, src string) (*releasePlan, error) {
	l, err := readReleaseList(listPath)
	if err != nil {
		return nil, err
	}
	raw, _ := os.ReadFile(listPath)
	p := &releasePlan{list: l, listSha: sha(raw)}
	// the launched sources: each exists once, is no test object, carries no hold, and no held entry names it
	all, err := decodeSpecs(src)
	if err != nil {
		return nil, err
	}
	bySlug := map[string]*objectSpec{}
	for _, s := range all {
		bySlug[s.slug] = s
	}
	holds, err := allHolds([]string{src})
	if err != nil {
		return nil, err
	}
	heldSlug := map[string]*releaseEntry{}
	for i := range l.Held {
		for _, s := range l.Held[i].Sources {
			heldSlug[s] = &l.Held[i]
		}
	}
	seen := map[string]bool{}
	for _, e := range l.Launch {
		for _, name := range e.Sources {
			if seen[name] {
				return nil, fmt.Errorf("the release list launches the source %q twice", name)
			}
			seen[name] = true
			s := bySlug[name]
			if s == nil {
				return nil, fmt.Errorf("the release list launches the source %q (%s), which is not in %s", name, e.Decision, src)
			}
			// (a hold in -src or in the canonical sources: allHolds reads both)
			if h, ok := holds[heldKey(s)]; ok {
				return nil, fmt.Errorf("the release list launches %s (%s), which a sources folder holds: %s", name, heldKey(s), h)
			}
			if h := heldSlug[name]; h != nil {
				return nil, fmt.Errorf("the release list launches %s, which its held entry %q keeps out (%s)", name, h.What, h.Decision)
			}
			if h := heldIDs(l, s.Kind, s.ID); h != nil {
				return nil, fmt.Errorf("the release list launches %s (%s), which its held entry %q keeps out (%s)", name, heldKey(s), h.What, h.Decision)
			}
			if s.Race != nil {
				if h := heldIDs(l, "race", s.Race.ID); h != nil {
					return nil, fmt.Errorf("the release list launches %s with race %d, which its held entry %q keeps out (%s)", name, s.Race.ID, h.What, h.Decision)
				}
			}
			if err := s.loadFrames(); err != nil {
				return nil, fmt.Errorf("%s: %w", name, err)
			}
			p.specs = append(p.specs, s)
			p.launched = append(p.launched, fmt.Sprintf("%s (%s, %s)", heldKey(s), name, e.Decision))
		}
	}
	sort.Strings(p.launched)

	if err := checkUnlocked(client); err != nil {
		return nil, err
	}
	if p.b, err = resolveBase(client); err != nil {
		return nil, err
	}
	b := p.b
	if b.assetsText == "" {
		return nil, errors.New("the client folder has no assets.json: a release copy needs CipSoft's list of its files")
	}
	p.ours = map[string][]byte{}
	if len(p.specs) == 0 {
		p.catalog, p.assets, p.app, p.sd, p.server = b.catalogText, b.assetsText, b.appBytes, b.sdBytes, b.appBytes
	} else {
		if p.res, err = build(b, p.specs, false); err != nil {
			return nil, err
		}
		m := &p.res.man
		for n, d := range p.res.files {
			if n != m.Files.ServerAppearances {
				p.ours[n] = d
			}
		}
		p.catalog, p.assets = p.res.catalogText, p.res.assetsText
		p.app = p.res.files[m.Files.Appearances]
		p.sd = b.sdBytes
		if m.Files.Staticdata != b.sdName {
			p.sd = p.res.files[m.Files.Staticdata]
		}
		p.server = p.app
		if m.Files.ServerAppearances != "" {
			p.server = p.res.files[m.Files.ServerAppearances]
		}
		// the build as build and verify check it, before anything is written
		c := &checker{}
		verifyBinary(c, m, p.ours, b, p.specs)
		var srvCopy []byte // (nil when the build has no server copy, as readServerCopy gives it)
		if m.Files.ServerAppearances != "" {
			srvCopy = p.res.files[m.Files.ServerAppearances]
		}
		verifyServerCopy(c, m, p.app, b, p.specs, srvCopy)
		verifyTexts(c, p.catalog, p.assets, sha([]byte(p.assets))+"\n", m, b, p.ours)
		if len(c.fails) > 0 {
			return nil, fmt.Errorf("the release's build of the launched sources does not verify: %s", strings.Join(c.fails, "; "))
		}
	}
	// the installed objects the release leaves out, one line per reason
	if b.prev != nil {
		byWhy := map[string][]string{}
		for _, o := range b.prev.Objects {
			k := fmt.Sprintf("%s:%d", o.Kind, o.ID)
			taken := false
			for _, s := range p.specs {
				taken = taken || heldKey(s) == k
			}
			if taken {
				continue
			}
			why := "not on the release list, so held"
			if h := heldIDs(l, o.Kind, o.ID); h != nil {
				why = fmt.Sprintf("%s: %s", h.Decision, h.What)
			}
			byWhy[why] = append(byWhy[why], fmt.Sprintf("%s %q", k, o.Name))
		}
		for why, objs := range byWhy {
			p.leftOut = append(p.leftOut, fmt.Sprintf("%d installed object(s), held (%s): %s", len(objs), why, strings.Join(objs, ", ")))
		}
		sort.Strings(p.leftOut)
	}
	// the client's files the release copies: the files the release catalog names that are not ours (CipSoft's) and the
	// map files in assets, everything else outside assets but the personal ones
	cat, err := parseCatalog(p.catalog)
	if err != nil {
		return nil, err
	}
	named := map[string]bool{}
	for _, e := range cat {
		if named[e.File] || p.ours[e.File] != nil {
			continue
		}
		if !ourFileNameSafe(e.File) {
			return nil, fmt.Errorf("the client's catalog names %q, which is no plain file name", e.File)
		}
		if _, err := os.Stat(filepath.Join(assetsDir(client), e.File)); err != nil {
			return nil, fmt.Errorf("the client's catalog names %s, which is not in its assets: %w", e.File, err)
		}
		named[e.File] = true
		p.baseFile = append(p.baseFile, e.File)
	}
	entries, err := os.ReadDir(assetsDir(client))
	if err != nil {
		return nil, err
	}
	for _, e := range entries {
		if !e.IsDir() && releaseMapFile.MatchString(e.Name()) && !named[e.Name()] {
			named[e.Name()] = true
			p.baseFile = append(p.baseFile, e.Name())
		}
	}
	sort.Strings(p.baseFile)
	if p.other, err = releaseOtherFiles(client); err != nil {
		return nil, err
	}
	return p, nil
}

// ourFileNameSafe: a catalog's file name is a plain name (no folder, no ..)
func ourFileNameSafe(n string) bool {
	return n != "" && n != "." && n != ".." && !strings.ContainsAny(n, `/\:`)
}

// releaseOtherFiles: the client's files outside assets that a release copies (slashes, relative, sorted); a lunaris-* or
// *.s1tmp file anywhere means an install of ours runs or was cut off: refused. The walk starts at the folder's real path:
// Go's walk does not enter a root that is a link, and a client given through a junction gave no file at all (found by
// deploy\tests\release-build-run.ps1); a client with nothing outside its assets is refused
func releaseOtherFiles(client string) ([]string, error) {
	var out []string
	root := realPath(client)
	err := filepath.WalkDir(root, func(path string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if path == root {
			return nil
		}
		rel, _ := filepath.Rel(root, path)
		rel = filepath.ToSlash(rel)
		name := strings.ToLower(d.Name())
		if strings.HasPrefix(name, "lunaris-") && rel != "assets/lunaris-assets.json" || strings.HasSuffix(name, ".s1tmp") {
			return fmt.Errorf("%s is an install tool's file: a boss-sprites run is in progress or was cut off (recover first)", rel)
		}
		if releaseSkip(rel, d.IsDir()) {
			if d.IsDir() {
				return filepath.SkipDir
			}
			return nil
		}
		if d.Type()&(fs.ModeSymlink|fs.ModeIrregular) != 0 {
			return fmt.Errorf("%s is a link or a reparse point: a release copies real files only", rel)
		}
		if !d.IsDir() {
			out = append(out, rel)
		}
		return nil
	})
	sort.Strings(out)
	if err == nil && len(out) == 0 {
		return nil, fmt.Errorf("the client folder %s has no file outside its assets: it is no whole client (a link that was not followed?)", client)
	}
	return out, err
}

// writeRelease: the release folder dir (new), from the plan; the client is only read
func writeRelease(dir, client string, p *releasePlan) error {
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return err
	}
	// the marker first: even a folder cut off half-way is known as ours
	if err := os.WriteFile(filepath.Join(dir, releaseMarker), []byte("A release folder of tools/boss-sprites (deploy/BOSS-SPRITES.md, \"The release\"): release replaces it.\n"), 0o644); err != nil {
		return err
	}
	cl := filepath.Join(dir, "client")
	for _, rel := range p.other {
		if err := copyFile(filepath.Join(client, filepath.FromSlash(rel)), filepath.Join(cl, filepath.FromSlash(rel))); err != nil {
			return err
		}
	}
	ad := filepath.Join(cl, "assets")
	if err := os.MkdirAll(ad, 0o755); err != nil {
		return err
	}
	for _, n := range p.baseFile {
		if err := copyFile(filepath.Join(assetsDir(client), n), filepath.Join(ad, n)); err != nil {
			return err
		}
	}
	for n, d := range p.ours {
		if err := os.WriteFile(filepath.Join(ad, n), d, 0o644); err != nil {
			return err
		}
	}
	texts := map[string]string{
		filepath.Join(ad, "catalog-content.json"): p.catalog,
		filepath.Join(cl, "assets.json"):         p.assets,
		filepath.Join(cl, "assets.json.sha256"):  sha([]byte(p.assets)) + "\n",
	}
	for f, t := range texts {
		if err := os.WriteFile(f, []byte(t), 0o644); err != nil {
			return err
		}
	}
	if err := os.MkdirAll(filepath.Join(dir, "server"), 0o755); err != nil {
		return err
	}
	if err := os.WriteFile(filepath.Join(dir, "server", "appearances.dat"), p.server, 0o644); err != nil {
		return err
	}
	type manifestOut struct {
		Tool     string   `json:"tool"`
		Stage    string   `json:"stage"`
		List     string   `json:"listSha256"`
		Base     []string `json:"base"`
		Launched []string `json:"launched"`
		LeftOut  []string `json:"leftOut"`
		Client   struct {
			Catalog     string `json:"catalogSha256"`
			Assets      string `json:"assetsJsonSha256"`
			Appearances string `json:"appearancesSha256"`
			Staticdata  string `json:"staticdataSha256"`
		} `json:"client"`
		Server string `json:"serverAppearancesSha256"`
	}
	mo := manifestOut{Tool: "tools/boss-sprites release", Stage: p.list.Stage, List: p.listSha, Base: []string{p.b.appName, p.b.sdName},
		Launched: append([]string{}, p.launched...), LeftOut: append([]string{}, p.leftOut...), Server: sha(p.server)}
	mo.Client.Catalog, mo.Client.Assets, mo.Client.Appearances, mo.Client.Staticdata = sha([]byte(p.catalog)), sha([]byte(p.assets)), sha(p.app), sha(p.sd)
	mj, err := json.MarshalIndent(mo, "", "  ")
	if err != nil {
		return err
	}
	return os.WriteFile(filepath.Join(dir, "release.json"), append(mj, '\n'), 0o644)
}

// verifyRelease: a release folder against the plan and the client, file by file: exactly the planned files, CipSoft's
// and the client's files byte for byte, ours as built, the texts as planned; ids of ours exactly the launched ones;
// the server's appearances as planned and knowing no object the release client lacks; nothing personal, nothing of
// the install tool's
func verifyRelease(dir, client string, p *releasePlan) *checker {
	c := &checker{}
	_, err := os.Stat(filepath.Join(dir, releaseMarker))
	c.ok(err == nil, "the release folder has no %s", releaseMarker)
	cl := filepath.Join(dir, "client")
	// every file of the release client, as planned
	want := map[string]string{} // rel -> where its bytes come from ("client:<rel>" or "plan")
	for _, rel := range p.other {
		want[rel] = "client"
	}
	for _, n := range p.baseFile {
		want["assets/"+n] = "client"
	}
	planned := map[string][]byte{
		"assets/catalog-content.json": []byte(p.catalog),
		"assets.json":                 []byte(p.assets),
		"assets.json.sha256":          []byte(sha([]byte(p.assets)) + "\n"),
	}
	for n, d := range p.ours {
		planned["assets/"+n] = d
	}
	for rel := range planned {
		want[rel] = "plan"
	}
	seen := map[string]bool{}
	_ = filepath.WalkDir(cl, func(path string, d fs.DirEntry, err error) error {
		if err != nil {
			c.ok(false, "the release client: %v", err)
			return nil
		}
		if d.IsDir() {
			return nil
		}
		rel, _ := filepath.Rel(cl, path)
		rel = filepath.ToSlash(rel)
		name := strings.ToLower(d.Name())
		c.ok(!strings.HasPrefix(name, "lunaris-") && !strings.HasSuffix(name, ".s1tmp"), "the release client holds %s, an install tool's file", rel)
		from, ok := want[rel]
		c.ok(ok, "the release client holds %s, which the plan does not", rel)
		if !ok {
			return nil
		}
		seen[rel] = true
		got, err := os.ReadFile(path)
		c.ok(err == nil, "%s: %v", rel, err)
		if from == "plan" {
			c.ok(bytes.Equal(got, planned[rel]), "%s is not what the release planned", rel)
			return nil
		}
		src := filepath.Join(client, filepath.FromSlash(rel))
		orig, err := os.ReadFile(src)
		c.ok(err == nil && bytes.Equal(got, orig), "%s differs from the client's", rel)
		return nil
	})
	var missing []string
	for rel := range want {
		if !seen[rel] {
			missing = append(missing, rel)
		}
	}
	sort.Strings(missing)
	c.ok(len(missing) == 0, "the release client lacks %d planned file(s): %s", len(missing), strings.Join(firstN(missing, 5), ", "))

	// the catalog names the planned appearances and staticdata; our ids in them are exactly the launched ones
	cat, err := parseCatalog(p.catalog)
	c.ok(err == nil, "the planned catalog: %v", err)
	var appName, sdName string
	for _, e := range cat {
		switch e.Type {
		case "appearances":
			appName = e.File
		case "staticdata":
			sdName = e.File
		}
	}
	c.ok(appName != "" && sha(p.app) == strings.TrimSuffix(strings.TrimPrefix(appName, "appearances-"), ".dat"), "the catalog's appearances %s are not the planned ones", appName)
	c.ok(sdName != "" && sha(p.sd) == strings.TrimSuffix(strings.TrimPrefix(sdName, "staticdata-"), ".dat"), "the catalog's staticdata %s is not the planned one", sdName)
	launched := map[string]bool{}
	for _, s := range p.specs {
		launched[heldKey(s)] = true
		if s.Race != nil {
			launched[fmt.Sprintf("race:%d", s.Race.ID)] = true
		}
	}
	appIDs, _, err := idsOf(p.app)
	c.ok(err == nil, "the release's appearances do not parse: %v", err)
	found := map[string]bool{}
	for num, kind := range map[int]string{1: "object", 2: "outfit", 3: "effect"} {
		r := idRanges[kind]
		for id := range appIDs[num] {
			if id >= r[0] && id <= r[1] {
				k := fmt.Sprintf("%s:%d", kind, id)
				found[k] = true
				c.ok(launched[k], "the release's appearances hold %s, which the list does not launch", k)
			}
		}
	}
	races, err := racesOf(p.sd)
	c.ok(err == nil, "the release's staticdata does not parse: %v", err)
	rr := idRanges["race"]
	for id := range races {
		if id >= rr[0] && id <= rr[1] {
			k := fmt.Sprintf("race:%d", id)
			found[k] = true
			c.ok(launched[k], "the release's staticdata holds %s, which the list does not launch", k)
		}
	}
	for k := range launched {
		c.ok(found[k], "the list launches %s, which the release does not hold", k)
	}
	// the server's appearances: as planned, and no object the release client lacks (S2's M5: a client without an object
	// misreads the login's Market price list once such an item has a price)
	srv, err := os.ReadFile(filepath.Join(dir, "server", "appearances.dat"))
	c.ok(err == nil && bytes.Equal(srv, p.server), "server\\appearances.dat is not the planned server appearances")
	if err == nil {
		srvIDs, _, err := idsOf(srv)
		c.ok(err == nil, "the server's appearances do not parse: %v", err)
		if err == nil && appIDs != nil {
			for num, kind := range map[int]string{1: "object", 2: "outfit", 3: "effect"} {
				for id := range srvIDs[num] {
					c.ok(appIDs[num][id], "the server's appearances hold %s %d, which the release client lacks", kind, id)
				}
			}
		}
	}
	return c
}

func firstN(s []string, n int) []string {
	if len(s) > n {
		return s[:n]
	}
	return s
}

// checkReleaseOurs: a folder release may replace or delete: missing, empty, or a release folder of ours (the marker and
// only release.json, client\ and server\ beside it)
func checkReleaseOurs(dir string) error {
	fi, err := os.Stat(dir)
	if os.IsNotExist(err) {
		return nil
	}
	if err != nil {
		return err
	}
	if !fi.IsDir() {
		return fmt.Errorf("%s is a file, not a release folder: choose another name", dir)
	}
	entries, err := os.ReadDir(dir)
	if err != nil {
		return err
	}
	if len(entries) == 0 {
		return nil
	}
	if _, err := os.Stat(filepath.Join(dir, releaseMarker)); err != nil {
		return fmt.Errorf("%s is not a release folder of ours (no %s): move it away or choose another name", dir, releaseMarker)
	}
	for _, e := range entries {
		switch e.Name() {
		case releaseMarker, "release.json", "client", "server":
		default:
			return fmt.Errorf("%s is not a release folder of ours (it holds %s): move it away or choose another name", dir, e.Name())
		}
	}
	return nil
}

func clearRelease(dir string) error {
	if err := checkReleaseOurs(dir); err != nil {
		return err
	}
	return os.RemoveAll(dir)
}

// releaseBuild: plans the release, writes it beside out, checks it, then puts it in place; returns its report
func releaseBuild(listPath, client, src, out string) ([]string, error) {
	ao, err := filepath.Abs(out)
	if err != nil {
		return nil, err
	}
	if _, err := os.Stat(client); err != nil {
		return nil, fmt.Errorf("-client %s: %w", client, err)
	}
	for _, d := range []string{ao, ao + ".tmp", ao + ".old"} {
		if within(d, client) || within(client, d) {
			return nil, fmt.Errorf("-out %s is the client folder, inside it or around it: a release folder must be separate", ao)
		}
		if err := checkReleaseOurs(d); err != nil {
			return nil, fmt.Errorf("-out: %w", err)
		}
	}
	p, err := planRelease(listPath, client, src)
	if err != nil {
		return nil, err
	}
	tmp := ao + ".tmp"
	if err := clearRelease(tmp); err != nil {
		return nil, err
	}
	if err := writeRelease(tmp, client, p); err != nil {
		_ = clearRelease(tmp)
		return nil, fmt.Errorf("writing the release: %w", err)
	}
	// the client must still hold what the plan read (an install that ran meanwhile would mix two asset sets)
	now, err := resolveBase(client)
	if err != nil || !bytes.Equal(now.catalogRaw, p.b.catalogRaw) || !bytes.Equal(now.assetsRaw, p.b.assetsRaw) || !bytes.Equal(now.manifestRaw, p.b.manifestRaw) {
		_ = clearRelease(tmp)
		return nil, fmt.Errorf("the client's assets changed during the release (an install?): release again once it has ended (%v)", err)
	}
	c := verifyRelease(tmp, client, p)
	if len(c.fails) > 0 {
		return nil, fmt.Errorf("the release does not verify (kept in %s for a look): %s", tmp, strings.Join(firstN(c.fails, 8), "; "))
	}
	if _, err := os.Stat(ao); err == nil {
		old := ao + ".old"
		if err := clearRelease(old); err != nil {
			return nil, err
		}
		if err := os.Rename(ao, old); err != nil {
			return nil, err
		}
		if err := os.Rename(tmp, ao); err != nil {
			_ = os.Rename(old, ao)
			return nil, err
		}
		if err := clearRelease(old); err != nil {
			return nil, err
		}
	} else if err := os.Rename(tmp, ao); err != nil {
		return nil, err
	}
	log := []string{
		fmt.Sprintf("release (stage %s, list sha256 %s): %s", p.list.Stage, p.listSha[:16], ao),
		fmt.Sprintf("base: %s, %s", p.b.appName, p.b.sdName),
		fmt.Sprintf("client: %d files outside assets, %d of CipSoft's in assets, %d of ours", len(p.other), len(p.baseFile), len(p.ours)),
	}
	if len(p.launched) == 0 {
		log = append(log, "launched: nothing of ours (the client files are CipSoft's)")
	}
	for _, s := range p.launched {
		log = append(log, "launched: "+s)
	}
	for _, s := range p.leftOut {
		log = append(log, "left out: "+s)
	}
	log = append(log, fmt.Sprintf("server appearances: sha256 %s", sha(p.server)), fmt.Sprintf("verify: %d checks, 0 failed", c.checks))
	return log, nil
}
