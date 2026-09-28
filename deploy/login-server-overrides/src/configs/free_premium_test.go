package configs

import (
	"os"
	"path/filepath"
	"testing"

	"github.com/stretchr/testify/assert"
)

// LunarisOT: the login reply reports premium when Canary's config.lua has freePremium = true.
func TestIsFreePremium(t *testing.T) {
	write := func(t *testing.T, content string) {
		dir := t.TempDir()
		t.Setenv(EnvServerPathKey, dir)
		assert.NoError(t, os.WriteFile(filepath.Join(dir, "config.lua"), []byte(content), 0o600))
	}

	t.Run("no server path", func(t *testing.T) {
		t.Setenv(EnvServerPathKey, "")
		assert.False(t, IsFreePremium())
	})
	t.Run("freePremium true", func(t *testing.T) {
		write(t, "serverName = \"X\"\nfreePremium = true\n")
		assert.True(t, IsFreePremium())
	})
	t.Run("freePremium false", func(t *testing.T) {
		write(t, "freePremium = false -- a comment\n")
		assert.False(t, IsFreePremium())
	})
	t.Run("key missing", func(t *testing.T) {
		write(t, "serverName = \"X\"\n")
		assert.False(t, IsFreePremium())
	})
	t.Run("config missing", func(t *testing.T) {
		t.Setenv(EnvServerPathKey, t.TempDir())
		assert.False(t, IsFreePremium())
	})
}
