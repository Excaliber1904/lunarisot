package main

// Byte-exact fixtures from CipSoft's 15.11 files (client\assets, read 2026-10-07): our encoder rebuilds each record
// from its own values and must produce exactly CipSoft's bytes (review M7: a claim of "checked byte by byte" is now a
// test, not a reading of dumps).

import (
	"bytes"
	"encoding/hex"
	"testing"
)

// Morguthis (boss race 84) in 15.11's staticdata
const fixtureMorguthis = "085412094d6f726775746869731a0e08541208080010001800200018002000"

// the full records (hex) live in fixtures_data_test.go
var fixtures = map[string]string{
	"outfit 99":    fixtureLichFull,
	"effect 290":   fixtureEffect290,
	"object 34095": fixtureSoulmantle,
}

type parsedGroup struct {
	fixed, px int
	ids       []int
	durations []int
	loopType  int
	bsq       int
	boxes     []box
}

func parseRecordForTest(t *testing.T, rec []byte) (int, []parsedGroup, []byte, string) {
	fs, err := parseFields(rec)
	if err != nil {
		t.Fatal(err)
	}
	id, _ := firstVarint(fs, 1)
	var groups []parsedGroup
	var flags []byte
	name := ""
	for _, f := range fs {
		switch f.num {
		case 2:
			gf, _ := parseFields(f.data)
			g := parsedGroup{}
			v, _ := firstVarint(gf, 1)
			g.fixed = int(v)
			si, _ := firstData(gf, 3)
			sf, _ := parseFields(si)
			for _, x := range sf {
				switch x.num {
				case 1:
					g.px = int(x.v)
				case 5:
					g.ids = append(g.ids, int(x.v))
				case 6:
					af, _ := parseFields(x.data)
					for _, a := range af {
						if a.num == 4 {
							g.loopType = int(a.v)
						}
						if a.num == 6 {
							pf, _ := parseFields(a.data)
							d, _ := firstVarint(pf, 1)
							g.durations = append(g.durations, int(d))
						}
					}
				case 7:
					g.bsq = int(x.v)
				case 9:
					bf, _ := parseFields(x.data)
					bx, _ := firstVarint(bf, 1)
					by, _ := firstVarint(bf, 2)
					bw, _ := firstVarint(bf, 3)
					bh, _ := firstVarint(bf, 4)
					g.boxes = append(g.boxes, box{int(bx), int(by), int(bw), int(bh)})
				}
			}
			groups = append(groups, g)
		case 3:
			flags = f.data
		case 4:
			name = string(f.data)
		}
	}
	return int(id), groups, flags, name
}

func rebuild(id int, groups []parsedGroup, flags []byte, name string) []byte {
	var w pbw
	w.u(1, uint64(id))
	for _, g := range groups {
		gf := groupFrames{fixed: g.fixed, px: g.px, phases: max(1, len(g.durations)), durations: g.durations, loop: "infinite"}
		if g.loopType == 1 {
			gf.loop = "once"
		}
		w.msg(2, encodeGroupWith(gf, g.ids, g.bsq, g.boxes))
	}
	w.msg(3, flags)
	if name != "" {
		w.str(4, name)
	}
	return w.b
}

func TestRecordsMatchCipSoftByteForByte(t *testing.T) {
	for key, hx := range fixtures {
		rec, err := hex.DecodeString(hx)
		if err != nil {
			t.Fatalf("%s: %v", key, err)
		}
		id, groups, flags, name := parseRecordForTest(t, rec)
		if got := rebuild(id, groups, flags, name); !bytes.Equal(got, rec) {
			t.Errorf("%s: our encoding differs from CipSoft's\n ours %x\n cips %x", key, got, rec)
		}
	}
}

func TestCopiedFlagsAreTheTemplatesOwn(t *testing.T) {
	// the soulmantle copied onto itself: every flag the same, its Market and Cyclopedia already its own id
	rec, _ := hex.DecodeString(fixtures["object 34095"])
	_, _, flags, _ := parseRecordForTest(t, rec)
	s := &objectSpec{Kind: "object", ID: 34095, CopyFlagsFrom: 34095}
	got, err := buildFlags(s, map[int][]byte{34095: flags})
	if err != nil {
		t.Fatal(err)
	}
	if !bytes.Equal(got, flags) {
		t.Fatalf("copied flags differ\n ours %x\n cips %x", got, flags)
	}
}

func TestRaceMatchesCipSoftByteForByte(t *testing.T) {
	want, _ := hex.DecodeString(fixtureMorguthis)
	if got := encodeRace(&raceSpec{ID: 84, Name: "Morguthis", Boss: true}, 84); !bytes.Equal(got, want) {
		t.Fatalf("race encoding differs\n ours %x\n cips %x", got, want)
	}
}
