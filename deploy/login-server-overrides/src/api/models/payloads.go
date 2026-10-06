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
	// LunarisOT (client chat, 2026-10-05): "lunaris" from the Lunaris Client, which then gets its own block (Lunaris below);
	// the Standard Client never sends it, so its answer stays exactly CipSoft's
	Client string `json:"client"`
}

type ResponsePayload struct {
	DeviceCookie string `json:"devicecookie"`
	LoginEmail string `json:"loginemail"`
	PlayData PlayData `json:"playdata"`
	Session Session `json:"session"`
	// LunarisOT: the device's new token (a login that asked to be remembered, or that used a token); never sent empty
	RememberToken string `json:"remembertoken,omitempty"`
	// LunarisOT: the Lunaris Client's character list facts (only when it asked: Client "lunaris")
	Lunaris *LunarisInfo `json:"lunaris,omitempty"`
}

// LunarisInfo (client chat, 2026-10-05): the account's VIP end, bought on the website (unix seconds, 0 for none: everyone
// is premium, D5, so the session's premium time says nothing about VIP), and the account's characters whose daily reward
// can be collected now
type LunarisInfo struct {
	VipUntil         uint64   `json:"vipuntil"`
	DailyRewardReady []string `json:"dailyrewardready"`
}

type LoginErrorPayload struct {
	ErrorCode    int    `json:"errorCode"`
	ErrorMessage string `json:"errorMessage"`
}

type PlayData struct {
	Characters []CharacterPayload `json:"characters"`
	Worlds     []World            `json:"worlds"`
}
