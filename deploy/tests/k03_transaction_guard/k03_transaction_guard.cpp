// Engine chat K (2026-10-07), the test of `k03-transaction-guard` (LAUNCH-PLAN finding (62)): Canary's real
// src/database/database.hpp and database.cpp, compiled against stand-ins (fakes/: MariaDB's client calls, the logger, the
// config) by deploy/tests/k03_transaction_guard.ps1. Since j01 a transaction holds the connection's lock from before
// "BEGIN" to the commit or the rollback; before k03 the lock was released by hand on each of those paths, so an exception
// between them (BEGIN throwing instead of failing, an exception that is no std::exception leaving the transaction) kept it
// for good: every other query of the server then waited forever, and the next "BEGIN" committed what was left of the
// open transaction. Each case runs in its own process (k03_transaction_guard.exe <case>): a lock kept for good blocks
// the probe thread, so that case prints FAIL and ends at once. Exit code: the number of FAIL lines.
#include "database/database.hpp"

#include <cstdio>
#include <cstring>

namespace fake {
	std::mutex mutex;
	std::vector<std::string> sent; // every query, then "COMMIT" / "ROLLBACK", in order
	int commits = 0;
	int rollbacks = 0;
	std::atomic<bool> throwOnBegin = false;
	std::atomic<bool> failCommit = false;
	MYSQL handle {};

	void record(std::string what) {
		std::scoped_lock lock(mutex);
		sent.push_back(std::move(what));
	}
	std::vector<std::string> log() {
		std::scoped_lock lock(mutex);
		return sent;
	}
}

FakeLogger &g_logger() {
	static FakeLogger logger;
	return logger;
}

gzFile gzopen(const char*, const char*) {
	return nullptr;
}
int gzwrite(gzFile, const void*, unsigned) {
	return 0;
}
int gzclose(gzFile) {
	return 0;
}

MYSQL* mysql_init(MYSQL*) {
	return &fake::handle;
}
int mysql_options(MYSQL*, mysql_option, const void*) {
	return 0;
}
MYSQL* mysql_real_connect(MYSQL* handle, const char*, const char*, const char*, const char*, unsigned int, const char*, unsigned long) {
	return handle;
}
int mysql_query(MYSQL*, const char* query) {
	const std::string text(query);
	fake::record(text);
	if (text == "BEGIN" && fake::throwOnBegin) {
		throw std::runtime_error("the connection threw at BEGIN");
	}
	return 0;
}
MYSQL_RES* mysql_store_result(MYSQL*) {
	return nullptr;
}
void mysql_free_result(MYSQL_RES*) { }
const char* mysql_error(MYSQL*) {
	return "the stand-in's error";
}
unsigned int mysql_errno(MYSQL*) {
	return 1213;
}
int mysql_rollback(MYSQL*) {
	fake::record("ROLLBACK");
	std::scoped_lock lock(fake::mutex);
	++fake::rollbacks;
	return 0;
}
int mysql_commit(MYSQL*) {
	fake::record("COMMIT");
	std::scoped_lock lock(fake::mutex);
	++fake::commits;
	return fake::failCommit ? 1 : 0;
}
unsigned long mysql_real_escape_string(MYSQL*, char* to, const char* from, unsigned long length) {
	std::memcpy(to, from, length);
	return length;
}
my_ulonglong mysql_insert_id(MYSQL*) {
	return 0;
}
const char* mysql_get_client_info() {
	return "stand-in";
}
unsigned int mysql_num_fields(MYSQL_RES*) {
	return 0;
}
MYSQL_FIELD* mysql_fetch_fields(MYSQL_RES*) {
	return nullptr;
}
MYSQL_ROW mysql_fetch_row(MYSQL_RES*) {
	return nullptr;
}
unsigned long* mysql_fetch_lengths(MYSQL_RES*) {
	return nullptr;
}
my_ulonglong mysql_num_rows(MYSQL_RES*) {
	return 0;
}
void mysql_close(MYSQL*) { }

namespace {
	int failures = 0;

	void check(bool condition, const std::string &text) {
		std::printf("%s %s\n", condition ? "PASS" : "FAIL", text.c_str());
		if (!condition) {
			++failures;
		}
	}

	// another thread asks for the connection: true if it got it within 3 seconds
	bool lockIsFree() {
		auto done = std::make_shared<std::atomic<bool>>(false);
		std::thread([done] {
			Database::getInstance().executeQuery("PROBE");
			done->store(true);
		}).detach();
		for (int i = 0; i < 300 && !done->load(); ++i) {
			std::this_thread::sleep_for(std::chrono::milliseconds(10));
		}
		return done->load();
	}

	// a kept lock blocks every later check of this case: report it and end here
	void checkLockFree(const std::string &text) {
		const bool free = lockIsFree();
		check(free, text);
		if (!free) {
			std::printf("the connection's lock is kept for good: the case ends here\n");
			std::fflush(stdout);
			std::_Exit(failures);
		}
	}

	int count(const char* what) {
		std::scoped_lock lock(fake::mutex);
		return what == std::string("COMMIT") ? fake::commits : fake::rollbacks;
	}

