package main

// release-check (release_check.go; the release build chat, 2026-10-07; deploy/RELEASE-BUILD-CHAT-PROMPT.md part C): the
// check deploy/build-bundle.ps1 runs on every client package, the creature pictures' assets and the server's
// appearances before anything is packed. Every test here failed on a stub that found nothing.

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// releaseCheckFixture: a client with the test objects installed, a release of it with nothing launched, the list
func releaseCheckFixture(t *testing.T) (root, list, rel string) {
	t.Helper()
	root, _, _ = releaseFixture(t)
	list = writeList(t, ``, heldTestObjects)
	rel = filepath.Join(t.TempDir(), "release")
	if _, err := releaseBuild(list, root, t.TempDir(), rel); err != nil {
		t.Fatal(err)
	}
	return root, list, rel
}

func problemsHave(problems []string, want string) bool {
	return strings.Contains(strings.Join(problems, "\n"), want)
}

// a release passes; the installed client (the held test objects in it) and its server appearances do not
func TestReleaseCheckFindsHeldIDs(t *testing.T) {
	root, list, rel := releaseCheckFixture(t)
	server := filepath.Join(rel, "server", "appearances.dat")
	if p, err := releaseCheck(list, t.TempDir(), server, []string{filepath.Join(rel, "client", "assets")}, nil); err != nil || len(p) > 0 {
		t.Fatalf("the release fails the check: %v %v", err, p)
	}
	p, err := releaseCheck(list, t.TempDir(), server, []string{filepath.Join(root, "assets")}, nil)
	if err != nil {
		t.Fatal(err)
	}
	for _, want := range []string{"object:64999", "outfit:4999", "effect:1099", "race:10999", "sprite"} {
		if !problemsHave(p, want) {
			t.Errorf("the installed client's assets: no problem names %s: %v", want, p)
		}
	}
	installedApp := filepath.Join(t.TempDir(), "appearances.dat")
	b, _ := resolveBase(root)
	raw, _ := os.ReadFile(filepath.Join(root, "assets", b.prev.Files.Appearances))
	_ = os.WriteFile(installedApp, raw, 0o644)
	p, err = releaseCheck(list, t.TempDir(), installedApp, []string{filepath.Join(rel, "client", "assets")}, nil)
	if err != nil {
		t.Fatal(err)
	}
	if !problemsHave(p, "the server's appearances hold object:64999") || !problemsHave(p, "the package lacks") {
		t.Errorf("a server with the held objects passed: %v", p)
	}
}

// the server must know no object a package lacks (S2's M5), whatever its id
func TestReleaseCheckServerObjectsInEveryPackage(t *testing.T) {
	_, list, rel := releaseCheckFixture(t)
	// a package whose appearances lack CipSoft's object 100: copy the release's assets, rewrite its appearances
	pkg := filepath.Join(t.TempDir(), "assets")
	copyTree(t, filepath.Join(rel, "client", "assets"), pkg)
	raw, _ := os.ReadFile(filepath.Join(pkg, "catalog-content.json"))
	cat, _ := parseCatalog(string(raw))
	for _, e := range cat {
		if e.Type != "appearances" {
			continue
		}
		app, _ := os.ReadFile(filepath.Join(pkg, e.File))
		fs, _ := parseFields(app)
		var w pbw
		for _, f := range fs {
			if id, _ := recordID(f.data); f.num == 1 && id == 100 {
				continue
			}
			w.raw(f.raw)
		}
		_ = os.WriteFile(filepath.Join(pkg, e.File), w.b, 0o644)
	}
	p, err := releaseCheck(list, t.TempDir(), filepath.Join(rel, "server", "appearances.dat"), []string{filepath.Join(rel, "client", "assets"), pkg}, nil)
	if err != nil {
		t.Fatal(err)
	}
	if !problemsHave(p, "object 100") {
		t.Errorf("a package without an object the server knows passed: %v", p)
	}
}

