<?php
// The mutation check of tools/boss-sprites (S1, 2026-10-07): every safety check of the tool is broken on purpose, one
// at a time, in a copy in the temp folder; the test written for it must then fail. A test that still passes proves
// nothing (CLAUDE.md section 4), and three did before their tests were tightened. Run it after changing a check or
// its test:  tools\php\php.exe tools\boss-sprites\mutation-check.php
// "NO MATCH" means the code moved: update that line's old text here. Offline (GOPROXY=off), Windows.
$repo = dirname(__DIR__, 2);
$src = __DIR__;
$go = $repo . '\\tools\\go\\bin\\go.exe';
$work = sys_get_temp_dir() . '\\boss-sprites-mutation';
putenv('GOPROXY=off');
putenv('GOTOOLCHAIN=local');
putenv('GOFLAGS=-mod=mod');
putenv('GOPATH=' . $repo . '\\tools\\gopath');
putenv('GOCACHE=' . $repo . '\\tools\\gocache');

function removeTree(string $dir): void
{
	if (!is_dir($dir)) {
		return;
	}
	foreach (scandir($dir) as $f) {
		if ($f === '.' || $f === '..') {
			continue;
		}
		$p = $dir . DIRECTORY_SEPARATOR . $f;
		is_dir($p) ? removeTree($p) : unlink($p);
	}
	rmdir($dir);
}

