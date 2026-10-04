package main

import (
	"errors"
	"fmt"
	"strings"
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

// fields walks a protobuf message; returns false if it is not a well-formed message.
func fields(b []byte, fn func(num, wire int, v uint64, data []byte)) bool {
	for i := 0; i < len(b); {
		k, n, err := readVarint(b, i)
		if err != nil {
			return false
		}
		i = n
		num, wire := int(k>>3), int(k&7)
		if num == 0 {
			return false
		}
		switch wire {
		case 0:
			v, n, err := readVarint(b, i)
			if err != nil {
				return false
			}
			i = n
			if fn != nil {
				fn(num, wire, v, nil)
			}
		case 2:
			l, n, err := readVarint(b, i)
			if err != nil || n+int(l) > len(b) {
				return false
			}
			if fn != nil {
				fn(num, wire, 0, b[n:n+int(l)])
			}
			i = n + int(l)
		case 5:
			if i+4 > len(b) {
				return false
			}
			if fn != nil {
				fn(num, wire, uint64(b[i])|uint64(b[i+1])<<8|uint64(b[i+2])<<16|uint64(b[i+3])<<24, nil)
			}
			i += 4
		case 1:
			if i+8 > len(b) {
				return false
			}
			i += 8
		default:
			return false
		}
	}
	return true
}

func printable(b []byte) bool {
	if len(b) == 0 {
		return false
	}
	for _, c := range b {
		if c < 0x20 && c != '\n' && c != '\t' {
			return false
		}
	}
	return true
}

// dump prints a generic protobuf tree (depth-limited, with a cap on repeated entries)
func dump(b []byte, depth int, sb *strings.Builder, maxRep int) {
	counts := map[int]int{}
	fields(b, func(num, wire int, v uint64, data []byte) {
		counts[num]++
		if counts[num] > maxRep {
			if counts[num] == maxRep+1 {
				fmt.Fprintf(sb, "%s%d: ...\n", strings.Repeat("  ", depth), num)
			}
			return
		}
		ind := strings.Repeat("  ", depth)
		switch wire {
		case 0, 5:
			fmt.Fprintf(sb, "%s%d = %d\n", ind, num, v)
		case 2:
			if printable(data) && !fields(data, nil) || (printable(data) && len(data) < 40) {
				fmt.Fprintf(sb, "%s%d = %q\n", ind, num, string(data))
			} else if fields(data, nil) {
				fmt.Fprintf(sb, "%s%d {\n", ind, num)
				dump(data, depth+1, sb, maxRep)
				fmt.Fprintf(sb, "%s}\n", ind)
			} else {
				fmt.Fprintf(sb, "%s%d = bytes[%d]\n", ind, num, len(data))
			}
		}
	})
}
