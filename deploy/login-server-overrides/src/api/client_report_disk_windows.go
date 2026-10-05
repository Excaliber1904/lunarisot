//go:build windows
// +build windows

package api

import (
	"syscall"
	"unsafe"
)

var getDiskFreeSpaceEx = syscall.NewLazyDLL("kernel32.dll").NewProc("GetDiskFreeSpaceExW")

// diskFreeShare: the share of the disk that holds dir that is free for this user (false when it can't be read)
func diskFreeShare(dir string) (float64, bool) {
	path, err := syscall.UTF16PtrFromString(existingParent(dir))
	if err != nil {
		return 0, false
	}
	var freeToCaller, total, totalFree uint64
	ok, _, _ := getDiskFreeSpaceEx.Call(uintptr(unsafe.Pointer(path)), uintptr(unsafe.Pointer(&freeToCaller)),
		uintptr(unsafe.Pointer(&total)), uintptr(unsafe.Pointer(&totalFree)))
	if ok == 0 || total == 0 {
		return 0, false
	}
	return float64(freeToCaller) / float64(total), true
}
