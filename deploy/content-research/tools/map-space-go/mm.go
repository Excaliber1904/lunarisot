package main

import (
	"bytes"
	"encoding/binary"
	"fmt"
	"image"
	"image/color"
	"image/png"
	"io"
	"os"
	"path/filepath"
	"strconv"
	"strings"

	"github.com/ulikunitz/xz/lzma"
)

// decodeCip decodes a CipSoft .bmp.lzma file: [0x00 pad][70 0A FA 80 xx][7-bit varint size][props 1][dict 4][csize 8][raw lzma]
func decodeCip(raw []byte) ([]byte, error) {
	p := 0
	for p < len(raw) && raw[p] == 0 {
		p++
	}
	p += 5
	for raw[p]&0x80 != 0 {
		p++
	}
	p++
	// build a classic .lzma header with unknown size
	hdr := make([]byte, 13)
	copy(hdr, raw[p:p+5])
	for i := 5; i < 13; i++ {
		hdr[i] = 0xFF
	}
	body := raw[p+13:]
	r, err := lzma.NewReader(io.MultiReader(bytes.NewReader(hdr), bytes.NewReader(body)))
	if err != nil {
		return nil, err
	}
	out, err := io.ReadAll(r)
	if err != nil && len(out) == 0 {
		return nil, err
	}
	return out, nil
}

type bmpInfo struct {
	w, h, bpp, off int
	topDown       bool
	pal           []color.RGBA
}

func parseBMP(b []byte) (bmpInfo, error) {
	if len(b) < 54 || b[0] != 'B' || b[1] != 'M' {
		return bmpInfo{}, fmt.Errorf("not a bmp (%d bytes)", len(b))
	}
	off := int(binary.LittleEndian.Uint32(b[10:]))
	hs := int(binary.LittleEndian.Uint32(b[14:]))
	w := int(int32(binary.LittleEndian.Uint32(b[18:])))
	h := int(int32(binary.LittleEndian.Uint32(b[22:])))
	bpp := int(binary.LittleEndian.Uint16(b[28:]))
	bi := bmpInfo{w: w, h: h, bpp: bpp, off: off}
	if h < 0 {
		bi.h = -h
		bi.topDown = true
	}
	if bpp <= 8 {
		n := (off - 14 - hs) / 4
		for i := 0; i < n; i++ {
			q := 14 + hs + i*4
			bi.pal = append(bi.pal, color.RGBA{b[q+2], b[q+1], b[q], 255})
		}
	}
	return bi, nil
}

// pixel returns RGB at x,y (top-left origin)
func (bi bmpInfo) pixel(b []byte, x, y int) color.RGBA {
	row := y
	if !bi.topDown {
		row = bi.h - 1 - y
	}
	stride := ((bi.w*bi.bpp + 31) / 32) * 4
	q := bi.off + row*stride
	switch bi.bpp {
	case 8:
		return bi.pal[b[q+x]]
	case 24:
		q += x * 3
		return color.RGBA{b[q+2], b[q+1], b[q], 255}
	case 32:
		q += x * 4
		return color.RGBA{b[q+2], b[q+1], b[q], b[q+3]}
	}
	return color.RGBA{}
}

func mmTest(name string) {
	m, _ := filepath.Glob(filepath.Join(assets, name+"*"))
	raw, err := os.ReadFile(m[0])
	must(err)
	out, err := decodeCip(raw)
	must(err)
	bi, err := parseBMP(out)
	must(err)
	fmt.Printf("%s: decoded %d bytes, bmp %dx%d bpp=%d off=%d topdown=%v pal=%d filesize=%d\n", filepath.Base(m[0]), len(out), bi.w, bi.h, bi.bpp, bi.off, bi.topDown, len(bi.pal), binary.LittleEndian.Uint32(out[2:]))
	img := image.NewRGBA(image.Rect(0, 0, bi.w, bi.h))
	hist := map[color.RGBA]int{}
	for y := 0; y < bi.h; y++ {
		for x := 0; x < bi.w; x++ {
			c := bi.pixel(out, x, y)
			hist[c]++
			img.Set(x, y, c)
		}
	}
	f, _ := os.Create(filepath.Join(work, "mm-"+name+".png"))
	png.Encode(f, img)
	f.Close()
	fmt.Printf("colors: %d\n", len(hist))
	for c, n := range hist {
		if n > bi.w*bi.h/100 {
			fmt.Printf("  %v %d\n", c, n)
		}
	}
}

type mmFile struct {
	scale, bx, by, z int
	path             string
}

func listMM() []mmFile {
	m, _ := filepath.Glob(filepath.Join(assets, "minimap-*.bmp.lzma"))
	var out []mmFile
	for _, p := range m {
		parts := strings.Split(filepath.Base(p), "-")
		s, _ := strconv.Atoi(parts[1])
		x, _ := strconv.Atoi(parts[2])
		y, _ := strconv.Atoi(parts[3])
		z, _ := strconv.Atoi(parts[4])
		out = append(out, mmFile{s, x, y, z, p})
	}
	return out
}
