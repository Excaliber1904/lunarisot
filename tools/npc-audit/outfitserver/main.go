// outfitserver: draws outfits and objects from the 15.11 client's own files (exactly what LunarisOT's players see) and
// matches them pixel by pixel against TibiaWiki's NPC sprites. NPC looks follow-up chat, 2026-10-05 (owner rule
// 2026-10-04: every look we cannot verify is researched to the most accurate version; deploy/NPC-LOOKS-AUDIT.md). It
// replaces the outfit renders of outfit-images.ots.me for the hard cases: every outfit id of the client (NPC-only and
// creature ones too), every direction, both frame groups (standing/idle and walking) and every animation phase (most
// TibiaWiki NPC GIFs show the 8-phase walk, some an idle animation), with the outfit's own colour masks for an exact
// colour fit per part.
//
// Nothing is downloaded: the browser pane reads TibiaWiki (web/index.html, window.LB) and posts the decoded frames
// here, where they stay in memory only.
//
// Build (never downloads; the exe stays out of git):
//
//	cd tools\npc-audit\outfitserver
//	$env:GOPROXY='off'; $env:GOTOOLCHAIN='local'; $env:GOFLAGS='-mod=mod'
//	..\..\go\bin\go.exe build -o ..\..\npc-audit-bin\outfitserver.exe .
//
// Run: tools\npc-audit-bin\outfitserver.exe [-assets client\assets] [-addr 127.0.0.1:7390] [-web tools\npc-audit\outfitserver\web]
//
// API (GET unless noted, JSON answers). dir: 0 north, 1 east, 2 south, 3 west. group: 0 standing/idle, 1 walking.
//
//	/                       the helper page: window.LB finds TibiaWiki's files and posts their frames here
//	POST /api/wiki          {"key", "frames": [{"w", "h", "rgba": base64}], "durs": [ms]} -> kept in memory
//	/api/wikis              what is in memory
//	/api/info?kind=outfit&id=N                   frame groups (patterns, layers, phases, sprite size)
//	/api/render.png?kind=&id=&addons=&head=&body=&legs=&feet=&dir=&group=&phase=&scale=&trim=1
//	/api/wiki.png?key=&frame=&scale=&trim=1&unknown=1 (unknown = the name and its outline in magenta)
//	/api/compare.png?key=&frame=&id=&addons=&head=..&dir=&group=&phase=&scale=  TibiaWiki | ours | difference
//	/api/eval?key=&kind=&id=&addons=&head=&body=&legs=&feet=[&dir=&group=]  a look against every TibiaWiki frame
//	/api/fit?key=&kind=&id=&addons=[&dir=&group=][&head=..] best colour per part (changed only with error <= 5 over
//	                        >= 10 pixels, else the given colour stays), then the look against every frame
//	/api/search?key=&kind=outfit|object&ids=all|a-b,c&top=30  shape ranking (overlap) over the ids
//	/api/status             the outfit index (built at startup for /api/search)
//	/api/wikicmp?key=&ref=  one TibiaWiki picture against another (an NPC's old sprite against a creature's old one)
//	eval and fit take anydir=1: each TibiaWiki frame may be any direction and group (GIFs that turn, e.g. mounts)
//
// Exact (the audit's rule): overlap >= 0.95 and the whole sprite within 5 of TibiaWiki's colours on average.
package main

import (
	"bytes"
	"encoding/base64"
	"encoding/binary"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"hash/fnv"
	"image"
	"image/color"
	"image/png"
	"io"
	"log"
	"math"
	"math/bits"
	"net/http"
	"os"
	"path/filepath"
	"runtime"
	"sort"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"github.com/ulikunitz/xz/lzma"
)

// ---- protobuf (just enough of appearances.proto; from tools/creatureimages) ----

func readVarint(b []byte, i int) (uint64, int, error) {
	var v uint64
	for shift := uint(0); shift < 64; shift += 7 {
		if i >= len(b) {
			return 0, i, errors.New("truncated varint")
		}
		c := b[i]
		i++
		v |= uint64(c&0x7F) << shift
		if c < 0x80 {
			return v, i, nil
		}
	}
	return 0, i, errors.New("varint overflow")
}

func fields(b []byte, fn func(num int, wire int, v uint64, data []byte) error) error {
	for i := 0; i < len(b); {
		key, n, err := readVarint(b, i)
		if err != nil {
			return err
		}
		i = n
		num, wire := int(key>>3), int(key&7)
		switch wire {
		case 0:
			v, n, err := readVarint(b, i)
			if err != nil {
				return err
			}
			i = n
			if err := fn(num, wire, v, nil); err != nil {
				return err
			}
		case 2:
			l, n, err := readVarint(b, i)
			if err != nil {
				return err
			}
			i = n
			if i+int(l) > len(b) {
				return errors.New("truncated field")
			}
			if err := fn(num, wire, 0, b[i:i+int(l)]); err != nil {
				return err
			}
			i += int(l)
		case 5:
			i += 4
		case 1:
			i += 8
		default:
			return fmt.Errorf("unsupported wire type %d", wire)
		}
	}
	return nil
}

type spriteInfo struct {
	px, py, pz, layers int
	sprites            []int
	durations          []int // ms per animation phase
}

func (s spriteInfo) phases() int {
	if len(s.durations) == 0 {
		return 1
	}
	return len(s.durations)
}

func parseSpriteInfo(b []byte) spriteInfo {
	s := spriteInfo{px: 1, py: 1, pz: 1, layers: 1}
	_ = fields(b, func(num, wire int, v uint64, data []byte) error {
		switch num {
		case 1:
			s.px = int(v)
		case 2:
			s.py = int(v)
		case 3:
			s.pz = int(v)
		case 4:
			s.layers = int(v)
		case 5:
			if wire == 0 {
				s.sprites = append(s.sprites, int(v))
			} else {
				for i := 0; i < len(data); {
					x, n, err := readVarint(data, i)
					if err != nil {
						break
					}
					s.sprites = append(s.sprites, int(x))
					i = n
				}
			}
		case 6: // animation
			_ = fields(data, func(anum, awire int, _ uint64, adata []byte) error {
				if anum == 6 && awire == 2 { // sprite_phase
					d := 100
					_ = fields(adata, func(pnum, _ int, pv uint64, _ []byte) error {
						if pnum == 1 {
							d = int(pv)
						}
						return nil
					})
					s.durations = append(s.durations, d)
				}
				return nil
			})
		}
		return nil
	})
	for _, p := range []*int{&s.px, &s.py, &s.pz, &s.layers} {
		if *p < 1 {
			*p = 1
		}
	}
	return s
}

type appearance struct {
	id     int
	groups map[int]spriteInfo // 0 idle, 1 moving, 2 an object's only group
}

func parseAppearance(b []byte) appearance {
	a := appearance{groups: map[int]spriteInfo{}}
	_ = fields(b, func(num, wire int, v uint64, data []byte) error {
		switch {
		case num == 1 && wire == 0:
			a.id = int(v)
		case num == 2 && wire == 2:
			group := 0
			var info spriteInfo
			found := false
			_ = fields(data, func(fnum, fwire int, fv uint64, fdata []byte) error {
				if fnum == 1 && fwire == 0 {
					group = int(fv)
				}
				if fnum == 3 && fwire == 2 {
					info = parseSpriteInfo(fdata)
					found = true
				}
				return nil
			})
			if found {
				if _, ok := a.groups[group]; !ok {
					a.groups[group] = info
				}
			}
		}
		return nil
	})
	return a
}

// ---- sprite sheets (decoded on demand, the most recently used kept) ----

type sheetMeta struct {
	file             string
	typ, first, last int
}

type cachedSheet struct {
	img  *image.NRGBA
	used int64
}

type assets struct {
	dir     string
	sheets  []sheetMeta
	mu      sync.Mutex
	cache   map[int]*cachedSheet
	tick    int64
	outfits map[int]appearance
	objects map[int]appearance
	effects map[int]appearance
}

const maxSheets = 400

func spriteSize(t int) (w, h int) {
	w, h = 32, 32
	if t == 2 || t == 3 {
		w = 64
	}
	if t == 1 || t == 3 {
		h = 64
	}
	return
}

