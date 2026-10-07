package main

// The server's copy of the appearances (server.go; the owner's R12, 2026-10-07, S2): a source with
// "serverMarket": false keeps its whole Market row in the clients' files and loses the row's trade id in the server's
// (Canary: the item type from the row's category kept, ware id 0). Each check has a case where it alone fails (the
// install's adversarial review: several passed for another check's reason).

import (
	"bytes"
	"encoding/json"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func boolp(b bool) *bool { return &b }

// record: the record (field kind, id) of an appearances file, nil when absent
func record(app []byte, kind, id int) []byte {
	fs, _ := parseFields(app)
	for _, f := range fs {
		if f.num != kind {
			continue
		}
		if rid, _ := recordID(f.data); rid == id {
			return f.data
		}
	}
	return nil
}

// objectFlags: the flags of object id in an appearances file
func objectFlags(t *testing.T, app []byte, id int) []field {
	t.Helper()
	rec := record(app, 1, id)
	if rec == nil {
		t.Fatalf("object %d is not in the appearances", id)
	}
	rf, _ := parseFields(rec)
	fl, _ := firstData(rf, 3)
	ff, _ := parseFields(fl)
	return ff
}

// marketRow: the Market row's fields of object id (nil without a row)
func marketRow(t *testing.T, app []byte, id int) []field {
	t.Helper()
	for _, f := range objectFlags(t, app, id) {
		if f.num == 36 {
			m, _ := parseFields(f.data)
			return m
		}
	}
	return nil
}

func hasField(fs []field, num int) bool {
	for _, f := range fs {
		if f.num == num {
			return true
		}
	}
	return false
}

// marketOffSpecs: the test objects with the item's Market trading kept off the server
func marketOffSpecs() []*objectSpec {
	specs := testSpecs()
	for _, s := range specs {
		if s.Kind == "object" {
			s.ServerMarket = boolp(false)
		}
	}
	return specs
}

// rewrite: an appearances file's appended records, each passed through fn (kind, id, record) -> the record to write
// (nil leaves it out) and the field number to write it under
func rewrite(app []byte, baseLen int, fn func(kind, id int, rec []byte) ([]byte, int)) []byte {
	tail, _ := parseFields(app[baseLen:])
	w := pbw{b: append([]byte(nil), app[:baseLen]...)}
	for _, f := range tail {
		id, _ := recordID(f.data)
		rec, kind := fn(f.num, id, f.data)
		if rec != nil {
			w.msg(kind, rec)
		}
	}
	return w.b
}

// withFlags: a record with its flags passed through fn
func withFlags(rec []byte, fn func([]field) []byte) []byte {
	rf, _ := parseFields(rec)
	var r pbw
	for _, x := range rf {
		if x.num != 3 {
			r.raw(x.raw)
			continue
		}
		fl, _ := parseFields(x.data)
		r.msg(3, fn(fl))
	}
	return r.b
}

// withoutFlag: a flags list without flag num
func withoutFlag(num int) func([]field) []byte {
	return func(fl []field) []byte {
		var w pbw
		for _, y := range fl {
			if y.num != num {
				w.raw(y.raw)
			}
		}
		return w.b
	}
}

// the build writes the server's copy: the clients' appearances with the item's Market trade id left out, its category
// and show-as kept, nothing else changed (asserted on build's own output, before any verify)
func TestServerCopyBuild(t *testing.T) {
	root := makeBase(t)
	b, err := resolveBase(root)
	if err != nil {
		t.Fatal(err)
	}
	res, err := build(b, marketOffSpecs(), true)
	if err != nil {
		t.Fatal(err)
	}
	m := res.man
	if m.Files.ServerAppearances == "" || m.Files.ServerAppearances == m.Files.Appearances {
		t.Fatalf("no server copy: %q", m.Files.ServerAppearances)
	}
	if strings.Join(m.ServerMarketOff, ",") != "object:64999" {
		t.Fatalf("the manifest's off list: %v", m.ServerMarketOff)
	}
	app := res.files[m.Files.Appearances]
	srv := res.files[m.Files.ServerAppearances]
	if srv == nil || m.Files.ServerAppearances != "appearances-"+sha(srv)+".dat" {
		t.Fatal("the build's files lack the copy, or its name is not its SHA-256")
	}
	cm, sm := marketRow(t, app, 64999), marketRow(t, srv, 64999)
	if !hasField(cm, 1) || !hasField(cm, 2) || !hasField(cm, 3) {
		t.Fatalf("the clients' Market row lost a field: %v", describeFlagFields(cm))
	}
	if sm == nil || !hasField(sm, 1) || hasField(sm, 2) || !hasField(sm, 3) {
		t.Fatalf("the server copy's Market row: %v (category and show-as kept, no trade id)", describeFlagFields(sm))
	}
	lines, err := diffAppearances(app, srv)
	if err != nil || !strings.Contains(lines[1], "added (0)") || !strings.Contains(lines[2], "removed (0)") || !strings.Contains(lines[3], "changed (1): object 64999") {
		t.Fatalf("the server copy against the clients': %v %v", lines, err)
	}
	if !bytes.Equal(srv[:len(b.appBytes)], b.appBytes) {
		t.Fatal("CipSoft's bytes are not the server copy's prefix")
	}
	if !strings.Contains(strings.Join(res.report, "\n"), "64999") {
		t.Errorf("the report does not name the item whose trade id stays off the server: %q", res.report)
	}
	// without serverMarket: no copy, no off list
	res2, err := build(b, testSpecs(), true)
	if err != nil {
		t.Fatal(err)
	}
	if res2.man.Files.ServerAppearances != "" || len(res2.man.ServerMarketOff) != 0 {
		t.Fatalf("a build without serverMarket has a copy %q or an off list %v", res2.man.Files.ServerAppearances, res2.man.ServerMarketOff)
	}
}

func describeFlagFields(fs []field) []int {
	var n []int
	for _, f := range fs {
		n = append(n, f.num)
	}
	return n
}

// serverMarket is for objects with a Market trade id: on an effect, or on an object without a Market row, it is refused
func TestServerMarketRefusals(t *testing.T) {
	src := t.TempDir()
	writeSource(t, src, "fx", `{"kind":"effect","id":1000,"name":"","size":32,"serverMarket":false}`, false)
	if _, err := loadSpecs(src); err == nil || !strings.Contains(err.Error(), "serverMarket") {
		t.Fatalf("serverMarket on an effect: %v", err)
	}
	root := makeBase(t)
	specs := marketOffSpecs()
	for _, s := range specs {
		if s.Kind == "object" {
			s.CopyFlagsFrom = 0 // no template: no Market row
		}
	}
	b, err := resolveBase(root)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := build(b, specs, true); err == nil || !strings.Contains(err.Error(), "no Market trade id") {
		t.Fatalf("serverMarket false on an object without a Market row: %v", err)
	}
}

// install writes the server copy to every server file (never into the client), verify -installed checks it, a
// reinstall leaves it, and uninstall puts every server file back
func TestServerCopyInstallUninstall(t *testing.T) {
	root := makeBase(t)
	before := snapshot(t, root)
	specs := marketOffSpecs()
	dir, res, b := testBuild(t, root, specs)
	m := res.man
	srvDir := t.TempDir()
	s1 := filepath.Join(srvDir, "s1", "appearances.dat")
	s2 := filepath.Join(srvDir, "s2", "appearances.dat")
	_ = os.MkdirAll(filepath.Dir(s1), 0o755)
	_ = os.MkdirAll(filepath.Dir(s2), 0o755)
	if err := os.WriteFile(s1, b.appBytes, 0o644); err != nil {
		t.Fatal(err)
	}
	if _, err := install(dir, root, []string{s1, s2}, specs, t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	srv, _ := os.ReadFile(filepath.Join(dir, m.Files.ServerAppearances))
	for _, p := range []string{s1, s2} {
		if cur, _ := os.ReadFile(p); !bytes.Equal(cur, srv) {
			t.Fatalf("%s is not the server copy", p)
		}
	}
	if _, err := os.Stat(filepath.Join(assetsDir(root), m.Files.ServerAppearances)); err == nil {
		t.Fatal("the server copy went into the client folder")
	}
	cat, _ := os.ReadFile(filepath.Join(assetsDir(root), "catalog-content.json"))
	at, _ := os.ReadFile(filepath.Join(root, "assets.json"))
	if strings.Contains(string(cat)+string(at), m.Files.ServerAppearances) || !strings.Contains(string(cat), m.Files.Appearances) {
		t.Fatal("the client's catalog or assets.json names the server copy, or not the clients' appearances")
	}
	if c := verifyInstalled(root, specs); len(c.fails) > 0 {
		t.Fatalf("verify -installed: %v", c.fails)
	}
	// a reinstall of the same build changes no server file
	log, err := install(dir, root, []string{s1, s2}, specs, t.TempDir(), true, installOpts{})
	if err != nil {
		t.Fatalf("a reinstall: %v", err)
	}
	if strings.Contains(strings.Join(log, "\n"), "server file") {
		t.Errorf("a reinstall wrote a server file again: %q", log)
	}
	if _, err := uninstall(root, t.TempDir(), allOfIt); err != nil {
		t.Fatalf("uninstall: %v", err)
	}
	if cur, _ := os.ReadFile(s1); !bytes.Equal(cur, b.appBytes) {
		t.Fatal("uninstall did not put CipSoft's appearances back in the server file")
	}
	if _, err := os.Stat(s2); !os.IsNotExist(err) {
		t.Fatal("uninstall left the server file our install created")
	}
	sameSnapshot(t, before, snapshot(t, root), "the client after uninstall")
}

// an install moves the server files from the clients' appearances to the server copy; back only when
// -allow-server-market names the objects (a source that lost its key by mistake is refused); a server file someone
// else changed is refused
func TestServerCopyFollowsThePreviousInstall(t *testing.T) {
	root := makeBase(t)
	s := filepath.Join(t.TempDir(), "appearances.dat")
	dirA, resA, b := testBuild(t, root, testSpecs())
	_ = os.WriteFile(s, b.appBytes, 0o644)
	if _, err := install(dirA, root, []string{s}, testSpecs(), t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	if cur, _ := os.ReadFile(s); !bytes.Equal(cur, resA.files[resA.man.Files.Appearances]) {
		t.Fatal("without serverMarket the server file is not the clients' appearances")
	}
	dirB, resB, _ := testBuild(t, root, marketOffSpecs())
	if _, err := install(dirB, root, []string{s}, marketOffSpecs(), t.TempDir(), true, installOpts{}); err != nil {
		t.Fatalf("from the clients' appearances to the server copy: %v", err)
	}
	if cur, _ := os.ReadFile(s); !bytes.Equal(cur, resB.files[resB.man.Files.ServerAppearances]) {
		t.Fatal("the server file is not the server copy")
	}
	dirC, resC, _ := testBuild(t, root, testSpecs())
	before := snapshot(t, root)
	if _, err := install(dirC, root, []string{s}, testSpecs(), t.TempDir(), true, installOpts{}); err == nil || !strings.Contains(err.Error(), "object:64999") {
		t.Fatalf("Market trading turned back on without -allow-server-market: %v", err)
	}
	sameSnapshot(t, before, snapshot(t, root), "the client after the refused turn-on")
	if cur, _ := os.ReadFile(s); !bytes.Equal(cur, resB.files[resB.man.Files.ServerAppearances]) {
		t.Fatal("the refused install changed the server file")
	}
	if _, err := install(dirC, root, []string{s}, testSpecs(), t.TempDir(), true, installOpts{allowServerMarket: map[string]bool{"object:64999": true}}); err != nil {
		t.Fatalf("from the server copy back, named with -allow-server-market: %v", err)
	}
	if cur, _ := os.ReadFile(s); !bytes.Equal(cur, resC.files[resC.man.Files.Appearances]) {
		t.Fatal("the server file is not the clients' appearances again")
	}
	// someone else's file: refused, nothing changed
	_ = os.WriteFile(s, append(append([]byte(nil), b.appBytes...), 0x08, 0x01), 0o644)
	before = snapshot(t, root)
	if _, err := install(dirB, root, []string{s}, marketOffSpecs(), t.TempDir(), true, installOpts{}); err == nil || !strings.Contains(err.Error(), "neither") {
		t.Fatalf("a server file someone changed was overwritten: %v", err)
	}
	sameSnapshot(t, before, snapshot(t, root), "the client after the refused install")
}

// itemRecord: an object record with a Market row (with or without its trade id) and forge classification 4, or with no
// Market row at all (noMarket)
func itemRecord(id int, row, trade bool) []byte {
	var fl pbw
	if row {
		var m pbw
		m.u(1, 1)
		if trade {
			m.u(2, uint64(id))
		}
		m.u(3, uint64(id))
		fl.msg(36, m.b)
	}
	var c pbw
	c.u(1, 4)
	fl.msg(48, c.b)
	var r pbw
	r.u(1, uint64(id))
	r.msg(3, fl.b)
	return r.b
}

// the server file's own records decide what is turned back on: an object whose new record has a trade id; one still
// off, one moved to noMarket (no row: no trading) or one gone from the build is not
func TestMarketTurnedOn(t *testing.T) {
	prev := &manifest{ServerMarketOff: []string{"object:64000", "object:64001", "object:64002", "object:64003"}}
	var srv pbw
	srv.msg(1, itemRecord(64000, true, false))
	srv.msg(1, itemRecord(64001, true, true))
	srv.msg(1, itemRecord(64003, false, false))
	if got := strings.Join(marketTurnedOn(prev, srv.b), ","); got != "object:64001" {
		t.Fatalf("turned on: %q (64000 still off, 64002 gone: -allow-remove's business, 64003 noMarket: not traded)", got)
	}
	if got := marketTurnedOn(nil, srv.b); len(got) != 0 {
		t.Fatalf("a first install turns nothing back on: %v", got)
	}
	on := []string{"object:64001"}
	if err := checkAllowServerMarket(nil, on); err == nil {
		t.Fatal("a turn-on without a name passed")
	}
	if err := checkAllowServerMarket(map[string]bool{"object:64001": true}, on); err != nil {
		t.Fatalf("a named turn-on refused: %v", err)
	}
	if err := checkAllowServerMarket(map[string]bool{"all": true}, on); err != nil {
		t.Fatalf("all refused: %v", err)
	}
	if err := checkAllowServerMarket(map[string]bool{"object:64001": true, "object:64005": true}, on); err == nil {
		t.Fatal("a name that turns nothing on passed")
	}
	if err := checkAllowServerMarket(map[string]bool{"all": true}, nil); err == nil {
		t.Fatal("all with nothing turned on passed")
	}
	if err := checkAllowServerMarket(nil, nil); err != nil {
		t.Fatalf("nothing to turn on, nothing named: %v", err)
	}
}

// R12's second review: the build fails closed. A classified item with a Market trade id must state "serverMarket"
// (a missing key used to mean trading on: a new piece, a key lost, or a fresh client folder whose manifest forgot);
// "serverMarket": null is refused as hold's empty reason is; an unclassified item needs no key
func TestServerMarketFailsClosed(t *testing.T) {
	for _, v := range []string{`"serverMarket":null`, `"ServerMarket":null`} {
		src := t.TempDir()
		writeSource(t, src, "obj", `{"kind":"object","id":64000,"name":"x","size":32,`+v+`}`, false)
		if _, err := loadSpecs(src); err == nil || !strings.Contains(err.Error(), "true or false") {
			t.Errorf("%s: %v", v, err)
		}
	}
	root := makeBase(t)
	b, err := resolveBase(root)
	if err != nil {
		t.Fatal(err)
	}
	specs := testSpecs()
	for _, s := range specs {
		if s.Kind == "object" {
			s.ServerMarket = nil
		}
	}
	if _, err := build(b, specs, true); err == nil || !strings.Contains(err.Error(), "must state \"serverMarket\"") {
		t.Fatalf("a classified item with a Market trade id and no serverMarket was built: %v", err)
	}
	zero := 0
	for _, s := range specs {
		if s.Kind == "object" {
			s.Flags.Classification = &zero
		}
	}
	if _, err := build(b, specs, true); err != nil {
		t.Fatalf("an unclassified item without serverMarket refused: %v", err)
	}
}

// while a copy is installed, a server file someone else changed is still refused by install and uninstall (the
// second review: heldByInstall accepting any file whenever a copy is installed passed every test)
func TestCopyInstalledRefusesForeignFiles(t *testing.T) {
	root := makeBase(t)
	s := filepath.Join(t.TempDir(), "appearances.dat")
	dir, _, b := testBuild(t, root, marketOffSpecs())
	_ = os.WriteFile(s, b.appBytes, 0o644)
	if _, err := install(dir, root, []string{s}, marketOffSpecs(), t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	foreign := append(append([]byte(nil), b.appBytes...), 0x08, 0x02)
	_ = os.WriteFile(s, foreign, 0o644)
	before := snapshot(t, root)
	if _, err := install(dir, root, []string{s}, marketOffSpecs(), t.TempDir(), true, installOpts{}); err == nil || !strings.Contains(err.Error(), "neither") {
		t.Fatalf("install overwrote a foreign server file while a copy is installed: %v", err)
	}
	if _, err := uninstall(root, t.TempDir(), allOfIt); err == nil || !strings.Contains(err.Error(), "neither") {
		t.Fatalf("uninstall took a foreign server file while a copy is installed: %v", err)
	}
	sameSnapshot(t, before, snapshot(t, root), "the client after the refusals")
	if cur, _ := os.ReadFile(s); !bytes.Equal(cur, foreign) {
		t.Fatal("the foreign server file was changed")
	}
}

// install's flags: each list parsed as the tool writes ids, -allow-server-market into its own option, an error naming
// its own flag (the second review: the error named -allow-remove)
func TestInstallOptsFromFlags(t *testing.T) {
	o, err := installOptsFromFlags("src", "object:64000", "object:064001,all")
	if err != nil {
		t.Fatal(err)
	}
	if !o.allowRemove["object:64000"] || len(o.allowRemove) != 1 || !o.allowServerMarket["object:64001"] || !o.allowServerMarket["all"] || len(o.allowServerMarket) != 2 || len(o.holdRoots) != 1 || o.holdRoots[0] != "src" {
		t.Fatalf("options: %+v", o)
	}
	if _, err := installOptsFromFlags("src", "", "64001"); err == nil || !strings.Contains(err.Error(), "-allow-server-market") {
		t.Fatalf("a bad -allow-server-market name: %v", err)
	}
	if _, err := installOptsFromFlags("src", "x:1", ""); err == nil || !strings.Contains(err.Error(), "-allow-remove") {
		t.Fatalf("a bad -allow-remove name: %v", err)
	}
}

// a tracked server file put back to the clients' appearances (a git checkout or stash after the install): it is
// still ours, so uninstall takes it back and an install replaces it (the review's L6)
func TestServerFileBackFromGit(t *testing.T) {
	root := makeBase(t)
	s := filepath.Join(t.TempDir(), "appearances.dat")
	dir, res, b := testBuild(t, root, marketOffSpecs())
	_ = os.WriteFile(s, b.appBytes, 0o644)
	if _, err := install(dir, root, []string{s}, marketOffSpecs(), t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	app := res.files[res.man.Files.Appearances]
	_ = os.WriteFile(s, app, 0o644)
	if _, err := install(dir, root, []string{s}, marketOffSpecs(), t.TempDir(), true, installOpts{}); err != nil {
		t.Fatalf("an install over the clients' appearances in a server file: %v", err)
	}
	if cur, _ := os.ReadFile(s); !bytes.Equal(cur, res.files[res.man.Files.ServerAppearances]) {
		t.Fatal("the install did not write the copy over it")
	}
	_ = os.WriteFile(s, app, 0o644)
	if _, err := uninstall(root, t.TempDir(), allOfIt); err != nil {
		t.Fatalf("uninstall refused the clients' appearances in a server file: %v", err)
	}
	if cur, _ := os.ReadFile(s); !bytes.Equal(cur, b.appBytes) {
		t.Fatal("uninstall did not put CipSoft's appearances back")
	}
}

// tamperCopy: a build folder whose server copy loses another flag of the item (still named by its SHA-256, the manifest
// updated): only the copy's field-by-field check can see it
func tamperCopy(t *testing.T, dir string, baseLen int) {
	t.Helper()
	m := &manifest{}
	raw, _ := os.ReadFile(filepath.Join(dir, "lunaris-assets.json"))
	if err := json.Unmarshal(raw, m); err != nil {
		t.Fatal(err)
	}
	srv, _ := os.ReadFile(filepath.Join(dir, m.Files.ServerAppearances))
	bad := rewrite(srv, baseLen, func(kind, id int, rec []byte) ([]byte, int) {
		if kind == 1 && id == 64999 {
			return withFlags(rec, withoutFlag(34)), kind
		}
		return rec, kind
	})
	_ = os.Remove(filepath.Join(dir, m.Files.ServerAppearances))
	m.Files.ServerAppearances = "appearances-" + sha(bad) + ".dat"
	_ = os.WriteFile(filepath.Join(dir, m.Files.ServerAppearances), bad, 0o644)
	mj, _ := json.MarshalIndent(m, "", "  ")
	_ = os.WriteFile(filepath.Join(dir, "lunaris-assets.json"), append(mj, '\n'), 0o644)
}

// install and verify check a build's copy field by field: a copy that lost more than the trade id is refused (the
// review's M3: these calls had no test)
func TestInstallAndVerifyCheckTheCopy(t *testing.T) {
	root := makeBase(t)
	specs := marketOffSpecs()
	dir, _, b := testBuild(t, root, specs)
	tamperCopy(t, dir, len(b.appBytes))
	if c := verifyBuild(dir, b, specs); len(c.fails) == 0 {
		t.Fatal("verify passed a build whose copy lost the item's slot")
	}
	before := snapshot(t, root)
	s := filepath.Join(t.TempDir(), "appearances.dat")
	_ = os.WriteFile(s, b.appBytes, 0o644)
	if _, err := install(dir, root, []string{s}, specs, t.TempDir(), true, installOpts{}); err == nil || !strings.Contains(err.Error(), "does not verify") {
		t.Fatalf("install took a copy that lost the item's slot: %v", err)
	}
	sameSnapshot(t, before, snapshot(t, root), "the client after the refused copy")
	if cur, _ := os.ReadFile(s); !bytes.Equal(cur, b.appBytes) {
		t.Fatal("the refused install wrote the server file")
	}
}

// a build folder holding a copy is a build folder of ours: build may replace it (checkOurs lists the copy)
func TestBuildFolderWithACopyIsOurs(t *testing.T) {
	root := makeBase(t)
	dir, _, _ := testBuild(t, root, marketOffSpecs())
	if _, err := safeOut(dir, root); err != nil {
		t.Fatalf("a build folder with a server copy is not taken for ours: %v", err)
	}
}

// verifyServer and verifyServerCopy: each case breaks exactly one of their checks
func TestVerifyServerCopy(t *testing.T) {
	root := makeBase(t)
	specs := marketOffSpecs()
	_, res, b := testBuild(t, root, specs)
	m := &res.man
	app := res.files[m.Files.Appearances]
	srv := res.files[m.Files.ServerAppearances]
	n := len(b.appBytes)
	ok := &checker{}
	verifyServer(ok, app, srv, n, specs, "copy")
	if len(ok.fails) > 0 {
		t.Fatalf("the build's own copy fails: %v", ok.fails)
	}
	prefix := append([]byte(nil), srv...)
	prefix[3] ^= 0x01
	cases := []struct {
		name     string
		app, srv []byte
		want     string
	}{
		{"a changed byte of CipSoft's", app, prefix, "unchanged prefix"},
		{"the item written as an outfit", app, rewrite(srv, n, func(kind, id int, rec []byte) ([]byte, int) {
			if kind == 1 && id == 64999 {
				return rec, 2
			}
			return rec, kind
		}), "the clients' object 64999"},
		{"an extra field in the item", app, rewrite(srv, n, func(kind, id int, rec []byte) ([]byte, int) {
			if kind == 1 && id == 64999 {
				var w pbw
				w.raw(rec)
				w.str(4, "a second name")
				return w.b, kind
			}
			return rec, kind
		}), "other fields than the clients'"},
		{"the item renamed", app, rewrite(srv, n, func(kind, id int, rec []byte) ([]byte, int) {
			if kind == 1 && id == 64999 {
				return bytes.Replace(rec, []byte("s1 test plate"), []byte("s1 test plat3"), 1), kind
			}
			return rec, kind
		}), "outside its flags"},
		{"the item without its slot", app, rewrite(srv, n, func(kind, id int, rec []byte) ([]byte, int) {
			if kind == 1 && id == 64999 {
				return withFlags(rec, withoutFlag(34)), kind
			}
			return rec, kind
		}), "other flags than the clients'"},
		{"the item's light changed", app, rewrite(srv, n, func(kind, id int, rec []byte) ([]byte, int) {
			if kind == 1 && id == 64999 {
				return withFlags(rec, func(fl []field) []byte {
					var w pbw
					for _, y := range fl {
						if y.num == 23 {
							var l pbw
							l.u(1, 1)
							l.u(2, 1)
							w.msg(23, l.b)
							continue
						}
						w.raw(y.raw)
					}
					return w.b
				}), kind
			}
			return rec, kind
		}), "flag 23 differs"},
		{"the clients' appearances as the copy (trade id kept)", app, app, "without its trade id"},
		{"clients' appearances without the trade id to leave out", srv, srv, "no Market trade id in the clients'"},
		{"a copy without the last record (the effect)", app, rewrite(srv, n, func(kind, id int, rec []byte) ([]byte, int) {
			if kind == 3 {
				return nil, kind
			}
			return rec, kind
		}), "every id stays on the server"},
		{"a copy whose effect lost its light", app, rewrite(srv, n, func(kind, id int, rec []byte) ([]byte, int) {
			if kind == 3 {
				return withFlags(rec, withoutFlag(23)), kind
			}
			return rec, kind
		}), "effect 1099 differs"},
	}
	for _, cs := range cases {
		c := &checker{}
		verifyServer(c, cs.app, cs.srv, n, specs, "copy")
		if len(c.fails) == 0 || !strings.Contains(strings.Join(c.fails, "\n"), cs.want) {
			t.Errorf("verifyServer and %s: %v (want %q)", cs.name, c.fails, cs.want)
		}
	}
	// the manifest names no copy though the sources ask for one, names one though no source asks, lists other objects
	// off, or names the right copy under a name that is not its SHA-256
	none := *m
	none.Files.ServerAppearances = ""
	c := &checker{}
	verifyServerCopy(c, &none, app, b, specs, nil)
	if !strings.Contains(strings.Join(c.fails, "\n"), "has no server copy") {
		t.Errorf("a build without the copy the sources ask for: %v", c.fails)
	}
	plain := *m
	plain.ServerMarketOff = nil
	c = &checker{}
	verifyServerCopy(c, &plain, app, b, testSpecs(), srv)
	if len(c.fails) != 1 || !strings.Contains(c.fails[0], "names a server copy") {
		t.Errorf("a build with a copy no source asks for: %v", c.fails)
	}
	list := *m
	list.ServerMarketOff = []string{"object:64998"}
	c = &checker{}
	verifyServerCopy(c, &list, app, b, specs, srv)
	if len(c.fails) != 1 || !strings.Contains(c.fails[0], "keeps Market trading off the server for [object:64998]") {
		t.Errorf("a manifest whose off list is not the sources': %v", c.fails)
	}
	renamed := *m
	renamed.Files.ServerAppearances = "appearances-" + strings.Repeat("0", 64) + ".dat"
	c = &checker{}
	verifyServerCopy(c, &renamed, app, b, specs, srv)
	if len(c.fails) != 1 || !strings.Contains(c.fails[0], "SHA-256") {
		t.Errorf("a copy whose name does not carry its own SHA-256: %v", c.fails)
	}
	// a manifest may name only our own files: the copy's name is read from it (a path out of the folder is refused)
	outside := *m
	outside.Files.ServerAppearances = `..\appearances.dat`
	if checkOurNames(&outside) == nil {
		t.Error("a manifest naming a server copy outside our file names passed")
	}
}

// verify -installed: each server file must hold what the sources give now (the clients' appearances when no source
// keeps a trade id off), and the installed manifest must name the copy and the off list they give
func TestVerifyInstalledServerFiles(t *testing.T) {
	root := makeBase(t)
	s := filepath.Join(t.TempDir(), "appearances.dat")
	dir, _, b := testBuild(t, root, testSpecs())
	if _, err := install(dir, root, []string{s}, testSpecs(), t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	_ = os.WriteFile(s, b.appBytes, 0o644)
	if c := verifyInstalled(root, testSpecs()); len(c.fails) == 0 {
		t.Fatal("verify -installed passed a server file holding CipSoft's appearances, not ours")
	}
	// installed with the copy, then a server file given the clients' appearances and the sources without serverMarket:
	// the file is what the sources give, but the manifest still names the copy (and its off list)
	root2 := makeBase(t)
	s2 := filepath.Join(t.TempDir(), "appearances.dat")
	dir2, res2, _ := testBuild(t, root2, marketOffSpecs())
	if _, err := install(dir2, root2, []string{s2}, marketOffSpecs(), t.TempDir(), true, installOpts{}); err != nil {
		t.Fatal(err)
	}
	if c := verifyInstalled(root2, marketOffSpecs()); len(c.fails) > 0 {
		t.Fatalf("verify -installed after a copy install: %v", c.fails)
	}
	// the installed manifest's off list edited away: only that check fails
	mp := filepath.Join(assetsDir(root2), "lunaris-assets.json")
	raw, _ := os.ReadFile(mp)
	im := &manifest{}
	_ = json.Unmarshal(raw, im)
	im.ServerMarketOff = nil
	mj, _ := json.MarshalIndent(im, "", "  ")
	_ = os.WriteFile(mp, append(mj, '\n'), 0o644)
	c := verifyInstalled(root2, marketOffSpecs())
	if len(c.fails) != 1 || !strings.Contains(c.fails[0], "keeps Market trading off the server for []") {
		t.Fatalf("an installed manifest without its off list: %v", c.fails)
	}
	_ = os.WriteFile(mp, raw, 0o644)
	_ = os.WriteFile(s2, res2.files[res2.man.Files.Appearances], 0o644)
	c = verifyInstalled(root2, testSpecs())
	if len(c.fails) != 2 || !strings.Contains(strings.Join(c.fails, "\n"), "server copy") {
		t.Fatalf("an installed manifest naming a copy the sources no longer give: %v", c.fails)
	}
}
