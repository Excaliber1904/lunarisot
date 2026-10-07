package main

// Offline tests of the pipeline on a small made-up "CipSoft" asset set (no client needed):
//   go test ./...   (in tools\boss-sprites, with GOPROXY=off)
// The review of 2026-10-07 (H1, H2, M1-M8, R2 and the low findings) has one test each below.

import (
	"bytes"
	"encoding/json"
	"fmt"
	"image"
	"image/color"
	"image/png"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// ---- a small base in CipSoft's shapes ----

func baseSheet(t *testing.T) []byte {
	img := image.NewNRGBA(image.Rect(0, 0, sheetSize, sheetSize))
	for k := 0; k < 8; k++ {
		col, row := k%6, k/6
		for y := 20; y < 60; y++ {
			for x := 20; x < 60; x++ {
				img.SetNRGBA(col*64+x, row*64+y, color.NRGBA{uint8(30 * k), 90, 160, 255})
			}
		}
	}
	data, err := encodeSheet(img)
	if err != nil {
		t.Fatal(err)
	}
	return data
}

func simpleGroup(fixed, px int, ids []int) []byte {
	var si pbw
	si.u(1, uint64(px))
	si.u(2, 1)
	si.u(3, 1)
	si.u(4, 1)
	for _, id := range ids {
		si.u(5, uint64(id))
	}
	si.boolean(8, false)
	var fg pbw
	fg.u(1, uint64(fixed))
	fg.u(2, uint64(fixed))
	fg.msg(3, si.b)
	return fg.b
}

func baseAppearances() []byte {
	var w pbw
	rec := func(num, id int, groups [][]byte, flags []byte, name string) {
		var r pbw
		r.u(1, uint64(id))
		for _, g := range groups {
			r.msg(2, g)
		}
		r.msg(3, flags)
		if name != "" {
			r.str(4, name)
		}
		w.msg(num, r.b)
	}
	rec(1, 100, [][]byte{simpleGroup(2, 1, []int{0})}, nil, "")
	var cont pbw // a container (a template the tool must refuse)
	cont.boolean(5, true)
	cont.boolean(18, true)
	rec(1, 2853, [][]byte{simpleGroup(2, 1, []int{0})}, cont.b, "bag")
	var fl pbw // the soulmantle's flags (34095 in 15.11), plus NPC sale data that must never be copied
	fl.boolean(18, true)
	var c pbw
	c.u(1, 4)
	fl.msg(34, c.b)
	var m pbw
	m.u(1, 1)
	m.u(2, 34095)
	m.u(3, 34095)
	fl.msg(36, m.b)
	var sale pbw
	sale.str(1, "Some Npc")
	sale.u(3, 1000)
	fl.msg(40, sale.b)
	var cy pbw
	cy.u(1, 34095)
	fl.msg(44, cy.b)
	var up pbw
	up.u(1, 4)
	fl.msg(48, up.b)
	var im pbw
	im.u(1, 2)
	fl.msg(60, im.b)
	fl.u(62, 3)
	fl.u(63, 400)
	rec(1, 34095, [][]byte{simpleGroup(2, 1, []int{1})}, fl.b, "soulmantle")
	rec(2, 99, [][]byte{simpleGroup(0, 4, []int{2, 3, 4, 5})}, nil, "")
	rec(2, 128, [][]byte{simpleGroup(0, 4, []int{2, 3, 4, 5})}, nil, "")
	rec(3, 1, [][]byte{simpleGroup(2, 1, []int{6})}, nil, "")
	rec(4, 1, [][]byte{simpleGroup(2, 1, []int{7})}, nil, "")
	var sp pbw
	sp.u(1, 3031)
	w.msg(5, sp.b)
	return w.b
}

func baseStaticdata() []byte {
	var w pbw
	w.msg(1, encodeRace(&raceSpec{ID: 1963, Name: "werehyaena"}, 1300))
	w.msg(4, encodeRace(&raceSpec{ID: 2367, Name: "Bakragore", Boss: true}, 1671))
	return w.b
}

// makeBase writes a client folder (assets\ and assets.json) and returns its path
func makeBase(t *testing.T) string {
	root := t.TempDir()
	ad := filepath.Join(root, "assets")
	if err := os.MkdirAll(ad, 0o755); err != nil {
		t.Fatal(err)
	}
	app, sd, sheet := baseAppearances(), baseStaticdata(), baseSheet(t)
	appName := "appearances-" + sha(app) + ".dat"
	sdName := "staticdata-" + sha(sd) + ".dat"
	sheetName := "sprites-" + sha(sheet) + ".bmp.lzma"
	for n, d := range map[string][]byte{appName: app, sdName: sd, sheetName: sheet, "minimap-16-0-0-7.bmp.lzma": []byte("not ours")} {
		if err := os.WriteFile(filepath.Join(ad, n), d, 0o644); err != nil {
			t.Fatal(err)
		}
	}
	cat := "[\n{\n  \"type\":\"appearances\",\n  \"file\":\"" + appName + "\"\n}, \n{\n  \"type\":\"staticdata\",\n  \"file\":\"" + sdName +
		"\"\n}, \n{\n  \"type\":\"map\",\n  \"file\":\"map-x.dat\"\n},\n{\n  \"type\":\"sprite\",\n  \"file\":\"" + sheetName +
		"\",\n  \"spritetype\":3,\n  \"firstspriteid\":0,\n  \"lastspriteid\":7,\n  \"area\":0\n},\n{\n  \"type\":\"minimap\",\n  \"file\":\"minimap-16-0-0-7.bmp.lzma\"\n}\n]\n"
	if err := os.WriteFile(filepath.Join(ad, "catalog-content.json"), []byte(cat), 0o644); err != nil {
		t.Fatal(err)
	}
	at := "{\n\"files\": [\n{\n\"url\":\"assets/" + appName + ".lzma\",\n\"unpackedhash\":\"" + sha(app) + "\",\n\"unpackedsize\":" + fmt.Sprint(len(app)) + ",\n\"localfile\":\"assets/" + appName + "\"\n},\n" +
		"{\n\"url\":\"assets/catalog-content.json.lzma\",\n\"unpackedhash\":\"x\",\n\"localfile\":\"assets/catalog-content.json\"\n},\n" +
		"{\n\"url\":\"sounds/catalog-sound.json\",\n\"unpack\":false,\n\"localfile\":\"sounds/catalog-sound.json\"\n},\n" +
		"{\n\"url\":\"assets/" + sdName + ".lzma\",\n\"unpackedhash\":\"" + sha(sd) + "\",\n\"localfile\":\"assets/" + sdName + "\"\n},\n" +
		"{\n\"url\":\"assets/" + sheetName + "\",\n\"unpack\":false,\n\"localfile\":\"assets/" + sheetName + "\"\n}]\n}\n"
	if err := os.WriteFile(filepath.Join(root, "assets.json"), []byte(at), 0o644); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(root, "assets.json.sha256"), []byte(sha([]byte(at))+"\n"), 0o644); err != nil {
		t.Fatal(err)
	}
	return root
}

