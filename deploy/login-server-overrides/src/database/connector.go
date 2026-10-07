package database

import (
	"database/sql"
	"time"

	mysqlDriver "github.com/go-sql-driver/mysql"
	"github.com/opentibiabr/login-server/src/configs"
	"github.com/opentibiabr/login-server/src/logger"
)

// LunarisOT (Astra review 04, B-03): the HTTP and the gRPC server each open a pool of their own, and upstream let each
// hold 100 connections: up to 200, more than MariaDB's default of 151 (install.sh sets no other), so a flood of logins
// could leave the game and the website without a connection. Each pool now holds at most 30 (60 in all; this PC runs a
// second login server for server 2 on the same MariaDB: 120), keeps up to 10 idle ones (Go's default of 2 opened and
// closed connections over and over under load), each closed after 5 idle minutes.
const DefaultMaxDbOpenConns = 30
const DefaultMaxDbIdleConns = 10
const dbConnMaxIdleTime = 5 * time.Minute

// Each connection also limits its own statements in MariaDB (sent as one SET when it opens): a login that gives up (its
// context ends) only closes its socket, and the server's thread would otherwise wait on, for a row lock up to 50
// seconds, for a table's metadata lock up to a day, while the pool opens a new connection in its place.
var dbSessionLimits = map[string]string{
	"innodb_lock_wait_timeout": "10",
	"lock_wait_timeout":        "10",
	"max_statement_time":       "10",
}

// withSessionLimits adds dbSessionLimits to a DSN (one the driver can't read is returned as it is: sql.Open says why)
func withSessionLimits(dsn string) string {
	cfg, err := mysqlDriver.ParseDSN(dsn)
	if err != nil {
		return dsn
	}
	if cfg.Params == nil {
		cfg.Params = map[string]string{}
	}
	for name, value := range dbSessionLimits {
		cfg.Params[name] = value
	}
	return cfg.FormatDSN()
}

func PullConnection(gConfigs configs.GlobalConfigs) *sql.DB {
	DB, err := sql.Open("mysql", withSessionLimits(gConfigs.DBConfigs.GetConnectionString()))
	if err != nil {
		logger.Panic(err)
	}

	DB.SetMaxOpenConns(DefaultMaxDbOpenConns)
	DB.SetMaxIdleConns(DefaultMaxDbIdleConns)
	DB.SetConnMaxIdleTime(dbConnMaxIdleTime)

	return DB
}
