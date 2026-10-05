package api

// LunarisOT (client launch chat, 2026-10-04): the Lunaris Client's problem reports (client_report.go)

import (
	"bytes"
	"encoding/base64"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/stretchr/testify/assert"
)

func newTestDesk(t *testing.T) (*ReportDesk, *gin.Engine) {
	gin.SetMode(gin.TestMode)
	desk := NewReportDesk(t.TempDir())
	clock := time.Date(2026, 10, 4, 18, 0, 0, 0, time.UTC)
	desk.now = func() time.Time { return clock }
	router := gin.New()
	router.POST("/client-report", desk.Handle)
	return desk, router
}

func postReport(router *gin.Engine, body []byte, address string) map[string]interface{} {
	recorder := httptest.NewRecorder()
	request := httptest.NewRequest(http.MethodPost, "/client-report", bytes.NewReader(body))
	request.RemoteAddr = address + ":5000"
	router.ServeHTTP(recorder, request)
	var answer map[string]interface{}
	_ = json.Unmarshal(recorder.Body.Bytes(), &answer)
	answer["status"] = float64(recorder.Code)
	return answer
}

func reportBody(t *testing.T, fields map[string]interface{}) []byte {
	base := map[string]interface{}{
		"format": 1,
		"kind":   "problem",
		"client": map[string]string{"version": "4.1", "build": "2026-10-04 abcd1234"},
		"system": map[string]string{"os": "Windows 10.0.26200", "gpu": "NVIDIA"},
		"text":   "The backpack window closed by itself.",
	}
	for k, v := range fields {
		if v == nil {
			delete(base, k)
		} else {
			base[k] = v
		}
	}
	data, err := json.Marshal(base)
	assert.NoError(t, err)
	return data
}

const crashText = "LunarisOT crash report 1\nreason: Access violation (0xC0000005)\naddress: lua51.dll+0x1234\n" +
	"exe pdb: 0123456789ABCDEF0123456789ABCDEF1\nframes:\n  0 ntdll.dll+0x10 RtlFoo+0x2\n  1 LunarisClient.exe+0x1a2b3c\n  2 LunarisClient.exe+0x99\n"

func TestClientReportProblemIsKept(t *testing.T) {
	desk, router := newTestDesk(t)
	answer := postReport(router, reportBody(t, nil), "192.0.2.10")
	assert.Equal(t, float64(200), answer["status"])
	assert.Equal(t, true, answer["ok"])
	id, _ := answer["id"].(string)
	assert.Regexp(t, regexp.MustCompile(`^LR-[2-9A-HJKMNP-Z]{6}$`), id)
	data, err := os.ReadFile(filepath.Join(desk.Dir, "2026-10-04", id+".json"))
	assert.NoError(t, err)
	var stored storedReport
	assert.NoError(t, json.Unmarshal(data, &stored))
	assert.Equal(t, "problem", stored.Kind)
	assert.Equal(t, "problem", stored.Signature)
	assert.Equal(t, "The backpack window closed by itself.", stored.Text)
	assert.NotContains(t, string(data), "192.0.2.10") // no address is kept
	index, err := os.ReadFile(filepath.Join(desk.Dir, "index-2026-10.tsv"))
	assert.NoError(t, err)
	assert.Contains(t, string(index), id+"\tproblem\t2026-10-04 abcd1234\tproblem")
}

func TestClientReportCrashWithMinidump(t *testing.T) {
	desk, router := newTestDesk(t)
	dump := append([]byte("MDMP"), bytes.Repeat([]byte{1}, 5000)...)
	answer := postReport(router, reportBody(t, map[string]interface{}{
		"kind": "crash", "text": "", "crash": crashText, "dump": base64.StdEncoding.EncodeToString(dump),
	}), "192.0.2.11")
	assert.Equal(t, true, answer["ok"])
	id := answer["id"].(string)
	saved, err := os.ReadFile(filepath.Join(desk.Dir, "2026-10-04", id+".dmp"))
	assert.NoError(t, err)
	assert.Equal(t, dump, saved)
	var stored storedReport
	data, _ := os.ReadFile(filepath.Join(desk.Dir, "2026-10-04", id+".json"))
	assert.NoError(t, json.Unmarshal(data, &stored))
	assert.Equal(t, "LunarisClient.exe+0x1a2b3c", stored.Where) // the first place in our own exe
	assert.True(t, strings.HasPrefix(stored.Signature, "crash-"))
	// the same cause, another report: the same signature
	again := postReport(router, reportBody(t, map[string]interface{}{"kind": "crash", "text": "", "crash": crashText}), "192.0.2.12")
	var second storedReport
	data, _ = os.ReadFile(filepath.Join(desk.Dir, "2026-10-04", again["id"].(string)+".json"))
	assert.NoError(t, json.Unmarshal(data, &second))
	assert.Equal(t, stored.Signature, second.Signature)
}

