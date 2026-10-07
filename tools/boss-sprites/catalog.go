package main

// catalog-content.json and assets.json are edited as TEXT: every entry we did not add stays byte for byte (another
// chat may add its own entries, e.g. the minimap files: client chat 2, 2026-10-07). Ours are appended at the end of
// the list and removed again by file name (the manifest lists them).

import (
	"encoding/json"
	"errors"
	"fmt"
	"strings"
)

// a top-level object of the JSON array: text[start:end] is "{...}", sepStart the start of the separator before it
type jsonSpan struct{ sepStart, start, end int }

// arraySpans: the objects of the first JSON array in text (assets.json: the "files" array; the catalog: the root)
func arraySpans(text string, from int) (open, close int, spans []jsonSpan, err error) {
	open = strings.Index(text[from:], "[")
	if open < 0 {
		return 0, 0, nil, errors.New("no JSON array")
	}
	open += from
	depth, inStr, esc := 0, false, false
	start, prevEnd := -1, open+1
	for i := open + 1; i < len(text); i++ {
		c := text[i]
		if inStr {
			switch {
			case esc:
				esc = false
			case c == '\\':
				esc = true
			case c == '"':
				inStr = false
			}
			continue
		}
		switch c {
		case '"':
			inStr = true
		case '{':
			if depth == 0 {
				start = i
			}
			depth++
		case '}':
			depth--
			if depth == 0 {
				spans = append(spans, jsonSpan{sepStart: prevEnd, start: start, end: i + 1})
				prevEnd = i + 1
			}
		case ']':
			if depth == 0 {
				return open, i, spans, nil
			}
		}
	}
	return 0, 0, nil, errors.New("unterminated JSON array")
}

// objString: one string field of an array object, read as JSON (any spacing or escaping), "" if absent
func objString(obj, key string) string {
	var m map[string]any
	if json.Unmarshal([]byte(obj), &m) != nil {
		return ""
	}
	s, _ := m[key].(string)
	return s
}

// the matchers, by file name: the catalog's "file", assets.json's "localfile" under assets/ (review 2: a text pattern
// missed entries written with other spacing or escaped slashes)
func catalogFile(names map[string]bool) func(string) bool {
	return func(obj string) bool { return names[objString(obj, "file")] }
}

func assetsFile(names map[string]bool) func(string) bool {
	return func(obj string) bool {
		lf, ok := strings.CutPrefix(objString(obj, "localfile"), "assets/")
		return ok && names[lf]
	}
}

// countEntries: how many objects of the array match
func countEntries(text string, from int, match func(string) bool) (int, error) {
	_, _, spans, err := arraySpans(text, from)
	if err != nil {
		return 0, err
	}
	n := 0
	for _, s := range spans {
		if match(text[s.start:s.end]) {
			n++
		}
	}
	return n, nil
}

// removeEntries drops the objects that match (with the separator before each)
func removeEntries(text string, from int, match func(string) bool) (string, int, error) {
	_, _, spans, err := arraySpans(text, from)
	if err != nil {
		return "", 0, err
	}
	var kept []jsonSpan
	removed := 0
	for _, s := range spans {
		if match(text[s.start:s.end]) {
			removed++
		} else {
			kept = append(kept, s)
		}
	}
	if removed == 0 {
		return text, 0, nil
	}
	// the text before the first entry and after the last stay; each kept entry keeps the separator that stood before
	// it, except the new first one (so removing entries at the end gives the earlier text back byte for byte)
	var b strings.Builder
	b.WriteString(text[:spans[0].start])
	for i, s := range kept {
		if i > 0 {
			b.WriteString(text[s.sepStart:s.start])
		}
		b.WriteString(text[s.start:s.end])
	}
	b.WriteString(text[spans[len(spans)-1].end:])
	return b.String(), removed, nil
}

// appendEntries adds objects at the end of the array, in CipSoft's catalog style (",\n" between entries)
func appendEntries(text string, from int, objs []string) (string, error) {
	if len(objs) == 0 {
		return text, nil
	}
	_, close, spans, err := arraySpans(text, from)
	if err != nil {
		return "", err
	}
	insertAt := close
	sep := ",\n"
	if len(spans) > 0 {
		insertAt = spans[len(spans)-1].end
	} else {
		sep = "\n"
	}
	var b strings.Builder
	b.WriteString(text[:insertAt])
	for i, o := range objs {
		if i == 0 {
			b.WriteString(sep)
		} else {
			b.WriteString(",\n")
		}
		b.WriteString(o)
	}
	b.WriteString(text[insertAt:])
	return b.String(), nil
}

var errNotListed = errors.New("not listed")