// decodeSheet unpacks CipSoft's .bmp.lzma (as tools/creatureimages)
func decodeSheet(path string) (*image.NRGBA, error) {
	raw, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}
	i := 0
	for i < len(raw) && raw[i] == 0 {
		i++
	}
	if i+5 > len(raw) || !bytes.Equal(raw[i:i+5], []byte{0x70, 0x0A, 0xFA, 0x80, 0x24}) {
		return nil, errors.New("bad CipSoft header")
	}
	i += 5
	for i < len(raw) && raw[i]&0x80 != 0 {
		i++
	}
	i++
	if i+13 > len(raw) {
		return nil, errors.New("truncated LZMA header")
	}
	hdr := make([]byte, 13)
	copy(hdr, raw[i:i+5])
	binary.LittleEndian.PutUint64(hdr[5:], ^uint64(0))
	r, err := lzma.NewReader(io.MultiReader(bytes.NewReader(hdr), bytes.NewReader(raw[i+13:])))
	if err != nil {
		return nil, err
	}
	bmpHeader := make([]byte, 54)
	if _, err := io.ReadFull(r, bmpHeader); err != nil {
		return nil, fmt.Errorf("bmp header: %w", err)
	}
	if bmpHeader[0] != 'B' || bmpHeader[1] != 'M' {
		return nil, errors.New("not a BMP")
	}
	fileSize := int(binary.LittleEndian.Uint32(bmpHeader[2:]))
	dataOff := int(binary.LittleEndian.Uint32(bmpHeader[10:]))
	width := int(int32(binary.LittleEndian.Uint32(bmpHeader[18:])))
	height := int(int32(binary.LittleEndian.Uint32(bmpHeader[22:])))
	bpp := int(binary.LittleEndian.Uint16(bmpHeader[28:]))
	rest := make([]byte, fileSize-54)
	if _, err := io.ReadFull(r, rest); err != nil && !errors.Is(err, io.ErrUnexpectedEOF) {
		return nil, fmt.Errorf("bmp data: %w", err)
	}
	full := append(bmpHeader, rest...)
	topDown := height < 0
	if topDown {
		height = -height
	}
	if bpp != 32 && bpp != 24 {
		return nil, fmt.Errorf("unsupported bpp %d", bpp)
	}
	bytesPP := bpp / 8
	stride := (width*bytesPP + 3) &^ 3
	img := image.NewNRGBA(image.Rect(0, 0, width, height))
	for y := 0; y < height; y++ {
		srcY := height - 1 - y
		if topDown {
			srcY = y
		}
		row := dataOff + srcY*stride
		for x := 0; x < width; x++ {
			p := row + x*bytesPP
			if p+bytesPP > len(full) {
				continue
			}
			b, g, rr := full[p], full[p+1], full[p+2]
			a := uint8(255)
			if bytesPP == 4 {
				a = full[p+3]
			}
			if rr == 255 && g == 0 && b == 255 {
				a = 0
			}
			img.SetNRGBA(x, y, color.NRGBA{rr, g, b, a})
		}
	}
	return img, nil
}

func (a *assets) sheet(i int) (*image.NRGBA, error) {
	a.mu.Lock()
	a.tick++
	if c, ok := a.cache[i]; ok {
		c.used = a.tick
		a.mu.Unlock()
		return c.img, nil
	}
	a.mu.Unlock()
	img, err := decodeSheet(filepath.Join(a.dir, a.sheets[i].file))
	if err != nil {
		return nil, err
	}
	a.mu.Lock()
	defer a.mu.Unlock()
	a.tick++
	a.cache[i] = &cachedSheet{img: img, used: a.tick}
	if len(a.cache) > maxSheets {
		oldest, oldUse := -1, int64(math.MaxInt64)
		for k, c := range a.cache {
			if c.used < oldUse {
				oldest, oldUse = k, c.used
			}
		}
		delete(a.cache, oldest)
	}
	return img, nil
}

func (a *assets) sprite(id int) (*image.NRGBA, image.Rectangle, error) {
	i := sort.Search(len(a.sheets), func(i int) bool { return a.sheets[i].last >= id })
	if i >= len(a.sheets) || a.sheets[i].first > id {
		return nil, image.Rectangle{}, fmt.Errorf("sprite %d is not in the catalog", id)
	}
	img, err := a.sheet(i)
	if err != nil {
		return nil, image.Rectangle{}, err
	}
	w, h := spriteSize(a.sheets[i].typ)
	perRow := img.Bounds().Dx() / w
	idx := id - a.sheets[i].first
	x, y := (idx%perRow)*w, (idx/perRow)*h
	return img, image.Rect(x, y, x+w, y+h), nil
}

func loadAssets(dir string) (*assets, error) {
	catRaw, err := os.ReadFile(filepath.Join(dir, "catalog-content.json"))
	if err != nil {
		return nil, err
	}
	var catalog []struct {
		Type          string `json:"type"`
		File          string `json:"file"`
		SpriteType    int    `json:"spritetype"`
		FirstSpriteID int    `json:"firstspriteid"`
		LastSpriteID  int    `json:"lastspriteid"`
	}
	if err := json.Unmarshal(catRaw, &catalog); err != nil {
		return nil, err
	}
	a := &assets{dir: dir, cache: map[int]*cachedSheet{}, outfits: map[int]appearance{}, objects: map[int]appearance{}, effects: map[int]appearance{}}
	appFile := ""
	for _, e := range catalog {
		switch e.Type {
		case "sprite":
			a.sheets = append(a.sheets, sheetMeta{file: e.File, typ: e.SpriteType, first: e.FirstSpriteID, last: e.LastSpriteID})
		case "appearances":
			appFile = e.File
		}
	}
	sort.Slice(a.sheets, func(i, j int) bool { return a.sheets[i].first < a.sheets[j].first })
	appRaw, err := os.ReadFile(filepath.Join(dir, appFile))
	if err != nil {
		return nil, err
	}
	err = fields(appRaw, func(num, wire int, _ uint64, data []byte) error {
		if wire != 2 {
			return nil
		}
		switch num {
		case 1:
			if x := parseAppearance(data); x.id > 0 {
				a.objects[x.id] = x
			}
		case 2:
			if x := parseAppearance(data); x.id > 0 {
				a.outfits[x.id] = x
			}
		case 3:
			if x := parseAppearance(data); x.id > 0 {
				a.effects[x.id] = x
			}
		}
		return nil
	})
	return a, err
}

// ---- drawing ----

const C = 64 // the canvas: sprites drawn at its bottom right, as the client draws a creature on its square

type frame struct {
	rgba [C * C * 4]uint8 // not coloured
	mask [C * C]uint8     // 0 none, 1 head, 2 body, 3 legs, 4 feet (the outfit's colour template)
}

func templatePart(m color.NRGBA) uint8 {
	if m.A == 0 {
		return 0
	}
	switch {
	case m.R > 200 && m.G > 200 && m.B < 50:
		return 1 // yellow: head
	case m.R > 200 && m.G < 50 && m.B < 50:
		return 2 // red: body
	case m.R < 50 && m.G > 200 && m.B < 50:
		return 3 // green: legs
	case m.R < 50 && m.G < 50 && m.B > 200:
		return 4 // blue: feet
	}
	return 0
}

func (a *assets) appearanceOf(kind string, id int) (appearance, bool) {
	var m map[int]appearance
	switch kind {
	case "object":
		m = a.objects
	case "effect":
		m = a.effects
	default:
		m = a.outfits
	}
	x, ok := m[id]
	return x, ok
}

// groupOf picks the frame group: an outfit's requested group (else the other one), an object's only group
func groupOf(app appearance, kind string, group int) (spriteInfo, int, bool) {
	if kind == "object" || kind == "effect" {
		for _, g := range []int{2, 0, 1} {
			if info, ok := app.groups[g]; ok {
				return info, g, true
			}
		}
		return spriteInfo{}, 0, false
	}
	if info, ok := app.groups[group]; ok {
		return info, group, true
	}
	for _, g := range []int{0, 1, 2} {
		if info, ok := app.groups[g]; ok {
			return info, g, true
		}
	}
	return spriteInfo{}, 0, false
}

