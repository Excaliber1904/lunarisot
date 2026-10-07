package main

// Our objects' sources: deploy/assets/lunaris/<name>/object.json plus its frames (PNG). deploy/BOSS-SPRITES.md section 4
// has the format.

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"image"
	"image/draw"
	"image/png"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"unicode"
)

// The LunarisOT id ranges (deploy/BOSS-SPRITES.md). The last id of each range is the throwaway test object's.
var idRanges = map[string][2]int{
	"object": {64000, 64999},
	"outfit": {4000, 4999},
	"effect": {1000, 1099},
	"race":   {10000, 10999},
}

const spriteStart = 400000

var dirNames = []string{"n", "e", "s", "w"} // pattern x 0-3, as the clients number directions

type groupSpec struct {
	Durations []int `json:"durations"`
}

type framesSpec struct {
	Durations []int  `json:"durations"`
	Loop      string `json:"loop"` // "infinite" (default) or "once"
}

type raceSpec struct {
	ID   int    `json:"id"`
	Name string `json:"name"`
	Boss bool   `json:"boss"`
}

type marketSpec struct {
	Category int `json:"category"` // appearances.proto ITEM_CATEGORY (1 armors, 7 helmets, 8 legs, 17 axes, ...)
	TradeAs  int `json:"tradeAs"`  // 0 = the object itself
	ShowAs   int `json:"showAs"`   // 0 = the object itself
	// Why: the reason a tradeAs or showAs names another object (S2's review, L4, 2026-10-07: a wrong id passed every other
	// check, and Lua has no getter for it). Canary reads only tradeAs, as the item's ware id (items.cpp): the Market's
	// depot list then counts the item as that object, but an offer takes only the real object (game.cpp removeOfferItems:
	// the sale fails with an error, and real units it already took are lost), and the Supply Stash refuses an item whose
	// ware is another (Item::isStowable). showAs only changes how both clients show the item in the Market.
	Why string `json:"why"`
}

type lightSpec struct {
	Level int `json:"level"`
	Color int `json:"color"`
}

type flagsSpec struct {
	Take           *bool       `json:"take"`
	Slot           *int        `json:"slot"` // AppearanceFlagClothes: 1 head, 2 necklace, 3 backpack, 4 armor, 5/6 hands, 7 legs, 8 feet, 9 ring, 10 ammo
	Market         *marketSpec `json:"market"`
	Cyclopedia     *bool       `json:"cyclopedia"`
	Classification *int        `json:"classification"` // forge (upgrade) classification
	ImbuementSlots *int        `json:"imbuementSlots"`
	Vocations      []int       `json:"vocations"` // PLAYER_PROFESSION: 1 knight, 2 paladin, 3 sorcerer, 4 druid, 5 monk
	MinLevel       *int        `json:"minLevel"`
	WeaponType     *int        `json:"weaponType"`
	Proficiency    *int        `json:"proficiency"`
	Light          *lightSpec  `json:"light"`
	DualWielding   *bool       `json:"dualWielding"`
	// noMarket: no Market row: the item cannot be sold on the Market, and Canary then refuses to stow it in the Supply
	// Stash too (Item::isStowable needs the Market's trade id; the stash, like a sale, keeps only id and count). Only
	// for items that must never be sold on the Market (not the Phase Regalia: the owner's R3; C4, 2026-10-07)
	NoMarket *bool `json:"noMarket"`
}

// onlyLight: no flag set but the light (an effect's only flag)
func (f *flagsSpec) onlyLight() bool {
	if f == nil {
		return true
	}
	return f.Take == nil && f.Slot == nil && f.Market == nil && f.Cyclopedia == nil && f.Classification == nil &&
		f.ImbuementSlots == nil && len(f.Vocations) == 0 && f.MinLevel == nil && f.WeaponType == nil &&
		f.Proficiency == nil && f.DualWielding == nil && f.NoMarket == nil
}

