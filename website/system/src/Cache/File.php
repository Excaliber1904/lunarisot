<?php
/**
 * File cache class
 *
 * @package   MyAAC
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */

namespace MyAAC\Cache;

class File
{
	private string $prefix;
	private string $dir;
	private bool $enabled;

	public function __construct($prefix = '', $dir = '')
	{
		$this->prefix = $prefix;
		$this->dir = $dir;

		ensureFolderExists($this->dir);
		ensureIndexExists($this->dir);

		$this->enabled = (file_exists($this->dir) && is_dir($this->dir) && is_writable($this->dir));
	}

	public function set($key, $var, $ttl = 0): void
	{
		$file = $this->_name($key);

		if ($ttl === 0) {
			$ttl = 365 * 24 * 60 * 60; // 365 days
		}

		// TibiaOT (Astra review 03, round 2, B-10): written to a file of its own, given its expiry, then renamed into place
		// (one step on Linux), so a reader never gets half a value. Written in place, a page reading it meanwhile got a
		// cut-off value, and the database's caches (typed arrays) then threw: a blank 500.
		$tmp = $file . '.' . bin2hex(random_bytes(6)) . '.tmp';
		if (file_put_contents($tmp, $var) === false) {
			@unlink($tmp);
			return;
		}
		touch($tmp, time() + $ttl);
		for ($try = 0; $try < 3; $try++) {
			if (@rename($tmp, $file)) {
				return;
			}
			usleep(2000); // Windows: a reader still has the file open
		}
		@unlink($tmp); // the old entry stays until the next write
	}

	public function get($key): string
	{
		$tmp = '';
		if ($this->fetch($key, $tmp)) {
			return $tmp;
		}

		return '';
	}

	public function fetch($key, &$var): bool
	{
		$file = $this->_name($key);
		if (!file_exists($file) || @filemtime($file) < time()) {
			return false;
		}

		// TibiaOT (Astra review 03, round 3, B-10): a read that fails (the entry removed in between, e.g. by a cache clear) is
		// a miss; it was a hit with the value false, which typed readers (Settings, the database class) could not take
		$value = @file_get_contents($file);
		if ($value === false) {
			return false;
		}
		$var = $value;
		return true;
	}

	public function delete($key): void
	{
		$file = $this->_name($key);
		if (file_exists($file)) {
			unlink($file);
		}
	}

	public function enabled(): bool {
		return $this->enabled;
	}

	private function _name($key): string {
		return sprintf('%s%s%s', $this->dir, $this->prefix, sha1($key));
	}
}