// render draws one phase. Outfits: dir = the pattern x (0 N, 1 E, 2 S, 3 W), addons = the bits of the addon rows,
// the template layer kept as the mask. Objects: dir = pattern x, addons = pattern y, all layers drawn.
func (a *assets) render(kind string, id, addons, dir, group, phase int) (*frame, spriteInfo, error) {
	app, ok := a.appearanceOf(kind, id)
	if !ok {
		return nil, spriteInfo{}, fmt.Errorf("no %s %d in the client", kind, id)
	}
	info, _, ok := groupOf(app, kind, group)
	if !ok {
		return nil, spriteInfo{}, fmt.Errorf("%s %d has no frame group", kind, id)
	}
	f := &frame{}
	x := 0
	if info.px > 0 {
		x = ((dir % info.px) + info.px) % info.px
	}
	if kind == "object" || kind == "effect" {
		y := ((addons % info.py) + info.py) % info.py
		for layer := 0; layer < info.layers; layer++ {
			a.drawSprite(f, info, x, y, 0, phase, layer, -1)
		}
		return f, info, nil
	}
	for y := 0; y < info.py; y++ {
		if y > 0 && addons&(1<<(y-1)) == 0 {
			continue
		}
		tl := -1
		if info.layers > 1 {
			tl = 1
		}
		a.drawSprite(f, info, x, y, 0, phase, 0, tl)
	}
	return f, info, nil
}

func spriteIndex(info spriteInfo, x, y, z, phase, layer int) int {
	return ((((phase%info.phases())*info.pz+z)*info.py+y)*info.px+x)*info.layers + layer
}

func (a *assets) drawSprite(f *frame, info spriteInfo, x, y, z, phase, layer, templateLayer int) {
	k := spriteIndex(info, x, y, z, phase, layer)
	if k >= len(info.sprites) {
		return
	}
	img, rect, err := a.sprite(info.sprites[k])
	if err != nil {
		return
	}
	var mimg *image.NRGBA
	var mrect image.Rectangle
	if templateLayer >= 0 {
		if k2 := spriteIndex(info, x, y, z, phase, templateLayer); k2 < len(info.sprites) {
			mimg, mrect, _ = a.sprite(info.sprites[k2])
		}
	}
	w, h := rect.Dx(), rect.Dy()
	ox, oy := C-w, C-h
	for yy := 0; yy < h; yy++ {
		for xx := 0; xx < w; xx++ {
			p := img.NRGBAAt(rect.Min.X+xx, rect.Min.Y+yy)
			if p.A == 0 {
				continue
			}
			cx, cy := ox+xx, oy+yy
			if cx < 0 || cy < 0 {
				continue
			}
			m := uint8(0)
			if mimg != nil {
				m = templatePart(mimg.NRGBAAt(mrect.Min.X+xx, mrect.Min.Y+yy))
			}
			o := (cy*C + cx) * 4
			if p.A == 255 {
				f.rgba[o], f.rgba[o+1], f.rgba[o+2], f.rgba[o+3] = p.R, p.G, p.B, 255
				f.mask[cy*C+cx] = m
				continue
			}
			sa, da := int(p.A), int(f.rgba[o+3])
			oa := sa + da*(255-sa)/255
			if oa > 0 {
				f.rgba[o] = uint8((int(p.R)*sa + int(f.rgba[o])*da*(255-sa)/255) / oa)
				f.rgba[o+1] = uint8((int(p.G)*sa + int(f.rgba[o+1])*da*(255-sa)/255) / oa)
				f.rgba[o+2] = uint8((int(p.B)*sa + int(f.rgba[o+2])*da*(255-sa)/255) / oa)
			}
			f.rgba[o+3] = uint8(oa)
			if p.A >= 128 {
				f.mask[cy*C+cx] = m
			}
		}
	}
}

// ---- outfit colours (the client's HSI table, as in OTClient's Outfit::getColor) ----

var palette [133][3]int

func init() {
	for c := 0; c < 133; c++ {
		const steps, values = 19, 7
		var h, s, v float64
		if c%steps != 0 {
			h = float64(c%steps) / 18.0
			switch c / steps {
			case 0:
				s, v = 0.25, 1.00
			case 1:
				s, v = 0.25, 0.75
			case 2:
				s, v = 0.50, 0.75
			case 3:
				s, v = 0.667, 0.75
			case 4:
				s, v = 1.00, 1.00
			case 5:
				s, v = 1.00, 0.75
			case 6:
				s, v = 1.00, 0.50
			}
		} else {
			v = 1 - float64(c)/steps/values
		}
		if v == 0 {
			palette[c] = [3]int{0, 0, 0}
			continue
		}
		if s == 0 {
			g := int(v * 255)
			palette[c] = [3]int{g, g, g}
			continue
		}
		var r, g, b float64
		switch {
		case h < 1.0/6.0:
			r = v
			b = v * (1 - s)
			g = b + (v-b)*6*h
		case h < 2.0/6.0:
			g = v
			b = v * (1 - s)
			r = g - (v-b)*(6*h-1)
		case h < 3.0/6.0:
			g = v
			r = v * (1 - s)
			b = r + (v-r)*(6*h-2)
		case h < 4.0/6.0:
			b = v
			r = v * (1 - s)
			g = b - (v-r)*(6*h-3)
		case h < 5.0/6.0:
			b = v
			g = v * (1 - s)
			r = g + (v-g)*(6*h-4)
		default:
			r = v
			g = v * (1 - s)
			b = r - (v-g)*(6*h-5)
		}
		palette[c] = [3]int{int(r * 255), int(g * 255), int(b * 255)}
	}
}

func pal(c int) [3]int {
	if c < 0 || c >= 133 {
		return palette[0]
	}
	return palette[c]
}

// coloured returns the frame's pixels with the four colours applied to the template parts
func coloured(f *frame, look [4]int) []uint8 {
	out := make([]uint8, C*C*4)
	copy(out, f.rgba[:])
	for i := 0; i < C*C; i++ {
		k := f.mask[i]
		if k == 0 || out[i*4+3] == 0 {
			continue
		}
		p := pal(look[k-1])
		out[i*4] = uint8(int(out[i*4]) * p[0] / 255)
		out[i*4+1] = uint8(int(out[i*4+1]) * p[1] / 255)
		out[i*4+2] = uint8(int(out[i*4+2]) * p[2] / 255)
	}
	return out
}

// ---- silhouettes ----

type sil struct {
	rows                   [C]uint64
	n                      int
	minX, minY, maxX, maxY int
}

func silOf(f *frame) sil {
	s := sil{minX: C, minY: C, maxX: -1, maxY: -1}
	for y := 0; y < C; y++ {
		for x := 0; x < C; x++ {
			if f.rgba[(y*C+x)*4+3] >= 128 {
				s.rows[y] |= 1 << uint(x)
				s.n++
				if x < s.minX {
					s.minX = x
				}
				if x > s.maxX {
					s.maxX = x
				}
				if y < s.minY {
					s.minY = y
				}
				if y > s.maxY {
					s.maxY = y
				}
			}
		}
	}
	return s
}

// ---- TibiaWiki's frames ----

type wframe struct {
	w, h                   int
	rgba                   []uint8
	known, unk             []bool // known: opaque and not under the name; unk: the name and its outline
	n, nu                  int
	minX, minY, maxX, maxY int // the known pixels' box
	rk, ru                 [][]uint64
}

type wiki struct {
	Key      string `json:"key"`
	frames   []*wframe
	Durs     []int `json:"durs"`
	distinct []int // first index of each different frame
	same     []int // per frame: the distinct frame it repeats
}

