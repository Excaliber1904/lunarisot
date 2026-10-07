// Engine chat K (2026-10-07), the k03 test harness (deploy/tests/k03_transaction_guard.ps1): a stand-in for Canary's
// src/declarations.hpp, so that the real src/database/database.hpp and database.cpp compile on their own (no PCH, no
// game): the standard headers they use, the transaction states (Canary's own header), a recording logger, and zlib's
// three calls (database backups; never made by the test).
#pragma once

#include <atomic>
#include <chrono>
#include <concepts>
#include <cstdint>
#include <cstdlib>
#include <exception>
#include <filesystem>
#include <fstream>
#include <functional>
#include <map>
#include <memory>
#include <mutex>
#include <stdexcept>
#include <string>
#include <string_view>
#include <thread>
#include <utility>
#include <vector>

#include <fmt/chrono.h>
#include <fmt/format.h>

#include "database/database_definitions.hpp"

class FakeLogger {
public:
	template <typename... Args>
	void error(fmt::format_string<Args...> format, Args &&... args) {
		add("error", fmt::format(format, std::forward<Args>(args)...));
	}
	template <typename... Args>
	void warn(fmt::format_string<Args...> format, Args &&... args) {
		add("warning", fmt::format(format, std::forward<Args>(args)...));
	}
	template <typename... Args>
	void info(fmt::format_string<Args...> format, Args &&... args) {
		add("info", fmt::format(format, std::forward<Args>(args)...));
	}
	template <typename... Args>
	void debug(fmt::format_string<Args...> format, Args &&... args) {
		add("debug", fmt::format(format, std::forward<Args>(args)...));
	}
	template <typename... Args>
	void trace(fmt::format_string<Args...> format, Args &&... args) {
		add("trace", fmt::format(format, std::forward<Args>(args)...));
	}
	std::vector<std::string> lines() {
		std::scoped_lock lock(mutex);
		return logged;
	}

private:
	void add(const char* level, std::string text) {
		std::scoped_lock lock(mutex);
		logged.push_back(std::string(level) + ": " + text);
	}
	std::mutex mutex;
	std::vector<std::string> logged;
};
FakeLogger &g_logger();

using gzFile = void*;
gzFile gzopen(const char* path, const char* mode);
int gzwrite(gzFile file, const void* data, unsigned length);
int gzclose(gzFile file);
