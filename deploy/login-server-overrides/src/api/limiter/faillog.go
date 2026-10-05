package limiter

import (
	"fmt"
	"net"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"time"
)

// FailLog (LunarisOT, security review 2026-10-04): the failed-login lines fail2ban's tibiaot-login jail reads
// (deploy/linux/install.sh), in their own file: FAILED_LOGINS_LOG, default logs/failed-logins.log beside the server.
// One line per failed login, "<local time> failed-login <address>", written only here from a parsed address, so no
// text from a request can ever reach it. (The jail read the main log before, where request text could imitate a failed
// login of any address and get it banned.)
type FailLog struct {
	Path   string
	mu     sync.Mutex
	warned bool
}

// Record writes one failed login of an address (nothing for the computer itself or for text that is no address).
func (l *FailLog) Record(ip string, now time.Time) error {
	if l == nil || l.Path == "" {
		return nil
	}
	parsed := net.ParseIP(strings.TrimSpace(ip))
	if parsed == nil || parsed.IsLoopback() {
		return nil
	}
	line := now.Format("2006-01-02 15:04:05") + " failed-login " + parsed.String() + "\n"
	l.mu.Lock()
	defer l.mu.Unlock()
	if dir := filepath.Dir(l.Path); dir != "." && dir != "" {
		_ = os.MkdirAll(dir, 0o755)
	}
	file, err := os.OpenFile(l.Path, os.O_CREATE|os.O_APPEND|os.O_WRONLY, 0o640)
	if err == nil {
		_, err = file.WriteString(line)
		closeErr := file.Close()
		if err == nil {
			err = closeErr
		}
	}
	if err != nil && !l.warned {
		l.warned = true // once: the caller logs it
		return fmt.Errorf("the failed-login file %s could not be written (fail2ban sees no failed logins): %w", l.Path, err)
	}
	return nil
}