// replaceEntry puts newObj in place of the array object whose "localfile" is assets/<name>
func replaceEntry(text string, from int, name, newObj string) (string, string, error) {
	_, _, spans, err := arraySpans(text, from)
	if err != nil {
		return "", "", err
	}
	match := assetsFile(map[string]bool{name: true})
	hit := -1
	for i, s := range spans {
		if match(text[s.start:s.end]) {
			if hit >= 0 {
				return "", "", fmt.Errorf("assets.json lists %s twice", name)
			}
			hit = i
		}
	}
	if hit < 0 {
		return "", "", fmt.Errorf("assets.json does not list %s: %w", name, errNotListed)
	}
	s := spans[hit]
	return text[:s.start] + newObj + text[s.end:], text[s.start:s.end], nil
}

func replaceOnce(text, old, new string) (string, error) {
	if n := strings.Count(text, old); n != 1 {
		return "", fmt.Errorf("%q found %d times, not once", old, n)
	}
	return strings.Replace(text, old, new, 1), nil
}

func catalogSpriteEntry(file string, spriteType, first, last int) string {
	return fmt.Sprintf("{\n  \"type\":\"sprite\",\n  \"file\":\"%s\",\n  \"spritetype\":%d,\n  \"firstspriteid\":%d,\n  \"lastspriteid\":%d,\n  \"area\":0\n}", file, spriteType, first, last)
}

// assetsLocalEntry: an assets.json entry for a file that lives only in the package (CipSoft's launcher style for
// files it does not unpack)
func assetsLocalEntry(file, sha string, size int) string {
	return fmt.Sprintf("{\n\"url\":\"assets/%s\",\n\"unpack\":false,\n\"packedhash\":\"%s\",\n\"packedsize\":%d,\n\"localfile\":\"assets/%s\"\n}", file, sha, size, file)
}

type catalogEntry struct {
	Type  string `json:"type"`
	File  string `json:"file"`
	ST    int    `json:"spritetype"`
	First int    `json:"firstspriteid"`
	Last  int    `json:"lastspriteid"`
}

func parseCatalog(text string) ([]catalogEntry, error) {
	var cat []catalogEntry
	if err := json.Unmarshal([]byte(text), &cat); err != nil {
		return nil, fmt.Errorf("catalog-content.json: %w", err)
	}
	return cat, nil
}

// manifest: lunaris-assets.json beside the assets, what our last install changed (so a rebuild starts from the base)
type manifest struct {
	Tool    string `json:"tool"`
	Version int    `json:"version"`
	Test    bool   `json:"test"`
	// the held sources this build took (`build -with-held`, kind:id): verify loads exactly these; install refuses any
	// (S2's review of the install, M1, 2026-10-07)
	HeldObjects []string `json:"heldObjects,omitempty"`
	// the objects whose Market trading the server's copy keeps off (kind:id; server.go, the owner's R12): an install
	// turns one back on only when -allow-server-market names it
	ServerMarketOff []string `json:"serverMarketOff,omitempty"`
	Base            struct {
		Appearances string `json:"appearances"`
		Staticdata  string `json:"staticdata"`
		// CipSoft's assets.json entries we replaced in place ("catalog", "appearances", "staticdata"), their exact text,
		// put back on a rebuild or uninstall so assets.json comes back byte for byte
		AssetsRoles map[string]string `json:"assetsRoles,omitempty"`
	} `json:"base"`
	Files struct {
		Appearances string   `json:"appearances"`
		Staticdata  string   `json:"staticdata"`
		Sheets      []string `json:"sheets"` // one per catalog entry (a picture used twice is one file, listed twice)
		// the server's copy of the appearances when it differs from the clients' (server.go, R12): in a build folder
		// and in the server files only, never in a client; "" when the server gets the clients' appearances
		ServerAppearances string `json:"serverAppearances,omitempty"`
	} `json:"files"`
	SheetRanges [][3]int         `json:"sheetRanges"` // per sheet: sprite type, first id, last id
	Objects     []manifestObject `json:"objects"`
	Sprites     [2]int           `json:"sprites"`
	// only in a client's installed manifest: the client folder's identity (a copy of the folder has another) and the
	// server files the install wrote, what to put back on uninstall. No absolute paths: this file ships in packages.
	Root    string         `json:"root,omitempty"`
	Servers []serverRecord `json:"servers,omitempty"`
}

type serverRecord struct {
	Path    string `json:"path"`    // relative to the client folder
	Dir     string `json:"dir"`     // the identity of the file's folder at install
	Created bool   `json:"created"` // the file did not exist before: uninstall removes it
}

type manifestObject struct {
	Kind  string `json:"kind"`
	ID    int    `json:"id"`
	Name  string `json:"name,omitempty"`
	Slug  string `json:"slug"`
	Race  int    `json:"race,omitempty"`
	First int    `json:"firstSprite"`
	Last  int    `json:"lastSprite"`
}