// prepare finds the name drawn over the sprite (pure green 0,192,0 with its black outline) and marks it unknown
func prepare(w, h int, rgba []uint8) *wframe {
	f := &wframe{w: w, h: h, rgba: rgba, known: make([]bool, w*h), unk: make([]bool, w*h)}
	op := func(x, y int) bool { return rgba[(y*w+x)*4+3] >= 128 }
	px := func(x, y int) (int, int, int) {
		o := (y*w + x) * 4
		return int(rgba[o]), int(rgba[o+1]), int(rgba[o+2])
	}
	for y := 0; y < h; y++ {
		for x := 0; x < w; x++ {
			if !op(x, y) {
				continue
			}
			r, g, b := px(x, y)
			if r <= 6 && b <= 6 && g >= 186 && g <= 198 {
				f.unk[y*w+x] = true
			}
		}
	}
	// the outline: near-black pixels touching the name (repeated, so a thicker outline goes too)
	for pass := 0; pass < 3; pass++ {
		var add []int
		for y := 0; y < h; y++ {
			for x := 0; x < w; x++ {
				if f.unk[y*w+x] || !op(x, y) {
					continue
				}
				r, g, b := px(x, y)
				if r > 24 || g > 24 || b > 24 {
					continue
				}
				near := false
				for j := -1; j <= 1 && !near; j++ {
					for i := -1; i <= 1; i++ {
						xx, yy := x+i, y+j
						if xx >= 0 && yy >= 0 && xx < w && yy < h && f.unk[yy*w+xx] {
							near = true
							break
						}
					}
				}
				if near {
					add = append(add, y*w+x)
				}
			}
		}
		if len(add) == 0 {
			break
		}
		for _, i := range add {
			f.unk[i] = true
		}
	}
	f.minX, f.minY, f.maxX, f.maxY = w, h, -1, -1
	words := 1 + (w+63)/64 + 2
	f.rk = make([][]uint64, h)
	f.ru = make([][]uint64, h)
	for y := 0; y < h; y++ {
		f.rk[y] = make([]uint64, words)
		f.ru[y] = make([]uint64, words)
		for x := 0; x < w; x++ {
			i := y*w + x
			bit := x + 64
			if f.unk[i] {
				f.nu++
				f.ru[y][bit/64] |= 1 << uint(bit%64)
				continue
			}
			if !op(x, y) {
				continue
			}
			f.known[i] = true
			f.n++
			f.rk[y][bit/64] |= 1 << uint(bit%64)
			if x < f.minX {
				f.minX = x
			}
			if x > f.maxX {
				f.maxX = x
			}
			if y < f.minY {
				f.minY = y
			}
			if y > f.maxY {
				f.maxY = y
			}
		}
	}
	return f
}

// window: the 64 wiki pixels of one row that land on canvas x 0..63 when canvas x = wiki x + dx
func window(row []uint64, dx int) uint64 {
	s := 64 - dx
	if s < 0 {
		return 0
	}
	word, off := s/64, uint(s%64)
	if word >= len(row) {
		return 0
	}
	v := row[word] >> off
	if off != 0 && word+1 < len(row) {
		v |= row[word+1] << (64 - off)
	}
	return v
}

// overlap: m = pixels both show, r = our pixels not under the name (canvas = wiki + (dx, dy))
func overlap(c *sil, wf *wframe, dx, dy int) (m, r int) {
	if c.n == 0 {
		return 0, 0
	}
	for y := c.minY; y <= c.maxY; y++ {
		cr := c.rows[y]
		if cr == 0 {
			continue
		}
		wy := y - dy
		if wy >= 0 && wy < wf.h {
			m += bits.OnesCount64(cr & window(wf.rk[wy], dx))
			r += bits.OnesCount64(cr &^ window(wf.ru[wy], dx))
		} else {
			r += bits.OnesCount64(cr)
		}
	}
	return
}

func score(m, r, n int) float64 {
	d := n + r - m
	if d <= 0 {
		return 0
	}
	return float64(m) / float64(d)
}

// bestOffset tries offsets around the boxes' bottoms and horizontal centres
func bestOffset(c *sil, wf *wframe, rx, ry int) (int, int, float64) {
	if c.n == 0 || wf.n == 0 {
		return 0, 0, 0
	}
	dx0 := int(math.Round(float64(c.minX+c.maxX)/2 - float64(wf.minX+wf.maxX)/2))
	dy0 := c.maxY - wf.maxY
	bdx, bdy, best := dx0, dy0, -1.0
	for ddy := -ry; ddy <= ry; ddy++ {
		for ddx := -rx; ddx <= rx; ddx++ {
			m, r := overlap(c, wf, dx0+ddx, dy0+ddy)
			if s := score(m, r, wf.n); s > best+1e-9 {
				bdx, bdy, best = dx0+ddx, dy0+ddy, s
			}
		}
	}
	return bdx, bdy, best
}

// bestOffsetWide: bestOffset, then a wider window when the fit is weak (a name drawn across the middle of a big
// sprite, e.g. Eighty's machine, moves the known pixels' box and with it the first guess)
func bestOffsetWide(c *sil, wf *wframe) (int, int, float64) {
	dx, dy, s := bestOffset(c, wf, 4, 4)
	if s < 0.97 {
		if dx2, dy2, s2 := bestOffset(c, wf, 16, 10); s2 > s {
			return dx2, dy2, s2
		}
	}
	return dx, dy, s
}

// pixel differences over the pixels both show (TibiaWiki's known ones)
func diffs(f *frame, col []uint8, wf *wframe, dx, dy int) (all, unpainted float64, n int) {
	var ea, eu float64
	var na, nu int
	for y := 0; y < C; y++ {
		for x := 0; x < C; x++ {
			o := (y*C + x) * 4
			if col[o+3] < 128 {
				continue
			}
			wx, wy := x-dx, y-dy
			if wx < 0 || wy < 0 || wx >= wf.w || wy >= wf.h || !wf.known[wy*wf.w+wx] {
				continue
			}
			wo := (wy*wf.w + wx) * 4
			e := math.Abs(float64(col[o])-float64(wf.rgba[wo])) + math.Abs(float64(col[o+1])-float64(wf.rgba[wo+1])) + math.Abs(float64(col[o+2])-float64(wf.rgba[wo+2]))
			ea += e
			na++
			if f.mask[y*C+x] == 0 {
				eu += e
				nu++
			}
		}
	}
	all, unpainted = 99, 99
	if na > 0 {
		all = ea / float64(na) / 3
	}
	if nu > 0 {
		unpainted = eu / float64(nu) / 3
	}
	return all, unpainted, na
}

// ---- the server ----

type server struct {
	a     *assets
	mu    sync.Mutex
	wikis map[string]*wiki
	// the outfit index for /api/search
	idxMu    sync.RWMutex
	idx      []idxEntry
	idxDone  atomic.Bool
	idxCount atomic.Int64
	idxTotal int
	idxTime  time.Duration
}

type idxEntry struct {
	id, addons, dir, group, phase int
	s                             sil
}

func (s *server) buildIndex() {
	start := time.Now()
	ids := make([]int, 0, len(s.a.outfits))
	for id := range s.a.outfits {
		ids = append(ids, id)
	}
	sort.Ints(ids)
	s.idxTotal = len(ids)
	work := make(chan int)
	var mu sync.Mutex
	var all []idxEntry
	var wg sync.WaitGroup
	for w := 0; w < runtime.NumCPU(); w++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for id := range work {
				var local []idxEntry
				app := s.a.outfits[id]
				for _, g := range []int{0, 1} {
					info, ok := app.groups[g]
					if !ok {
						continue
					}
					combos := 1
					if info.py > 1 {
						combos = 1 << uint(min(info.py-1, 3))
					}
					dirs := min(info.px, 4)
					for addons := 0; addons < combos; addons++ {
						for dir := 0; dir < dirs; dir++ {
							for ph := 0; ph < info.phases(); ph++ {
								f, _, err := s.a.render("outfit", id, addons, dir, g, ph)
								if err != nil {
									continue
								}
								si := silOf(f)
								if si.n == 0 {
									continue
								}
								local = append(local, idxEntry{id: id, addons: addons, dir: dir, group: g, phase: ph, s: si})
							}
						}
					}
				}
				mu.Lock()
				all = append(all, local...)
				mu.Unlock()
				s.idxCount.Add(1)
			}
		}()
	}
	for _, id := range ids {
		work <- id
	}
	close(work)
	wg.Wait()
	s.idxMu.Lock()
	s.idx = all
	s.idxTime = time.Since(start)
	s.idxMu.Unlock()
	s.idxDone.Store(true)
	log.Printf("outfit index: %d outfits, %d frames, %s", len(ids), len(all), time.Since(start).Round(time.Second))
}

func writeJSON(w http.ResponseWriter, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.Header().Set("Cache-Control", "no-store")
	_ = json.NewEncoder(w).Encode(v)
}

func fail(w http.ResponseWriter, code int, format string, args ...any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(code)
	_ = json.NewEncoder(w).Encode(map[string]string{"error": fmt.Sprintf(format, args...)})
}

func qi(r *http.Request, k string, d int) int {
	v := r.URL.Query().Get(k)
	if v == "" {
		return d
	}
	n, err := strconv.Atoi(v)
	if err != nil {
		return d
	}
	return n
}

