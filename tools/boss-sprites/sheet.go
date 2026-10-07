package main

// CipSoft's sprite sheets (sprites-<sha256>.bmp.lzma), the format both clients read:
//   - a 32-byte header: zero bytes, then 70 0A FA 80 24, then the size of the LZMA part as a 7-bit number;
//   - the LZMA part: properties 5D (lc 3, lp 0, pb 2), a 32 MB dictionary, the compressed size (8 bytes, little
//     endian), then an LZMA1 stream that ends with an end marker;
//   - inside, a 384 x 384 BMP: a 122-byte BITMAPV4 header (BI_BITFIELDS, BGRA masks), rows bottom-up;
//   - only two kinds of pixel: transparent = magenta (255, 0, 255) WITH ALPHA 0, drawn = alpha 255 and never magenta.
//     The Standard Client reads the alpha (an opaque magenta showed as a magenta square, 2026-10-07), OTClient the
//     colour: both must agree.
// Sheet layouts (catalog "spritetype"): 0 = 32 x 32 (144 a sheet), 1 = 32 x 64, 2 = 64 x 32, 3 = 64 x 64 (36 a sheet).

import (
	"bytes"
	"encoding/binary"
	"errors"
	"fmt"
	"image"
	"image/color"
	"io"
	"os"

	"github.com/ulikunitz/xz/lzma"
)

const sheetSize = 384

var cipMagic = []byte{0x70, 0x0A, 0xFA, 0x80, 0x24}

func spriteDims(spriteType int) (w, h int) {
	w, h = 32, 32
	if spriteType == 2 || spriteType == 3 {
		w = 64
	}
	if spriteType == 1 || spriteType == 3 {
		h = 64
	}
	return
}

func bmpHeader() []byte {
	h := make([]byte, 122)
	copy(h[0:], "BM")
	binary.LittleEndian.PutUint32(h[2:], uint32(122+sheetSize*sheetSize*4))
	binary.LittleEndian.PutUint32(h[10:], 122)
	binary.LittleEndian.PutUint32(h[14:], 108)
	binary.LittleEndian.PutUint32(h[18:], sheetSize)
	binary.LittleEndian.PutUint32(h[22:], sheetSize)
	binary.LittleEndian.PutUint16(h[26:], 1)
	binary.LittleEndian.PutUint16(h[28:], 32)
	binary.LittleEndian.PutUint32(h[30:], 3)
	binary.LittleEndian.PutUint32(h[54:], 0x00FF0000)
	binary.LittleEndian.PutUint32(h[58:], 0x0000FF00)
	binary.LittleEndian.PutUint32(h[62:], 0x000000FF)
	binary.LittleEndian.PutUint32(h[66:], 0xFF000000)
	return h
}

// encodeSheet: a 384 x 384 picture (drawn = alpha 255, transparent = alpha 0) -> the file's bytes
func encodeSheet(img *image.NRGBA) ([]byte, error) {
	if img.Bounds().Dx() != sheetSize || img.Bounds().Dy() != sheetSize {
		return nil, errors.New("a sheet must be 384 x 384")
	}
	raw := bmpHeader()
	for y := sheetSize - 1; y >= 0; y-- {
		for x := 0; x < sheetSize; x++ {
			c := img.NRGBAAt(x, y)
			switch {
			case c.A == 0:
				raw = append(raw, 0xFF, 0x00, 0xFF, 0x00)
			case c.A == 255 && !(c.R == 255 && c.G == 0 && c.B == 255):
				raw = append(raw, c.B, c.G, c.R, 0xFF)
			default:
				return nil, fmt.Errorf("pixel %d,%d (%v): only fully drawn or fully transparent pixels, never magenta", x, y, c)
			}
		}
	}
	return wrapCIP(raw)
}

// wrapCIP: CipSoft's container around a BMP (LZMA with an end marker, the compressed size, the 32-byte header)
func wrapCIP(raw []byte) ([]byte, error) {
	var buf bytes.Buffer
	w, err := lzma.WriterConfig{Properties: &lzma.Properties{LC: 3, LP: 0, PB: 2}, DictCap: 1 << 25, EOSMarker: true}.NewWriter(&buf)
	if err != nil {
		return nil, err
	}
	if _, err := w.Write(raw); err != nil {
		return nil, err
	}
	if err := w.Close(); err != nil {
		return nil, err
	}
	classic := buf.Bytes() // 13-byte classic header (properties, dictionary, size -1), then the stream
	stream := classic[13:]
	var lz bytes.Buffer
	lz.Write(classic[:5])
	var size [8]byte
	binary.LittleEndian.PutUint64(size[:], uint64(len(stream)))
	lz.Write(size[:])
	lz.Write(stream)
	var vi pbw
	vi.varint(uint64(lz.Len()))
	hdr := make([]byte, 32-len(cipMagic)-len(vi.b))
	hdr = append(hdr, cipMagic...)
	hdr = append(hdr, vi.b...)
	return append(hdr, lz.Bytes()...), nil
}

