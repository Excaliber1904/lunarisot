package main

// Pictures of any outfit, object or effect from an asset set (ours or CipSoft's): a contact sheet of every frame on
// the binding circle's floors (black marble 410, grey stone 429) and animated GIFs. Whole-number scaling only.
// Several folders may be given: a build folder first (our new files), then the client's assets (CipSoft's sheets).

import (
	"encoding/json"
	"errors"
	"fmt"
	"image"
	"image/color"
	"image/gif"
	"image/png"
	"os"
	"path/filepath"
	"sort"
)

type assetSet struct {
	dirs    []string
	sheets  []catalogEntry
	records map[string][]byte // "outfit 99" -> record
	cache   map[string]*image.NRGBA
}

func (a *assetSet) find(name string) (string, error) {
	for _, d := range a.dirs {
		p := filepath.Join(d, name)
		if _, err := os.Stat(p); err == nil {
			return p, nil
		}
	}
	return "", fmt.Errorf("%s is in none of %v", name, a.dirs)
}

func openAssets(dirs []string) (*assetSet, error) {
	a := &assetSet{dirs: dirs, records: map[string][]byte{}, cache: map[string]*image.NRGBA{}}
	cp, err := a.find("catalog-content.json")
	if err != nil {
		return nil, err
	}
	raw, err := os.ReadFile(cp)
	if err != nil {
		return nil, err
	}
	var cat []catalogEntry
	if err := json.Unmarshal(raw, &cat); err != nil {
		return nil, err
	}
	var appName string
	for _, e := range cat {
		switch e.Type {
		case "sprite":
			a.sheets = append(a.sheets, e)
		case "appearances":
			appName = e.File
		}
	}
	sort.Slice(a.sheets, func(i, j int) bool { return a.sheets[i].First < a.sheets[j].First })
	ap, err := a.find(appName)
	if err != nil {
		return nil, err
	}
	app, err := os.ReadFile(ap)
	if err != nil {
		return nil, err
	}
	fs, err := parseFields(app)
	if err != nil {
		return nil, err
	}
	for _, f := range fs {
		kind := map[int]string{1: "object", 2: "outfit", 3: "effect", 4: "missile"}[f.num]
		if kind == "" || f.wire != 2 {
			continue
		}
		id, err := recordID(f.data)
		if err != nil {
			return nil, err
		}
		a.records[fmt.Sprintf("%s %d", kind, id)] = f.data
	}
	return a, nil
}

func (a *assetSet) sprite(id int) (*image.NRGBA, error) {
	i := sort.Search(len(a.sheets), func(i int) bool { return a.sheets[i].Last >= id })
	if i >= len(a.sheets) || a.sheets[i].First > id {
		return nil, fmt.Errorf("sprite %d is in no sheet", id)
	}
	e := a.sheets[i]
	img, ok := a.cache[e.File]
	if !ok {
		p, err := a.find(e.File)
		if err != nil {
			return nil, err
		}
		if img, err = readSheetFile(p, false); err != nil {
			return nil, err
		}
		a.cache[e.File] = img
	}
	w, h := spriteDims(e.ST)
	k := id - e.First
	x, y := (k%(sheetSize/w))*w, (k/(sheetSize/w))*h
	return img.SubImage(image.Rect(x, y, x+w, y+h)).(*image.NRGBA), nil
}

type groupInfo struct {
	fixed, px, py, pz, layers int
	sprites                   []int
	durations                 []int
}

func (g groupInfo) phases() int { return max(1, len(g.durations)) }

func parseGroups(rec []byte) []groupInfo {
	fs, _ := parseFields(rec)
	var out []groupInfo
	for _, f := range fs {
		if f.num != 2 || f.wire != 2 {
			continue
		}
		gf, _ := parseFields(f.data)
		g := groupInfo{px: 1, py: 1, pz: 1, layers: 1}
		if v, ok := firstVarint(gf, 1); ok {
			g.fixed = int(v)
		}
		si, _ := firstData(gf, 3)
		sf, _ := parseFields(si)
		for _, x := range sf {
			switch x.num {
			case 1:
				g.px = max(1, int(x.v))
			case 2:
				g.py = max(1, int(x.v))
			case 3:
				g.pz = max(1, int(x.v))
			case 4:
				g.layers = max(1, int(x.v))
			case 5:
				g.sprites = append(g.sprites, int(x.v))
			case 6:
				af, _ := parseFields(x.data)
				for _, p := range af {
					if p.num == 6 {
						pf, _ := parseFields(p.data)
						d, _ := firstVarint(pf, 1)
						g.durations = append(g.durations, int(d))
					}
				}
			}
		}
		out = append(out, g)
	}
	return out
}

// frame: one direction and phase of a group, drawn on a size x size canvas (layer 0, pattern y 0, z 0)
func (a *assetSet) frame(g groupInfo, dir, phase int) (*image.NRGBA, error) {
	x := dir % g.px
	k := (((phase%g.phases())*g.pz)*g.py*g.px + x) * g.layers
	if k >= len(g.sprites) {
		return nil, errors.New("sprite index out of range")
	}
	return a.sprite(g.sprites[k])
}

