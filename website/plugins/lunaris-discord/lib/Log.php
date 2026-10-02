<?php
/**
 * One line per action on stdout: cron appends it to the website's system/logs/discord.log. A run with nothing to do
 * prints nothing. Lines never contain a webhook address or token (webhooks are named: news, deaths, ...).
 */
declare(strict_types=1);

namespace LunarisDiscord;

if (!defined('LUNARIS_DISCORD')) {
	http_response_code(404);
	exit(1);
}

final class Log
{
	/** @var list<string> */
	public array $lines = [];

	public function line(string $text): void
	{
		$line = date('Y-m-d H:i:s') . ' ' . str_replace(["\r", "\n"], ' ', $text);
		$this->lines[] = $line;
		echo $line, PHP_EOL;
	}
}
