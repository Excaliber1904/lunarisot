package api

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"net"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"time"

	"github.com/gin-gonic/gin"
	_ "github.com/go-sql-driver/mysql"
	"github.com/opentibiabr/login-server/src/api/limiter"
	"github.com/opentibiabr/login-server/src/configs"
	"github.com/opentibiabr/login-server/src/database"
	"github.com/opentibiabr/login-server/src/logger"
	"github.com/opentibiabr/login-server/src/server"
	"github.com/sirupsen/logrus"
	"google.golang.org/grpc"
)

type Api struct {
	Router         *gin.Engine
	DB             *sql.DB
	GrpcConnection *grpc.ClientConn
	server.ServerInterface
	BoostedCreatureID uint32
	BoostedBossID     uint32
	ServerPath        string
	CorePath          string
	LuaConfigManager  *configs.LuaConfigManager
	// LunarisOT (client launch chat, 2026-10-04): failed logins per address and per account (nil: none counted)
	Failures *limiter.FailureLimiter
	// LunarisOT (security review, 2026-10-04): the failed-login lines fail2ban reads (nil: none written)
	FailLog *limiter.FailLog
	// LunarisOT (client launch chat, 2026-10-04): the Lunaris Client's problem reports (client_report.go)
	Reports *ReportDesk
}

func Initialize(gConfigs configs.GlobalConfigs) *Api {
	var _api Api
	var err error

	_api.DB = database.PullConnection(gConfigs)

	ipLimiter := &limiter.IPRateLimiter{
		Visitors: make(map[string]*limiter.Visitor),
		Mu:       &sync.RWMutex{},
	}

	ipLimiter.Init()
	_api.Failures = limiter.NewFailureLimiter()
	go _api.Failures.Run()
	_api.FailLog = &limiter.FailLog{Path: strings.TrimSpace(configs.GetEnvStr("FAILED_LOGINS_LOG", filepath.Join("logs", "failed-logins.log")))}
	_api.Reports = NewReportDesk(reportsDir())
	go func() {
		for {
			_api.Reports.Prune(time.Now())
			time.Sleep(time.Hour)
		}
	}()

	gin.SetMode(gin.ReleaseMode)

	_api.Router = gin.New()
	// LunarisOT (client launch chat, 2026-10-04): no CORS (only the game clients call this, never a web page: upstream
	// let any website's script call it), and the forwarded address is believed only from nginx on this computer (gin
	// believed it from anyone, so the per-address limits could be dodged with a made-up X-Forwarded-For)
	if err := _api.Router.SetTrustedProxies([]string{"127.0.0.1", "::1"}); err != nil {
		logger.Error(fmt.Errorf("trusted proxies: %w", err))
	}
	_api.Router.Use(requestLog())
	_api.Router.Use(gin.Recovery())
	_api.Router.Use(refuseWebPages())
	_api.Router.Use(ipLimiter.Limit())
	_api.ServerPath = strings.TrimSpace(configs.GetEnvStr("SERVER_PATH", ""))
	if _api.ServerPath != "" {
		configPath := filepath.Join(_api.ServerPath, "config.lua")
		if _, statErr := os.Stat(configPath); statErr != nil {
			distPath := filepath.Join(_api.ServerPath, "config.lua.dist")
			if _, distErr := os.Stat(distPath); distErr == nil {
				configPath = distPath
			}
		}

		_api.LuaConfigManager, err = configs.NewLuaConfigManager(configPath)
		if err != nil {
			logger.Error(fmt.Errorf("error to load Lua configurations: %v", err))
		}
	}

	if _api.ServerPath != "" {
		_api.CorePath = filepath.ToSlash(_api.ServerPath)

		coreDirectory := strings.TrimSpace(_api.LuaConfigManager.GetString("coreDirectory"))
		if coreDirectory != "" {
			_api.CorePath = filepath.ToSlash(filepath.Join(_api.ServerPath, coreDirectory))
		}
	}

	// LunarisOT: the game login's mode, and the Lunaris Client's "Remember Me on This Device" tokens
	if authType := _api.LuaConfigManager.GetString("authType"); authType != "session" {
		logger.Warn(fmt.Sprintf("config.lua has authType = %q: game logins carry the password, and Remember Me on This Device is off (LunarisOT runs \"session\")", authType))
	}
	if _api.DB != nil {
		// (Astra 04 B-10) the remember-token table and its newest column before the HTTP side answers a token login, which
		// writes previous_session; the housekeeping tries again while the database is not there yet. Bounded: each of its
		// statements waits at most 2 seconds for the table, the whole step at most 10 (B-10's review: the start never hangs)
		ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		tableReady := database.EnsureRememberTokens(ctx, _api.DB) == nil
		cancel()
		go _api.housekeeping(tableReady)
	}

	_api.initializeRoutes()

	/* Generate HTTP/GRPC reverse proxy */

	_api.GrpcConnection, err = grpc.Dial(gConfigs.LoginServerConfigs.Grpc.Format(), grpc.WithInsecure())
	if err != nil {
		logger.Error(errors.New("couldn't start GRPC reverse proxy server, check if the login server is running and the GRPC port is open"))
	}

	return &_api
}

