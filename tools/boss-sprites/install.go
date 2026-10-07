package main

// install: a verified build into a client folder (its assets\ and assets.json) and the server's appearances file(s);
// uninstall: back to CipSoft's files. Reviewed adversarially twice before the first commit (2026-10-07); the rules:
//   - a TEST build never goes anywhere without -allow-test;
//   - one install, uninstall or recover at a time per client (the lock); the build's binary files are verified again
//     against the client's CURRENT base, every frame, record and race against its source;
//   - the catalog and assets.json are composed from the client's current text (another chat's later entries stay), and
//     every file is changed only if it still holds what was read at the start (an edit made meanwhile is never lost);
//   - a server file is written only if it holds CipSoft's base file or our previous build, never inside the client;
//     the manifest names it relative to the client folder and records the client folder's identity, so a COPY of an
//     installed client (a scratch copy, a package) never touches the real server files; it gets the build's server
//     copy when the build has one (server.go: Market trade ids the sources keep off the server, R12), never the client;
//   - every changed file is copied to a new backup folder first, with a journal of the run (journal.go); any failure
//     puts every change back (a file someone changed after our write is reported, never overwritten), and a run cut
//     off by a crash is undone by `boss-sprites recover`;
//   - uninstall checks the server files the same way and puts them back FIRST (a server must never know looks its
//     clients lack), then the catalog, assets.json and the manifest, as one undoable run; then it deletes our files
//     (files it cannot delete are listed in lunaris-orphans.txt);
//   - a held object never goes in (one the build took with -with-held, or one any sources folder holds, the canonical
//     deploy\assets\lunaris whatever -src is), a hold on an installed object is refused, and neither install nor
//     uninstall removes an installed object (an item id: gone from every player who owns one) that -allow-remove does
//     not name (S2's review of the install and its adversarial review, 2026-10-07).

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"time"
)

func copyFile(from, to string) error {
	in, err := os.Open(from)
	if err != nil {
		return err
	}
	defer in.Close()
	if err := os.MkdirAll(filepath.Dir(to), 0o755); err != nil {
		return err
	}
	out, err := os.Create(to)
	if err != nil {
		return err
	}
	if _, err := io.Copy(out, in); err != nil {
		out.Close()
		return err
	}
	return out.Close()
}

// writeAtomic: a temporary file beside the target, then a rename; the temporary file never stays behind
func writeAtomic(path string, data []byte) error {
	tmp := path + ".s1tmp"
	if err := os.WriteFile(tmp, data, 0o644); err != nil {
		_ = os.Remove(tmp)
		return err
	}
	if err := os.Rename(tmp, path); err != nil {
		_ = os.Remove(tmp)
		return err
	}
	return nil
}

func newBackupDir(root, suffix string) (string, error) {
	for i := 0; i < 100; i++ {
		d := filepath.Join(root, time.Now().Format("20060102-150405.000")+suffix)
		if i > 0 {
			d += fmt.Sprintf("-%d", i)
		}
		if _, err := os.Stat(d); os.IsNotExist(err) {
			return d, os.MkdirAll(d, 0o755)
		}
	}
	return "", errors.New("no free backup folder name")
}

// undo: the files a run really changed, with their bytes before and a hash of what it wrote
type undo struct {
	before  map[string][]byte
	existed map[string]bool
	wrote   map[string]string // SHA-256 of what we wrote ("" = we deleted it)
	order   []string
}

func newUndo() *undo {
	return &undo{before: map[string][]byte{}, existed: map[string]bool{}, wrote: map[string]string{}}
}

// keep: the file's bytes before our first change, after checking it still holds what was read at the start
func (u *undo) keep(path string, w want) error {
	cur, err := readOrNil(path)
	if err != nil {
		return err
	}
	if w.check && (w.exists != (cur != nil) || (cur != nil && !bytes.Equal(cur, w.data))) {
		return errors.New("it changed while this run worked (another chat?): not overwritten")
	}
	if _, ok := u.existed[path]; !ok {
		u.before[path], u.existed[path] = cur, cur != nil
	}
	return nil
}

func (u *undo) write(path string, data []byte, w want) error {
	if err := u.keep(path, w); err != nil {
		return err
	}
	if err := writeAtomic(path, data); err != nil {
		return err
	}
	u.order = append(u.order, path)
	u.wrote[path] = sha(data)
	return nil
}

