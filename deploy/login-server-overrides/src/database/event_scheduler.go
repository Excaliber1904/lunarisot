// Package database provides functionalities for interacting with the database of the system,
// including operations to fetch and update data about boosted creatures and bosses. This package
// encapsulates all SQL queries and data manipulations, making maintenance and future development
// easier.
package database

import (
	"encoding/json"
	"fmt"
	"io"
	"math"
	"net/http"
	"os"
	"strconv"
	"strings"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/opentibiabr/login-server/src/logger"
	"github.com/opentibiabr/login-server/src/serviceerrors"
)

type jsonEvents struct {
	Events []jsonEvent `json:"events"`
}

type jsonEvent struct {
	Name        string      `json:"name"`
	StartDate   string      `json:"startdate"`
	EndDate     string      `json:"enddate"`
	Hour        string      `json:"hour"`
	StartHour   string      `json:"starthour"`
	EndHour     string      `json:"endhour"`
	Colors      jsonColors  `json:"colors"`
	Description string      `json:"description"`
	Details     jsonDetails `json:"details"`
}

type jsonColors struct {
	Light string `json:"colorlight"`
	Dark  string `json:"colordark"`
}

type jsonDetails struct {
	DisplayPriority interface{} `json:"displaypriority"`
	IsSeasonal      interface{} `json:"isseasonal"`
	SpecialEvent    interface{} `json:"specialevent"`
}

func loadEventsSchedule(filePath string) (*jsonEvents, error) {
	jsonFile, err := os.Open(filePath)
	if err != nil {
		logger.Error(err)
		return nil, err
	}
	defer jsonFile.Close()

	byteValue, err := io.ReadAll(jsonFile)
	if err != nil {
		logger.Error(err)
		return nil, err
	}

	var events jsonEvents
	if err = json.Unmarshal(byteValue, &events); err != nil {
		logger.Error(err)
		return nil, err
	}

	logger.Debug(fmt.Sprintf("Unmarshal from JSON done successfully, %d events loaded.", len(events.Events)))
	return &events, nil
}

// parseEventTime reads an event date and hour exactly like Canary's EventsScheduler::parseDateTime
// (src/game/scheduling/events_scheduler.cpp): the date is month/day/year, the hour is "HH:MM" or "HH:MM:SS",
// in the server's local time. TibiaOT: the upstream login server tried day/month first, so "02/05/2027"
// (5 February for Canary) reached the client as 2 May.
func parseEventTime(dateStr, hourStr string) (int, error) {
	var month, day, year int
	if n, err := fmt.Sscanf(strings.TrimSpace(dateStr), "%d/%d/%d", &month, &day, &year); err != nil || n != 3 {
		return 0, fmt.Errorf("date %q is not month/day/year", dateStr)
	}
	hour, minute, second := 0, 0, 0
	if hourStr != "" {
		parts := strings.Split(strings.TrimSpace(hourStr), ":")
		if len(parts) < 2 || len(parts) > 3 {
			return 0, fmt.Errorf("hour %q is not HH:MM or HH:MM:SS", hourStr)
		}
		values := []*int{&hour, &minute, &second}
		for i, part := range parts {
			value, err := strconv.Atoi(part)
			if err != nil {
				return 0, fmt.Errorf("hour %q is not HH:MM or HH:MM:SS", hourStr)
			}
			*values[i] = value
		}
	}
	if month < 1 || month > 12 || day < 1 || day > 31 || hour < 0 || hour > 23 || minute < 0 || minute > 59 || second < 0 || second > 59 {
		return 0, fmt.Errorf("date %q %q is out of range", dateStr, hourStr)
	}
	t := time.Date(year, time.Month(month), day, hour, minute, second, 0, time.Local)
	if t.Day() != day {
		return 0, fmt.Errorf("date %q does not exist", dateStr)
	}
	return int(t.Unix()), nil
}

// eventHours returns the start and end hour Canary uses: starthour/endhour, else hour, else 00:00 and 23:59:59.
func eventHours(event jsonEvent) (string, string) {
	start, end := event.StartHour, event.EndHour
	if start == "" {
		start = event.Hour
	}
	if end == "" {
		end = event.Hour
	}
	if start == "" {
		start = "00:00"
	}
	if end == "" {
		end = "23:59:59"
	}
	return start, end
}

func toInt(value interface{}) int {
	switch typed := value.(type) {
	case float64:
		if math.Trunc(typed) != typed {
			logger.Error(fmt.Errorf("failed to convert %v to int: value is not a whole number", typed))
			return 0
		}
		return int(typed)
	case string:
		parsed, err := strconv.Atoi(typed)
		if err != nil {
			logger.Error(fmt.Errorf("failed to convert %q to int: %w", typed, err))
			return 0
		}
		return parsed
	default:
		return 0
	}
}

func toBool(value interface{}) bool {
	switch typed := value.(type) {
	case bool:
		return typed
	case float64:
		return typed != 0
	case string:
		parsed, err := strconv.ParseBool(typed)
		if err == nil {
			return parsed
		}

		number, err := strconv.Atoi(typed)
		if err != nil {
			logger.Error(fmt.Errorf("failed to convert %q to bool: %w", typed, err))
			return false
		}
		return number != 0
	default:
		return false
	}
}

// processEvents builds the client's event list. Events Canary would skip (bad date or hour, end before start) are
// left out too, so the calendar never shows an event the game server does not run.
func processEvents(events *jsonEvents) []map[string]interface{} {
	eventList := make([]map[string]interface{}, 0, len(events.Events))

	for _, event := range events.Events {
		startHour, endHour := eventHours(event)
		startDate, err := parseEventTime(event.StartDate, startHour)
		if err != nil {
			logger.Error(fmt.Errorf("event %q skipped: %w", event.Name, err))
			continue
		}
		endDate, err := parseEventTime(event.EndDate, endHour)
		if err != nil {
			logger.Error(fmt.Errorf("event %q skipped: %w", event.Name, err))
			continue
		}
		if endDate < startDate {
			logger.Error(fmt.Errorf("event %q skipped: it ends before it starts", event.Name))
			continue
		}
		eventMap := map[string]interface{}{
			"colorlight":      event.Colors.Light,
			"colordark":       event.Colors.Dark,
			"description":     event.Description,
			"displaypriority": toInt(event.Details.DisplayPriority),
			"enddate":         endDate,
			"isseasonal":      toBool(event.Details.IsSeasonal),
			"name":            event.Name,
			"startdate":       startDate,
			"specialevent":    toBool(event.Details.SpecialEvent),
		}
		eventList = append(eventList, eventMap)
	}

	return eventList
}

// HandleEventSchedule loads and processes an event schedule from the provided path.
func HandleEventSchedule(c *gin.Context, eventPath string) {
	events, err := loadEventsSchedule(eventPath)
	if err != nil {
		writeServiceError(c, serviceerrors.GameData(
			serviceerrors.CodeEventScheduleUnavailable,
			"EVENT_SCHEDULE_UNAVAILABLE",
			err,
		))
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"eventlist":           processEvents(events),
		"lastupdatetimestamp": time.Now().Unix(),
	})
}
