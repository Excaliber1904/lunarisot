// Lists the ids in a client appearances.dat: one line per object ("item <id>") and outfit ("outfit <id>").
// Used by deploy/tests/store-catalog-check.ps1. Protobuf reader copied from tools/itemicons.
package main

import (
	"errors"
	"fmt"
	"os"
)

func readVarint(b []byte, i int) (uint64, int, error) {
	var v uint64
	for shift := uint(0); shift < 64; shift += 7 {
		if i >= len(b) {
			return 0, i, errors.New("truncated varint")
		}
		c := b[i]
		i++
		v |= uint64(c&0x7F) << shift
		if c < 0x80 {
			return v, i, nil
		}
	}
	return 0, i, errors.New("varint overflow")
}

// fields calls fn for each top-level field; for length-delimited fields data is the payload.
func fields(b []byte, fn func(num int, wire int, v uint64, data []byte) error) error {
	for i := 0; i < len(b); {
		key, n, err := readVarint(b, i)
		if err != nil {
			return err
		}
		i = n
		num, wire := int(key>>3), int(key&7)
		switch wire {
		case 0:
			v, n, err := readVarint(b, i)
			if err != nil {
				return err
			}
			i = n
			if err := fn(num, wire, v, nil); err != nil {
				return err
			}
		case 2:
			l, n, err := readVarint(b, i)
			if err != nil {
				return err
			}
			i = n
			if i+int(l) > len(b) {
				return errors.New("truncated field")
			}
			if err := fn(num, wire, 0, b[i:i+int(l)]); err != nil {
				return err
			}
			i += int(l)
		case 5:
			i += 4
		case 1:
			i += 8
		default:
			return fmt.Errorf("unsupported wire type %d", wire)
		}
	}
	return nil
}

func main() {
	b, err := os.ReadFile(os.Args[1])
	if err != nil { panic(err) }
	err = fields(b, func(num, wire int, v uint64, data []byte) error {
		if wire != 2 || (num != 1 && num != 2) { return nil }
		var id uint64
		_ = fields(data, func(n, w int, val uint64, d []byte) error { if n == 1 && w == 0 { id = val }; return nil })
		kind := "item"
		if num == 2 { kind = "outfit" }
		fmt.Printf("%s %d\n", kind, id)
		return nil
	})
	if err != nil { panic(err) }
}