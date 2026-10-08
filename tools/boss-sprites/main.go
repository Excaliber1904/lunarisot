// boss-sprites: LunarisOT's pipeline for new objects in the 15.11 client assets: bosses (outfits with a Bosstiary
// race), items (animated objects with Market data, forge classification and light) and spell effects, in both clients
// and the server's appearances file. S1 chat, 2026-10-07 (deploy/quest-chats/S1-BOSS-SPRITES.md); how to use it:
// deploy/BOSS-SPRITES.md; the research behind it: deploy/content-research/S1-boss-research.md.
//
// CipSoft's bytes are never changed: our records are appended (protobuf merges repeated fields), our pictures go in new
// sprite sheets in CipSoft's exact format, the catalog and assets.json get text-level additions. Nothing is downloaded.
//
// Build (offline, never downloads; the exe stays out of git):
//
//	cd tools\boss-sprites
//	$env:GOPROXY='off'; $env:GOTOOLCHAIN='local'; $env:GOFLAGS='-mod=mod'
//	..\go\bin\go.exe build -o boss-sprites.exe .
//
// Commands (paths may be relative to the repository root, which is the working folder):
//
//	build    [-client client] [-src deploy\assets\lunaris] [-out deploy\out\boss-sprites\build] [-test] [-with-held <names>]
//	verify   [-client client] [-src ...] [-out <build folder>] | -installed <client folder>
//	install  -out <build folder> [-client client] [-src ...] [-server a.dat,b.dat] [-backup backups\client-assets] [-allow-test]
//	         [-allow-remove kind:id,...] [-allow-server-market kind:id,...|all]
//	uninstall [-client client] [-backup backups\client-assets] -allow-remove kind:id,...|all
//	recover  [-client client]   (after an install or uninstall cut off by a crash: every file back as before it)
//	release  -out <folder> [-list deploy\release\release-list.json] [-client client] [-src ...]   (the client files that
//	         reach players: CipSoft's base plus what the release list launches, and the server's appearances; release.go)
//	release-check -server <appearances.dat> -assets <dir>[;<dir>...] [-files <dir>[;...]] [-list ...] [-src ...]
//	         (before anything is packed: no id of ours the list does not launch, no server object a package lacks;
//	         release_check.go)
//	diff     <appearances a> <appearances b>
//	render   -assets <dir>[;<dir>...] -kind outfit|object|effect -id N -out <prefix>
//	art lean|outline|palette  -in <png> -out <png> [-k 0.7] [-base -1] [-offset -1] [-color 040404] [-palette <png>]
//	art check <frames folder>
//	art quality [-frames <folder>[,<folder>...]] [-outfits <id>[,<id>...]] [-assets client\assets] [-csv <file>]
//
// A source whose object.json has "hold" waits for the owner's approval: a build leaves it out unless -with-held names
// it (review pictures), install never puts one in, and install and uninstall never remove an installed object that
// -allow-remove does not name (S2's review of the install and its adversarial review, 2026-10-07; install.go).
// An item with "serverMarket": false keeps its Market row in both clients and loses its trade id in the server's
// appearances (Canary: its type kept, ware id 0, no Market): the build writes a server copy, which install writes to
// the server files only, and turns back on only with -allow-server-market (server.go; the owner's R12).
package main

import (
	"encoding/json"
	"flag"
	"fmt"
	"image"
	"image/color"
	"image/draw"
	"image/png"
	"io"
	"os"
	"path/filepath"
	"strconv"
	"strings"
)

func decodeAnyPNG(r io.Reader) (*image.NRGBA, error) {
	src, err := png.Decode(r)
	if err != nil {
		return nil, err
	}
	img := image.NewNRGBA(image.Rect(0, 0, src.Bounds().Dx(), src.Bounds().Dy()))
	draw.Draw(img, img.Bounds(), src, src.Bounds().Min, draw.Src)
	return img, nil
}

func readAnyPNG(path string) (*image.NRGBA, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	return decodeAnyPNG(f)
}

