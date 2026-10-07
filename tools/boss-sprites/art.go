package main

// Art helpers for turning drafts into frames that follow the measured rules of real bosses
// (deploy/content-research/S1-boss-research.md sections 2-3):
//   lean     Tibia's projection: an upright drawing sheared up-left, x' = x - k * (height above the base row),
//            k 0.7 (about 35 degrees, as the citizen, necromancer and werelion sprites measure)
//   outline  CipSoft's 1-pixel outline around the outside of the shape (near-black by default)
//   palette  every drawn pixel to the nearest colour of a palette picture (a locked palette for every frame)
//   check    a frame folder against the rules: size, pixel kinds, colours, outline, light, lean, size drift

import (
	"fmt"
	"image"
	"image/color"
	"math"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

func lean(src *image.NRGBA, k float64, baseRow int) (*image.NRGBA, error) {
	b := src.Bounds()
	if baseRow < 0 {
		for y := b.Dy() - 1; y >= 0 && baseRow < 0; y-- {
			for x := 0; x < b.Dx(); x++ {
				if src.NRGBAAt(x, y).A != 0 {
					baseRow = y
					break
				}
			}
		}
	}
	out := image.NewNRGBA(b)
	for y := 0; y < b.Dy(); y++ {
		shift := int(math.Round(k * float64(baseRow-y)))
		for x := 0; x < b.Dx(); x++ {
			c := src.NRGBAAt(x, y)
			if c.A == 0 {
				continue
			}
			nx := x - shift
			if nx < 0 || nx >= b.Dx() {
				return nil, fmt.Errorf("row %d leaves the canvas after the lean (shift %d): move the drawing right first", y, shift)
			}
			out.SetNRGBA(nx, y, c)
		}
	}
	return out, nil
}

func outlineImg(src *image.NRGBA, c color.NRGBA) *image.NRGBA {
	out := image.NewNRGBA(src.Bounds())
	copy(out.Pix, src.Pix)
	outlineOutside(out, c)
	return out
}

// nearest colour by a weighted RGB distance (red 2, green 4, blue 3: close to how the eye ranks small differences)
func nearest(pal []color.NRGBA, c color.NRGBA) color.NRGBA {
	best, bd := pal[0], math.MaxFloat64
	for _, p := range pal {
		dr, dg, db := float64(p.R)-float64(c.R), float64(p.G)-float64(c.G), float64(p.B)-float64(c.B)
		d := 2*dr*dr + 4*dg*dg + 3*db*db
		if d < bd {
			best, bd = p, d
		}
	}
	return best
}

func paletteOf(img *image.NRGBA) []color.NRGBA {
	seen := map[color.NRGBA]bool{}
	var pal []color.NRGBA
	for y := 0; y < img.Bounds().Dy(); y++ {
		for x := 0; x < img.Bounds().Dx(); x++ {
			c := img.NRGBAAt(x, y)
			if c.A == 0 || seen[c] {
				continue
			}
			seen[c] = true
			pal = append(pal, c)
		}
	}
	return pal
}

func applyPalette(src *image.NRGBA, pal []color.NRGBA) *image.NRGBA {
	out := image.NewNRGBA(src.Bounds())
	for y := 0; y < src.Bounds().Dy(); y++ {
		for x := 0; x < src.Bounds().Dx(); x++ {
			c := src.NRGBAAt(x, y)
			if c.A < 128 {
				continue
			}
			n := nearest(pal, c)
			n.A = 255
			out.SetNRGBA(x, y, n)
		}
	}
	return out
}

type frameStats struct {
	name                 string
	box                  box
	colours              int
	outlineDark          float64 // share of outer edge pixels with no channel above 40
	lightTL, lightBR     float64 // mean luminance of the top-left and bottom-right halves of the drawn area
	leanDeg              float64 // from the top quarter of the figure to the bottom quarter, 0 = upright
	halfAlpha, magentaPx int
}

func lum(c color.NRGBA) float64 { return 0.299*float64(c.R) + 0.587*float64(c.G) + 0.114*float64(c.B) }

func statsOf(name string, img *image.NRGBA) frameStats {
	s := frameStats{name: name, box: opaqueBox(img), colours: len(paletteOf(img))}
	w, h := img.Bounds().Dx(), img.Bounds().Dy()
	op := func(x, y int) bool { return x >= 0 && y >= 0 && x < w && y < h && img.NRGBAAt(x, y).A != 0 }
	var edges, dark int
	var tl, br float64
	var ntl, nbr int
	cx, cy := float64(s.box.x)+float64(s.box.w-1)/2, float64(s.box.y)+float64(s.box.h-1)/2
	rows := map[int][]int{}
	for y := 0; y < h; y++ {
		for x := 0; x < w; x++ {
			c := img.NRGBAAt(x, y)
			if c.A != 0 && c.A != 255 {
				s.halfAlpha++
			}
			if c.A == 0 {
				continue
			}
			if c.R == 255 && c.G == 0 && c.B == 255 {
				s.magentaPx++
			}
			rows[y] = append(rows[y], x)
			if !op(x-1, y) || !op(x+1, y) || !op(x, y-1) || !op(x, y+1) {
				edges++
				if max(c.R, c.G, c.B) <= 40 {
					dark++
				}
			}
			if (float64(x)-cx)+(float64(y)-cy) < 0 {
				tl += lum(c)
				ntl++
			} else {
				br += lum(c)
				nbr++
			}
		}
	}
	if edges > 0 {
		s.outlineDark = float64(dark) / float64(edges)
	}
	if ntl > 0 {
		s.lightTL = tl / float64(ntl)
	}
	if nbr > 0 {
		s.lightBR = br / float64(nbr)
	}
	var ys []int
	for y := range rows {
		ys = append(ys, y)
	}
	sort.Ints(ys)
	if q := len(ys) / 4; q > 0 {
		cent := func(sel []int) (float64, float64) {
			var sx, sy, n float64
			for _, y := range sel {
				for _, x := range rows[y] {
					sx += float64(x)
					sy += float64(y)
					n++
				}
			}
			return sx / n, sy / n
		}
		tx, ty := cent(ys[:q])
		bx, by := cent(ys[len(ys)-q:])
		s.leanDeg = math.Atan2(bx-tx, by-ty) * 180 / math.Pi
	}
	return s
}

// checkFrames: every PNG in a folder, one line each, then the warnings against the real bosses' standard
func checkFrames(dir string) ([]string, int, error) {
	names, err := filepath.Glob(filepath.Join(dir, "*.png"))
	if err != nil {
		return nil, 0, err
	}
	sort.Strings(names)
	var lines []string
	warn := 0
	all := map[color.NRGBA]bool{}
	var boxes []box
	for _, n := range names {
		f, err := os.Open(n)
		if err != nil {
			return nil, 0, err
		}
		img, err := decodeAnyPNG(f)
		f.Close()
		if err != nil {
			return nil, 0, fmt.Errorf("%s: %w", filepath.Base(n), err)
		}
		s := statsOf(filepath.Base(n), img)
		for _, c := range paletteOf(img) {
			all[c] = true
		}
		boxes = append(boxes, s.box)
		var w []string
		if s.halfAlpha > 0 {
			w = append(w, fmt.Sprintf("%d half-transparent pixels", s.halfAlpha))
		}
		if s.magentaPx > 0 {
			w = append(w, fmt.Sprintf("%d magenta pixels", s.magentaPx))
		}
		if s.outlineDark < 0.75 {
			w = append(w, fmt.Sprintf("outline only %.0f%% near-black (real bosses 75-100%%)", s.outlineDark*100))
		}
		if s.lightTL < s.lightBR {
			w = append(w, "darker at the top left than the bottom right (light comes from the top left)")
		}
		warn += len(w)
		line := fmt.Sprintf("%-18s box %2d,%2d %2dx%2d  colours %3d  outline %3.0f%%  light %5.1f / %5.1f  lean %4.0f deg", s.name, s.box.x, s.box.y, s.box.w, s.box.h, s.colours, s.outlineDark*100, s.lightTL, s.lightBR, s.leanDeg)
		if len(w) > 0 {
			line += "  ! " + strings.Join(w, "; ")
		}
		lines = append(lines, line)
	}
	if len(boxes) > 1 {
		minH, maxH := 1<<30, 0
		for _, b := range boxes {
			minH, maxH = min(minH, b.h), max(maxH, b.h)
		}
		lines = append(lines, fmt.Sprintf("all frames: %d colours, height %d-%d px", len(all), minH, maxH))
	}
	return lines, warn, nil
}