func TestClientReportRefusesBadOnes(t *testing.T) {
	_, router := newTestDesk(t)
	cases := map[string][]byte{
		"not json":      []byte("hello"),
		"format":        reportBody(t, map[string]interface{}{"format": 2}),
		"kind":          reportBody(t, map[string]interface{}{"kind": "anything"}),
		"no words":      reportBody(t, map[string]interface{}{"text": " "}),
		"long words":    reportBody(t, map[string]interface{}{"text": strings.Repeat("a", maxReportText+1)}),
		"long log":      reportBody(t, map[string]interface{}{"log": strings.Repeat("a", maxReportLog+1)}),
		"long field":    reportBody(t, map[string]interface{}{"client": map[string]string{"version": strings.Repeat("a", 300)}}),
		"dump not mdmp": reportBody(t, map[string]interface{}{"kind": "crash", "dump": base64.StdEncoding.EncodeToString([]byte("PE\x00\x00 not a dump"))}),
		"dump on a problem": reportBody(t, map[string]interface{}{"dump": base64.StdEncoding.EncodeToString([]byte("MDMP...."))}),
		"dump not base64":   reportBody(t, map[string]interface{}{"kind": "crash", "dump": "@@@"}),
		"dump too big": reportBody(t, map[string]interface{}{"kind": "crash",
			"dump": base64.StdEncoding.EncodeToString(append([]byte("MDMP"), make([]byte, maxReportDump)...))}),
	}
	for name, body := range cases {
		answer := postReport(router, body, "192.0.2.20")
		assert.Equal(t, float64(200), answer["status"], name)
		assert.Nil(t, answer["ok"], name)
		assert.NotEmpty(t, answer["errorMessage"], name)
		assert.Nil(t, answer["retry"], name+": not worth sending again")
	}
	// over the request's size: refused before it is read
	answer := postReport(router, bytes.Repeat([]byte("a"), maxReportBodyBytes+1), "192.0.2.21")
	assert.Nil(t, answer["ok"])
}

func TestClientReportLimitsAnAddress(t *testing.T) {
	desk, router := newTestDesk(t)
	clock := desk.now()
	for i := 0; i < addressBurstLimit; i++ {
		assert.Equal(t, true, postReport(router, reportBody(t, nil), "192.0.2.30")["ok"])
	}
	answer := postReport(router, reportBody(t, nil), "192.0.2.30")
	assert.Equal(t, reportTooManyMessage, answer["errorMessage"])
	// another address is not held back, nor this computer
	assert.Equal(t, true, postReport(router, reportBody(t, nil), "192.0.2.31")["ok"])
	for i := 0; i < addressBurstLimit+2; i++ {
		assert.Equal(t, true, postReport(router, reportBody(t, nil), "127.0.0.1")["ok"])
	}
	// ten minutes later the address may send again, up to its day's limit
	sent := addressBurstLimit
	for hour := 1; sent < addressDayLimit; hour++ {
		desk.now = func() time.Time { return clock.Add(time.Duration(hour) * 15 * time.Minute) }
		for i := 0; i < addressBurstLimit && sent < addressDayLimit; i++ {
			assert.Equal(t, true, postReport(router, reportBody(t, nil), "192.0.2.30")["ok"])
			sent++
		}
	}
	desk.now = func() time.Time { return clock.Add(20 * time.Hour) }
	assert.Equal(t, reportTooManyMessage, postReport(router, reportBody(t, nil), "192.0.2.30")["errorMessage"])
	// a day after the first ones, it may again
	desk.now = func() time.Time { return clock.Add(25 * time.Hour) }
	assert.Equal(t, true, postReport(router, reportBody(t, nil), "192.0.2.30")["ok"])
}