// housekeeping (LunarisOT): makes the remember-token table and its newest column when the start could not (tableReady
// false: again each round until they exist; the database may start after the login server) and the game sessions' index
// by account (Astra 04 X-03; tried again each round until it exists), and once an hour deletes ended game sessions, and
// ended devices once their 24-hour mark is over (D94; upstream kept every session row for good)
func (_api *Api) housekeeping(tableReady bool) {
	indexReady := false
	for {
		if !tableReady {
			ctx, cancel := context.WithTimeout(context.Background(), time.Minute)
			if err := database.EnsureRememberTokens(ctx, _api.DB); err != nil {
				logger.Error(fmt.Errorf("the lunaris_login_tokens table could not be made yet (Remember Me on This Device refuses until it is): %w", err))
			} else {
				tableReady = true
			}
			cancel()
		}
		if !indexReady {
			ctx, cancel := context.WithTimeout(context.Background(), time.Minute)
			if err := database.EnsureSessionIndex(ctx, _api.DB); err != nil {
				// (a warning: logins work without it, and a busy table is tried again at the next round)
				logger.Warn(fmt.Sprintf("the account_sessions index by account could not be made yet (tried again at the next round): %v", err))
			} else {
				indexReady = true
			}
			cancel()
		}
		ctx, cancel := context.WithTimeout(context.Background(), time.Minute)
		if err := database.PruneLoginRows(ctx, _api.DB, time.Now()); err != nil && tableReady {
			logger.Error(fmt.Errorf("pruning ended sessions and tokens: %w", err))
		}
		cancel()
		if tableReady {
			time.Sleep(time.Hour)
		} else {
			time.Sleep(time.Minute)
		}
	}
}

func (_api *Api) Run(gConfigs configs.GlobalConfigs) error {
	err := http.ListenAndServe(gConfigs.LoginServerConfigs.Http.Format(), _api.Router)

	/* Make sure we free the reverse proxy connection */
	if _api.GrpcConnection != nil {
		closeErr := _api.GrpcConnection.Close()
		if closeErr != nil {
			logger.Error(closeErr)
		}
	}

	return err
}

func (_api *Api) GetName() string {
	return "api"
}

// requestLog: upstream's request line (logger.LogRequest), with two changes (security review, 2026-10-04): a problem
// report's line names no address (no report keeps its sender: PLAYER-REPORTS.md), and the path is written as safe
// letters only (request text)
func requestLog() gin.HandlerFunc {
	return func(c *gin.Context) {
		start := time.Now()
		c.Next()
		path := c.Request.URL.Path
		address := c.ClientIP()
		if path == "/client-report" {
			address = "-"
		}
		logger.WithFields(logrus.Fields{
			"0": c.Writer.Status(),
			"1": "web-server",
			"2": fmt.Sprintf("%dms", time.Since(start).Milliseconds()),
			"3": address,
			"4": c.Request.Method,
		}).Info(safePath(path))
	}
}