func lookOf(r *http.Request) [4]int {
	return [4]int{qi(r, "head", 0), qi(r, "body", 0), qi(r, "legs", 0), qi(r, "feet", 0)}
}

func kindOf(r *http.Request) string {
	switch k := r.URL.Query().Get("kind"); k {
	case "object", "effect":
		return k
	}
	return "outfit"
}

func (s *server) wikiOf(r *http.Request) (*wiki, error) {
	k := r.URL.Query().Get("key")
	s.mu.Lock()
	defer s.mu.Unlock()
	wk, ok := s.wikis[k]
	if !ok {
		return nil, fmt.Errorf("no TibiaWiki frames for %q in memory (post them with LB.upload)", k)
	}
	return wk, nil
}

func (s *server) handleWikiPost(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		fail(w, 405, "POST only")
		return
	}
	var in struct {
		Key    string `json:"key"`
		Frames []struct {
			W    int    `json:"w"`
			H    int    `json:"h"`
			RGBA string `json:"rgba"`
		} `json:"frames"`
		Durs []int `json:"durs"`
	}
	if err := json.NewDecoder(io.LimitReader(r.Body, 32<<20)).Decode(&in); err != nil {
		fail(w, 400, "bad json: %v", err)
		return
	}
	if in.Key == "" || len(in.Frames) == 0 || len(in.Frames) > 200 {
		fail(w, 400, "a key and 1-200 frames are needed")
		return
	}
	wk := &wiki{Key: in.Key, Durs: in.Durs}
	hashes := map[uint64]int{}
	for i, fr := range in.Frames {
		raw, err := base64.StdEncoding.DecodeString(fr.RGBA)
		if err != nil || fr.W <= 0 || fr.H <= 0 || fr.W > 512 || fr.H > 512 || len(raw) != fr.W*fr.H*4 {
			fail(w, 400, "frame %d: bad size or data", i)
			return
		}
		h := fnv.New64a()
		h.Write(raw)
		sum := h.Sum64()
		if j, ok := hashes[sum]; ok {
			wk.same = append(wk.same, j)
		} else {
			hashes[sum] = len(wk.distinct)
			wk.same = append(wk.same, len(wk.distinct))
			wk.distinct = append(wk.distinct, i)
		}
		wk.frames = append(wk.frames, prepare(fr.W, fr.H, raw))
	}
	s.mu.Lock()
	s.wikis[in.Key] = wk
	s.mu.Unlock()
	writeJSON(w, s.wikiSummary(wk))
}

func (s *server) wikiSummary(wk *wiki) map[string]any {
	f := wk.frames[0]
	nu := 0
	for _, fr := range wk.frames {
		nu = max(nu, fr.nu)
	}
	return map[string]any{"key": wk.Key, "frames": len(wk.frames), "distinct": len(wk.distinct), "w": f.w, "h": f.h, "known": f.n, "nameAndOutline": nu, "box": []int{f.minX, f.minY, f.maxX, f.maxY}, "durs": wk.Durs}
}

func (s *server) handleWikis(w http.ResponseWriter, r *http.Request) {
	s.mu.Lock()
	keys := make([]string, 0, len(s.wikis))
	for k := range s.wikis {
		keys = append(keys, k)
	}
	s.mu.Unlock()
	sort.Strings(keys)
	writeJSON(w, keys)
}

func (s *server) handleInfo(w http.ResponseWriter, r *http.Request) {
	kind := kindOf(r)
	app, ok := s.a.appearanceOf(kind, qi(r, "id", 0))
	if !ok {
		fail(w, 404, "no %s %d", kind, qi(r, "id", 0))
		return
	}
	type g struct {
		Group     int   `json:"group"`
		PX        int   `json:"px"`
		PY        int   `json:"py"`
		PZ        int   `json:"pz"`
		Layers    int   `json:"layers"`
		Phases    int   `json:"phases"`
		Durations []int `json:"durations"`
		Size      []int `json:"size"`
	}
	var out []g
	keys := make([]int, 0)
	for k := range app.groups {
		keys = append(keys, k)
	}
	sort.Ints(keys)
	for _, k := range keys {
		info := app.groups[k]
		size := []int{0, 0}
		if len(info.sprites) > 0 {
			if _, rect, err := s.a.sprite(info.sprites[0]); err == nil {
				size = []int{rect.Dx(), rect.Dy()}
			}
		}
		out = append(out, g{k, info.px, info.py, info.pz, info.layers, info.phases(), info.durations, size})
	}
	writeJSON(w, map[string]any{"kind": kind, "id": app.id, "groups": out})
}

// ---- pictures ----

func scaled(src []uint8, sw, sh, scale int, trim bool, bg color.NRGBA) *image.NRGBA {
	x0, y0, x1, y1 := 0, 0, sw-1, sh-1
	if trim {
		x0, y0, x1, y1 = sw, sh, -1, -1
		for y := 0; y < sh; y++ {
			for x := 0; x < sw; x++ {
				if src[(y*sw+x)*4+3] >= 128 {
					x0, y0, x1, y1 = min(x0, x), min(y0, y), max(x1, x), max(y1, y)
				}
			}
		}
		if x1 < 0 {
			x0, y0, x1, y1 = 0, 0, 0, 0
		}
		x0, y0, x1, y1 = max(0, x0-1), max(0, y0-1), min(sw-1, x1+1), min(sh-1, y1+1)
	}
	w, h := (x1-x0+1)*scale, (y1-y0+1)*scale
	out := image.NewNRGBA(image.Rect(0, 0, w, h))
	for y := 0; y < h; y++ {
		for x := 0; x < w; x++ {
			o := ((y0+y/scale)*sw + x0 + x/scale) * 4
			if src[o+3] >= 128 {
				out.SetNRGBA(x, y, color.NRGBA{src[o], src[o+1], src[o+2], 255})
			} else {
				out.SetNRGBA(x, y, bg)
			}
		}
	}
	return out
}

func writePNG(w http.ResponseWriter, img image.Image) {
	w.Header().Set("Content-Type", "image/png")
	w.Header().Set("Cache-Control", "no-store")
	_ = png.Encode(w, img)
}

func (s *server) handleRender(w http.ResponseWriter, r *http.Request) {
	kind := kindOf(r)
	f, _, err := s.a.render(kind, qi(r, "id", 0), qi(r, "addons", 0), qi(r, "dir", 2), qi(r, "group", 0), qi(r, "phase", 0))
	if err != nil {
		fail(w, 404, "%v", err)
		return
	}
	col := coloured(f, lookOf(r))
	writePNG(w, scaled(col, C, C, max(1, min(16, qi(r, "scale", 1))), qi(r, "trim", 0) == 1, color.NRGBA{}))
}

func (s *server) handleWikiPNG(w http.ResponseWriter, r *http.Request) {
	wk, err := s.wikiOf(r)
	if err != nil {
		fail(w, 404, "%v", err)
		return
	}
	i := qi(r, "frame", 0)
	if i < 0 || i >= len(wk.frames) {
		fail(w, 404, "no frame %d", i)
		return
	}
	f := wk.frames[i]
	src := f.rgba
	if qi(r, "unknown", 0) == 1 {
		src = append([]uint8(nil), f.rgba...)
		for j := range f.unk {
			if f.unk[j] {
				src[j*4], src[j*4+1], src[j*4+2], src[j*4+3] = 255, 0, 255, 255
			}
		}
	} else if qi(r, "noname", 0) == 1 {
		src = append([]uint8(nil), f.rgba...)
		for j := range f.unk {
			if f.unk[j] {
				src[j*4+3] = 0
			}
		}
	}
	writePNG(w, scaled(src, f.w, f.h, max(1, min(16, qi(r, "scale", 1))), qi(r, "trim", 0) == 1, color.NRGBA{}))
}

