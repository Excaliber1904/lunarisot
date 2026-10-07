package api

// LunarisOT (Astra review 04, A-07): a web page's requests are refused before anything counts: a current browser marks
// them with Sec-Fetch-Site, an older one (or any over plain HTTP) with an Origin of another host or "null". The game
// clients send neither: the Lunaris Client's HTTP library adds an Origin, but of the very address it calls (the first
// build refused any Origin, and with it every Lunaris Client request).

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"
	"github.com/opentibiabr/login-server/src/api/limiter"
	"github.com/opentibiabr/login-server/src/grpc/login_proto_messages"
	"github.com/opentibiabr/login-server/src/serviceerrors"
	"github.com/stretchr/testify/assert"
)

// postWithHeaders sends a login POST; a "Host" entry sets the request's host (what nginx passes on as Host $host)
func postWithHeaders(router *gin.Engine, body, remote string, headers map[string]string) map[string]interface{} {
	request := httptest.NewRequest(http.MethodPost, "/login", strings.NewReader(body))
	request.RemoteAddr = remote
	for name, value := range headers {
		if name == "Host" {
			request.Host = value
			continue
		}
		request.Header.Set(name, value)
	}
	recorder := httptest.NewRecorder()
	router.ServeHTTP(recorder, request)
	var out map[string]interface{}
	_ = json.Unmarshal(recorder.Body.Bytes(), &out)
	out["_status"] = float64(recorder.Code)
	return out
}

func TestWebPagesAreRefusedBeforeAnythingCounts(t *testing.T) {
	svc := &countingLoginService{byEmail: map[string]*login_proto_messages.LoginResponse{"hero@example.com": okResponse("s1")}}
	api := &Api{GrpcConnection: newCountingClient(t, svc), Failures: limiter.NewFailureLimiter()}
	gin.SetMode(gin.TestMode)
	router := gin.New()
	router.Use(refuseWebPages())
	router.POST("/login", api.login)

	// what a hostile page's fetch(..., {method: "POST", mode: "no-cors", body: "..."}) or form sends: text/plain, no
	// preflight; a current browser with Sec-Fetch-Site, an older one with only its Origin
	for i, headers := range []map[string]string{
		{"Host": "lunarisot.com", "Origin": "https://evil.example", "Sec-Fetch-Site": "cross-site", "Sec-Fetch-Mode": "no-cors", "Content-Type": "text/plain;charset=UTF-8"},
		{"Host": "lunarisot.com", "Origin": "null", "Sec-Fetch-Site": "cross-site", "Content-Type": "text/plain"},
		{"Host": "lunarisot.com", "Sec-Fetch-Site": "same-site", "Content-Type": "application/x-www-form-urlencoded"},
		{"Host": "lunarisot.com", "Origin": "https://lunarisot.com", "Sec-Fetch-Site": "same-origin", "Content-Type": "text/plain"},
		{"Host": "lunarisot.com", "Origin": "https://evil.example", "Content-Type": "text/plain"},
		{"Host": "lunarisot.com", "Origin": "null", "Content-Type": "text/plain"},
		{"Host": "127.0.0.1:8088", "Origin": "http://evil.example:8088", "Content-Type": "text/plain"},
	} {
		for n := 0; n < 2; n++ {
			out := postWithHeaders(router, loginBody("hero@example.com", "guess"), "203.0.113.7:5000", headers)
			assert.Equal(t, float64(http.StatusOK), out["_status"], "case %d", i)
			assert.Equal(t, float64(CodeBadRequest), out["errorCode"], "case %d: a web page's request is refused", i)
		}
	}
	assert.Equal(t, 0, svc.count(), "none reached the account check")
	wait, _ := api.Failures.Blocked("203.0.113.7", "hero@example.com")
	assert.Zero(t, wait, "and none counted as a failed login: 14 would have blocked the address")

	// the game clients: no Sec-Fetch-Site. The Standard Client's own headers (seen live, no Origin), and the Lunaris
	// Client's: it sets Accept, Connection, Content-Type and User-Agent, and its HTTP library adds an Origin of the
	// address it calls (IXHttpClient.cpp:212-216), which nginx passes on as the Host; here, on the VPS, any case
	standard := map[string]string{"Content-Type": "application/json", "Content-Disposition": `form-data; name="metadata"`,
		"Accept-Language": "en-US,*", "User-Agent": "Mozilla/5.0"}
	out := postWithHeaders(router, loginBody("hero@example.com", "right-password"), "203.0.113.7:5000", standard)
	assert.Nil(t, out["errorCode"], "the Standard Client logs in")
	for host, origin := range map[string]string{"127.0.0.1:8088": "http://127.0.0.1:8088", "lunarisot.com": "https://lunarisot.com:443",
		"LunarisOT.com": "https://lunarisot.com:443"} {
		lunaris := map[string]string{"Host": host, "Content-Type": "application/json", "Accept": "*/*", "Connection": "close",
			"User-Agent": "Mozilla/5.0", "Origin": origin}
		out = postWithHeaders(router, loginBody("hero@example.com", "wrong"), "203.0.113.7:5000", lunaris)
		assert.Equal(t, float64(serviceerrors.CodeInvalidCredentials), out["errorCode"], "the Lunaris Client's request (Origin %s, Host %s) reaches the check", origin, host)
	}
	out = postWithHeaders(router, loginBody("hero@example.com", "wrong"), "203.0.113.7:5000", map[string]string{"Sec-Fetch-Site": "none"})
	assert.Equal(t, float64(serviceerrors.CodeInvalidCredentials), out["errorCode"], "Sec-Fetch-Site: none is a person's own action, not a page")
	assert.Equal(t, 5, svc.count())
}

func TestOriginIsThisHost(t *testing.T) {
	for _, tc := range []struct {
		origin, host string
		same         bool
	}{
		{"", "anything", true},
		{"http://127.0.0.1:8088", "127.0.0.1:8088", true},
		{"https://lunarisot.com:443", "lunarisot.com", true},
		{"https://lunarisot.com", "LunarisOT.com:443", true},
		{"http://[::1]:8088", "[::1]:8088", true},
		{"null", "lunarisot.com", false},
		{"https://evil.example", "lunarisot.com", false},
		{"https://lunarisot.com.evil.example", "lunarisot.com", false},
		{"lunarisot.com", "lunarisot.com", false},
		{"https://lunarisot.com", "", false},
		{"%zz", "lunarisot.com", false},
	} {
		assert.Equal(t, tc.same, originIsThisHost(tc.origin, tc.host), "Origin %q, Host %q", tc.origin, tc.host)
	}
}
