package main

// The server's copy of the appearances (the owner's R12, 2026-10-07; S2). Canary reads its own appearances.dat for its
// item types, and an object's Market row gives it two things (items.cpp): its item type (the row's category) and its ware
// id (the row's trade_as_object_id: what the Market, a sale and the Supply Stash go by). A source with
// "serverMarket": false keeps its whole Market row in the clients' files and, in the server's, the row without its trade
// id: Canary gives the object its type as before and ware id 0, so no Market offer, sale or Supply Stash for it. The
// build writes that second appearances (the clients' with exactly those trade ids left out: every record, id, frame,
// flag and the rest of each row the same), and install writes it to the server files, never into the client folder.
// Until the outdated-client check (D-S1.3) is live, a Market offer for one of our items would put its price into the
// prices every login sends, and every client without our objects would then fail at login (sendItemsPrice writes a tier
// byte for a classified item, which such a client cannot read past). The install's adversarial review (2026-10-07) found
// that the first version left the whole row out, and the item type with it (the weapons' skill lines, s2_regalia_objects).
// It fails closed (the second review): a classified item with a Market trade id must state "serverMarket" (true or
// false) or the build refuses it, and null is refused; once off, trading comes back on only when -allow-server-market
// names the object (install.go, while the installed manifest remembers what was off).