// an install tool's file anywhere in a package, or a missing catalog, stops it
func TestReleaseCheckFilesAndShapes(t *testing.T) {
	_, list, rel := releaseCheckFixture(t)
	server := filepath.Join(rel, "server", "appearances.dat")
	pkg := filepath.Join(t.TempDir(), "pkg")
	copyTree(t, filepath.Join(rel, "client"), pkg)
	_ = os.WriteFile(filepath.Join(pkg, "bin", "lunaris-assets.json"), []byte("{}"), 0o644)
	p, err := releaseCheck(list, t.TempDir(), server, []string{filepath.Join(pkg, "assets")}, []string{pkg})
	if err != nil || !problemsHave(p, "lunaris-assets.json") {
		t.Errorf("an install tool's file in a package passed: %v %v", err, p)
	}
	// (a file in it: an empty folder is refused for that alone, since the check walks every folder it is given)
	empty := t.TempDir()
	_ = os.WriteFile(filepath.Join(empty, "appearances-x.dat"), []byte("x"), 0o644)
	if _, err := releaseCheck(list, t.TempDir(), server, []string{empty}, nil); err == nil || !strings.Contains(err.Error(), "no catalog") {
		t.Errorf("an assets folder without a catalog passed: %v", err)
	}
	// the creature pictures' assets: the catalog, the appearances and the sheets, no staticdata (build-bundle.ps1 copies
	// only those): checked without an error; without the appearances it is an error
	pics := filepath.Join(t.TempDir(), "pics")
	copyTree(t, filepath.Join(rel, "client", "assets"), pics)
	raw, _ := os.ReadFile(filepath.Join(pics, "catalog-content.json"))
	cat, _ := parseCatalog(string(raw))
	for _, e := range cat {
		if e.Type == "staticdata" {
			_ = os.Remove(filepath.Join(pics, e.File))
		}
	}
	if p, err := releaseCheck(list, t.TempDir(), server, []string{pics}, nil); err != nil || len(p) > 0 {
		t.Errorf("the creature pictures' assets (no staticdata) failed: %v %v", err, p)
	}
	for _, e := range cat {
		if e.Type == "appearances" {
			_ = os.Remove(filepath.Join(pics, e.File))
		}
	}
	if _, err := releaseCheck(list, t.TempDir(), server, []string{pics}, nil); err == nil {
		t.Error("an assets folder without its appearances passed")
	}
	if _, err := releaseCheck(list, t.TempDir(), filepath.Join(empty, "none.dat"), []string{filepath.Join(rel, "client", "assets")}, nil); err == nil {
		t.Error("a missing server appearances file passed")
	}
}

// a package given through a junction is walked all the same (the adversarial review's L3, 2026-10-08: WalkDir does not
// enter a root that is a junction, and an install tool's file passed), and a folder with no file at all is refused
func TestReleaseCheckFilesThroughAJunction(t *testing.T) {
	_, list, rel := releaseCheckFixture(t)
	server := filepath.Join(rel, "server", "appearances.dat")
	pkg := filepath.Join(t.TempDir(), "pkg")
	copyTree(t, filepath.Join(rel, "client"), pkg)
	_ = os.WriteFile(filepath.Join(pkg, "bin", "lunaris-assets.json"), []byte("{}"), 0o644)
	link := filepath.Join(t.TempDir(), "pkg-link")
	junction(t, link, pkg)
	p, err := releaseCheck(list, t.TempDir(), server, []string{filepath.Join(pkg, "assets")}, []string{link})
	if err != nil || !problemsHave(p, "lunaris-assets.json") {
		t.Errorf("an install tool's file in a package given through a junction passed: %v %v", err, p)
	}
	if _, err := releaseCheck(list, t.TempDir(), server, []string{filepath.Join(pkg, "assets")}, []string{t.TempDir()}); err == nil || !strings.Contains(err.Error(), "no file") {
		t.Errorf("a folder with no file passed as a package: %v", err)
	}
}

// a launched source's ids are allowed, and only while the list launches it
func TestReleaseCheckAllowsOnlyLaunchedIDs(t *testing.T) {
	root, _, _ := releaseFixture(t)
	src := t.TempDir()
	writeSource(t, src, "glow", `{"kind":"effect","id":1001,"name":"","size":32}`, false)
	list := writeList(t, `{"what":"the glow","decision":"D-test","sources":["glow"]}`, heldTestObjects)
	rel := filepath.Join(t.TempDir(), "release")
	if _, err := releaseBuild(list, root, src, rel); err != nil {
		t.Fatal(err)
	}
	server := filepath.Join(rel, "server", "appearances.dat")
	assets := []string{filepath.Join(rel, "client", "assets")}
	if p, err := releaseCheck(list, src, server, assets, nil); err != nil || len(p) > 0 {
		t.Fatalf("the launched glow failed the check: %v %v", err, p)
	}
	nothing := writeList(t, ``, heldTestObjects)
	p, err := releaseCheck(nothing, src, server, assets, nil)
	if err != nil || !problemsHave(p, "effect:1001") {
		t.Errorf("the glow passed a list that does not launch it: %v %v", err, p)
	}
}
