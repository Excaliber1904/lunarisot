package main

// Protobuf, just enough of the 15.11 client's appearances.proto and staticdata.proto (proto2), written the way
// CipSoft's own files are: fields in ascending order, repeated numbers unpacked, explicit zeros where CipSoft writes
// them. Field numbers: OTClient's src/protobuf/appearances.proto and staticdata.proto (MIT).

import (
	"errors"
	"fmt"
)

type pbw struct{ b []byte }

func (w *pbw) varint(v uint64) {
	for v >= 0x80 {
		w.b = append(w.b, byte(v)|0x80)
		v >>= 7
	}
	w.b = append(w.b, byte(v))
}

func (w *pbw) key(num, wire int)   { w.varint(uint64(num<<3 | wire)) }
func (w *pbw) u(num int, v uint64) { w.key(num, 0); w.varint(v) }
func (w *pbw) msg(num int, d []byte) {
	w.key(num, 2)
	w.varint(uint64(len(d)))
	w.b = append(w.b, d...)
}
func (w *pbw) str(num int, s string) { w.msg(num, []byte(s)) }
func (w *pbw) raw(d []byte)          { w.b = append(w.b, d...) }
func (w *pbw) boolean(num int, v bool) {
	x := uint64(0)
	if v {
		x = 1
	}
	w.u(num, x)
}

// field: one protobuf field as read, with its exact bytes (key and value) so it can be written back unchanged
type field struct {
	num, wire int
	v         uint64 // varint value (wire 0)
	data      []byte // payload (wire 2)
	raw       []byte // the whole field as it was in the file
}

func readVarint(b []byte, i int) (uint64, int, error) {
	var v uint64
	for s := uint(0); s < 64; s += 7 {
		if i >= len(b) {
			return 0, i, errors.New("truncated varint")
		}
		c := b[i]
		i++
		v |= uint64(c&0x7F) << s
		if c < 0x80 {
			return v, i, nil
		}
	}
	return 0, i, errors.New("varint overflow")
}

func parseFields(b []byte) ([]field, error) {
	var out []field
	for i := 0; i < len(b); {
		start := i
		k, n, err := readVarint(b, i)
		if err != nil {
			return nil, err
		}
		i = n
		f := field{num: int(k >> 3), wire: int(k & 7)}
		switch f.wire {
		case 0:
			if f.v, i, err = readVarint(b, i); err != nil {
				return nil, err
			}
		case 2:
			l, n, err := readVarint(b, i)
			if err != nil {
				return nil, err
			}
			if n+int(l) > len(b) || int(l) < 0 {
				return nil, errors.New("truncated field")
			}
			f.data = b[n : n+int(l)]
			i = n + int(l)
		case 5:
			i += 4
		case 1:
			i += 8
		default:
			return nil, fmt.Errorf("unsupported wire type %d at byte %d", f.wire, start)
		}
		if i > len(b) {
			return nil, errors.New("truncated field")
		}
		f.raw = b[start:i]
		out = append(out, f)
	}
	return out, nil
}

func firstVarint(fs []field, num int) (uint64, bool) {
	for _, f := range fs {
		if f.num == num && f.wire == 0 {
			return f.v, true
		}
	}
	return 0, false
}

func firstData(fs []field, num int) ([]byte, bool) {
	for _, f := range fs {
		if f.num == num && f.wire == 2 {
			return f.data, true
		}
	}
	return nil, false
}

// recordID: the id (field 1) of an Appearance or a staticdata Creature
func recordID(rec []byte) (int, error) {
	fs, err := parseFields(rec)
	if err != nil {
		return 0, err
	}
	v, ok := firstVarint(fs, 1)
	if !ok {
		return 0, errors.New("record without an id")
	}
	return int(v), nil
}
