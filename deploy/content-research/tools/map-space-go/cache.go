package main

import (
	"fmt"
	"image/png"
	"os"
	"path/filepath"
	"strings"
)

// compare the Standard Client's explored-minimap cache (client\minimap\Minimap_Color_X_Y_Z.png)
// with our map and CipSoft's static minimap
func cacheMain() {
	w := loadWorld()
	loadCip(w)
	files, _ := filepath.Glob(`C:\Users\svega\TibiaOT\client\minimap\Minimap_Color_*.png`)
	var tot, opaque, matchOurs, matchCip, diffCip, diffCipMatchOurs, notOurs int
	for _, f := range files {
		var X, Y, Z int
		fmt.Sscanf(strings.TrimSuffix(filepath.Base(f), ".png"), "Minimap_Color_%d_%d_%d", &X, &Y, &Z)
		fh, err := os.Open(f)
		must(err)
		img, err := png.Decode(fh)
		fh.Close()
		must(err)
		b := img.Bounds()
		n := 0
		for y := 0; y < b.Dy(); y++ {
			for x := 0; x < b.Dx(); x++ {
				tot++
				r, g, bl, a := img.At(x, y).RGBA()
				if a == 0 || (r == 0 && g == 0 && bl == 0) {
					continue
				}
				opaque++
				n++
				p := uint8(int(r>>8+25)/51*36 + int(g>>8+25)/51*6 + int(bl>>8+25)/51)
				wx, wy := X+x, Y+y
				if !inW(wx, wy) || Z > 7 {
					if Z > 7 && inW(wx, wy) && w.mask[idx(wx, wy)]&(1<<Z) == 0 {
						notOurs++
					}
					continue
				}
				j := idx(wx, wy)
				ours := w.col[Z][j]
				cip := w.cip[Z][j]
				if ours == p {
					matchOurs++
				}
				if cip == p {
					matchCip++
				}
				if ours != cip && ours < 216 && cip != cipNone {
					diffCip++
					if ours == p {
						diffCipMatchOurs++
					}
				}
			}
		}
		_ = n
	}
	fmt.Printf("cache files %d, pixels %d, explored(opaque) %d\n", len(files), tot, opaque)
	fmt.Printf("floors 0-7: explored pixels equal to OUR colour %d, equal to CipSoft static colour %d\n", matchOurs, matchCip)
	fmt.Printf("where ours != CipSoft: %d explored pixels, of which match OURS %d\n", diffCip, diffCipMatchOurs)
	fmt.Printf("floors 8-15 explored pixels where our map has no tile: %d\n", notOurs)
	// size of one file
	if len(files) > 0 {
		fh, _ := os.Open(files[0])
		img, _ := png.Decode(fh)
		fh.Close()
		fmt.Printf("file size px: %v\n", img.Bounds())
	}
}
