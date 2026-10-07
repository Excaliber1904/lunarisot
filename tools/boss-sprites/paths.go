package main

import (
	"os"
	"path/filepath"
	"strings"
)

// realPath: where a path really is, even if it does not exist yet (its nearest existing folder is resolved)
func realPath(p string) string {
	a, err := filepath.Abs(p)
	if err != nil {
		return filepath.Clean(p)
	}
	rest := ""
	for {
		if r, err := finalPath(a); err == nil {
			return filepath.Join(r, rest)
		}
		parent := filepath.Dir(a)
		if parent == a {
			return filepath.Join(a, rest)
		}
		rest = filepath.Join(filepath.Base(a), rest)
		a = parent
	}
}

// pathKey: a path compared as Windows compares it (where it really is, any case)
func pathKey(p string) string { return strings.ToLower(realPath(p)) }

// within: a is the folder b, or lies inside it, compared by identity along a's real path (no spelling slips past)
func within(a, b string) bool {
	bi, err := os.Stat(b)
	if err != nil {
		return false
	}
	for p := realPath(a); ; {
		if pi, err := os.Stat(p); err == nil && os.SameFile(pi, bi) {
			return true
		}
		parent := filepath.Dir(p)
		if parent == p {
			return false
		}
		p = parent
	}
}
