<?php
/**
 * Sol T1-01: offline, source-checked rollback trace; no C++ execution or DB.
 * Usage: tools/php/php.exe -n deploy/tests/sol_t1_storage_commit.php <source-root>
 * <source-root> contains src/. The steward registers this in tools-suite.ps1,
 * and separately proves the engine behavior with the FINDINGS.md server recipe.
 */
declare(strict_types=1);

function cppCode(string $path): string {
    $text = file_get_contents($path);
    if ($text === false) {
        throw new RuntimeException('Cannot read source: ' . $path);
    }
    return preg_replace('~//[^\r\n]*|/\*.*?\*/|"(?:\\\\.|[^"\\\\])*"|\x27(?:\\\\.|[^\x27\\\\])*\x27~s', ' ', $text) ?? throw new RuntimeException('Lexer failed');
}

function cppBlock(string $code, int $open): string {
    $depth = 0;
    for ($i = $open, $length = strlen($code); $i < $length; ++$i) {
        if ($code[$i] === '{') { ++$depth; }
        if ($code[$i] === '}' && --$depth === 0) {
            return substr($code, $open + 1, $i - $open - 1);
        }
    }
    throw new RuntimeException('Unterminated block');
}

function cppFunction(string $code, string $signature): string {
    $start = strpos($code, $signature);
    if ($start === false || ($open = strpos($code, '{', $start)) === false) {
        throw new RuntimeException('Missing function: ' . $signature);
    }
    return cppBlock($code, $open);
}

$root = $argv[1] ?? '';
if ($root === '' || !is_dir($root . '/src')) {
    fwrite(STDERR, "Usage: sol_t1_storage_commit.php <source-root containing src/>\n");
    exit(2);
}
$failures = 0;
$checks = 0;
function checkTrace(bool $ok, string $message): void {
    global $checks, $failures;
    ++$checks;
    if (!$ok) { ++$failures; }
    echo ($ok ? 'PASS: ' : 'FAIL: ') . $message . "\n";
}

