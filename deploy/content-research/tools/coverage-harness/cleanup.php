<?php
$f = dirname($argv[1]) . '/H2-coverage.md';
if (file_exists($f) && filesize($f) === 0) { unlink($f); echo "removed empty $f\n"; }
