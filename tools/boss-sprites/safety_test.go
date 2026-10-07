package main

// The second adversarial review (2026-10-07): each finding, proven first by the reviewer's failing test, now has its
// test here (adapted from the reviewer's), plus the journal and recover, and C4's noMarket.

import (
	"bytes"
	"encoding/json"
	"errors"
	"flag"
	"io/fs"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
)

func copyTree(t *testing.T, from, to string) {
	t.Helper()
	err := filepath.WalkDir(from, func(p string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		rel, _ := filepath.Rel(from, p)
		target := filepath.Join(to, rel)
		if d.IsDir() {
			return os.MkdirAll(target, 0o755)
		}
		return copyFile(p, target)
	})
	if err != nil {
		t.Fatal(err)
	}
}

func cipSheetName(t *testing.T, root string) string {
	t.Helper()
	b, err := resolveBase(root)
	if err != nil {
		t.Fatal(err)
	}
	cat, _ := parseCatalog(b.catalogText)
	for _, e := range cat {
		if e.Type == "sprite" {
			return e.File
		}
	}
	t.Fatal("no CipSoft sheet")
	return ""
}

// junction: a Windows directory junction at link pointing to target (the test is skipped where none can be made)
func junction(t *testing.T, link, target string) {
	t.Helper()
	if out, err := exec.Command("cmd", "/c", "mklink", "/J", link, target).CombinedOutput(); err != nil {
		t.Skipf("no junction: %v %s", err, out)
	}
	t.Cleanup(func() { _ = os.Remove(link) })
}

// mainBuild: main.go's build steps (safeOut, checkUnlocked, resolveBase, build, writeBuild, verify, publish)
func mainBuild(t *testing.T, out, client string, specs []*objectSpec) error {
	t.Helper()
	dir, err := safeOut(out, client)
	if err != nil {
		return err
	}
	if err := checkUnlocked(client); err != nil {
		return err
	}
	b, err := resolveBase(client)
	if err != nil {
		return err
	}
	res, err := build(b, specs, true)
	if err != nil {
		return err
	}
	tmp, err := writeBuild(dir, res)
	if err != nil {
		return err
	}
	if c := verifyBuild(tmp, b, specs); len(c.fails) > 0 {
		t.Fatalf("verify: %v", c.fails)
	}
	return publish(tmp, dir)
}

func hooks(t *testing.T, before func() error, after func(int, string) error) {
	t.Helper()
	hookBeforeWrites, hookAfterWrite = before, after
	t.Cleanup(func() { hookBeforeWrites, hookAfterWrite = nil, nil })
}