func (u *undo) remove(path string, w want) error {
	if err := u.keep(path, w); err != nil {
		return err
	}
	if err := os.Remove(path); err != nil {
		return err
	}
	u.order = append(u.order, path)
	u.wrote[path] = ""
	return nil
}

// rollback: every changed file back as it was, the last change first; a file that no longer holds what we wrote was
// changed by someone else since: it is reported and left as it is
func (u *undo) rollback() []string {
	var problems []string
	done := map[string]bool{}
	for i := len(u.order) - 1; i >= 0; i-- {
		p := u.order[i]
		if done[p] {
			continue
		}
		done[p] = true
		cur, err := readOrNil(p)
		if err != nil {
			problems = append(problems, fmt.Sprintf("%s: %v", p, err))
			continue
		}
		if shaOrEmpty(cur) != u.wrote[p] {
			problems = append(problems, fmt.Sprintf("%s was changed by someone after our write: left as it is", p))
			continue
		}
		if !u.existed[p] {
			if err = os.Remove(p); os.IsNotExist(err) {
				err = nil
			}
		} else {
			err = writeAtomic(p, u.before[p])
		}
		if err != nil {
			problems = append(problems, fmt.Sprintf("%s: %v", p, err))
		}
	}
	return problems
}

// apply: the changes in order (each only if its file still holds what was read at the start)
func apply(changes []change, log *[]string) (*undo, error) {
	u := newUndo()
	for i, c := range changes {
		var err error
		if c.del {
			err = u.remove(c.path, c.want)
		} else if err = os.MkdirAll(filepath.Dir(c.path), 0o755); err == nil {
			err = u.write(c.path, c.data, c.want)
		}
		if err != nil {
			return u, fmt.Errorf("%s: %w", c.path, err)
		}
		if c.what != "" {
			*log = append(*log, c.what)
		}
		if hookAfterWrite != nil {
			if err := hookAfterWrite(i, c.path); err != nil {
				return u, err
			}
		}
	}
	return u, nil
}

// run: backup and journal, the changes, then the journal committed; any failure puts everything back. errCutOff (the
// tests' crash) returns at once and keeps the lock, as a crash would.
func run(op, root, backupRoot string, changes []change, log *[]string) (string, error) {
	dir, j, err := backupAndJournal(op, root, backupRoot, changes)
	if err != nil {
		return "", err
	}
	if hookBeforeWrites != nil {
		if err := hookBeforeWrites(); err != nil {
			if err == errCutOff {
				return dir, err
			}
			return dir, fmt.Errorf("%v (nothing was changed)", err)
		}
	}
	u, err := apply(changes, log)
	if err == errCutOff {
		return dir, err
	}
	if err != nil {
		problems := u.rollback()
		j.Ended = "failed, put back " + time.Now().Format(time.RFC3339)
		_ = writeJournal(dir, j)
		if len(problems) > 0 {
			return dir, fmt.Errorf("%v; putting the files back also failed for: %s (their copies are in %s)", err, strings.Join(problems, "; "), dir)
		}
		return dir, fmt.Errorf("%v (everything was put back as it was)", err)
	}
	j.Committed, j.Ended = true, "done "+time.Now().Format(time.RFC3339)
	if err := writeJournal(dir, j); err != nil {
		*log = append(*log, "WARNING: the journal could not be marked done: "+err.Error())
	}
	return dir, nil
}

func readBuild(buildDir string) (*manifest, map[string][]byte, error) {
	mraw, err := os.ReadFile(filepath.Join(buildDir, "lunaris-assets.json"))
	if err != nil {
		return nil, nil, err
	}
	m := &manifest{}
	if err := json.Unmarshal(mraw, m); err != nil {
		return nil, nil, err
	}
	if err := checkOurNames(m); err != nil {
		return nil, nil, err
	}
	data := map[string][]byte{}
	for _, n := range append([]string{m.Files.Appearances, m.Files.Staticdata}, m.Files.Sheets...) {
		if n == m.Base.Staticdata {
			continue
		}
		d, err := os.ReadFile(filepath.Join(buildDir, n))
		if err != nil {
			return nil, nil, err
		}
		data[n] = d
	}
	return m, data, nil
}

// a server file our install recorded, as found now
type serverFile struct {
	path    string
	created bool
	gone    bool // its folder no longer exists
}

