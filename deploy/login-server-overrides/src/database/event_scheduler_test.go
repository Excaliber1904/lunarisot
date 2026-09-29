package database

import (
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func TestLoadEventsScheduleFromJSON(t *testing.T) {
	path := filepath.Join(t.TempDir(), "events.json")
	require.NoError(t, os.WriteFile(path, []byte(`{
		"events": [{
			"name": "Double XP",
			"startdate": "11/12/2024",
			"enddate": "11/17/2024",
			"description": "Double experience.",
			"colors": {
				"colordark": "#001122",
				"colorlight": "#334455"
			},
			"details": {
				"displaypriority": 6,
				"isseasonal": 1,
				"specialevent": 0
			}
		}]
	}`), 0o644))

	events, err := loadEventsSchedule(path)
	require.NoError(t, err)

	payload := processEvents(events)
	require.Len(t, payload, 1)
	assert.Equal(t, "Double XP", payload[0]["name"])
	assert.Equal(t, "Double experience.", payload[0]["description"])
	assert.Equal(t, "#001122", payload[0]["colordark"])
	assert.Equal(t, "#334455", payload[0]["colorlight"])
	assert.Equal(t, 6, payload[0]["displaypriority"])
	assert.Equal(t, true, payload[0]["isseasonal"])
	assert.Equal(t, false, payload[0]["specialevent"])
	// Canary's defaults: from 00:00 on the start date to 23:59:59 on the end date (month/day/year)
	assert.Equal(t, int(time.Date(2024, 11, 12, 0, 0, 0, 0, time.Local).Unix()), payload[0]["startdate"])
	assert.Equal(t, int(time.Date(2024, 11, 17, 23, 59, 59, 0, time.Local).Unix()), payload[0]["enddate"])
}

// TibiaOT: dates are month/day/year like Canary's EventsScheduler, never day/month.
func TestParseEventTimeIsMonthDayYear(t *testing.T) {
	got, err := parseEventTime("02/05/2027", "06:00")
	require.NoError(t, err)
	assert.Equal(t, int(time.Date(2027, 2, 5, 6, 0, 0, 0, time.Local).Unix()), got)

	got, err = parseEventTime("1/8/2027", "23:59:59")
	require.NoError(t, err)
	assert.Equal(t, int(time.Date(2027, 1, 8, 23, 59, 59, 0, time.Local).Unix()), got)

	got, err = parseEventTime("12/23/2026", "")
	require.NoError(t, err)
	assert.Equal(t, int(time.Date(2026, 12, 23, 0, 0, 0, 0, time.Local).Unix()), got)

	for _, bad := range [][2]string{
		{"31/12/2026", ""},   // day/month: month 31 does not exist
		{"2026-12-23", ""},   // Canary rejects ISO dates, so the calendar must too
		{"02/30/2027", ""},   // 30 February
		{"12/23/2026", "24:00"},
		{"12/23/2026", "6"},
	} {
		_, err := parseEventTime(bad[0], bad[1])
		assert.Error(t, err, "%s %s", bad[0], bad[1])
	}
}

func TestProcessEventsUsesCanaryHours(t *testing.T) {
	payload := processEvents(&jsonEvents{Events: []jsonEvent{
		{Name: "Server save to server save", StartDate: "02/05/2027", EndDate: "02/08/2027", StartHour: "06:00", EndHour: "06:00"},
		{Name: "One hour for both", StartDate: "02/12/2027", EndDate: "02/15/2027", Hour: "06:00"},
		{Name: "Bad date", StartDate: "2027-02-05", EndDate: "02/08/2027"},
		{Name: "Ends before it starts", StartDate: "02/08/2027", EndDate: "02/05/2027"},
	}})
	require.Len(t, payload, 2)
	assert.Equal(t, int(time.Date(2027, 2, 5, 6, 0, 0, 0, time.Local).Unix()), payload[0]["startdate"])
	assert.Equal(t, int(time.Date(2027, 2, 8, 6, 0, 0, 0, time.Local).Unix()), payload[0]["enddate"])
	assert.Equal(t, int(time.Date(2027, 2, 12, 6, 0, 0, 0, time.Local).Unix()), payload[1]["startdate"])
	assert.Equal(t, int(time.Date(2027, 2, 15, 6, 0, 0, 0, time.Local).Unix()), payload[1]["enddate"])
}

func TestToInt(t *testing.T) {
	assert.Equal(t, 10, toInt(float64(10)))
	assert.Equal(t, 0, toInt(float64(10.5)))
	assert.Equal(t, 42, toInt("42"))
	assert.Equal(t, 0, toInt("abc"))
}

func TestToBool(t *testing.T) {
	assert.True(t, toBool(true))
	assert.True(t, toBool(float64(1)))
	assert.True(t, toBool("true"))
	assert.True(t, toBool("1"))
	assert.False(t, toBool("0"))
	assert.False(t, toBool("abc"))
}