func snapshot(t *testing.T, root string) map[string]string {
	out := map[string]string{}
	_ = filepath.Walk(root, func(p string, info os.FileInfo, err error) error {
		if err != nil || info.IsDir() {
			return err
		}
		d, _ := os.ReadFile(p)
		rel, _ := filepath.Rel(root, p)
		out[rel] = sha(d)
		return nil
	})
	return out
}

func sameSnapshot(t *testing.T, before, after map[string]string, what string) {
	t.Helper()
	if len(after) != len(before) {
		t.Fatalf("%s: files before %d, after %d", what, len(before), len(after))
	}
	for k, v := range before {
		if after[k] != v {
			t.Fatalf("%s: %s is not back to its original bytes", what, k)
		}
	}
}

// testBuild: a verified test build in its own folder
func testBuild(t *testing.T, root string, specs []*objectSpec) (string, *buildOut, *base) {
	t.Helper()
	b, err := resolveBase(root)
	if err != nil {
		t.Fatal(err)
	}
	res, err := build(b, specs, true)
	if err != nil {
		t.Fatal(err)
	}
	dir := filepath.Join(t.TempDir(), "build")
	tmp, err := writeBuild(dir, res)
	if err != nil {
		t.Fatal(err)
	}
	if c := verifyBuild(tmp, b, specs); len(c.fails) > 0 {
		t.Fatalf("verify: %v", c.fails)
	}
	if err := publish(tmp, dir); err != nil {
		t.Fatal(err)
	}
	return dir, res, b
}

// ---- the sheet format ----

func TestSheetRoundTrip(t *testing.T) {
	img := image.NewNRGBA(image.Rect(0, 0, sheetSize, sheetSize))
	for y := 0; y < sheetSize; y += 3 {
		for x := 0; x < sheetSize; x += 2 {
			img.SetNRGBA(x, y, color.NRGBA{uint8(x), uint8(y), uint8(x ^ y), 255})
		}
	}
	data, err := encodeSheet(img)
	if err != nil {
		t.Fatal(err)
	}
	i := 0
	for data[i] == 0 {
		i++
	}
	if !bytes.Equal(data[i:i+5], cipMagic) {
		t.Fatal("magic bytes missing")
	}
	back, err := decodeSheet(data, true)
	if err != nil {
		t.Fatal(err)
	}
	if !samePixels(img, back) {
		t.Fatal("pixels changed in the round trip")
	}
	half := image.NewNRGBA(image.Rect(0, 0, sheetSize, sheetSize))
	half.SetNRGBA(5, 5, color.NRGBA{10, 10, 10, 128})
	if _, err := encodeSheet(half); err == nil {
		t.Fatal("a half-transparent pixel was accepted")
	}
	mag := image.NewNRGBA(image.Rect(0, 0, sheetSize, sheetSize))
	mag.SetNRGBA(5, 5, color.NRGBA{255, 0, 255, 255})
	if _, err := encodeSheet(mag); err == nil {
		t.Fatal("an opaque magenta pixel was accepted")
	}
}