	bool sentInOrder(const std::vector<std::string> &wanted) {
		const auto sent = fake::log();
		size_t at = 0;
		for (const auto &item : sent) {
			if (at < wanted.size() && item == wanted[at]) {
				++at;
			}
		}
		return at == wanted.size();
	}

	size_t position(const std::string &item) {
		const auto sent = fake::log();
		for (size_t i = 0; i < sent.size(); ++i) {
			if (sent[i] == item) {
				return i;
			}
		}
		return sent.size();
	}
}

int main(int argc, char** argv) {
	const std::string which = argc > 1 ? argv[1] : "";
	auto &db = Database::getInstance();
	const std::string host = "h", user = "u", password = "p", database = "d", socket;
	if (!db.connect(&host, &user, &password, &database, 3306, &socket)) {
		std::printf("FAIL the stand-in connection\n");
		return 1;
	}
	checkLockFree("the connection's lock is free at the start");

	if (which == "normal") {
		// a transaction that goes through: BEGIN, its query, COMMIT; the lock free after it
		const bool ok = DBTransaction::executeWithinTransaction([] {
			return Database::getInstance().executeQuery("INSIDE");
		});
		check(ok, "the transaction went through");
		check(sentInOrder({ "BEGIN", "INSIDE", "COMMIT" }), "BEGIN, the query, COMMIT were sent in order");
		check(count("COMMIT") == 1 && count("ROLLBACK") == 0, "one commit, no rollback");
		checkLockFree("the lock is free after the commit");
	} else if (which == "held") {
		// j01 kept: while a transaction runs, another thread's query waits for its end
		DBTransaction::executeWithinTransaction([] {
			Database::getInstance().executeQuery("INSIDE-1");
			std::thread([] {
				Database::getInstance().executeQuery("OTHER");
			}).detach();
			std::this_thread::sleep_for(std::chrono::milliseconds(300));
			return Database::getInstance().executeQuery("INSIDE-2");
		});
		std::this_thread::sleep_for(std::chrono::milliseconds(300));
		check(position("OTHER") > position("COMMIT") && position("COMMIT") > position("INSIDE-2"), "another thread's query ran only after the commit (j01)");
		checkLockFree("the lock is free after the commit");
	} else if (which == "std-exception") {
		// a std::exception in the transaction: rolled back, the lock free (as before k03)
		const bool ok = DBTransaction::executeWithinTransaction([]() -> bool {
			Database::getInstance().executeQuery("INSIDE");
			throw DatabaseException("a step of the save failed");
		});
		check(!ok, "the transaction reports the failure");
		check(count("ROLLBACK") == 1 && count("COMMIT") == 0, "it was rolled back, not committed");
		checkLockFree("the lock is free after the rollback");
	} else if (which == "rollback-on-failure") {
		const bool ok = DBTransaction::executeWithinTransactionRollbackOnFailure([] {
			Database::getInstance().executeQuery("INSIDE");
			return false;
		});
		check(!ok && count("ROLLBACK") == 1 && count("COMMIT") == 0, "a callback answering false is rolled back");
		checkLockFree("the lock is free after the rollback");
	} else if (which == "commit-fails") {
		fake::failCommit = true;
		const bool ok = DBTransaction::executeWithinTransaction([] {
			return Database::getInstance().executeQuery("INSIDE");
		});
		check(!ok, "the transaction reports the failed commit");
		check(count("ROLLBACK") == 1, "no transaction is left open on the connection: rolled back after the failed commit");
		checkLockFree("the lock is free after the failed commit");
	} else if (which == "begin-throws") {
		// "BEGIN" throwing instead of failing (finding (62)): before k03 the lock was taken and never released
		fake::throwOnBegin = true;
		const bool ok = DBTransaction::executeWithinTransaction([] {
			return Database::getInstance().executeQuery("INSIDE");
		});
		fake::throwOnBegin = false;
		check(!ok, "the transaction reports that it could not begin");
		check(position("INSIDE") == fake::log().size(), "its callback never ran");
		checkLockFree("the lock is free after BEGIN threw");
	} else if (which == "other-exception") {
		// an exception that is no std::exception leaves the transaction (executeWithinTransaction catches only those):
		// before k03 nothing rolled it back and the lock was kept
		bool reached = false;
		try {
			DBTransaction::executeWithinTransaction([]() -> bool {
				Database::getInstance().executeQuery("INSIDE");
				throw 42;
			});
		} catch (int) {
			reached = true;
		}
		check(reached, "the exception reached the caller");
		check(count("ROLLBACK") == 1 && count("COMMIT") == 0, "the transaction it left was rolled back");
		checkLockFree("the lock is free after it");
	} else {
		std::printf("FAIL unknown case \"%s\" (normal, held, std-exception, rollback-on-failure, commit-fails, begin-throws, other-exception)\n", which.c_str());
		return 1;
	}
	if (failures) {
		for (const auto &line : g_logger().lines()) {
			std::printf("  logged %s\n", line.c_str());
		}
	}
	std::fflush(stdout);
	// (no destructors: a case's probe thread may still wait on a lock the old code kept)
	std::_Exit(failures);
}
