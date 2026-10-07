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
//     installed client (a scratch copy, a package) never touches the real server files;
//   - every changed file is copied to a new backup folder first, with a journal of the run (journal.go); any failure
//     puts every change back (a file someone changed after our write is reported, never overwritten), and a run cut
//     off by a crash is undone by `boss-sprites recover`;
//   - uninstall checks the server files the same way and puts them back FIRST (a server must never know looks its
//     clients lack), then the catalog, assets.json and the manifest, as one undoable run; then it deletes our files
//     (files it cannot delete are listed in lunaris-orphans.txt).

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

func install(buildDir, root string, servers []string, specs []*objectSpec, backupRoot string, allowTest bool) (log []string, err error) {
	m, data, err := readBuild(buildDir)
	if err != nil {
		return nil, err
	}
	if m.Test && !allowTest {
		return nil, errors.New("this is a TEST build (the throwaway objects): it never goes into a client or a server without -allow-test")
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
	c := &checker{}
	verifyBinary(c, m, data, b, specs)
	if len(c.fails) > 0 {
		return nil, fmt.Errorf("the build does not verify against this client and its sources (%d problems, first: %s): build again", len(c.fails), c.fails[0])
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
		case (prevApp != nil && bytes.Equal(cur, prevApp)) || bytes.Equal(cur, ourApp):
			// ours already: what our first install recorded about the file still holds (a file it created goes again)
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
		if bytes.Equal(sp.cur, ourApp) {
			continue
		}
		changes = append(changes, change{path: sp.path, data: ourApp, want: wantFile(sp.cur), what: "server file " + sp.path + " = ours"})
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

func uninstall(root string, backupRoot string) (log []string, err error) {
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
		case !(ours != nil && bytes.Equal(cur, ours)) && !bytes.Equal(cur, b.appBytes):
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