// serverFiles: the manifest's server files, if the manifest is this client folder's own; foreign: it was written for
// another folder (this one is a copy, or was moved to another drive), whose server files are not ours to touch
func serverFiles(m *manifest, root string) ([]serverFile, bool, error) {
	if m == nil || len(m.Servers) == 0 {
		return nil, false, nil
	}
	id, err := fileID(root)
	if err != nil {
		return nil, false, err
	}
	if m.Root != id {
		return nil, true, nil
	}
	rr := realPath(root)
	var out []serverFile
	for _, s := range m.Servers {
		p := filepath.Join(rr, s.Path)
		if _, err := os.Stat(filepath.Dir(p)); os.IsNotExist(err) {
			out = append(out, serverFile{path: p, created: s.Created, gone: true})
			continue
		}
		d, err := fileID(filepath.Dir(p))
		if err != nil || d != s.Dir {
			return nil, false, fmt.Errorf("the server file %s is not in the folder our install wrote (moved?): put it right by hand", p)
		}
		out = append(out, serverFile{path: p, created: s.Created})
	}
	return out, false, nil
}

// installOpts (S2's review of the install, 2026-10-07): holdRoots are the sources folders whose holds this install must
// respect (the -src it was given; the canonical folder is read always), allowRemove the installed objects it may
// remove ("kind:id", "race:id"; M2)
type installOpts struct {
	holdRoots   []string
	allowRemove map[string]bool
	// the objects whose Market trading this install may turn back on in the server's copy (server.go, R12)
	allowServerMarket map[string]bool
}

// canonicalSources: our objects' sources in the repository (the default -src), found from where the tool itself lies
// (tools\boss-sprites\boss-sprites.exe under the repository root), whatever the working folder is. Install reads its
// holds whatever -src was given: a copy of the sources without a hold must not let a held object in (the install's
// review M1; its second review N1: a path relative to the working folder found nothing from tools\boss-sprites). ""
// when not found: allHolds then refuses (the tests set it in TestMain)
var canonicalSources = func() string {
	exe, err := os.Executable()
	if err != nil {
		return ""
	}
	return canonicalFrom(filepath.Dir(exe))
}()

// canonicalFrom: the first deploy\assets\lunaris going up from dir, "" when there is none
func canonicalFrom(dir string) string {
	for d := dir; ; {
		c := filepath.Join(d, "deploy", "assets", "lunaris")
		if fi, err := os.Stat(c); err == nil && fi.IsDir() {
			return c
		}
		p := filepath.Dir(d)
		if p == d {
			return ""
		}
		d = p
	}
}

// allHolds: the holds of the canonical sources and of the given folders, kind:id to reason
func allHolds(roots []string) (map[string]string, error) {
	if canonicalSources == "" {
		return nil, errors.New("the repository's deploy\\assets\\lunaris was not found above this tool, so its holds cannot be checked: run the boss-sprites.exe built in tools\\boss-sprites")
	}
	out := map[string]string{}
	for _, r := range append([]string{canonicalSources}, roots...) {
		h, err := readHolds(r)
		if err != nil {
			return nil, err
		}
		for k, v := range h {
			out[k] = v
		}
	}
	return out, nil
}

// heldButInstalled: installed objects whose source is held now (the review's H2): the next build without them drops
// them, and an item gone from the server is gone from every player who owns one
func heldButInstalled(prev *manifest, holds map[string]string) []string {
	if prev == nil {
		return nil
	}
	var out []string
	for _, o := range prev.Objects {
		if r, ok := holds[fmt.Sprintf("%s:%d", o.Kind, o.ID)]; ok {
			out = append(out, fmt.Sprintf("%s:%d (held: %s)", o.Kind, o.ID, r))
		}
	}
	sort.Strings(out)
	return out
}

// checkAllowRemove: every -allow-remove entry must name something this run removes, so a mistyped id never passes for
// an acknowledgement. "all" is for uninstall only (allowAll), which removes everything by definition; an install names
// each object (the second review, N2: an "all" that removed nothing passed, and a script passing it every time turned
// the guard off for good)
func checkAllowRemove(allow map[string]bool, removes []string, allowAll bool) error {
	if allow["all"] && (!allowAll || len(removes) == 0) {
		return errors.New("-allow-remove all is for uninstall only: an install names each object it removes (its refusal lists them)")
	}
	gone := map[string]bool{}
	for _, k := range removes {
		gone[k] = true
	}
	var unused []string
	for k := range allow {
		if k != "all" && !gone[k] {
			unused = append(unused, k)
		}
	}
	if len(unused) > 0 {
		sort.Strings(unused)
		return fmt.Errorf("-allow-remove names %s, which this run does not remove", strings.Join(unused, ", "))
	}
	return nil
}

