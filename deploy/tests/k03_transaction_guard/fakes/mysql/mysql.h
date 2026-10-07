// Engine chat K (2026-10-07), the k03 test harness: a stand-in for MariaDB's client header with just what Canary's
// src/database/database.cpp calls. The test (k03_transaction_guard.cpp) defines these functions: they record what the
// database code sends and fail or throw on demand. Not the C API's linkage: the stand-ins may throw.
#pragma once

#include <cstddef>
#include <cstdint>

struct MYSQL {
	int unused;
};
struct MYSQL_RES {
	int unused;
};
struct MYSQL_FIELD {
	const char* name;
};
using MYSQL_ROW = char**;
using my_ulonglong = unsigned long long;
enum mysql_option {
	MYSQL_OPT_RECONNECT,
	MYSQL_OPT_SSL_VERIFY_SERVER_CERT,
};
constexpr unsigned int CR_CONNECTION_ERROR = 2002;
constexpr unsigned int CR_CONN_HOST_ERROR = 2003;
constexpr unsigned int CR_SERVER_GONE_ERROR = 2006;
constexpr unsigned int CR_SERVER_LOST = 2013;

MYSQL* mysql_init(MYSQL* handle);
int mysql_options(MYSQL* handle, mysql_option option, const void* value);
MYSQL* mysql_real_connect(MYSQL* handle, const char* host, const char* user, const char* password, const char* database, unsigned int port, const char* socket, unsigned long flags);
int mysql_query(MYSQL* handle, const char* query);
MYSQL_RES* mysql_store_result(MYSQL* handle);
void mysql_free_result(MYSQL_RES* result);
const char* mysql_error(MYSQL* handle);
unsigned int mysql_errno(MYSQL* handle);
int mysql_rollback(MYSQL* handle);
int mysql_commit(MYSQL* handle);
unsigned long mysql_real_escape_string(MYSQL* handle, char* to, const char* from, unsigned long length);
my_ulonglong mysql_insert_id(MYSQL* handle);
const char* mysql_get_client_info();
unsigned int mysql_num_fields(MYSQL_RES* result);
MYSQL_FIELD* mysql_fetch_fields(MYSQL_RES* result);
MYSQL_ROW mysql_fetch_row(MYSQL_RES* result);
unsigned long* mysql_fetch_lengths(MYSQL_RES* result);
my_ulonglong mysql_num_rows(MYSQL_RES* result);
void mysql_close(MYSQL* handle);
