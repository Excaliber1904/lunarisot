<?php
// Writes one chat prompt per Track A batch (deploy/quest-chats/batches/<id>.md) from the research register.
// Usage: tools\php\php.exe deploy\content-research\tools\register-php\make_batch_prompts.php
// The live register (deploy/quests/QUEST-REGISTER.md) always wins over these generated details: each prompt says so.
$repo = realpath(__DIR__ . '/../../../..');
$j = json_decode(file_get_contents("$repo/deploy/content-research/H3-register.json"), true);
$outDir = "$repo/deploy/quest-chats/batches";
if (!is_dir($outDir)) mkdir($outDir, 0777, true);
$byTitle = [];
foreach ($j['quests'] as $q) $byTitle[$q['title']] = $q;

// Hand-made scheduling knowledge (research chat, 2026-10-04; H3-register.md section 7 "Order and dependencies").
$max = ['P0-B', 'P0-F', 'P0-G', 'P0-L1', 'P0-L2', 'P1-B2', 'P1-G2', 'P1-H', 'P1-I'];
$deps = [
    'P0-E' => 'Run **first** among the Track A batches, after the Q0 foundation chat. It fixes the missing creature types and the Quest Log "nil" states that the later batches would trip on.',
    'P0-A1' => 'After the game content chat has committed its Isle of Destiny build (the Rookie Guard log and the Rookgaard NPCs point to it). After P0-E.',
    'P0-H2' => 'After P0-E (it fixes Spark of Destruction2, Heart of Destruction\'s finale creature).',
    'P0-F' => 'After P0-E. Kilmaresh before Grave Danger (same batch; Grave Danger uses Kilmaresh\'s floors and storages).',
    'P0-M' => 'After P0-E. Threatened Dreams before The Dream Courts (Feyrist access).',
    'P1-A1' => 'After the P0 critical path. Demon Outfits needs the Annihilator, Demon Helmet and Demon Oak (all in this batch).',
    'P1-A2' => 'After the P0 critical path. The Pits of Inferno before The Inquisition (both in this batch).',
    'P1-B1' => 'Before P1-B2 (The New Frontier and Children of the Revolution gate Wrath of the Emperor).',
    'P1-B2' => 'After P1-B1 and P0-E (Chizzoron\'s summon creature).',
    'P1-D' => 'Not at the same time as P1-E (both edit the Outfit and Addon Quests catalog 012).',
    'P1-E' => 'After P1-D (same catalog 012).',
    'P1-F3' => 'After P0-E (missing summon creature fixed there).',
    'P1-G1' => 'Before P1-G2 (same Oramond/Rathleton files).',
    'P1-G2' => 'After P1-G1 and P0-E (Death Reaper, Shargon\'s summon).',
    'P2-C1' => 'After the game content chat\'s Ravenous Madness has landed (catalog 031 Tibia Tales). Not at the same time as P2-C2.',
    'P2-C2' => 'After P2-C1 (same catalog 031).',
    'P2-G1' => 'Before P2-G2 (Galthen needs The Order of the Lion and the Bounac NPCs).',
    'P2-G2' => 'After P2-G1.',
    'P2-I1' => 'After P0-H1 (Too Hot to Handle needs Bigfoot\'s Burden).',
    'P2-J3' => 'Before any Primal Ordeal part that needs Within the Tides.',
];
$alone = [
    'P0-E' => 'Run it **alone** among the quest chats: it touches every Quest Log catalog and several monster and spell files. A desk chat (C1 design, C2 map, W1 website) can run beside it.',
];
$decisions = [
    'map' => 'D-QC3 (new tiles only as separate map files) and D-QC4 (the map editor download)',
    'endgame' => 'D-QC21 (imbuements stay open) and D-QC22 (real entrance gates only together with a VERIFIED quest)',
];
$needs = [
    'P0-A2' => 'D-QC24 (skip Menesto\'s offline tutorial for now)',
    'P0-B' => $decisions['map'], 'P0-G' => $decisions['map'],
    'P0-H1' => $decisions['endgame'], 'P0-H2' => $decisions['endgame'], 'P0-J1' => $decisions['endgame'],
    'P0-J2' => $decisions['endgame'], 'P0-K' => $decisions['endgame'], 'P0-L1' => $decisions['endgame'],
    'P0-N' => $decisions['endgame'], 'P0-M' => $decisions['endgame'],
    'P2-H2' => $decisions['map'], 'P2-I1' => $decisions['map'], 'P2-F' => $decisions['map'],
    'P3-A' => 'D-QC23 (which world changes and events run)', 'P3-C1' => $decisions['map'],
    'P3-C2' => $decisions['map'] . ' and D-QC5 (cuts from Crystal\'s map)', 'P3-C4' => $decisions['map'],
];
$extras = [
    'P0-E' => 'Also in this batch (tracker findings of the research chat): (5) one shared helper for the quest chest messages in CipSoft\'s form with the right article (`scripts/actions/system/quest_reward_common.lua` lines 170/174/178 give "You have found a X.. Weighing", `quest_system1.lua:151` and `quest_system2.lua:448` word "too heavy" differently); (6) the items.xml slot bugs: stoic iks casque (44636) wearable on the feet, enchanted werewolf helmet (22132) in the necklace slot (check the client\'s slot and fix the server\'s).',
    'P0-J1' => 'Also: tracker finding (8): five Soul War creatures with empty loot tables (Mirror Image has 187 spawns): give them their TibiaWiki loot.',
    'P0-B' => 'Also: Blue Valley is only about two thirds present on our map and its floor 6 is missing, and no Crystal map has it better: if a shrine or path a Monk needs lies in the missing part, record exactly what (squares, items) for a map chat instead of improvising tiles.',
];
$tierWhen = ['P0' => 'before the beta (Sat 14 Nov)', 'P1' => 'before the launch (Sat 12 Dec)',
             'P2' => 'the first months after the launch', 'P3' => 'later'];

