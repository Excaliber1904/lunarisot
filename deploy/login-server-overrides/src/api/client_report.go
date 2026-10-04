package api

// LunarisOT (client launch chat, 2026-10-04; owner: crashes and errors players can report, recorded so they can be
// analysed and fixed fast): the Lunaris Client's problem reports (modules/client_reports). A player sends one only by
// choice: after a crash or a close that was not normal (the client asks at its next start), or with Options > Help >
// Report a Problem. Each report is kept as files in REPORTS_DIR (default "reports" beside the server):
//   <yyyy-mm-dd>/<id>.json  the report: kind, client and system, the player's words, the crash text, the log's end
//   <yyyy-mm-dd>/<id>.dmp   the crash's minidump, when there is one
//   index-<yyyy-mm>.tsv     one line per report: time, id, kind, client build, signature, a few words
// (deploy/ltc/reports.ps1 reads them). The answer carries the report's number (LR-XXXXXX), which the client shows the
// player for support. Refusals are HTTP 200 {"errorMessage"} like the login's. Limits: 2 MiB a request, its parts each
// capped; per address 5 reports in 10 minutes and 20 a day (this computer exempt); 3000 a day in all; reports older
// than 90 days are deleted. No address is stored: only a hash that changes every day, to see one source's flood.

import (
	"bytes"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"math/big"
	"net"
	"net/http"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
	"sync"
	"time"
	"unicode/utf8"

	"github.com/gin-gonic/gin"
	"github.com/opentibiabr/login-server/src/configs"
	"github.com/opentibiabr/login-server/src/logger"
)

const (
	maxReportBodyBytes = 2 << 20
	maxReportText      = 2000
	maxReportCrash     = 64 << 10
	maxReportLog       = 256 << 10
	maxReportDump      = 1536 << 10 // decoded
	maxReportFields    = 24
	maxReportFieldLen  = 256
	reportsKeepDays    = 90
	reportsPerDay      = 3000
	addressBurstLimit  = 5
	addressBurstWindow = 10 * time.Minute
	addressDayLimit    = 20
	maxTrackedSenders  = 100000
	reportIDLetters    = "23456789ABCDEFGHJKMNPQRSTUVWXYZ"
)

const (
	reportRefusedMessage  = "The report could not be read. Please try again later."
	reportTooManyMessage  = "Too many reports from your connection today. Please try again tomorrow, or tell us on Discord."
	reportBusyMessage     = "We are receiving too many reports right now. Please try again later."
	reportNotSavedMessage = "The report could not be saved. Please try again later."
)

type clientReport struct {
	Format  int               `json:"format"`
	Kind    string            `json:"kind"`
	Client  map[string]string `json:"client"`
	System  map[string]string `json:"system"`
	Session map[string]int64  `json:"session"`
	Text    string            `json:"text"`
	Crash   string            `json:"crash"`
	Log     string            `json:"log"`
	Dump    string            `json:"dump"`
}

type storedReport struct {
	ID        string            `json:"id"`
	Received  string            `json:"received"`
	Kind      string            `json:"kind"`
	Signature string            `json:"signature"`
	Where     string            `json:"where,omitempty"`
	Sender    string            `json:"sender"`
	Client    map[string]string `json:"client"`
	System    map[string]string `json:"system"`
	Session   map[string]int64  `json:"session,omitempty"`
	Text      string            `json:"text,omitempty"`
	Crash     string            `json:"crash,omitempty"`
	Log       string            `json:"log,omitempty"`
	Dump      string            `json:"dump,omitempty"` // the minidump's file name
}

// ReportDesk receives and keeps the reports (one per login server)
type ReportDesk struct {
	Dir string
	mu  sync.Mutex
	// per address (as given by ClientIP): the times of its reports in the last day
	senders  map[string][]time.Time
	dayStamp string
	dayCount int
	salt     []byte
	now      func() time.Time
}

