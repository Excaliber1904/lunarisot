package main

// Our records, encoded exactly as CipSoft encodes its own (checked byte by byte against the lich 99, the werehyaena
// 1300, the soulmantle 34095 and effect 290 in 15.11): Appearance = id, frame groups, flags, name; FrameGroup = fixed
// group, id (the same number), sprite info; SpriteInfo = patterns, layers, sprite ids one by one, animation, bounding
// square (outfits only), is_opaque false, one bounding box per direction.

import (
	"fmt"
	"image"
	"sort"
)

type box struct{ x, y, w, h int }

func opaqueBox(frames ...*image.NRGBA) box {
	x0, y0, x1, y1 := 1<<30, 1<<30, -1, -1
	for _, f := range frames {
		b := f.Bounds()
		for y := 0; y < b.Dy(); y++ {
			for x := 0; x < b.Dx(); x++ {
				if f.NRGBAAt(x, y).A != 0 {
					x0, y0 = min(x0, x), min(y0, y)
					x1, y1 = max(x1, x), max(y1, y)
				}
			}
		}
	}
	if x1 < 0 {
		return box{}
	}
	return box{x0, y0, x1 - x0 + 1, y1 - y0 + 1}
}

// groupBoxes: one box per direction, the union of every phase facing that way
func groupBoxes(g groupFrames) []box {
	var out []box
	for d := 0; d < g.px; d++ {
		var fs []*image.NRGBA
		for p := 0; p < g.phases; p++ {
			fs = append(fs, g.frames[p][d])
		}
		out = append(out, opaqueBox(fs...))
	}
	return out
}

func encodeAnimation(g groupFrames) []byte {
	var a pbw
	a.boolean(2, false) // synchronized
	if g.loop == "once" {
		a.u(4, 1) // ANIMATION_LOOP_TYPE_COUNTED
		a.u(5, 1)
	} else {
		a.u(4, 0) // ANIMATION_LOOP_TYPE_INFINITE
	}
	for _, d := range g.durations {
		var p pbw
		p.u(1, uint64(d))
		p.u(2, uint64(d))
		a.msg(6, p.b)
	}
	return a.b
}

// encodeGroup: ids are the group's sprite ids in CipSoft's order (phase-major, then direction)
func encodeGroup(g groupFrames, ids []int, boundingSquare int) []byte {
	return encodeGroupWith(g, ids, boundingSquare, groupBoxes(g))
}

// encodeGroupWith: the same with the boxes given (the fixture tests rebuild CipSoft's own records with it)
func encodeGroupWith(g groupFrames, ids []int, boundingSquare int, boxes []box) []byte {
	var si pbw
	si.u(1, uint64(g.px))
	si.u(2, 1)
	si.u(3, 1)
	si.u(4, 1)
	for _, id := range ids {
		si.u(5, uint64(id))
	}
	if g.phases > 1 {
		si.msg(6, encodeAnimation(g))
	}
	if boundingSquare > 0 {
		si.u(7, uint64(boundingSquare))
	}
	si.boolean(8, false)
	for _, b := range boxes {
		var bx pbw
		bx.u(1, uint64(b.x))
		bx.u(2, uint64(b.y))
		bx.u(3, uint64(b.w))
		bx.u(4, uint64(b.h))
		si.msg(9, bx.b)
	}
	var fg pbw
	fg.u(1, uint64(g.fixed))
	fg.u(2, uint64(g.fixed))
	fg.msg(3, si.b)
	return fg.b
}

// groupFrameList: the group's frames in sprite order
func groupFrameList(g groupFrames, size int) []frameRef {
	var out []frameRef
	for p := 0; p < g.phases; p++ {
		for d := 0; d < g.px; d++ {
			out = append(out, frameRef{img: g.frames[p][d], size: size})
		}
	}
	return out
}