type objectSpec struct {
	Kind          string      `json:"kind"` // outfit, object, effect
	ID            int         `json:"id"`
	Name          string      `json:"name"`
	Size          int         `json:"size"` // frame size: 32 or 64
	Idle          *groupSpec  `json:"idle"` // outfits
	Walk          *groupSpec  `json:"walk"`
	Frames        *framesSpec `json:"frames"` // objects and effects
	CopyFlagsFrom int         `json:"copyFlagsFrom"`
	Flags         *flagsSpec  `json:"flags"`
	Race          *raceSpec   `json:"race"`
	Note          string      `json:"note"`
	// Hold: why this object waits, e.g. "D-S1.14: the owner approves her frames first" (S2's review of the install,
	// 2026-10-07, M1: a waiting object among the default sources made the documented `verify -installed` fail, and its
	// message invited a build that would install it). A held object stays out of every build that does not name it
	// (`build -with-held <name>`, for review pictures); install never puts one in, whatever -src is (install.go); a
	// hold on an object the client has installed is refused (build.go: the next install would drop it)
	Hold *string `json:"hold"`
	// ServerMarket false: the server's copy of the appearances (Canary's) leaves out this object's Market trade id while
	// the clients keep their whole row (the owner's R12, 2026-10-07, until the outdated-client check D-S1.3 is live: a
	// Market offer for one of our items puts its price into the prices every login sends, and a client without our
	// objects then fails at every login). Canary keeps the item type the row's category gives and gets ware id 0: no
	// offer, sale or Supply Stash for it (server.go). Objects only.
	ServerMarket *bool `json:"serverMarket"`

	slug   string
	dir    string
	test   bool
	groups []groupFrames // loaded pictures per frame group
}

type groupFrames struct {
	fixed     int // 0 outfit standing, 1 outfit walking, 2 object/effect
	px        int // directions (4) or 1
	phases    int
	durations []int
	loop      string
	frames    [][]*image.NRGBA // [phase][dir]
}

// loadSpecs: every object folder under root, with its frames. The folder must exist (review M3: a mistyped -src used
// to turn the frame comparison off without a word); it may be empty.
func loadSpecs(root string) ([]*objectSpec, error) {
	specs, err := decodeSpecs(root)
	if err != nil {
		return nil, err
	}
	for _, s := range specs {
		if err := s.loadFrames(); err != nil {
			return nil, fmt.Errorf("%s: %w", s.slug, err)
		}
	}
	return specs, nil
}

// decodeSpecs: every object folder's object.json under root, without its frames
func decodeSpecs(root string) ([]*objectSpec, error) {
	entries, err := os.ReadDir(root)
	if err != nil {
		return nil, fmt.Errorf("the sources folder %s: %w", root, err)
	}
	var specs []*objectSpec
	for _, e := range entries {
		if !e.IsDir() || strings.HasPrefix(e.Name(), "_") || strings.HasPrefix(e.Name(), ".") {
			continue
		}
		dir := filepath.Join(root, e.Name())
		raw, err := os.ReadFile(filepath.Join(dir, "object.json"))
		if err != nil {
			return nil, fmt.Errorf("%s: %w", e.Name(), err)
		}
		dec := json.NewDecoder(bytes.NewReader(raw))
		dec.DisallowUnknownFields()
		s := &objectSpec{}
		if err := dec.Decode(s); err != nil {
			return nil, fmt.Errorf("%s/object.json: %w", e.Name(), err)
		}
		// a hold needs its reason: "hold": null or "" would read as no hold at all (the key in any case, as encoding/json
		// matches it: the second review's N6)
		var keys map[string]json.RawMessage
		_ = json.Unmarshal(raw, &keys)
		for k := range keys {
			if strings.EqualFold(k, "hold") && (s.Hold == nil || strings.TrimSpace(*s.Hold) == "") {
				return nil, fmt.Errorf("%s/object.json: %q needs its reason (a decision or why the object waits)", e.Name(), k)
			}
			// R12's second review: "serverMarket": null would read as no key at all, so trading on (fail closed)
			if strings.EqualFold(k, "serverMarket") && s.ServerMarket == nil {
				return nil, fmt.Errorf("%s/object.json: %q needs true or false (false: no Market trading on the server, the owner's R12)", e.Name(), k)
			}
		}
		s.slug, s.dir = e.Name(), dir
		specs = append(specs, s)
	}
	return specs, nil
}

func heldKey(s *objectSpec) string { return fmt.Sprintf("%s:%d", s.Kind, s.ID) }

