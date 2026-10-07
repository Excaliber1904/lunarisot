//go:build windows

package main

// Where a path really is, and which folder it is, on Windows (review 2, 2026-10-07: a junction, an 8.3 name, a UNC or
// \\?\ spelling must never let -out or -server slip into the client, and a COPY of a client must never pass for it).

import (
	"fmt"
	"strings"
	"syscall"
	"unsafe"
)

var procGetFinalPathNameByHandleW = syscall.NewLazyDLL("kernel32.dll").NewProc("GetFinalPathNameByHandleW")

func openForInfo(path string) (syscall.Handle, error) {
	p, err := syscall.UTF16PtrFromString(path)
	if err != nil {
		return 0, err
	}
	const fileReadAttributes = 0x80
	return syscall.CreateFile(p, fileReadAttributes, syscall.FILE_SHARE_READ|syscall.FILE_SHARE_WRITE|syscall.FILE_SHARE_DELETE,
		nil, syscall.OPEN_EXISTING, syscall.FILE_FLAG_BACKUP_SEMANTICS, 0)
}

// fileID: an existing file's or folder's identity (the volume's serial number and NTFS's file index): the same
// folder under any spelling gives the same id, a copy gives another
func fileID(path string) (string, error) {
	h, err := openForInfo(path)
	if err != nil {
		return "", err
	}
	defer syscall.CloseHandle(h)
	var d syscall.ByHandleFileInformation
	if err := syscall.GetFileInformationByHandle(h, &d); err != nil {
		return "", err
	}
	return fmt.Sprintf("%08x-%08x%08x", d.VolumeSerialNumber, d.FileIndexHigh, d.FileIndexLow), nil
}

// finalPath: where an existing path really is (junctions and links followed, short names expanded)
func finalPath(path string) (string, error) {
	h, err := openForInfo(path)
	if err != nil {
		return "", err
	}
	defer syscall.CloseHandle(h)
	buf := make([]uint16, 512)
	for {
		n, _, e := procGetFinalPathNameByHandleW.Call(uintptr(h), uintptr(unsafe.Pointer(&buf[0])), uintptr(len(buf)), 0)
		if n == 0 {
			return "", e
		}
		if int(n) < len(buf) {
			s := syscall.UTF16ToString(buf[:n])
			switch {
			case strings.HasPrefix(s, `\\?\UNC\`):
				s = `\\` + s[len(`\\?\UNC\`):]
			case strings.HasPrefix(s, `\\?\`):
				s = s[len(`\\?\`):]
			}
			return s, nil
		}
		buf = make([]uint16, n+1)
	}
}
