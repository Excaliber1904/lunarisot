package main

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"strings"
)

type appInfo struct {
	color   uint8 // automap color
	hasMap  bool
	stack   bool // bank/clip/bottom/top: contributes to minimap
	ground  bool
	unpass  bool
}

const automapField = 30

func loadApps(debugIDs map[uint64]bool) map[uint16]appInfo {
	raw, err := os.ReadFile(filepath.Join(assets, "catalog-content.json"))
	must(err)
	var catalog []struct{ Type, File string }
	must(json.Unmarshal(raw, &catalog))
	out := map[uint16]appInfo{}
	for _, e := range catalog {
		if e.Type != "appearances" {
			continue
		}
		app, err := os.ReadFile(filepath.Join(assets, e.File))
		must(err)
		fields(app, func(num, wire int, _ uint64, data []byte) {
			if num != 1 || wire != 2 {
				return
			}
			var id uint64
			var ai appInfo
			var flagsRaw []byte
			fields(data, func(n2, w2 int, v2 uint64, d2 []byte) {
				if n2 == 1 && w2 == 0 {
					id = v2
				}
				if n2 == 3 && w2 == 2 {
					flagsRaw = d2
					fields(d2, func(n3, w3 int, v3 uint64, d3 []byte) {
						switch n3 {
						case 1:
							ai.stack, ai.ground = true, true
						case 2, 3, 4:
							ai.stack = true
						case 13:
							ai.unpass = true
						case automapField:
							ai.hasMap = true
							fields(d3, func(n4, w4 int, v4 uint64, _ []byte) {
								if n4 == 1 {
									ai.color = uint8(v4)
								}
							})
						}
					})
				}
			})
			if debugIDs[id] {
				var sb strings.Builder
				dump(flagsRaw, 1, &sb, 3)
				fmt.Printf("id %d flags:\n%s", id, sb.String())
			}
			out[uint16(id)] = ai
		})
	}
	return out
}
