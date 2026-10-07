package main

import (
	"fmt"
	"os"
	"time"

	"github.com/opentibiabr/login-server/src/api"
	"github.com/opentibiabr/login-server/src/configs"
	grpc_login_server "github.com/opentibiabr/login-server/src/grpc"
	"github.com/opentibiabr/login-server/src/logger"
	"github.com/opentibiabr/login-server/src/server"
)

var numberOfServers = 2
var initDelay = 200

func main() {
	// LunarisOT (Astra review 04, A-06): the login needs both servers (the clients call the HTTP one, and password
	// logins go on to the gRPC one). Upstream waited for both to end, so when one stopped (its port taken at start, a
	// listener error) the other kept the process alive and systemd's Restart=always never acted. Now the first one to
	// stop ends the process with exit code 1, and systemd starts both again.
	stopped := make(chan string, numberOfServers)

	err := configs.Init()
	logger.Init(configs.GetLogLevel(), configs.GetLogFile())
	logger.Info("Welcome to OTBR Login Server")
	logger.Info("Configurations loaded")
	if err != nil {
		logger.Debug("Failed to load '.env' in dev environment, going with default.")
	}

	gConfigs := configs.GetGlobalConfigs()

	go startServer(stopped, gConfigs, grpc_login_server.Initialize(gConfigs))
	go startServer(stopped, gConfigs, api.Initialize(gConfigs))

	time.Sleep(time.Duration(initDelay) * time.Millisecond)
	gConfigs.Display()

	name := <-stopped
	logger.Error(fmt.Errorf("the %s server stopped: the login server ends so that it is started again (both servers)", name))
	os.Exit(1)
}

func startServer(
	stopped chan<- string,
	gConfigs configs.GlobalConfigs,
	server server.ServerInterface,
) {
	logger.Info(fmt.Sprintf("Starting %s server...", server.GetName()))
	logger.Error(server.Run(gConfigs))
	logger.Warn(fmt.Sprintf("Server %s is gone...", server.GetName()))
	stopped <- server.GetName()
}