// R1: -out naming ANOTHER installed client's assets folder (it holds a lunaris-assets.json too) is refused, and
// nothing of it is touched
func TestBuildOutRefusesAnotherInstalledClient(t *testing.T) {
	clientA, clientB := makeBase(t), makeBase(t)
	specs := testSpecs()
	dirB, _, _ := testBuild(t, clientB, specs)
	if _, err := install(dirB, clientB, nil, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	before := snapshot(t, clientB)
	if err := mainBuild(t, assetsDir(clientB), clientA, specs); err == nil {
		t.Fatal("a build was published into another installed client's assets folder")
	}
	sameSnapshot(t, before, snapshot(t, clientB), "the other client after the refused build")
}

// R1b: -out naming the client itself through a junction is refused (compared by identity, not by spelling)
func TestBuildOutRefusesAJunctionToTheClient(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	link := filepath.Join(t.TempDir(), "client-link")
	junction(t, link, root)
	sheet := cipSheetName(t, root)
	if err := mainBuild(t, filepath.Join(link, "assets"), root, specs); err == nil {
		t.Fatal("-out through a junction to the client passed")
	}
	if _, err := os.Stat(filepath.Join(assetsDir(root), sheet)); err != nil {
		t.Fatal("CipSoft's sheet is gone")
	}
	// a new folder inside the client through the junction (no folder there yet, so only the identity check sees it)
	if err := mainBuild(t, filepath.Join(link, "new-build"), root, specs); err == nil {
		t.Fatal("a new -out inside the client through a junction passed")
	}
	if _, err := os.Stat(filepath.Join(root, "new-build")); !os.IsNotExist(err) {
		t.Fatal("a build folder was made inside the client")
	}
	// and a junction to a folder inside the client
	inner := filepath.Join(t.TempDir(), "assets-link")
	junction(t, inner, assetsDir(root))
	if err := mainBuild(t, inner, root, specs); err == nil {
		t.Fatal("-out through a junction into the client passed")
	}
}

// a build folder is ours only with its marker and nothing its manifest does not list
func TestBuildFolderNeedsItsMarkerAndOnlyItsFiles(t *testing.T) {
	root := makeBase(t)
	dir, res, _ := testBuild(t, root, testSpecs())
	if err := checkOurs(dir); err != nil {
		t.Fatalf("a published build folder was refused: %v", err)
	}
	noMarker := filepath.Join(t.TempDir(), "copy")
	copyTree(t, dir, noMarker)
	_ = os.Remove(filepath.Join(noMarker, buildMarker))
	if err := checkOurs(noMarker); err == nil || !strings.Contains(err.Error(), buildMarker) {
		t.Fatalf("a folder without the marker: %v", err)
	}
	extra := filepath.Join(t.TempDir(), "copy")
	copyTree(t, dir, extra)
	stranger := "sprites-" + strings.Repeat("ab", 32) + ".bmp.lzma"
	_ = os.WriteFile(filepath.Join(extra, stranger), res.files[res.man.Files.Sheets[0]], 0o644)
	if err := checkOurs(extra); err == nil || !strings.Contains(err.Error(), stranger) {
		t.Fatalf("a folder with a sheet its manifest does not list: %v", err)
	}
}

// R2: a COPY of an installed client never touches the real server files: an install into the copy with its own
// server file works, and uninstalling the copy leaves the real client and its server files installed. The copy sits
// beside the real client (as client-s1\ would beside client\), so the recorded relative paths reach the real server
// files from it too: only the client folder's identity tells them apart.
func TestCopyOfAnInstalledClientLeavesTheRealServer(t *testing.T) {
	repo := t.TempDir()
	real := filepath.Join(repo, "client")
	copyTree(t, makeBase(t), real)
	specs := testSpecs()
	dir, res, b := testBuild(t, real, specs)
	existing := filepath.Join(repo, "server", "data", "items", "appearances.dat")
	created := filepath.Join(repo, "server-overrides", "data", "items", "appearances.dat")
	_ = os.MkdirAll(filepath.Dir(existing), 0o755)
	_ = os.WriteFile(existing, b.appBytes, 0o644)
	if _, err := install(dir, real, []string{existing, created}, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	ours := res.files[res.man.Files.Appearances]
	copyRoot := filepath.Join(repo, "client-copy")
	copyTree(t, real, copyRoot)
	own := filepath.Join(t.TempDir(), "appearances.dat")
	_ = os.WriteFile(own, b.appBytes, 0o644)
	if _, err := install(dir, copyRoot, []string{own}, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatalf("an install into the copy with its own server file: %v", err)
	}
	if _, err := uninstall(copyRoot, t.TempDir(), allOfIt); err != nil {
		t.Fatalf("uninstall of the copy: %v", err)
	}
	if cur, _ := os.ReadFile(own); !bytes.Equal(cur, b.appBytes) {
		t.Fatal("the copy's own server file is not CipSoft's again")
	}
	if cur, _ := os.ReadFile(existing); !bytes.Equal(cur, ours) {
		t.Fatal("uninstalling the copy changed the real server file")
	}
	if cur, _ := os.ReadFile(created); !bytes.Equal(cur, ours) {
		t.Fatal("uninstalling the copy removed the real server file the real install created")
	}
	if c := verifyInstalled(real, specs); len(c.fails) > 0 {
		t.Fatalf("the real client after the copy's uninstall: %v", c.fails)
	}
	// and a plain copy (no install of its own) uninstalls without touching them either
	copy2 := filepath.Join(repo, "client-copy2")
	copyTree(t, real, copy2)
	if _, err := uninstall(copy2, t.TempDir(), allOfIt); err != nil {
		t.Fatal(err)
	}
	if cur, _ := os.ReadFile(existing); !bytes.Equal(cur, ours) {
		t.Fatal("uninstalling a plain copy changed the real server file")
	}
}

// R3: another chat changes the catalog while an install runs: the install refuses and changes nothing, and the
// other chat's change stays (deterministic: the change is made at the moment the writes would start)
func TestInstallRefusesAConcurrentEdit(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, _, _ := testBuild(t, root, specs)
	cp := filepath.Join(assetsDir(root), "catalog-content.json")
	var afterEdit map[string]string
	hooks(t, func() error {
		cat, _ := os.ReadFile(cp)
		next, n, err := removeEntries(string(cat), 0, catalogFile(map[string]bool{"minimap-16-0-0-7.bmp.lzma": true}))
		if err != nil || n != 1 {
			return errors.New("the test's edit failed")
		}
		if err := writeAtomic(cp, []byte(next)); err != nil {
			return err
		}
		if err := os.Remove(filepath.Join(assetsDir(root), "minimap-16-0-0-7.bmp.lzma")); err != nil {
			return err
		}
		afterEdit = snapshot(t, root)
		return nil
	}, nil)
	_, err := install(dir, root, nil, specs, t.TempDir(), true, installOpts{})
	if err == nil || !strings.Contains(err.Error(), "changed while this run worked") {
		t.Fatalf("an install over another chat's edit: %v", err)
	}
	delete(afterEdit, filepath.Join("assets", lockName))
	sameSnapshot(t, afterEdit, snapshot(t, root), "after the refused install")
}

// R3b: the same for an assets.json entry added while an uninstall runs
func TestUninstallRefusesAConcurrentEdit(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, res, b := testBuild(t, root, specs)
	srv := filepath.Join(t.TempDir(), "appearances.dat")
	_ = os.WriteFile(srv, b.appBytes, 0o644)
	if _, err := install(dir, root, []string{srv}, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	ap := filepath.Join(root, "assets.json")
	hooks(t, func() error {
		at, _ := os.ReadFile(ap)
		files, _ := arrayStart(string(at))
		next, err := appendEntries(string(at), files, []string{"{\n\"url\":\"assets/subarea-other.bmp.lzma\",\n\"unpack\":false,\n\"localfile\":\"assets/subarea-other.bmp.lzma\"\n}"})
		if err == nil {
			err = writeAtomic(ap, []byte(next))
		}
		return err
	}, nil)
	_, err := uninstall(root, t.TempDir(), allOfIt)
	if err == nil || !strings.Contains(err.Error(), "changed while this run worked") {
		t.Fatalf("an uninstall over another chat's edit: %v", err)
	}
	if at, _ := os.ReadFile(ap); !strings.Contains(string(at), "subarea-other") {
		t.Fatal("the other chat's entry was lost")
	}
	if cur, _ := os.ReadFile(srv); !bytes.Equal(cur, res.files[res.man.Files.Appearances]) {
		t.Fatal("the refused uninstall changed the server file")
	}
}

// a rollback never overwrites a change someone made after our write: it reports it and puts the rest back
func TestRollbackKeepsALaterEdit(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, _, b := testBuild(t, root, specs)
	server := filepath.Join(t.TempDir(), "appearances.dat")
	_ = os.WriteFile(server, b.appBytes, 0o644)
	readOnly(t, server)
	cp := filepath.Join(assetsDir(root), "catalog-content.json")
	hooks(t, nil, func(step int, path string) error {
		if path == cp {
			cat, _ := os.ReadFile(cp)
			next, err := appendEntries(string(cat), 0, []string{"{\n  \"type\":\"minimap\",\n  \"file\":\"minimap-later.bmp.lzma\"\n}"})
			if err == nil {
				err = writeAtomic(cp, []byte(next))
			}
			return err
		}
		return nil
	})
	_, err := install(dir, root, []string{server}, specs, t.TempDir(), true, installOpts{})
	if err == nil || !strings.Contains(err.Error(), "changed by someone after our write") {
		t.Fatalf("the install did not fail and report the later edit: %v", err)
	}
	if cat, _ := os.ReadFile(cp); !strings.Contains(string(cat), "minimap-later.bmp.lzma") {
		t.Fatal("the rollback overwrote the later edit")
	}
	if _, err := os.Stat(filepath.Join(assetsDir(root), lockName)); !os.IsNotExist(err) {
		t.Fatal("the failed install left its lock")
	}
}

// a cut-off re-install (a crash after the catalog and server writes, before the manifest): every command refuses
// until recover, and recover puts back the first build's state exactly; then the re-install works
func TestRecoverAfterACutOffReinstall(t *testing.T) {
	root := makeBase(t)
	specs1 := testSpecs()
	dir1, res1, b := testBuild(t, root, specs1)
	srv := filepath.Join(t.TempDir(), "appearances.dat")
	_ = os.WriteFile(srv, b.appBytes, 0o644)
	if _, err := install(dir1, root, []string{srv}, specs1, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	installed := snapshot(t, root)
	specs2 := testSpecs()
	extra := *specByKind(specs2, "effect")
	extra.ID, extra.slug, extra.test = 1000, "new-effect", false
	specs2 = append(specs2, &extra)
	dir2, _, _ := testBuild(t, root, specs2)
	hooks(t, nil, func(step int, path string) error {
		if path == realPath(srv) || path == srv {
			return errCutOff
		}
		return nil
	})
	if _, err := install(dir2, root, []string{srv}, specs2, t.TempDir(), true, installOpts{}); err != errCutOff {
		t.Fatalf("the test crash did not happen: %v", err)
	}
	hooks(t, nil, nil)
	if err := checkUnlocked(root); err == nil {
		t.Fatal("build and verify would run on a client cut off part-way")
	}
	if _, err := install(dir2, root, []string{srv}, specs2, t.TempDir(), true, installOpts{}); err == nil || !strings.Contains(err.Error(), "recover") {
		t.Fatalf("an install on a cut-off client: %v", err)
	}
	if _, err := recoverClient(root); err != nil {
		t.Fatalf("recover: %v", err)
	}
	sameSnapshot(t, installed, snapshot(t, root), "after recover")
	if cur, _ := os.ReadFile(srv); !bytes.Equal(cur, res1.files[res1.man.Files.Appearances]) {
		t.Fatal("recover did not put the server file back to the first build")
	}
	if _, err := install(dir2, root, []string{srv}, specs2, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatalf("the re-install after recover: %v", err)
	}
	if c := verifyInstalled(root, specs2); len(c.fails) > 0 {
		t.Fatalf("verify after the re-install: %v", c.fails)
	}
}

// a cut-off uninstall (after its catalog write): recover puts it back as installed, and uninstall then finishes
func TestRecoverAfterACutOffUninstall(t *testing.T) {
	root := makeBase(t)
	before := snapshot(t, root)
	specs := testSpecs()
	dir, _, _ := testBuild(t, root, specs)
	if _, err := install(dir, root, nil, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	installed := snapshot(t, root)
	cp := filepath.Join(assetsDir(root), "catalog-content.json")
	hooks(t, nil, func(step int, path string) error {
		if path == cp {
			return errCutOff
		}
		return nil
	})
	if _, err := uninstall(root, t.TempDir(), allOfIt); err != errCutOff {
		t.Fatalf("the test crash did not happen: %v", err)
	}
	hooks(t, nil, nil)
	if _, err := uninstall(root, t.TempDir(), allOfIt); err == nil || !strings.Contains(err.Error(), "recover") {
		t.Fatalf("an uninstall on a cut-off client: %v", err)
	}
	if _, err := recoverClient(root); err != nil {
		t.Fatalf("recover: %v", err)
	}
	sameSnapshot(t, installed, snapshot(t, root), "after recover")
	if _, err := uninstall(root, t.TempDir(), allOfIt); err != nil {
		t.Fatalf("uninstall after recover: %v", err)
	}
	sameSnapshot(t, before, snapshot(t, root), "after uninstall")
}

// recover never overwrites a file changed after the cut-off: it reports it and keeps the lock
func TestRecoverReportsALaterChange(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, _, _ := testBuild(t, root, specs)
	cp := filepath.Join(assetsDir(root), "catalog-content.json")
	hooks(t, nil, func(step int, path string) error {
		if path == cp {
			return errCutOff
		}
		return nil
	})
	if _, err := install(dir, root, nil, specs, t.TempDir(), true, installOpts{}); err != errCutOff {
		t.Fatalf("the test crash did not happen: %v", err)
	}
	hooks(t, nil, nil)
	_ = os.WriteFile(cp, []byte("[]\n"), 0o644) // someone's change after the crash
	if _, err := recoverClient(root); err == nil || !strings.Contains(err.Error(), "neither") {
		t.Fatalf("recover over a later change: %v", err)
	}
	if cat, _ := os.ReadFile(cp); string(cat) != "[]\n" {
		t.Fatal("recover overwrote the later change")
	}
	if err := checkUnlocked(root); err == nil {
		t.Fatal("recover removed the lock although it could not put everything back")
	}
}

// a lock without a journal (cut off before the first change), and a lock left after a finished run
func TestRecoverOnlyTheLock(t *testing.T) {
	root := makeBase(t)
	_ = os.WriteFile(lockPath(root), []byte("boss-sprites install since x, pid 1\n"), 0o644)
	if _, err := recoverClient(root); err != nil || checkUnlocked(root) != nil {
		t.Fatalf("a lock without a journal: %v", err)
	}
	specs := testSpecs()
	dir, _, _ := testBuild(t, root, specs)
	backup := t.TempDir()
	if _, err := install(dir, root, nil, specs, backup, true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	installed := snapshot(t, root)
	runs, _ := filepath.Glob(filepath.Join(backup, "*", "journal.json"))
	if len(runs) != 1 {
		t.Fatalf("journals: %v", runs)
	}
	if err := pointLock(root, "install", filepath.Dir(runs[0])); err != nil {
		t.Fatal(err)
	}
	if _, err := recoverClient(root); err != nil {
		t.Fatalf("a lock left after a finished install: %v", err)
	}
	sameSnapshot(t, installed, snapshot(t, root), "after recover of a finished run")
}

// the order of the writes: install writes the client's files before the server file (the clients know a look first),
// uninstall puts the server file back before the client's (the server forgets it first)
func TestServerOrder(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, _, b := testBuild(t, root, specs)
	srv := filepath.Join(t.TempDir(), "appearances.dat")
	_ = os.WriteFile(srv, b.appBytes, 0o644)
	cp := filepath.Join(assetsDir(root), "catalog-content.json")
	var order []string
	hooks(t, nil, func(step int, path string) error {
		switch path {
		case cp:
			order = append(order, "client")
		case realPath(srv):
			order = append(order, "server")
		}
		return nil
	})
	if _, err := install(dir, root, []string{srv}, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	if strings.Join(order, ",") != "client,server" {
		t.Fatalf("install wrote in the order %v", order)
	}
	order = nil
	if _, err := uninstall(root, t.TempDir(), allOfIt); err != nil {
		t.Fatal(err)
	}
	if strings.Join(order, ",") != "server,client" {
		t.Fatalf("uninstall wrote in the order %v", order)
	}
}

// a server file whose folder was replaced since the install (same path, another folder): uninstall refuses
func TestServerFolderReplaced(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, res, b := testBuild(t, root, specs)
	items := filepath.Join(t.TempDir(), "items")
	_ = os.MkdirAll(items, 0o755)
	srv := filepath.Join(items, "appearances.dat")
	_ = os.WriteFile(srv, b.appBytes, 0o644)
	if _, err := install(dir, root, []string{srv}, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	if err := os.Rename(items, items+"-old"); err != nil {
		t.Fatal(err)
	}
	_ = os.MkdirAll(items, 0o755)
	_ = os.WriteFile(srv, res.files[res.man.Files.Appearances], 0o644)
	installed := snapshot(t, root)
	if _, err := uninstall(root, t.TempDir(), allOfIt); err == nil || !strings.Contains(err.Error(), "not in the folder our install wrote") {
		t.Fatalf("an uninstall into a replaced folder: %v", err)
	}
	sameSnapshot(t, installed, snapshot(t, root), "after the refused uninstall")
	if cur, _ := os.ReadFile(srv); !bytes.Equal(cur, res.files[res.man.Files.Appearances]) {
		t.Fatal("the file in the new folder was changed")
	}
}

// R6: a server path inside the client (its own CipSoft appearances file) is refused
func TestServerPathInsideTheClientRefused(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, _, b := testBuild(t, root, specs)
	before := snapshot(t, root)
	if _, err := install(dir, root, []string{filepath.Join(assetsDir(root), b.appName)}, specs, t.TempDir(), true, installOpts{}); err == nil {
		t.Fatal("the client's own CipSoft appearances file was accepted as a server file")
	}
	sameSnapshot(t, before, snapshot(t, root), "after the refused install")
}

// R7: an assets.json written with other spacing and escaped slashes (valid JSON): no entry listed twice, and
// uninstall gives back the exact bytes
func TestAssetsJSONWithOtherSpacing(t *testing.T) {
	root := makeBase(t)
	ap := filepath.Join(root, "assets.json")
	at, _ := os.ReadFile(ap)
	spaced := strings.ReplaceAll(string(at), `":`, `": `)
	spaced = strings.ReplaceAll(spaced, `assets/`, `assets\/`)
	var chk map[string]any
	if err := json.Unmarshal([]byte(spaced), &chk); err != nil {
		t.Fatal(err)
	}
	_ = os.WriteFile(ap, []byte(spaced), 0o644)
	_ = os.WriteFile(ap+".sha256", []byte(sha([]byte(spaced))+"\n"), 0o644)
	before := snapshot(t, root)
	specs := testSpecs()
	dir, _, _ := testBuild(t, root, specs)
	if _, err := install(dir, root, nil, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatalf("install: %v", err)
	}
	got, _ := os.ReadFile(ap)
	var doc struct {
		Files []map[string]any `json:"files"`
	}
	if err := json.Unmarshal(got, &doc); err != nil {
		t.Fatal(err)
	}
	count := map[string]int{}
	for _, f := range doc.Files {
		if lf, ok := f["localfile"].(string); ok {
			count[lf]++
		}
	}
	for lf, n := range count {
		if n > 1 {
			t.Errorf("assets.json lists %s %d times", lf, n)
		}
	}
	if c := verifyInstalled(root, specs); len(c.fails) > 0 {
		t.Fatalf("verify -installed: %v", c.fails)
	}
	if _, err := uninstall(root, t.TempDir(), allOfIt); err != nil {
		t.Fatalf("uninstall: %v", err)
	}
	sameSnapshot(t, before, snapshot(t, root), "after uninstall")
}

// R10 (M8's class): a text flag never takes the next flag as its value
func TestFlagValueThatIsAFlag(t *testing.T) {
	fs := flag.NewFlagSet("install", flag.ContinueOnError)
	fs.String("out", "x", "")
	fs.String("server", "", "")
	fs.Bool("allow-test", false, "")
	_ = fs.Parse([]string{"-out", "x", "-server", "-allow-test"})
	if err := flagValueProblem(fs); err == nil {
		t.Fatal("'-server -allow-test' was accepted")
	}
	fb := flag.NewFlagSet("build", flag.ContinueOnError)
	fb.String("out", "x", "")
	fb.Bool("test", false, "")
	_ = fb.Parse([]string{"-out", "-test"})
	if err := flagValueProblem(fb); err == nil {
		t.Fatal("'-out -test' was accepted")
	}
	ok := flag.NewFlagSet("art", flag.ContinueOnError)
	ok.Float64("k", 0.7, "")
	ok.String("in", "", "")
	_ = ok.Parse([]string{"-k", "-0.5", "-in", "a.png"})
	if err := flagValueProblem(ok); err != nil {
		t.Fatalf("a negative number was refused: %v", err)
	}
}

// noMarket drops the template's Market row (the item is then neither sold on the Market nor stowed); market and
// noMarket together are refused
func TestNoMarket(t *testing.T) {
	root := makeBase(t)
	b, _ := resolveBase(root)
	ids, flags, _ := idsOf(b.appBytes)
	yes := true
	s := &objectSpec{Kind: "object", ID: 64000, CopyFlagsFrom: 34095, Flags: &flagsSpec{NoMarket: &yes}}
	if err := checkFlags(s, ids[1], flags); err != nil {
		t.Fatal(err)
	}
	got, err := buildFlags(s, flags)
	if err != nil {
		t.Fatal(err)
	}
	fs, _ := parseFields(got)
	for _, f := range fs {
		if f.num == 36 {
			t.Fatal("the Market row is still there")
		}
	}
	both := &objectSpec{Kind: "object", ID: 64000, Flags: &flagsSpec{NoMarket: &yes, Market: &marketSpec{Category: 1}}}
	if err := checkFlags(both, ids[1], flags); err == nil {
		t.Fatal("market and noMarket together were accepted")
	}
}

// a Market id of another object needs its reason (S2's review, L4): with a typo in tradeAs the Market would count our
// item as one of CipSoft's but sell only the real one (a failed sale can lose real items), and the Supply Stash would
// refuse it; a showAs typo shows it as that item. A reason without a letter or digit, a reason that explains nothing,
// and an id that is neither this object nor CipSoft's (with a reason too: negative, past 65535) are refused
func TestMarketIDOfAnotherObject(t *testing.T) {
	root := makeBase(t)
	b, _ := resolveBase(root)
	ids, flags, _ := idsOf(b.appBytes)
	if !ids[1][34095] {
		t.Fatal("the test base has no object 34095")
	}
	mk := func(trade, show int, why string) *objectSpec {
		return &objectSpec{Kind: "object", ID: 64000, CopyFlagsFrom: 34095,
			Flags: &flagsSpec{Market: &marketSpec{Category: 1, TradeAs: trade, ShowAs: show, Why: why}}}
	}
	cases := []struct {
		name string
		s    *objectSpec
		want string // "" = accepted, else a part of the refusal
	}{
		{"another trade id", mk(34095, 0, ""), "tradeAs 34095 names another object"},
		{"another show id", mk(0, 34095, ""), "showAs 34095 names another object"},
		{"another show id, its own trade id", mk(64000, 34095, ""), "showAs 34095 names another object"},
		{"a blank reason", mk(34095, 34095, "  "), "tradeAs 34095 names another object"},
		{"a zero-width reason", mk(34095, 0, "\xe2\x80\x8b"), "tradeAs 34095 names another object"},
		{"a reason of dots", mk(0, 34095, "..."), "showAs 34095 names another object"},
		{"a reason for nothing", mk(0, 0, "x"), "are this object"},
		{"a reason for its own id", mk(64000, 64000, "x"), "are this object"},
		{"a zero-width reason for nothing", mk(0, 0, "\xe2\x80\x8b"), "are this object"},
		{"an unknown id with a reason", mk(55555, 0, "x"), "neither this object nor one of CipSoft's"},
		{"a negative id with a reason", mk(0, -1, "x"), "neither this object nor one of CipSoft's"},
		{"an id past 65535 with a reason", mk(34095+65536, 0, "x"), "neither this object nor one of CipSoft's"},
		{"none", mk(0, 0, ""), ""},
		{"a blank reason for nothing", mk(0, 0, "  "), ""},
		{"its own id", mk(64000, 64000, ""), ""},
		{"another, with its reason", mk(34095, 34095, "its worn state, sold as the ring"), ""},
	}
	for _, c := range cases {
		err := checkFlags(c.s, ids[1], flags)
		switch {
		case c.want == "" && err != nil:
			t.Errorf("%s was refused: %v", c.name, err)
		case c.want != "" && (err == nil || !strings.Contains(err.Error(), c.want)):
			t.Errorf("%s: want a refusal with %q, got %v", c.name, c.want, err)
		}
	}
}

// build checks every source's flags, and so do verify and install (install verifies the build first): a build made by
// an exe from before a check, or by hand, never installs a source today's checks refuse (the L4 review)
func TestBuildAndVerifyCheckTheFlags(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	var item *objectSpec
	for _, s := range specs {
		if s.Kind == "object" {
			item = s
		}
	}
	item.Flags.Market = &marketSpec{Category: 1, TradeAs: 34095, Why: "the check's own test"}
	dir, _, b := testBuild(t, root, specs) // builds and verifies with the reason
	item.Flags.Market.Why = ""
	const want = "tradeAs 34095 names another object"
	fresh, err := resolveBase(root)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := build(fresh, specs, true); err == nil || !strings.Contains(err.Error(), want) {
		t.Fatalf("build without the reason: want %q, got %v", want, err)
	}
	if c := verifyBuild(dir, b, specs); !strings.Contains(strings.Join(c.fails, "\n"), want) {
		t.Fatalf("verify of a build whose source now fails its flags: want %q, got %v", want, c.fails)
	}
}

// sound (review 2): two names for one server file (server2\data\items is a junction to server\data\items)
func TestJunctionPairServerFiles(t *testing.T) {
	root := makeBase(t)
	specs := testSpecs()
	dir, res, b := testBuild(t, root, specs)
	srvRoot := t.TempDir()
	items := filepath.Join(srvRoot, "server", "data", "items")
	_ = os.MkdirAll(items, 0o755)
	_ = os.MkdirAll(filepath.Join(srvRoot, "server2", "data"), 0o755)
	link := filepath.Join(srvRoot, "server2", "data", "items")
	junction(t, link, items)
	a := filepath.Join(items, "appearances.dat")
	a2 := filepath.Join(link, "appearances.dat")
	_ = os.WriteFile(a, b.appBytes, 0o644)
	before := snapshot(t, root)
	if _, err := install(dir, root, []string{a, a2}, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	if cur, _ := os.ReadFile(a2); !bytes.Equal(cur, res.files[res.man.Files.Appearances]) {
		t.Fatal("not installed")
	}
	if m, _ := readManifest(root); len(m.Servers) != 1 {
		t.Fatalf("one file under two names is recorded %d times", len(m.Servers))
	}
	if _, err := uninstall(root, t.TempDir(), allOfIt); err != nil {
		t.Fatal(err)
	}
	if cur, _ := os.ReadFile(a); !bytes.Equal(cur, b.appBytes) {
		t.Fatal("uninstall did not put CipSoft's file back")
	}
	sameSnapshot(t, before, snapshot(t, root), "after uninstall")
}

// sound (review 2): no assets.json; a CipSoft assets.json without the catalog and appearances entries
func TestAssetsJSONVariants(t *testing.T) {
	for _, mode := range []string{"none", "lacks"} {
		root := makeBase(t)
		ap := filepath.Join(root, "assets.json")
		if mode == "none" {
			_ = os.Remove(ap)
			_ = os.Remove(ap + ".sha256")
		} else {
			at, _ := os.ReadFile(ap)
			b0, _ := resolveBase(root)
			files, _ := arrayStart(string(at))
			next, _, _ := removeEntries(string(at), files, assetsFile(map[string]bool{"catalog-content.json": true, b0.appName: true}))
			_ = os.WriteFile(ap, []byte(next), 0o644)
			_ = os.WriteFile(ap+".sha256", []byte(sha([]byte(next))+"\n"), 0o644)
		}
		before := snapshot(t, root)
		specs := testSpecs()
		dir, _, _ := testBuild(t, root, specs)
		if _, err := install(dir, root, nil, specs, t.TempDir(), true, installOpts{}); err != nil {
			t.Fatalf("%s: %v", mode, err)
		}
		if c := verifyInstalled(root, specs); len(c.fails) > 0 {
			t.Errorf("%s: verify -installed: %v", mode, c.fails)
		}
		if _, err := uninstall(root, t.TempDir(), allOfIt); err != nil {
			t.Fatalf("%s: %v", mode, err)
		}
		sameSnapshot(t, before, snapshot(t, root), mode+": after uninstall")
	}
}

// arrayStart finds the top-level "files" only
func TestArrayStart(t *testing.T) {
	text := `{"note":"the \"files\" list","meta":{"files":[1]},"files" : [ {"localfile":"assets/a"} ]}`
	i, err := arrayStart(text)
	if err != nil || text[i] != '[' || !strings.HasPrefix(text[i:], `[ {"localfile"`) {
		t.Fatalf("arrayStart: %d %v", i, err)
	}
	if _, err := arrayStart(`{"files":null}`); err == nil {
		t.Fatal(`"files": null was accepted`)
	}
}