// name, file, the text as it is, the broken text, the test that must fail
$M = [
  // build folders and -out (review H2, review 2 R1)
  ['-out never inside or around the client (identity)', 'build.go', "\tif within(ao, client) || within(client, ao) {", "\tif false && (within(ao, client) || within(client, ao)) {", 'TestBuildOutRefusesAJunctionToTheClient'],
  ['a build folder needs its marker', 'build.go', "\tif _, err := os.Stat(filepath.Join(dir, buildMarker)); err != nil {\n\t\treturn notOurs(\"no \" + buildMarker)\n\t}", "\t// (mutated)", 'TestBuildFolderNeedsItsMarkerAndOnlyItsFiles'],
  ['a build folder holds only listed files', 'build.go', "\t\tcase ourFileName.MatchString(e.Name()) && listed[e.Name()]:", "\t\tcase ourFileName.MatchString(e.Name()):", 'TestBuildFolderNeedsItsMarkerAndOnlyItsFiles'],
  ['a file is not a build folder', 'build.go', "\tif !fi.IsDir() {", "\tif !fi.IsDir() && false {", 'TestSafeOut'],
  ['clearOurs deletes only our folders', 'build.go', "\tif err := checkOurs(dir); err != nil {\n\t\treturn err\n\t}\n\treturn os.RemoveAll(dir)", "\treturn os.RemoveAll(dir)", 'TestSafeOut'],
  // the build against its sources (M1-M3)
  ['M1 a test build needs -allow-test', 'install.go', "if m.Test && !allowTest {", "if false && m.Test && !allowTest {", 'TestTestBuildNeedsAllowTest'],
  ['M2 every frame compared with its source', 'verify.go', "c.ok(samePixels(img, sg.frames[p][d]),", "c.ok(true || samePixels(img, sg.frames[p][d]),", 'TestInstallRefusesAStaleBuild'],
  ['the whole record as its source gives it now', 'verify.go', "c.ok(err == nil && bytes.Equal(want, rec),", "c.ok(true || err == nil && bytes.Equal(want, rec),", 'TestInstallRefusesAChangedFlag'],
  ['the race as its source gives it now', 'verify.go', "c.ok(ok && r.num == want && bytes.Equal(r.data, encodeRace(s.Race, s.ID)),", "c.ok(true || ok && r.num == want && bytes.Equal(r.data, encodeRace(s.Race, s.ID)),", 'TestInstallRefusesAChangedFlag'],
  ['every source is in the build', 'verify.go', "c.ok(ourRecords[k] != nil, \"%s (%s) is not in the build", "c.ok(true || ourRecords[k] != nil, \"%s (%s) is not in the build", 'TestInstallRefusesABuildWithoutANewSource'],
  ['M3 the sources folder must exist', 'spec.go', "\t\treturn nil, fmt.Errorf(\"the sources folder %s: %w\", root, err)", "\t\treturn nil, nil", 'TestSourcesRequired'],
  ['M3 a record without a source fails', 'verify.go', "c.ok(s != nil, \"%s has no source", "c.ok(true || s != nil, \"%s has no source", 'TestSourcesRequired'],
  ['4096 sprites at most', 'verify.go', "c.ok(total <= 4096,", "c.ok(true || total <= 4096,", 'TestMoreThan4096SpritesRefused'],
  // the texts (H1, R7)
  ['H1 install composes from the current client', 'install.go',
   "\tcatalog, assets, roles, err := composeTexts(b, m, data)\n\tif err != nil {\n\t\treturn nil, err\n\t}\n",
   "\tcatalog, assets, roles, err := composeTexts(b, m, data)\n\tif err != nil {\n\t\treturn nil, err\n\t}\n\tif cb, e := os.ReadFile(filepath.Join(buildDir, \"catalog-content.json\")); e == nil {\n\t\tcatalog = string(cb)\n\t}\n\tif ab, e := os.ReadFile(filepath.Join(buildDir, \"assets.json\")); e == nil {\n\t\tassets = string(ab)\n\t}\n",
   'TestInstallKeepsOtherChatsEntries'],
  ['entries matched as JSON, not as text', 'catalog.go',
   "\tvar m map[string]any\n\tif json.Unmarshal([]byte(obj), &m) != nil {\n\t\treturn \"\"\n\t}\n\ts, _ := m[key].(string)\n\treturn s",
   "\ti := strings.Index(obj, `\"`+key+`\":\"`)\n\tif i < 0 {\n\t\treturn \"\"\n\t}\n\trest := obj[i+len(key)+4:]\n\treturn rest[:strings.Index(rest, `\"`)]",
   'TestAssetsJSONWithOtherSpacing'],
  ['the top-level "files" only', 'build.go', "\t\t\tif depth != 1 || key != \"files\" {", "\t\t\tif key != \"files\" {", 'TestArrayStart'],
  ['the catalog names our appearances', 'compose.go', "c.ok(len(apps) == 1 && apps[0] == m.Files.Appearances", "c.ok(true || len(apps) == 1 && apps[0] == m.Files.Appearances", 'TestVerifyCatalogNamesOurFiles'],
  ['a sheet listed once in assets.json', 'compose.go', "\t\tif seen[s] {\n\t\t\tcontinue // the same picture twice", "\t\tif seen[s] && false {\n\t\t\tcontinue // the same picture twice", 'TestIdenticalSheets'],
  // changes, rollback, journal, recover, lock (M4, R3-R5)
  ['a file changes only if it holds what was read', 'install.go', "\tif w.check && (", "\tif false && w.check && (", 'TestInstallRefusesAConcurrentEdit'],
  ['M4 a failure puts everything back', 'install.go', "\t\tproblems := u.rollback()", "\t\tproblems := []string(nil)\n\t\t_ = u", 'TestInstallRollsBack'],
  ['a rollback keeps a later edit', 'install.go', "\t\tif shaOrEmpty(cur) != u.wrote[p] {", "\t\tif false && shaOrEmpty(cur) != u.wrote[p] {", 'TestRollbackKeepsALaterEdit'],
  ['recover puts files back', 'journal.go', "\t\tif err := writeAtomic(st.Path, old); err != nil {", "\t\tif err := error(nil); err != nil {", 'TestRecoverAfterACutOffReinstall'],
  ['recover keeps a later change', 'journal.go', "\t\tcase now != st.After:", "\t\tcase false && now != st.After:", 'TestRecoverReportsALaterChange'],
  ['the lock is exclusive', 'journal.go', "os.O_CREATE|os.O_EXCL|os.O_WRONLY", "os.O_CREATE|os.O_TRUNC|os.O_WRONLY", 'TestLockedClient'],
  ['install removes its lock', 'install.go', "\tunlock, err := lockClient(root, \"install\")\n\tif err != nil {\n\t\treturn nil, err\n\t}\n\tdefer func() {\n\t\tif err != errCutOff {\n\t\t\tunlock()\n\t\t}\n\t}()", "\tunlock, err := lockClient(root, \"install\")\n\tif err != nil {\n\t\treturn nil, err\n\t}\n\t_ = unlock", 'TestLockedClient'],
  ['build and verify refuse a locked client', 'journal.go', "\tif _, err := os.Stat(lockPath(root)); err == nil {", "\tif _, err := os.Stat(lockPath(root)); err == nil && false {", 'TestLockedClient'],
  // the server files (M5, M6, R2, R6)
  ['install: the client first, then the server', 'install.go', "\t\tchanges = append(changes, change{path: sp.path, data: ourServer, want: wantFile(sp.cur), what: what})", "\t\tchanges = append([]change{{path: sp.path, data: ourServer, want: wantFile(sp.cur), what: what}}, changes...)", 'TestServerOrder'],
  ['M5 uninstall: the server first, then the client', 'install.go', "\tchanges = append(changes, change{path: filepath.Join(ad, \"catalog-content.json\"), data: []byte(b.catalogText), want: wantFile(b.catalogRaw), what: \"catalog-content.json: CipSoft's names back, our sheets gone\"})", "\tchanges = append([]change{{path: filepath.Join(ad, \"catalog-content.json\"), data: []byte(b.catalogText), want: wantFile(b.catalogRaw), what: \"catalog-content.json: CipSoft's names back, our sheets gone\"}}, changes...)", 'TestServerOrder'],
  ['M6 install never overwrites a foreign server file', 'install.go', "\t\t\treturn nil, fmt.Errorf(\"%s holds neither CipSoft's base appearances (%s) nor our previous build: refusing to overwrite it\", s, b.appName)", "\t\t\tplan = append(plan, srvPlan{p, cur, false})", 'TestServerFileRules'],
  ['uninstall refuses a changed server file', 'install.go', "\t\t\treturn nil, fmt.Errorf(\"%s holds neither our appearances nor CipSoft's (someone changed it since our install): nothing was changed; put it right by hand first\", s.path)", "\t\t\t_ = s.path", 'TestUninstallRefusesAForeignServerFile'],
  ['R2 a copy never touches the real server files', 'install.go', "\tif m.Root != id {", "\tif m.Root != id && false {", 'TestCopyOfAnInstalledClientLeavesTheRealServer'],
  ['a replaced server folder is refused', 'install.go', "\t\tif err != nil || d != s.Dir {", "\t\tif err != nil || (d != s.Dir && false) {", 'TestServerFolderReplaced'],
  ['server paths relative (no user name)', 'install.go', "\t\trel, err := filepath.Rel(rr, sp.path)", "\t\t_ = rr\n\t\trel, err := sp.path, error(nil)", 'TestServerPathsRelativeAndCreatedKept'],
  ['a re-install keeps "created"', 'install.go', "srvPlan{p, cur, prevCreated[strings.ToLower(p)]}", "srvPlan{p, cur, false && prevCreated[strings.ToLower(p)]}", 'TestServerPathsRelativeAndCreatedKept'],
  ['one file under two names is one', 'install.go', "\t\tp := realPath(s)", "\t\tp := s", 'TestJunctionPairServerFiles'],
  ['R6 no server file inside the client', 'install.go', "\t\tif within(filepath.Dir(p), root) {", "\t\tif false && within(filepath.Dir(p), root) {", 'TestServerPathInsideTheClientRefused'],
  ['R2 undeletable files are listed', 'install.go', "\tif len(orphans) == 0 {\n\t\treturn nil\n\t}", "\tif true {\n\t\treturn nil\n\t}", 'TestUninstallListsOrphans'],
  ['a missing manifest is named', 'build.go', "if e.Last >= spriteStart && b.prev == nil {", "if false && e.Last >= spriteStart && b.prev == nil {", 'TestManifestMissingIsCaught'],
  // the records and flags (M7, C4)
  ['risky template flags refused', 'spec.go', "if why, risky := riskyTemplateFlags[f.num]; risky {", "if why, risky := riskyTemplateFlags[f.num]; risky && false {", 'TestFlagChecks'],
  ['extra pictures refused', 'spec.go', "\tif len(extra) > 0 {", "\tif len(extra) > 0 && false {", 'TestSpecValidation'],
  ['Market ids point at our item', 'appearance.go', "mm := withMarketIDs(m.b, own, own)", "mm := withMarketIDs(m.b, 34095, 34095)", 'TestBuildInstallUninstall'],
  ['NPC sale data never copied', 'appearance.go', "case 40, 41:", "case 41:", 'TestBuildInstallUninstall'],
  ['noMarket drops the Market row', 'appearance.go', "\t\tif f.NoMarket != nil && *f.NoMarket {", "\t\tif false && f.NoMarket != nil && *f.NoMarket {", 'TestNoMarket'],
  ['market and noMarket together refused', 'spec.go', "\tif f.NoMarket != nil && *f.NoMarket && f.Market != nil {", "\tif f.NoMarket != nil && *f.NoMarket && f.Market != nil && false {", 'TestNoMarket'],
  // a Market id of another object (S2's review, L4, S1d 2026-10-07)
  ['a Market id is this object or CipSoft\'s', 'spec.go', "\t\t\tif id != 0 && id != s.ID && !baseObjects[id] {", "\t\t\tif false && id != 0 && id != s.ID && !baseObjects[id] {", 'TestMarketIDOfAnotherObject'],
  ['another object is told apart', 'spec.go', "\t\tother := func(id int) bool { return id != 0 && id != s.ID }", "\t\tother := func(id int) bool { return id != 0 && id != s.ID && id < 0 }", 'TestMarketIDOfAnotherObject'],
  ['another trade id needs its why', 'spec.go', "\t\tif other(mk.TradeAs) && !reason {", "\t\tif false && other(mk.TradeAs) && !reason {", 'TestMarketIDOfAnotherObject'],
  ['another show id needs its why', 'spec.go', "\t\tif other(mk.ShowAs) && !reason {", "\t\tif false && other(mk.ShowAs) && !reason {", 'TestMarketIDOfAnotherObject'],
  ['a why needs a letter or digit', 'spec.go', "\t\treason := strings.IndexFunc(mk.Why, func(r rune) bool { return unicode.IsLetter(r) || unicode.IsDigit(r) }) >= 0", "\t\treason := strings.IndexFunc(mk.Why, func(r rune) bool { return unicode.IsLetter(r) || unicode.IsDigit(r) || r > 0 }) >= 0", 'TestMarketIDOfAnotherObject'],
  ['a why that explains nothing is refused', 'spec.go', "\t\tif given && !other(mk.TradeAs) && !other(mk.ShowAs) {", "\t\tif false && given && !other(mk.TradeAs) && !other(mk.ShowAs) {", 'TestMarketIDOfAnotherObject'],
  ['a blank why is not given', 'spec.go', "\t\tgiven := strings.TrimSpace(mk.Why) != \"\"", "\t\tgiven := mk.Why != \"\"", 'TestMarketIDOfAnotherObject'],
  ['the build checks every source\'s flags', 'build.go', "\t\tif err := checkFlags(s, baseIDs[1], flagsByID); err != nil {", "\t\tif err := checkFlags(s, baseIDs[1], flagsByID); false && err != nil {", 'TestBuildAndVerifyCheckTheFlags'],
  ['verify and install check the sources\' flags', 'verify.go', "\t\tc.ok(flagErr == nil, \"%s (%s): %v\", k, s.slug, flagErr)", "\t\tc.ok(true || flagErr == nil, \"%s (%s): %v\", k, s.slug, flagErr)", 'TestBuildAndVerifyCheckTheFlags'],
  ['M7 the race as CipSoft writes it', 'appearance.go', "\tlook.u(3, 0)\n", "\tlook.u(3, 0)\n\tlook.u(4, 0)\n", 'TestRaceMatchesCipSoftByteForByte'],
  // the command line (M8, R10)
  ['a text flag never takes a flag as its value', 'main.go', "if s, ok := g.Get().(string); ok && strings.HasPrefix(s, \"-\") {", "if s, ok := g.Get().(string); ok && strings.HasPrefix(s, \"-\") && false {", 'TestFlagValueThatIsAFlag'],
  // art check's outfit checks (S1b, lesson L37)
  ['the base stands on its own square', 'art.go', "if d.big && d.bx1 >= 0 && d.bx0 <= 30 {", "if false && d.big && d.bx1 >= 0 && d.bx0 <= 30 {", 'TestOutfitChecksWarnABaseInTheNextSquare'],
  ['one size in every direction', 'art.go', "if len(dirs) > 1 && maxMean > 0 && minMean*5 < maxMean*4 {", "if false && len(dirs) > 1 && maxMean > 0 && minMean*5 < maxMean*4 {", 'TestOutfitChecksWarnADirectionThatShrinks'],
  ['an even walk', 'art.go', "if lo < 10 || hi > 3*lo {", "if false && (lo < 10 || hi > 3*lo) {", 'TestOutfitChecksWarnAWalkThatPauses'],
  ['checkFrames reports the outfit checks', 'art.go', "\tol, ow := outfitChecks(imgs)\n\tql, qw := qualityChecks(imgs) // S1d: how cleanly each direction is drawn, against CipSoft's drawn bosses\n\treturn append(append(lines, ol...), ql...), warn + ow + qw, nil", "\tql, qw := qualityChecks(imgs)\n\treturn append(lines, ql...), warn + qw, nil", 'TestCheckFramesReportsTheOutfitChecks'],
  // art quality: how cleanly each direction is drawn, against CipSoft's drawn bosses (S1d)
  ['zigzag counts reversing row steps', 'art_quality.go', 'if have && s != 0 && prev != 0 && (s > 0) != (prev > 0) {', 'if have && s != 0 && prev != 0 && (s > 0) == (prev > 0) {', 'TestQualityMeasuresExact'],
  ['turns are 90 degrees or more', 'art_quality.go', 'if t >= 2 || t <= -2 {', 'if t >= 3 || t <= -3 {', 'TestQualityMeasuresExact'],
  ['the contour of every part of 12 px or more', 'art_quality.go', 'if sizes[id] >= 12 {', 'if sizes[id] >= 100000 {', 'TestQualityMeasuresExact'],
  ['a tip has one drawn neighbour', 'art_quality.go', 'if nb4 == 1 {', 'if nb4 == 0 {', 'TestQualityMeasuresExact'],
  ['a notch has 3 or 4 drawn neighbours', 'art_quality.go', 'if n >= 3 {', 'if n >= 4 {', 'TestQualityMeasuresExact'],
  ['a thin pixel has both sides empty', 'art_quality.go', 'if (!g.op(x-1, y) && !g.op(x+1, y)) || (!g.op(x, y-1) && !g.op(x, y+1)) {', 'if false && ((!g.op(x-1, y) && !g.op(x+1, y)) || (!g.op(x, y-1) && !g.op(x, y+1))) {', 'TestQualityMeasuresExact'],
  ['noise is 30 or more apart', 'art_quality.go', 'math.Abs(lum(c)-sum/8) >= 30', 'math.Abs(lum(c)-sum/8) >= 300', 'TestQualityMeasuresExact'],
  ['a doubled corner is a 2 x 2 of outline', 'art_quality.go', 'if g.outline(ax, ay) && g.outline(ax+1, ay) && g.outline(ax, ay+1) && g.outline(ax+1, ay+1) {', 'if false && g.outline(ax, ay) && g.outline(ax+1, ay) && g.outline(ax, ay+1) && g.outline(ax+1, ay+1) {', 'TestQualityMeasuresExact'],
  ['two limits passed warn', 'art_quality.go', 'case len(over) >= 2:', 'case len(over) >= 3:', 'TestQualityVerdict|TestQualityRaggedFigureWarns'],
  ['one limit passed is only a note', 'art_quality.go', 'one alone is common)", false', 'one alone is common)", true', 'TestQualityVerdict'],
  ['the limits as measured from CipSoft', 'art_quality.go', '{"zigzag", 11, func(q quality) float64 { return q.zigzag },', '{"zigzag", 12, func(q quality) float64 { return q.zigzag },', 'TestQualityLimits'],
  ['a limit is passed only above it', 'art_quality.go', 'if v := l.value(q); v > l.limit {', 'if v := l.value(q); v >= l.limit {', 'TestQualityLimits'],
  ['art check reports the quality', 'art.go', 'ql, qw := qualityChecks(imgs)', 'ql, qw := []string(nil), 0', 'TestCheckFramesReportsQuality'],
  // art lean: sheared at 8x through an edge-aware scaler, never by shifting finished rows (S1d, lesson L42)
  ['lean scales up with EPX, not a plain 8x', 'art.go', "\to := make([]uint32, 4*w*h)\n\tat := func(x, y int) uint32 {", "\to := make([]uint32, 4*w*h)\n\tfor i := range o {\n\t\to[i] = g[(i/(2*w)/2)*w+(i%(2*w))/2]\n\t}\n\tif len(o) > 0 {\n\t\treturn o\n\t}\n\tat := func(x, y int) uint32 {", 'TestLeanCleanerThanShiftingRows'],
  ['lean picks the least ragged offset', 'art.go', 'for _, off := range []int{4, 3, 5, 2, 6, 1, 7, 0} {', 'for _, off := range []int{4} {', 'TestLeanCleanerThanShiftingRows'],
  ['lean refuses a drawing leaving the canvas', 'art.go', 'if nx := float64(x) - s; g[y*w+x] != 0 && (nx < 0 || nx > float64(w-1)) {', 'if nx := float64(x) - s; false && g[y*w+x] != 0 && (nx < 0 || nx > float64(w-1)) {', 'TestLeanOffsetAndCanvas'],
  ['lean uses an asked offset', 'art.go', 'return sample(offset % 8), offset % 8, nil', 'return sample(4), 4, nil', 'TestLeanOffsetAndCanvas'],
  // what a build and an install may carry (S2's review of the install, M1 and M2, and its adversarial review; S1d,
  // 2026-10-07)
  ['a held source is taken only when named', 'spec.go', "\t\tif bySlug || byKey {", "\t\tif true || bySlug || byKey {", 'TestStageSpecs'],
  ['-with-held refuses a name that is no held source', 'spec.go', "\t\tif !named[n] {", "\t\tif false && !named[n] {", 'TestStageSpecs'],
  ['a hold needs its reason', 'spec.go', 'if strings.EqualFold(k, "hold") && (s.Hold == nil', 'if false && strings.EqualFold(k, "hold") && (s.Hold == nil', 'TestHoldNeedsAReason'],
  ['a held source\'s frames are read only when taken', 'spec.go', "\tfor _, s := range keep {\n\t\tif err := s.loadFrames(); err != nil {", "\tfor _, s := range specs {\n\t\tif err := s.loadFrames(); err != nil {", 'TestLoadSourcesSkipsHeldFrames'],
  ['a build lists the held sources it took', 'build.go', "\t\t\tm.HeldObjects = append(m.HeldObjects, heldKey(s))", "\t\t\t_ = heldKey(s)", 'TestInstallRefusesHeldObjects'],
  ['install refuses a review build', 'install.go', "\tif len(m.HeldObjects) > 0 {", "\tif false && len(m.HeldObjects) > 0 {", 'TestInstallRefusesHeldObjects'],
  ['install refuses an object a sources folder holds', 'install.go', "\tif len(heldIn) > 0 {", "\tif false && len(heldIn) > 0 {", 'TestInstallRefusesHeldObjects|TestInstallReadsCanonicalHoldsFromAnyFolder'],
  ['install reads the holds of the sources folders', 'install.go', "\t\tif r, ok := holds[fmt.Sprintf(\"%s:%d\", o.Kind, o.ID)]; ok {\n\t\t\theldIn = append(", "\t\tif r, ok := holds[fmt.Sprintf(\"%s:%d\", o.Kind, o.ID)]; false && ok {\n\t\t\theldIn = append(", 'TestInstallRefusesHeldObjects'],
  ['install reads the canonical holds', 'install.go', "\tfor _, r := range append([]string{canonicalSources}, roots...) {", "\tfor _, r := range roots {", 'TestInstallReadsCanonicalHoldsFromAnyFolder'],
  ['no canonical sources, no holds check', 'install.go', "\tif canonicalSources == \"\" {", "\tif false && canonicalSources == \"\" {", 'TestCanonicalSources'],
  ['the canonical sources are found going up', 'install.go', "\t\tc := filepath.Join(d, \"deploy\", \"assets\", \"lunaris\")", "\t\tc := filepath.Join(d, \"deploy\", \"assets\", \"lunaris-x\")", 'TestCanonicalSources'],
  ['a hold key in any case needs its reason', 'spec.go', 'if strings.EqualFold(k, "hold") && (', 'if k == "hold" && (', 'TestHoldNeedsAReason'],
  ['a review build may take an installed hold', 'spec.go', "\t\tif s.Hold != nil {\n\t\t\tout[heldKey(s)] = true\n\t\t}\n\t}\n\treturn out, nil\n}\n\n// stageSpecs", "\t\tif s.Hold != nil {\n\t\t\t_ = heldKey(s)\n\t\t}\n\t}\n\treturn out, nil\n}\n\n// stageSpecs", 'TestDroppedObjects'],
  ['install refuses a hold on an installed object', 'install.go', "\tif bad := heldButInstalled(b.prev, holds); len(bad) > 0 {", "\tif bad := heldButInstalled(b.prev, holds); false && len(bad) > 0 {", 'TestInstallRefusesHoldOnInstalledObject'],
  ['an install never drops an installed object unasked', 'install.go', "\tif len(refused) > 0 {\n\t\treturn nil, fmt.Errorf(\"this build lacks", "\tif false && len(refused) > 0 {\n\t\treturn nil, fmt.Errorf(\"this build lacks", 'TestInstallRefusesDroppingInstalledObjects'],
  ['a dropped outfit drops its race too', 'install.go', "\t\tif o.Race != 0 {\n\t\t\tk = append(k, fmt.Sprintf(\"race:%d\", o.Race))\n\t\t}", "\t\t// (mutated)", 'TestDroppedObjects|TestInstallRefusesDroppingInstalledObjects'],
  ['-allow-remove lets a named removal in', 'install.go', "\t\tif opt.allowRemove[k] {\n\t\t\tlog = append(log, \"-allow-remove: \"", "\t\tif false {\n\t\t\tlog = append(log, \"-allow-remove: \"", 'TestInstallRefusesDroppingInstalledObjects'],
  ['-allow-remove all only for uninstall', 'install.go', 'if allow["all"] && (!allowAll || len(removes) == 0) {', 'if false && allow["all"] && (!allowAll || len(removes) == 0) {', 'TestDroppedObjects'],
  ['an -allow-remove name that removes nothing is refused', 'install.go', "\t\tif k != \"all\" && !gone[k] {", "\t\tif false && k != \"all\" && !gone[k] {", 'TestDroppedObjects|TestInstallRefusesDroppingInstalledObjects|TestUninstallNeedsAllowRemove'],
  ['uninstall names every object it removes', 'install.go', "\tif len(unnamed) > 0 {\n\t\twhere :=", "\tif false && len(unnamed) > 0 {\n\t\twhere :=", 'TestUninstallNeedsAllowRemove'],
  // the server's copy of the appearances (S2, the owner's R12, 2026-10-07: the Market trade id kept off the server);
  // its adversarial review: every check here has a case where it alone fails
  ['the copy leaves out the trade id', 'server.go', "\t\t\t\tif y.num == 2 {\n\t\t\t\t\tdropped = true\n\t\t\t\t\tcontinue\n\t\t\t\t}", "\t\t\t\tif y.num == 2 {\n\t\t\t\t\tdropped = true\n\t\t\t\t}", 'TestServerCopyBuild'],
  ['a build names its server copy', 'build.go', "\tif !bytes.Equal(srv, app) {\n\t\tsrvName =", "\tif false && !bytes.Equal(srv, app) {\n\t\tsrvName =", 'TestServerCopyBuild'],
  ['the copy follows the sources', 'server.go', "\t\tif !off[id] {\n\t\t\tw.raw(f.raw)", "\t\tif true || !off[id] {\n\t\t\tw.raw(f.raw)", 'TestServerCopyBuild'],
  ['the manifest lists what is off', 'build.go', "\tm.ServerMarketOff = offKeys(specs)", "\tm.ServerMarketOff = nil", 'TestServerCopyBuild'],
  ['serverMarket needs a trade id', 'server.go', "\t\tif !dropped {", "\t\tif false && !dropped {", 'TestServerMarketRefusals'],
  ['serverMarket for objects only', 'spec.go', "\tif s.ServerMarket != nil && s.Kind != \"object\" {", "\tif false && s.ServerMarket != nil && s.Kind != \"object\" {", 'TestServerMarketRefusals'],
  ['install writes the copy to the server', 'install.go', "\tif srvCopy != nil {\n\t\tourServer = srvCopy\n\t}", "\t_ = srvCopy", 'TestServerCopyInstallUninstall'],
  ['install checks the copy', 'install.go', "\tverifyServerCopy(c, m, ourServer, b, specs, srvCopy)\n", "\t// (mutated)\n", 'TestInstallAndVerifyCheckTheCopy'],
  ['verify checks the copy', 'verify.go', "\tverifyServerCopy(c, m, data[m.Files.Appearances], b, specs, srv)", "\t_ = srv", 'TestInstallAndVerifyCheckTheCopy'],
  ['a turn-on needs -allow-server-market', 'install.go', "\tif err := checkAllowServerMarket(opt.allowServerMarket, on); err != nil {", "\tif err := checkAllowServerMarket(opt.allowServerMarket, on); false && err != nil {", 'TestServerCopyFollowsThePreviousInstall'],
  ['what an install turns back on: a trade id again', 'server.go', "\t\t\tif trade, _ := tradeable(rec); trade {", "\t\t\tif trade, _ := tradeable(rec); true || trade {", 'TestMarketTurnedOn'],
  ['an unnamed turn-on is refused', 'server.go', "\t\tif !allow[k] && !allow[\"all\"] {", "\t\tif false && !allow[k] && !allow[\"all\"] {", 'TestMarketTurnedOn'],
  ['a name that turns nothing on is refused', 'server.go', "\t\tif k != \"all\" && !turned[k] {", "\t\tif false && k != \"all\" && !turned[k] {", 'TestMarketTurnedOn'],
  ['all needs something to turn on', 'server.go', "\tif allow[\"all\"] && len(on) == 0 {", "\tif false && allow[\"all\"] && len(on) == 0 {", 'TestMarketTurnedOn'],
  ['a server copy is known by its SHA-256 name', 'server.go', "\treturn m.Files.ServerAppearances != \"\" && m.Files.ServerAppearances == \"appearances-\"+sha(cur)+\".dat\"", "\treturn false", 'TestServerCopyInstallUninstall'],
  ['the clients\' appearances in a server file are ours', 'server.go', "\tif app != nil && bytes.Equal(cur, app) {\n\t\treturn true\n\t}", "\t// (mutated)", 'TestServerFileBackFromGit'],
  ['uninstall takes the copy back', 'install.go', "\t\tcase !heldByInstall(cur, p, ours) && !bytes.Equal(cur, b.appBytes):", "\t\tcase !(ours != nil && bytes.Equal(cur, ours)) && !bytes.Equal(cur, b.appBytes):", 'TestServerCopyInstallUninstall'],
  ['install knows what its last install wrote', 'install.go', "\t\tcase heldByInstall(cur, b.prev, prevApp) || bytes.Equal(cur, ourApp) || bytes.Equal(cur, ourServer):", "\t\tcase false && heldByInstall(cur, b.prev, prevApp) || bytes.Equal(cur, ourApp) || bytes.Equal(cur, ourServer):", 'TestServerCopyFollowsThePreviousInstall'],
  ['the copy never goes into the client', 'install.go', "\tfor _, n := range append([]string{m.Files.Appearances, m.Files.Staticdata}, m.Files.Sheets...) {\n\t\tif n == m.Base.Staticdata {", "\tfor _, n := range append([]string{m.Files.Appearances, m.Files.Staticdata, m.Files.ServerAppearances}, m.Files.Sheets...) {\n\t\tif n == m.Base.Staticdata || n == \"\" {", 'TestServerCopyInstallUninstall'],
  ['verify -installed: the server files hold the copy', 'verify.go', "\t\tc.ok(err == nil && bytes.Equal(cur, want), \"the server file %s is not the server's copy", "\t\tc.ok(err == nil && (true || bytes.Equal(cur, want)), \"the server file %s is not the server's copy", 'TestVerifyInstalledServerFiles'],
  ['verify -installed: the manifest names the copy', 'verify.go', "\tc.ok(m.Files.ServerAppearances == wantName,", "\tc.ok(true || m.Files.ServerAppearances == wantName,", 'TestVerifyInstalledServerFiles'],
  ['verify -installed: the manifest\'s off list', 'verify.go', "\tc.ok(strings.Join(m.ServerMarketOff, \",\") == strings.Join(offKeys(specs), \",\"),", "\tc.ok(true || strings.Join(m.ServerMarketOff, \",\") == strings.Join(offKeys(specs), \",\"),", 'TestVerifyInstalledServerFiles'],
  ['verify: the manifest\'s off list', 'server.go', "\tc.ok(strings.Join(m.ServerMarketOff, \",\") == strings.Join(want, \",\"),", "\tc.ok(true || strings.Join(m.ServerMarketOff, \",\") == strings.Join(want, \",\"),", 'TestVerifyServerCopy'],
  ['verify: the copy the sources ask for is there', 'server.go', "\tc.ok(m.Files.ServerAppearances != \"\", \"the sources keep Market trading off", "\tc.ok(true || m.Files.ServerAppearances != \"\", \"the sources keep Market trading off", 'TestVerifyServerCopy'],
  ['verify: no copy where no source asks', 'server.go', "\t\tc.ok(m.Files.ServerAppearances == \"\", \"the manifest names a server copy", "\t\tc.ok(true || m.Files.ServerAppearances == \"\", \"the manifest names a server copy", 'TestVerifyServerCopy'],
  ['verify: the copy carries its SHA-256', 'server.go', "\tc.ok(m.Files.ServerAppearances == \"appearances-\"+sha(srv)+\".dat\",", "\tc.ok(true || m.Files.ServerAppearances == \"appearances-\"+sha(srv)+\".dat\",", 'TestVerifyServerCopy'],
  ['verifyServer: CipSoft\'s bytes unchanged', 'server.go', "\tok := len(app) >= baseLen && len(srv) >= baseLen && bytes.Equal(srv[:baseLen], app[:baseLen])", "\tok := len(app) >= baseLen && len(srv) >= baseLen", 'TestVerifyServerCopy'],
  ['verifyServer: each record\'s kind and id', 'server.go', "\t\tc.ok(a.num == s.num && ida == ids,", "\t\tc.ok(true || a.num == s.num && ida == ids,", 'TestVerifyServerCopy'],
  ['verifyServer: every record stays on the server', 'server.go', "\tc.ok(len(st) == len(at),", "\tc.ok(true || len(st) == len(at),", 'TestVerifyServerCopy'],
  ['verifyServer: other records byte for byte', 'server.go', "\t\t\tc.ok(bytes.Equal(a.raw, s.raw), \"%s: %s differs from the clients'", "\t\t\tc.ok(true || bytes.Equal(a.raw, s.raw), \"%s: %s differs from the clients'", 'TestVerifyServerCopy'],
  ['verifyServer: the marked record\'s fields', 'server.go', "\t\tc.ok(len(af) == len(sf),", "\t\tc.ok(true || len(af) == len(sf),", 'TestVerifyServerCopy'],
  ['verifyServer: its fields outside the flags', 'server.go', "\t\t\t\tc.ok(bytes.Equal(af[j].raw, sf[j].raw),", "\t\t\t\tc.ok(true || bytes.Equal(af[j].raw, sf[j].raw),", 'TestVerifyServerCopy'],
  ['verifyServer: its flags, counted', 'server.go', "\t\t\tc.ok(len(afl) == len(sfl),", "\t\t\tc.ok(true || len(afl) == len(sfl),", 'TestVerifyServerCopy'],
  ['verifyServer: its other flags', 'server.go', "\t\t\t\t\tc.ok(bytes.Equal(x.raw, y.raw),", "\t\t\t\t\tc.ok(true || bytes.Equal(x.raw, y.raw),", 'TestVerifyServerCopy'],
  ['verifyServer: the clients have the trade id', 'server.go', "\t\t\t\tc.ok(had, ", "\t\t\t\tc.ok(true || had, ", 'TestVerifyServerCopy'],
  ['verifyServer: only the trade id left out', 'server.go', "\t\t\t\tc.ok(same, ", "\t\t\t\tc.ok(true || same, ", 'TestVerifyServerCopy'],
  ['a build folder with a copy is ours', 'build.go', "\t\t\tfor _, n := range append([]string{m.Files.Appearances, m.Files.Staticdata, m.Files.ServerAppearances}, m.Files.Sheets...) {", "\t\t\tfor _, n := range append([]string{m.Files.Appearances, m.Files.Staticdata}, m.Files.Sheets...) {", 'TestBuildFolderWithACopyIsOurs'],
  ['the manifest names only our files, the copy too', 'compose.go', "\tif m.Files.ServerAppearances != \"\" {\n\t\tnames = append(names, m.Files.ServerAppearances)\n\t}", "\t// (mutated)", 'TestVerifyServerCopy'],
  // R12's second review: the build fails closed, and the gaps it found
  ['a classified tradeable item must state serverMarket', 'server.go', "\tif trade, cls := tradeable(rec); trade && cls > 0 {", "\tif trade, cls := tradeable(rec); false && trade && cls > 0 {", 'TestServerMarketFailsClosed'],
  ['the build asks every object', 'build.go', "\t\tif err := needsServerMarket(s, rec); err != nil {", "\t\tif err := needsServerMarket(s, rec); false && err != nil {", 'TestServerMarketFailsClosed'],
  ['serverMarket null is refused', 'spec.go', "\t\t\tif strings.EqualFold(k, \"serverMarket\") && s.ServerMarket == nil {", "\t\t\tif false && strings.EqualFold(k, \"serverMarket\") && s.ServerMarket == nil {", 'TestServerMarketFailsClosed'],
  ['tradeable reads the classification', 'server.go', "\t\t\tclassification, _ = firstVarint(sub, 1)", "\t\t\t_, _ = firstVarint(sub, 1)", 'TestServerMarketFailsClosed'],
  ['the copy matches its SHA-256 name exactly', 'server.go', "\treturn m.Files.ServerAppearances != \"\" && m.Files.ServerAppearances == \"appearances-\"+sha(cur)+\".dat\"", "\treturn m.Files.ServerAppearances != \"\"", 'TestCopyInstalledRefusesForeignFiles'],
  ['serverMarket true means trading on', 'spec.go', "func (s *objectSpec) marketOffServer() bool { return s.ServerMarket != nil && !*s.ServerMarket }", "func (s *objectSpec) marketOffServer() bool { return s.ServerMarket != nil }", 'TestServerCopyBuild'],
  ['-allow-server-market into its own option', 'main.go', "\treturn installOpts{holdRoots: []string{src}, allowRemove: rm, allowServerMarket: sm}, nil", "\t_ = sm\n\treturn installOpts{holdRoots: []string{src}, allowRemove: rm, allowServerMarket: rm}, nil", 'TestInstallOptsFromFlags'],
  ['a list\'s error names its own flag', 'main.go', "\"-%s %q: name each as kind:id (object, outfit, effect or race), or all\", flag, k)", "\"-allow-remove %q: name each as kind:id (object, outfit, effect or race), or all\", k)", 'TestInstallOptsFromFlags'],
  // the release command (release.go; the release build chat, 2026-10-07)
  ['release: a held source (-src or canonical) refused', 'release.go', "\t\t\tif h, ok := holds[heldKey(s)]; ok {", "\t\t\tif h, ok := holds[heldKey(s)]; ok && false {", 'TestReleaseRefusesHeldAndPausedEntries'],
  ['release: a held entry pauses a source by name', 'release.go', "\t\t\tif h := heldSlug[name]; h != nil {", "\t\t\tif h := heldSlug[name]; h != nil && false {", 'TestReleaseRefusesHeldAndPausedEntries'],
  ['release: a held entry pauses a source by id', 'release.go', "\t\t\tif h := heldIDs(l, s.Kind, s.ID); h != nil {", "\t\t\tif h := heldIDs(l, s.Kind, s.ID); h != nil && false {", 'TestReleaseRefusesHeldAndPausedEntries'],
  ['release: a source that does not exist', 'release.go', "\t\t\tif s == nil {\n\t\t\t\treturn nil, fmt.Errorf(\"the release list launches the source %q (%s), which is not in %s\", name, e.Decision, src)\n\t\t\t}", "\t\t\tif s == nil {\n\t\t\t\tcontinue\n\t\t\t}", 'TestReleaseRefusesHeldAndPausedEntries'],
  ['release: a source named twice', 'release.go', "\t\t\tif seen[name] {", "\t\t\tif seen[name] && false {", 'TestReleaseRefusesHeldAndPausedEntries'],
  ['release list: unknown keys refused', 'release.go', "\tdec.DisallowUnknownFields()\n\tl := &releaseList{}", "\tl := &releaseList{}", 'TestReleaseListRules'],
  ['release list: one JSON value', 'release.go', "\tif dec.More() {", "\tif false && dec.More() {", 'TestReleaseListRules'],
  ['release list: a stage', 'release.go', "\tif l.Stage != \"beta\" && l.Stage != \"launch\" {", "\tif false && l.Stage != \"beta\" && l.Stage != \"launch\" {", 'TestReleaseListRules'],
  ['release list: what and decision', 'release.go', "\t\tif strings.TrimSpace(e.What) == \"\" || strings.TrimSpace(e.Decision) == \"\" {", "\t\tif false && (strings.TrimSpace(e.What) == \"\" || strings.TrimSpace(e.Decision) == \"\") {", 'TestReleaseListRules'],
  ['release list: no held-only field in a launch entry', 'release.go', "\t\tif len(e.Objects)+len(e.Items)", "\t\tif false && len(e.Objects)+len(e.Items)", 'TestReleaseListRules'],
  ['release list: no launch-only field in a held entry', 'release.go', "\t\tif len(e.Maps)+len(e.QuestLog) > 0 {", "\t\tif false && len(e.Maps)+len(e.QuestLog) > 0 {", 'TestReleaseListRules'],
  ['release list: ids inside our ranges', 'release.go', "\t\tif last < first || first < r[0] || last > r[1] {", "\t\tif false && (last < first || first < r[0] || last > r[1]) {", 'TestReleaseListRules'],
  ['release list: minimap entries', 'release.go', "\t\tif strings.TrimSpace(m.What) == \"\" || strings.TrimSpace(m.Decision) == \"\" || m.HiddenUntil != \"launch\" || len(m.Rows) == 0 {", "\t\tif false && (strings.TrimSpace(m.What) == \"\" || strings.TrimSpace(m.Decision) == \"\" || m.HiddenUntil != \"launch\" || len(m.Rows) == 0) {", 'TestReleaseListRules'],
  ['release out: never the client, inside or around', 'release.go', "\t\tif within(d, client) || within(client, d) {", "\t\tif false && (within(d, client) || within(client, d)) {", 'TestReleaseOutIsItsOwnFolder'],
  ['release out: a folder needs its marker', 'release.go', "\tif _, err := os.Stat(filepath.Join(dir, releaseMarker)); err != nil {\n\t\treturn fmt.Errorf(\"%s is not a release folder of ours (no %s)", "\tif _, err := os.Stat(filepath.Join(dir, releaseMarker)); err != nil && false {\n\t\treturn fmt.Errorf(\"%s is not a release folder of ours (no %s)", 'TestReleaseOutIsItsOwnFolder'],
  ['release out: only its own entries', 'release.go', "\t\tcase releaseMarker, \"release.json\", \"client\", \"server\":", "\t\tcase releaseMarker, \"release.json\", \"client\", \"server\", e.Name():", 'TestReleaseOutIsItsOwnFolder'],
  ['verify release: no file the plan lacks', 'release.go', "c.ok(ok, \"the release client holds %s, which the plan does not\", rel)", "c.ok(true, \"the release client holds %s, which the plan does not\", rel)", 'TestVerifyReleaseCatchesChanges'],
  ['verify release: planned files as planned', 'release.go', "c.ok(bytes.Equal(got, planned[rel]), \"%s is not what the release planned\", rel)", "c.ok(true, \"%s is not what the release planned\", rel)", 'TestVerifyReleaseCatchesChanges'],
  ['verify release: the client\'s files byte for byte', 'release.go', "c.ok(err == nil && bytes.Equal(got, orig), \"%s differs from the client's\", rel)", "c.ok(err == nil && len(orig) >= 0, \"%s differs from the client's\", rel)", 'TestVerifyReleaseCatchesChanges'],
  ['verify release: every planned file there', 'release.go', "c.ok(len(missing) == 0,", "c.ok(true || len(missing) == 0,", 'TestVerifyReleaseCatchesChanges'],
  ['verify release: no id the list does not launch', 'release.go', "c.ok(launched[k], \"the release's appearances hold %s, which the list does not launch\", k)", "c.ok(true || launched[k], \"the release's appearances hold %s, which the list does not launch\", k)", 'TestVerifyReleaseCatchesChanges'],
  ['verify release: every launched id there', 'release.go', "c.ok(found[k], \"the list launches %s, which the release does not hold\", k)", "c.ok(true || found[k], \"the list launches %s, which the release does not hold\", k)", 'TestVerifyReleaseCatchesChanges'],
  ['verify release: the server copy as planned', 'release.go', "c.ok(err == nil && bytes.Equal(srv, p.server), \"server\\\\appearances.dat is not the planned server appearances\")", "c.ok(err == nil || len(srv) >= 0, \"server\\\\appearances.dat is not the planned server appearances\")", 'TestVerifyReleaseCatchesChanges'],
  ['verify release: no server object the client lacks', 'release.go', "c.ok(appIDs[num][id], \"the server's appearances hold %s %d, which the release client lacks\", kind, id)", "c.ok(true || appIDs[num][id], \"the server's appearances hold %s %d, which the release client lacks\", kind, id)", 'TestVerifyReleaseCatchesChanges'],
  ['release: a client through a junction walked at its real path', 'release.go', "\troot := realPath(client)", "\troot := client", 'TestReleaseThroughAJunction'],
  ['release: a client with nothing outside its assets', 'release.go', "\tif err == nil && len(out) == 0 {", "\tif false && err == nil && len(out) == 0 {", 'TestReleaseRefusesAClientWithoutItsProgram'],
  // release-check (release_check.go; the release build chat, 2026-10-07)
  ['release-check: an id of ours in a package', 'release_check.go', "add(\"%s: the package's appearances hold %s, which the list does not launch (held)\", dir, k)", "_ = k", 'TestReleaseCheckFindsHeldIDs'],
  ['release-check: a race of ours in a package', 'release_check.go', "add(\"%s: the package's staticdata holds %s, which the list does not launch (held)\", dir, k)", "_ = k", 'TestReleaseCheckFindsHeldIDs'],
  ['release-check: our sprite sheet, nothing launched', 'release_check.go', "if e.Last >= spriteStart && nLaunched == 0 {", "if false && e.Last >= spriteStart && nLaunched == 0 {", 'TestReleaseCheckFindsHeldIDs'],
  ['release-check: an install tool\'s file', 'release_check.go', "add(\"%s: an install tool's file would ship\", path)", "_ = path", 'TestReleaseCheckFilesAndShapes'],
  ['release-check: a held id on the server', 'release_check.go', "add(\"the server's appearances hold %s, which the list does not launch (held)\", k)", "_ = k", 'TestReleaseCheckFindsHeldIDs'],
  ['release-check: a server object a package lacks', 'release_check.go', "add(\"the server's appearances hold %s %d, which the package lacks (%s)\", kind, id, p.dir)", "_ = p", 'TestReleaseCheckServerObjectsInEveryPackage'],
  ['release-check: launched ids allowed', 'release_check.go', "launched[heldKey(s)] = true", "_ = heldKey(s)", 'TestReleaseCheckAllowsOnlyLaunchedIDs'],
  ['release-check: a missing catalog is an error', 'release_check.go', "return nil, fmt.Errorf(\"%s: no catalog: %w\", dir, err)", "continue", 'TestReleaseCheckFilesAndShapes'],
  ['release-check: a missing server file is an error', 'release_check.go', "return nil, fmt.Errorf(\"the server's appearances: %w\", err)", "return problems, nil", 'TestReleaseCheckFilesAndShapes'],
  // (the adversarial review's L3, 2026-10-08)
  ['release-check: a package through a junction is walked', 'release_check.go', "err := filepath.WalkDir(realPath(dir), func(", "err := filepath.WalkDir(dir, func(", 'TestReleaseCheckFilesThroughAJunction'],
  ['release-check: a folder with no file is refused', 'release_check.go', "if seen == 0 {", "if seen < 0 {", 'TestReleaseCheckFilesThroughAJunction'],
];