// decodeSheet reads a sheet as the clients do and checks CipSoft's pixel rule (strict: our own sheets must pass it;
// with strict false, CipSoft's own sheets are read the same way without failing on an odd pixel)
func decodeSheet(b []byte, strict bool) (*image.NRGBA, error) {
	i := 0
	for i < len(b) && b[i] == 0 {
		i++
	}
	if i+5 > len(b) || !bytes.Equal(b[i:i+5], cipMagic) {
		return nil, errors.New("not a CipSoft sprite sheet (magic bytes)")
	}
	i += 5
	for i < len(b) && b[i]&0x80 != 0 {
		i++
	}
	i++
	if strict && i != 32 {
		return nil, fmt.Errorf("the CIP header is %d bytes, not 32", i)
	}
	if i+13 > len(b) {
		return nil, errors.New("truncated LZMA header")
	}
	hdr := make([]byte, 13)
	copy(hdr, b[i:i+5])
	binary.LittleEndian.PutUint64(hdr[5:], ^uint64(0))
	r, err := lzma.NewReader(io.MultiReader(bytes.NewReader(hdr), bytes.NewReader(b[i+13:])))
	if err != nil {
		return nil, err
	}
	raw, err := io.ReadAll(r)
	if err != nil {
		return nil, fmt.Errorf("LZMA: %w (an end marker is required)", err)
	}
	if len(raw) < 54 || raw[0] != 'B' || raw[1] != 'M' {
		return nil, errors.New("not a BMP inside")
	}
	off := int(binary.LittleEndian.Uint32(raw[10:]))
	w := int(int32(binary.LittleEndian.Uint32(raw[18:])))
	h := int(int32(binary.LittleEndian.Uint32(raw[22:])))
	bpp := int(binary.LittleEndian.Uint16(raw[28:]))
	if w != sheetSize || (h != sheetSize && h != -sheetSize) || bpp != 32 || off+sheetSize*sheetSize*4 > len(raw) {
		return nil, fmt.Errorf("unexpected BMP: %dx%d, %d bpp, data at %d of %d bytes", w, h, bpp, off, len(raw))
	}
	if strict && (off != 122 || h != sheetSize || len(raw) != 122+sheetSize*sheetSize*4) {
		return nil, fmt.Errorf("BMP layout differs from CipSoft's (offset %d, height %d, %d bytes)", off, h, len(raw))
	}
	img := image.NewNRGBA(image.Rect(0, 0, sheetSize, sheetSize))
	for y := 0; y < sheetSize; y++ {
		sy := sheetSize - 1 - y
		if h < 0 {
			sy = y
		}
		row := off + sy*sheetSize*4
		for x := 0; x < sheetSize; x++ {
			p := raw[row+x*4 : row+x*4+4]
			magenta := p[2] == 255 && p[1] == 0 && p[0] == 255
			if strict && (magenta != (p[3] == 0) || (p[3] != 0 && p[3] != 255)) {
				return nil, fmt.Errorf("pixel %d,%d: bytes %x are neither CipSoft's transparent pixel nor an opaque one", x, y, p)
			}
			if magenta || p[3] == 0 {
				continue
			}
			img.SetNRGBA(x, y, color.NRGBA{p[2], p[1], p[0], 255})
		}
	}
	return img, nil
}

func readSheetFile(path string, strict bool) (*image.NRGBA, error) {
	b, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}
	return decodeSheet(b, strict)
}

// a frame waiting for a sprite id
type frameRef struct {
	img  *image.NRGBA
	size int // 32 or 64
}

type builtSheet struct {
	spriteType  int
	first, last int
	img         *image.NRGBA
	file        string
	data        []byte
}

// packFrames gives each frame a sprite id from next on, in order, filling 64 x 64 sheets and 32 x 32 sheets
// separately (CipSoft's sheets hold one size each). Returns the ids in frame order and the sheets.
func packFrames(frames []frameRef, next int) ([]int, []builtSheet, int) {
	ids := make([]int, len(frames))
	var sheets []builtSheet
	for _, size := range []int{64, 32} {
		var idx []int
		for i, f := range frames {
			if f.size == size {
				idx = append(idx, i)
			}
		}
		st := 0
		if size == 64 {
			st = 3
		}
		per := (sheetSize / size) * (sheetSize / size)
		for k := 0; k < len(idx); k += per {
			n := min(per, len(idx)-k)
			img := image.NewNRGBA(image.Rect(0, 0, sheetSize, sheetSize))
			for j := 0; j < n; j++ {
				f := frames[idx[k+j]]
				col, row := j%(sheetSize/size), j/(sheetSize/size)
				for y := 0; y < size; y++ {
					for x := 0; x < size; x++ {
						img.SetNRGBA(col*size+x, row*size+y, f.img.NRGBAAt(x, y))
					}
				}
				ids[idx[k+j]] = next + j
			}
			// CipSoft's last sheet of a run lists only the ids it holds
			sheets = append(sheets, builtSheet{spriteType: st, first: next, last: next + n - 1, img: img})
			next += n
		}
	}
	return ids, sheets, next
}
