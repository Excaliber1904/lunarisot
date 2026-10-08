package main

// release-check: the check deploy/build-bundle.ps1 runs before anything is packed (the release build chat, 2026-10-07;
// the owner's D101; deploy/RELEASE-BUILD-CHAT-PROMPT.md part C), on what reaches players: every client package's game
// files (the Standard Client's assets\, the Lunaris Client's data\things\1511), the website's creature pictures'
// assets and the server's appearances. It stops on:
//   - an id of ours (object, outfit, effect, race: spec.go idRanges) in a package's appearances or staticdata, or in the
//     server's appearances, that the release list does not launch (held: the Phase Regalia, Antirra, anything of ours
//     no launch entry names);
//   - a sprite sheet of ours (sprite ids from 400000) in a package's catalog while the list launches nothing of ours;
//   - an object, outfit or effect the server's appearances hold that a package's lack (S2's M5: a client without an
//     object misreads the login's Market price list once such an item has a price);
//   - an install tool's file (lunaris-*, *.s1tmp) anywhere in a package.
// A package without a catalog, appearances or staticdata, or a server file that does not parse, is an error.

import (
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

// releaseCheck: the problems found (none: the packages and the server may ship); an error when something cannot be read
func releaseCheck(listPath, src, server string, assets, files []string) ([]string, error) {
	l, err := readReleaseList(listPath)
	if err != nil {
		return nil, err
	}
	// what the list launches of ours, by id: its sources' objects and races
	launched := map[string]bool{}
	nLaunched := 0
	for _, e := range l.Launch {
		if len(e.Sources) == 0 {
			continue
		}
		specs, err := decodeSpecs(src)
		if err != nil {
			return nil, err
		}
		bySlug := map[string]*objectSpec{}
		for _, s := range specs {
			bySlug[s.slug] = s
		}
		for _, name := range e.Sources {
			s := bySlug[name]
			if s == nil {
				return nil, fmt.Errorf("the release list launches the source %q, which is not in %s", name, src)
			}
			launched[heldKey(s)] = true
			nLaunched++
			if s.Race != nil {
				launched[fmt.Sprintf("race:%d", s.Race.ID)] = true
			}
		}
	}
	ours := func(kind string, id int) bool {
		r := idRanges[kind]
		return id >= r[0] && id <= r[1]
	}
	kinds := map[int]string{1: "object", 2: "outfit", 3: "effect"}
	var problems []string
	add := func(format string, a ...any) { problems = append(problems, fmt.Sprintf(format, a...)) }

	type pkgIDs struct {
		dir string
		ids map[int]map[int]bool
	}
	var pkgs []pkgIDs
	for _, dir := range assets {
		raw, err := os.ReadFile(filepath.Join(dir, "catalog-content.json"))
		if err != nil {
			return nil, fmt.Errorf("%s: no catalog: %w", dir, err)
		}
		cat, err := parseCatalog(string(raw))
		if err != nil {
			return nil, fmt.Errorf("%s: the catalog: %w", dir, err)
		}
		var appName, sdName string
		for _, e := range cat {
			switch e.Type {
			case "appearances":
				if appName != "" {
					add("%s: the catalog names two appearances files (%s, %s)", dir, appName, e.File)
				}
				appName = e.File
			case "staticdata":
				if sdName != "" {
					add("%s: the catalog names two staticdata files (%s, %s)", dir, sdName, e.File)
				}
				sdName = e.File
			case "sprite":
				if e.Last >= spriteStart && nLaunched == 0 {
					add("%s: the catalog lists the sprite sheet %s with our sprite ids %d-%d, and the list launches nothing of ours", dir, e.File, e.First, e.Last)
				}
			}
		}
		if appName == "" || sdName == "" {
			return nil, fmt.Errorf("%s: the catalog names no appearances or staticdata file", dir)
		}
		app, err := os.ReadFile(filepath.Join(dir, appName))
		if err != nil {
			return nil, fmt.Errorf("%s: %w", dir, err)
		}
		ids, _, err := idsOf(app)
		if err != nil {
			return nil, fmt.Errorf("%s: %s does not parse: %w", dir, appName, err)
		}
		for num, kind := range kinds {
			for id := range ids[num] {
				if k := fmt.Sprintf("%s:%d", kind, id); ours(kind, id) && !launched[k] {
					add("%s: the package's appearances hold %s, which the list does not launch (held)", dir, k)
				}
			}
		}
		// (the creature pictures' assets carry only the appearances and the sheets: no staticdata, so no races to check)
		sd, err := os.ReadFile(filepath.Join(dir, sdName))
		if err != nil && !os.IsNotExist(err) {
			return nil, fmt.Errorf("%s: %w", dir, err)
		}
		if err == nil {
			races, err := racesOf(sd)
			if err != nil {
				return nil, fmt.Errorf("%s: %s does not parse: %w", dir, sdName, err)
			}
			for id := range races {
				if k := fmt.Sprintf("race:%d", id); ours("race", id) && !launched[k] {
					add("%s: the package's staticdata holds %s, which the list does not launch (held)", dir, k)
				}
			}
		}
		pkgs = append(pkgs, pkgIDs{dir, ids})
	}
	// (each folder walked from its real path: WalkDir does not enter a root that is a junction, and a folder given that
	// way passed with nothing looked at; the adversarial review's L3, 2026-10-08. A folder with no file is refused.)
	for _, dir := range append(append([]string{}, assets...), files...) {
		seen := 0
		err := filepath.WalkDir(realPath(dir), func(path string, d fs.DirEntry, err error) error {
			if err != nil {
				return err
			}
			if !d.IsDir() {
				seen++
			}
			name := strings.ToLower(d.Name())
			if strings.HasPrefix(name, "lunaris-") || strings.HasSuffix(name, ".s1tmp") {
				add("%s: an install tool's file would ship", path)
			}
			return nil
		})
		if err != nil {
			return nil, err
		}
		if seen == 0 {
			return nil, fmt.Errorf("%s has no file to check (a link that was not followed, or the wrong folder?)", dir)
		}
	}
	srv, err := os.ReadFile(server)
	if err != nil {
		return nil, fmt.Errorf("the server's appearances: %w", err)
	}
	sids, _, err := idsOf(srv)
	if err != nil {
		return nil, fmt.Errorf("the server's appearances %s do not parse: %w", server, err)
	}
	for num, kind := range kinds {
		for id := range sids[num] {
			if k := fmt.Sprintf("%s:%d", kind, id); ours(kind, id) && !launched[k] {
				add("the server's appearances hold %s, which the list does not launch (held)", k)
			}
			for _, p := range pkgs {
				if !p.ids[num][id] {
					add("the server's appearances hold %s %d, which the package lacks (%s)", kind, id, p.dir)
				}
			}
		}
	}
	sort.Strings(problems)
	return problems, nil
}
