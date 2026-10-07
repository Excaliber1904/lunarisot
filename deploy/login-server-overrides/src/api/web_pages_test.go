package api

// LunarisOT (Astra review 04, A-07): a web page's requests (a browser marks them with Sec-Fetch-Site) are refused before
// anything counts; the game clients never send it. Origin decides nothing: the Lunaris Client's HTTP library adds its
// own (the first build refused it, and with it every Lunaris Client request).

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

func postWithHeaders(router *gin.Engine, body, remote string, headers map[string]string) map[string]interface{} {
	request := httptest.NewRequest(http.MethodPost, "/login", strings.NewReader(body))
	request.RemoteAddr = remote
	for name, value := range headers {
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

	// what a hostile page's fetch(..., {method: "POST", mode: "no-cors", body: "..."}) sends: text/plain, no preflight
	for i, headers := range []map[string]string{
		{"Origin": "https://evil.example", "Sec-Fetch-Site": "cross-site", "Sec-Fetch-Mode": "no-cors", "Content-Type": "text/plain;charset=UTF-8"},
		{"Origin": "null", "Sec-Fetch-Site": "cross-site", "Content-Type": "text/plain"},
		{"Sec-Fetch-Site": "same-site", "Content-Type": "application/x-www-form-urlencoded"},
		{"Origin": "https://lunarisot.com", "Sec-Fetch-Site": "same-origin", "Content-Type": "text/plain"},
	} {
		for n := 0; n < 3; n++ {
			out := postWithHeaders(router, loginBody("hero@example.com", "guess"), "203.0.113.7:5000", headers)
			assert.Equal(t, float64(http.StatusOK), out["_status"], "case %d", i)
			assert.Equal(t, float64(CodeBadRequest), out["errorCode"], "case %d: a web page's request is refused", i)
		}
	}
	assert.Equal(t, 0, svc.count(), "none reached the account check")
	wait, _ := api.Failures.Blocked("203.0.113.7", "hero@example.com")
	assert.Zero(t, wait, "and none counted as a failed login: 12 would have blocked the address")

	// the game clients: no Sec-Fetch-Site. The Standard Client's own headers (seen live), and the Lunaris Client's as its
	// HTTP library writes them (IXHttpClient.cpp: Accept, User-Agent and an Origin of the request's own address added to
	// whatever the client sets), here and on the VPS
	standard := map[string]string{"Content-Type": "application/json", "Content-Disposition": `form-data; name="metadata"`,
		"Accept-Language": "en-US,*", "User-Agent": "Mozilla/5.0"}
	out := postWithHeaders(router, loginBody("hero@example.com", "right-password"), "203.0.113.7:5000", standard)
	assert.Nil(t, out["errorCode"], "the Standard Client logs in")
	for _, origin := range []string{"http://127.0.0.1:8088", "https://lunarisot.com:443"} {
		lunaris := map[string]string{"Content-Type": "application/json", "Accept": "*/*", "Connection": "close",
			"User-Agent": "Mozilla/5.0", "Origin": origin}
		out = postWithHeaders(router, loginBody("hero@example.com", "wrong"), "203.0.113.7:5000", lunaris)
		assert.Equal(t, float64(serviceerrors.CodeInvalidCredentials), out["errorCode"], "the Lunaris Client's request (Origin %s) reaches the check", origin)
	}
	out = postWithHeaders(router, loginBody("hero@example.com", "wrong"), "203.0.113.7:5000", map[string]string{"Sec-Fetch-Site": "none"})
	assert.Equal(t, float64(serviceerrors.CodeInvalidCredentials), out["errorCode"], "Sec-Fetch-Site: none is a person's own action, not a page")
	assert.Equal(t, 4, svc.count())
}