// buildFlags: the AppearanceFlags message of an object (a real object's flags as the template, then ours)
func buildFlags(s *objectSpec, templates map[int][]byte) ([]byte, error) {
	byNum := map[int][]field{}
	if s.CopyFlagsFrom != 0 {
		tpl, ok := templates[s.CopyFlagsFrom]
		if !ok {
			return nil, fmt.Errorf("copyFlagsFrom %d: no such object in the base appearances", s.CopyFlagsFrom)
		}
		fs, err := parseFields(tpl)
		if err != nil {
			return nil, err
		}
		for _, f := range fs {
			switch f.num {
			case 40, 41: // NPC sale data and "changed to expire": never copied (NPCs would trade our item; another object's id)
				continue
			}
			byNum[f.num] = append(byNum[f.num], f)
		}
	}
	set := func(num int, encode func(w *pbw)) {
		var w pbw
		encode(&w)
		fs, _ := parseFields(w.b)
		byNum[num] = fs
	}
	own := uint64(s.ID)
	// the template's Market and Cyclopedia rows point at the template: point them at us
	if fs, ok := byNum[36]; ok && len(fs) > 0 {
		sub, err := parseFields(fs[0].data)
		if err != nil {
			return nil, err
		}
		var m pbw
		for _, x := range sub {
			if x.num != 2 && x.num != 3 {
				m.raw(x.raw)
			}
		}
		mm := withMarketIDs(m.b, own, own)
		set(36, func(w *pbw) { w.msg(36, mm) })
	}
	if _, ok := byNum[44]; ok {
		set(44, func(w *pbw) { var c pbw; c.u(1, own); w.msg(44, c.b) })
	}
	if f := s.Flags; f != nil {
		if f.Take != nil {
			set(18, func(w *pbw) { w.boolean(18, *f.Take) })
		}
		if f.Light != nil {
			set(23, func(w *pbw) { var l pbw; l.u(1, uint64(f.Light.Level)); l.u(2, uint64(f.Light.Color)); w.msg(23, l.b) })
		}
		if f.Slot != nil {
			set(34, func(w *pbw) { var c pbw; c.u(1, uint64(*f.Slot)); w.msg(34, c.b) })
		}
		if f.Market != nil {
			trade, show := uint64(f.Market.TradeAs), uint64(f.Market.ShowAs)
			if trade == 0 {
				trade = own
			}
			if show == 0 {
				show = own
			}
			var m pbw
			m.u(1, uint64(f.Market.Category))
			mm := withMarketIDs(m.b, trade, show)
			set(36, func(w *pbw) { w.msg(36, mm) })
		}
		if f.Cyclopedia != nil {
			if *f.Cyclopedia {
				set(44, func(w *pbw) { var c pbw; c.u(1, own); w.msg(44, c.b) })
			} else {
				delete(byNum, 44)
			}
		}
		if f.Classification != nil {
			set(48, func(w *pbw) { var c pbw; c.u(1, uint64(*f.Classification)); w.msg(48, c.b) })
		}
		if f.DualWielding != nil {
			set(59, func(w *pbw) { w.boolean(59, *f.DualWielding) })
		}
		if f.ImbuementSlots != nil {
			set(60, func(w *pbw) { var c pbw; c.u(1, uint64(*f.ImbuementSlots)); w.msg(60, c.b) })
		}
		if f.Proficiency != nil {
			set(61, func(w *pbw) { var c pbw; c.u(1, uint64(*f.Proficiency)); w.msg(61, c.b) })
		}
		if f.Vocations != nil {
			set(62, func(w *pbw) {
				for _, v := range f.Vocations {
					w.u(62, uint64(v))
				}
			})
		}
		if f.MinLevel != nil {
			set(63, func(w *pbw) { w.u(63, uint64(*f.MinLevel)) })
		}
		if f.WeaponType != nil {
			set(64, func(w *pbw) { w.u(64, uint64(*f.WeaponType)) })
		}
		if f.NoMarket != nil && *f.NoMarket {
			delete(byNum, 36)
		}
	}
	nums := make([]int, 0, len(byNum))
	for n := range byNum {
		nums = append(nums, n)
	}
	sort.Ints(nums)
	var out pbw
	for _, n := range nums {
		for _, f := range byNum[n] {
			out.raw(f.raw)
		}
	}
	return out.b, nil
}

// withMarketIDs: a Market message's fields with trade_as (2) and show_as (3) put in their place (after category 1)
func withMarketIDs(m []byte, trade, show uint64) []byte {
	fs, _ := parseFields(m)
	var out pbw
	done := false
	for _, f := range fs {
		if f.num > 3 && !done {
			out.u(2, trade)
			out.u(3, show)
			done = true
		}
		out.raw(f.raw)
	}
	if !done {
		out.u(2, trade)
		out.u(3, show)
	}
	return out.b
}

// encodeRecord: the whole Appearance record of one of our objects; ids per group in sprite order
func encodeRecord(s *objectSpec, ids [][]int, templates map[int][]byte) ([]byte, error) {
	var w pbw
	w.u(1, uint64(s.ID))
	bsq := 0
	if s.Kind == "outfit" {
		for _, g := range s.groups {
			for _, b := range groupBoxes(g) {
				bsq = max(bsq, b.w, b.h)
			}
		}
	}
	for i, g := range s.groups {
		w.msg(2, encodeGroup(g, ids[i], bsq))
	}
	var flags []byte
	switch s.Kind {
	case "object":
		f, err := buildFlags(s, templates)
		if err != nil {
			return nil, err
		}
		flags = f
	case "effect":
		if s.Flags != nil && s.Flags.Light != nil {
			var l pbw
			l.u(1, uint64(s.Flags.Light.Level))
			l.u(2, uint64(s.Flags.Light.Color))
			var fl pbw
			fl.msg(23, l.b)
			flags = fl.b
		}
	}
	w.msg(3, flags)
	if s.Name != "" {
		w.str(4, s.Name)
	}
	return w.b, nil
}

// encodeRace: a staticdata Creature, written as CipSoft writes a boss with a fixed-colour look (checked byte by byte
// against Morguthis, race 84, in 15.11's staticdata): looktype, the four colours as explicit zeros, addons 0, NO
// lookitem (CipSoft writes lookitem only for item-shaped creatures, and then no looktype), then the category
func encodeRace(r *raceSpec, lookType int) []byte {
	var colors pbw
	for k := 1; k <= 4; k++ {
		colors.u(k, 0)
	}
	var look pbw
	look.u(1, uint64(lookType))
	look.msg(2, colors.b)
	look.u(3, 0)
	var c pbw
	c.u(1, uint64(r.ID))
	c.str(2, r.Name)
	c.msg(3, look.b)
	if r.Boss {
		c.u(4, 0)
	}
	return c.b
}