func scaleImg(src image.Image, s int) *image.NRGBA {
	b := src.Bounds()
	out := image.NewNRGBA(image.Rect(0, 0, b.Dx()*s, b.Dy()*s))
	for y := 0; y < b.Dy()*s; y++ {
		for x := 0; x < b.Dx()*s; x++ {
			out.Set(x, y, src.At(b.Min.X+x/s, b.Min.Y+y/s))
		}
	}
	return out
}

// over: draws src onto dst at (ox, oy), skipping transparent pixels
func over(dst *image.NRGBA, src *image.NRGBA, ox, oy int) {
	b := src.Bounds()
	for y := 0; y < b.Dy(); y++ {
		for x := 0; x < b.Dx(); x++ {
			c := src.NRGBAAt(b.Min.X+x, b.Min.Y+y)
			if c.A == 0 {
				continue
			}
			px, py := ox+x, oy+y
			if image.Pt(px, py).In(dst.Bounds()) {
				dst.SetNRGBA(px, py, c)
			}
		}
	}
}

// floorPatch: w x h squares of the binding circle's checker (black marble 410, grey stone 429)
func (a *assetSet) floorPatch(w, h int) *image.NRGBA {
	img := image.NewNRGBA(image.Rect(0, 0, w*32, h*32))
	bg := color.NRGBA{30, 30, 34, 255}
	for y := 0; y < h*32; y++ {
		for x := 0; x < w*32; x++ {
			img.SetNRGBA(x, y, bg)
		}
	}
	tiles := []int{410, 429}
	for ty := 0; ty < h; ty++ {
		for tx := 0; tx < w; tx++ {
			rec := a.records[fmt.Sprintf("object %d", tiles[(tx+ty)%2])]
			if rec == nil {
				continue
			}
			gs := parseGroups(rec)
			if len(gs) == 0 {
				continue
			}
			if t, err := a.frame(gs[0], 0, 0); err == nil {
				over(img, t, tx*32+32-t.Bounds().Dx(), ty*32+32-t.Bounds().Dy())
			}
		}
	}
	return img
}

func savePNG(path string, img image.Image) error {
	f, err := os.Create(path)
	if err != nil {
		return err
	}
	if err := png.Encode(f, img); err != nil {
		f.Close()
		return err
	}
	return f.Close()
}

// saveGIF: frames on a flat background, an exact palette when the colours fit (previews only)
func saveGIF(path string, frames []*image.NRGBA, delaysMs []int) error {
	counts := map[color.NRGBA]int{}
	for _, f := range frames {
		b := f.Bounds()
		for y := 0; y < b.Dy(); y++ {
			for x := 0; x < b.Dx(); x++ {
				counts[f.NRGBAAt(b.Min.X+x, b.Min.Y+y)]++
			}
		}
	}
	type cc struct {
		c color.NRGBA
		n int
	}
	var list []cc
	for c, n := range counts {
		list = append(list, cc{c, n})
	}
	sort.Slice(list, func(i, j int) bool {
		if list[i].n != list[j].n {
			return list[i].n > list[j].n
		}
		return fmt.Sprint(list[i].c) < fmt.Sprint(list[j].c)
	})
	var pal color.Palette
	for i := 0; i < len(list) && i < 256; i++ {
		pal = append(pal, list[i].c)
	}
	g := &gif.GIF{LoopCount: 0}
	for i, f := range frames {
		p := image.NewPaletted(f.Bounds(), pal)
		b := f.Bounds()
		for y := 0; y < b.Dy(); y++ {
			for x := 0; x < b.Dx(); x++ {
				p.Set(b.Min.X+x, b.Min.Y+y, f.NRGBAAt(b.Min.X+x, b.Min.Y+y))
			}
		}
		g.Image = append(g.Image, p)
		g.Delay = append(g.Delay, max(2, delaysMs[i%len(delaysMs)]/10))
	}
	fh, err := os.Create(path)
	if err != nil {
		return err
	}
	if err := gif.EncodeAll(fh, g); err != nil {
		fh.Close()
		return err
	}
	return fh.Close()
}

func flat(w, h int, c color.NRGBA) *image.NRGBA {
	img := image.NewNRGBA(image.Rect(0, 0, w, h))
	for y := 0; y < h; y++ {
		for x := 0; x < w; x++ {
			img.SetNRGBA(x, y, c)
		}
	}
	return img
}