// compare.png: TibiaWiki's frame | ours at the matched offset | the difference (grey = same, red = only TibiaWiki, blue
// = only ours, yellow = colour differs by more than 24 on average, magenta = hidden under TibiaWiki's name: not compared)
func (s *server) handleComparePNG(w http.ResponseWriter, r *http.Request) {
	wk, err := s.wikiOf(r)
	if err != nil {
		fail(w, 404, "%v", err)
		return
	}
	i := qi(r, "frame", 0)
	if i < 0 || i >= len(wk.frames) {
		fail(w, 404, "no frame %d", i)
		return
	}
	wf := wk.frames[i]
	kind := kindOf(r)
	f, _, err := s.a.render(kind, qi(r, "id", 0), qi(r, "addons", 0), qi(r, "dir", 2), qi(r, "group", 0), qi(r, "phase", 0))
	if err != nil {
		fail(w, 404, "%v", err)
		return
	}
	si := silOf(f)
	dx, dy, _ := bestOffsetWide(&si, wf)
	col := coloured(f, lookOf(r))
	// a common box in wiki coordinates
	x0, y0, x1, y1 := wf.minX, wf.minY, wf.maxX, wf.maxY
	if si.n > 0 {
		x0, y0 = min(x0, si.minX-dx), min(y0, si.minY-dy)
		x1, y1 = max(x1, si.maxX-dx), max(y1, si.maxY-dy)
	}
	x0, y0, x1, y1 = x0-1, y0-1, x1+1, y1+1
	bw, bh := x1-x0+1, y1-y0+1
	sc := max(1, min(12, qi(r, "scale", 4)))
	gap := 2
	out := image.NewNRGBA(image.Rect(0, 0, (bw*3+gap*2)*sc, bh*sc))
	bg := color.NRGBA{128, 128, 128, 255}
	for y := 0; y < bh; y++ {
		for x := 0; x < bw; x++ {
			wx, wy := x0+x, y0+y
			var wc, oc color.NRGBA
			wOK, oOK, wUnk := false, false, false
			if wx >= 0 && wy >= 0 && wx < wf.w && wy < wf.h {
				j := wy*wf.w + wx
				if wf.known[j] {
					wc = color.NRGBA{wf.rgba[j*4], wf.rgba[j*4+1], wf.rgba[j*4+2], 255}
					wOK = true
				}
				wUnk = wf.unk[j]
			}
			cx, cy := wx+dx, wy+dy
			if cx >= 0 && cy >= 0 && cx < C && cy < C && col[(cy*C+cx)*4+3] >= 128 {
				o := (cy*C + cx) * 4
				oc = color.NRGBA{col[o], col[o+1], col[o+2], 255}
				oOK = true
			}
			d := bg
			switch {
			case wUnk:
				d = color.NRGBA{170, 40, 170, 255}
			case wOK && oOK:
				e := abs(int(wc.R)-int(oc.R)) + abs(int(wc.G)-int(oc.G)) + abs(int(wc.B)-int(oc.B))
				if e > 72 {
					d = color.NRGBA{255, 220, 0, 255}
				} else {
					g := uint8(60 + e)
					d = color.NRGBA{g, g, g, 255}
				}
			case wOK:
				d = color.NRGBA{230, 30, 30, 255}
			case oOK:
				d = color.NRGBA{40, 90, 255, 255}
			}
			for yy := 0; yy < sc; yy++ {
				for xx := 0; xx < sc; xx++ {
					c1, c2 := bg, bg
					if wOK {
						c1 = wc
					} else if wUnk {
						c1 = color.NRGBA{170, 40, 170, 255}
					}
					if oOK {
						c2 = oc
					}
					out.SetNRGBA(x*sc+xx, y*sc+yy, c1)
					out.SetNRGBA((bw+gap+x)*sc+xx, y*sc+yy, c2)
					out.SetNRGBA((2*bw+2*gap+x)*sc+xx, y*sc+yy, d)
				}
			}
		}
	}
	writePNG(w, out)
}

func abs(x int) int {
	if x < 0 {
		return -x
	}
	return x
}

// ---- matching ----

type frameMatch struct {
	Frame     int     `json:"frame"`
	Phase     int     `json:"phase"`
	Dx        int     `json:"dx"`
	Dy        int     `json:"dy"`
	S         float64 `json:"s"`
	Diff      float64 `json:"diff"`
	Unpainted float64 `json:"unpainted"`
	N         int     `json:"n"`
}

type lookResult struct {
	Kind     string       `json:"kind"`
	ID       int          `json:"id"`
	Addons   int          `json:"addons"`
	Dir      int          `json:"dir"`
	Group    int          `json:"group"`
	Look     [4]int       `json:"look"`
	MinS     float64      `json:"minS"`
	MeanS    float64      `json:"meanS"`
	MaxDiff  float64      `json:"maxDiff"`
	MeanDiff float64      `json:"meanDiff"`
	Exact    bool         `json:"exact"`
	Frames   []frameMatch `json:"frames"`
}

type phaseFrame struct {
	f  *frame
	si sil
}

func (s *server) phaseFrames(kind string, id, addons, dir, group int) ([]phaseFrame, int, error) {
	app, ok := s.a.appearanceOf(kind, id)
	if !ok {
		return nil, 0, fmt.Errorf("no %s %d", kind, id)
	}
	info, g, ok := groupOf(app, kind, group)
	if !ok {
		return nil, 0, fmt.Errorf("%s %d has no frame group", kind, id)
	}
	var out []phaseFrame
	for ph := 0; ph < info.phases(); ph++ {
		f, _, err := s.a.render(kind, id, addons, dir, g, ph)
		if err != nil {
			return nil, g, err
		}
		out = append(out, phaseFrame{f, silOf(f)})
	}
	return out, g, nil
}

// matchFrames: for each different TibiaWiki frame the phase that fits best (shape first, then the unpainted pixels)
func matchFrames(wk *wiki, pf []phaseFrame, look [4]int) []frameMatch {
	var out []frameMatch
	for _, fi := range wk.distinct {
		wf := wk.frames[fi]
		type cand struct {
			ph, dx, dy int
			s          float64
		}
		var cs []cand
		best := -1.0
		for ph := range pf {
			dx, dy, sc := bestOffsetWide(&pf[ph].si, wf)
			cs = append(cs, cand{ph, dx, dy, sc})
			best = math.Max(best, sc)
		}
		var bm frameMatch
		bm.Diff, bm.Unpainted = 999, 999
		bm.S = -1
		for _, c := range cs {
			if c.s < best-0.01 {
				continue
			}
			col := coloured(pf[c.ph].f, look)
			all, unp, n := diffs(pf[c.ph].f, col, wf, c.dx, c.dy)
			if bm.S < 0 || unp < bm.Unpainted-0.05 || (math.Abs(unp-bm.Unpainted) <= 0.05 && c.s > bm.S) {
				bm = frameMatch{Frame: fi, Phase: c.ph, Dx: c.dx, Dy: c.dy, S: c.s, Diff: all, Unpainted: unp, N: n}
			}
		}
		out = append(out, bm)
	}
	return out
}

func summarise(res *lookResult) {
	res.MinS, res.MaxDiff = 1, 0
	var ss, sd float64
	for _, fm := range res.Frames {
		res.MinS = math.Min(res.MinS, fm.S)
		res.MaxDiff = math.Max(res.MaxDiff, fm.Diff)
		ss += fm.S
		sd += fm.Diff
	}
	if n := float64(len(res.Frames)); n > 0 {
		res.MeanS, res.MeanDiff = ss/n, sd/n
	}
	res.Exact = res.MinS >= 0.95 && res.MaxDiff <= 5
	res.MinS = math.Round(res.MinS*1000) / 1000
	res.MeanS = math.Round(res.MeanS*1000) / 1000
	res.MaxDiff = math.Round(res.MaxDiff*10) / 10
	res.MeanDiff = math.Round(res.MeanDiff*10) / 10
	for i := range res.Frames {
		res.Frames[i].S = math.Round(res.Frames[i].S*1000) / 1000
		res.Frames[i].Diff = math.Round(res.Frames[i].Diff*10) / 10
		res.Frames[i].Unpainted = math.Round(res.Frames[i].Unpainted*10) / 10
	}
}