// droppedObjects: what the installed manifest lists and the new build's does not, as "kind:id" (a race as "race:id")
func droppedObjects(prev, next *manifest) []string {
	keys := func(o manifestObject) []string {
		k := []string{fmt.Sprintf("%s:%d", o.Kind, o.ID)}
		if o.Race != 0 {
			k = append(k, fmt.Sprintf("race:%d", o.Race))
		}
		return k
	}
	has := map[string]bool{}
	for _, o := range next.Objects {
		for _, k := range keys(o) {
			has[k] = true
		}
	}
	var out []string
	for _, o := range prev.Objects {
		for _, k := range keys(o) {
			if !has[k] {
				out = append(out, k)
			}
		}
	}
	sort.Strings(out)
	return out
}

func install(buildDir, root string, servers []string, specs []*objectSpec, backupRoot string, allowTest bool, opt installOpts) (log []string, err error) {
	m, data, err := readBuild(buildDir)
	if err != nil {
		return nil, err
	}
	if m.Test && !allowTest {
		return nil, errors.New("this is a TEST build (the throwaway objects): it never goes into a client or a server without -allow-test")
	}
	// M1: a held object never goes in: the ones this build took (`build -with-held`, for review pictures), and any
	// object a sources folder holds now, the canonical one whatever -src is
	holds, err := allHolds(opt.holdRoots)
	if err != nil {
		return nil, err
	}
	if len(m.HeldObjects) > 0 {
		return nil, fmt.Errorf("this is a review build: it took held sources with -with-held (%s), and a held object never goes in. Build again without -with-held; once the owner approves one, take the hold off in its object.json, then build and install", strings.Join(m.HeldObjects, ", "))
	}
	var heldIn []string
	for _, o := range m.Objects {
		if r, ok := holds[fmt.Sprintf("%s:%d", o.Kind, o.ID)]; ok {
			heldIn = append(heldIn, fmt.Sprintf("%s:%d (held: %s)", o.Kind, o.ID, r))
		}
	}
	if len(heldIn) > 0 {
		return nil, fmt.Errorf("this build carries objects that are on hold in the sources (%s): %s. It was made from a copy without the hold: build from %s (the default -src), which leaves them out", canonicalSources, strings.Join(heldIn, ", "), canonicalSources)
	}
	unlock, err := lockClient(root, "install")
	if err != nil {
		return nil, err
	}
	defer func() {
		if err != errCutOff {
			unlock()
		}
	}()
	b, err := resolveBase(root)
	if err != nil {
		return nil, err
	}
	if m.Base.Appearances != b.appName || m.Base.Staticdata != b.sdName {
		return nil, fmt.Errorf("the build's base (%s, %s) is not this client's (%s, %s): build again", m.Base.Appearances, m.Base.Staticdata, b.appName, b.sdName)
	}
	// M2: an object installed now and missing from this build would leave the client and the server. An item id gone
	// from the server is gone from every player who owns one (Canary skips an unknown item when it loads a player, and
	// the next save keeps it so); a build from a subset of the sources used to do that without a word.
	if bad := heldButInstalled(b.prev, holds); len(bad) > 0 {
		return nil, fmt.Errorf("installed objects are on hold in the sources: %s. A held object leaves the next build, so this install would remove it, and an item gone from the server is gone from every player who owns one: take the hold off and keep the installed frames as its source; stage new art in deploy\\assets\\drafts until the owner approves it", strings.Join(bad, ", "))
	}
	var dropped []string
	if b.prev != nil {
		dropped = droppedObjects(b.prev, m)
	}
	if err := checkAllowRemove(opt.allowRemove, dropped, false); err != nil {
		return nil, err
	}
	var refused []string
	for _, k := range dropped {
		if opt.allowRemove[k] {
			log = append(log, "-allow-remove: "+k+" goes")
		} else {
			refused = append(refused, k)
		}
	}
	if len(refused) > 0 {
		return nil, fmt.Errorf("this build lacks what is installed now: %s. Build from every installed source (the default -src), or, if the owner decided they go, name them with -allow-remove (an item removed is gone from every player who owns one)", strings.Join(refused, ", "))
	}
	c := &checker{}
	verifyBinary(c, m, data, b, specs)
	// the server's copy (server.go, R12): the clients' appearances, or the build's own copy for the server
	ourServer := data[m.Files.Appearances]
	srvCopy, err := readServerCopy(buildDir, m)
	if err != nil {
		return nil, err
	}
	verifyServerCopy(c, m, ourServer, b, specs, srvCopy)
	if srvCopy != nil {
		ourServer = srvCopy
	}
	if len(c.fails) > 0 {
		return nil, fmt.Errorf("the build does not verify against this client and its sources (%d problems, first: %s): build again", len(c.fails), c.fails[0])
	}
	// R12 (server.go): Market trading the installed copy keeps off the server comes back on only when named
	on := marketTurnedOn(b.prev, ourServer)
	if err := checkAllowServerMarket(opt.allowServerMarket, on); err != nil {
		return nil, err
	}
	for _, k := range on {
		log = append(log, "-allow-server-market: "+k+" can be traded on the server's Market again")
	}
	catalog, assets, roles, err := composeTexts(b, m, data)
	if err != nil {
		return nil, err
	}
	assetsSha := ""
	if assets != "" {
		assetsSha = sha([]byte(assets)) + "\n"
	}
	verifyTexts(c, catalog, assets, assetsSha, m, b, data)
	if len(c.fails) > 0 {
		return nil, fmt.Errorf("the composed catalog or assets.json does not verify (%s)", c.fails[0])
	}
	ad := assetsDir(root)
	ourApp := data[m.Files.Appearances]

	// the server files: where they really are, each once, never inside the client
	var prevApp []byte
	prevCreated := map[string]bool{}
	var prevServers []serverFile
	if b.prev != nil {
		prevApp, _ = os.ReadFile(filepath.Join(ad, b.prev.Files.Appearances))
		var foreign bool
		if prevServers, foreign, err = serverFiles(b.prev, root); err != nil {
			return nil, err
		}
		if foreign {
			log = append(log, "the manifest here was written for another client folder (this one is a copy?): its server files are that client's and stay as they are")
		}
		for _, ps := range prevServers {
			prevCreated[pathKey(ps.path)] = ps.created
		}
	}
	type srvPlan struct {
		path    string
		cur     []byte
		created bool
	}
	var plan []srvPlan
	seen := map[string]bool{}
	for _, s := range servers {
		p := realPath(s)
		if seen[strings.ToLower(p)] {
			continue
		}
		seen[strings.ToLower(p)] = true
		if within(filepath.Dir(p), root) {
			return nil, fmt.Errorf("-server %s is inside the client folder: a server's appearances file lives in the server's data\\items", s)
		}
		cur, err := readOrNil(p)
		if err != nil {
			return nil, err
		}
		switch {
		case cur == nil:
			plan = append(plan, srvPlan{p, nil, true})
		case bytes.Equal(cur, b.appBytes):
			plan = append(plan, srvPlan{p, cur, false})
		case heldByInstall(cur, b.prev, prevApp) || bytes.Equal(cur, ourApp) || bytes.Equal(cur, ourServer):
			// ours already (what our previous install wrote, or this build's): what our first install recorded about the
			// file still holds (a file it created goes again)
			plan = append(plan, srvPlan{p, cur, prevCreated[strings.ToLower(p)]})
		default:
			return nil, fmt.Errorf("%s holds neither CipSoft's base appearances (%s) nor our previous build: refusing to overwrite it", s, b.appName)
		}
	}
	for _, ps := range prevServers {
		if !ps.gone && !seen[pathKey(ps.path)] {
			return nil, fmt.Errorf("our previous install wrote %s: name it again with -server (all server files move together)", ps.path)
		}
	}

	// the installed manifest: the build's, with this client's assets.json roles, its identity and the server files
	inst := *m
	inst.Base.AssetsRoles = nil
	if len(roles) > 0 {
		inst.Base.AssetsRoles = roles
	}
	if inst.Root, err = fileID(root); err != nil {
		return nil, err
	}
	inst.Servers = nil
	rr := realPath(root)
	for _, sp := range plan {
		rel, err := filepath.Rel(rr, sp.path)
		if err != nil {
			return nil, fmt.Errorf("-server %s: %v (it must be on the client's drive)", sp.path, err)
		}
		if err := os.MkdirAll(filepath.Dir(sp.path), 0o755); err != nil {
			return nil, err
		}
		dirID, err := fileID(filepath.Dir(sp.path))
		if err != nil {
			return nil, err
		}
		inst.Servers = append(inst.Servers, serverRecord{Path: rel, Dir: dirID, Created: sp.created})
	}
	mj, err := json.MarshalIndent(inst, "", "  ")
	if err != nil {
		return nil, err
	}

	// the changes, in order: our new files, the catalog and assets.json, the server files, the manifest last
	var changes []change
	names := make([]string, 0, len(data))
	for n := range data {
		names = append(names, n)
	}
	sort.Strings(names)
	for _, n := range names {
		target := filepath.Join(ad, n)
		cur, err := readOrNil(target)
		if err != nil {
			return nil, err
		}
		if cur != nil {
			if !bytes.Equal(cur, data[n]) {
				return nil, fmt.Errorf("%s exists with other bytes than its name says (damaged?): move it away", target)
			}
			continue // hash names: already there
		}
		changes = append(changes, change{path: target, data: data[n], want: wantMissing, what: "added " + n})
	}
	changes = append(changes, change{path: filepath.Join(ad, "catalog-content.json"), data: []byte(catalog), want: wantFile(b.catalogRaw), what: "written catalog-content.json"})
	if assets != "" {
		changes = append(changes,
			change{path: filepath.Join(root, "assets.json"), data: []byte(assets), want: wantFile(b.assetsRaw), what: "written assets.json"},
			change{path: filepath.Join(root, "assets.json.sha256"), data: []byte(assetsSha), want: wantFile(b.assetsShaRaw), what: "written assets.json.sha256"})
	}
	for _, sp := range plan {
		if bytes.Equal(sp.cur, ourServer) {
			continue
		}
		what := "server file " + sp.path + " = ours"
		if m.Files.ServerAppearances != "" {
			what = "server file " + sp.path + " = the server's copy " + m.Files.ServerAppearances
		}
		changes = append(changes, change{path: sp.path, data: ourServer, want: wantFile(sp.cur), what: what})
	}
	changes = append(changes, change{path: filepath.Join(ad, "lunaris-assets.json"), data: append(mj, '\n'), want: wantFile(b.manifestRaw), what: "written lunaris-assets.json"})

	if _, err := run("install", root, backupRoot, changes, &log); err != nil {
		return log, err
	}
	// the previous install's files this one no longer uses (ours only; a file that cannot go is listed)
	if p := b.prev; p != nil {
		keep := map[string]bool{b.appName: true, b.sdName: true}
		for n := range data {
			keep[n] = true
		}
		var orphans []string
		for _, n := range append([]string{p.Files.Appearances, p.Files.Staticdata}, p.Files.Sheets...) {
			if keep[n] {
				continue
			}
			keep[n] = true
			if err := os.Remove(filepath.Join(ad, n)); err == nil {
				log = append(log, "removed our old "+n)
			} else if !os.IsNotExist(err) {
				orphans = append(orphans, n)
			}
		}
		if err := noteOrphans(ad, orphans); err != nil {
			log = append(log, "WARNING: "+err.Error())
		}
	}
	return log, nil
}

