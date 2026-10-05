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
// capped; per address 5 reports in 10 minutes and 20 a day (this computer exempt; an IPv6 address counts by its /64);
// 3000 a day in all; 1 GiB stored a day, 10 GiB in all, and none while the disk has less than 15% free (the database
// shares it); reports and their index lines older than 90 days are deleted. No address is stored: only a hash that
// changes every day, to see one source's flood. Text that reaches the index (which the health check posts to the staff
// Discord) is cut to safe letters: the place a crash happened must look like "LunarisClient.exe+0x1a2b" or "0x1a2b"
// (security review, 2026-10-04).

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
	"github.com/opentibiabr/login-server/src/api/limiter"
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

// LunarisOT (security review, 2026-10-04): what reports may take of the disk
const (
	reportsBytesPerDay   = 1 << 30
	reportsMaxTotalBytes = 10 << 30
	reportsMinFreeDisk   = 0.15
	maxSessionTime       = 4102444800 // 2100-01-01: a session's times are below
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
	// per address (limiter.AddressKey of ClientIP: an IPv6 /64 is one address): the times of its reports in the last day
	senders  map[string][]time.Time
	dayStamp string
	dayCount int
	dayBytes int64
	// what the folder holds (measured at the start and every hour, added to as reports come)
	totalBytes int64
	salt       []byte
	now        func() time.Time
	// the disk's free share (diskFreeShare; tests replace it)
	freeShare func(dir string) (float64, bool)
}

func NewReportDesk(dir string) *ReportDesk {
	salt := make([]byte, 16)
	_, _ = rand.Read(salt)
	d := &ReportDesk{Dir: dir, senders: map[string][]time.Time{}, salt: salt, now: time.Now, freeShare: diskFreeShare}
	d.totalBytes = folderBytes(dir)
	return d
}

// existingParent: dir, or its nearest parent that exists (the reports folder is made with the first report)
func existingParent(dir string) string {
	path, err := filepath.Abs(dir)
	if err != nil {
		path = dir
	}
	for {
		if _, err := os.Stat(path); err == nil {
			return path
		}
		parent := filepath.Dir(path)
		if parent == path {
			return path
		}
		path = parent
	}
}

// folderBytes: the size of every file under dir (0 when it does not exist yet)
func folderBytes(dir string) int64 {
	var total int64
	_ = filepath.Walk(dir, func(_ string, info os.FileInfo, err error) error {
		if err == nil && !info.IsDir() {
			total += info.Size()
		}
		return nil
	})
	return total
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
		c.JSON(http.StatusOK, gin.H{"errorMessage": reportNotSavedMessage, "retry": true})
		return
	}
	_api.Reports.Handle(c)
}

func isLocalAddress(address string) bool {
	ip := net.ParseIP(address)
	return ip != nil && ip.IsLoopback()
}

