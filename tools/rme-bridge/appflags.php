<?php
// Lists every object of the 15.11 client's appearances.dat with the flags a mapper needs (C2 map chat, 2026-10-05):
//   tools\php\php.exe tools\rme-bridge\appflags.php [--out=<file.tsv>] [client\assets]
// Columns: id, name (the client's), flags, light (brightness/colour index), hook (south|east), elevation, automap
// colour, ground speed. Flags: ground (bank), clip (ground border), bottom, top, container, stack, use, multiuse,
// unpass, unmove (cannot be pushed), unsight (blocks sight), avoid, take (can be picked up), hang (hangable on a wall),
// rotate, wrap, unwrap, market, npc (NPC trade data), corpse, write, liquid.
// Field numbers from CipSoft's appearances.proto (the same the client launch and C1 chats used): Appearances.object = 1;
// Appearance id 1, flags 3, name 4; AppearanceFlags bank 1, clip 2, bottom 3, top 4, container 5, cumulative 6,
// usable 7, multiuse 9, write 10, liquidpool 12, unpass 13, unmove 14, unsight 15, avoid 16, take 18,
// liquidcontainer 19, hang 20, hook 21 (direction 1: 1 south, 2 east), rotate 22, light 23 (brightness 1, colour 2),
// height 27 (elevation 1), automap 30 (colour 1), market 36, wrap 37, unwrap 38, npcsaledata 40, corpse 42.

$dir = 'client/assets';
$out = null;
foreach (array_slice($argv, 1) as $arg) {
	if (str_starts_with($arg, '--out=')) {
		$out = substr($arg, 6);
	} else {
		$dir = $arg;
	}
}
$files = glob(rtrim($dir, '/\\') . '/appearances-*.dat');
if (!$files) {
	fwrite(STDERR, "no appearances-*.dat in $dir\n");
	exit(2);
}
$b = file_get_contents($files[0]);

function varint(string $b, int &$i): int {
	$v = 0;
	$shift = 0;
	while (true) {
		$c = ord($b[$i++]);
		$v |= ($c & 0x7F) << $shift;
		if ($c < 0x80) {
			return $v;
		}
		$shift += 7;
	}
}
// calls $fn(field, wire, value|payload) for each field of a message
function walk(string $b, callable $fn): void {
	$i = 0;
	$n = strlen($b);
	while ($i < $n) {
		$key = varint($b, $i);
		$f = $key >> 3;
		$w = $key & 7;
		if ($w === 0) {
			$fn($f, 0, varint($b, $i));
		} elseif ($w === 2) {
			$len = varint($b, $i);
			$fn($f, 2, substr($b, $i, $len));
			$i += $len;
		} elseif ($w === 5) {
			$fn($f, 5, substr($b, $i, 4));
			$i += 4;
		} elseif ($w === 1) {
			$fn($f, 1, substr($b, $i, 8));
			$i += 8;
		} else {
			throw new RuntimeException("wire type $w");
		}
	}
}

$bools = [2 => 'clip', 3 => 'bottom', 4 => 'top', 5 => 'container', 6 => 'stack', 7 => 'use', 9 => 'multiuse',
	12 => 'liquid', 13 => 'unpass', 14 => 'unmove', 15 => 'unsight', 16 => 'avoid', 18 => 'take', 19 => 'liquid',
	20 => 'hang', 22 => 'rotate', 37 => 'wrap', 38 => 'unwrap', 42 => 'corpse'];
$rows = [];
walk($b, function ($f, $w, $v) use (&$rows, $bools) {
	if ($f !== 1 || $w !== 2) {
		return; // objects only
	}
	$o = ['id' => 0, 'name' => '', 'flags' => [], 'light' => '', 'hook' => '', 'elev' => '', 'automap' => '', 'speed' => ''];
	walk($v, function ($f, $w, $v) use (&$o, $bools) {
		if ($f === 1 && $w === 0) {
			$o['id'] = $v;
		} elseif ($f === 4 && $w === 2) {
			$o['name'] = $v;
		} elseif ($f === 3 && $w === 2) {
			walk($v, function ($f, $w, $v) use (&$o, $bools) {
				if (isset($bools[$f]) && $w === 0 && $v) {
					$o['flags'][] = $bools[$f];
				} elseif ($f === 1 && $w === 2) {
					$o['flags'][] = 'ground';
					walk($v, function ($f, $w, $v) use (&$o) {
						if ($f === 1) {
							$o['speed'] = $v;
						}
					});
				} elseif ($f === 10 && $w === 2) {
					$o['flags'][] = 'write';
				} elseif ($f === 21 && $w === 2) {
					walk($v, function ($f, $w, $v) use (&$o) {
						if ($f === 1) {
							$o['hook'] = $v === 1 ? 'south' : ($v === 2 ? 'east' : (string)$v);
						}
					});
				} elseif ($f === 23 && $w === 2) {
					$l = [0, 0];
					walk($v, function ($f, $w, $v) use (&$l) {
						if ($f === 1) {
							$l[0] = $v;
						} elseif ($f === 2) {
							$l[1] = $v;
						}
					});
					$o['light'] = $l[0] . '/' . $l[1];
				} elseif ($f === 27 && $w === 2) {
					walk($v, function ($f, $w, $v) use (&$o) {
						if ($f === 1) {
							$o['elev'] = $v;
						}
					});
				} elseif ($f === 30 && $w === 2) {
					walk($v, function ($f, $w, $v) use (&$o) {
						if ($f === 1) {
							$o['automap'] = $v;
						}
					});
				} elseif ($f === 36 && $w === 2) {
					$o['flags'][] = 'market';
				} elseif ($f === 40 && $w === 2) {
					if (!in_array('npc', $o['flags'], true)) {
						$o['flags'][] = 'npc';
					}
				}
			});
		}
	});
	$rows[] = $o;
});
$lines = ["id\tname\tflags\tlight\thook\televation\tautomap\tspeed"];
foreach ($rows as $o) {
	$lines[] = implode("\t", [$o['id'], str_replace(["\t", "\n"], ' ', $o['name']), implode(',', $o['flags']),
		$o['light'], $o['hook'], $o['elev'], $o['automap'], $o['speed']]);
}
$text = implode("\n", $lines) . "\n";
if ($out) {
	file_put_contents($out, $text);
	printf("%d objects -> %s\n", count($rows), $out);
} else {
	echo $text;
}
