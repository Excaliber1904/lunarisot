// Engine chat K (2026-10-07), the k03 test harness: Canary's metrics as the release builds them (switched off).
#pragma once

#include <string_view>

namespace metrics {
	class lock_latency {
	public:
		explicit lock_latency(std::string_view) { }
		void stop() { }
	};
	class query_latency {
	public:
		explicit query_latency(std::string_view) { }
		void stop() { }
	};
}
