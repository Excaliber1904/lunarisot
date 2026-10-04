package main

import (
	"image"
	"image/color"
	"image/png"
	"os"
	"path/filepath"
)

func palRGB(i uint8) color.RGBA {
	if i >= 216 {
		return color.RGBA{60, 60, 60, 255}
	}
	return color.RGBA{uint8(int(i)/36%6*51), uint8(int(i)/6%6*51), uint8(int(i)%6*51), 255}
}

func rgbToPal(c color.RGBA) uint8 {
	r := (int(c.R) + 25) / 51
	g := (int(c.G) + 25) / 51
	b := (int(c.B) + 25) / 51
	return uint8(r*36 + g*6 + b)
}

func savePNG(img image.Image, name string) {
	f, err := os.Create(filepath.Join(work, name))
	must(err)
	must(png.Encode(f, img))
	f.Close()
}

func rect(img *image.RGBA, x0, y0, x1, y1 int, c color.RGBA, th int) {
	for t := 0; t < th; t++ {
		for x := x0 - t; x <= x1+t; x++ {
			img.SetRGBA(x, y0-t, c)
			img.SetRGBA(x, y1+t, c)
		}
		for y := y0 - t; y <= y1+t; y++ {
			img.SetRGBA(x0-t, y, c)
			img.SetRGBA(x1+t, y, c)
		}
	}
}

func cross(img *image.RGBA, x, y, r int, c color.RGBA) {
	for d := -r; d <= r; d++ {
		for t := -1; t <= 1; t++ {
			img.SetRGBA(x+d, y+t, c)
			img.SetRGBA(x+t, y+d, c)
		}
	}
}

// tiny 3x5 font for digits and a few letters
var glyphs = map[rune][5]string{
	'0': {"###", "#.#", "#.#", "#.#", "###"}, '1': {".#.", "##.", ".#.", ".#.", "###"},
	'2': {"###", "..#", "###", "#..", "###"}, '3': {"###", "..#", "###", "..#", "###"},
	'4': {"#.#", "#.#", "###", "..#", "..#"}, '5': {"###", "#..", "###", "..#", "###"},
	'6': {"###", "#..", "###", "#.#", "###"}, '7': {"###", "..#", "..#", "..#", "..#"},
	'8': {"###", "#.#", "###", "#.#", "###"}, '9': {"###", "#.#", "###", "..#", "###"},
	'I': {"###", ".#.", ".#.", ".#.", "###"}, 'U': {"#.#", "#.#", "#.#", "#.#", "###"},
	'x': {"...", "#.#", ".#.", "#.#", "..."}, 'y': {"#.#", "#.#", ".#.", ".#.", ".#."},
	',': {"...", "...", "...", ".#.", "#.."}, '-': {"...", "...", "###", "...", "..."},
	'E': {"###", "#..", "##.", "#..", "###"}, 'S': {"###", "#..", "###", "..#", "###"},
	'T': {"###", ".#.", ".#.", ".#.", ".#."}, 'G': {"###", "#..", "#.#", "#.#", "###"},
}

func text(img *image.RGBA, x, y int, s string, scale int, c color.RGBA) {
	for _, ch := range s {
		g, ok := glyphs[ch]
		if ok {
			for gy := 0; gy < 5; gy++ {
				for gx := 0; gx < 3; gx++ {
					if g[gy][gx] == '#' {
						for sy := 0; sy < scale; sy++ {
							for sx := 0; sx < scale; sx++ {
								img.SetRGBA(x+gx*scale+sx, y+gy*scale+sy, c)
							}
						}
					}
				}
			}
		}
		x += 4 * scale
	}
}

func half(src *image.RGBA) *image.RGBA {
	b := src.Bounds()
	dst := image.NewRGBA(image.Rect(0, 0, b.Dx()/2, b.Dy()/2))
	for y := 0; y < b.Dy()/2; y++ {
		for x := 0; x < b.Dx()/2; x++ {
			var r, g, bl int
			for dy := 0; dy < 2; dy++ {
				for dx := 0; dx < 2; dx++ {
					c := src.RGBAAt(2*x+dx, 2*y+dy)
					r += int(c.R)
					g += int(c.G)
					bl += int(c.B)
				}
			}
			dst.SetRGBA(x, y, color.RGBA{uint8(r / 4), uint8(g / 4), uint8(bl / 4), 255})
		}
	}
	return dst
}