func NewReportDesk(dir string) *ReportDesk {
	salt := make([]byte, 16)
	_, _ = rand.Read(salt)
	return &ReportDesk{Dir: dir, senders: map[string][]time.Time{}, salt: salt, now: time.Now}
}

func reportsDir() string {
	dir := strings.TrimSpace(configs.GetEnvStr("REPORTS_DIR", ""))
	if dir == "" {
		dir = "reports"
	}
	return dir
}

func (_api *Api) clientReport(c *gin.Context) {
	if _api.Reports == nil {
		c.JSON(http.StatusOK, gin.H{"errorMessage": reportNotSavedMessage})
		return
	}
	_api.Reports.Handle(c)
}

func isLocalAddress(address string) bool {
	ip := net.ParseIP(address)
	return ip != nil && ip.IsLoopback()
}

// allow counts one report for an address; false (and a message) when a limit is reached
func (d *ReportDesk) allow(address string, now time.Time) (bool, string) {
	d.mu.Lock()
	defer d.mu.Unlock()
	day := now.UTC().Format("2006-01-02")
	if day != d.dayStamp {
		d.dayStamp, d.dayCount = day, 0
	}
	if d.dayCount >= reportsPerDay {
		return false, reportBusyMessage
	}
	if !isLocalAddress(address) {
		times := d.senders[address]
		kept := times[:0]
		burst := 0
		for _, t := range times {
			if now.Sub(t) < 24*time.Hour {
				kept = append(kept, t)
				if now.Sub(t) < addressBurstWindow {
					burst++
				}
			}
		}
		if len(kept) >= addressDayLimit || burst >= addressBurstLimit {
			d.senders[address] = kept
			return false, reportTooManyMessage
		}
		if _, known := d.senders[address]; !known && len(d.senders) >= maxTrackedSenders {
			d.pruneSenders(now)
			if len(d.senders) >= maxTrackedSenders {
				return false, reportBusyMessage
			}
		}
		d.senders[address] = append(kept, now)
	}
	d.dayCount++
	return true, ""
}

func (d *ReportDesk) pruneSenders(now time.Time) {
	for address, times := range d.senders {
		if len(times) == 0 || now.Sub(times[len(times)-1]) >= 24*time.Hour {
			delete(d.senders, address)
		}
	}
}

// cleanMap keeps at most maxReportFields short keys and values (valid UTF-8, no control letters)
func cleanMap(in map[string]string) (map[string]string, bool) {
	if len(in) > maxReportFields {
		return nil, false
	}
	out := make(map[string]string, len(in))
	for k, v := range in {
		if len(k) == 0 || len(k) > 32 || len(v) > maxReportFieldLen {
			return nil, false
		}
		out[cleanText(k)] = cleanText(v)
	}
	return out, true
}

// cleanText keeps valid UTF-8 without control letters other than newlines and tabs
func cleanText(s string) string {
	s = strings.ToValidUTF8(s, "?")
	return strings.Map(func(r rune) rune {
		if r == '\n' || r == '\t' {
			return r
		}
		if r < 0x20 || r == 0x7f {
			return -1
		}
		return r
	}, s)
}

var frameLine = regexp.MustCompile(`(?m)^\s+\d+ (\S+\+0x[0-9a-fA-F]+)`)
var reasonLine = regexp.MustCompile(`(?m)^reason: (.*)$`)
var addressLine = regexp.MustCompile(`(?m)^address: (\S+)`)