// noteOrphans: our old files that could not be deleted (held open by a client?) go into lunaris-orphans.txt, so
// nothing unreferenced ships unnoticed; delete them by hand once no client runs
func noteOrphans(ad string, orphans []string) error {
	p := filepath.Join(ad, "lunaris-orphans.txt")
	if len(orphans) == 0 {
		return nil
	}
	old, _ := os.ReadFile(p)
	text := string(old) + strings.Join(orphans, "\n") + "\n"
	if err := os.WriteFile(p, []byte(text), 0o644); err != nil {
		return err
	}
	return fmt.Errorf("%d of our old files could not be deleted (a client running?): listed in %s", len(orphans), p)
}

// slicesContains: whether s holds v
func slicesContains(s []string, v string) bool {
	for _, x := range s {
		if x == v {
			return true
		}
	}
	return false
}

// uninstall removes every installed object from the client and its server files; allowRemove must name each one
// (kind:id and race:id) or be "all" (the install's review, C1: uninstall, then a smaller build, used to drop item ids
// without a word, and an item gone from the server is gone from every player who owns one)
func uninstall(root string, backupRoot string, allowRemove map[string]bool) (log []string, err error) {
	unlock, err := lockClient(root, "uninstall")
	if err != nil {
		return nil, err
	}
	defer func() {
		if err != errCutOff {
			unlock()
		}
	}()
	b, err := resolveBase(root)
	if err != nil {
		return nil, err
	}
	p := b.prev
	if p == nil {
		return nil, errors.New("nothing to undo: no lunaris-assets.json in this client")
	}
	ad := assetsDir(root)
	srv, foreign, err := serverFiles(p, root)
	if err != nil {
		return nil, err
	}
	removes := droppedObjects(p, &manifest{})
	if err := checkAllowRemove(allowRemove, removes, true); err != nil {
		return nil, err
	}
	var unnamed []string
	for _, k := range removes {
		if !allowRemove[k] && !allowRemove["all"] {
			unnamed = append(unnamed, k)
		}
	}
	if len(unnamed) > 0 {
		where := "this client and its server files. An item gone from the server is gone from every player who owns one"
		if foreign {
			where = "this client copy (its manifest is another client folder's, so no server file is touched)"
		}
		return nil, fmt.Errorf("uninstall removes every installed object from %s: %s. Name them with -allow-remove, or -allow-remove all, once the owner decided they go", where, strings.Join(unnamed, ", "))
	}
	if foreign {
		log = append(log, "the manifest was written for another client folder (this one is a copy?): its server files are that client's and stay as they are")
	}
	// 1. the server files first: each must hold our appearances or CipSoft's (anything else is someone's newer file)
	ours, _ := os.ReadFile(filepath.Join(ad, p.Files.Appearances))
	var changes []change
	for _, s := range srv {
		if s.gone {
			log = append(log, "server file "+s.path+": its folder is gone, left as it is")
			continue
		}
		cur, err := readOrNil(s.path)
		if err != nil {
			return nil, fmt.Errorf("%s: %v (nothing was changed)", s.path, err)
		}
		switch {
		case cur == nil:
			log = append(log, "server file "+s.path+" is gone: left as it is")
		case !heldByInstall(cur, p, ours) && !bytes.Equal(cur, b.appBytes):
			return nil, fmt.Errorf("%s holds neither our appearances nor CipSoft's (someone changed it since our install): nothing was changed; put it right by hand first", s.path)
		case s.created:
			changes = append(changes, change{path: s.path, del: true, want: wantFile(cur), what: "server file " + s.path + " removed (it did not exist before our install)"})
		case !bytes.Equal(cur, b.appBytes):
			changes = append(changes, change{path: s.path, data: b.appBytes, want: wantFile(cur), what: "server file " + s.path + " = CipSoft's " + b.appName})
		}
	}
	// 2. the client: its text files back and the manifest out
	changes = append(changes, change{path: filepath.Join(ad, "catalog-content.json"), data: []byte(b.catalogText), want: wantFile(b.catalogRaw), what: "catalog-content.json: CipSoft's names back, our sheets gone"})
	if b.assetsText != "" {
		changes = append(changes,
			change{path: filepath.Join(root, "assets.json"), data: []byte(b.assetsText), want: wantFile(b.assetsRaw), what: "assets.json: CipSoft's entries back in place"},
			change{path: filepath.Join(root, "assets.json.sha256"), data: []byte(sha([]byte(b.assetsText)) + "\n"), want: wantFile(b.assetsShaRaw)})
	}
	changes = append(changes, change{path: filepath.Join(ad, "lunaris-assets.json"), del: true, want: wantFile(b.manifestRaw), what: "manifest removed"})

	if _, err := run("uninstall", root, backupRoot, changes, &log); err != nil {
		return log, err
	}
	// 3. our files (never CipSoft's); one that cannot be deleted is listed in lunaris-orphans.txt
	var orphans []string
	done := map[string]bool{}
	for _, n := range append([]string{p.Files.Appearances, p.Files.Staticdata}, p.Files.Sheets...) {
		if n == b.appName || n == b.sdName || done[n] {
			continue
		}
		done[n] = true
		if err := os.Remove(filepath.Join(ad, n)); err == nil {
			log = append(log, "removed "+n)
		} else if !os.IsNotExist(err) {
			orphans = append(orphans, n)
		}
	}
	if err := noteOrphans(ad, orphans); err != nil {
		return log, err
	}
	return log, nil
}
