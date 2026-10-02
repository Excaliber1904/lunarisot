<?php
/**
 * Canary's key-value store (`kv_store`) keeps each value as a protobuf ValueWrapper (src/protobuf/kv.proto): one field,
 * 1 = string, 2 = int32 (varint), 3 = double, 6 = bool. C++ writes achievement points as int32; Lua numbers are
 * written as doubles. This reads the number either way.
 */

namespace LunarisRankings;

final class Kv
{
	public static function number(?string $value): int
	{
		if ($value === null || $value === '') {
			return 0;
		}
		$tag = ord($value[0]);
		if ($tag === 0x10) { // int32 varint (negative numbers are 10 bytes, two's complement)
			$result = 0;
			$shift = 0;
			for ($i = 1, $n = strlen($value); $i < $n && $shift < 64; $i++) {
				$byte = ord($value[$i]);
				$result |= ($byte & 0x7F) << $shift;
				$shift += 7;
				if (($byte & 0x80) === 0) {
					break;
				}
			}
			return $result > 0x7FFFFFFF ? (int)($result - 0x100000000) : (int)$result;
		}
		if ($tag === 0x19 && strlen($value) >= 9) { // double, little endian
			return (int)round(unpack('e', substr($value, 1, 8))[1]);
		}
		if ($tag === 0x30) { // bool
			return strlen($value) > 1 && ord($value[1]) ? 1 : 0;
		}
		return 0;
	}

	/** A string value (field 1: tag 0x0A, a varint length, the bytes); '' for anything else. */
	public static function text(?string $value): string
	{
		if ($value === null || $value === '' || ord($value[0]) !== 0x0A) {
			return '';
		}
		$length = 0;
		$shift = 0;
		$i = 1;
		for ($n = strlen($value); $i < $n && $shift < 32; $i++) {
			$byte = ord($value[$i]);
			$length |= ($byte & 0x7F) << $shift;
			$shift += 7;
			if (($byte & 0x80) === 0) {
				$i++;
				break;
			}
		}
		return substr($value, $i, $length);
	}
}
