//go:build !windows
// +build !windows

package api

import "syscall"

// diskFreeShare: the share of the disk that holds dir that is free for ordinary users (false when it can't be read)
func diskFreeShare(dir string) (float64, bool) {
	var st syscall.Statfs_t
	if err := syscall.Statfs(existingParent(dir), &st); err != nil || st.Blocks == 0 {
		return 0, false
	}
	return float64(st.Bavail) / float64(st.Blocks), true
}
