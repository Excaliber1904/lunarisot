package main

// The release copy (release.go; the owner's D101, 2026-10-07; deploy/RELEASE-BUILD-CHAT-PROMPT.md part B): CipSoft's base
// files of a client folder plus only the objects the release list launches, and the server's appearances that go with
// them. Every test here failed on a stub that built nothing and refused nothing.

import (
	"bytes"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"testing"
)

// the test objects (testSpecs) as a held entry, as the Phase Regalia and Antirra are held in the real list
const heldTestObjects = `{"what":"the test objects","decision":"D-test","objects":["outfit:4999","object:64999","effect:1099"]}`

// writeList: a release list with the given launch and held entries (the JSON of each array's items)
func writeList(t *testing.T, launch, held string) string {
	t.Helper()
	p := filepath.Join(t.TempDir(), "release-list.json")
	js := `{"about":["a test list"],"stage":"beta","launch":[` + launch + `],"held":[` + held + `],"minimap":[]}`
	if err := os.WriteFile(p, []byte(js), 0o644); err != nil {
		t.Fatal(err)
	}
	return p
}

// releaseFixture: a client folder in CipSoft's shapes (makeBase, with the map file its catalog names, a program, a
// settings file and two personal files), its snapshot before anything of ours went in, then the tool's test objects
// installed into it with a server file beside it
func releaseFixture(t *testing.T) (root, server string, original map[string]string) {
	t.Helper()
	root = makeBase(t)
	for rel, body := range map[string]string{
		"assets/map-x.dat":           "a map file the catalog names",
		"bin/client.exe":             "the program",
		"conf/config.ini.original":   "the settings",
		"conf/clientoptions.json":    "personal: a login e-mail",
		"characterdata/someone.dat":  "personal",
		"screenshots/a picture.png":  "personal",
	} {
		p := filepath.Join(root, filepath.FromSlash(rel))
		if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(p, []byte(body), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	original = snapshot(t, root)
	specs := testSpecs()
	dir, _, b := testBuild(t, root, specs)
	server = filepath.Join(t.TempDir(), "appearances.dat")
	if err := os.WriteFile(server, b.appBytes, 0o644); err != nil {
		t.Fatal(err)
	}
	if _, err := install(dir, root, []string{server}, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	return root, server, original
}

// withoutPersonal: a snapshot without the personal files a release copy never carries
func withoutPersonal(snap map[string]string) map[string]string {
	out := map[string]string{}
	for k, v := range snap {
		top := strings.SplitN(filepath.ToSlash(k), "/", 2)[0]
		if strings.EqualFold(filepath.ToSlash(k), "conf/clientoptions.json") || releaseSkipDirs[strings.ToLower(top)] && top != "assets" {
			continue
		}
		out[k] = v
	}
	return out
}

// ourIDs: the kind:ids in LunarisOT's ranges that a client folder's catalog-named appearances and staticdata hold
func ourIDs(t *testing.T, clientDir string) []string {
	t.Helper()
	raw, err := os.ReadFile(filepath.Join(clientDir, "assets", "catalog-content.json"))
	if err != nil {
		t.Fatal(err)
	}
	cat, err := parseCatalog(string(raw))
	if err != nil {
		t.Fatal(err)
	}
	var out []string
	for _, e := range cat {
		data, _ := os.ReadFile(filepath.Join(clientDir, "assets", e.File))
		switch e.Type {
		case "appearances":
			ids, _, err := idsOf(data)
			if err != nil {
				t.Fatal(err)
			}
			for num, kind := range map[int]string{1: "object", 2: "outfit", 3: "effect"} {
				r := idRanges[kind]
				for id := range ids[num] {
					if id >= r[0] && id <= r[1] {
						out = append(out, kind+":"+strconv.Itoa(id))
					}
				}
			}
		case "staticdata":
			races, err := racesOf(data)
			if err != nil {
				t.Fatal(err)
			}
			r := idRanges["race"]
			for id := range races {
				if id >= r[0] && id <= r[1] {
					out = append(out, "race:"+strconv.Itoa(id))
				}
			}
		}
	}
	sort.Strings(out)
	return out
}

// with nothing launched (the release of 2026-10-07: the Phase Regalia and Antirra are held), the release copy is the
// client folder as it was before any install of ours, byte for byte, without the personal files; the server's copy is
// CipSoft's appearances; the client and its server file are left as they were
func TestReleaseWithNothingLaunchedIsCipSoftsFiles(t *testing.T) {
	root, server, original := releaseFixture(t)
	installed := snapshot(t, root)
	serverBefore, _ := os.ReadFile(server)
	out := filepath.Join(t.TempDir(), "release")
	if _, err := releaseBuild(writeList(t, ``, heldTestObjects), root, t.TempDir(), out); err != nil {
		t.Fatal(err)
	}
	sameSnapshot(t, withoutPersonal(original), snapshot(t, filepath.Join(out, "client")), "the release client")
	if got, _ := os.ReadFile(filepath.Join(out, "server", "appearances.dat")); !bytes.Equal(got, baseAppearances()) {
		t.Fatal("the release's server appearances are not CipSoft's")
	}
	sameSnapshot(t, installed, snapshot(t, root), "the client after the release")
	if after, _ := os.ReadFile(server); !bytes.Equal(after, serverBefore) {
		t.Fatal("the release changed the client's server file")
	}
	if _, err := os.Stat(filepath.Join(out, releaseMarker)); err != nil {
		t.Fatal("the release folder has no marker")
	}
}

// a client folder given through a junction (deploy\tests\release-build-run.ps1's scratch tree) is copied whole: Go's
// walk does not enter a root that is a link, and the first version copied nothing outside assets (found by that runner)
func TestReleaseThroughAJunction(t *testing.T) {
	root, _, original := releaseFixture(t)
	link := filepath.Join(t.TempDir(), "client-link")
	junction(t, link, root)
	out := filepath.Join(t.TempDir(), "release")
	if _, err := releaseBuild(writeList(t, ``, heldTestObjects), link, t.TempDir(), out); err != nil {
		t.Fatal(err)
	}
	sameSnapshot(t, withoutPersonal(original), snapshot(t, filepath.Join(out, "client")), "the release client of a client given through a junction")
}

// a client folder with nothing outside its assets is no client (a link not followed, a wrong folder): refused
func TestReleaseRefusesAClientWithoutItsProgram(t *testing.T) {
	root := makeBase(t)
	_ = os.WriteFile(filepath.Join(root, "assets", "map-x.dat"), []byte("a map file the catalog names"), 0o644)
	if _, err := releaseBuild(writeList(t, ``, heldTestObjects), root, t.TempDir(), filepath.Join(t.TempDir(), "release")); err == nil || !strings.Contains(err.Error(), "outside its assets") {
		t.Fatalf("a client folder without any file outside its assets was taken: %v", err)
	}
}

// a launched source goes in, built on CipSoft's base; the installed test objects and a source no entry names stay out
func TestReleaseTakesOnlyTheLaunchedSources(t *testing.T) {
	root, _, _ := releaseFixture(t)
	src := t.TempDir()
	writeSource(t, src, "glow", `{"kind":"effect","id":1001,"name":"","size":32}`, false)
	writeSource(t, src, "spark", `{"kind":"effect","id":1002,"name":"","size":32}`, false)
	out := filepath.Join(t.TempDir(), "release")
	log, err := releaseBuild(writeList(t, `{"what":"the glow","decision":"D-test","sources":["glow"]}`, heldTestObjects), root, src, out)
	if err != nil {
		t.Fatal(err)
	}
	if got := strings.Join(ourIDs(t, filepath.Join(out, "client")), ","); got != "effect:1001" {
		t.Fatalf("the release client holds %q of ours, want only effect:1001", got)
	}
	// the server's copy is the release client's appearances (no source keeps Market trading off the server)
	raw, _ := os.ReadFile(filepath.Join(out, "client", "assets", "catalog-content.json"))
	cat, _ := parseCatalog(string(raw))
	var app []byte
	for _, e := range cat {
		if e.Type == "appearances" {
			app, _ = os.ReadFile(filepath.Join(out, "client", "assets", e.File))
		}
	}
	if srv, _ := os.ReadFile(filepath.Join(out, "server", "appearances.dat")); app == nil || !bytes.Equal(srv, app) {
		t.Fatal("the release's server appearances are not its client's")
	}
	text := strings.Join(log, "\n")
	for _, want := range []string{"effect:1001", "outfit:4999", "D-test"} {
		if !strings.Contains(text, want) {
			t.Errorf("the release's report does not name %s:\n%s", want, text)
		}
	}
}

// a launched item whose Market trading stays off the server (R12): the release's server appearances are the build's
// server copy, which the release client's appearances are not, and it still knows no object the client lacks
func TestReleaseServerCopyOfALaunchedItem(t *testing.T) {
	root, _, _ := releaseFixture(t)
	src := t.TempDir()
	writeSource(t, src, "plate", `{"kind":"object","id":64001,"name":"release test plate","size":32,"copyFlagsFrom":34095,"flags":{"minLevel":300,"classification":4,"imbuementSlots":2,"vocations":[1]},"serverMarket":false}`, false)
	out := filepath.Join(t.TempDir(), "release")
	if _, err := releaseBuild(writeList(t, `{"what":"the plate","decision":"D-test","sources":["plate"]}`, heldTestObjects), root, src, out); err != nil {
		t.Fatal(err)
	}
	if got := strings.Join(ourIDs(t, filepath.Join(out, "client")), ","); got != "object:64001" {
		t.Fatalf("the release client holds %q of ours, want only object:64001", got)
	}
	raw, _ := os.ReadFile(filepath.Join(out, "client", "assets", "catalog-content.json"))
	cat, _ := parseCatalog(string(raw))
	var app []byte
	for _, e := range cat {
		if e.Type == "appearances" {
			app, _ = os.ReadFile(filepath.Join(out, "client", "assets", e.File))
		}
	}
	srv, _ := os.ReadFile(filepath.Join(out, "server", "appearances.dat"))
	if bytes.Equal(srv, app) || hasField(marketRow(t, srv, 64001), 2) || !hasField(marketRow(t, app, 64001), 2) {
		t.Fatal("the release's server appearances are not the build's server copy (the plate's Market trade id off the server only)")
	}
}

// a launch entry that is held (its source's "hold") or paused (a held entry names it) is refused, as is a source that
// does not exist or is named twice; a refused release writes nothing
func TestReleaseRefusesHeldAndPausedEntries(t *testing.T) {
	root, _, _ := releaseFixture(t)
	src := t.TempDir()
	writeSource(t, src, "glow", `{"kind":"effect","id":1001,"name":"","size":32}`, false)
	writeSource(t, src, "boss", `{"kind":"effect","id":1003,"name":"","size":32,"hold":"D-S1.17: her install is paused"}`, false)
	glow := `{"what":"the glow","decision":"D-test","sources":["glow"]}`
	for _, c := range []struct{ name, launch, held, want string }{
		{"a source with a hold", `{"what":"the boss","decision":"D-test","sources":["boss"]}`, heldTestObjects, "D-S1.17"},
		{"a source a held entry pauses by id", glow, heldTestObjects + `,{"what":"paused","decision":"D93","objects":["effect:1000-1001"]}`, "D93"},
		{"a source a held entry pauses by name", glow, heldTestObjects + `,{"what":"paused","decision":"D93","sources":["glow"]}`, "D93"},
		{"a source that does not exist", `{"what":"nothing","decision":"D-test","sources":["nope"]}`, heldTestObjects, "nope"},
		{"a source named twice", glow + `,{"what":"again","decision":"D-test","sources":["glow"]}`, heldTestObjects, "twice"},
	} {
		out := filepath.Join(t.TempDir(), "release")
		_, err := releaseBuild(writeList(t, c.launch, c.held), root, src, out)
		if err == nil || !strings.Contains(err.Error(), c.want) {
			t.Errorf("%s: %v (want an error naming %q)", c.name, err, c.want)
		}
		if _, e := os.Stat(out); e == nil {
			t.Errorf("%s: the refused release wrote %s", c.name, out)
		}
	}
	// a hold in the canonical sources counts whatever -src is (as install's: a copy of the sources without the hold)
	writeSource(t, canonicalSources, "glow-held", `{"kind":"effect","id":1001,"name":"","size":32,"hold":"new art waits"}`, false)
	t.Cleanup(func() { _ = os.RemoveAll(filepath.Join(canonicalSources, "glow-held")) })
	if _, err := releaseBuild(writeList(t, glow, heldTestObjects), root, src, filepath.Join(t.TempDir(), "release")); err == nil || !strings.Contains(err.Error(), "new art waits") {
		t.Errorf("an object held in the canonical sources was launched from a copy without the hold: %v", err)
	}
}

// the list's rules: known keys only, a stage, every entry with what and its decision, held-only fields never in a
// launch entry, ids in our ranges
func TestReleaseListRules(t *testing.T) {
	good := `{"about":["x"],"stage":"beta","launch":[{"what":"a map","decision":"D99","maps":["data-otservbr-global/world/custom/a.otbm"]}],"held":[{"what":"x","decision":"D93","objects":["object:64000-64025"],"files":["a.lua"]}],"minimap":[{"what":"x","decision":"D101","hiddenUntil":"launch","rows":["1\t2\t3\t4\t5\t6\t-\tx"]}]}`
	bad := []string{
		`not json`,
		good + `{}`,
		strings.Replace(good, `"stage":"beta"`, `"stage":"gamma"`, 1),
		strings.Replace(good, `"about":["x"],`, `"about":["x"],"extra":1,`, 1),
		strings.Replace(good, `"decision":"D99",`, ``, 1),
		strings.Replace(good, `"what":"a map",`, `"what":" ",`, 1),
		strings.Replace(good, `"maps":`, `"files":`, 1),
		strings.Replace(good, `"files":["a.lua"]`, `"files":["a.lua"],"maps":["x.otbm"]`, 1),
		strings.Replace(good, `"object:64000-64025"`, `"object:5-9"`, 1),
		strings.Replace(good, `"object:64000-64025"`, `"thing:64000"`, 1),
		strings.Replace(good, `"object:64000-64025"`, `"object:64025-64000"`, 1),
		strings.Replace(good, `"hiddenUntil":"launch"`, `"hiddenUntil":"later"`, 1),
		strings.Replace(good, `"rows":["1\t2\t3\t4\t5\t6\t-\tx"]`, `"rows":[]`, 1),
	}
	for i, js := range bad {
		p := filepath.Join(t.TempDir(), "list.json")
		_ = os.WriteFile(p, []byte(js), 0o644)
		if _, err := readReleaseList(p); err == nil {
			t.Errorf("bad list %d was accepted: %s", i, js)
		}
	}
	p := filepath.Join(t.TempDir(), "list.json")
	_ = os.WriteFile(p, []byte(good), 0o644)
	if _, err := readReleaseList(p); err != nil {
		t.Fatalf("the good list was refused: %v", err)
	}
}

// the repository's own release list follows the rules (deploy/release/release-list.json; tests run in tools\boss-sprites)
func TestTheRepositorysReleaseList(t *testing.T) {
	l, err := readReleaseList(filepath.Join("..", "..", "deploy", "release", "release-list.json"))
	if err != nil {
		t.Fatal(err)
	}
	for _, e := range l.Launch {
		if len(e.Sources) > 0 {
			t.Errorf("the release list launches sources %v: the owner has approved none (D93, D-S1.17); update this test with the decision", e.Sources)
		}
	}
}

// the release folder is never the client, inside it or around it, and an existing folder must be a release folder of
// ours (its marker and only its own entries); a release folder of ours is replaced
func TestReleaseOutIsItsOwnFolder(t *testing.T) {
	root, _, _ := releaseFixture(t)
	list := writeList(t, ``, heldTestObjects)
	for _, out := range []string{root, filepath.Join(root, "release"), filepath.Dir(root)} {
		if _, err := releaseBuild(list, root, t.TempDir(), out); err == nil {
			t.Errorf("a release into %s (the client, inside it or around it) was accepted", out)
		}
	}
	notOurs := t.TempDir()
	_ = os.WriteFile(filepath.Join(notOurs, "keep.txt"), []byte("someone's"), 0o644)
	if _, err := releaseBuild(list, root, t.TempDir(), notOurs); err == nil {
		t.Error("a release into a folder that is not ours was accepted")
	}
	if _, err := os.Stat(filepath.Join(notOurs, "keep.txt")); err != nil {
		t.Error("a refused release removed a file of a folder that is not ours")
	}
	// a release folder's own names without its marker, and the marker beside someone's file: neither is ours
	noMarker := t.TempDir()
	_ = os.MkdirAll(filepath.Join(noMarker, "client"), 0o755)
	withExtra := t.TempDir()
	_ = os.WriteFile(filepath.Join(withExtra, releaseMarker), []byte("x"), 0o644)
	_ = os.WriteFile(filepath.Join(withExtra, "keep.txt"), []byte("someone's"), 0o644)
	for _, d := range []string{noMarker, withExtra} {
		if _, err := releaseBuild(list, root, t.TempDir(), d); err == nil {
			t.Errorf("a release into %s (not a release folder of ours) was accepted", d)
		}
	}
	if _, err := os.Stat(filepath.Join(withExtra, "keep.txt")); err != nil {
		t.Error("a refused release removed a file beside a marker")
	}
	out := filepath.Join(t.TempDir(), "release")
	for i := 0; i < 2; i++ {
		if _, err := releaseBuild(list, root, t.TempDir(), out); err != nil {
			t.Fatalf("release %d into its own folder: %v", i+1, err)
		}
	}
}

// verifyRelease catches every kind of change to a release folder (each on a fresh copy)
func TestVerifyReleaseCatchesChanges(t *testing.T) {
	root, _, _ := releaseFixture(t)
	src := t.TempDir()
	writeSource(t, src, "glow", `{"kind":"effect","id":1001,"name":"","size":32}`, false)
	list := writeList(t, `{"what":"the glow","decision":"D-test","sources":["glow"]}`, heldTestObjects)
	out := filepath.Join(t.TempDir(), "release")
	if _, err := releaseBuild(list, root, src, out); err != nil {
		t.Fatal(err)
	}
	p, err := planRelease(list, root, src)
	if err != nil {
		t.Fatal(err)
	}
	if c := verifyRelease(out, root, p); len(c.fails) > 0 {
		t.Fatalf("the release as built fails its own check: %v", c.fails)
	}
	cs := filepath.Join("client", "assets")
	ourSheet := ""
	for _, n := range p.res.man.Files.Sheets {
		ourSheet = n
	}
	base := cipSheetName(t, root)
	installedApp, _ := os.ReadFile(filepath.Join(root, "assets", p.b.prev.Files.Appearances))
	for _, c := range []struct {
		name string
		edit func(dir string)
	}{
		{"an extra file in the assets", func(d string) { _ = os.WriteFile(filepath.Join(d, cs, "extra.dat"), []byte("x"), 0o644) }},
		{"the tool's manifest in the assets", func(d string) { _ = os.WriteFile(filepath.Join(d, cs, "lunaris-assets.json"), []byte("{}"), 0o644) }},
		{"a base sheet changed", func(d string) { flipLastByte(t, filepath.Join(d, cs, base)) }},
		{"a base sheet missing", func(d string) { _ = os.Remove(filepath.Join(d, cs, base)) }},
		{"our sheet missing", func(d string) { _ = os.Remove(filepath.Join(d, cs, ourSheet)) }},
		{"the catalog changed", func(d string) { appendText(t, filepath.Join(d, cs, "catalog-content.json"), " ") }},
		{"assets.json changed", func(d string) { appendText(t, filepath.Join(d, "client", "assets.json"), " ") }},
		{"assets.json.sha256 wrong", func(d string) { _ = os.WriteFile(filepath.Join(d, "client", "assets.json.sha256"), []byte(strings.Repeat("0", 64)+"\n"), 0o644) }},
		{"the server copy with the held objects", func(d string) { _ = os.WriteFile(filepath.Join(d, "server", "appearances.dat"), installedApp, 0o644) }},
		{"the server copy missing", func(d string) { _ = os.Remove(filepath.Join(d, "server", "appearances.dat")) }},
		{"a personal file", func(d string) { _ = os.WriteFile(filepath.Join(d, "client", "conf", "clientoptions.json"), []byte("p"), 0o644) }},
		{"a program file changed", func(d string) { appendText(t, filepath.Join(d, "client", "bin", "client.exe"), "!") }},
		{"a program file missing", func(d string) { _ = os.Remove(filepath.Join(d, "client", "bin", "client.exe")) }},
		{"a file outside the assets added", func(d string) { _ = os.WriteFile(filepath.Join(d, "client", "bin", "new.dll"), []byte("x"), 0o644) }},
	} {
		dir := filepath.Join(t.TempDir(), "copy")
		copyTree(t, out, dir)
		c.edit(dir)
		if v := verifyRelease(dir, root, p); len(v.fails) == 0 {
			t.Errorf("%s: verifyRelease passed it", c.name)
		}
	}
	// plans whose files agree with the folder but whose ids do not: each check alone (lesson L31)
	extra := &objectSpec{Kind: "effect", ID: 1002, slug: "spark"}
	for _, c := range []struct {
		name string
		plan func() *releasePlan
		edit func(dir string)
	}{
		{"ours in the appearances that the list does not launch", func() *releasePlan { q := *p; q.specs = nil; return &q }, nil},
		{"a launched object the appearances lack", func() *releasePlan { q := *p; q.specs = append(append([]*objectSpec{}, p.specs...), extra); return &q }, nil},
		{"a server copy that knows an object the client lacks", func() *releasePlan { q := *p; q.server = installedApp; return &q },
			func(d string) { _ = os.WriteFile(filepath.Join(d, "server", "appearances.dat"), installedApp, 0o644) }},
	} {
		dir := filepath.Join(t.TempDir(), "copy")
		copyTree(t, out, dir)
		if c.edit != nil {
			c.edit(dir)
		}
		if v := verifyRelease(dir, root, c.plan()); len(v.fails) == 0 {
			t.Errorf("%s: verifyRelease passed it", c.name)
		}
	}
}

func flipLastByte(t *testing.T, p string) {
	t.Helper()
	d, err := os.ReadFile(p)
	if err != nil {
		t.Fatal(err)
	}
	d[len(d)-1] ^= 0xFF
	if err := os.WriteFile(p, d, 0o644); err != nil {
		t.Fatal(err)
	}
}

func appendText(t *testing.T, p, s string) {
	t.Helper()
	d, err := os.ReadFile(p)
	if err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(p, append(d, s...), 0o644); err != nil {
		t.Fatal(err)
	}
}
