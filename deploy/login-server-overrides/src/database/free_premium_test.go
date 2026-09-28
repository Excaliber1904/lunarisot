package database

import (
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
)

// LunarisOT: with free premium every session is premium, a year ahead, whatever days the account bought.
func TestApplyFreePremium(t *testing.T) {
	now := time.Unix(1_800_000_000, 0)

	free := (&Account{PremDays: 0}).GetGrpcSession("key")
	assert.False(t, free.IsPremium)
	ApplyFreePremium(free, now)
	assert.True(t, free.IsPremium)
	assert.Equal(t, uint64(now.Unix())+uint64(FreePremiumDays*secondsInADay), free.PremiumUntil)
	assert.Equal(t, "key", free.SessionKey)

	vip := (&Account{PremDays: 30}).GetGrpcSession("key")
	ApplyFreePremium(vip, now)
	assert.True(t, vip.IsPremium)
	assert.Equal(t, uint64(now.Unix())+uint64(FreePremiumDays*secondsInADay), vip.PremiumUntil)

	ApplyFreePremium(nil, now) // no panic
}
