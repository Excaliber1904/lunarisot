package main

// The journal and recover (review 2, 2026-10-07): before its first write, an install or uninstall writes into its
// backup folder what it is about to change (every file, its bytes' SHA-256 before and after, its copy in the backup
// folder) and points its lock at it. A run cut off by a crash or a power cut leaves the lock; every command then
// refuses to start, and `boss-sprites recover` puts each file back as it was before the run: only files that hold
// what the run wrote, or still what was there before; anything else (another chat's later change) is reported and
// left alone.

import (
	"bufio"
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"time"
)

type journalStep struct {
	Path    string `json:"path"`             // absolute (the journal stays in the backup folder, outside the client)
	Existed bool   `json:"existed"`          // the file existed before the run
	Backup  string `json:"backup,omitempty"` // its copy in the backup folder
	Before  string `json:"before,omitempty"` // SHA-256 before ("" = it did not exist)
	After   string `json:"after,omitempty"`  // SHA-256 after ("" = the run deletes it)
}

type journal struct {
	Op        string        `json:"op"`
	Started   string        `json:"started"`
	Client    string        `json:"client"`
	Steps     []journalStep `json:"steps"`
	Committed bool          `json:"committed"`
	Ended     string        `json:"ended,omitempty"`
}

// a planned change: path gets data (del: is deleted), if it still holds what was read at the start (want)
type change struct {
	path string
	data []byte
	del  bool
	want want
	what string // for the log
}

// want: what a file must hold right before it is changed (check false: no expectation)
type want struct {
	check  bool
	exists bool
	data   []byte
}

func wantFile(data []byte) want { return want{check: true, exists: data != nil, data: data} }

var wantMissing = want{check: true}

// readOrNil: a file's bytes, nil if it does not exist
func readOrNil(path string) ([]byte, error) {
	d, err := os.ReadFile(path)
	if os.IsNotExist(err) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	if d == nil {
		d = []byte{}
	}
	return d, nil
}

func shaOrEmpty(d []byte) string {
	if d == nil {
		return ""
	}
	return sha(d)
}

// the test hooks (nil outside the tests): before the first write, and after each one. errCutOff stops the run at once,
// as a crash would: no rollback, the lock left behind.
var (
	hookBeforeWrites func() error
	hookAfterWrite   func(step int, path string) error
	errCutOff        = errors.New("cut off (test)")
)

// progress: lines shown at once (main prints them; the tests stay quiet)
var progress = func(string) {}

// backupAndJournal: copies every file the changes replace or delete into a new backup folder, writes the journal there
// and points the client's lock at it
func backupAndJournal(op, root, backupRoot string, changes []change) (string, *journal, error) {
	dir, err := newBackupDir(backupRoot, map[string]string{"install": "", "uninstall": "-uninstall"}[op])
	if err != nil {
		return "", nil, err
	}
	j := &journal{Op: op, Started: time.Now().Format(time.RFC3339), Client: realPath(root)}
	for i, c := range changes {
		cur, err := readOrNil(c.path)
		if err != nil {
			return "", nil, err
		}
		st := journalStep{Path: realPath(c.path), Existed: cur != nil, Before: shaOrEmpty(cur)}
		if !c.del {
			st.After = sha(c.data)
		}
		if cur != nil {
			st.Backup = fmt.Sprintf("%02d-%s", i+1, filepath.Base(c.path))
			if err := os.WriteFile(filepath.Join(dir, st.Backup), cur, 0o644); err != nil {
				return "", nil, fmt.Errorf("backup of %s: %w", c.path, err)
			}
		}
		j.Steps = append(j.Steps, st)
	}
	if err := writeJournal(dir, j); err != nil {
		return "", nil, err
	}
	if err := pointLock(root, op, dir); err != nil {
		return "", nil, err
	}
	progress(fmt.Sprintf("backup and journal: %s", dir))
	return dir, j, nil
}

func writeJournal(dir string, j *journal) error {
	raw, err := json.MarshalIndent(j, "", "  ")
	if err != nil {
		return err
	}
	return writeAtomic(filepath.Join(dir, "journal.json"), append(raw, '\n'))
}

// the lock: one install, uninstall or recover at a time per client (several chats share client\). Its text names the
// journal by a path relative to the client folder (a lock left by a crash must not carry this PC's user name).
const lockName = "lunaris-install.lock"

func lockPath(root string) string { return filepath.Join(assetsDir(root), lockName) }