func die(format string, a ...any) {
	fmt.Fprintf(os.Stderr, "boss-sprites: "+format+"\n", a...)
	os.Exit(1)
}

func splitList(s string) []string {
	var out []string
	for _, p := range strings.FieldsFunc(s, func(r rune) bool { return r == ',' || r == ';' }) {
		if p = strings.TrimSpace(p); p != "" {
			out = append(out, p)
		}
	}
	return out
}

// parse: every argument must be a flag (review M8: a stray word used to end the flags silently, and the rest, a
// -client among them, fell back to the real client folder), and no text value may be a flag (review 2: "-server
// -allow-test" made a server file named -allow-test)
func parse(fs *flag.FlagSet, args []string) {
	_ = fs.Parse(args)
	if fs.NArg() > 0 {
		die("unexpected argument %q (every value needs its -flag; lists are comma-separated without spaces)", fs.Arg(0))
	}
	if err := flagValueProblem(fs); err != nil {
		die("%v", err)
	}
}

// flagValueProblem: a text flag whose value starts with "-" took the next flag as its value
func flagValueProblem(fs *flag.FlagSet) error {
	var problem error
	fs.Visit(func(f *flag.Flag) {
		g, ok := f.Value.(flag.Getter)
		if !ok || problem != nil {
			return
		}
		if s, ok := g.Get().(string); ok && strings.HasPrefix(s, "-") {
			problem = fmt.Errorf("-%s %q: that is a flag, not a value (was the value left out?)", f.Name, s)
		}
	})
	return problem
}

// loadAll: the sources, a held one only when withHeld names it (spec.go stageSpecs), plus the throwaway test objects
// for a test build
func loadAll(src string, test bool, withHeld []string) []*objectSpec {
	specs, skipped, err := loadSources(src, withHeld)
	if err != nil {
		die("%v", err)
	}
	for _, s := range skipped {
		fmt.Println("left out:", s)
	}
	if test {
		specs = append(specs, testSpecs()...)
	}
	return specs
}

// stillHeld: the names a build's manifest took with -with-held that the sources still hold (one approved since is
// an ordinary source now; the second review, N5b: verify died naming a "-with-held" it had never been given)
func stillHeld(src string, names []string) []string {
	specs, err := decodeSpecs(src)
	if err != nil {
		die("%v", err)
	}
	held := map[string]bool{}
	for _, s := range specs {
		if s.Hold != nil {
			held[heldKey(s)] = true
		}
	}
	var out []string
	for _, n := range names {
		if held[n] {
			out = append(out, n)
		}
	}
	return out
}

// buildStage: what a build folder's manifest says it was made from: a test build, and the held sources it took
func buildStage(dir string) (test bool, held []string) {
	raw, err := os.ReadFile(filepath.Join(dir, "lunaris-assets.json"))
	if err != nil {
		return false, nil
	}
	var m manifest
	if json.Unmarshal(raw, &m) != nil {
		return false, nil
	}
	return m.Test, m.HeldObjects
}

// parseAllowList: "-<flag> object:64012,race:10001" (or "all") as a set, each id written as the tool writes it
func parseAllowList(flag, s string) (map[string]bool, error) {
	out := map[string]bool{}
	for _, k := range splitList(s) {
		if k == "all" {
			out[k] = true
			continue
		}
		kind, id, ok := strings.Cut(k, ":")
		if _, known := idRanges[kind]; !ok || !known {
			return nil, fmt.Errorf("-%s %q: name each as kind:id (object, outfit, effect or race), or all", flag, k)
		}
		n, err := strconv.Atoi(id)
		if err != nil {
			return nil, fmt.Errorf("-%s %q: the id is not a number", flag, k)
		}
		out[fmt.Sprintf("%s:%d", kind, n)] = true
	}
	return out, nil
}