// dirsGroups: the directions and groups to try (the given ones, or all)
func (s *server) dirsGroups(r *http.Request, kind string, id int) ([]int, []int) {
	app, _ := s.a.appearanceOf(kind, id)
	var dirs, groups []int
	if d := r.URL.Query().Get("dir"); d != "" {
		dirs = []int{qi(r, "dir", 2)}
	}
	if g := r.URL.Query().Get("group"); g != "" {
		groups = []int{qi(r, "group", 0)}
	}
	if groups == nil {
		if kind != "outfit" {
			groups = []int{2}
		} else {
			for _, g := range []int{0, 1} {
				if _, ok := app.groups[g]; ok {
					groups = append(groups, g)
				}
			}
		}
	}
	if dirs == nil {
		px := 1
		for _, g := range groups {
			if info, _, ok := groupOf(app, kind, g); ok {
				px = max(px, info.px)
			}
		}
		for d := 0; d < min(px, 4); d++ {
			dirs = append(dirs, d)
		}
	}
	return dirs, groups
}

func better(a, b *lookResult) bool {
	if b == nil {
		return true
	}
	if math.Abs(a.MeanS-b.MeanS) > 0.003 {
		return a.MeanS > b.MeanS
	}
	return a.MeanDiff < b.MeanDiff
}

// allFrames: every phase of every given direction and group in one list (anydir=1: GIFs that turn around, e.g. a
// mount shown walking in all four directions)
func (s *server) allFrames(kind string, id, addons int, dirs, groups []int) ([]phaseFrame, error) {
	var all []phaseFrame
	for _, g := range groups {
		for _, d := range dirs {
			pf, _, err := s.phaseFrames(kind, id, addons, d, g)
			if err != nil {
				return nil, err
			}
			all = append(all, pf...)
		}
	}
	return all, nil
}

func (s *server) evalLook(wk *wiki, kind string, id, addons int, look [4]int, dirs, groups []int, anyDir bool) (*lookResult, error) {
	if anyDir {
		all, err := s.allFrames(kind, id, addons, dirs, groups)
		if err != nil {
			return nil, err
		}
		res := &lookResult{Kind: kind, ID: id, Addons: addons, Dir: -1, Group: -1, Look: look, Frames: matchFrames(wk, all, look)}
		summarise(res)
		return res, nil
	}
	var best *lookResult
	for _, g := range groups {
		for _, d := range dirs {
			pf, gg, err := s.phaseFrames(kind, id, addons, d, g)
			if err != nil {
				return nil, err
			}
			res := &lookResult{Kind: kind, ID: id, Addons: addons, Dir: d, Group: gg, Look: look, Frames: matchFrames(wk, pf, look)}
			summarise(res)
			if better(res, best) {
				best = res
			}
		}
	}
	if best == nil {
		return nil, errors.New("nothing to compare")
	}
	return best, nil
}

func (s *server) handleEval(w http.ResponseWriter, r *http.Request) {
	wk, err := s.wikiOf(r)
	if err != nil {
		fail(w, 404, "%v", err)
		return
	}
	kind, id := kindOf(r), qi(r, "id", 0)
	dirs, groups := s.dirsGroups(r, kind, id)
	res, err := s.evalLook(wk, kind, id, qi(r, "addons", 0), lookOf(r), dirs, groups, qi(r, "anydir", 0) == 1)
	if err != nil {
		fail(w, 404, "%v", err)
		return
	}
	writeJSON(w, res)
}

type partFit struct {
	Best    int     `json:"best"`
	Err     float64 `json:"err"`
	Second  int     `json:"second"`
	Err2    float64 `json:"err2"`
	Given   int     `json:"given"`
	GivenEr float64 `json:"givenErr"`
	Px      int     `json:"px"`
}

func errOf(px [][6]uint8, c int) float64 {
	p := pal(c)
	var e int
	for _, q := range px {
		for ch := 0; ch < 3; ch++ {
			e += abs(int(q[ch])*p[ch]/255 - int(q[3+ch]))
		}
	}
	return float64(e) / float64(len(px)) / 3
}

// fit: the best colour of each part over every TibiaWiki frame (each at its best phase); a part changes only with an
// error <= 5 over >= 10 pixels
func (s *server) fit(wk *wiki, kind string, id, addons int, given [4]int, dirs, groups []int, anyDir bool) (*lookResult, map[string]*partFit, error) {
	shape, err := s.evalLook(wk, kind, id, addons, given, dirs, groups, anyDir)
	if err != nil {
		return nil, nil, err
	}
	var pf []phaseFrame
	if anyDir {
		pf, err = s.allFrames(kind, id, addons, dirs, groups)
	} else {
		pf, _, err = s.phaseFrames(kind, id, addons, shape.Dir, shape.Group)
	}
	if err != nil {
		return nil, nil, err
	}
	pairs := [5][][6]uint8{}
	for _, fm := range shape.Frames {
		wf := wk.frames[fm.Frame]
		f := pf[fm.Phase].f
		for y := 0; y < C; y++ {
			for x := 0; x < C; x++ {
				k := f.mask[y*C+x]
				o := (y*C + x) * 4
				if k == 0 || f.rgba[o+3] < 128 {
					continue
				}
				wx, wy := x-fm.Dx, y-fm.Dy
				if wx < 0 || wy < 0 || wx >= wf.w || wy >= wf.h || !wf.known[wy*wf.w+wx] {
					continue
				}
				wo := (wy*wf.w + wx) * 4
				pairs[k] = append(pairs[k], [6]uint8{f.rgba[o], f.rgba[o+1], f.rgba[o+2], wf.rgba[wo], wf.rgba[wo+1], wf.rgba[wo+2]})
			}
		}
	}
	names := []string{"", "head", "body", "legs", "feet"}
	parts := map[string]*partFit{}
	pick := given
	for k := 1; k <= 4; k++ {
		px := pairs[k]
		if len(px) < 3 {
			continue
		}
		type ce struct {
			c int
			e float64
		}
		all := make([]ce, 0, 133)
		for c := 0; c < 133; c++ {
			all = append(all, ce{c, errOf(px, c)})
		}
		sort.Slice(all, func(i, j int) bool { return all[i].e < all[j].e })
		pfit := &partFit{Best: all[0].c, Err: math.Round(all[0].e*10) / 10, Second: all[1].c, Err2: math.Round(all[1].e*10) / 10, Given: given[k-1], GivenEr: math.Round(errOf(px, given[k-1])*10) / 10, Px: len(px)}
		parts[names[k]] = pfit
		if all[0].e <= 5 && len(px) >= 10 {
			pick[k-1] = all[0].c
		}
	}
	if anyDir {
		res, err := s.evalLook(wk, kind, id, addons, pick, dirs, groups, true)
		return res, parts, err
	}
	res, err := s.evalLook(wk, kind, id, addons, pick, []int{shape.Dir}, []int{shape.Group}, false)
	return res, parts, err
}

func (s *server) handleFit(w http.ResponseWriter, r *http.Request) {
	wk, err := s.wikiOf(r)
	if err != nil {
		fail(w, 404, "%v", err)
		return
	}
	kind, id := kindOf(r), qi(r, "id", 0)
	dirs, groups := s.dirsGroups(r, kind, id)
	res, parts, err := s.fit(wk, kind, id, qi(r, "addons", 0), lookOf(r), dirs, groups, qi(r, "anydir", 0) == 1)
	if err != nil {
		fail(w, 404, "%v", err)
		return
	}
	writeJSON(w, map[string]any{"result": res, "parts": parts})
}

func parseIDs(spec string, all []int) []int {
	if spec == "" || spec == "all" {
		return all
	}
	var out []int
	for _, part := range strings.Split(spec, ",") {
		part = strings.TrimSpace(part)
		if part == "" {
			continue
		}
		if a, b, ok := strings.Cut(part, "-"); ok {
			x, e1 := strconv.Atoi(a)
			y, e2 := strconv.Atoi(b)
			if e1 == nil && e2 == nil {
				for i := x; i <= y; i++ {
					out = append(out, i)
				}
			}
			continue
		}
		if x, err := strconv.Atoi(part); err == nil {
			out = append(out, x)
		}
	}
	return out
}

type searchHit struct {
	ID     int     `json:"id"`
	Addons int     `json:"addons"`
	Dir    int     `json:"dir"`
	Group  int     `json:"group"`
	Phase  int     `json:"phase"`
	S      float64 `json:"s"`
	MinS   float64 `json:"minS"`
	MeanS  float64 `json:"meanS"`
}