// marketOffServer: the source keeps its Market trade id out of the server's appearances (R12)
func (s *objectSpec) marketOffServer() bool { return s.ServerMarket != nil && !*s.ServerMarket }

// heldTaken: the kind:ids of the held sources in root that withHeld names (by folder or kind:id)
func heldTaken(root string, withHeld []string) (map[string]bool, error) {
	specs, err := decodeSpecs(root)
	if err != nil {
		return nil, err
	}
	keep, _, err := stageSpecs(specs, withHeld)
	if err != nil {
		return nil, err
	}
	out := map[string]bool{}
	for _, s := range keep {
		if s.Hold != nil {
			out[heldKey(s)] = true
		}
	}
	return out, nil
}

// stageSpecs: the sources a build, verify or install takes: a held object only when withHeld names it (its folder or
// its kind:id); a name that is no held source here is refused. skipped says what was left out and why.
func stageSpecs(specs []*objectSpec, withHeld []string) (keep []*objectSpec, skipped []string, err error) {
	named := map[string]bool{}
	for _, n := range withHeld {
		named[n] = false
	}
	for _, s := range specs {
		if s.Hold == nil {
			keep = append(keep, s)
			continue
		}
		_, bySlug := named[s.slug]
		_, byKey := named[heldKey(s)]
		if bySlug || byKey {
			named[s.slug], named[heldKey(s)] = true, true
			keep = append(keep, s)
		} else {
			skipped = append(skipped, fmt.Sprintf("%s (%s), held: %s", s.slug, heldKey(s), *s.Hold))
		}
	}
	for _, n := range withHeld {
		if !named[n] {
			return nil, nil, fmt.Errorf("-with-held names %q, which is no held source here (name its folder or kind:id)", n)
		}
	}
	return keep, skipped, nil
}

// loadSources: the sources at their stage (stageSpecs), the frames read only for what is taken (a held object's frames
// may be in the middle of a redraw)
func loadSources(root string, withHeld []string) (keep []*objectSpec, skipped []string, err error) {
	specs, err := decodeSpecs(root)
	if err != nil {
		return nil, nil, err
	}
	if keep, skipped, err = stageSpecs(specs, withHeld); err != nil {
		return nil, nil, err
	}
	for _, s := range keep {
		if err := s.loadFrames(); err != nil {
			return nil, nil, fmt.Errorf("%s: %w", s.slug, err)
		}
	}
	return keep, skipped, nil
}

// readHolds: the held objects of a sources folder, kind:id to reason; a folder that does not exist holds nothing
func readHolds(root string) (map[string]string, error) {
	out := map[string]string{}
	if _, err := os.Stat(root); os.IsNotExist(err) {
		return out, nil
	}
	specs, err := decodeSpecs(root)
	if err != nil {
		return nil, err
	}
	for _, s := range specs {
		if s.Hold != nil {
			out[heldKey(s)] = *s.Hold
		}
	}
	return out, nil
}

func readPNG(path string, size int) (*image.NRGBA, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	src, err := png.Decode(f)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", filepath.Base(path), err)
	}
	if src.Bounds().Dx() != size || src.Bounds().Dy() != size {
		return nil, fmt.Errorf("%s is %dx%d, not %dx%d", filepath.Base(path), src.Bounds().Dx(), src.Bounds().Dy(), size, size)
	}
	img := image.NewNRGBA(image.Rect(0, 0, size, size))
	draw.Draw(img, img.Bounds(), src, src.Bounds().Min, draw.Src)
	return img, checkPixels(img, filepath.Base(path))
}

// checkPixels: our art follows CipSoft's rule (fully drawn or fully transparent, never magenta)
func checkPixels(img *image.NRGBA, what string) error {
	for y := 0; y < img.Bounds().Dy(); y++ {
		for x := 0; x < img.Bounds().Dx(); x++ {
			c := img.NRGBAAt(x, y)
			if c.A != 0 && c.A != 255 {
				return fmt.Errorf("%s: pixel %d,%d is half transparent (alpha %d); CipSoft's sprites have no half-transparent pixels", what, x, y, c.A)
			}
			if c.A == 255 && c.R == 255 && c.G == 0 && c.B == 255 {
				return fmt.Errorf("%s: pixel %d,%d is pure magenta, the clients' transparent colour", what, x, y)
			}
		}
	}
	return nil
}