// parseAllowRemove: -allow-remove's list (the tool stops on a malformed one)
func parseAllowRemove(s string) map[string]bool {
	out, err := parseAllowList("allow-remove", s)
	if err != nil {
		die("%v", err)
	}
	return out
}

// installOptsFromFlags: install's options from its flags (-src, -allow-remove, -allow-server-market)
func installOptsFromFlags(src, allowRemove, allowServerMarket string) (installOpts, error) {
	rm, err := parseAllowList("allow-remove", allowRemove)
	if err != nil {
		return installOpts{}, err
	}
	sm, err := parseAllowList("allow-server-market", allowServerMarket)
	if err != nil {
		return installOpts{}, err
	}
	return installOpts{holdRoots: []string{src}, allowRemove: rm, allowServerMarket: sm}, nil
}

func parseColor(s string) color.NRGBA {
	v, err := strconv.ParseUint(strings.TrimPrefix(s, "#"), 16, 32)
	if err != nil || len(strings.TrimPrefix(s, "#")) != 6 {
		die("a colour is six hex digits, not %q", s)
	}
	return color.NRGBA{uint8(v >> 16), uint8(v >> 8), uint8(v), 255}
}

func report(c *checker) {
	for _, n := range c.notes {
		fmt.Println(n)
	}
	fmt.Printf("verify: %d checks, %d failed\n", c.checks, len(c.fails))
	for _, f := range c.fails {
		fmt.Println("  FAIL", f)
	}
}

