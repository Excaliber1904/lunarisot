// Engine chat K (2026-10-07), the k03 test harness: a stand-in for Canary's config manager with the keys
// src/database/database.cpp reads (the connection's settings; the backup switch, off).
#pragma once

#include <cstdint>
#include <string>

enum FakeConfigKey {
	MYSQL_HOST,
	MYSQL_USER,
	MYSQL_PASS,
	MYSQL_DB,
	MYSQL_SOCK,
	SQL_PORT,
	MYSQL_DB_BACKUP,
};

class FakeConfigManager {
public:
	const std::string &getString(FakeConfigKey) const {
		static const std::string value = "test";
		return value;
	}
	int32_t getNumber(FakeConfigKey) const {
		return 3306;
	}
	bool getBoolean(FakeConfigKey) const {
		return false;
	}
};

inline FakeConfigManager &g_configManager() {
	static FakeConfigManager instance;
	return instance;
}
