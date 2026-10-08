package serviceerrors

// LunarisOT (Astra review 04, round 3: B-11, our X-06 and its review)

import (
	"context"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
)

func TestClientLeft(t *testing.T) {
	assert.False(t, ClientLeft(nil))
	assert.False(t, ClientLeft(context.Background()), "a request still running")

	left, cancel := context.WithCancel(context.Background())
	cancel()
	assert.True(t, ClientLeft(left), "the HTTP side: the request's context, cancelled when its client goes")

	early, cancel := context.WithTimeout(context.Background(), 8*time.Second)
	cancel()
	assert.True(t, ClientLeft(early), "a login the player left 2 seconds in (8 left of its 10)")

	stalled, cancel := context.WithTimeout(context.Background(), 20*time.Millisecond)
	defer cancel()
	<-stalled.Done()
	assert.False(t, ClientLeft(stalled), "its deadline passed: the database's trouble")

	// (the gRPC side: the HTTP side's deadline comes as a cancel a moment before the server's own timer; X-06's review,
	// from grpc-go's client and server transports)
	atTheDeadline, cancel := context.WithTimeout(context.Background(), 300*time.Millisecond)
	cancel()
	assert.False(t, ClientLeft(atTheDeadline), "a cancel within the deadline's last second is the deadline")
}