func (s *objectSpec) loadFrames() error {
	if s.Size != 32 && s.Size != 64 {
		return fmt.Errorf("size must be 32 or 64, not %d", s.Size)
	}
	r, ok := idRanges[s.Kind]
	if !ok {
		return fmt.Errorf("kind must be outfit, object or effect, not %q", s.Kind)
	}
	if s.ID < r[0] || s.ID > r[1] || (!s.test && s.ID == r[1]) {
		return fmt.Errorf("%s id %d is outside LunarisOT's range %d-%d (the last id is the test object's)", s.Kind, s.ID, r[0], r[1]-1)
	}
	if s.Race != nil {
		rr := idRanges["race"]
		if s.Kind != "outfit" || s.Race.ID < rr[0] || s.Race.ID > rr[1] || (!s.test && s.Race.ID == rr[1]) || s.Race.Name == "" {
			return fmt.Errorf("race: an outfit's race needs a name and an id in %d-%d", rr[0], rr[1]-1)
		}
	}
	if s.ServerMarket != nil && s.Kind != "object" {
		return errors.New("serverMarket is for objects (items) only: outfits and effects have no Market row")
	}
	durs := func(g *groupSpec, def int) ([]int, error) {
		if g == nil || len(g.Durations) == 0 {
			return make([]int, def), nil
		}
		for _, d := range g.Durations {
			if d < 10 || d > 60000 {
				return nil, fmt.Errorf("a frame time of %d ms", d)
			}
		}
		return g.Durations, nil
	}
	switch s.Kind {
	case "outfit":
		if s.Frames != nil || s.CopyFlagsFrom != 0 || s.Flags != nil {
			return errors.New("an outfit takes idle and walk, not frames or flags")
		}
		idle, err := durs(s.Idle, 1)
		if err != nil {
			return err
		}
		walk, err := durs(s.Walk, 8)
		if err != nil {
			return err
		}
		if s.Walk == nil || len(s.Walk.Durations) == 0 {
			for i := range walk {
				walk[i] = 300
			}
		}
		for _, g := range []struct {
			name  string
			fixed int
			d     []int
		}{{"idle", 0, idle}, {"walk", 1, walk}} {
			gf := groupFrames{fixed: g.fixed, px: 4, phases: len(g.d), loop: "infinite"}
			if len(g.d) > 1 {
				gf.durations = g.d
			}
			for p := 0; p < len(g.d); p++ {
				var row []*image.NRGBA
				for d := 0; d < 4; d++ {
					img, err := readPNG(filepath.Join(s.dir, "frames", fmt.Sprintf("%s-%s-%d.png", g.name, dirNames[d], p)), s.Size)
					if err != nil {
						return err
					}
					row = append(row, img)
				}
				gf.frames = append(gf.frames, row)
			}
			s.groups = append(s.groups, gf)
		}
	case "object", "effect":
		if s.Idle != nil || s.Walk != nil || s.Race != nil {
			return errors.New("objects and effects take frames, not idle, walk or race")
		}
		if s.Kind == "effect" && (s.CopyFlagsFrom != 0 || !s.Flags.onlyLight()) {
			return errors.New("an effect takes only a light flag")
		}
		n := 1
		var d []int
		loop := "infinite"
		if s.Frames != nil {
			if len(s.Frames.Durations) > 0 {
				d, n = s.Frames.Durations, len(s.Frames.Durations)
			}
			if s.Frames.Loop != "" {
				loop = s.Frames.Loop
			}
		}
		if s.Kind == "effect" && (s.Frames == nil || s.Frames.Loop == "") {
			loop = "once"
		}
		if loop != "infinite" && loop != "once" {
			return fmt.Errorf("loop must be infinite or once, not %q", loop)
		}
		gf := groupFrames{fixed: 2, px: 1, phases: n, durations: d, loop: loop}
		for p := 0; p < n; p++ {
			img, err := readPNG(filepath.Join(s.dir, "frames", fmt.Sprintf("%d.png", p)), s.Size)
			if err != nil {
				return err
			}
			gf.frames = append(gf.frames, []*image.NRGBA{img})
		}
		s.groups = append(s.groups, gf)
	}
	// every file in frames/ must be used: an extra one means object.json and the pictures disagree (review: 8 standing
	// pictures with no durations built one standing frame and said nothing)
	used := map[string]bool{}
	total := 0
	for _, g := range s.groups {
		total += g.phases * g.px
		for p := 0; p < g.phases; p++ {
			for d := 0; d < g.px; d++ {
				switch {
				case s.Kind != "outfit":
					used[fmt.Sprintf("%d.png", p)] = true
				case g.fixed == 0:
					used[fmt.Sprintf("idle-%s-%d.png", dirNames[d], p)] = true
				default:
					used[fmt.Sprintf("walk-%s-%d.png", dirNames[d], p)] = true
				}
			}
		}
	}
	if total > 4096 {
		return fmt.Errorf("%d pictures: the Lunaris Client refuses a thing with more than 4096 (and then loads no appearance at all)", total)
	}
	entries, err := os.ReadDir(filepath.Join(s.dir, "frames"))
	if err != nil {
		return err
	}
	var extra []string
	for _, e := range entries {
		if !e.IsDir() && !used[e.Name()] {
			extra = append(extra, e.Name())
		}
	}
	if len(extra) > 0 {
		return fmt.Errorf("frames/ holds pictures object.json does not use: %s (add their phases to object.json or move them away)", strings.Join(extra, ", "))
	}
	return nil
}