func TestOpaqueMagentaRefusedOnRead(t *testing.T) {
	// transparent pixels as magenta with alpha 255: the bug the Standard Client showed (2026-10-07, a magenta square
	// around the test boss); the strict check must catch it
	raw := bmpHeader()
	for i := 0; i < sheetSize*sheetSize; i++ {
		raw = append(raw, 0xFF, 0x00, 0xFF, 0xFF)
	}
	bad, err := wrapCIP(raw)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := decodeSheet(bad, true); err == nil {
		t.Fatal("an opaque-magenta sheet passed the strict check")
	}
	if _, err := decodeSheet(bad, false); err != nil {
		t.Fatalf("the lenient reader should still read it: %v", err)
	}
	good, err := encodeSheet(image.NewNRGBA(image.Rect(0, 0, sheetSize, sheetSize)))
	if err != nil {
		t.Fatal(err)
	}
	if _, err := decodeSheet(good, true); err != nil {
		t.Fatalf("our own empty sheet fails the strict check: %v", err)
	}
}

func TestCatalogTextEdits(t *testing.T) {
	text := "[\n{\n  \"file\":\"a\"\n}, \n{\n  \"file\":\"b\"\n},\n{\n  \"file\":\"c\"\n}\n]\n"
	out, err := appendEntries(text, 0, []string{"{\n  \"file\":\"x\"\n}", "{\n  \"file\":\"y\"\n}"})
	if err != nil {
		t.Fatal(err)
	}
	back, n, err := removeEntries(out, 0, catalogFile(map[string]bool{"x": true, "y": true}))
	if err != nil || n != 2 || back != text {
		t.Fatalf("append then remove did not give the text back (%d removed): %q", n, back)
	}
	first, n, err := removeEntries(text, 0, catalogFile(map[string]bool{"a": true, "b": true}))
	if err != nil || n != 2 {
		t.Fatal(err, n)
	}
	var check []map[string]string
	if err := json.Unmarshal([]byte(first), &check); err != nil || len(check) != 1 || check[0]["file"] != "c" {
		t.Fatalf("removing the first two entries: %q", first)
	}
}

// ---- the round trip ----