// search ranks looks by shape: every indexed frame against TibiaWiki's largest frame, the best per (id, addons), then
// the top ones against every TibiaWiki frame (best phase each, same direction and group)
func (s *server) handleSearch(w http.ResponseWriter, r *http.Request) {
	wk, err := s.wikiOf(r)
	if err != nil {
		fail(w, 404, "%v", err)
		return
	}
	kind := kindOf(r)
	top := max(1, min(200, qi(r, "top", 30)))
	ref := wk.frames[wk.distinct[0]]
	for _, fi := range wk.distinct {
		if wk.frames[fi].n > ref.n {
			ref = wk.frames[fi]
		}
	}
	type key struct{ id, addons int }
	bestOf := map[key]searchHit{}
	consider := func(e idxEntry) {
		c := &e.s
		if c.n < ref.n/2 || c.n > (ref.n+ref.nu)*8/5+20 {
			return
		}
		if abs((c.maxX-c.minX)-(ref.maxX-ref.minX)) > 12 {
			return
		}
		_, _, sc := bestOffset(c, ref, 3, 3)
		if kind != "outfit" { // few objects: the wide window too
			_, _, sc = bestOffsetWide(c, ref)
		}
		k := key{e.id, e.addons}
		if h, ok := bestOf[k]; !ok || sc > h.S {
			bestOf[k] = searchHit{ID: e.id, Addons: e.addons, Dir: e.dir, Group: e.group, Phase: e.phase, S: sc}
		}
	}
	if kind == "outfit" {
		if !s.idxDone.Load() {
			fail(w, 503, "the outfit index is still being built (%d of %d outfits)", s.idxCount.Load(), s.idxTotal)
			return
		}
		var allIDs []int
		for id := range s.a.outfits {
			allIDs = append(allIDs, id)
		}
		sort.Ints(allIDs)
		want := map[int]bool{}
		for _, id := range parseIDs(r.URL.Query().Get("ids"), allIDs) {
			want[id] = true
		}
		s.idxMu.RLock()
		for _, e := range s.idx {
			if want[e.id] {
				consider(e)
			}
		}
		s.idxMu.RUnlock()
	} else {
		ids := parseIDs(r.URL.Query().Get("ids"), nil)
		if len(ids) == 0 || len(ids) > 5000 {
			fail(w, 400, "objects: give 1-5000 ids")
			return
		}
		for _, id := range ids {
			app, ok := s.a.appearanceOf(kind, id)
			if !ok {
				continue
			}
			info, g, ok := groupOf(app, kind, 2)
			if !ok {
				continue
			}
			for y := 0; y < min(info.py, 4); y++ {
				for x := 0; x < min(info.px, 4); x++ {
					for ph := 0; ph < min(info.phases(), 16); ph++ {
						f, _, err := s.a.render(kind, id, y, x, g, ph)
						if err != nil {
							continue
						}
						si := silOf(f)
						if si.n > 0 {
							consider(idxEntry{id: id, addons: y, dir: x, group: g, phase: ph, s: si})
						}
					}
				}
			}
		}
	}
	hits := make([]searchHit, 0, len(bestOf))
	for _, h := range bestOf {
		hits = append(hits, h)
	}
	sort.Slice(hits, func(i, j int) bool {
		if hits[i].S != hits[j].S {
			return hits[i].S > hits[j].S
		}
		return hits[i].ID < hits[j].ID
	})
	if len(hits) > top {
		hits = hits[:top]
	}
	// every TibiaWiki frame, same direction and group
	for i := range hits {
		h := &hits[i]
		pf, _, err := s.phaseFrames(kind, h.ID, h.Addons, h.Dir, h.Group)
		if err != nil {
			continue
		}
		minS, sum := 1.0, 0.0
		for _, fi := range wk.distinct {
			best := 0.0
			for ph := range pf {
				_, _, sc := bestOffsetWide(&pf[ph].si, wk.frames[fi])
				best = math.Max(best, sc)
			}
			minS = math.Min(minS, best)
			sum += best
		}
		h.MinS = math.Round(minS*1000) / 1000
		h.MeanS = math.Round(sum/float64(len(wk.distinct))*1000) / 1000
		h.S = math.Round(h.S*1000) / 1000
	}
	sort.SliceStable(hits, func(i, j int) bool { return hits[i].MeanS > hits[j].MeanS })
	writeJSON(w, map[string]any{"key": wk.Key, "kind": kind, "refKnown": ref.n, "refName": ref.nu, "hits": hits})
}

// asFrame puts a TibiaWiki frame (at most 64x64) on the canvas, bottom right, as a "render" without colour masks
func asFrame(wf *wframe) *frame {
	f := &frame{}
	ox, oy := C-wf.w, C-wf.h
	for y := 0; y < wf.h; y++ {
		for x := 0; x < wf.w; x++ {
			cx, cy := ox+x, oy+y
			if cx < 0 || cy < 0 || !wf.known[y*wf.w+x] {
				continue
			}
			i, o := (y*wf.w+x)*4, (cy*C+cx)*4
			copy(f.rgba[o:o+4], wf.rgba[i:i+4])
			f.rgba[o+3] = 255
		}
	}
	return f
}

// wikicmp: one TibiaWiki picture against another (e.g. an NPC's old sprite against a creature's old sprite): for each
// different frame of key, the frame of ref that fits best
func (s *server) handleWikiCmp(w http.ResponseWriter, r *http.Request) {
	wk, err := s.wikiOf(r)
	if err != nil {
		fail(w, 404, "%v", err)
		return
	}
	s.mu.Lock()
	ref, ok := s.wikis[r.URL.Query().Get("ref")]
	s.mu.Unlock()
	if !ok {
		fail(w, 404, "no ref %q", r.URL.Query().Get("ref"))
		return
	}
	var pf []phaseFrame
	for _, fi := range ref.distinct {
		if ref.frames[fi].w > C || ref.frames[fi].h > C {
			fail(w, 400, "ref frames must be at most 64x64")
			return
		}
		f := asFrame(ref.frames[fi])
		pf = append(pf, phaseFrame{f, silOf(f)})
	}
	res := &lookResult{Kind: "wiki", Frames: matchFrames(wk, pf, [4]int{})}
	summarise(res)
	writeJSON(w, res)
}

func (s *server) handleStatus(w http.ResponseWriter, r *http.Request) {
	s.idxMu.RLock()
	n := len(s.idx)
	t := s.idxTime
	s.idxMu.RUnlock()
	writeJSON(w, map[string]any{"indexDone": s.idxDone.Load(), "outfitsDone": s.idxCount.Load(), "outfits": s.idxTotal, "frames": n, "took": t.String(), "objects": len(s.a.objects), "outfitCount": len(s.a.outfits)})
}

func main() {
	assetsDir := flag.String("assets", `C:\Users\svega\TibiaOT\client\assets`, "the 15.11 client's assets folder")
	addr := flag.String("addr", "127.0.0.1:7390", "listen address (keep it on 127.0.0.1)")
	web := flag.String("web", `C:\Users\svega\TibiaOT\tools\npc-audit\outfitserver\web`, "the helper page's folder")
	noIndex := flag.Bool("noindex", false, "skip the outfit index (no /api/search for outfits)")
	flag.Parse()
	a, err := loadAssets(*assetsDir)
	if err != nil {
		log.Fatal(err)
	}
	log.Printf("client assets: %d outfits, %d objects, %d effects, %d sprite sheets", len(a.outfits), len(a.objects), len(a.effects), len(a.sheets))
	s := &server{a: a, wikis: map[string]*wiki{}}
	if !*noIndex {
		go s.buildIndex()
	}
	mux := http.NewServeMux()
	mux.Handle("/", http.FileServer(http.Dir(*web)))
	mux.HandleFunc("/api/wiki", s.handleWikiPost)
	mux.HandleFunc("/api/wikis", s.handleWikis)
	mux.HandleFunc("/api/info", s.handleInfo)
	mux.HandleFunc("/api/render.png", s.handleRender)
	mux.HandleFunc("/api/wiki.png", s.handleWikiPNG)
	mux.HandleFunc("/api/compare.png", s.handleComparePNG)
	mux.HandleFunc("/api/eval", s.handleEval)
	mux.HandleFunc("/api/fit", s.handleFit)
	mux.HandleFunc("/api/search", s.handleSearch)
	mux.HandleFunc("/api/status", s.handleStatus)
	mux.HandleFunc("/api/wikicmp", s.handleWikiCmp)
	log.Printf("listening on http://%s/", *addr)
	log.Fatal(http.ListenAndServe(*addr, mux))
}
