package api

// LunarisOT (Astra review 04): a login service for tests that holds every password check until its gate opens (or the
// call's context ends), counting the checks that reached it.

import (
	"context"
	"net"
	"sync/atomic"
	"testing"
	"time"

	"github.com/opentibiabr/login-server/src/grpc/login_proto_messages"
	"github.com/opentibiabr/login-server/src/serviceerrors"
	"google.golang.org/grpc"
	"google.golang.org/grpc/test/bufconn"
)

type gatedLoginService struct {
	login_proto_messages.UnimplementedLoginServiceServer
	reached atomic.Int32
	gate    chan struct{}
}

func (svc *gatedLoginService) Login(ctx context.Context, _ *login_proto_messages.LoginRequest) (*login_proto_messages.LoginResponse, error) {
	svc.reached.Add(1)
	select {
	case <-svc.gate:
	case <-ctx.Done():
	}
	return &login_proto_messages.LoginResponse{Error: &login_proto_messages.Error{
		Code:    uint32(serviceerrors.CodeInvalidCredentials),
		Message: "Account email or password is not correct.",
	}}, nil
}

func newGatedClient(t *testing.T, svc *gatedLoginService) *grpc.ClientConn {
	t.Helper()
	listener := bufconn.Listen(1024 * 1024)
	server := grpc.NewServer()
	login_proto_messages.RegisterLoginServiceServer(server, svc)
	go func() { _ = server.Serve(listener) }()
	ctx, cancel := context.WithTimeout(context.Background(), time.Second)
	conn, err := grpc.DialContext(ctx, "bufnet",
		grpc.WithContextDialer(func(_ context.Context, _ string) (net.Conn, error) { return listener.Dial() }),
		grpc.WithInsecure(), grpc.WithBlock())
	cancel()
	if err != nil {
		t.Fatalf("grpc client: %v", err)
	}
	t.Cleanup(func() {
		_ = conn.Close()
		server.Stop()
		_ = listener.Close()
	})
	return conn
}