// allow counts one report of about size bytes for an address; false (and a message) when a limit is reached
func (d *ReportDesk) allow(address string, size int64, now time.Time) (bool, string) {
	d.mu.Lock()
	defer d.mu.Unlock()
	day := now.UTC().Format("2006-01-02")
	if day != d.dayStamp {
		d.dayStamp, d.dayCount, d.dayBytes = day, 0, 0
	}
	if d.dayCount >= reportsPerDay || d.dayBytes+size > reportsBytesPerDay || d.totalBytes+size > reportsMaxTotalBytes {
		return false, reportBusyMessage
	}
	if d.freeShare != nil {
		if share, known := d.freeShare(d.Dir); known && share < reportsMinFreeDisk {
			logger.Warn(fmt.Sprintf("client reports refused: the disk has %.0f%% free (reports stop below %.0f%%)", share*100, reportsMinFreeDisk*100))
			return false, reportBusyMessage
		}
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
	d.dayBytes += size
	d.totalBytes += size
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

// cleanText keeps valid UTF-8 without control letters other than newlines and tabs (none of the C1 set either, nor the
// marks that turn text right to left)
func cleanText(s string) string {
	s = strings.ToValidUTF8(s, "?")
	return strings.Map(func(r rune) rune {
		if r == '\n' || r == '\t' {
			return r
		}
		if r < 0x20 || (r >= 0x7f && r <= 0x9f) || (r >= 0x202a && r <= 0x202e) || (r >= 0x2066 && r <= 0x2069) {
			return -1
		}
		return r
	}, s)
}

// safeBuild: a client build label as the index and the log may show it ("2026-10-04 df03e720+ test"): letters,
// digits, space and . + - _ only, at most 40
func safeBuild(s string) string {
	var b strings.Builder
	for _, r := range s {
		if b.Len() >= 40 {
			break
		}
		if (r >= 'a' && r <= 'z') || (r >= 'A' && r <= 'Z') || (r >= '0' && r <= '9') || strings.ContainsRune(" .+-_", r) {
			b.WriteRune(r)
		}
	}
	return strings.TrimSpace(b.String())
}

// cleanSession keeps the times the client sends (started, reported), each between 0 and 2100
func cleanSession(in map[string]int64) map[string]int64 {
	out := map[string]int64{}
	for _, key := range []string{"started", "reported"} {
		if v, ok := in[key]; ok && v >= 0 && v < maxSessionTime {
			out[key] = v
		}
	}
	if len(out) == 0 {
		return nil
	}
	return out
}

var frameLine = regexp.MustCompile(`(?m)^\s+\d+ (\S+\+0x[0-9a-fA-F]+)`)
var reasonLine = regexp.MustCompile(`(?m)^reason: (.*)$`)
var addressLine = regexp.MustCompile(`(?m)^address: (\S+)`)

// a place a crash happened, as our exe writes it: "<module>+0x<offset>" or "0x<address>" (anything else: "unknown")
var placeShape = regexp.MustCompile(`^(?:[A-Za-z0-9._-]{1,40}\+0x[0-9a-fA-F]{1,16}|0x[0-9a-fA-F]{1,16})$`)

func safePlace(where string) string {
	if where == "" || placeShape.MatchString(where) {
		return where
	}
	return "unknown"
}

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
	where = safePlace(where)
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

// orDash: "-" for an empty index column (shell readers would merge two tabs in a row)
func orDash(s string) string {
	if s == "" {
		return "-"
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
	// (stored text takes at most about twice its size: newlines and quotes become two letters)
	size := int64(2*(len(report.Text)+len(report.Crash)+len(report.Log)) + len(dump) + 8192)
	// ("retry": the report was fine but can't be taken now; the client keeps it and sends it at its next start)
	if ok, message := d.allow(limiter.AddressKey(address), size, now); !ok {
		c.JSON(http.StatusOK, gin.H{"errorMessage": message, "retry": true})
		return
	}

	day := now.UTC().Format("2006-01-02")
	folder := filepath.Join(d.Dir, day)
	if err := os.MkdirAll(folder, 0o750); err != nil {
		logger.Error(fmt.Errorf("client report: the folder %s could not be made: %w", folder, err))
		c.JSON(http.StatusOK, gin.H{"errorMessage": reportNotSavedMessage, "retry": true})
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
		c.JSON(http.StatusOK, gin.H{"errorMessage": reportNotSavedMessage, "retry": true})
		return
	}

	signature, where := reportSignature(kind, report.Crash)
	senderSum := sha256.Sum256(append(append([]byte{}, d.salt...), []byte(day+"|"+address)...))
	stored := storedReport{
		ID: id, Received: now.UTC().Format(time.RFC3339), Kind: kind, Signature: signature, Where: where,
		Sender: hex.EncodeToString(senderSum[:4]), Client: clientInfo, System: systemInfo, Session: cleanSession(report.Session),
		Text: report.Text, Crash: cleanText(report.Crash), Log: cleanText(report.Log),
	}
	if dump != nil {
		stored.Dump = id + ".dmp"
		if err := writeFile(filepath.Join(folder, stored.Dump), dump); err != nil {
			logger.Error(fmt.Errorf("client report %s: the minidump could not be saved: %w", id, err))
			stored.Dump = ""
		}
	}
	// (< > & kept as they are: Go's default writes each as six letters)
	var encoded bytes.Buffer
	encoder := json.NewEncoder(&encoded)
	encoder.SetEscapeHTML(false)
	encoder.SetIndent("", "\t")
	err := encoder.Encode(stored)
	if err == nil {
		err = writeFile(filepath.Join(folder, id+".json"), encoded.Bytes())
	}
	if err != nil {
		logger.Error(fmt.Errorf("client report %s could not be saved: %w", id, err))
		c.JSON(http.StatusOK, gin.H{"errorMessage": reportNotSavedMessage, "retry": true})
		return
	}
	build := safeBuild(clientInfo["build"])
	line := strings.Join([]string{stored.Received, id, kind, orDash(build), signature, orDash(where), orDash(oneLine(report.Text, 80))}, "\t") + "\n"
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

// Prune deletes the day folders older than the keeping time, and the index lines older than it (a month's index goes
// once none of its lines is left), then measures the folder again (the hourly housekeeping)
func (d *ReportDesk) Prune(now time.Time) {
	entries, err := os.ReadDir(d.Dir)
	if err != nil {
		return
	}
	oldestDay := now.UTC().AddDate(0, 0, -reportsKeepDays).Format("2006-01-02")
	oldestMonth := oldestDay[:7]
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
		} else if strings.HasPrefix(name, "index-") && strings.HasSuffix(name, ".tsv") && len(name) == 17 && name[6:13] <= oldestMonth {
			d.pruneIndex(path, oldestDay)
		}
	}
	total := folderBytes(d.Dir)
	d.mu.Lock()
	d.totalBytes = total
	d.pruneSenders(now)
	d.mu.Unlock()
}

// pruneIndex keeps an index's lines from oldestDay on (each line starts with its time, RFC 3339 in UTC)
func (d *ReportDesk) pruneIndex(path, oldestDay string) {
	d.mu.Lock()
	defer d.mu.Unlock()
	data, err := os.ReadFile(path)
	if err != nil {
		return
	}
	var kept []string
	dropped := false
	for _, line := range strings.Split(strings.TrimRight(string(data), "\n"), "\n") {
		if line == "" {
			continue
		}
		if len(line) >= 10 && line[:10] < oldestDay {
			dropped = true
			continue
		}
		kept = append(kept, line)
	}
	if len(kept) == 0 {
		_ = os.Remove(path)
		return
	}
	if dropped {
		if err := writeFile(path, []byte(strings.Join(kept, "\n")+"\n")); err != nil {
			logger.Error(fmt.Errorf("client reports: %s could not be shortened: %w", path, err))
		}
	}
}
