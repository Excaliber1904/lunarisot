// creatureimages: draws an animated GIF of every creature from the Tibia client's own assets (owner, 2026-10-01:
// "ideally lets have the animated images display for each boss"). The outfit service the website used only returns a
// still frame, so the pictures come from the 15.11 client on this machine: exactly what players see, nothing
// downloaded. Each creature faces south and plays its idle animation (or its walk when it has no idle one), with
// the outfit's colours and addons, drawn on a 64x64 canvas as in the client and trimmed to what it shows.
//
// Usage: creatureimages <client assets dir> <jobs.json | - for standard input> <output dir>
// jobs.json: [{"file": "dragon.gif", "type": 34, "head": 0, "body": 0, "legs": 0, "feet": 0, "addons": 0}, ...]
// An item-shaped creature (the game shows an object, e.g. Brain Head) gives "item": <object id> instead of a type: the
// object's own animation is drawn (2026-10-02: such creatures had no picture at all). A creature the game shows as
// nothing (an invisible trap) gives "effect": <effect id>, the client animation players see when it acts. "gif":
// <path> copies a GIF taken from elsewhere (TibiaWiki): it is decoded and written anew, so only the frames are kept.
// (tools/fetch-creature-images.php --animated writes it from the website's creature list and runs this tool.)
// "mount": <look id> (with "mounthead"... "mountfeet") draws the outfit riding that mount, as the client shows a mounted
// character: the mount, then the outfit's mounted pattern on top (the website's character pages, 2026-10).
package main

import (
	"bytes"
	"encoding/binary"
	"encoding/json"
	"errors"
	"fmt"
	"image"
	"image/color"
	"image/gif"
	"io"
	"os"
	"path/filepath"
	"sort"
	"sync"

	"github.com/ulikunitz/xz/lzma"
)

type catalogEntry struct {
	Type          string `json:"type"`
	File          string `json:"file"`
	SpriteType    int    `json:"spritetype"`
	FirstSpriteID int    `json:"firstspriteid"`
	LastSpriteID  int    `json:"lastspriteid"`
}

type job struct {
	File   string `json:"file"`
	Type   int    `json:"type"`
	Head   int    `json:"head"`
	Body   int    `json:"body"`
	Legs   int    `json:"legs"`
	Feet   int    `json:"feet"`
	Addons int    `json:"addons"`
	Item   int    `json:"item"`   // an object id: draw that object (item-shaped creatures)
	Effect int    `json:"effect"` // an effect id: draw that effect (invisible creatures)
	GIF    string `json:"gif"`    // a GIF file to copy (decoded and re-encoded)
	Full   bool   `json:"full"`   // keep the whole 64x64 canvas (the website's outfit pictures, placed like the outfit service's)
	// a mount under the outfit (the website's character pages): the mount's look id and colours. The client draws the
	// mount first and then the outfit's "mounted" pattern on the same square (OTClient's Creature::internalDraw:
	// mounts have no displacement, the outfit's own 8 px shift is taken back), so both sit bottom-right here.
	Mount     int `json:"mount"`
	MountHead int `json:"mounthead"`
	MountBody int `json:"mountbody"`
	MountLegs int `json:"mountlegs"`
	MountFeet int `json:"mountfeet"`
}

// copyGIF decodes a GIF from elsewhere and encodes its frames anew (no comments, extensions or trailing data kept); it
// refuses anything that is not a small creature-sized animation
func copyGIF(src string) ([]byte, int, error) {
	f, err := os.Open(src)
	if err != nil {
		return nil, 0, err
	}
	defer f.Close()
	g, err := gif.DecodeAll(io.LimitReader(f, 1<<20))
	if err != nil {
		return nil, 0, err
	}
	if len(g.Image) == 0 || len(g.Image) > 64 || g.Config.Width > 256 || g.Config.Height > 256 {
		return nil, 0, fmt.Errorf("not a creature picture (%d frames, %dx%d)", len(g.Image), g.Config.Width, g.Config.Height)
	}
	out := &gif.GIF{Image: g.Image, Delay: g.Delay, Disposal: g.Disposal, LoopCount: 0, Config: g.Config, BackgroundIndex: g.BackgroundIndex}
	var buf bytes.Buffer
	if err := gif.EncodeAll(&buf, out); err != nil {
		return nil, 0, err
	}
	return buf.Bytes(), len(g.Image), nil
}