try {
    $io = cppCode($root . '/src/io/iologindata.cpp');
    $persist = cppFunction(cppCode($root . '/src/io/functions/iologindata_save_player.cpp'), 'bool IOLoginDataSave::savePlayerStorage(');
    $save = cppFunction($io, 'bool IOLoginData::savePlayer(');
    $guard = cppFunction($io, 'bool IOLoginData::savePlayerGuard(');
    $online = cppFunction($io, 'void IOLoginData::saveOnlyDataForOnlinePlayer(');
    $storage = cppCode($root . '/src/creatures/players/components/player_storage.cpp');
    $clear = cppFunction($storage, 'void PlayerStorage::clearDirty(');
    checkTrace(str_contains($persist, 'storage.delta()') && str_contains($persist, 'repo.deleteKeys(') && str_contains($persist, 'repo.upsert('), 'trace reads actual storage delta and both repository writes');
    checkTrace(str_contains($clear, 'm_modifiedKeys.clear()') && str_contains($clear, 'm_removedKeys.clear()'), 'clearDirty discards both pending upserts and deletions');
    $guardAt = strpos($save, 'savePlayerGuard(player)');
    $kvAt = strpos($save, 'savePlayerKV(player, keysWritten)');
    checkTrace($guardAt !== false && $kvAt !== false && $guardAt < $kvAt && str_contains($guard, 'saveOnlyDataForOnlinePlayer(player)') && str_contains($online, 'IOLoginDataSave::savePlayerStorage(player)'), 'storage SQL precedes the final fallible KV phase in one transaction');

    $early = str_contains($persist, 'storage.clearDirty()');
    $afterCommit = false;
    if (preg_match('/if\s*\(\s*!success\s*\)\s*\{[^{}]*\}\s*else\s*\{/', $save, $match, PREG_OFFSET_CAPTURE) === 1) {
        $open = $match[0][1] + strlen($match[0][0]) - 1;
        $successBlock = cppBlock($save, $open);
        if (preg_match('/if\s*\(\s*!player->isOffline\(\)\s*\)\s*\{/', $successBlock, $onlineMatch, PREG_OFFSET_CAPTURE) === 1) {
            $onlineOpen = $onlineMatch[0][1] + strlen($onlineMatch[0][0]) - 1;
            $afterCommit = str_contains(cppBlock($successBlock, $onlineOpen), 'player->storage().clearDirty()');
        }
    }
    checkTrace(!$early && $afterCommit, 'dirty storage is acknowledged only after successful outer COMMIT');

    // Transaction model with distinct pending delta, DB transaction and durable DB.
    // Source observations above determine acknowledgement timing. No SQL is sent.
    foreach (['late-kv-error', 'commit-error', 'normal'] as $scenario) {
        $durable = ['quest' => 0, 'removed-key' => 7, 'reward' => 0];
        $upserts = ['quest' => 1];
        $deletions = ['removed-key'];
        $attempt = $durable;
        $attempt['quest'] = 1;
        unset($attempt['removed-key']);
        $attempt['reward'] = 1;
        if ($early) { $upserts = []; $deletions = []; }
        if ($scenario === 'normal') {
            $durable = $attempt;
            if ($afterCommit) { $upserts = []; $deletions = []; }
        } else {
            checkTrace($upserts === ['quest' => 1] && $deletions === ['removed-key'], $scenario . ' retains pending upsert and deletion after rollback');
            // Next good save writes full items but only still-pending storage deltas.
            $durable['reward'] = 1;
            foreach ($upserts as $key => $value) { $durable[$key] = $value; }
            foreach ($deletions as $key) { unset($durable[$key]); }
            if ($early || $afterCommit) { $upserts = []; $deletions = []; }
        }
        checkTrace(($durable['quest'] ?? 0) === 1 && !isset($durable['removed-key']) && $durable['reward'] === 1, $scenario . ' commits reward and progress together on retry');
        checkTrace($upserts === [] && $deletions === [], $scenario . ' clears delta after successful commit');
    }
    // Sweep of save components: forge-history queues have the same premature
    // acknowledgement. Later Bosstiary/wheel/storage/KV failures undo their SQL.
    $historySave = cppFunction(cppCode($root . '/src/creatures/players/components/player_forge_history.cpp'), 'bool PlayerForgeHistory::save(');
    $historyHeader = cppCode($root . '/src/creatures/players/components/player_forge_history.hpp');
    $earlyDeletes = str_contains($historySave, 'm_removedHistoryIds.clear()');
    $earlyAdds = str_contains($historySave, 'm_modifiedHistory.clear()');
    $historyAfterCommit = isset($successBlock) && str_contains($successBlock, 'player->forgeHistory().markSaved()');
    if ($historyAfterCommit) {
        $historyMark = cppFunction($historyHeader, 'void markSaved()');
        $historyAfterCommit = str_contains($historyMark, 'm_removedHistoryIds.clear()') && str_contains($historyMark, 'm_modifiedHistory.clear()');
    }
    checkTrace(str_contains($historySave, 'insertQuery.execute()') && str_contains($online, 'player->forgeHistory().save()'), 'forge history also belongs to the enclosing player-save transaction');
    checkTrace(!$earlyAdds && !$earlyDeletes && $historyAfterCommit, 'forge-history queues are acknowledged only after successful outer COMMIT');
    foreach (['history-insert-error', 'later-save-error', 'commit-error', 'normal'] as $scenario) {
        $durableRows = ['old'];
        $pendingDeletes = ['old'];
        $pendingAdds = ['new'];
        if ($earlyDeletes) { $pendingDeletes = []; }
        if ($earlyAdds && $scenario !== 'history-insert-error') { $pendingAdds = []; }
        if ($scenario === 'normal') {
            $durableRows = ['new'];
        } else {
            checkTrace($pendingDeletes === ['old'] && $pendingAdds === ['new'], $scenario . ' retains both history queues after rollback');
            $durableRows = array_values(array_diff($durableRows, $pendingDeletes));
            $durableRows = array_merge($durableRows, $pendingAdds);
        }
        checkTrace($durableRows === ['new'], $scenario . ' preserves history deletion and insertion on successful retry');
    }
} catch (Throwable $error) {
    fwrite(STDERR, 'ERROR: ' . $error->getMessage() . "\n");
    exit(2);
}
echo 'RESULT: ' . ($failures === 0 ? 'PASS' : 'FAIL') . " ($checks checks, $failures failures; source-checked model, engine not executed)\n";
exit($failures === 0 ? 0 : 1);
