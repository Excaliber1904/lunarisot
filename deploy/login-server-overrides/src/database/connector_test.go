package database

import (
	"testing"

	mysqlDriver "github.com/go-sql-driver/mysql"
	"github.com/opentibiabr/login-server/src/configs"
	"github.com/stretchr/testify/assert"
)

// LunarisOT (Astra review 04, B-03): the login server's pools stay well under MariaDB's default of 151 connections
// (sql.Open connects to nothing, so no database is needed)
func TestPullConnectionCapsItsPool(t *testing.T) {
	db := PullConnection(configs.GlobalConfigs{DBConfigs: configs.DBConfigs{Host: "127.0.0.1", Port: 9, Name: "none", User: "none"}})
	defer db.Close()
	assert.Equal(t, 30, db.Stats().MaxOpenConnections, "two pools of 30: 60 of MariaDB's 151 (120 on this PC with server 2's)")
}

// ... and each connection limits its own waits in MariaDB, so a login that gave up leaves no thread waiting behind it
func TestEveryConnectionLimitsItsWaits(t *testing.T) {
	dsn := (&configs.DBConfigs{Host: "127.0.0.1", Port: 3306, Name: "canary", User: "canary", Pass: "p@ss:w/rd"}).GetConnectionString()
	cfg, err := mysqlDriver.ParseDSN(withSessionLimits(dsn))
	assert.NoError(t, err)
	assert.Equal(t, "10", cfg.Params["innodb_lock_wait_timeout"])
	assert.Equal(t, "10", cfg.Params["lock_wait_timeout"])
	assert.Equal(t, "10", cfg.Params["max_statement_time"])
	assert.True(t, cfg.ParseTime, "the DSN's own settings stay")
	assert.Equal(t, "p@ss:w/rd", cfg.Passwd)
	assert.Equal(t, "canary", cfg.DBName)
	assert.Equal(t, "not a dsn", withSessionLimits("not a dsn"), "one the driver can't read is left to sql.Open")
}