// ---- protobuf (just enough of appearances.proto) ----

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
	patternX, patternY, patternZ, layers int
	sprites                              []int
	durations                            []int // ms per animation phase
}

func (s spriteInfo) phases() int {
	if len(s.durations) == 0 {
		return 1
	}
	return len(s.durations)
}

type outfit struct {
	groups map[int]spriteInfo // 0 idle, 1 moving
}

func parseSpriteInfo(b []byte) spriteInfo {
	s := spriteInfo{patternX: 1, patternY: 1, patternZ: 1, layers: 1}
	_ = fields(b, func(num, wire int, v uint64, data []byte) error {
		switch num {
		case 1:
			s.patternX = int(v)
		case 2:
			s.patternY = int(v)
		case 3:
			s.patternZ = int(v)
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
	for _, p := range []*int{&s.patternX, &s.patternY, &s.patternZ, &s.layers} {
		if *p < 1 {
			*p = 1
		}
	}
	return s
}

func parseOutfit(b []byte) (int, outfit) {
	id := 0
	o := outfit{groups: map[int]spriteInfo{}}
	_ = fields(b, func(num, wire int, v uint64, data []byte) error {
		switch {
		case num == 1 && wire == 0:
			id = int(v)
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
				if _, ok := o.groups[group]; !ok {
					o.groups[group] = info
				}
			}
		}
		return nil
	})
	return id, o
}

// ---- sprite sheets ----

type sheet struct {
	entry catalogEntry
	once  sync.Once
	img   *image.NRGBA
	err   error
}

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

// decodeSheet unpacks CipSoft's .bmp.lzma (see tools/itemicons).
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

type sprites struct {
	assets string
	sheets []*sheet
}

// sprite returns the sprite image and its size (nil when the id is unknown)
func (s *sprites) sprite(id int) (*image.NRGBA, image.Rectangle) {
	i := sort.Search(len(s.sheets), func(i int) bool { return s.sheets[i].entry.LastSpriteID >= id })
	if i >= len(s.sheets) || s.sheets[i].entry.FirstSpriteID > id {
		return nil, image.Rectangle{}
	}
	sh := s.sheets[i]
	sh.once.Do(func() { sh.img, sh.err = decodeSheet(filepath.Join(s.assets, sh.entry.File)) })
	if sh.err != nil {
		return nil, image.Rectangle{}
	}
	w, h := spriteSize(sh.entry.SpriteType)
	perRow := sh.img.Bounds().Dx() / w
	index := id - sh.entry.FirstSpriteID
	x, y := (index%perRow)*w, (index/perRow)*h
	return sh.img, image.Rect(x, y, x+w, y+h)
}

// ---- outfit colours (the client's HSI table, as in OTClient's Outfit::getColor) ----

func outfitColor(c int) color.NRGBA {
	const steps, values = 19, 7
	if c < 0 || c >= steps*values {
		c = 0
	}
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
		return color.NRGBA{0, 0, 0, 255}
	}
	if s == 0 {
		g := uint8(v * 255)
		return color.NRGBA{g, g, g, 255}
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
	return color.NRGBA{uint8(r * 255), uint8(g * 255), uint8(b * 255), 255}
}

// ---- drawing ----

const canvas = 64

// frame draws one animation phase: base outfit and addons, facing south, coloured, bottom-right on a 64x64 canvas
func frame(sp *sprites, info spriteInfo, j job, phase int) *image.NRGBA {
	out := image.NewNRGBA(image.Rect(0, 0, canvas, canvas))
	drawLayer(sp, out, info, j.Item == 0 && j.Effect == 0, 0, j.Addons, [4]int{j.Head, j.Body, j.Legs, j.Feet}, phase)
	return out
}

// mountedFrame draws one phase of an outfit on its mount: the mount, then the outfit's mounted pattern (z = 1)
func mountedFrame(sp *sprites, mountInfo, riderInfo spriteInfo, j job, phase int) *image.NRGBA {
	out := image.NewNRGBA(image.Rect(0, 0, canvas, canvas))
	drawLayer(sp, out, mountInfo, true, 0, 0, [4]int{j.MountHead, j.MountBody, j.MountLegs, j.MountFeet}, phase)
	z := 0
	if riderInfo.patternZ > 1 {
		z = 1
	}
	drawLayer(sp, out, riderInfo, true, z, j.Addons, [4]int{j.Head, j.Body, j.Legs, j.Feet}, phase)
	return out
}

// drawLayer draws one thing (an outfit with its addons, a mount, an object) onto out at the bottom right
func drawLayer(sp *sprites, out *image.NRGBA, info spriteInfo, directional bool, z int, addons int, look [4]int, phase int) {
	x := 0
	if directional && info.patternX >= 3 {
		x = 2 // south (objects and effects have no directions)
	}
	if z >= info.patternZ {
		z = info.patternZ - 1
	}
	colors := [4]color.NRGBA{outfitColor(look[0]), outfitColor(look[1]), outfitColor(look[2]), outfitColor(look[3])}
	for y := 0; y < info.patternY; y++ {
		if y > 0 && addons&(1<<(y-1)) == 0 {
			continue
		}
		index := func(layer int) int {
			return ((((phase%info.phases())*info.patternZ+z)*info.patternY+y)*info.patternX+x)*info.layers + layer
		}
		base := index(0)
		if base >= len(info.sprites) {
			continue
		}
		img, rect := sp.sprite(info.sprites[base])
		if img == nil {
			continue
		}
		var mask *image.NRGBA
		var mrect image.Rectangle
		if info.layers > 1 && index(1) < len(info.sprites) {
			mask, mrect = sp.sprite(info.sprites[index(1)])
		}
		w, h := rect.Dx(), rect.Dy()
		ox, oy := canvas-w, canvas-h
		for yy := 0; yy < h; yy++ {
			for xx := 0; xx < w; xx++ {
				p := img.NRGBAAt(rect.Min.X+xx, rect.Min.Y+yy)
				if p.A == 0 {
					continue
				}
				if mask != nil {
					m := mask.NRGBAAt(mrect.Min.X+xx, mrect.Min.Y+yy)
					c := -1
					switch {
					case m.A > 0 && m.R > 200 && m.G > 200 && m.B < 50:
						c = 0 // yellow: head
					case m.A > 0 && m.R > 200 && m.G < 50 && m.B < 50:
						c = 1 // red: body
					case m.A > 0 && m.R < 50 && m.G > 200 && m.B < 50:
						c = 2 // green: legs
					case m.A > 0 && m.R < 50 && m.G < 50 && m.B > 200:
						c = 3 // blue: feet
					}
					if c >= 0 {
						k := colors[c]
						p.R = uint8(int(p.R) * int(k.R) / 255)
						p.G = uint8(int(p.G) * int(k.G) / 255)
						p.B = uint8(int(p.B) * int(k.B) / 255)
					}
				}
				out.SetNRGBA(ox+xx, oy+yy, p)
			}
		}
	}
}

// paletted turns a frame into a GIF frame: index 0 transparent, the frame's colours (the most frequent 255 when it
// has more, the others mapped to the nearest)
func paletted(img *image.NRGBA) *image.Paletted {
	count := map[color.NRGBA]int{}
	b := img.Bounds()
	for y := b.Min.Y; y < b.Max.Y; y++ {
		for x := b.Min.X; x < b.Max.X; x++ {
			p := img.NRGBAAt(x, y)
			if p.A >= 128 {
				p.A = 255
				count[p]++
			}
		}
	}
	list := make([]color.NRGBA, 0, len(count))
	for c := range count {
		list = append(list, c)
	}
	sort.Slice(list, func(i, j int) bool {
		if count[list[i]] != count[list[j]] {
			return count[list[i]] > count[list[j]]
		}
		a, c := list[i], list[j]
		return uint32(a.R)<<16|uint32(a.G)<<8|uint32(a.B) < uint32(c.R)<<16|uint32(c.G)<<8|uint32(c.B)
	})
	if len(list) > 255 {
		list = list[:255]
	}
	pal := color.Palette{color.NRGBA{0, 0, 0, 0}}
	index := map[color.NRGBA]uint8{}
	for i, c := range list {
		pal = append(pal, c)
		index[c] = uint8(i + 1)
	}
	out := image.NewPaletted(b, pal)
	for y := b.Min.Y; y < b.Max.Y; y++ {
		for x := b.Min.X; x < b.Max.X; x++ {
			p := img.NRGBAAt(x, y)
			if p.A < 128 {
				continue
			}
			p.A = 255
			if i, ok := index[p]; ok {
				out.SetColorIndex(x, y, i)
				continue
			}
			best, bestD := 1, int(^uint(0)>>1)
			for i, c := range list {
				dr, dg, db := int(c.R)-int(p.R), int(c.G)-int(p.G), int(c.B)-int(p.B)
				if d := dr*dr + dg*dg + db*db; d < bestD {
					best, bestD = i+1, d
				}
			}
			out.SetColorIndex(x, y, uint8(best))
		}
	}
	return out
}

func main() {
	if len(os.Args) != 4 {
		fmt.Fprintln(os.Stderr, "usage: creatureimages <client assets dir> <jobs.json> <output dir>")
		os.Exit(2)
	}
	assets, jobsFile, out := os.Args[1], os.Args[2], os.Args[3]
	catRaw, err := os.ReadFile(filepath.Join(assets, "catalog-content.json"))
	if err != nil {
		panic(err)
	}
	var catalog []catalogEntry
	if err := json.Unmarshal(catRaw, &catalog); err != nil {
		panic(err)
	}
	sp := &sprites{assets: assets}
	appearancesFile := ""
	for _, e := range catalog {
		switch e.Type {
		case "sprite":
			sp.sheets = append(sp.sheets, &sheet{entry: e})
		case "appearances":
			appearancesFile = e.File
		}
	}
	sort.Slice(sp.sheets, func(a, b int) bool { return sp.sheets[a].entry.FirstSpriteID < sp.sheets[b].entry.FirstSpriteID })
	appRaw, err := os.ReadFile(filepath.Join(assets, appearancesFile))
	if err != nil {
		panic(err)
	}
	outfits := map[int]outfit{}
	objects := map[int]outfit{} // objects have the same id + frame group layout as outfits
	effects := map[int]outfit{} // and effects
	_ = fields(appRaw, func(num, wire int, _ uint64, data []byte) error {
		if num == 3 && wire == 2 { // effect
			if id, o := parseOutfit(data); id > 0 {
				effects[id] = o
			}
		}
		if num == 2 && wire == 2 { // outfit
			if id, o := parseOutfit(data); id > 0 {
				outfits[id] = o
			}
		}
		if num == 1 && wire == 2 { // object
			if id, o := parseOutfit(data); id > 0 {
				objects[id] = o
			}
		}
		return nil
	})
	var jobs []job
	var raw []byte
	if jobsFile == "-" { // the jobs on standard input (the website's outfit pictures)
		raw, err = io.ReadAll(io.LimitReader(os.Stdin, 1<<20))
	} else {
		raw, err = os.ReadFile(jobsFile)
	}
	if err != nil {
		panic(err)
	}
	raw = bytes.TrimPrefix(raw, []byte("\xef\xbb\xbf")) // a byte order mark (Windows tools add one)
	if err := json.Unmarshal(raw, &jobs); err != nil {
		panic(err)
	}
	if err := os.MkdirAll(out, 0o755); err != nil {
		panic(err)
	}
	var written, animated, missing, failed int
	var mu sync.Mutex
	work := make(chan job)
	var wg sync.WaitGroup
	for w := 0; w < 8; w++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for j := range work {
				if j.GIF != "" {
					data, n, err := copyGIF(j.GIF)
					if err == nil {
						err = os.WriteFile(filepath.Join(out, j.File), data, 0o644)
					}
					mu.Lock()
					if err != nil {
						failed++
						fmt.Fprintf(os.Stderr, "%s: %v\n", j.File, err)
					} else {
						written++
						if n > 1 {
							animated++
						}
					}
					mu.Unlock()
					continue
				}
				o, ok := outfits[j.Type]
				if j.Item > 0 {
					o, ok = objects[j.Item]
				}
				if j.Effect > 0 {
					o, ok = effects[j.Effect]
				}
				if !ok {
					mu.Lock()
					missing++
					fmt.Fprintf(os.Stderr, "no outfit %d / object %d / effect %d for %s\n", j.Type, j.Item, j.Effect, j.File)
					mu.Unlock()
					continue
				}
				// the idle animation when there is one, else the walk, else the still picture
				info, ok := o.groups[0]
				if moving, has := o.groups[1]; has && (!ok || (info.phases() < 2 && moving.phases() > 1)) {
					info, ok = moving, true // (an outfit with only a moving group: the Canopic Jars)
				}
				// an object's only frame group is "object initial" (2), not an outfit's idle (0) / moving (1)
				if g, has := o.groups[2]; has && !ok {
					info, ok = g, true
				}
				// on a mount: the mount's idle animation when it has one (the rider stands still on it, as in the
				// client), else both walk in step; the mount's timing
				mount, mounted := outfits[j.Mount]
				var mountInfo, riderInfo spriteInfo
				phases := info.phases()
				// an outfit without the client's mounted pattern cannot ride (the client dismounts it): drawn standing
				canRide := false
				for _, g := range o.groups {
					if g.patternZ > 1 {
						canRide = true
					}
				}
				if mounted && canRide && j.Mount > 0 && j.Item == 0 && j.Effect == 0 {
					idle, hasIdle := mount.groups[0]
					moving, hasMoving := mount.groups[1]
					riderIdle, riderHasIdle := o.groups[0]
					riderMoving, riderHasMoving := o.groups[1]
					switch {
					case hasIdle && idle.phases() > 1 && riderHasIdle:
						mountInfo, riderInfo = idle, riderIdle
					case hasMoving && riderHasMoving:
						mountInfo, riderInfo = moving, riderMoving
					default:
						mountInfo, riderInfo = idle, riderIdle
						if !hasIdle {
							mountInfo = moving
						}
						if !riderHasIdle {
							riderInfo = riderMoving
						}
					}
					phases = mountInfo.phases()
					if riderInfo.phases() > phases {
						phases = riderInfo.phases()
					}
					info = mountInfo // the timing below
				} else {
					mounted = false
				}
				// all frames, then trimmed to what any of them shows (a rat is not left in a corner of the canvas)
				var frames []*image.NRGBA
				used := image.Rectangle{}
				for phase := 0; phase < phases; phase++ {
					var f *image.NRGBA
					if mounted {
						f = mountedFrame(sp, mountInfo, riderInfo, j, phase)
					} else {
						f = frame(sp, info, j, phase)
					}
					frames = append(frames, f)
					for y := 0; y < canvas; y++ {
						for x := 0; x < canvas; x++ {
							if f.NRGBAAt(x, y).A >= 128 {
								used = used.Union(image.Rect(x, y, x+1, y+1))
							}
						}
					}
				}
				if j.Full && !used.Empty() {
					used = image.Rect(0, 0, canvas, canvas)
				}
				if used.Empty() {
					// nothing visible (e.g. Void's invisible object): no picture, so the website uses its fallback
					mu.Lock()
					missing++
					fmt.Fprintf(os.Stderr, "nothing visible for %s\n", j.File)
					mu.Unlock()
					continue
				}
				anim := &gif.GIF{LoopCount: 0, Config: image.Config{Width: used.Dx(), Height: used.Dy()}}
				for phase, f := range frames {
					trimmed := image.NewNRGBA(image.Rect(0, 0, used.Dx(), used.Dy()))
					for y := 0; y < used.Dy(); y++ {
						for x := 0; x < used.Dx(); x++ {
							trimmed.SetNRGBA(x, y, f.NRGBAAt(used.Min.X+x, used.Min.Y+y))
						}
					}
					delay := 10
					if phase < len(info.durations) {
						delay = info.durations[phase] / 10
					}
					if delay < 5 {
						delay = 5
					}
					anim.Image = append(anim.Image, paletted(trimmed))
					anim.Delay = append(anim.Delay, delay)
					anim.Disposal = append(anim.Disposal, gif.DisposalBackground)
				}
				var buf bytes.Buffer
				err := gif.EncodeAll(&buf, anim)
				if err == nil {
					err = os.WriteFile(filepath.Join(out, j.File), buf.Bytes(), 0o644)
				}
				mu.Lock()
				if err != nil {
					failed++
					fmt.Fprintf(os.Stderr, "%s: %v\n", j.File, err)
				} else {
					written++
					if info.phases() > 1 {
						animated++
					}
				}
				mu.Unlock()
			}
		}()
	}
	for _, j := range jobs {
		work <- j
	}
	close(work)
	wg.Wait()
	fmt.Printf("creatures: %d, pictures written: %d (%d animated), not in the client or nothing visible: %d, failed: %d\n", len(jobs), written, animated, missing, failed)
}
