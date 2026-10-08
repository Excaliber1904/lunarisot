package database

// TibiaOT: two login-screen services the upstream login server answered with an error, so the client showed no
// players online and an empty Compendium (the formats are those of the client's own cache files,
// cache/onlinenumbers.json and cache/compendium.json):
//   - "cacheinfo": the players online (staff characters and staff accounts not counted, as on the website) and the
//     stream numbers (always 0).
//   - "news": the Compendium, filled with the website's news (MyAAC's myaac_news, visible posts of the "news" type).

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"net/http"
	"strings"
	"time"

	"github.com/gin-gonic/gin"
	mysqlDriver "github.com/go-sql-driver/mysql"
	"github.com/opentibiabr/login-server/src/logger"
	"github.com/opentibiabr/login-server/src/serviceerrors"
)

// staff from this level on, as the website counts (functions_custom.php TIBIAOT_STAFF_LEVEL): a character of group 4+
// (Canary groups.xml: 1 player, 2 tutor, 3 senior tutor, 4+ staff) and every character on an account of type 4+ never
// count as online, so the client's "Players Online" and the website's are the same number (client chat, 2026-10-05)
const onlineStaffLevel = 4

// MyAAC's news table (default prefix) and its "news" type (2 = ticker, 3 = article)
const websiteNewsTable = "myaac_news"
const websiteNewsTypeNews = 1
const compendiumMaxEntries = 50

// a post shows as unread in the Compendium for this long: the client reports reads without saying who read them
const compendiumUnreadFor = 3 * 24 * time.Hour

// a login-screen read ends with its request, or after 5 seconds (Astra review 04, A-05's sweep: without a context a
// stalled database held these requests and their connections for as long as it stalled)
const publicReadTimeout = 5 * time.Second

func readContext(c *gin.Context) (context.Context, context.CancelFunc) {
	parent := context.Background()
	if c != nil && c.Request != nil {
		parent = c.Request.Context()
	}
	return context.WithTimeout(parent, publicReadTimeout)
}

func LoadPlayersOnline(ctx context.Context, db *sql.DB) (int, error) {
	if db == nil {
		return 0, errors.New("database connection is nil")
	}
	var online int
	err := db.QueryRowContext(ctx,
		"SELECT COUNT(*) FROM players_online o INNER JOIN players p ON p.id = o.player_id "+
			"INNER JOIN accounts a ON a.id = p.account_id WHERE p.group_id < ? AND a.type < ?",
		onlineStaffLevel, onlineStaffLevel,
	).Scan(&online)
	return online, err
}

// HandleCacheInfo answers the client's "cacheinfo" request (the online numbers on the login screen).
func HandleCacheInfo(c *gin.Context, db *sql.DB) {
	ctx, cancel := readContext(c)
	defer cancel()
	online, err := LoadPlayersOnline(ctx, db)
	if err != nil {
		if !serviceerrors.ClientLeft(ctx) { // (a client that left is no error: Astra 04 round 3, X-06's sweep)
			logger.Error(fmt.Errorf("players online: %w", err))
		}
		online = 0
	}
	c.JSON(http.StatusOK, gin.H{
		"playersonline":        online,
		"twitchstreams":        0,
		"twitchviewer":         0,
		"gamingyoutubestreams": 0,
		"gamingyoutubeviewer":  0,
		"lastupdatetimestamp":  time.Now().Unix(),
	})
}

type CompendiumEntry struct {
	CampaignID    int    `json:"campaignid"`
	Category      string `json:"category"`
	GroupHeaderID int    `json:"groupheaderid"`
	Headline      string `json:"headline"`
	ID            int    `json:"id"`
	IsRead        bool   `json:"isread"`
	Message       string `json:"message"`
	PublishDate   int64  `json:"publishdate"`
	Type          string `json:"type"`
	UnlockLevel   int    `json:"unlocklevel"`
}

// LoadCompendium returns the website's visible news posts, newest first, and the latest publish or edit time.
// Without the website's tables (a login server without MyAAC) it returns no entries and no error.
func LoadCompendium(ctx context.Context, db *sql.DB, now time.Time) ([]CompendiumEntry, int64, error) {
	entries := make([]CompendiumEntry, 0)
	if db == nil {
		return entries, 0, errors.New("database connection is nil")
	}
	rows, err := db.QueryContext(ctx,
		"SELECT id, title, body, date, last_modified_date FROM "+websiteNewsTable+
			" WHERE hide = 0 AND type = ? ORDER BY date DESC, id DESC LIMIT ?",
		websiteNewsTypeNews, compendiumMaxEntries,
	)
	if err != nil {
		if isMissingTable(err, websiteNewsTable) {
			return entries, 0, nil
		}
		return entries, 0, err
	}
	defer rows.Close()

	var maxEdit int64
	for rows.Next() {
		var entry CompendiumEntry
		var edited int64
		if err := rows.Scan(&entry.ID, &entry.Headline, &entry.Message, &entry.PublishDate, &edited); err != nil {
			return entries, 0, err
		}
		entry.Category = "USEFUL INFO"
		entry.Type = "REGULAR"
		entry.IsRead = now.Sub(time.Unix(entry.PublishDate, 0)) > compendiumUnreadFor
		if entry.PublishDate > maxEdit {
			maxEdit = entry.PublishDate
		}
		if edited > maxEdit {
			maxEdit = edited
		}
		entries = append(entries, entry)
	}
	return entries, maxEdit, rows.Err()
}

// HandleNews answers the client's "news" request (the Compendium).
func HandleNews(c *gin.Context, db *sql.DB) {
	now := time.Now()
	ctx, cancel := readContext(c)
	defer cancel()
	entries, maxEdit, err := LoadCompendium(ctx, db, now)
	if err != nil && !serviceerrors.ClientLeft(ctx) { // (a client that left is no error: Astra 04 round 3, X-06's sweep)
		logger.Error(fmt.Errorf("compendium: %w", err))
	}
	c.JSON(http.StatusOK, gin.H{
		"gamenews":            entries,
		"isreturner":          false,
		"lastupdatetimestamp": now.Unix(),
		"maxeditdate":         maxEdit,
		"showrewardnews":      false,
	})
}

func isMissingTable(err error, table string) bool {
	var mysqlErr *mysqlDriver.MySQLError
	if errors.As(err, &mysqlErr) {
		return mysqlErr.Number == 1146
	}
	lowered := strings.ToLower(err.Error())
	return strings.Contains(lowered, table) && strings.Contains(lowered, "doesn't exist")
}
