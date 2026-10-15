// Engine chat M, m20 (part D6: the reward wall chat's finding (1); deploy/ENGINE-NEXT-CHAT-PROMPT.md): when a daily timed
// global event (the server save, GlobalEvent:time("06:00")) runs on the days the clocks change. Compiled alone by
// deploy/tests/em20_daily_time.ps1 against the build stage's src/lua/global/daily_time.hpp, and run with the time zone
// stubbed to the VPS's (TZ=EST5EDT: US Eastern, as install.sh sets America/New_York). Every answer is checked as a
// UTC time, read with _mkgmtime/gmtime (no local time involved), against Canary's old arithmetic (copied from
// luaGlobalEventTime and GlobalEvents::timer) and the new.
//   D1 (autumn): a server restarted 2026-10-31 06:05 EDT arms its next save: 2026-11-01 06:00 EST (11:00 UTC); the old
//       arithmetic gave 05:00 EST (10:00 UTC), and the server restarted then saved again at 06:00.
//   D2 (spring): restarted 2027-03-13 06:05 EST: 2027-03-14 06:00 EDT (10:00 UTC); the old gave 07:00 EDT.
//   D3 (a run re-armed, autumn): after 2026-10-31 06:00 EDT the next is 2026-11-01 06:00 EST (25 hours); the old 05:00.
//   D4 (spring re-armed): after 2027-03-13 06:00 EST, 2027-03-14 06:00 EDT (23 hours); the old 07:00.
//   D5 (an ordinary day): at 2026-10-20 05:00 EDT, today 06:00 EDT; the run after it 24 hours later.
//   D6 (a run two days late, as after a long pause of the machine): planned 2026-10-20 06:00 EDT, run 2026-10-22 07:00
//       EDT: the next is 2026-10-23 06:00 EDT; the old arithmetic gave 2026-10-21 06:00, past already, so the event ran
//       again at the next check, once for each day it had missed.
//   E1-E4 (ordinary days, where the old arithmetic was right too): a run at midnight from 23:30, at 23:59:59 from
//       23:59:00, the save across a year's end, a run asked for at its own second.
// D3, D4 and D6 go through nextRunAfter, as GlobalEvents::timer does. Each case also checks the old arithmetic (copied
// from the old code) against the wanted time: wrong for D1-D4 and D6, right for D5 and E1-E4, so the test tells the old
// code from the new. Prints PASS/FAIL lines and VERDICT PASS or VERDICT FAIL.
#include <cstdio>
#include <cstdlib>
#include <ctime>

#include "lua/global/daily_time.hpp"

static int failed = 0;

static time_t utc(int year, int month, int day, int hour, int minute, int second = 0) {
	std::tm t {};
	t.tm_year = year - 1900;
	t.tm_mon = month - 1;
	t.tm_mday = day;
	t.tm_hour = hour;
	t.tm_min = minute;
	t.tm_sec = second;
	return _mkgmtime(&t);
}

static void show(char* out, size_t size, time_t moment) {
	std::tm t {};
	gmtime_s(&t, &moment);
	std::strftime(out, size, "%Y-%m-%d %H:%M:%S UTC", &t);
}

// ok: the new answer is the wanted one; oldWrong: whether the old arithmetic must be wrong there (the test's own
// control: it tells the old code from the new)
static void check(bool ok, const char* what, time_t got, time_t wanted, time_t old, bool oldWrong) {
	char g[32], w[32], o[32];
	show(g, sizeof g, got);
	show(w, sizeof w, wanted);
	show(o, sizeof o, old);
	std::printf("%s %s: %s (wanted %s; the old arithmetic %s%s)\n", ok ? "PASS" : "FAIL", what, g, w, o, old == wanted ? ", already right" : ", wrong");
	if (!ok) {
		++failed;
	}
	if ((old != wanted) != oldWrong) {
		std::printf("FAIL %s: the old arithmetic was expected to be %s\n", what, oldWrong ? "wrong" : "right");
		++failed;
	}
}

// Canary's old luaGlobalEventTime: today's hour:min:sec with now's daylight-saving state, a day of seconds added if past
static time_t oldFirstRun(time_t now, int hour, int minute, int second) {
	std::tm* timeinfo = std::localtime(&now);
	timeinfo->tm_hour = hour;
	timeinfo->tm_min = minute;
	timeinfo->tm_sec = second;
	auto difference = static_cast<time_t>(std::difftime(std::mktime(timeinfo), now));
	if (difference < 0) {
		difference += 86400;
	}
	return now + difference;
}

// Canary's old GlobalEvents::timer: the next run a day of seconds later
static time_t oldNextRun(time_t previous) {
	return previous + 86400;
}