// signature: what groups reports of the same cause. A crash: its exception and the first place in our own exe (or the
// address when no frame is in it); otherwise the kind.
func reportSignature(kind, crash string) (string, string) {
	if kind != "crash" || crash == "" {
		return kind, ""
	}
	reason := "unknown"
	if m := reasonLine.FindStringSubmatch(crash); m != nil {
		reason = strings.TrimSpace(m[1])
	}
	where := ""
	for _, m := range frameLine.FindAllStringSubmatch(crash, -1) {
		if strings.HasPrefix(strings.ToLower(m[1]), "lunarisclient") || strings.HasPrefix(strings.ToLower(m[1]), "otclient") {
			where = m[1]
			break
		}
	}
	if where == "" {
		if m := addressLine.FindStringSubmatch(crash); m != nil {
			where = m[1]
		}
	}
	sum := sha256.Sum256([]byte(reason + "|" + where))
	return "crash-" + hex.EncodeToString(sum[:5]), where
}

func newReportID() (string, error) {
	out := make([]byte, 6)
	for i := range out {
		n, err := rand.Int(rand.Reader, big.NewInt(int64(len(reportIDLetters))))
		if err != nil {
			return "", err
		}
		out[i] = reportIDLetters[n.Int64()]
	}
	return "LR-" + string(out), nil
}

// writeFile writes a whole file under a temporary name first, then moves it into place
func writeFile(path string, data []byte) error {
	tmp := path + ".tmp"
	if err := os.WriteFile(tmp, data, 0o640); err != nil {
		return err
	}
	return os.Rename(tmp, path)
}

func oneLine(s string, max int) string {
	s = strings.Join(strings.Fields(s), " ")
	if utf8.RuneCountInString(s) > max {
		s = string([]rune(s)[:max]) + "..."
	}
	return s
}

