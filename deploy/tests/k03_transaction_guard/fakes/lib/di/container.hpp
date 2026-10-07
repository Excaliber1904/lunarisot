// Engine chat K (2026-10-07), the k03 test harness: a stand-in for Canary's dependency injection: one instance per type.
#pragma once

template <typename T>
T &inject() {
	static T instance;
	return instance;
}