// render writes <prefix>-sheet-2x.png (every frame), <prefix>-scene-1x/2x.png (on the floor beside a citizen for
// scale) and GIFs: <prefix>-walk-s.gif, -walk-e.gif, -idle.gif (outfits) or <prefix>.gif (objects, effects)
func render(a *assetSet, kind string, id int, prefix string) ([]string, error) {
	rec := a.records[fmt.Sprintf("%s %d", kind, id)]
	if rec == nil {
		return nil, fmt.Errorf("no %s %d in this asset set", kind, id)
	}
	gs := parseGroups(rec)
	if len(gs) == 0 {
		return nil, errors.New("no frame group")
	}
	var written []string
	if err := os.MkdirAll(filepath.Dir(prefix), 0o755); err != nil {
		return nil, err
	}
	bg := color.NRGBA{43, 43, 48, 255}
	if kind == "outfit" {
		idle, walk := gs[0], gs[0]
		if len(gs) > 1 {
			walk = gs[1]
		}
		// the sheet: row 0 standing N E S W (and standing phases), rows 1-4 walking per direction
		cols := max(8, 4*idle.phases())
		sheet := image.NewNRGBA(image.Rect(0, 0, cols*64, 5*64))
		for y := 0; y < 5*64; y++ {
			for x := 0; x < cols*64; x++ {
				sheet.SetNRGBA(x, y, bg)
			}
		}
		floor := a.floorPatch(2, 2)
		cell := func(f *image.NRGBA, cx, cy int) {
			over(sheet, floor, cx*64, cy*64)
			over(sheet, f, cx*64+64-f.Bounds().Dx(), cy*64+64-f.Bounds().Dy())
		}
		for p := 0; p < idle.phases(); p++ {
			for d := 0; d < 4; d++ {
				f, err := a.frame(idle, d, p)
				if err != nil {
					return nil, err
				}
				cell(f, p*4+d, 0)
			}
		}
		for d := 0; d < 4; d++ {
			for p := 0; p < walk.phases() && p < cols; p++ {
				f, err := a.frame(walk, d, p)
				if err != nil {
					return nil, err
				}
				cell(f, p, 1+d)
			}
		}
		if err := savePNG(prefix+"-sheet-2x.png", scaleImg(sheet, 2)); err != nil {
			return nil, err
		}
		written = append(written, prefix+"-sheet-2x.png")
		// the scene: 5 x 4 squares, the creature on (3,2), a citizen (outfit 128) on (1,2) for scale
		scene := a.floorPatch(5, 4)
		if c := a.records["outfit 128"]; c != nil {
			cg := parseGroups(c)
			if f, err := a.frame(cg[0], 2, 0); err == nil {
				over(scene, f, 2*32-f.Bounds().Dx(), 3*32-f.Bounds().Dy())
			}
		}
		if f, err := a.frame(idle, 2, 0); err == nil {
			over(scene, f, 4*32-f.Bounds().Dx(), 3*32-f.Bounds().Dy())
		}
		for _, s := range []int{1, 2} {
			p := fmt.Sprintf("%s-scene-%dx.png", prefix, s)
			if err := savePNG(p, scaleImg(scene, s)); err != nil {
				return nil, err
			}
			written = append(written, p)
		}
		gifOf := func(g groupInfo, d int, name string, delay []int) error {
			var fr []*image.NRGBA
			for p := 0; p < g.phases(); p++ {
				f, err := a.frame(g, d, p)
				if err != nil {
					return err
				}
				canvas := flat(64, 64, bg)
				over(canvas, f, 64-f.Bounds().Dx(), 64-f.Bounds().Dy())
				fr = append(fr, scaleImg(canvas, 2))
			}
			written = append(written, name)
			return saveGIF(name, fr, delay)
		}
		if err := gifOf(walk, 2, prefix+"-walk-s.gif", []int{120}); err != nil {
			return nil, err
		}
		if err := gifOf(walk, 1, prefix+"-walk-e.gif", []int{120}); err != nil {
			return nil, err
		}
		if idle.phases() > 1 {
			if err := gifOf(idle, 2, prefix+"-idle.gif", idle.durations); err != nil {
				return nil, err
			}
		}
		return written, nil
	}
	g := gs[0]
	scale := 4
	var fr []*image.NRGBA
	for p := 0; p < g.phases(); p++ {
		f, err := a.frame(g, 0, p)
		if err != nil {
			return nil, err
		}
		canvas := flat(f.Bounds().Dx(), f.Bounds().Dy(), bg)
		over(canvas, f, 0, 0)
		fr = append(fr, scaleImg(canvas, scale))
	}
	sheet := image.NewNRGBA(image.Rect(0, 0, len(fr)*fr[0].Bounds().Dx(), fr[0].Bounds().Dy()))
	for i, f := range fr {
		over(sheet, f, i*f.Bounds().Dx(), 0)
	}
	if err := savePNG(prefix+"-sheet-4x.png", sheet); err != nil {
		return nil, err
	}
	d := g.durations
	if len(d) == 0 {
		d = []int{500}
	}
	if err := saveGIF(prefix+".gif", fr, d); err != nil {
		return nil, err
	}
	return append(written, prefix+"-sheet-4x.png", prefix+".gif"), nil
}
