<?php
// Imports Canary's player spells and runes into the website's `myaac_spells` table.
// MyAAC can only import spells.xml; Canary defines spells as Lua scripts. The parser lives in the website
// (system/src/CanaryData.php) so Admin > Server Data > Reload uses the same code.
// Used by myaac-bootstrap.php: import_canary_spells(PDO $pdo, string $serverPath): int

declare(strict_types=1);

if (!class_exists(\MyAAC\CanaryData::class)) { // not already autoloaded by MyAAC
	require_once (defined('WEB') ? WEB : __DIR__ . '/../website') . '/system/src/CanaryData.php';
}

function import_canary_spells(PDO $pdo, string $serverPath): int
{
	return \MyAAC\CanaryData::importSpells($pdo, $serverPath);
}
