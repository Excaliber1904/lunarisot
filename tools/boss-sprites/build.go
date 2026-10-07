package main

import (
	"bytes"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

func sha(b []byte) string { s := sha256.Sum256(b); return hex.EncodeToString(s[:]) }

// base: CipSoft's files under a client folder as they are now, without what our last install added (the manifest says
// what that was): every other chat's catalog and assets.json entries stay as they are
type base struct {
	root        string // the client folder: assets\ and assets.json inside
	catalogText string // catalog-content.json without our entries, its two data files named as CipSoft's
	appName     string
	sdName      string
	appBytes    []byte
	sdBytes     []byte
	assetsText  string // assets.json as CipSoft's (our entries out, CipSoft's back in place), "" if none
	prev        *manifest
	// the client's text files exactly as read (nil: missing): a run changes a file only if it still holds these
	catalogRaw, assetsRaw, assetsShaRaw, manifestRaw []byte
}

func assetsDir(root string) string { return filepath.Join(root, "assets") }

func readManifest(root string) (*manifest, error) {
	raw, err := os.ReadFile(filepath.Join(assetsDir(root), "lunaris-assets.json"))
	if os.IsNotExist(err) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	m := &manifest{}
	if err := json.Unmarshal(raw, m); err != nil {
		return nil, fmt.Errorf("lunaris-assets.json: %w", err)
	}
	if err := checkOurNames(m); err != nil {
		return nil, fmt.Errorf("lunaris-assets.json: %w", err)
	}
	return m, nil
}

func resolveBase(root string) (*base, error) {
	b := &base{root: root}
	raw, err := os.ReadFile(filepath.Join(assetsDir(root), "catalog-content.json"))
	if err != nil {
		return nil, err
	}
	b.catalogRaw = raw
	text := string(raw)
	if b.manifestRaw, err = readOrNil(filepath.Join(assetsDir(root), "lunaris-assets.json")); err != nil {
		return nil, err
	}
	if b.assetsRaw, err = readOrNil(filepath.Join(root, "assets.json")); err != nil {
		return nil, err
	}
	if b.assetsShaRaw, err = readOrNil(filepath.Join(root, "assets.json.sha256")); err != nil {
		return nil, err
	}
	if b.prev, err = readManifest(root); err != nil {
		return nil, err
	}
	stale := "the client's catalog no longer matches " + filepath.Join(assetsDir(root), "lunaris-assets.json") + ". If the " +
		"client was updated or its catalog replaced since our install, that manifest is stale: move it away and build again"
	if p := b.prev; p != nil {
		names := map[string]bool{}
		for _, s := range p.Files.Sheets {
			names[s] = true
		}
		var n int
		if text, n, err = removeEntries(text, 0, catalogFile(names)); err != nil {
			return nil, err
		}
		if n != len(p.Files.Sheets) {
			return nil, fmt.Errorf("%s (%d of our %d sheet entries found)", stale, n, len(p.Files.Sheets))
		}
		if text, err = replaceOnce(text, p.Files.Appearances, p.Base.Appearances); err != nil {
			return nil, fmt.Errorf("%s (%v)", stale, err)
		}
		if p.Files.Staticdata != p.Base.Staticdata {
			if text, err = replaceOnce(text, p.Files.Staticdata, p.Base.Staticdata); err != nil {
				return nil, fmt.Errorf("%s (%v)", stale, err)
			}
		}
	}
	cat, err := parseCatalog(text)
	if err != nil {
		return nil, err
	}
	for _, e := range cat {
		switch e.Type {
		case "appearances":
			b.appName = e.File
		case "staticdata":
			b.sdName = e.File
		case "sprite":
			if e.Last >= spriteStart && b.prev == nil {
				return nil, fmt.Errorf("the catalog lists sprite id %d (ours start at %d) but no lunaris-assets.json says what was "+
					"installed (deleted by hand? an older backup put back?): put the client's catalog-content.json, assets.json "+
					"and assets.json.sha256 back from the newest backup folder under backups\\client-assets (its journal.json "+
					"lists every file), then check it with verify -installed", e.Last, spriteStart)
			}
			if e.Last >= spriteStart {
				return nil, fmt.Errorf("the base catalog uses sprite id %d (ours start at %d): %s", e.Last, spriteStart, stale)
			}
		}
	}
	if b.appName == "" || b.sdName == "" {
		return nil, errors.New("the catalog names no appearances or staticdata file")
	}
	b.catalogText = text
	if b.appBytes, err = os.ReadFile(filepath.Join(assetsDir(root), b.appName)); err != nil {
		return nil, fmt.Errorf("the base appearances file: %w", err)
	}
	if b.sdBytes, err = os.ReadFile(filepath.Join(assetsDir(root), b.sdName)); err != nil {
		return nil, fmt.Errorf("the base staticdata file: %w", err)
	}
	if b.assetsRaw != nil {
		at := string(b.assetsRaw)
		files, err := arrayStart(at)
		if err != nil {
			return nil, err
		}
		if p := b.prev; p != nil {
			// our entries out: the sheets, and the files whose CipSoft entry we did not replace (none existed);
			// CipSoft's own entries back in the places ours took
			names := map[string]bool{}
			for _, s := range p.Files.Sheets {
				names[s] = true
			}
			roleFile := map[string]string{"catalog": "catalog-content.json", "appearances": p.Files.Appearances}
			if p.Files.Staticdata != p.Base.Staticdata {
				roleFile["staticdata"] = p.Files.Staticdata
			}
			for role, file := range roleFile {
				if _, ok := p.Base.AssetsRoles[role]; !ok {
					names[file] = true
				}
			}
			if at, _, err = removeEntries(at, files, assetsFile(names)); err != nil {
				return nil, err
			}
			for role, file := range roleFile {
				orig, ok := p.Base.AssetsRoles[role]
				if !ok {
					continue
				}
				if at, _, err = replaceEntry(at, files, file, orig); err != nil {
					return nil, fmt.Errorf("%s (assets.json: %v)", stale, err)
				}
			}
		}
		b.assetsText = at
	}
	return b, nil
}

// arrayStart: where the value of assets.json's top-level "files" key starts (a "files" inside a string or deeper down
// is not it), checked to be an array
func arrayStart(text string) (int, error) {
	depth := 0
	for i := 0; i < len(text); i++ {
		switch c := text[i]; c {
		case '"':
			j := i + 1
			for j < len(text) && text[j] != '"' {
				if text[j] == '\\' {
					j++
				}
				j++
			}
			if j >= len(text) {
				return 0, errors.New("assets.json: a string that does not end")
			}
			key := text[i+1 : j]
			i = j
			if depth != 1 || key != "files" {
				continue
			}
			k := j + 1
			for k < len(text) && strings.ContainsRune(" \t\r\n", rune(text[k])) {
				k++
			}
			if k >= len(text) || text[k] != ':' {
				continue
			}
			for k++; k < len(text) && strings.ContainsRune(" \t\r\n", rune(text[k])); k++ {
			}
			if k >= len(text) || text[k] != '[' {
				return 0, errors.New(`assets.json: "files" is not an array`)
			}
			return k, nil
		case '{', '[':
			depth++
		case '}', ']':
			depth--
		}
	}
	return 0, errors.New(`assets.json has no top-level "files"`)
}

type buildOut struct {
	files       map[string][]byte // our new files (sheets, appearances, staticdata) by name
	catalogText string
	assetsText  string
	man         manifest
	report      []string
}

func idsOf(app []byte) (map[int]map[int]bool, map[int][]byte, error) {
	fs, err := parseFields(app)
	if err != nil {
		return nil, nil, err
	}
	ids := map[int]map[int]bool{1: {}, 2: {}, 3: {}, 4: {}}
	flags := map[int][]byte{}
	for _, f := range fs {
		if f.wire != 2 || f.num < 1 || f.num > 4 {
			continue
		}
		rf, err := parseFields(f.data)
		if err != nil {
			return nil, nil, err
		}
		id, _ := firstVarint(rf, 1)
		ids[f.num][int(id)] = true
		if f.num == 1 {
			if fl, ok := firstData(rf, 3); ok {
				flags[int(id)] = fl
			} else {
				flags[int(id)] = []byte{}
			}
		}
	}
	return ids, flags, nil
}

func racesOf(sd []byte) (map[int]bool, error) {
	fs, err := parseFields(sd)
	if err != nil {
		return nil, err
	}
	out := map[int]bool{}
	for _, f := range fs {
		if f.wire == 2 && (f.num == 1 || f.num == 4) {
			id, err := recordID(f.data)
			if err != nil {
				return nil, err
			}
			out[id] = true
		}
	}
	return out, nil
}

var kindField = map[string]int{"object": 1, "outfit": 2, "effect": 3}

func build(b *base, specs []*objectSpec, test bool) (*buildOut, error) {
	if len(specs) == 0 {
		return nil, errors.New("no objects to build (deploy/assets/lunaris is empty; -test adds the throwaway ones)")
	}
	sortSpecs(specs)
	baseIDs, flagsByID, err := idsOf(b.appBytes)
	if err != nil {
		return nil, fmt.Errorf("base appearances: %w", err)
	}
	baseRaces, err := racesOf(b.sdBytes)
	if err != nil {
		return nil, fmt.Errorf("base staticdata: %w", err)
	}
	seen := map[string]bool{}
	outfitsHere := map[int]bool{}
	for _, s := range specs {
		if s.Kind == "outfit" {
			outfitsHere[s.ID] = true
		}
	}
	for _, s := range specs {
		k := fmt.Sprintf("%s %d", s.Kind, s.ID)
		if seen[k] {
			return nil, fmt.Errorf("two objects use %s", k)
		}
		seen[k] = true
		if baseIDs[kindField[s.Kind]][s.ID] {
			return nil, fmt.Errorf("%s: CipSoft's files already have %s", s.slug, k)
		}
		if s.test && !test {
			return nil, fmt.Errorf("%s is a test object in a real build", s.slug)
		}
		if s.Race != nil {
			rk := fmt.Sprintf("race %d", s.Race.ID)
			if seen[rk] || baseRaces[s.Race.ID] {
				return nil, fmt.Errorf("%s: race %d is taken", s.slug, s.Race.ID)
			}
			seen[rk] = true
		}
		if err := checkFlags(s, baseIDs[1], flagsByID); err != nil {
			return nil, fmt.Errorf("%s: %w", s.slug, err)
		}
	}

	// sprite ids: every frame of every object in order, from 400000
	var frames []frameRef
	type span struct{ from, n int }
	groupSpans := make([][]span, len(specs))
	for i, s := range specs {
		for _, g := range s.groups {
			list := groupFrameList(g, s.Size)
			groupSpans[i] = append(groupSpans[i], span{len(frames), len(list)})
			frames = append(frames, list...)
		}
	}
	ids, sheets, next := packFrames(frames, spriteStart)

	out := &buildOut{files: map[string][]byte{}}
	app := append([]byte(nil), b.appBytes...)
	sd := append([]byte(nil), b.sdBytes...)
	var objs []manifestObject
	var flagNotes []string
	for i, s := range specs {
		var gids [][]int
		first, last := 1<<30, -1
		for _, sp := range groupSpans[i] {
			g := ids[sp.from : sp.from+sp.n]
			gids = append(gids, g)
			for _, id := range g {
				first, last = min(first, id), max(last, id)
			}
		}
		rec, err := encodeRecord(s, gids, flagsByID)
		if err != nil {
			return nil, fmt.Errorf("%s: %w", s.slug, err)
		}
		if err := needsServerMarket(s, rec); err != nil {
			return nil, fmt.Errorf("%s: %w", s.slug, err)
		}
		var w pbw
		w.msg(kindField[s.Kind], rec)
		app = append(app, w.b...)
		mo := manifestObject{Kind: s.Kind, ID: s.ID, Name: s.Name, Slug: s.slug, First: first, Last: last}
		if s.Race != nil {
			num := 1
			if s.Race.Boss {
				num = 4
			}
			var rw pbw
			rw.msg(num, encodeRace(s.Race, s.ID))
			sd = append(sd, rw.b...)
			mo.Race = s.Race.ID
		}
		objs = append(objs, mo)
		if s.Kind == "object" {
			flagNotes = append(flagNotes, fmt.Sprintf("  %s %d flags: %s", s.Kind, s.ID, describeFlags(rec)))
		}
	}
	appName := "appearances-" + sha(app) + ".dat"
	out.files[appName] = app
	// the server's copy (server.go, R12): the clients' appearances without the Market trade ids the sources keep off the
	// server; none when no source does
	srv, offIDs, err := serverAppearances(app, len(b.appBytes), specs)
	if err != nil {
		return nil, err
	}
	srvName := ""
	if !bytes.Equal(srv, app) {
		srvName = "appearances-" + sha(srv) + ".dat"
		out.files[srvName] = srv
	}
	sdName := b.sdName
	if sha(sd) != sha(b.sdBytes) {
		sdName = "staticdata-" + sha(sd) + ".dat"
		out.files[sdName] = sd
	}

	m := &out.man
	m.Tool, m.Version, m.Test = "tools/boss-sprites", 1, test
	for _, s := range specs {
		if s.Hold != nil {
			m.HeldObjects = append(m.HeldObjects, heldKey(s))
		}
	}
	sort.Strings(m.HeldObjects)
	m.Base.Appearances, m.Base.Staticdata = b.appName, b.sdName
	m.Files.Appearances, m.Files.Staticdata = appName, sdName
	m.Files.ServerAppearances = srvName
	m.ServerMarketOff = offKeys(specs)
	for i := range sheets {
		data, err := encodeSheet(sheets[i].img)
		if err != nil {
			return nil, err
		}
		sheets[i].data = data
		// (a sheet whose pictures are all the same as another's is the same file: listed twice, stored once)
		sheets[i].file = "sprites-" + sha(data) + ".bmp.lzma"
		out.files[sheets[i].file] = data
		m.Files.Sheets = append(m.Files.Sheets, sheets[i].file)
		m.SheetRanges = append(m.SheetRanges, [3]int{sheets[i].spriteType, sheets[i].first, sheets[i].last})
	}
	m.Objects = objs
	m.Sprites = [2]int{spriteStart, next - 1}

	cat, at, roles, err := composeTexts(b, m, out.files)
	if err != nil {
		return nil, err
	}
	if len(roles) > 0 {
		m.Base.AssetsRoles = roles
	}
	out.catalogText, out.assetsText = cat, at

	out.report = append(out.report,
		fmt.Sprintf("base: %s, %s", b.appName, b.sdName),
		fmt.Sprintf("appearances: %d -> %d bytes (%s)", len(b.appBytes), len(app), appName),
		fmt.Sprintf("staticdata: %d -> %d bytes (%s)", len(b.sdBytes), len(sd), sdName),
		fmt.Sprintf("sprites %d-%d in %d sheets", spriteStart, next-1, len(sheets)))
	if srvName != "" {
		out.report = append(out.report, fmt.Sprintf("the server's copy (never in a client): %s, the clients' without the Market trade ids of %d objects (serverMarket false: no ware id on the server): %v", srvName, len(offIDs), offIDs))
	}
	for _, o := range objs {
		line := fmt.Sprintf("  %s %d %q (%s): sprites %d-%d", o.Kind, o.ID, o.Name, o.Slug, o.First, o.Last)
		if o.Race != 0 {
			line += fmt.Sprintf(", race %d", o.Race)
		}
		out.report = append(out.report, line)
	}
	out.report = append(out.report, flagNotes...)
	if test {
		out.report = append(out.report, "TEST BUILD: holds the throwaway test objects; install refuses it without -allow-test")
	}
	return out, nil
}

// safeOut: a build folder may never be the client folder, inside it or around it (compared by identity: junctions,
// short names, UNC or \\?\ spellings cannot slip past), and an existing folder must be a build folder of ours (review
// H2 and review 2: a wrong -out would have deleted CipSoft's sheets)
func safeOut(out, client string) (string, error) {
	ao, err := filepath.Abs(out)
	if err != nil {
		return "", err
	}
	if _, err := os.Stat(client); err != nil {
		return "", fmt.Errorf("-client %s: %w", client, err)
	}
	if within(ao, client) || within(client, ao) {
		return "", fmt.Errorf("-out %s is the client folder, inside it or around it: a build folder must be separate", ao)
	}
	if err := checkOurs(ao); err != nil {
		return "", fmt.Errorf("-out: %w", err)
	}
	return ao, nil
}

// buildMarker: written into every build folder and never into a client (install copies only the data files it names)
const buildMarker = "boss-sprites-build.txt"

// the files a build folder holds besides our data files
var buildTexts = map[string]bool{buildMarker: true, "lunaris-assets.json": true, "catalog-content.json": true,
	"assets.json": true, "assets.json.sha256": true, "report.txt": true}

// checkOurs: a folder we may replace or delete: missing, empty, or a build folder of ours (the marker, and nothing but
// the build's own files: an installed client's assets folder holds a lunaris-assets.json too, and CipSoft's sheets)
func checkOurs(dir string) error {
	fi, err := os.Stat(dir)
	if os.IsNotExist(err) {
		return nil
	}
	if err != nil {
		return err
	}
	if !fi.IsDir() {
		return fmt.Errorf("%s is a file, not a build folder: choose another name", dir)
	}
	entries, err := os.ReadDir(dir)
	if err != nil {
		return err
	}
	if len(entries) == 0 {
		return nil
	}
	notOurs := func(why string) error {
		return fmt.Errorf("%s is not a build folder of ours (%s): move it away or choose another name", dir, why)
	}
	if _, err := os.Stat(filepath.Join(dir, buildMarker)); err != nil {
		return notOurs("no " + buildMarker)
	}
	listed := map[string]bool{}
	if raw, err := os.ReadFile(filepath.Join(dir, "lunaris-assets.json")); err == nil {
		m := &manifest{}
		if json.Unmarshal(raw, m) == nil {
			for _, n := range append([]string{m.Files.Appearances, m.Files.Staticdata, m.Files.ServerAppearances}, m.Files.Sheets...) {
				listed[n] = true
			}
		}
	}
	for _, e := range entries {
		switch {
		case e.IsDir():
			return notOurs("it holds the folder " + e.Name())
		case buildTexts[e.Name()]:
		case ourFileName.MatchString(e.Name()) && listed[e.Name()]:
		default:
			return notOurs("it holds " + e.Name() + ", which its manifest does not list")
		}
	}
	return nil
}

// clearOurs: deletes a folder of ours (checkOurs); anything else is refused, never deleted
func clearOurs(dir string) error {
	if err := checkOurs(dir); err != nil {
		return err
	}
	return os.RemoveAll(dir)
}

// buildFiles: every file of a build folder, by name
func (out *buildOut) allFiles() map[string][]byte {
	all := map[string][]byte{}
	for n, d := range out.files {
		all[n] = d
	}
	all["catalog-content.json"] = []byte(out.catalogText)
	if out.assetsText != "" {
		all["assets.json"] = []byte(out.assetsText)
		all["assets.json.sha256"] = []byte(sha([]byte(out.assetsText)) + "\n")
	}
	mj, _ := json.MarshalIndent(out.man, "", "  ")
	all["lunaris-assets.json"] = append(mj, '\n')
	all["report.txt"] = []byte(strings.Join(out.report, "\n") + "\n")
	all[buildMarker] = []byte("A build folder of tools/boss-sprites (deploy/BOSS-SPRITES.md): build replaces it. Never copy this file into a client.\n")
	return all
}

// writeBuild: into a new temporary folder beside dir (the marker and the manifest first, so even a cut-off folder is
// known as ours); the caller verifies it, then publish() puts it in place
func writeBuild(dir string, out *buildOut) (string, error) {
	tmp := dir + ".tmp"
	if err := clearOurs(tmp); err != nil {
		return "", err
	}
	if err := os.MkdirAll(tmp, 0o755); err != nil {
		return "", err
	}
	all := out.allFiles()
	names := []string{buildMarker, "lunaris-assets.json"}
	for n := range all {
		if n != buildMarker && n != "lunaris-assets.json" {
			names = append(names, n)
		}
	}
	sort.Strings(names[2:])
	for _, n := range names {
		if err := os.WriteFile(filepath.Join(tmp, n), all[n], 0o644); err != nil {
			return "", err
		}
	}
	return tmp, nil
}

// publish: the verified temporary folder replaces the build folder (safeOut checked that it is ours)
func publish(tmp, dir string) error {
	if _, err := os.Stat(dir); err == nil {
		old := dir + ".old"
		if err := clearOurs(old); err != nil {
			return err
		}
		if err := os.Rename(dir, old); err != nil {
			return err
		}
		if err := os.Rename(tmp, dir); err != nil {
			_ = os.Rename(old, dir)
			return err
		}
		return os.RemoveAll(old)
	}
	return os.Rename(tmp, dir)
}
