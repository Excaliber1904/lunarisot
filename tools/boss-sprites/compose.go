package main

// The two text files (catalog-content.json and assets.json) are always composed from the CURRENT base: CipSoft's text
// with every other chat's entries as they are now, plus ours. Build composes them for its preview; install composes them
// again from the client as it is at install time (an entry another chat added after the build is kept: review H1).

import (
	"encoding/json"
	"errors"
	"fmt"
	"regexp"
	"strings"
)

// our file names: only these are ever removed from a catalog or deleted from a folder (review: manifest names trusted)
var ourFileName = regexp.MustCompile(`^(sprites-[0-9a-f]{64}\.bmp\.lzma|appearances-[0-9a-f]{64}\.dat|staticdata-[0-9a-f]{64}\.dat)$`)

func checkOurNames(m *manifest) error {
	names := append([]string{m.Files.Appearances, m.Files.Staticdata, m.Base.Appearances, m.Base.Staticdata}, m.Files.Sheets...)
	if m.Files.ServerAppearances != "" {
		names = append(names, m.Files.ServerAppearances)
	}
	for _, n := range names {
		if !ourFileName.MatchString(n) {
			return fmt.Errorf("the manifest names %q, which is not a sprites-, appearances- or staticdata- file with its SHA-256", n)
		}
	}
	return nil
}

// composeTexts: the catalog and assets.json for manifest m on base b; data holds our new files' bytes (for the
// assets.json entries' hashes and sizes). roles: CipSoft's assets.json entries we replaced, their exact text.
func composeTexts(b *base, m *manifest, data map[string][]byte) (catalog, assets string, roles map[string]string, err error) {
	cat := b.catalogText
	if cat, err = replaceOnce(cat, b.appName, m.Files.Appearances); err != nil {
		return
	}
	if m.Files.Staticdata != b.sdName {
		if cat, err = replaceOnce(cat, b.sdName, m.Files.Staticdata); err != nil {
			return
		}
	}
	var entries []string
	for i, s := range m.Files.Sheets {
		r := m.SheetRanges[i]
		entries = append(entries, catalogSpriteEntry(s, r[0], r[1], r[2]))
	}
	if cat, err = appendEntries(cat, 0, entries); err != nil {
		return
	}
	if _, err = parseCatalog(cat); err != nil {
		return
	}
	catalog = cat
	roles = map[string]string{}
	if b.assetsText == "" {
		return
	}
	files, err := arrayStart(b.assetsText)
	if err != nil {
		return
	}
	at := b.assetsText
	swaps := []struct{ role, old, file string }{{"catalog", "catalog-content.json", "catalog-content.json"}, {"appearances", b.appName, m.Files.Appearances}}
	if m.Files.Staticdata != b.sdName {
		swaps = append(swaps, struct{ role, old, file string }{"staticdata", b.sdName, m.Files.Staticdata})
	}
	for _, s := range swaps {
		var body []byte
		if s.file == "catalog-content.json" {
			body = []byte(catalog)
		} else {
			body = data[s.file]
		}
		if body == nil {
			err = fmt.Errorf("no bytes for %s", s.file)
			return
		}
		next, orig, e := replaceEntry(at, files, s.old, assetsLocalEntry(s.file, sha(body), len(body)))
		if e != nil {
			if errors.Is(e, errNotListed) {
				// CipSoft's assets.json does not list this file: nothing to replace (and nothing to put back later);
				// our file is still listed, at the end
				var add string
				add = assetsLocalEntry(s.file, sha(body), len(body))
				if at, err = appendEntries(at, files, []string{add}); err != nil {
					return
				}
				continue
			}
			err = e
			return
		}
		at = next
		roles[s.role] = orig
	}
	var add []string
	seen := map[string]bool{}
	for _, s := range m.Files.Sheets {
		if seen[s] {
			continue // the same picture twice: one file, listed once
		}
		seen[s] = true
		if data[s] == nil {
			err = fmt.Errorf("no bytes for %s", s)
			return
		}
		add = append(add, assetsLocalEntry(s, sha(data[s]), len(data[s])))
	}
	if at, err = appendEntries(at, files, add); err != nil {
		return
	}
	var check map[string]any
	if err = json.Unmarshal([]byte(at), &check); err != nil {
		err = fmt.Errorf("assets.json after the edit: %w", err)
		return
	}
	assets = at
	return
}

// verifyTexts: the catalog names our two files exactly once and lists each of our sheets with its range; without our
// entries it is the base's text; assets.json parses, its .sha256 matches, and it lists our files with their true hash
// and size
func verifyTexts(c *checker, catalog, assets, assetsSha string, m *manifest, b *base, data map[string][]byte) {
	cat, err := parseCatalog(catalog)
	c.ok(err == nil, "%v", err)
	var apps, sds []string
	listed := map[string]int{}
	for _, e := range cat {
		switch e.Type {
		case "appearances":
			apps = append(apps, e.File)
		case "staticdata":
			sds = append(sds, e.File)
		case "sprite":
			listed[e.File]++
		}
	}
	c.ok(len(apps) == 1 && apps[0] == m.Files.Appearances, "the catalog names appearances %v, not our %s once", apps, m.Files.Appearances)
	c.ok(len(sds) == 1 && sds[0] == m.Files.Staticdata, "the catalog names staticdata %v, not %s once", sds, m.Files.Staticdata)
	for i, s := range m.Files.Sheets {
		r := m.SheetRanges[i]
		c.ok(strings.Contains(catalog, catalogSpriteEntry(s, r[0], r[1], r[2])), "the catalog does not list our sheet %s with its range %d-%d", s, r[1], r[2])
	}
	names := map[string]bool{}
	for _, s := range m.Files.Sheets {
		names[s] = true
	}
	back, n, err := removeEntries(catalog, 0, catalogFile(names))
	c.ok(err == nil && n == len(m.Files.Sheets), "the catalog does not list our %d sheets once each (%d found)", len(m.Files.Sheets), n)
	if strings.Count(back, m.Files.Appearances) == 1 {
		back = strings.Replace(back, m.Files.Appearances, b.appName, 1)
	}
	if m.Files.Staticdata != b.sdName && strings.Count(back, m.Files.Staticdata) == 1 {
		back = strings.Replace(back, m.Files.Staticdata, b.sdName, 1)
	}
	c.ok(back == b.catalogText, "the catalog without our entries differs from the base catalog")
	if b.assetsText == "" && assets == "" {
		return
	}
	var x map[string]any
	c.ok(json.Unmarshal([]byte(assets), &x) == nil, "assets.json does not parse")
	c.ok(assetsSha == sha([]byte(assets))+"\n", "assets.json.sha256 is not assets.json's SHA-256 and a line end (CipSoft's form)")
	files, ferr := arrayStart(assets)
	c.ok(ferr == nil, "assets.json: %v", ferr)
	check := func(name string, body []byte) {
		want := assetsLocalEntry(name, sha(body), len(body))
		c.ok(strings.Contains(assets, want), "assets.json does not list %s with its true hash and size", name)
		n, err := countEntries(assets, files, assetsFile(map[string]bool{name: true}))
		c.ok(err == nil && n == 1, "assets.json lists %s %d times, not once", name, n)
	}
	check("catalog-content.json", []byte(catalog))
	for _, n := range append([]string{m.Files.Appearances}, m.Files.Sheets...) {
		if data[n] != nil {
			check(n, data[n])
		}
	}
	if m.Files.Staticdata != b.sdName && data[m.Files.Staticdata] != nil {
		check(m.Files.Staticdata, data[m.Files.Staticdata])
	}
}
