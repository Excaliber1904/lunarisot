package main

// Art helpers for turning drafts into frames that follow the measured rules of real bosses
// (deploy/content-research/S1-boss-research.md sections 2-3):
//   lean     Tibia's projection: an upright drawing sheared up-left, x' = x - k * (height above the base row),
//            k 0.7 (about 35 degrees, as the citizen, necromancer and werelion sprites measure)
//   outline  CipSoft's 1-pixel outline around the outside of the shape (near-black by default)
//   palette  every drawn pixel to the nearest colour of a palette picture (a locked palette for every frame)
//   check    a frame folder against the rules: size, pixel kinds, colours, outline, light, lean, size drift, and
//            (S1d, art_quality.go) how cleanly each direction is drawn

import (
	"fmt"
	"image"
	"image/color"
	"math"
	"os"
	"path/filepath"
	"regexp"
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
	imgs := map[string]*image.NRGBA{}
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
		imgs[filepath.Base(n)] = img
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
	ol, ow := outfitChecks(imgs)
	ql, qw := qualityChecks(imgs) // S1d: how cleanly each direction is drawn, against CipSoft's drawn bosses
	return append(append(lines, ol...), ql...), warn + ow + qw, nil
}

var outfitFrameName = regexp.MustCompile(`^(idle|walk)-([nesw])-(\d+)\.png$`)

// massAndBase: the opaque pixel count, and the x range of the lowest 6 drawn rows (where the figure stands)
func massAndBase(img *image.NRGBA) (n, bx0, bx1 int) {
	w, h := img.Bounds().Dx(), img.Bounds().Dy()
	bottom := -1
	for y := 0; y < h; y++ {
		for x := 0; x < w; x++ {
			if img.NRGBAAt(x, y).A != 0 {
				n++
				bottom = y
			}
		}
	}
	bx0, bx1 = w, -1
	for y := max(0, bottom-5); y <= bottom && bottom >= 0; y++ {
		for x := 0; x < w; x++ {
			if img.NRGBAAt(x, y).A != 0 {
				bx0, bx1 = min(bx0, x), max(bx1, x)
			}
		}
	}
	return n, bx0, bx1
}

// stepChange: the share (0-100) of the pixels drawn in either frame that differ between them
func stepChange(a, b *image.NRGBA) int {
	changed, total := 0, 0
	for y := 0; y < a.Bounds().Dy(); y++ {
		for x := 0; x < a.Bounds().Dx(); x++ {
			ca, cb := a.NRGBAAt(x, y), b.NRGBAAt(x, y)
			if ca.A == 0 && cb.A == 0 {
				continue
			}
			total++
			if ca != cb {
				changed++
			}
		}
	}
	if total == 0 {
		return 0
	}
	return (100*changed + total/2) / total
}

// outfitChecks: for an outfit's frames (idle-/walk-<n|e|s|w>-<phase>.png), per direction: where the base stands, the
// mass, the walk's step changes, with warnings against the measured standard (S1b, 2026-10-07, lesson L37: Antirra's
// first set passed every per-frame check and failed an independent art review on exactly these three):
//   - an upright figure stands on its own square (x 32-63 of a 64 x 64 frame; the lich's base x 39-60): a base from
//     x 30 or further left reaches into the next square (a beast that lies over 2 x 2 squares may ignore it);
//   - the directions keep one size: the smallest direction's mean mass under 80% of the largest's shrinks it on turning
//     (real sets 0-17%);
//   - a walk steps evenly: a step under 10% is a pause, a step over 3 times the smallest a lurch (the lich 38-54%).
func outfitChecks(imgs map[string]*image.NRGBA) ([]string, int) {
	type dirData struct {
		mass, frames, bx0, bx1 int
		big                    bool
		walk                   map[int]*image.NRGBA
	}
	dirs := map[string]*dirData{}
	for name, img := range imgs {
		m := outfitFrameName.FindStringSubmatch(name)
		if m == nil {
			continue
		}
		d := dirs[m[2]]
		if d == nil {
			d = &dirData{bx0: 1 << 30, bx1: -1, walk: map[int]*image.NRGBA{}}
			dirs[m[2]] = d
		}
		n, x0, x1 := massAndBase(img)
		d.mass += n
		d.frames++
		if x1 >= 0 {
			d.bx0, d.bx1 = min(d.bx0, x0), max(d.bx1, x1)
		}
		d.big = d.big || img.Bounds().Dx() == 64
		if m[1] == "walk" {
			var p int
			fmt.Sscanf(m[3], "%d", &p)
			d.walk[p] = img
		}
	}
	var lines []string
	warn := 0
	minMean, maxMean, minDir, maxDir := 1<<30, 0, "", ""
	for _, dn := range dirNames {
		d := dirs[dn]
		if d == nil {
			continue
		}
		mean := d.mass / d.frames
		if mean < minMean {
			minMean, minDir = mean, dn
		}
		if mean > maxMean {
			maxMean, maxDir = mean, dn
		}
		line := fmt.Sprintf("outfit %s: base x %d-%d, %d px a frame", dn, d.bx0, d.bx1, mean)
		var w []string
		if d.big && d.bx1 >= 0 && d.bx0 <= 30 {
			w = append(w, fmt.Sprintf("the base reaches into the next square (from x %d; an upright boss stands on its own square, x 32-63, the lich x 39-60)", d.bx0))
		}
		if n := len(d.walk); n >= 4 {
			lo, hi, ok := 101, -1, true
			for p := 0; p < n; p++ {
				a, b := d.walk[p], d.walk[(p+1)%n]
				if a == nil || b == nil || a.Bounds() != b.Bounds() {
					ok = false
					break
				}
				c := stepChange(a, b)
				lo, hi = min(lo, c), max(hi, c)
			}
			if ok {
				line += fmt.Sprintf(", walk steps %d-%d%%", lo, hi)
				if lo < 10 || hi > 3*lo {
					w = append(w, fmt.Sprintf("the walk pauses or lurches (steps %d-%d%%; the lich 38-54%%)", lo, hi))
				}
			}
		}
		warn += len(w)
		if len(w) > 0 {
			line += "  ! " + strings.Join(w, "; ")
		}
		lines = append(lines, line)
	}
	if len(dirs) > 1 && maxMean > 0 && minMean*5 < maxMean*4 {
		warn++
		lines = append(lines, fmt.Sprintf("outfit: %s has %d px a frame, %s %d: it shrinks when it turns (under 80%%; real sets lose 0-17%%)  !", minDir, minMean, maxDir, maxMean))
	}
	return lines, warn
}
