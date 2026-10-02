<?php
/**
 * JSON helpers for provider signatures.
 *
 * NOWPayments signs its IPN body as HMAC-SHA512 over the JSON with every object's keys sorted. Decoding and
 * re-encoding in PHP can change number spelling (1.2e-5 vs 0.000012), so sortedRaw() re-serialises the body
 * with sorted keys but keeps every number exactly as it arrived. decodeExact() decodes with every number as that
 * text, so amounts can be compared exactly (json_decode turns them into floats).
 */

namespace LunarisPayments;

defined('MYAAC') or die('Direct access not allowed!');

final class Json
{
	private string $s;
	private int $i = 0;
	private bool $quoteNumbers = false;

	private function __construct(string $s)
	{
		$this->s = $s;
	}

	/** The body re-serialised with sorted object keys and the original number literals. */
	public static function sortedRaw(string $json): string
	{
		return self::reserialise($json, false);
	}

	/** Like json_decode($json, true), but every number comes back as the string it was written as ("1.2e-5"). */
	public static function decodeExact(string $json): mixed
	{
		return json_decode(self::reserialise($json, true), true, 512, JSON_THROW_ON_ERROR);
	}

	private static function reserialise(string $json, bool $quoteNumbers): string
	{
		$parser = new self($json);
		$parser->quoteNumbers = $quoteNumbers;
		$parser->skipSpace();
		$out = $parser->value();
		$parser->skipSpace();
		if ($parser->i !== strlen($parser->s)) {
			throw new \InvalidArgumentException('Trailing data after JSON value');
		}
		return $out;
	}

	/** The documented PHP way: decode, sort keys recursively, encode without escaped slashes. */
	public static function sortedDecoded(string $json): string
	{
		$data = json_decode($json, true, 64, JSON_THROW_ON_ERROR);
		self::ksortRecursive($data);
		return json_encode($data, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_LINE_TERMINATORS);
	}

	public static function ksortRecursive(&$value): void
	{
		if (!is_array($value)) {
			return;
		}
		if (!array_is_list($value)) {
			ksort($value, SORT_STRING);
		}
		foreach ($value as &$child) {
			self::ksortRecursive($child);
		}
	}

	private function skipSpace(): void
	{
		$len = strlen($this->s);
		while ($this->i < $len && strpos(" \t\r\n", $this->s[$this->i]) !== false) {
			$this->i++;
		}
	}

	private function value(): string
	{
		$c = $this->s[$this->i] ?? '';
		if ($c === '{') {
			return $this->object();
		}
		if ($c === '[') {
			return $this->arrayValue();
		}
		if ($c === '"') {
			return $this->encodeString($this->stringToken());
		}
		foreach (['true', 'false', 'null'] as $word) {
			if (substr($this->s, $this->i, strlen($word)) === $word) {
				$this->i += strlen($word);
				return $word;
			}
		}
		if (preg_match('/-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?/A', $this->s, $m, 0, $this->i)) {
			$this->i += strlen($m[0]);
			return $this->quoteNumbers ? '"' . $m[0] . '"' : $m[0];
		}
		throw new \InvalidArgumentException('Invalid JSON at offset ' . $this->i);
	}

	private function object(): string
	{
		$this->i++; // {
		$members = [];
		$this->skipSpace();
		if (($this->s[$this->i] ?? '') === '}') {
			$this->i++;
			return '{}';
		}
		while (true) {
			$this->skipSpace();
			$key = $this->stringToken();
			$this->skipSpace();
			if (($this->s[$this->i] ?? '') !== ':') {
				throw new \InvalidArgumentException('Expected : at offset ' . $this->i);
			}
			$this->i++;
			$this->skipSpace();
			$members[$key] = $this->value();
			$this->skipSpace();
			$c = $this->s[$this->i] ?? '';
			$this->i++;
			if ($c === '}') {
				break;
			}
			if ($c !== ',') {
				throw new \InvalidArgumentException('Expected , or } at offset ' . ($this->i - 1));
			}
		}
		ksort($members, SORT_STRING);
		$parts = [];
		foreach ($members as $key => $value) {
			$parts[] = $this->encodeString((string)$key) . ':' . $value;
		}
		return '{' . implode(',', $parts) . '}';
	}

	private function arrayValue(): string
	{
		$this->i++; // [
		$items = [];
		$this->skipSpace();
		if (($this->s[$this->i] ?? '') === ']') {
			$this->i++;
			return '[]';
		}
		while (true) {
			$this->skipSpace();
			$items[] = $this->value();
			$this->skipSpace();
			$c = $this->s[$this->i] ?? '';
			$this->i++;
			if ($c === ']') {
				break;
			}
			if ($c !== ',') {
				throw new \InvalidArgumentException('Expected , or ] at offset ' . ($this->i - 1));
			}
		}
		return '[' . implode(',', $items) . ']';
	}

	private function stringToken(): string
	{
		if (!preg_match('/"(?:[^"\\\\]|\\\\.)*"/As', $this->s, $m, 0, $this->i)) {
			throw new \InvalidArgumentException('Invalid string at offset ' . $this->i);
		}
		$this->i += strlen($m[0]);
		return json_decode($m[0], false, 2, JSON_THROW_ON_ERROR);
	}

	private function encodeString(string $value): string
	{
		return json_encode($value, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_LINE_TERMINATORS);
	}
}
