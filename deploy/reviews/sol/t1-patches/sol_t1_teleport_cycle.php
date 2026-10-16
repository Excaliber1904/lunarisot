<?php
/** Sol T1-02: source-checked graph trace, not compiled C++ or a server test.
 * Usage: tools/php/php.exe -n deploy/tests/sol_t1_teleport_cycle.php <teleport.cpp>
 * Steward: register in tools-suite.ps1 with the engine stage's source path;
 * independently run the throwaway-engine recipe in FINDINGS.md.
 */
declare(strict_types=1);
$path = $argv[1] ?? '';
if ($path === '' || !is_file($path)) {
    fwrite(STDERR, "Usage: sol_t1_teleport_cycle.php <teleport.cpp>\n");
    exit(2);
}
$source = file_get_contents($path);
if ($source === false) { exit(2); }
$source = preg_replace('~//[^\r\n]*|/\*.*?\*/~s', ' ', $source) ?? '';
$start = strpos($source, 'bool Teleport::checkInfinityLoop(');
$end = strpos($source, 'void Teleport::addThing(', $start === false ? 0 : $start);
if ($start === false || $end === false) {
    fwrite(STDERR, "ERROR: cannot locate full checkInfinityLoop function\n");
    exit(2);
}
$body = substr($source, $start, $end - $start);
$recursive = str_contains($body, 'return checkInfinityLoop(g_game().map.getTile(nextDestPos))')
    && str_contains($body, 'getPosition() == nextDestPos');
$visited = str_contains($body, 'std::unordered_set<const Teleport*> visited { this }')
    && str_contains($body, '!visited.insert(teleport.get()).second')
    && str_contains($body, 'tile = g_game().map.getTile(teleport->getDestPos())')
    && !str_contains($body, 'return checkInfinityLoop(');
if ($recursive === $visited) {
    fwrite(STDERR, "ERROR: source has neither supported control flow, or mixes both\n");
    exit(2);
}
// Each graph maps a tile's teleport to its destination. Non-key tiles have none.
// The old source recursively reuses THIS origin, not the destination teleport.
// Repeated (origin, destination-tile) state proves nontermination; no recursion
// or timeout is needed in this offline checker. New source visits teleport IDs.
function traceGraph(array $edges, string $origin, ?string $tile, bool $visited): string {
    $seen = [$origin => true];
    $states = [];
    while ($tile !== null && isset($edges[$tile])) {
        if ($visited) {
            if (isset($seen[$tile])) { return 'cycle'; }
            $seen[$tile] = true;
        } else {
            if (isset($states[$tile])) { return 'nonterminating'; }
            $states[$tile] = true;
            if ($edges[$tile] === $origin) { return 'cycle'; }
        }
        $tile = $edges[$tile];
    }
    return 'acyclic';
}
$cases = [
    ['self cycle', ['A' => 'A'], 'A', 'A', 'cycle'],
    ['cycle containing origin', ['A' => 'B', 'B' => 'A'], 'A', 'B', 'cycle'],
    ['suffix cycle A->B->C->B', ['A' => 'B', 'B' => 'C', 'C' => 'B'], 'A', 'B', 'cycle'],
    ['suffix self cycle A->B->B', ['A' => 'B', 'B' => 'B'], 'A', 'B', 'cycle'],
    ['ordinary terminal', ['A' => 'B', 'B' => 'C'], 'A', 'B', 'acyclic'],
    ['missing first tile', ['A' => 'B'], 'A', null, 'acyclic'],
    ['unreachable cycle', ['A' => 'D', 'B' => 'C', 'C' => 'B'], 'A', 'D', 'acyclic'],
];
$longChain = [];
for ($i = 0; $i < 4096; ++$i) { $longChain[(string)$i] = (string)($i + 1); }
$cases[] = ['4096-link acyclic trace', $longChain, '0', '1', 'acyclic'];
$failures = 0;
foreach ($cases as [$name, $edges, $origin, $tile, $expected]) {
    $actual = traceGraph($edges, $origin, $tile, $visited);
    $ok = $actual === $expected;
    if (!$ok) { ++$failures; }
    echo ($ok ? 'PASS: ' : 'FAIL: ') . "$name expected=$expected actual=$actual\n";
}
echo 'RESULT: ' . ($failures === 0 ? 'PASS' : 'FAIL') . ' (' . count($cases) . " graph traces, $failures failures; engine not executed)\n";
exit($failures === 0 ? 0 : 1);
