package serviceerrors

// LunarisOT (Astra review 04, round 3: B-11 and our X-06): a request whose client left is no error.

import (
	"context"
	"errors"
	"time"
)

// ClientLeft: the request's context was cancelled because its client is gone (the player closed the client, or its
// connection dropped): nobody to answer, and no error line to write (L17). Never its deadline: a database that stalls
// past the request's time is trouble, and still writes its line. On the gRPC side the HTTP side's deadline arrives as a
// cancel too, a moment before the server's own timer (the client ends a call past its deadline with a cancel), so a
// cancel within the deadline's last second counts as the deadline (X-06's review).
func ClientLeft(ctx context.Context) bool {
	if ctx == nil || !errors.Is(ctx.Err(), context.Canceled) {
		return false
	}
	deadline, ok := ctx.Deadline()
	return !ok || time.Until(deadline) > time.Second
}