func lockClient(root, op string) (func(), error) {
	p := lockPath(root)
	f, err := os.OpenFile(p, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0o644)
	if err != nil {
		if os.IsExist(err) {
			return nil, lockedError(root)
		}
		return nil, err
	}
	_, werr := fmt.Fprintf(f, "boss-sprites %s since %s, pid %d\n", op, time.Now().Format(time.RFC3339), os.Getpid())
	cerr := f.Close()
	if werr != nil || cerr != nil {
		_ = os.Remove(p)
		return nil, fmt.Errorf("the lock %s could not be written", p)
	}
	return func() { _ = os.Remove(p) }, nil
}

func pointLock(root, op, dir string) error {
	ref := dir
	if rel, err := filepath.Rel(realPath(root), realPath(dir)); err == nil {
		ref = rel
	}
	text := fmt.Sprintf("boss-sprites %s since %s, pid %d\njournal: %s\n", op, time.Now().Format(time.RFC3339), os.Getpid(),
		filepath.Join(ref, "journal.json"))
	return writeAtomic(lockPath(root), []byte(text))
}

func lockedError(root string) error {
	return fmt.Errorf("%s exists: an install or uninstall is running on this client, or one was cut off. If none runs: "+
		"boss-sprites recover -client %s", lockPath(root), root)
}

func checkUnlocked(root string) error {
	if _, err := os.Stat(lockPath(root)); err == nil {
		return lockedError(root)
	}
	return nil
}

// recoverClient: after a run cut off part-way, every file back as it was before that run
func recoverClient(root string) ([]string, error) {
	var log []string
	p := lockPath(root)
	raw, err := os.ReadFile(p)
	if os.IsNotExist(err) {
		return nil, errors.New("nothing to recover: this client has no lock")
	}
	if err != nil {
		return nil, err
	}
	ref := ""
	sc := bufio.NewScanner(bytes.NewReader(raw))
	for sc.Scan() {
		if s, ok := strings.CutPrefix(sc.Text(), "journal: "); ok {
			ref = s
		}
	}
	if ref == "" {
		// cut off before its journal: nothing had been written yet
		if err := os.Remove(p); err != nil {
			return nil, err
		}
		return []string{"the run was cut off before its first change: nothing to put back; lock removed"}, nil
	}
	jp := ref
	if !filepath.IsAbs(jp) {
		jp = filepath.Join(realPath(root), ref)
	}
	jraw, err := os.ReadFile(jp)
	if err != nil {
		return nil, fmt.Errorf("the lock names the journal %s: %v (put the files back by hand from that backup folder)", jp, err)
	}
	j := &journal{}
	if err := json.Unmarshal(jraw, j); err != nil {
		return nil, fmt.Errorf("%s: %w", jp, err)
	}
	if j.Committed {
		if err := os.Remove(p); err != nil {
			return nil, err
		}
		return []string{fmt.Sprintf("the %s of %s had finished; only its lock was left, now removed", j.Op, j.Started)}, nil
	}
	dir := filepath.Dir(jp)
	var conflicts []string
	for i := len(j.Steps) - 1; i >= 0; i-- {
		st := j.Steps[i]
		cur, err := readOrNil(st.Path)
		if err != nil {
			conflicts = append(conflicts, fmt.Sprintf("%s: %v", st.Path, err))
			continue
		}
		now := shaOrEmpty(cur)
		switch {
		case now == st.Before:
			continue // still as before the run
		case now != st.After:
			conflicts = append(conflicts, fmt.Sprintf("%s holds neither what was there before the run nor what it wrote (changed since?): left as it is", st.Path))
			continue
		}
		if !st.Existed {
			if err := os.Remove(st.Path); err != nil {
				conflicts = append(conflicts, fmt.Sprintf("%s: %v", st.Path, err))
				continue
			}
			log = append(log, "removed "+st.Path+" (the run had made it)")
			continue
		}
		old, err := os.ReadFile(filepath.Join(dir, st.Backup))
		if err != nil || sha(old) != st.Before {
			conflicts = append(conflicts, fmt.Sprintf("%s: its copy %s in %s is missing or changed", st.Path, st.Backup, dir))
			continue
		}
		if err := writeAtomic(st.Path, old); err != nil {
			conflicts = append(conflicts, fmt.Sprintf("%s: %v", st.Path, err))
			continue
		}
		log = append(log, "put back "+st.Path)
	}
	if len(conflicts) > 0 {
		return log, fmt.Errorf("recover could not put everything back (the lock stays): %s", strings.Join(conflicts, "; "))
	}
	j.Ended = "recovered " + time.Now().Format(time.RFC3339)
	_ = writeJournal(dir, j)
	if err := os.Remove(p); err != nil {
		return log, err
	}
	log = append(log, fmt.Sprintf("the %s of %s is undone: every file as before it; lock removed", j.Op, j.Started))
	return log, nil
}