func main() {
	if len(os.Args) < 2 {
		die("a command: build, verify, install, uninstall, diff, render, art (see the head of main.go)")
	}
	cmd, args := os.Args[1], os.Args[2:]
	progress = func(s string) { fmt.Println(s) }
	defSrc := filepath.Join("deploy", "assets", "lunaris")
	defOut := filepath.Join("deploy", "out", "boss-sprites", "build")
	switch cmd {
	case "build":
		fs := flag.NewFlagSet("build", flag.ExitOnError)
		client := fs.String("client", "client", "the client folder (assets\\ and assets.json inside)")
		src := fs.String("src", defSrc, "our objects' sources")
		out := fs.String("out", defOut, "the build folder (separate from the client)")
		test := fs.Bool("test", false, "add the throwaway test objects (outfit 4999, item 64999, effect 1099, race 10999)")
		withHeld := fs.String("with-held", "", "held sources to take too, by folder or kind:id, comma-separated (review pictures only: install refuses held objects)")
		parse(fs, args)
		dir, err := safeOut(*out, *client)
		if err != nil {
			die("%v", err)
		}
		if err := checkUnlocked(*client); err != nil {
			die("%v", err)
		}
		b, err := resolveBase(*client)
		if err != nil {
			die("%v", err)
		}
		// a hold on an object this client has installed: the build would drop it (the install's review, H2); a review
		// build that takes it with -with-held may (its second review, N4: new art for an installed id; install refuses
		// review builds)
		holds, err := allHolds([]string{*src})
		if err != nil {
			die("%v", err)
		}
		taken, err := heldTaken(*src, splitList(*withHeld))
		if err != nil {
			die("%v", err)
		}
		for k := range taken {
			delete(holds, k)
		}
		if bad := heldButInstalled(b.prev, holds); len(bad) > 0 {
			die("installed objects are on hold in the sources: %s. A build without them would remove them from the next install: take the hold off and keep the installed frames as their source (stage new art in deploy\\assets\\drafts), or name them with -with-held for a review build", strings.Join(bad, ", "))
		}
		specs := loadAll(*src, *test, splitList(*withHeld))
		res, err := build(b, specs, *test)
		if err != nil {
			die("%v", err)
		}
		tmp, err := writeBuild(dir, res)
		if err != nil {
			die("%v", err)
		}
		c := verifyBuild(tmp, b, specs)
		for _, l := range res.report {
			fmt.Println(l)
		}
		report(c)
		if len(c.fails) > 0 {
			failed := dir + ".failed"
			if err := clearOurs(failed); err != nil {
				die("the build did not verify, nothing published; it stays in %s (%v)", tmp, err)
			}
			if err := os.Rename(tmp, failed); err != nil {
				die("the build did not verify, nothing published; it stays in %s (%v)", tmp, err)
			}
			die("the build did not verify: kept for inspection in %s, nothing published", failed)
		}
		if err := publish(tmp, dir); err != nil {
			die("%v", err)
		}
		fmt.Println("published to", dir)
	case "verify":
		fs := flag.NewFlagSet("verify", flag.ExitOnError)
		client := fs.String("client", "client", "the client folder the build was made from")
		src := fs.String("src", defSrc, "our objects' sources (every frame is compared)")
		out := fs.String("out", defOut, "the build folder")
		installed := fs.String("installed", "", "verify an installed client folder instead of a build")
		parse(fs, args)
		target := *client
		if *installed != "" {
			target = *installed
		}
		if err := checkUnlocked(target); err != nil {
			die("%v", err)
		}
		var c *checker
		if *installed != "" {
			m, err := readManifest(*installed)
			if err != nil || m == nil {
				die("%s: nothing of ours is installed (%v)", *installed, err)
			}
			// a hold on an installed object: say so, not "has no source" (the second review, N5c)
			holds, err := allHolds([]string{*src})
			if err != nil {
				die("%v", err)
			}
			if bad := heldButInstalled(m, holds); len(bad) > 0 {
				die("installed objects are on hold in the sources: %s. Take the hold off and keep the installed frames as their source (stage new art in deploy\\assets\\drafts)", strings.Join(bad, ", "))
			}
			c = verifyInstalled(*installed, loadAll(*src, m.Test, stillHeld(*src, m.HeldObjects)))
		} else {
			b, err := resolveBase(*client)
			if err != nil {
				die("%v", err)
			}
			test, held := buildStage(*out)
			c = verifyBuild(*out, b, loadAll(*src, test, stillHeld(*src, held)))
		}
		report(c)
		if len(c.fails) > 0 {
			os.Exit(1)
		}
	case "install":
		fs := flag.NewFlagSet("install", flag.ExitOnError)
		out := fs.String("out", defOut, "the build folder")
		client := fs.String("client", "client", "the client folder")
		src := fs.String("src", defSrc, "our objects' sources (every frame is compared again)")
		server := fs.String("server", "", "the server's appearances file(s), comma-separated")
		backup := fs.String("backup", filepath.Join("backups", "client-assets"), "where replaced files are kept")
		allowTest := fs.Bool("allow-test", false, "let a TEST build in (proof runs on scratch copies only)")
		allowRemove := fs.String("allow-remove", "", "installed objects this build may remove, kind:id comma-separated (an item removed is gone from every player who owns one)")
		allowServerMarket := fs.String("allow-server-market", "", "objects whose Market trading the installed server copy keeps off and this build turns back on, kind:id comma-separated or all (the owner's R12)")
		parse(fs, args)
		test, held := buildStage(*out)
		if len(held) > 0 { // (install refuses it too; said here before the sources are read: the second review, N5b)
			die("this is a review build: it took held sources with -with-held (%s), and a held object never goes in. Build again without -with-held", strings.Join(held, ", "))
		}
		opts, err := installOptsFromFlags(*src, *allowRemove, *allowServerMarket)
		if err != nil {
			die("%v", err)
		}
		log, err := install(*out, *client, splitList(*server), loadAll(*src, test, nil), *backup, *allowTest, opts)
		for _, l := range log {
			fmt.Println(l)
		}
		if err != nil {
			die("%v", err)
		}
	case "uninstall":
		fs := flag.NewFlagSet("uninstall", flag.ExitOnError)
		client := fs.String("client", "client", "the client folder")
		backup := fs.String("backup", filepath.Join("backups", "client-assets"), "where replaced files are kept")
		allowRemove := fs.String("allow-remove", "", "every installed object, kind:id comma-separated, or all (an item removed is gone from every player who owns one)")
		parse(fs, args)
		// (the server files are the ones the install recorded in the manifest)
		log, err := uninstall(*client, *backup, parseAllowRemove(*allowRemove))
		for _, l := range log {
			fmt.Println(l)
		}
		if err != nil {
			die("%v", err)
		}
	case "release":
		// the client files that reach players, from the release list (release.go; the owner's D101)
		fs := flag.NewFlagSet("release", flag.ExitOnError)
		list := fs.String("list", filepath.Join("deploy", "release", "release-list.json"), "the release list")
		client := fs.String("client", "client", "the client folder (only read)")
		src := fs.String("src", defSrc, "our objects' sources (a launch entry names their folders)")
		out := fs.String("out", "", "the release folder (a scratch folder: client\\, server\\appearances.dat, release.json)")
		parse(fs, args)
		if *out == "" {
			die("release needs -out (a scratch folder, e.g. deploy\\out\\release\\files)")
		}
		log, err := releaseBuild(*list, *client, *src, *out)
		for _, l := range log {
			fmt.Println(l)
		}
		if err != nil {
			die("%v", err)
		}
	case "release-check":
		// what reaches players, checked before anything is packed (release_check.go; deploy\build-bundle.ps1)
		fs := flag.NewFlagSet("release-check", flag.ExitOnError)
		list := fs.String("list", filepath.Join("deploy", "release", "release-list.json"), "the release list")
		src := fs.String("src", defSrc, "our objects' sources (the launched ones' ids)")
		server := fs.String("server", "", "the server's appearances that ship")
		assets := fs.String("assets", "", "the assets folders that ship, ';'-separated (each package's, the creature pictures')")
		files := fs.String("files", "", "more folders that ship, ';'-separated (a package's root: no install tool's file)")
		parse(fs, args)
		if *server == "" || *assets == "" {
			die("release-check needs -server and -assets")
		}
		problems, err := releaseCheck(*list, *src, *server, splitList(*assets), splitList(*files))
		if err != nil {
			die("%v", err)
		}
		for _, p := range problems {
			fmt.Println("  HELD:", p)
		}
		fmt.Printf("release-check: %d assets folder(s) and the server's appearances, %d problem(s)\n", len(splitList(*assets)), len(problems))
		if len(problems) > 0 {
			os.Exit(1)
		}
	case "recover":
		fs := flag.NewFlagSet("recover", flag.ExitOnError)
		client := fs.String("client", "client", "the client folder")
		parse(fs, args)
		log, err := recoverClient(*client)
		for _, l := range log {
			fmt.Println(l)
		}
		if err != nil {
			die("%v", err)
		}
	case "diff":
		if len(args) != 2 {
			die("diff <appearances a> <appearances b>")
		}
		a, err := os.ReadFile(args[0])
		if err != nil {
			die("%v", err)
		}
		b, err := os.ReadFile(args[1])
		if err != nil {
			die("%v", err)
		}
		lines, err := diffAppearances(a, b)
		if err != nil {
			die("%v", err)
		}
		for _, l := range lines {
			fmt.Println(l)
		}
	case "render":
		fs := flag.NewFlagSet("render", flag.ExitOnError)
		dirs := fs.String("assets", filepath.Join("client", "assets"), "asset folders, ';'-separated (a build folder first)")
		kind := fs.String("kind", "outfit", "outfit, object or effect")
		id := fs.Int("id", 0, "the id")
		out := fs.String("out", "", "the output prefix")
		parse(fs, args)
		if *out == "" || *id == 0 {
			die("render needs -id and -out")
		}
		a, err := openAssets(splitList(*dirs))
		if err != nil {
			die("%v", err)
		}
		files, err := render(a, *kind, *id, *out)
		if err != nil {
			die("%v", err)
		}
		for _, f := range files {
			fmt.Println("written", f)
		}
	case "art":
		if len(args) < 1 {
			die("art lean|outline|palette|check|quality ...")
		}
		sub := args[0]
		if sub == "quality" {
			// S1d: our frames and real outfits measured the same way (art_quality.go); warnings against CipSoft's range
			fs := flag.NewFlagSet("art quality", flag.ExitOnError)
			frames := fs.String("frames", "", "our frame folders, comma-separated")
			outfits := fs.String("outfits", "", "real outfits to measure (the reference), comma-separated ids")
			dirs := fs.String("assets", filepath.Join("client", "assets"), "asset folders for -outfits, ';'-separated")
			csvOut := fs.String("csv", "", "every frame's numbers into this CSV file")
			parse(fs, args[1:])
			if *frames == "" && *outfits == "" {
				die("art quality needs -frames or -outfits")
			}
			var all []qualityFrame
			for _, d := range splitList(*frames) {
				fr, err := qualityOfFolder(d)
				if err != nil {
					die("%v", err)
				}
				all = append(all, fr...)
			}
			if *outfits != "" {
				a, err := openAssets(splitList(*dirs))
				if err != nil {
					die("%v", err)
				}
				for _, s := range splitList(*outfits) {
					id, err := strconv.Atoi(s)
					if err != nil {
						die("an outfit id is a number, not %q", s)
					}
					fr, err := qualityOfOutfit(a, id)
					if err != nil {
						die("%v", err)
					}
					all = append(all, fr...)
				}
			}
			if *csvOut != "" {
				var b strings.Builder
				b.WriteString(qualityCSVHeader + "\n")
				for _, f := range all {
					b.WriteString(f.csv() + "\n")
				}
				if err := os.WriteFile(*csvOut, []byte(b.String()), 0o644); err != nil {
					die("%v", err)
				}
				fmt.Println("written", *csvOut)
			}
			lines, warn := qualityReport(all)
			for _, l := range lines {
				fmt.Println(l)
			}
			fmt.Printf("%d warnings\n", warn)
			return
		}
		if sub == "check" {
			if len(args) != 2 {
				die("art check <frames folder>")
			}
			lines, warn, err := checkFrames(args[1])
			if err != nil {
				die("%v", err)
			}
			for _, l := range lines {
				fmt.Println(l)
			}
			fmt.Printf("%d warnings\n", warn)
			return
		}
		fs := flag.NewFlagSet("art "+sub, flag.ExitOnError)
		in := fs.String("in", "", "input PNG")
		out := fs.String("out", "", "output PNG")
		k := fs.Float64("k", 0.7, "lean: pixels left per pixel of height (0.7 player-sized figures, about 0.45 tall ones)")
		baseRow := fs.Int("base", -1, "lean: the feet's row (-1 = the lowest drawn row)")
		offset := fs.Int("offset", -1, "lean: the sub-pixel offset 0-7 (4 = the centre; -1 = the least ragged silhouette)")
		col := fs.String("color", "040404", "outline: the colour")
		palPath := fs.String("palette", "", "palette: a picture whose colours are the palette")
		parse(fs, args[1:])
		src, err := readAnyPNG(*in)
		if err != nil {
			die("%v", err)
		}
		var res *image.NRGBA
		switch sub {
		case "lean":
			var used int
			if res, used, err = leanOffset(src, *k, *baseRow, *offset); err != nil {
				die("%v", err)
			}
			fmt.Printf("lean k %.2f at sub-pixel offset %d\n", *k, used)
		case "outline":
			res = outlineImg(src, parseColor(*col))
		case "palette":
			p, err := readAnyPNG(*palPath)
			if err != nil {
				die("%v", err)
			}
			pal := paletteOf(p)
			if len(pal) == 0 {
				die("the palette picture has no colours")
			}
			res = applyPalette(src, pal)
		default:
			die("art %s: unknown", sub)
		}
		if err := savePNG(*out, res); err != nil {
			die("%v", err)
		}
		fmt.Println("written", *out)
	default:
		die("unknown command %q", cmd)
	}
}
