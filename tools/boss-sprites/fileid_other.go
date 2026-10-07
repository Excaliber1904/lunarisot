//go:build !windows

package main

// Off Windows (the tool is used on Windows): the resolved path stands in for a folder's identity.

import "path/filepath"

func fileID(path string) (string, error) {
	p, err := finalPath(path)
	if err != nil {
		return "", err
	}
	return "path:" + sha([]byte(p)), nil
}

func finalPath(path string) (string, error) {
	a, err := filepath.Abs(path)
	if err != nil {
		return "", err
	}
	return filepath.EvalSymlinks(a)
}