// flags a template must not carry into our item: they change what the object IS in Canary and both clients (a ground,
// a container, a stack, a liquid, a wall hook, a corpse, a wrapped kit, a decaying or writable thing...)
var riskyTemplateFlags = map[int]string{
	1: "bank (a ground)", 5: "container", 6: "cumulative (stackable)", 10: "write", 11: "write once", 12: "liquid pool",
	19: "liquid container", 20: "hang", 21: "hook", 37: "wrap", 38: "unwrap", 42: "corpse", 43: "player corpse",
	53: "wear out", 54: "clock expire", 55: "expire", 56: "expire stop", 57: "deco kit", 70: "hook south", 71: "hook east",
}

var flagNames = map[int]string{
	1: "bank", 2: "clip", 3: "bottom", 4: "top", 5: "container", 6: "cumulative", 7: "usable", 8: "forceuse", 9: "multiuse",
	10: "write", 11: "write_once", 12: "liquidpool", 13: "unpass", 14: "unmove", 15: "unsight", 16: "avoid",
	17: "no_movement_animation", 18: "take", 19: "liquidcontainer", 20: "hang", 21: "hook", 22: "rotate", 23: "light",
	24: "dont_hide", 25: "translucent", 26: "shift", 27: "height", 28: "lying_object", 29: "animate_always", 30: "automap",
	31: "lenshelp", 32: "fullbank", 33: "ignore_look", 34: "clothes", 35: "default_action", 36: "market", 37: "wrap",
	38: "unwrap", 39: "topeffect", 40: "npcsaledata", 41: "changedtoexpire", 42: "corpse", 43: "player_corpse",
	44: "cyclopediaitem", 45: "ammo", 46: "show_off_socket", 47: "reportable", 48: "upgradeclassification",
	49: "reverse_addons_east", 50: "reverse_addons_west", 51: "reverse_addons_south", 52: "reverse_addons_north",
	53: "wearout", 54: "clockexpire", 55: "expire", 56: "expirestop", 57: "deco_kit", 58: "skillwheel_gem",
	59: "dual_wielding", 60: "imbueable", 61: "proficiency", 62: "restrict_to_vocation", 63: "minimum_level",
	64: "weapon_type", 70: "hook_south", 71: "hook_east", 72: "transparencylevel",
}

// describeFlags: the flags of a record in words, for the build report
func describeFlags(rec []byte) string {
	fs, _ := parseFields(rec)
	fl, _ := firstData(fs, 3)
	ff, _ := parseFields(fl)
	var parts []string
	for _, f := range ff {
		n := flagNames[f.num]
		if n == "" {
			n = fmt.Sprintf("field%d", f.num)
		}
		if f.wire == 0 {
			n += fmt.Sprintf("=%d", f.v)
		}
		parts = append(parts, n)
	}
	return strings.Join(parts, ", ")
}