func TestBuildInstallUninstall(t *testing.T) {
	root := makeBase(t)
	before := snapshot(t, root)
	specs := testSpecs()
	dir, res, b := testBuild(t, root, specs)
	newApp := res.files[res.man.Files.Appearances]
	lines, err := diffAppearances(b.appBytes, newApp)
	if err != nil || !strings.Contains(lines[1], "added (3): effect 1099, object 64999, outfit 4999") || !strings.Contains(lines[3], "changed (0)") {
		t.Fatalf("diff: %v %v", lines, err)
	}
	// the test item: our id in Market and Cyclopedia, no NPC sale data, our flags in order
	var item []byte
	fs, _ := parseFields(newApp)
	for _, f := range fs {
		if f.num == 1 {
			if id, _ := recordID(f.data); id == 64999 {
				item = f.data
			}
		}
	}
	rf, _ := parseFields(item)
	flags, _ := firstData(rf, 3)
	ff, _ := parseFields(flags)
	last := 0
	for _, f := range ff {
		if f.num < last {
			t.Fatal("flags out of order")
		}
		last = f.num
		switch f.num {
		case 40:
			t.Fatal("NPC sale data was copied from the template")
		case 36:
			mf, _ := parseFields(f.data)
			if v, _ := firstVarint(mf, 2); v != 64999 {
				t.Fatalf("market trade-as is %d", v)
			}
		case 44:
			cf, _ := parseFields(f.data)
			if v, _ := firstVarint(cf, 1); v != 64999 {
				t.Fatalf("cyclopedia type is %d", v)
			}
		case 63:
			if f.v != 300 {
				t.Fatalf("minimum level %d", f.v)
			}
		}
	}
	server := filepath.Join(t.TempDir(), "appearances.dat")
	_ = os.WriteFile(server, b.appBytes, 0o644)
	if _, err := install(dir, root, []string{server}, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	if got, _ := os.ReadFile(server); !bytes.Equal(got, newApp) {
		t.Fatal("the server file is not our appearances")
	}
	if c := verifyInstalled(root, specs); len(c.fails) > 0 {
		t.Fatalf("installed verify: %v", c.fails)
	}
	b2, err := resolveBase(root)
	if err != nil {
		t.Fatal(err)
	}
	res2, err := build(b2, testSpecs(), true)
	if err != nil {
		t.Fatal(err)
	}
	if res2.catalogText != res.catalogText || res2.assetsText != res.assetsText || res2.man.Files.Appearances != res.man.Files.Appearances {
		t.Fatal("a rebuild from the installed client differs from the first build")
	}
	if _, err := uninstall(root, t.TempDir(), allOfIt); err != nil {
		t.Fatal(err)
	}
	sameSnapshot(t, before, snapshot(t, root), "after uninstall")
	if got, _ := os.ReadFile(server); !bytes.Equal(got, b.appBytes) {
		t.Fatal("the server file is not CipSoft's again")
	}
}

// ---- the review's findings ----

// H1 (and the catalog): entries another chat adds after our build survive the install, and come back without ours
func TestInstallKeepsOtherChatsEntries(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, _, _ := testBuild(t, root, specs)
	ap := filepath.Join(root, "assets.json")
	at, _ := os.ReadFile(ap)
	files, _ := arrayStart(string(at))
	changed, _ := appendEntries(string(at), files, []string{"{\n\"url\":\"assets/subarea-new.bmp.lzma\",\n\"unpack\":false,\n\"localfile\":\"assets/subarea-new.bmp.lzma\"\n}"})
	_ = os.WriteFile(ap, []byte(changed), 0o644)
	_ = os.WriteFile(filepath.Join(root, "assets.json.sha256"), []byte(sha([]byte(changed))+"\n"), 0o644)
	cp := filepath.Join(assetsDir(root), "catalog-content.json")
	cat, _ := os.ReadFile(cp)
	catChanged, _ := appendEntries(string(cat), 0, []string{"{\n  \"type\":\"minimap\",\n  \"file\":\"minimap-new.bmp.lzma\"\n}"})
	_ = os.WriteFile(cp, []byte(catChanged), 0o644)
	before := snapshot(t, root)
	if _, err := install(dir, root, nil, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	at2, _ := os.ReadFile(ap)
	cat2, _ := os.ReadFile(cp)
	if !strings.Contains(string(at2), "subarea-new.bmp.lzma") || !strings.Contains(string(cat2), "minimap-new.bmp.lzma") {
		t.Fatal("another chat's entry was lost by the install")
	}
	if _, err := uninstall(root, t.TempDir(), allOfIt); err != nil {
		t.Fatal(err)
	}
	sameSnapshot(t, before, snapshot(t, root), "after uninstall")
}

// H2: a build folder is never the client folder, inside it, around it, or a folder that is not ours
func TestSafeOut(t *testing.T) {
	root := makeBase(t)
	for _, out := range []string{root, assetsDir(root), filepath.Join(root, "x"), filepath.Dir(root)} {
		if _, err := safeOut(out, root); err == nil {
			t.Errorf("-out %s was accepted", out)
		}
	}
	other := t.TempDir()
	_ = os.WriteFile(filepath.Join(other, "catalog-content.json"), []byte("[]"), 0o644)
	if _, err := safeOut(other, root); err == nil {
		t.Error("a folder that is not a build folder was accepted")
	}
	file := filepath.Join(t.TempDir(), "notes.txt")
	_ = os.WriteFile(file, []byte("mine"), 0o644)
	if _, err := safeOut(file, root); err == nil || !strings.Contains(err.Error(), "is a file") {
		t.Errorf("a file as a build folder: %v", err)
	}
	if _, err := safeOut(filepath.Join(t.TempDir(), "new"), root); err != nil {
		t.Errorf("a new folder was refused: %v", err)
	}
	// the folders beside a build (.tmp, .old, .failed) are deleted only if they are ours
	b, _ := resolveBase(root)
	res, err := build(b, testSpecs(), true)
	if err != nil {
		t.Fatal(err)
	}
	dir := filepath.Join(t.TempDir(), "build")
	_ = os.MkdirAll(dir+".tmp", 0o755)
	_ = os.WriteFile(filepath.Join(dir+".tmp", "keep.txt"), []byte("someone's"), 0o644)
	if _, err := writeBuild(dir, res); err == nil {
		t.Error("writeBuild cleared a folder that is not ours")
	}
	if got, _ := os.ReadFile(filepath.Join(dir+".tmp", "keep.txt")); string(got) != "someone's" {
		t.Error("a folder that is not ours lost a file")
	}
}

// M1: a test build goes nowhere without -allow-test, the client included
func TestTestBuildNeedsAllowTest(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, _, _ := testBuild(t, root, specs)
	before := snapshot(t, root)
	if _, err := install(dir, root, nil, specs, t.TempDir(), false, installOpts{}); err == nil {
		t.Fatal("a test build was installed into the client without -allow-test")
	}
	sameSnapshot(t, before, snapshot(t, root), "after the refused install")
}

// readOnly: path can be read but not replaced (a forced write failure part-way through an install or uninstall); the
// test is skipped where the system replaces read-only files anyway
func readOnly(t *testing.T, path string) (restore func()) {
	t.Helper()
	if err := os.Chmod(path, 0o444); err != nil {
		t.Fatal(err)
	}
	restore = func() { _ = os.Chmod(path, 0o644) }
	t.Cleanup(restore)
	cur, _ := os.ReadFile(path)
	if err := writeAtomic(path, cur); err == nil {
		restore()
		t.Skip("this system replaces a read-only file: the forced failure cannot be made here")
	}
	return restore
}

func specByKind(specs []*objectSpec, kind string) *objectSpec {
	for _, s := range specs {
		if s.Kind == kind {
			return s
		}
	}
	return nil
}

// M2: install compares every frame with its source again: a build whose source changed since is refused (a pixel
// inside the figure, so the bounding box stays the same and only the frame comparison can see it)
func TestInstallRefusesAStaleBuild(t *testing.T) {
	root := makeBase(t)
	dir, _, b := testBuild(t, root, testSpecs())
	changed := testSpecs()
	f := specByKind(changed, "outfit").groups[1].frames[3][2]
	if f.NRGBAAt(47, 55).A == 0 {
		t.Fatal("the test figure moved: pick a pixel inside it")
	}
	f.SetNRGBA(47, 55, color.NRGBA{1, 2, 3, 255})
	if c := verifyBuild(dir, b, changed); len(c.fails) == 0 {
		t.Fatal("a build whose source frame changed verified")
	}
	if _, err := install(dir, root, nil, changed, t.TempDir(), true, installOpts{}); err == nil {
		t.Fatal("a build whose source frame changed was installed")
	}
}

// a build older than a change of flags (no picture changed) is refused too
func TestInstallRefusesAChangedFlag(t *testing.T) {
	root := makeBase(t)
	dir, _, b := testBuild(t, root, testSpecs())
	changed := testSpecs()
	lvl := 301
	specByKind(changed, "object").Flags.MinLevel = &lvl
	if c := verifyBuild(dir, b, changed); len(c.fails) == 0 {
		t.Fatal("a build older than a flag change verified")
	}
	if _, err := install(dir, root, nil, changed, t.TempDir(), true, installOpts{}); err == nil {
		t.Fatal("a build older than a flag change was installed")
	}
	renamed := testSpecs()
	specByKind(renamed, "outfit").Race.Name = "S1 Test Boss Two"
	if c := verifyBuild(dir, b, renamed); len(c.fails) == 0 {
		t.Fatal("a build older than a race change verified")
	}
}

// a source added after the build: the build is refused (it would install without the new object)
func TestInstallRefusesABuildWithoutANewSource(t *testing.T) {
	root := makeBase(t)
	dir, _, b := testBuild(t, root, testSpecs())
	more := testSpecs()
	extra := *specByKind(more, "effect")
	extra.ID, extra.slug = 1000, "new-effect"
	extra.test = false
	more = append(more, &extra)
	if c := verifyBuild(dir, b, more); len(c.fails) == 0 {
		t.Fatal("a build without a newer source verified")
	}
}

// M3: a missing sources folder is an error, and a record without a source fails verification
func TestSourcesRequired(t *testing.T) {
	if _, err := loadSpecs(filepath.Join(t.TempDir(), "nope")); err == nil {
		t.Fatal("a missing sources folder was accepted")
	}
	root := makeBase(t)
	dir, _, b := testBuild(t, root, testSpecs())
	c := verifyBuild(dir, b, nil)
	for _, want := range []string{"outfit 4999 has no source", "object 64999 has no source", "effect 1099 has no source", "race 10999 has no source"} {
		if !strings.Contains(strings.Join(c.fails, "\n"), want) {
			t.Errorf("verify without the sources does not say %q: %v", want, c.fails)
		}
	}
}

// M4: a step that fails part-way rolls every change back. The server file holds CipSoft's base (so every check
// passes) but is read-only: our files, the catalog and assets.json are already written when its write fails.
func TestInstallRollsBack(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, _, b := testBuild(t, root, specs)
	server := filepath.Join(t.TempDir(), "appearances.dat")
	_ = os.WriteFile(server, b.appBytes, 0o644)
	readOnly(t, server)
	before := snapshot(t, root)
	_, err := install(dir, root, []string{server}, specs, t.TempDir(), true, installOpts{})
	if err == nil || !strings.Contains(err.Error(), "put back") {
		t.Fatalf("the install did not fail and roll back: %v", err)
	}
	sameSnapshot(t, before, snapshot(t, root), "after the failed install")
	if got, _ := os.ReadFile(server); !bytes.Equal(got, b.appBytes) {
		t.Fatal("the server file changed")
	}
}

// M5: uninstall puts the server back first; if that fails, the client is left as installed, and it can run again
func TestUninstallServerFirst(t *testing.T) {
	root := makeBase(t)
	before := snapshot(t, root)
	specs := testSpecs()
	dir, _, b := testBuild(t, root, specs)
	server := filepath.Join(t.TempDir(), "appearances.dat")
	_ = os.WriteFile(server, b.appBytes, 0o644)
	if _, err := install(dir, root, []string{server}, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	installed := snapshot(t, root)
	restore := readOnly(t, server)
	if _, err := uninstall(root, t.TempDir(), allOfIt); err == nil {
		t.Fatal("the uninstall did not fail")
	}
	sameSnapshot(t, installed, snapshot(t, root), "the client after the failed uninstall")
	restore()
	if _, err := uninstall(root, t.TempDir(), allOfIt); err != nil {
		t.Fatalf("a second uninstall: %v", err)
	}
	sameSnapshot(t, before, snapshot(t, root), "after the second uninstall")
	if got, _ := os.ReadFile(server); !bytes.Equal(got, b.appBytes) {
		t.Fatal("the server file is not CipSoft's again")
	}
}

// uninstall: a client file that cannot be written part-way (after the server file was already put back) puts
// everything back as installed, the server file included; a second uninstall finishes the job
func TestUninstallRollsBackEverything(t *testing.T) {
	root := makeBase(t)
	before := snapshot(t, root)
	specs := testSpecs()
	dir, res, b := testBuild(t, root, specs)
	server := filepath.Join(t.TempDir(), "appearances.dat")
	_ = os.WriteFile(server, b.appBytes, 0o644)
	if _, err := install(dir, root, []string{server}, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	installed := snapshot(t, root)
	restore := readOnly(t, filepath.Join(root, "assets.json"))
	_, err := uninstall(root, t.TempDir(), allOfIt)
	if err == nil || !strings.Contains(err.Error(), "put back") {
		t.Fatalf("the uninstall did not fail and put everything back: %v", err)
	}
	sameSnapshot(t, installed, snapshot(t, root), "the client after the failed uninstall")
	if got, _ := os.ReadFile(server); !bytes.Equal(got, res.files[res.man.Files.Appearances]) {
		t.Fatal("the server file was not put back to our build with the client")
	}
	restore()
	if _, err := uninstall(root, t.TempDir(), allOfIt); err != nil {
		t.Fatalf("a second uninstall: %v", err)
	}
	sameSnapshot(t, before, snapshot(t, root), "after the second uninstall")
	if got, _ := os.ReadFile(server); !bytes.Equal(got, b.appBytes) {
		t.Fatal("the server file is not CipSoft's again")
	}
}

// uninstall never overwrites a server file someone changed since our install
func TestUninstallRefusesAForeignServerFile(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, _, b := testBuild(t, root, specs)
	server := filepath.Join(t.TempDir(), "appearances.dat")
	_ = os.WriteFile(server, b.appBytes, 0o644)
	if _, err := install(dir, root, []string{server}, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	installed := snapshot(t, root)
	_ = os.WriteFile(server, []byte("a newer file from someone else"), 0o644)
	if _, err := uninstall(root, t.TempDir(), allOfIt); err == nil {
		t.Fatal("a changed server file was overwritten")
	}
	sameSnapshot(t, installed, snapshot(t, root), "the client after the refused uninstall")
	if got, _ := os.ReadFile(server); string(got) != "a newer file from someone else" {
		t.Fatal("the server file was touched")
	}
}

// the manifest names server files relative to the client folder, with the client folder's and the file folder's
// identities and no absolute path (it ships in packages); uninstall from another working folder finds them, and a
// re-install keeps what the first one recorded (a file it created is removed again, whichever way its path is written)
func TestServerPathsRelativeAndCreatedKept(t *testing.T) {
	root := makeBase(t)
	before := snapshot(t, root)
	specs := testSpecs()
	dir, _, _ := testBuild(t, root, specs)
	work := t.TempDir()
	t.Chdir(work)
	if _, err := install(dir, root, []string{filepath.Join("srv", "appearances.dat")}, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	created := filepath.Join(work, "srv", "appearances.dat")
	m, _ := readManifest(root)
	if len(m.Servers) != 1 || filepath.IsAbs(m.Servers[0].Path) || !m.Servers[0].Created || m.Servers[0].Dir == "" || m.Root == "" {
		t.Fatalf("the manifest's server record: root %q, %+v", m.Root, m.Servers)
	}
	raw, _ := os.ReadFile(filepath.Join(assetsDir(root), "lunaris-assets.json"))
	home, _ := os.UserHomeDir()
	if strings.Contains(string(raw), `:\\`) || strings.Contains(strings.ToLower(string(raw)), strings.ToLower(filepath.Base(home))) {
		t.Fatalf("the manifest names an absolute path or this PC's user: %s", raw)
	}
	if _, err := install(dir, root, []string{strings.ToUpper(created)}, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatalf("a re-install naming the same file another way: %v", err)
	}
	if m, _ = readManifest(root); len(m.Servers) != 1 || !m.Servers[0].Created {
		t.Fatalf("the re-install lost what the first install recorded: %+v", m.Servers)
	}
	t.Chdir(t.TempDir())
	if _, err := uninstall(root, t.TempDir(), allOfIt); err != nil {
		t.Fatal(err)
	}
	if _, err := os.Stat(created); !os.IsNotExist(err) {
		t.Fatal("the server file the install created is still there")
	}
	sameSnapshot(t, before, snapshot(t, root), "after uninstall")
}

// a catalog that lists our sprite ids without a manifest (deleted by hand, an older backup put back): a clear message,
// nothing built on it (a run cut off by a crash leaves its lock instead: TestRecoverAfterACutOffReinstall)
func TestManifestMissingIsCaught(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, _, _ := testBuild(t, root, specs)
	if _, err := install(dir, root, nil, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	_ = os.Remove(filepath.Join(assetsDir(root), "lunaris-assets.json"))
	if _, err := resolveBase(root); err == nil || !strings.Contains(err.Error(), "no lunaris-assets.json says what was installed") {
		t.Fatalf("a client with our entries and no manifest: %v", err)
	}
}

// one install or uninstall at a time per client: a second one (another chat) is refused while the lock exists
func TestLockedClient(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, _, _ := testBuild(t, root, specs)
	lock := filepath.Join(assetsDir(root), lockName)
	_ = os.WriteFile(lock, []byte("pid 1\n"), 0o644)
	before := snapshot(t, root)
	if _, err := install(dir, root, nil, specs, t.TempDir(), true, installOpts{}); err == nil {
		t.Fatal("an install ran while the client was locked")
	}
	sameSnapshot(t, before, snapshot(t, root), "after the refused install")
	if err := checkUnlocked(root); err == nil {
		t.Fatal("build and verify would run on a locked client")
	}
	_ = os.Remove(lock)
	if _, err := install(dir, root, nil, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	if _, err := os.Stat(lock); !os.IsNotExist(err) {
		t.Fatal("the install left its lock behind")
	}
	_ = os.WriteFile(lock, []byte("pid 1\n"), 0o644)
	if _, err := uninstall(root, t.TempDir(), allOfIt); err == nil {
		t.Fatal("an uninstall ran while the client was locked")
	}
	_ = os.Remove(lock)
	if _, err := uninstall(root, t.TempDir(), allOfIt); err != nil {
		t.Fatal(err)
	}
}

// M6: a server file holding anything else is never overwritten; one the install created is removed again
func TestServerFileRules(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, _, _ := testBuild(t, root, specs)
	foreign := filepath.Join(t.TempDir(), "appearances.dat")
	_ = os.WriteFile(foreign, []byte("someone else's"), 0o644)
	if _, err := install(dir, root, []string{foreign}, specs, t.TempDir(), true, installOpts{}); err == nil {
		t.Fatal("a server file holding something else was overwritten")
	}
	created := filepath.Join(t.TempDir(), "overrides", "appearances.dat")
	if _, err := install(dir, root, []string{created}, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	if _, err := os.Stat(created); err != nil {
		t.Fatal("the new server file was not written")
	}
	if _, err := uninstall(root, t.TempDir(), allOfIt); err != nil {
		t.Fatal(err)
	}
	if _, err := os.Stat(created); !os.IsNotExist(err) {
		t.Fatal("the server file the install created is still there")
	}
}

// R2: a file uninstall cannot delete (held open) is listed in lunaris-orphans.txt and the command says so
func TestUninstallListsOrphans(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, res, _ := testBuild(t, root, specs)
	if _, err := install(dir, root, nil, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	f, err := os.Open(filepath.Join(assetsDir(root), res.man.Files.Sheets[0]))
	if err != nil {
		t.Fatal(err)
	}
	defer f.Close()
	_, err = uninstall(root, t.TempDir(), allOfIt)
	held := err != nil
	if _, statErr := os.Stat(filepath.Join(assetsDir(root), res.man.Files.Sheets[0])); statErr == nil {
		// Windows kept the file (held open): it must be reported
		if !held {
			t.Fatal("an undeletable file was not reported")
		}
		list, _ := os.ReadFile(filepath.Join(assetsDir(root), "lunaris-orphans.txt"))
		if !strings.Contains(string(list), res.man.Files.Sheets[0]) {
			t.Fatal("the orphan is not listed in lunaris-orphans.txt")
		}
	}
}

// verify H: a catalog that still names CipSoft's appearances fails
func TestVerifyCatalogNamesOurFiles(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, res, b := testBuild(t, root, specs)
	cp := filepath.Join(dir, "catalog-content.json")
	cat, _ := os.ReadFile(cp)
	_ = os.WriteFile(cp, []byte(strings.Replace(string(cat), res.man.Files.Appearances, b.appName, 1)), 0o644)
	c := verifyBuild(dir, b, specs)
	if !strings.Contains(strings.Join(c.fails, "\n"), "the catalog names appearances") {
		t.Fatalf("a catalog naming CipSoft's appearances: %v", c.fails)
	}
}

// the flags: values in range, and a template that would change what the item is is refused
func TestFlagChecks(t *testing.T) {
	root := makeBase(t)
	b, _ := resolveBase(root)
	ids, flags, _ := idsOf(b.appBytes)
	zero := 0
	bad := []*objectSpec{
		{Kind: "object", ID: 64000, Flags: &flagsSpec{Slot: &zero}},
		{Kind: "object", ID: 64000, Flags: &flagsSpec{Vocations: []int{7}}},
		{Kind: "object", ID: 64000, Flags: &flagsSpec{Light: &lightSpec{Level: 300}}},
		{Kind: "object", ID: 64000, Flags: &flagsSpec{Market: &marketSpec{Category: 40}}},
		{Kind: "object", ID: 64000, Flags: &flagsSpec{Market: &marketSpec{Category: 1, TradeAs: 55555}}},
		{Kind: "object", ID: 64000, CopyFlagsFrom: 2853}, // a container
		{Kind: "object", ID: 64000, CopyFlagsFrom: 100},  // not an item one picks up
	}
	for i, s := range bad {
		if err := checkFlags(s, ids[1], flags); err == nil {
			t.Errorf("bad flags %d were accepted", i)
		}
	}
	if err := checkFlags(&objectSpec{Kind: "object", ID: 64000, CopyFlagsFrom: 34095}, ids[1], flags); err != nil {
		t.Errorf("the soulmantle as a template was refused: %v", err)
	}
}

// the sources: ranges, the test ids, half transparency, magenta, unknown keys, extra pictures
func TestSpecValidation(t *testing.T) {
	write := func(dir, js string, frames map[string]*image.NRGBA) {
		d := filepath.Join(dir, "obj")
		_ = os.MkdirAll(filepath.Join(d, "frames"), 0o755)
		_ = os.WriteFile(filepath.Join(d, "object.json"), []byte(js), 0o644)
		for n, img := range frames {
			f, _ := os.Create(filepath.Join(d, "frames", n))
			_ = png.Encode(f, img)
			f.Close()
		}
	}
	solid := func(c color.NRGBA) *image.NRGBA {
		img := image.NewNRGBA(image.Rect(0, 0, 32, 32))
		img.SetNRGBA(10, 10, c)
		return img
	}
	ok := color.NRGBA{1, 2, 3, 255}
	cases := map[string]struct {
		js     string
		frames map[string]*image.NRGBA
	}{
		"range":   {`{"kind":"object","id":5000,"name":"x","size":32}`, map[string]*image.NRGBA{"0.png": solid(ok)}},
		"testid":  {`{"kind":"object","id":64999,"name":"x","size":32}`, map[string]*image.NRGBA{"0.png": solid(ok)}},
		"half":    {`{"kind":"object","id":64000,"name":"x","size":32}`, map[string]*image.NRGBA{"0.png": solid(color.NRGBA{1, 2, 3, 100})}},
		"magenta": {`{"kind":"object","id":64000,"name":"x","size":32}`, map[string]*image.NRGBA{"0.png": solid(color.NRGBA{255, 0, 255, 255})}},
		"unknown": {`{"kind":"object","id":64000,"name":"x","size":32,"colour":"red"}`, map[string]*image.NRGBA{"0.png": solid(ok)}},
		"extra":   {`{"kind":"object","id":64000,"name":"x","size":32}`, map[string]*image.NRGBA{"0.png": solid(ok), "1.png": solid(ok)}},
	}
	for name, c := range cases {
		dir := t.TempDir()
		write(dir, c.js, c.frames)
		if _, err := loadSpecs(dir); err == nil {
			t.Errorf("%s: accepted", name)
		}
	}
	good := t.TempDir()
	write(good, `{"kind":"object","id":64000,"name":"good plate","size":32}`, map[string]*image.NRGBA{"0.png": solid(ok)})
	if specs, err := loadSpecs(good); err != nil || len(specs) != 1 {
		t.Fatalf("a good object was refused: %v", err)
	}
}

// a sheet whose pictures are all the same as another's is one file listed twice: build, install, uninstall work
func TestIdenticalSheets(t *testing.T) {
	root := makeBase(t)
	before := snapshot(t, root)
	frame := image.NewNRGBA(image.Rect(0, 0, 64, 64))
	frame.SetNRGBA(40, 40, color.NRGBA{9, 9, 9, 255})
	s := &objectSpec{Kind: "outfit", ID: 4999, Size: 64, slug: "_same", test: true}
	idle := groupFrames{fixed: 0, px: 4, phases: 1, loop: "infinite", frames: [][]*image.NRGBA{{frame, frame, frame, frame}}}
	walk := groupFrames{fixed: 1, px: 4, phases: 17, loop: "infinite"}
	for p := 0; p < 17; p++ {
		walk.durations = append(walk.durations, 300)
		walk.frames = append(walk.frames, []*image.NRGBA{frame, frame, frame, frame})
	}
	s.groups = []groupFrames{idle, walk}
	specs := []*objectSpec{s}
	dir, res, _ := testBuild(t, root, specs)
	if len(res.man.Files.Sheets) < 2 || res.man.Files.Sheets[0] != res.man.Files.Sheets[1] {
		t.Fatalf("expected two identical sheets, got %v", res.man.Files.Sheets)
	}
	if _, err := install(dir, root, nil, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	if _, err := uninstall(root, t.TempDir(), allOfIt); err != nil {
		t.Fatal(err)
	}
	sameSnapshot(t, before, snapshot(t, root), "after uninstall")
}

// more than 4096 sprites in one object: the Lunaris Client would load no appearance at all, so verify refuses it
// (the sources check refuses it first; this proves the second line holds, over many sheets)
func TestMoreThan4096SpritesRefused(t *testing.T) {
	root := makeBase(t)
	frame := image.NewNRGBA(image.Rect(0, 0, 32, 32))
	frame.SetNRGBA(3, 3, color.NRGBA{9, 9, 9, 255})
	s := &objectSpec{Kind: "effect", ID: 1099, Size: 32, slug: "_big", test: true}
	g := groupFrames{fixed: 2, px: 1, phases: 4097, loop: "once"}
	for p := 0; p < g.phases; p++ {
		g.durations = append(g.durations, 50)
		g.frames = append(g.frames, []*image.NRGBA{frame})
	}
	s.groups = []groupFrames{g}
	b, _ := resolveBase(root)
	res, err := build(b, []*objectSpec{s}, true)
	if err != nil {
		t.Fatal(err)
	}
	tmp, err := writeBuild(filepath.Join(t.TempDir(), "build"), res)
	if err != nil {
		t.Fatal(err)
	}
	c := verifyBuild(tmp, b, []*objectSpec{s})
	if !strings.Contains(strings.Join(c.fails, "\n"), "4096") {
		t.Fatalf("an object with 4097 sprites verified: %v", c.fails)
	}
}

func TestLean(t *testing.T) {
	img := image.NewNRGBA(image.Rect(0, 0, 64, 64))
	for y := 30; y <= 60; y++ {
		img.SetNRGBA(40, y, color.NRGBA{200, 200, 200, 255})
	}
	out, err := lean(img, 0.7, -1)
	if err != nil {
		t.Fatal(err)
	}
	if s := statsOf("bar", out); s.leanDeg < 30 || s.leanDeg > 40 {
		t.Fatalf("the bar leans %.1f degrees, expected about 35", s.leanDeg)
	}
}
