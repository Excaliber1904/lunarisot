package database

import (
	"context"
	"database/sql"
	"errors"
	"fmt"

	"github.com/opentibiabr/login-server/src/configs"
	"github.com/opentibiabr/login-server/src/grpc/login_proto_messages"
	"github.com/opentibiabr/login-server/src/serviceerrors"
)

// LunarisOT (Astra review 04, A-05): ctx is the login's; upstream read the character list without one, so a stalled
// database held the login (and, for a Remember Me token, after its new token was already saved) past its 10 seconds
func LoadPlayers(ctx context.Context, db *sql.DB, acc *Account) ([]*login_proto_messages.Character, error) {
	if db == nil {
		return nil, serviceerrors.LoginService(
			serviceerrors.CodeDatabaseUnavailable,
			"DATABASE_UNAVAILABLE",
			errors.New("database connection is nil"),
		)
	}
	if acc == nil {
		return nil, serviceerrors.LoginService(
			serviceerrors.CodeCharacterListLoadFailed,
			"CHARACTER_LIST_LOAD_FAILED",
			errors.New("account is nil"),
		)
	}

	var players []*login_proto_messages.Character

	statement := fmt.Sprintf(
		`SELECT name, level, sex, vocation, looktype, lookhead, lookbody, looklegs,
			lookfeet, lookaddons, lastlogin from players where account_id = "%d"`,
		acc.ID,
	)

	rows, err := db.QueryContext(ctx, statement)
	if err != nil {
		return nil, serviceerrors.LoginService(
			serviceerrors.CodeCharacterListLoadFailed,
			"CHARACTER_LIST_LOAD_FAILED",
			err,
		)
	}

	defer rows.Close()

	vocations := configs.GetServerVocations()
	for rows.Next() {
		player := login_proto_messages.Character{
			WorldId: 0,
			Info:    &login_proto_messages.CharacterInfo{},
			Outfit:  &login_proto_messages.CharacterOutfit{},
		}

		var vocation int

		err := rows.Scan(
			&player.Info.Name, &player.Info.Level, &player.Info.Sex, &vocation,
			&player.Outfit.LookType, &player.Outfit.LookHead, &player.Outfit.LookBody,
			&player.Outfit.LookLegs, &player.Outfit.LookFeet, &player.Outfit.Addons,
			&player.Info.LastLogin,
		)

		if err != nil {
			return nil, serviceerrors.LoginService(
				serviceerrors.CodeCharacterListLoadFailed,
				"CHARACTER_LIST_LOAD_FAILED",
				err,
			)
		}

		if acc.LastLogin < player.Info.LastLogin {
			acc.LastLogin = player.Info.LastLogin
		}

		// (LunarisOT: a negative vocation, which only a hand-edited row could have, would have crashed the whole login
		// server at every login of that account: the gRPC server recovers no panic. livestream.go checks it too)
		if vocation >= 0 && vocation < len(vocations) {
			player.Info.Vocation = vocations[vocation]
		}

		players = append(players, &player)
	}

	if err := rows.Err(); err != nil {
		return nil, serviceerrors.LoginService(
			serviceerrors.CodeCharacterListLoadFailed,
			"CHARACTER_LIST_LOAD_FAILED",
			err,
		)
	}

	return players, nil
}