// checkFlags: the values our flags may take (Canary shifts by the slot, casts light to 8 bits and the Market id to 16)
func checkFlags(s *objectSpec, baseObjects map[int]bool, templates map[int][]byte) error {
	if s.CopyFlagsFrom != 0 {
		tpl, ok := templates[s.CopyFlagsFrom]
		if !ok {
			return fmt.Errorf("copyFlagsFrom %d: no such object in CipSoft's files", s.CopyFlagsFrom)
		}
		fs, err := parseFields(tpl)
		if err != nil {
			return err
		}
		var bad []string
		hasTake := false
		for _, f := range fs {
			if why, risky := riskyTemplateFlags[f.num]; risky {
				bad = append(bad, why)
			}
			if f.num == 18 && f.v == 1 {
				hasTake = true
			}
		}
		if len(bad) > 0 {
			return fmt.Errorf("copyFlagsFrom %d carries flags that would change what our item is: %s", s.CopyFlagsFrom, strings.Join(bad, ", "))
		}
		if !hasTake {
			return fmt.Errorf("copyFlagsFrom %d is not an item a player can pick up (no take flag)", s.CopyFlagsFrom)
		}
	}
	f := s.Flags
	if f == nil {
		return nil
	}
	rng := func(what string, p *int, lo, hi int) error {
		if p != nil && (*p < lo || *p > hi) {
			return fmt.Errorf("%s %d is outside %d-%d", what, *p, lo, hi)
		}
		return nil
	}
	for _, e := range []error{
		rng("slot", f.Slot, 1, 10), rng("classification", f.Classification, 0, 4), rng("imbuementSlots", f.ImbuementSlots, 0, 3),
		rng("minLevel", f.MinLevel, 0, 10000), rng("weaponType", f.WeaponType, 0, 8), rng("proficiency", f.Proficiency, 1, 65535),
	} {
		if e != nil {
			return e
		}
	}
	for _, v := range f.Vocations {
		if (v < 0 || v > 5) && v != 10 {
			return fmt.Errorf("vocation %d (0 none, 1 knight, 2 paladin, 3 sorcerer, 4 druid, 5 monk, 10 promoted)", v)
		}
	}
	if l := f.Light; l != nil && (l.Level < 0 || l.Level > 255 || l.Color < 0 || l.Color > 255) {
		return fmt.Errorf("light %d/%d: both 0-255", l.Level, l.Color)
	}
	if f.NoMarket != nil && *f.NoMarket && f.Market != nil {
		return errors.New("market and noMarket together: choose one")
	}
	if mk := f.Market; mk != nil {
		if mk.Category < 1 || mk.Category > 31 {
			return fmt.Errorf("market category %d is outside 1-31", mk.Category)
		}
		for _, id := range []int{mk.TradeAs, mk.ShowAs} {
			if id != 0 && id != s.ID && !baseObjects[id] {
				return fmt.Errorf("market id %d is neither this object nor one of CipSoft's", id)
			}
		}
		other := func(id int) bool { return id != 0 && id != s.ID }
		given := strings.TrimSpace(mk.Why) != ""
		reason := strings.IndexFunc(mk.Why, func(r rune) bool { return unicode.IsLetter(r) || unicode.IsDigit(r) }) >= 0
		if other(mk.TradeAs) && !reason {
			return fmt.Errorf("market tradeAs %d names another object: the Market would count this item as that object but sell only the real one (the sale fails, and real units it took are lost), and the Supply Stash would refuse it; leave tradeAs 0, or give the reason in market \"why\"", mk.TradeAs)
		}
		if other(mk.ShowAs) && !reason {
			return fmt.Errorf("market showAs %d names another object: both clients would show this item in the Market as that object; leave showAs 0, or give the reason in market \"why\"", mk.ShowAs)
		}
		if given && !other(mk.TradeAs) && !other(mk.ShowAs) {
			return errors.New("market \"why\" is given, but tradeAs and showAs are this object: remove it")
		}
	}
	return nil
}

func sortSpecs(specs []*objectSpec) {
	order := map[string]int{"object": 0, "outfit": 1, "effect": 2}
	sort.Slice(specs, func(i, j int) bool {
		if order[specs[i].Kind] != order[specs[j].Kind] {
			return order[specs[i].Kind] < order[specs[j].Kind]
		}
		return specs[i].ID < specs[j].ID
	})
}
