package main

// S2's review of the install (2026-10-07) and the adversarial review of the fix:
//   M1: a source with "hold" (waiting for the owner's approval) stays out of a build that does not name it
//       (`build -with-held <name>`, for review pictures), and install never puts a held object in, whether the build
//       took it or a sources folder holds it (the canonical one whatever -src is); a hold on an installed object is
//       refused (the next build would drop it);
//   M2: install and uninstall never remove an installed object that -allow-remove does not name (an item id gone from
//       the server is gone from every player who owns one); an -allow-remove name that removes nothing is refused.

import (
	"image"
	"image/color"
	"image/png"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

var allOfIt = map[string]bool{"all": true}

func strp(s string) *string { return &s }

// the tests run from a temp folder, far from the repository: the canonical sources are an empty folder of their own
// (a test that needs a canonical hold writes one there)
func TestMain(m *testing.M) {
	dir, err := os.MkdirTemp("", "boss-sprites-canonical")
	if err != nil {
		panic(err)
	}
	canonicalSources = dir
	code := m.Run()
	_ = os.RemoveAll(dir)
	os.Exit(code)
}

// N1: the canonical sources are found from the tool's own place, and a holds check without them refuses
func TestCanonicalSources(t *testing.T) {
	repo := t.TempDir()
	want := filepath.Join(repo, "deploy", "assets", "lunaris")
	_ = os.MkdirAll(want, 0o755)
	_ = os.MkdirAll(filepath.Join(repo, "tools", "boss-sprites"), 0o755)
	if got := canonicalFrom(filepath.Join(repo, "tools", "boss-sprites")); got != want {
		t.Fatalf("found %q from the tool's folder, want %q", got, want)
	}
	if got := canonicalFrom(t.TempDir()); got != "" {
		t.Fatalf("found %q outside any repository", got)
	}
	saved := canonicalSources
	t.Cleanup(func() { canonicalSources = saved })
	canonicalSources = ""
	if _, err := allHolds(nil); err == nil {
		t.Fatal("a holds check without the canonical sources passed")
	}
}

// N1: a hold in the canonical sources counts whatever the working folder is
func TestInstallReadsCanonicalHoldsFromAnyFolder(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, _, _ := testBuild(t, root, specs)
	writeSource(t, canonicalSources, "_x", `{}`, false) // (a skipped folder: no effect)
	writeSource(t, canonicalSources, "plate", `{"kind":"object","id":64999,"name":"s1 test plate","size":32,"hold":"waits"}`, false)
	t.Cleanup(func() { _ = os.RemoveAll(filepath.Join(canonicalSources, "plate")); _ = os.RemoveAll(filepath.Join(canonicalSources, "_x")) })
	t.Chdir(t.TempDir())
	if _, err := install(dir, root, nil, specs, t.TempDir(), true, installOpts{}); err == nil || !strings.Contains(err.Error(), "object:64999") {
		t.Fatalf("an object held in the canonical sources went in from another working folder: %v", err)
	}
}

func TestStageSpecs(t *testing.T) {
	plain := &objectSpec{Kind: "object", ID: 64000, slug: "plain"}
	a := &objectSpec{Kind: "outfit", ID: 4000, slug: "boss-a", Hold: strp("D-S1.14: the owner approves her frames first")}
	b := &objectSpec{Kind: "effect", ID: 1001, slug: "boss-b", Hold: strp("waits too")}
	all := []*objectSpec{plain, a, b}
	slugs := func(specs []*objectSpec) string {
		var s []string
		for _, x := range specs {
			s = append(s, x.slug)
		}
		return strings.Join(s, ",")
	}
	for _, c := range []struct {
		with []string
		want string
		left int
	}{
		{nil, "plain", 2},                          // the default: what may be installed
		{[]string{"boss-a"}, "plain,boss-a", 1},    // by folder
		{[]string{"effect:1001"}, "plain,boss-b", 1}, // by kind:id
	} {
		got, skipped, err := stageSpecs(all, c.with)
		if err != nil || slugs(got) != c.want || len(skipped) != c.left {
			t.Errorf("with %v: %q, %d left out (%v); want %q, %d", c.with, slugs(got), len(skipped), err, c.want, c.left)
		}
	}
	if _, skipped, _ := stageSpecs(all, nil); !strings.Contains(strings.Join(skipped, "\n"), "D-S1.14") {
		t.Errorf("what was left out does not say why: %q", skipped)
	}
	for _, bad := range [][]string{{"plain"}, {"nope"}, {"outfit:4001"}} {
		if _, _, err := stageSpecs(all, bad); err == nil {
			t.Errorf("-with-held %v (no held source) was accepted", bad)
		}
	}
}

// writeSource: one object folder with a 32 x 32 frame (half transparent when broken)
func writeSource(t *testing.T, root, name, js string, broken bool) {
	t.Helper()
	d := filepath.Join(root, name)
	_ = os.MkdirAll(filepath.Join(d, "frames"), 0o755)
	_ = os.WriteFile(filepath.Join(d, "object.json"), []byte(js), 0o644)
	img := image.NewNRGBA(image.Rect(0, 0, 32, 32))
	a := uint8(255)
	if broken {
		a = 100
	}
	img.SetNRGBA(10, 10, color.NRGBA{1, 2, 3, a})
	f, _ := os.Create(filepath.Join(d, "frames", "0.png"))
	_ = png.Encode(f, img)
	f.Close()
}

// a hold needs its reason: empty, blank, null and non-text are refused
func TestHoldNeedsAReason(t *testing.T) {
	for _, v := range []string{`"hold":""`, `"hold":" "`, `"hold":null`, `"hold":5`, `"Hold":null`, `"HOLD":""`} {
		root := t.TempDir()
		writeSource(t, root, "obj", `{"kind":"object","id":64000,"name":"x","size":32,`+v+`}`, false)
		if _, err := loadSpecs(root); err == nil {
			t.Errorf("%s was accepted", v)
		}
	}
	root := t.TempDir()
	writeSource(t, root, "obj", `{"kind":"object","id":64000,"name":"x","size":32,"hold":"D-S2.2"}`, false)
	if specs, err := loadSpecs(root); err != nil || len(specs) != 1 || specs[0].Hold == nil {
		t.Fatalf("a hold with its reason was refused: %v", err)
	}
}

// a held source's frames are not read unless it is taken (they may be in the middle of a redraw)
func TestLoadSourcesSkipsHeldFrames(t *testing.T) {
	root := t.TempDir()
	writeSource(t, root, "plain", `{"kind":"object","id":64000,"name":"x","size":32}`, false)
	writeSource(t, root, "held", `{"kind":"object","id":64001,"name":"y","size":32,"hold":"waits"}`, true)
	keep, skipped, err := loadSources(root, nil)
	if err != nil || len(keep) != 1 || len(skipped) != 1 {
		t.Fatalf("a held source with broken frames stopped the build: %v (%d kept, %d left out)", err, len(keep), len(skipped))
	}
	if _, _, err := loadSources(root, []string{"held"}); err == nil {
		t.Fatal("a held source taken with -with-held was not checked")
	}
}

// M1: a build that took a held source, or carries an object a sources folder holds, never goes in
func TestInstallRefusesHeldObjects(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	specs[0].Hold = strp("waits for the owner")
	dir, res, _ := testBuild(t, root, specs)
	if strings.Join(res.man.HeldObjects, ",") != "outfit:4999" {
		t.Fatalf("the build's held objects: %v", res.man.HeldObjects)
	}
	before := snapshot(t, root)
	if _, err := install(dir, root, nil, specs, t.TempDir(), true, installOpts{}); err == nil || !strings.Contains(err.Error(), "outfit:4999") || !strings.Contains(err.Error(), "review build") {
		t.Fatalf("a build that took a held source went in: %v", err)
	}
	sameSnapshot(t, before, snapshot(t, root), "the client after the refused held build")

	// the same objects built from a copy of the sources without the hold, while a sources folder holds the item
	plain := testSpecs()
	dir2, res2, _ := testBuild(t, root, plain)
	if len(res2.man.HeldObjects) != 0 {
		t.Fatal("a build without held sources lists held objects")
	}
	holder := t.TempDir()
	writeSource(t, holder, "item", `{"kind":"object","id":64999,"name":"s1 test plate","size":32,"hold":"new art waits"}`, false)
	if _, err := install(dir2, root, nil, plain, t.TempDir(), true, installOpts{holdRoots: []string{holder}}); err == nil || !strings.Contains(err.Error(), "object:64999") {
		t.Fatalf("an object held in a sources folder went in from a copy without the hold: %v", err)
	}
	sameSnapshot(t, before, snapshot(t, root), "the client after the refused copy")
	if _, err := install(dir2, root, nil, plain, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatalf("the same build with no hold anywhere: %v", err)
	}
}

// H2: once an object is installed, a hold on its source is refused (the next build would drop it)
func TestInstallRefusesHoldOnInstalledObject(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, _, _ := testBuild(t, root, specs)
	if _, err := install(dir, root, nil, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	holder := t.TempDir()
	writeSource(t, holder, "other", `{"kind":"effect","id":1099,"name":"","size":32,"hold":"new frames wait"}`, false)
	b, err := resolveBase(root)
	if err != nil {
		t.Fatal(err)
	}
	holds, _ := allHolds([]string{holder})
	if bad := heldButInstalled(b.prev, holds); len(bad) != 1 || !strings.Contains(bad[0], "effect:1099") {
		t.Fatalf("held but installed: %v", bad)
	}
	var subset []*objectSpec // the build a hold on the effect makes: without it
	for _, s := range specs {
		if s.Kind != "effect" {
			subset = append(subset, s)
		}
	}
	dir2, _, _ := testBuild(t, root, subset)
	before := snapshot(t, root)
	if _, err := install(dir2, root, nil, subset, t.TempDir(), true, installOpts{holdRoots: []string{holder}, allowRemove: map[string]bool{"effect:1099": true}}); err == nil || !strings.Contains(err.Error(), "on hold in the sources") {
		t.Fatalf("an installed object's hold went through (even with -allow-remove): %v", err)
	}
	sameSnapshot(t, before, snapshot(t, root), "the client after the refused hold")
}

// M2: a build that lacks an installed object (and its race) is refused without -allow-remove, with nothing changed;
// naming exactly what goes lets it in; a name that removes nothing is refused
func TestInstallRefusesDroppingInstalledObjects(t *testing.T) {
	root := makeBase(t)
	all := testSpecs()
	dirA, _, _ := testBuild(t, root, all)
	if _, err := install(dirA, root, nil, all, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	var subset []*objectSpec // without the outfit (4999, race 10999)
	for _, s := range all {
		if s.Kind != "outfit" {
			subset = append(subset, s)
		}
	}
	dirB, _, _ := testBuild(t, root, subset)
	before := snapshot(t, root)
	_, err := install(dirB, root, nil, subset, t.TempDir(), true, installOpts{})
	if err == nil || !strings.Contains(err.Error(), "outfit:4999") || !strings.Contains(err.Error(), "race:10999") {
		t.Fatalf("a build without an installed outfit and race went in: %v", err)
	}
	sameSnapshot(t, before, snapshot(t, root), "the client after the refused removal")
	if _, err := install(dirB, root, nil, subset, t.TempDir(), true, installOpts{allowRemove: map[string]bool{"outfit:4999": true}}); err == nil || !strings.Contains(err.Error(), "race:10999") {
		t.Fatalf("the race went without being named: %v", err)
	}
	if _, err := install(dirB, root, nil, subset, t.TempDir(), true, installOpts{allowRemove: map[string]bool{"outfit:4999": true, "race:10999": true, "object:64998": true}}); err == nil || !strings.Contains(err.Error(), "object:64998") {
		t.Fatalf("an -allow-remove name that removes nothing was accepted: %v", err)
	}
	sameSnapshot(t, before, snapshot(t, root), "the client after the refused names")
	log, err := install(dirB, root, nil, subset, t.TempDir(), true, installOpts{allowRemove: map[string]bool{"outfit:4999": true, "race:10999": true}})
	if err != nil {
		t.Fatalf("a removal named with -allow-remove: %v", err)
	}
	if !strings.Contains(strings.Join(log, "\n"), "outfit:4999") {
		t.Errorf("the install does not report what it removed: %q", log)
	}
	if _, err := install(dirB, root, nil, subset, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatalf("a reinstall of the same set: %v", err)
	}
}

// the install's review C1: uninstall removes every installed object, so it names them all (or all)
func TestUninstallNeedsAllowRemove(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, _, _ := testBuild(t, root, specs)
	if _, err := install(dir, root, nil, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	before := snapshot(t, root)
	for _, allow := range []map[string]bool{nil, {"outfit:4999": true, "race:10999": true}, {"all": true, "object:64000": true}} {
		if _, err := uninstall(root, t.TempDir(), allow); err == nil {
			t.Fatalf("uninstall with -allow-remove %v went through", allow)
		}
		sameSnapshot(t, before, snapshot(t, root), "the client after a refused uninstall")
	}
	if _, err := uninstall(root, t.TempDir(), map[string]bool{"outfit:4999": true, "race:10999": true, "object:64999": true, "effect:1099": true}); err != nil {
		t.Fatalf("uninstall naming every object: %v", err)
	}
	// and "all", on a fresh install
	if _, err := install(dir, root, nil, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	if _, err := uninstall(root, t.TempDir(), allOfIt); err != nil {
		t.Fatalf("uninstall with -allow-remove all: %v", err)
	}
}

func TestDroppedObjects(t *testing.T) {
	prev := &manifest{Objects: []manifestObject{{Kind: "object", ID: 64000}, {Kind: "outfit", ID: 4000, Race: 10001}, {Kind: "effect", ID: 1000}}}
	next := &manifest{Objects: []manifestObject{{Kind: "object", ID: 64000}, {Kind: "outfit", ID: 4000, Race: 10002}}}
	got := strings.Join(droppedObjects(prev, next), ",")
	if got != "effect:1000,race:10001" {
		t.Fatalf("dropped %q, want effect:1000,race:10001", got)
	}
	if d := droppedObjects(prev, prev); len(d) != 0 {
		t.Fatalf("the same set drops %v", d)
	}
	if err := checkAllowRemove(map[string]bool{"effect:1000": true}, []string{"effect:1000"}, false); err != nil {
		t.Fatalf("a used name refused: %v", err)
	}
	if err := checkAllowRemove(map[string]bool{"effect:1001": true}, []string{"effect:1000"}, false); err == nil {
		t.Fatal("an unused name accepted")
	}
	// N2: "all" only for uninstall, and never when nothing goes
	if err := checkAllowRemove(allOfIt, []string{"effect:1000"}, false); err == nil {
		t.Fatal("-allow-remove all accepted by an install")
	}
	if err := checkAllowRemove(allOfIt, nil, true); err == nil {
		t.Fatal("-allow-remove all accepted when nothing goes")
	}
	if err := checkAllowRemove(allOfIt, []string{"effect:1000"}, true); err != nil {
		t.Fatalf("-allow-remove all refused by an uninstall: %v", err)
	}
	// N4: a review build may take the hold of an installed object (install refuses review builds)
	root := t.TempDir()
	writeSource(t, root, "plate", `{"kind":"object","id":64001,"name":"y","size":32,"hold":"new art waits"}`, false)
	if taken, err := heldTaken(root, []string{"plate"}); err != nil || !taken["object:64001"] {
		t.Fatalf("heldTaken: %v %v", taken, err)
	}
	if got := parseAllowRemove("object:064998,all"); !got["object:64998"] || !got["all"] {
		t.Fatalf("-allow-remove is not written as the tool writes ids: %v", got)
	}
}
