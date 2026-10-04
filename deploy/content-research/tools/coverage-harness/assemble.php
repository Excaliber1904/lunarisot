<?php
$w = $argv[1];
$t = file_get_contents("$w/report-template.md");
$t = str_replace('<<TABLE>>', rtrim(file_get_contents("$w/table.md")), $t);
$t = str_replace('<<SMALL>>', rtrim(file_get_contents("$w/table-small.md")), $t);
file_put_contents(dirname($w) . '/H2-coverage.md', $t);
echo strlen($t) . "\n";