func (d *ReportDesk) Handle(c *gin.Context) {
	if c.Request.Body != nil {
		c.Request.Body = http.MaxBytesReader(c.Writer, c.Request.Body, maxReportBodyBytes)
	}
	var report clientReport
	decoder := json.NewDecoder(c.Request.Body)
	if err := decoder.Decode(&report); err != nil {
		c.JSON(http.StatusOK, gin.H{"errorMessage": reportRefusedMessage})
		return
	}
	kind := report.Kind
	if report.Format != 1 || (kind != "crash" && kind != "closed" && kind != "problem") {
		c.JSON(http.StatusOK, gin.H{"errorMessage": reportRefusedMessage})
		return
	}
	report.Text = strings.TrimSpace(cleanText(report.Text))
	if kind == "problem" && utf8.RuneCountInString(report.Text) < 3 {
		c.JSON(http.StatusOK, gin.H{"errorMessage": "Please tell us what went wrong."})
		return
	}
	clientInfo, okClient := cleanMap(report.Client)
	systemInfo, okSystem := cleanMap(report.System)
	if !okClient || !okSystem || len(report.Session) > maxReportFields || len(report.Text) > maxReportText*4 ||
		utf8.RuneCountInString(report.Text) > maxReportText || len(report.Crash) > maxReportCrash || len(report.Log) > maxReportLog {
		c.JSON(http.StatusOK, gin.H{"errorMessage": reportRefusedMessage})
		return
	}
	var dump []byte
	if report.Dump != "" {
		if base64.StdEncoding.DecodedLen(len(report.Dump)) > maxReportDump+3 {
			c.JSON(http.StatusOK, gin.H{"errorMessage": reportRefusedMessage})
			return
		}
		decoded, err := base64.StdEncoding.DecodeString(report.Dump)
		if err != nil || len(decoded) > maxReportDump || !bytes.HasPrefix(decoded, []byte("MDMP")) || kind != "crash" {
			c.JSON(http.StatusOK, gin.H{"errorMessage": reportRefusedMessage})
			return
		}
		dump = decoded
	}

	now := d.now()
	address := c.ClientIP()
	if ok, message := d.allow(address, now); !ok {
		c.JSON(http.StatusOK, gin.H{"errorMessage": message})
		return
	}

	day := now.UTC().Format("2006-01-02")
	folder := filepath.Join(d.Dir, day)
	if err := os.MkdirAll(folder, 0o750); err != nil {
		logger.Error(fmt.Errorf("client report: the folder %s could not be made: %w", folder, err))
		c.JSON(http.StatusOK, gin.H{"errorMessage": reportNotSavedMessage})
		return
	}
	var id string
	for tries := 0; tries < 5; tries++ {
		candidate, err := newReportID()
		if err != nil {
			break
		}
		if _, err := os.Stat(filepath.Join(folder, candidate+".json")); os.IsNotExist(err) {
			id = candidate
			break
		}
	}
	if id == "" {
		c.JSON(http.StatusOK, gin.H{"errorMessage": reportNotSavedMessage})
		return
	}

	signature, where := reportSignature(kind, report.Crash)
	senderSum := sha256.Sum256(append(append([]byte{}, d.salt...), []byte(day+"|"+address)...))
	stored := storedReport{
		ID: id, Received: now.UTC().Format(time.RFC3339), Kind: kind, Signature: signature, Where: where,
		Sender: hex.EncodeToString(senderSum[:4]), Client: clientInfo, System: systemInfo, Session: report.Session,
		Text: report.Text, Crash: cleanText(report.Crash), Log: cleanText(report.Log),
	}
	if dump != nil {
		stored.Dump = id + ".dmp"
		if err := writeFile(filepath.Join(folder, stored.Dump), dump); err != nil {
			logger.Error(fmt.Errorf("client report %s: the minidump could not be saved: %w", id, err))
			stored.Dump = ""
		}
	}
	data, err := json.MarshalIndent(stored, "", "\t")
	if err == nil {
		err = writeFile(filepath.Join(folder, id+".json"), data)
	}
	if err != nil {
		logger.Error(fmt.Errorf("client report %s could not be saved: %w", id, err))
		c.JSON(http.StatusOK, gin.H{"errorMessage": reportNotSavedMessage})
		return
	}
	build := oneLine(clientInfo["build"], 40)
	line := strings.Join([]string{stored.Received, id, kind, build, signature, oneLine(where, 60), oneLine(report.Text, 80)}, "\t") + "\n"
	d.mu.Lock()
	index, err := os.OpenFile(filepath.Join(d.Dir, "index-"+now.UTC().Format("2006-01")+".tsv"), os.O_CREATE|os.O_APPEND|os.O_WRONLY, 0o640)
	if err == nil {
		_, err = index.WriteString(line)
		index.Close()
	}
	d.mu.Unlock()
	if err != nil {
		logger.Error(fmt.Errorf("client report %s: the index could not be written: %w", id, err))
	}
	logger.Info(fmt.Sprintf("client report %s: %s, client %s, %s", id, kind, build, signature))
	c.JSON(http.StatusOK, gin.H{"ok": true, "id": id})
}

// Prune deletes the day folders and monthly indexes older than the keeping time (the hourly housekeeping)
func (d *ReportDesk) Prune(now time.Time) {
	entries, err := os.ReadDir(d.Dir)
	if err != nil {
		return
	}
	oldestDay := now.UTC().AddDate(0, 0, -reportsKeepDays).Format("2006-01-02")
	oldestMonth := now.UTC().AddDate(0, 0, -reportsKeepDays-31).Format("2006-01")
	names := make([]string, 0, len(entries))
	for _, e := range entries {
		names = append(names, e.Name())
	}
	sort.Strings(names)
	for _, name := range names {
		path := filepath.Join(d.Dir, name)
		if len(name) == 10 && name[4] == '-' && name[7] == '-' && name < oldestDay {
			if err := os.RemoveAll(path); err != nil {
				logger.Error(fmt.Errorf("client reports: %s could not be deleted: %w", path, err))
			}
		} else if strings.HasPrefix(name, "index-") && strings.HasSuffix(name, ".tsv") && len(name) == 17 && name[6:13] < oldestMonth {
			_ = os.Remove(path)
		}
	}
	d.mu.Lock()
	d.pruneSenders(now)
	d.mu.Unlock()
}