func TestClientReportDailyCap(t *testing.T) {
	desk, router := newTestDesk(t)
	desk.dayStamp = "2026-10-04"
	desk.dayCount = reportsPerDay
	assert.Equal(t, reportBusyMessage, postReport(router, reportBody(t, nil), "192.0.2.40")["errorMessage"])
	desk.now = func() time.Time { return time.Date(2026, 10, 5, 0, 1, 0, 0, time.UTC) }
	assert.Equal(t, true, postReport(router, reportBody(t, nil), "192.0.2.40")["ok"])
}

func TestClientReportPruneKeepsNinetyDays(t *testing.T) {
	desk, _ := newTestDesk(t)
	for _, name := range []string{"2026-06-01", "2026-07-06", "2026-07-07", "2026-10-04"} {
		assert.NoError(t, os.MkdirAll(filepath.Join(desk.Dir, name), 0o750))
	}
	line := func(day, id string) string { return day + "T10:00:00Z\t" + id + "\tproblem\t-\tproblem\t-\tsome words\n" }
	for name, content := range map[string]string{
		"index-2026-05.tsv": line("2026-05-10", "LR-AAAAAA"),
		"index-2026-06.tsv": line("2026-06-30", "LR-BBBBBB"),
		"index-2026-07.tsv": line("2026-07-06", "LR-CCCCCC") + line("2026-07-07", "LR-DDDDDD"),
		"index-2026-10.tsv": line("2026-10-04", "LR-EEEEEE"),
		"notes.txt":         "x",
	} {
		assert.NoError(t, os.WriteFile(filepath.Join(desk.Dir, name), []byte(content), 0o640))
	}
	desk.Prune(time.Date(2026, 10, 5, 12, 0, 0, 0, time.UTC))
	exists := func(name string) bool { _, err := os.Stat(filepath.Join(desk.Dir, name)); return err == nil }
	assert.False(t, exists("2026-06-01"))
	assert.False(t, exists("2026-07-06"))
	assert.True(t, exists("2026-07-07"))
	assert.True(t, exists("2026-10-04"))
	assert.False(t, exists("index-2026-05.tsv"), "every line older than 90 days: the file goes")
	assert.False(t, exists("index-2026-06.tsv"))
	july, err := os.ReadFile(filepath.Join(desk.Dir, "index-2026-07.tsv"))
	assert.NoError(t, err)
	assert.Equal(t, line("2026-07-07", "LR-DDDDDD"), string(july), "the players' words go with their report after 90 days")
	assert.True(t, exists("index-2026-10.tsv"))
	assert.True(t, exists("notes.txt"))
}

// security review 2026-10-04: what reaches the index (and the staff's Discord through the health check) is safe text
func TestClientReportIndexIsSafeText(t *testing.T) {
	desk, router := newTestDesk(t)
	crash := "LunarisOT crash report 1\nreason: x\naddress: \x1b]8;;https://evil.example\x07click\nframes:\n  0 ntdll.dll+0x10\n"
	answer := postReport(router, reportBody(t, map[string]interface{}{
		"kind": "crash", "text": "", "crash": crash,
		"client": map[string]string{"build": "[Download symbols](https://evil.example/x)"},
	}), "192.0.2.50")
	assert.Equal(t, true, answer["ok"])
	index, err := os.ReadFile(filepath.Join(desk.Dir, "index-2026-10.tsv"))
	assert.NoError(t, err)
	fields := strings.Split(strings.TrimRight(string(index), "\n"), "\t")
	assert.Len(t, fields, 7)
	assert.Equal(t, "Download symbolshttpsevil.examplex", fields[3], "the build keeps letters, digits, space and . + - _")
	assert.Equal(t, "unknown", fields[5], "a place that is not module+0x... is 'unknown'")
	assert.Equal(t, "-", fields[6], "an empty column is '-'")
	assert.NotRegexp(t, regexp.MustCompile(`[\x00-\x08\x0b-\x1f\x7f\[\]()]`), string(index))

	assert.Equal(t, "LunarisClient.exe+0x1a2b", safePlace("LunarisClient.exe+0x1a2b"))
	assert.Equal(t, "0x7ff6a1b2", safePlace("0x7ff6a1b2"))
	assert.Equal(t, "unknown", safePlace("[x](https://e)"))
	assert.Equal(t, "a\tb\nc", cleanText("a\tb\nc\u009b\xe2\x80\xae\x1b"), "C1 controls and right-to-left marks go too")
}