function v($s) { $s = trim(preg_replace('/\s+/', ' ', (string)$s)); return $s === '' ? '-' : $s; }

$index = [];
foreach ($j['batches'] as $b) {
    $id = $b['id'];
    $tier = $b['tier'];
    $effort = ($id !== 'P2-C1') && (in_array($id, $max) || ($tier === 'P2' && $b['hours_guess_sum'] >= 18) || ($tier === 'P3' && $b['hours_guess_sum'] >= 20)) ? 'max' : 'extra';
    $file = "$outDir/$id.md";
    $kick = "You are continuing LunarisOT (local repo C:\\Users\\svega\\TibiaOT). Read deploy/quest-chats/batches/$id.md in full and follow it exactly: everything below the \"---\" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its \"At the start\" section (my open to-dos, ListAgents, the reading list, any open decisions), then work through the quests in the order its \"Scope and order\" line gives, following the rules on sharing the server, commits and records. Quality over speed: each quest tested and committed before the next.";
    $L = [];
    $L[] = "# Quest batch $id: " . $b['title'];
    $L[] = '';
    $L[] = 'Generated 2026-10-04 by the quest research chat from the register (`deploy/content-research/H3-register.json`;';
    $L[] = 'generator `deploy/content-research/tools/register-php/make_batch_prompts.php`). Track A of';
    $L[] = '`deploy/QUESTS-AND-CONTENT-PLAN.md`; the order of all chats: `deploy/quest-chats/README.md`.'
        . ($tier === 'P2' || $tier === 'P3' ? ' **Draft:** P2/P3 batches run after the launch; re-read the live register first.' : '');
    $L[] = '';
    $L[] = "- **Tier:** $tier, " . $tierWhen[$tier] . '. **Estimated work:** about ' . $b['hours_guess_sum'] . ' h (a research guess; ' . count($b['quests']) . ' quests).';
    $L[] = '- **Model and effort:** Opus 5.5, **' . $effort . '** effort' . ($effort === 'max' ? ' (building, porting or map questions with unknowns)' : ' (plan-driven: verify and fix)') . '.';
    $L[] = '- **Order:** ' . ($deps[$id] ?? 'After P0-E (the bug sweep) and the Q0 foundation chat; otherwise free.');
    $L[] = '- **Side by side:** ' . ($alone[$id] ?? 'Can run beside other quest batches whose files it does not share (the "Shared files" line below; never two batches on the same NPCs, catalog or storage block), beside the C1/C2/W1 desk chats, and beside M1/C3/X1 if the server is shared fairly. Uses the local server for tests.');
    if (isset($needs[$id])) $L[] = '- **Decisions it needs:** ' . $needs[$id] . '; also D-QC13 (access per character, helpers allowed).';
    else $L[] = '- **Decisions it needs:** D-QC13 (access per character, helpers allowed); nothing else beyond the plan.';
    $L[] = '- **Owner:** stay for the first few minutes (the start check and any open decision).';
    $L[] = '';
    $L[] = '**To start the chat, paste this:**';
    $L[] = '';
    $L[] = '```text';
    $L[] = $kick;
    $L[] = '```';
    $L[] = '';
    $L[] = '---';
    $L[] = '';
    $L[] = 'You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client';
    $L[] = '15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). This chat works on **Track A batch ' . $id . ' (' . $b['title'] . ')**:';
    $L[] = 'real Tibia quests that must work exactly as in real Tibia at version 15.11. The goal for every quest below is the';
    $L[] = 'plan\'s Definition of Done (section 4.2): a truth sheet, a clean static check, a passing end-to-end walkthrough test,';
    $L[] = 'NPC lines as in real Tibia, PATCHES/register/tracker updated. A quest that cannot be finished is left with its exact';
    $L[] = 'remaining gap recorded, never half-built in `server/`.';
    $L[] = '';
    $L[] = 'My words for this project: stability, accuracy, quality, player immersion and Tibia identity. At every 🛑 ask me with';
    $L[] = 'AskUserQuestion: recommended option first, plain words.';
    $L[] = '';
    $L[] = '## At the start';
    $L[] = '';
    $L[] = '1. Read `deploy/quest-chats/BATCH-RULES.md` in full and do its "At the start" steps (my to-dos, ListAgents and';
    $L[] = '   messages, the reading list, open decisions).';
    $L[] = '2. Read the **live** register rows of the quests below (`deploy/quests/QUEST-REGISTER.md`): if a row changed since';
    $L[] = '   this prompt was generated (another chat verified or fixed it), the register wins.';
    $L[] = '3. Check `git status` and the other chats\' work on the shared files listed below before touching them.';
    $L[] = '';
    $L[] = '## The batch';
    $L[] = '';
    $L[] = '- **Scope and order:** ' . v($b['scope']);
    $L[] = '- **Map:** ' . v($b['map']);
    $L[] = '- **Shared files:** ' . v($b['shared_files']);
    if (!empty($b['carried_lower_tier'])) $L[] = '- **Carried lower-tier quests** (done here because they share files): ' . implode(', ', $b['carried_lower_tier']) . '.';
    if (!empty($b['hours_note'])) $L[] = '- **Estimate note:** ' . v($b['hours_note']);
    if (isset($extras[$id])) $L[] = '- ' . $extras[$id];
    $L[] = '';
    $L[] = '## The quests (listed A-Z; work in the order of "Scope and order" above)';
    $L[] = '';
    $n = 0;
    foreach ($b['quests'] as $title) {
        $q = $byTitle[$title] ?? null;
        $n++;
        if (!$q) { $L[] = "### $n. $title"; $L[] = ''; $L[] = '(not found in the register: check by hand)'; $L[] = ''; continue; }
        $L[] = "### $n. " . $q['title'];
        $L[] = '';
        $url = $q['wiki_url'] ?: ('https://tibia.fandom.com/wiki/' . str_replace(' ', '_', $q['title']));
        $L[] = '- TibiaWiki: ' . $url . ' (and `/Spoiler`); version ' . v($q['version']) . ', level ' . v($q['level_required']) . ' required / ' . v($q['level_recommended']) . ' recommended; region ' . v($q['region']) . '.';
        $L[] = '- **Now:** ' . $q['status'] . ' (register guess; ' . v($q['match_confidence']) . ' match). Our parts: ' . v($q['our_units']) . '. Our Quest Log: ' . v($q['our_quest_log']) . ' (real Tibia: ' . v($q['real_quest_log']) . ').';
        $L[] = '- **Next action:** ' . v($q['next_action']) . ', effort ' . v($q['effort']) . '.';
        $L[] = '- **Evidence:** ' . v($q['evidence']);
        $L[] = '- **Gap / blocker:** ' . v($q['blockers'] ?: 'none known (static scan only): walk it through');
        if (trim((string)$q['key_npc_check']) !== '') $L[] = '- **Key NPCs:** ' . v($q['key_npc_check']);
        $L[] = '- **Outside sources:** ' . v(trim($q['crystal'] . ' ' . ($q['crystal_larger'] ? '(Crystal clearly larger: a lead)' : '') . ' ' . $q['external_refs']));
        $L[] = '- **Rewards at stake:** ' . v($q['rewards_at_stake']) . (trim((string)$q['access_grants']) !== '' ? ' Access: ' . v($q['access_grants']) . '.' : '');
        if (trim((string)$q['notes']) !== '') $L[] = '- **Notes:** ' . v($q['notes']);
        if (trim((string)$q['parallel_chat']) !== '') $L[] = '- **Owned by another chat:** ' . v($q['parallel_chat']) . ' (do not touch; check its state only).';
        $L[] = '';
    }
    $L[] = '## Done when';
    $L[] = '';
    $L[] = '- Every quest above is VERIFIED (walkthrough test in `deploy/tests/`, added to `quest-regression.ps1`), or its';
    $L[] = '  register row says exactly what is left and why (a map chat, an NPC village, an engine change, an owner decision),';
    $L[] = '  with a tracker row for it.';
    $L[] = '- The static check (`tools/quest-audit`) shows no new problem; `tools/storage-check.php` = 0; a clean restart logs';
    $L[] = '  no warnings or errors.';
    $L[] = '- The batch row in the register says done (date, commits); BATCH-RULES "At the end" is done, including';
    $L[] = '  `deploy/QUESTS-PLAYTEST.md` for P0/P1 quests and the summary for me.';
    file_put_contents($file, implode("\n", $L) . "\n");
    $index[] = [$id, $tier, $b['title'], count($b['quests']), $b['hours_guess_sum'], $effort];
}
// small index for the README
$I = ["| Batch | Tier | Title | Quests | Hours (guess) | Effort |", "|---|---|---|---:|---:|---|"];
foreach ($index as $r) $I[] = "| [{$r[0]}]({$r[0]}.md) | {$r[1]} | {$r[2]} | {$r[3]} | {$r[4]} | {$r[5]} |";
file_put_contents("$outDir/_index.md", implode("\n", $I) . "\n");
echo count($index) . " batch prompts written\n";
