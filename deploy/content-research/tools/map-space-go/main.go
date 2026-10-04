package main

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
)

const assets = `C:\Users\svega\TibiaOT\client\assets`
const world = `C:\Users\svega\TibiaOT\server\data-otservbr-global\world`

var work = `C:\Users\svega\AppData\Local\Temp\claude\C--Users-svega-TibiaOT\e2fb42fe-7ca5-4649-8011-2b18921a59ab\scratchpad\research\G-work`

func must(err error) {
	if err != nil {
		panic(err)
	}
}

func main() {
	switch os.Args[1] {
	case "datdump":
		m, _ := filepath.Glob(filepath.Join(assets, "map-*.dat"))
		raw, err := os.ReadFile(m[0])
		must(err)
		var sb strings.Builder
		dump(raw, 0, &sb, 5)
		fmt.Print(sb.String())
	case "mmtest":
		mmTest(os.Args[2])
	case "mm":
		mmWorld()
	case "otbm":
		otbmMain()
	case "dat":
		datMain()
	case "cache":
		cacheMain()
	case "analysis":
		analysisMain()
	case "apptest":
		loadApps(map[uint64]bool{4597: true, 4609: true, 622: true, 4515: true, 4664: true})
	}
}