import (
	"bytes"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

// withoutTradeID: an Appearance record whose Market row (flag 36) loses its trade id (its field 2); the category, the
// show-as id and the row's other fields stay. dropped says whether it had one.
func withoutTradeID(rec []byte) (out []byte, dropped bool, err error) {
	fs, err := parseFields(rec)
	if err != nil {
		return nil, false, err
	}
	var w pbw
	for _, f := range fs {
		if f.num != 3 || f.wire != 2 {
			w.raw(f.raw)
			continue
		}
		flags, err := parseFields(f.data)
		if err != nil {
			return nil, false, err
		}
		var fl pbw
		for _, x := range flags {
			if x.num != 36 || x.wire != 2 {
				fl.raw(x.raw)
				continue
			}
			sub, err := parseFields(x.data)
			if err != nil {
				return nil, false, err
			}
			var m pbw
			for _, y := range sub {
				if y.num == 2 {
					dropped = true
					continue
				}
				m.raw(y.raw)
			}
			fl.msg(36, m.b)
		}
		w.msg(3, fl.b)
	}
	return w.b, dropped, nil
}

// tradeable: whether an Appearance record has a Market trade id, and its forge classification (flag 48), the two
// that make a Market price a risk for a client without the object (R12)
func tradeable(rec []byte) (trade bool, classification uint64) {
	rf, _ := parseFields(rec)
	fl, _ := firstData(rf, 3)
	flags, _ := parseFields(fl)
	for _, x := range flags {
		switch {
		case x.num == 36 && x.wire == 2:
			sub, _ := parseFields(x.data)
			_, trade = firstVarint(sub, 2)
		case x.num == 48 && x.wire == 2:
			sub, _ := parseFields(x.data)
			classification, _ = firstVarint(sub, 1)
		}
	}
	return trade, classification
}

// needsServerMarket: a classified item with a Market trade id must say whether the server may trade it (R12's second
// review: an object without the key meant trading on, so a new piece, a key lost by mistake or a fresh client folder
// whose manifest no longer remembers opened the Market; the build fails closed instead)
func needsServerMarket(s *objectSpec, rec []byte) error {
	if s.Kind != "object" || s.ServerMarket != nil {
		return nil
	}
	if trade, cls := tradeable(rec); trade && cls > 0 {
		return fmt.Errorf("a classified item (classification %d) with a Market trade id must state \"serverMarket\": false while a client without it can log in (the owner's R12: one Market offer breaks every login of such a client), true once it may be traded on the server", cls)
	}
	return nil
}

// marketOff: the ids of the objects whose sources keep their Market trading off the server
func marketOff(specs []*objectSpec) map[int]bool {
	off := map[int]bool{}
	for _, s := range specs {
		if s.Kind == "object" && s.marketOffServer() {
			off[s.ID] = true
		}
	}
	return off
}

// offKeys: the same as the manifest lists them ("object:<id>", sorted)
func offKeys(specs []*objectSpec) []string {
	var k []string
	for id := range marketOff(specs) {
		k = append(k, fmt.Sprintf("object:%d", id))
	}
	sort.Strings(k)
	return k
}

// serverAppearances: the server's copy of the clients' appearances app (built on a base of baseLen bytes): our records
// as they are, an object whose source says serverMarket false without its Market trade id. changed: those objects' ids.
// Such an object without a trade id to leave out is refused (its source asks for something that is not there).
func serverAppearances(app []byte, baseLen int, specs []*objectSpec) (out []byte, changed []int, err error) {
	off := marketOff(specs)
	if len(app) < baseLen {
		return nil, nil, errors.New("the appearances are shorter than their base")
	}
	tail, err := parseFields(app[baseLen:])
	if err != nil {
		return nil, nil, err
	}
	w := pbw{b: append([]byte(nil), app[:baseLen]...)}
	for _, f := range tail {
		if f.num != 1 || f.wire != 2 {
			w.raw(f.raw)
			continue
		}
		id, err := recordID(f.data)
		if err != nil {
			return nil, nil, err
		}
		if !off[id] {
			w.raw(f.raw)
			continue
		}
		rec, dropped, err := withoutTradeID(f.data)
		if err != nil {
			return nil, nil, err
		}
		if !dropped {
			return nil, nil, fmt.Errorf("object %d: serverMarket false, but it has no Market trade id to leave out", id)
		}
		w.msg(1, rec)
		changed = append(changed, id)
	}
	return w.b, changed, nil
}

// verifyServer: a server copy against the clients' appearances, field by field (not by building it again): CipSoft's
// bytes unchanged, our records the same ones in the same order (no installed id may be missing on the server), each
// byte for byte the clients' except an object whose source says serverMarket false: every field and flag the clients',
// its Market row too but for the trade id, which the clients' row has and the server's has not
func verifyServer(c *checker, app, srv []byte, baseLen int, specs []*objectSpec, what string) {
	off := marketOff(specs)
	ok := len(app) >= baseLen && len(srv) >= baseLen && bytes.Equal(srv[:baseLen], app[:baseLen])
	c.ok(ok, "%s: CipSoft's appearances are not its unchanged prefix", what)
	if !ok {
		return
	}
	at, err1 := parseFields(app[baseLen:])
	st, err2 := parseFields(srv[baseLen:])
	c.ok(err1 == nil && err2 == nil, "%s: our records do not parse", what)
	if err1 != nil || err2 != nil {
		return
	}
	c.ok(len(st) == len(at), "%s has %d of our records, the clients' appearances %d (every id stays on the server)", what, len(st), len(at))
	for i := 0; i < len(at) && i < len(st); i++ {
		a, s := at[i], st[i]
		ida, _ := recordID(a.data)
		ids, _ := recordID(s.data)
		key := fmt.Sprintf("%s %d", map[int]string{1: "object", 2: "outfit", 3: "effect"}[a.num], ida)
		c.ok(a.num == s.num && ida == ids, "%s: our record %d is field %d id %d, the clients' %s", what, i, s.num, ids, key)
		if a.num != 1 || !off[ida] {
			c.ok(bytes.Equal(a.raw, s.raw), "%s: %s differs from the clients' (only a Market trade id may differ, where the source says serverMarket false)", what, key)
			continue
		}
		af, _ := parseFields(a.data)
		sf, _ := parseFields(s.data)
		c.ok(len(af) == len(sf), "%s: %s has other fields than the clients'", what, key)
		for j := 0; j < len(af) && j < len(sf); j++ {
			if af[j].num != 3 || sf[j].num != 3 {
				c.ok(bytes.Equal(af[j].raw, sf[j].raw), "%s: %s differs from the clients' outside its flags", what, key)
				continue
			}
			afl, _ := parseFields(af[j].data)
			sfl, _ := parseFields(sf[j].data)
			c.ok(len(afl) == len(sfl), "%s: %s has other flags than the clients'", what, key)
			for k := 0; k < len(afl) && k < len(sfl); k++ {
				x, y := afl[k], sfl[k]
				if x.num != 36 || y.num != 36 {
					c.ok(bytes.Equal(x.raw, y.raw), "%s: %s's flag %d differs from the clients'", what, key, x.num)
					continue
				}
				xm, _ := parseFields(x.data)
				ym, _ := parseFields(y.data)
				var kept [][]byte
				had := false
				for _, z := range xm {
					if z.num == 2 {
						had = true
						continue
					}
					kept = append(kept, z.raw)
				}
				same := len(kept) == len(ym)
				for q := 0; same && q < len(kept); q++ {
					same = bytes.Equal(kept[q], ym[q].raw)
				}
				c.ok(had, "%s: %s has no Market trade id in the clients' appearances to leave out", what, key)
				c.ok(same, "%s: %s's Market row is not the clients' without its trade id", what, key)
			}
		}
	}
}

// verifyServerCopy: a build's server copy (srv: its bytes, nil when the manifest names none) against what its sources
// ask for now: a copy exactly when a source keeps its Market trading off the server, the manifest listing exactly
// those objects, the copy named by its own SHA-256 and field by field the clients' appearances without those trade
// ids (verifyServer)
func verifyServerCopy(c *checker, m *manifest, app []byte, b *base, specs []*objectSpec, srv []byte) {
	want := offKeys(specs)
	c.ok(strings.Join(m.ServerMarketOff, ",") == strings.Join(want, ","), "the manifest keeps Market trading off the server for [%s], the sources for [%s]: build again", strings.Join(m.ServerMarketOff, ", "), strings.Join(want, ", "))
	if len(want) == 0 {
		c.ok(m.Files.ServerAppearances == "", "the manifest names a server copy (%s), but no source keeps its Market trading off the server", m.Files.ServerAppearances)
		return
	}
	c.ok(m.Files.ServerAppearances != "", "the sources keep Market trading off the server (serverMarket false), but this build has no server copy: build again")
	if m.Files.ServerAppearances == "" {
		return
	}
	c.ok(srv != nil, "the server copy %s is missing", m.Files.ServerAppearances)
	if srv == nil {
		return
	}
	c.ok(m.Files.ServerAppearances == "appearances-"+sha(srv)+".dat", "the server copy's name does not carry its SHA-256")
	verifyServer(c, app, srv, len(b.appBytes), specs, "the server copy")
}

// readServerCopy: a build folder's server copy, nil when its manifest names none
func readServerCopy(dir string, m *manifest) ([]byte, error) {
	if m.Files.ServerAppearances == "" {
		return nil, nil
	}
	d, err := os.ReadFile(filepath.Join(dir, m.Files.ServerAppearances))
	if err != nil {
		return nil, fmt.Errorf("the build's server copy: %w", err)
	}
	return d, nil
}

// heldByInstall: whether a server file holds what an install of manifest m wrote, or could have: its server copy when
// m names one (known by the SHA-256 in its name: the copy is never kept in the client), or the clients' appearances app
// (what an install without a copy writes, and what a git checkout of a tracked server file may put back)
func heldByInstall(cur []byte, m *manifest, app []byte) bool {
	if m == nil || cur == nil {
		return false
	}
	if app != nil && bytes.Equal(cur, app) {
		return true
	}
	return m.Files.ServerAppearances != "" && m.Files.ServerAppearances == "appearances-"+sha(cur)+".dat"
}

// marketTurnedOn: the objects the installed manifest keeps off the server's Market whose record in the new server file
// srv has a Market trade id again (an object moved to "noMarket", or gone from the build, is not traded: not counted)
func marketTurnedOn(prev *manifest, srv []byte) []string {
	if prev == nil {
		return nil
	}
	var on []string
	for _, k := range prev.ServerMarketOff {
		var id int
		if _, err := fmt.Sscanf(k, "object:%d", &id); err != nil {
			continue
		}
		if rec := findRecord(srv, 1, id); rec != nil {
			if trade, _ := tradeable(rec); trade {
				on = append(on, k)
			}
		}
	}
	sort.Strings(on)
	return on
}

// findRecord: the record (field kind, id) of an appearances file, nil when absent (the last one: protobuf merges a
// repeated field in order, and ours are appended after CipSoft's)
func findRecord(app []byte, kind, id int) []byte {
	fs, err := parseFields(app)
	if err != nil {
		return nil
	}
	var out []byte
	for _, f := range fs {
		if f.num != kind || f.wire != 2 {
			continue
		}
		if rid, err := recordID(f.data); err == nil && rid == id {
			out = f.data
		}
	}
	return out
}

// checkAllowServerMarket: every -allow-server-market name must be an object this install turns back on (a mistyped id
// is no acknowledgement), and "all" only when it turns some on
func checkAllowServerMarket(allow map[string]bool, on []string) error {
	if allow["all"] && len(on) == 0 {
		return errors.New("-allow-server-market all, but this install turns no Market trading back on")
	}
	turned := map[string]bool{}
	for _, k := range on {
		turned[k] = true
	}
	var unused []string
	for k := range allow {
		if k != "all" && !turned[k] {
			unused = append(unused, k)
		}
	}
	if len(unused) > 0 {
		sort.Strings(unused)
		return fmt.Errorf("-allow-server-market names %s, which this install does not turn back on", strings.Join(unused, ", "))
	}
	var refused []string
	for _, k := range on {
		if !allow[k] && !allow["all"] {
			refused = append(refused, k)
		}
	}
	if len(refused) > 0 {
		return fmt.Errorf("this build turns Market trading back on for %s, which the installed copy keeps off the server (the owner's R12: until the outdated-client check is live, a Market offer breaks every login of a client without our objects). If the owner decided so, name them with -allow-server-market (or all); if a source lost its \"serverMarket\": false by mistake, put it back", strings.Join(refused, ", "))
	}
	return nil
}