func TestClientReportKeepsOnlyTheSessionTimes(t *testing.T) {
	desk, router := newTestDesk(t)
	answer := postReport(router, reportBody(t, map[string]interface{}{
		"kind": "closed", "text": "",
		"session": map[string]int64{"started": 1790000000, "reported": 1790000100, strings.Repeat("<", 5000): 1, "later": 99999999999},
	}), "192.0.2.51")
	id := answer["id"].(string)
	data, err := os.ReadFile(filepath.Join(desk.Dir, "2026-10-04", id+".json"))
	assert.NoError(t, err)
	var stored storedReport
	assert.NoError(t, json.Unmarshal(data, &stored))
	assert.Equal(t, map[string]int64{"started": 1790000000, "reported": 1790000100}, stored.Session)
	assert.Less(t, len(data), 4000, "an unknown key is not stored")
}

func TestClientReportStoresTextWithoutEscapingMarks(t *testing.T) {
	desk, router := newTestDesk(t)
	answer := postReport(router, reportBody(t, map[string]interface{}{"text": "the <Depot> & the <Inbox> windows"}), "192.0.2.52")
	data, err := os.ReadFile(filepath.Join(desk.Dir, "2026-10-04", answer["id"].(string)+".json"))
	assert.NoError(t, err)
	assert.Contains(t, string(data), "the <Depot> & the <Inbox> windows", "< > & take one letter each, not six")
}

func TestClientReportDiskLimits(t *testing.T) {
	desk, router := newTestDesk(t)
	desk.freeShare = func(string) (float64, bool) { return 0.10, true }
	busy := postReport(router, reportBody(t, nil), "192.0.2.60")
	assert.Equal(t, reportBusyMessage, busy["errorMessage"], "under 15% free: none")
	assert.Equal(t, true, busy["retry"], "the client keeps it and sends it at its next start")
	desk.freeShare = func(string) (float64, bool) { return 0.5, true }
	assert.Equal(t, true, postReport(router, reportBody(t, nil), "192.0.2.60")["ok"])

	desk.dayBytes = reportsBytesPerDay - 1000
	assert.Equal(t, reportBusyMessage, postReport(router, reportBody(t, nil), "192.0.2.61")["errorMessage"], "the day's bytes")
	desk.dayBytes = 0
	desk.totalBytes = reportsMaxTotalBytes - 1000
	assert.Equal(t, reportBusyMessage, postReport(router, reportBody(t, nil), "192.0.2.62")["errorMessage"], "the folder's bytes")
	desk.Prune(desk.now())
	assert.Equal(t, true, postReport(router, reportBody(t, nil), "192.0.2.62")["ok"], "measured again every hour")
}

func TestClientReportCountsAnIPv6Slash64AsOneAddress(t *testing.T) {
	_, router := newTestDesk(t)
	for i := 1; i <= addressBurstLimit; i++ {
		assert.Equal(t, true, postReport(router, reportBody(t, nil), "["+"2001:db8:5:6::"+string(rune('0'+i))+"]")["ok"])
	}
	answer := postReport(router, reportBody(t, nil), "[2001:db8:5:6:ffff::1]")
	assert.Equal(t, reportTooManyMessage, answer["errorMessage"])
	assert.Equal(t, true, postReport(router, reportBody(t, nil), "[2001:db8:5:7::1]")["ok"], "the next /64 is another address")
}

func TestClientReportSignatureWithoutOurFrame(t *testing.T) {
	signature, where := reportSignature("crash", "reason: Stack overflow (0xC00000FD)\naddress: ntdll.dll+0x50\nframes:\n  0 ntdll.dll+0x50\n")
	assert.Equal(t, "ntdll.dll+0x50", where)
	assert.True(t, strings.HasPrefix(signature, "crash-"))
	closed, _ := reportSignature("closed", "")
	assert.Equal(t, "closed", closed)
}