$bad = 0;
foreach ($M as $i => [$name, $file, $old, $new, $tests]) {
  removeTree($work);
  mkdir($work);
  foreach (array_merge(glob($src . '\\*.go'), [$src . '\\go.mod', $src . '\\go.sum']) as $f) {
    copy($f, $work . '\\' . basename($f));
  }
  $path = $work . '\\' . $file;
  $text = file_get_contents($path);
  $n = substr_count($text, $old);
  if ($n !== 1) {
    printf("%2d %-48s NO MATCH (%d)\n", $i + 1, $name, $n);
    $bad++;
    continue;
  }
  file_put_contents($path, str_replace($old, $new, $text));
  $out = [];
  exec('cd /d ' . escapeshellarg($work) . ' && ' . escapeshellarg($go) . ' test -count=1 -run "^(' . $tests . ')$" . 2>&1', $out, $code);
  $all = implode("\n", $out);
  if (strpos($all, '[build failed]') !== false || strpos($all, '[setup failed]') !== false) {
    $verdict = 'DID NOT COMPILE';
    $bad++;
  } elseif ($code !== 0 && strpos($all, '--- FAIL') !== false) {
    $verdict = 'caught';
  } else {
    $verdict = 'NOT CAUGHT';
    $bad++;
  }
  $why = '';
  foreach ($out as $l) {
    if (preg_match('/^\s+\S+_test\.go:\d+: (.*)$/', $l, $mm)) {
      $why = substr($mm[1], 0, 70);
      break;
    }
  }
  printf("%2d %-48s %-8s %s %s\n", $i + 1, $name, $verdict, $tests, $why);
}
removeTree($work);
printf("%d mutations, %d not caught or broken\n", count($M), $bad);
exit($bad ? 1 : 0);