int main() {
	_putenv_s("TZ", "EST5EDT");
	_tzset();
	{
		const time_t now = utc(2026, 10, 31, 10, 5); // 06:05 EDT
		const time_t wanted = utc(2026, 11, 1, 11, 0); // 06:00 EST
		const time_t got = LunarisDailyTime::firstRun(now, 6, 0, 0);
		check(got == wanted, "D1: restarted 2026-10-31 06:05 EDT, the next save", got, wanted, oldFirstRun(now, 6, 0, 0), true);
	}
	{
		const time_t now = utc(2027, 3, 13, 11, 5); // 06:05 EST
		const time_t wanted = utc(2027, 3, 14, 10, 0); // 06:00 EDT
		const time_t got = LunarisDailyTime::firstRun(now, 6, 0, 0);
		check(got == wanted, "D2: restarted 2027-03-13 06:05 EST, the next save", got, wanted, oldFirstRun(now, 6, 0, 0), true);
	}
	{
		const time_t previous = utc(2026, 10, 31, 10, 0); // 06:00 EDT
		const time_t wanted = utc(2026, 11, 1, 11, 0); // 06:00 EST
		const time_t got = LunarisDailyTime::nextRunAfter(previous, previous + 1);
		check(got == wanted, "D3: the run after 2026-10-31 06:00 EDT", got, wanted, oldNextRun(previous), true);
	}
	{
		const time_t previous = utc(2027, 3, 13, 11, 0); // 06:00 EST
		const time_t wanted = utc(2027, 3, 14, 10, 0); // 06:00 EDT
		const time_t got = LunarisDailyTime::nextRunAfter(previous, previous + 1);
		check(got == wanted, "D4: the run after 2027-03-13 06:00 EST", got, wanted, oldNextRun(previous), true);
	}
	{
		const time_t now = utc(2026, 10, 20, 9, 0); // 05:00 EDT
		const time_t wanted = utc(2026, 10, 20, 10, 0); // 06:00 EDT
		const time_t got = LunarisDailyTime::firstRun(now, 6, 0, 0);
		check(got == wanted, "D5: at 2026-10-20 05:00 EDT, today's save", got, wanted, oldFirstRun(now, 6, 0, 0), false);
		const time_t after = LunarisDailyTime::nextRunAfter(got, got + 1);
		check(after == utc(2026, 10, 21, 10, 0), "D5: the run after it, 24 hours later", after, utc(2026, 10, 21, 10, 0), oldNextRun(got), false);
	}
	{
		const time_t previous = utc(2026, 10, 20, 10, 0); // 06:00 EDT
		const time_t now = utc(2026, 10, 22, 11, 0); // 07:00 EDT, two days later
		const time_t wanted = utc(2026, 10, 23, 10, 0); // 06:00 EDT
		const time_t got = LunarisDailyTime::nextRunAfter(previous, now);
		check(got == wanted, "D6: a run planned 2026-10-20 06:00 EDT, run 2026-10-22 07:00 EDT, the next", got, wanted, oldNextRun(previous), true);
	}
	{
		const time_t now = utc(2026, 10, 21, 3, 30); // 2026-10-20 23:30 EDT
		const time_t wanted = utc(2026, 10, 21, 4, 0); // 2026-10-21 00:00 EDT
		const time_t got = LunarisDailyTime::firstRun(now, 0, 0, 0);
		check(got == wanted, "E1: at 23:30, a run at midnight", got, wanted, oldFirstRun(now, 0, 0, 0), false);
	}
	{
		const time_t now = utc(2026, 10, 21, 3, 59, 0); // 2026-10-20 23:59:00 EDT
		const time_t wanted = utc(2026, 10, 21, 3, 59, 59); // 23:59:59 EDT the same day
		const time_t got = LunarisDailyTime::firstRun(now, 23, 59, 59);
		check(got == wanted, "E2: at 23:59:00, a run at 23:59:59", got, wanted, oldFirstRun(now, 23, 59, 59), false);
	}
	{
		const time_t now = utc(2026, 12, 31, 11, 5); // 2026-12-31 06:05 EST
		const time_t wanted = utc(2027, 1, 1, 11, 0); // 2027-01-01 06:00 EST
		const time_t got = LunarisDailyTime::firstRun(now, 6, 0, 0);
		check(got == wanted, "E3: restarted 2026-12-31 06:05 EST, the next save, in the new year", got, wanted, oldFirstRun(now, 6, 0, 0), false);
	}
	{
		const time_t now = utc(2026, 10, 20, 10, 0); // 2026-10-20 06:00:00 EDT exactly
		const time_t got = LunarisDailyTime::firstRun(now, 6, 0, 0);
		check(got == now, "E4: at 06:00:00 sharp, the run is now", got, now, oldFirstRun(now, 6, 0, 0), false);
	}
	std::printf("VERDICT %s\n", failed == 0 ? "PASS" : "FAIL");
	return failed == 0 ? 0 : 1;
}