// refuseWebPages (Astra review 04, A-07): only the game clients call this server, never a web page. But a browser lets
// any site's script POST here without asking (a "simple" request: text/plain, no preflight), and gin reads the body
// whatever its Content-Type, so a page a player visits could send failed logins through the player's own connection (ten
// block it for 15 minutes) or use up the day's problem reports. Such a request is refused before anything is counted
// (and before it uses the address's request allowance) when:
//   - its Sec-Fetch-Site is not "none": a current browser marks every request a page makes with it (cross-site,
//     same-site or same-origin), to an https or loopback address; neither game client sends it;
//   - or its Origin is another host than the request's own, or "null": what an older browser (or any browser over
//     plain HTTP) sends with a page's POST. Not any Origin: the Lunaris Client's HTTP library, IXWebSocket, adds
//     "Origin: <scheme>://<host>:<port>" of the address it calls to every request (IXHttpClient.cpp:212-216), the
//     same host nginx passes on (Host $host); the first build refused any Origin, and with it every Lunaris Client
//     request (rolled back within 10 minutes, 2026-10-07). The Standard Client (its requests seen live, 2026-10-07:
//     Qt's own headers) and our PHP clients send neither header.
func refuseWebPages() gin.HandlerFunc {
	return func(c *gin.Context) {
		site := strings.ToLower(strings.TrimSpace(c.GetHeader("Sec-Fetch-Site")))
		if (site != "" && site != "none") || !originIsThisHost(c.GetHeader("Origin"), c.Request.Host) {
			// (no address for a problem report, as requestLog: a report never keeps its sender, here a visitor's
			// browser a page misused)
			address := c.ClientIP()
			if c.Request.URL.Path == "/client-report" {
				address = "-"
			}
			logger.Warn(fmt.Sprintf("Refused a request from a web page at [%s]: only the game clients call this server", address))
			c.AbortWithStatusJSON(http.StatusOK, gin.H{"errorCode": CodeBadRequest, "errorMessage": badRequestMessage})
			return
		}
		c.Next()
	}
}

// originIsThisHost: no Origin, or one whose host name is the request's own (ports and case aside); "null" and anything
// that is not scheme://host[:port] are not (LunarisOT, Astra review 04, A-07)
func originIsThisHost(origin, host string) bool {
	origin = strings.TrimSpace(origin)
	if origin == "" {
		return true
	}
	parsed, err := url.Parse(origin)
	if err != nil || parsed.Hostname() == "" {
		return false
	}
	name := host
	if h, _, err := net.SplitHostPort(host); err == nil {
		name = h
	}
	name = strings.Trim(name, "[]")
	return name != "" && strings.EqualFold(parsed.Hostname(), name)
}

// safePath keeps letters, digits and / . - _ of a path, cut at 64
func safePath(path string) string {
	var b strings.Builder
	for i, r := range path {
		if i >= 64 {
			b.WriteString("...")
			break
		}
		if (r >= 'a' && r <= 'z') || (r >= 'A' && r <= 'Z') || (r >= '0' && r <= '9') || strings.ContainsRune("/.-_", r) {
			b.WriteRune(r)
		} else {
			b.WriteByte('?')
		}
	}
	return b.String()
}

func (_api *Api) initializeRoutes() {
	_api.Router.POST("/", _api.login)
	_api.Router.POST("/login", _api.login)
	_api.Router.POST("/login.php", _api.login)
	_api.Router.POST("/crash-report", _api.crashReport)
	// LunarisOT: the Lunaris Client's problem reports (upstream's /crash-report above only discards what it gets)
	_api.Router.POST("/client-report", _api.clientReport)
}
