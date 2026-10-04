package models

type RequestPayload struct {
	AssetVersion string `json:"assetversion"`
	ClientType uint32 `json:"clienttype"`
	ClientVersion string `json:"clientversion"`
	DeviceCookie string `json:"devicecookie"`
	Email string `json:"email"`
	FromTimestamp uint64 `json:"fromtimestamp"`
	IsReturner bool `json:"isreturner"`
	Password string `json:"password"`
	ShowRewardNews bool `json:"showrewardnews"`
	StayLoggedIn bool `json:"stayloggedin"`
	Type string `json:"type"`
	ViewedID uint32 `json:"viewedid"`
	// LunarisOT (client launch chat, 2026-10-04): "Remember Me on This Device" (the Lunaris Client only). Remember asks
	// for a token; Token logs in with one instead of the password ("forgettoken" ends the device it belongs to)
	Remember bool `json:"remember"`
	Token string `json:"token"`
}

type ResponsePayload struct {
	DeviceCookie string `json:"devicecookie"`
	LoginEmail string `json:"loginemail"`
	PlayData PlayData `json:"playdata"`
	Session Session `json:"session"`
	// LunarisOT: the device's new token (a login that asked to be remembered, or that used a token); never sent empty
	RememberToken string `json:"remembertoken,omitempty"`
}

type LoginErrorPayload struct {
	ErrorCode    int    `json:"errorCode"`
	ErrorMessage string `json:"errorMessage"`
}

type PlayData struct {
	Characters []CharacterPayload `json:"characters"`
	Worlds     []World            `json:"worlds"`
}
