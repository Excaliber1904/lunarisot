# Builds the Lunaris Client (LTC, D1/D6) for Windows from the OTClient release (opentibiabr/otclient, MIT; downloaded
# with the owner's approval into otclient\<version>\, not in git) plus our overlay deploy\ltc\client\ and our 15.11
# client's assets. Only Lua modules, config and assets change: no C++ (LAUNCH-PROMPT Phase 4).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\build-ltc.ps1 [-Version 4.1] [-LoginUrl http://127.0.0.1:8088/login]
#     [-WebsiteUrl http://localhost:8080] [-Out deploy\out]
# Output: <Out>\LunarisClient-<version>-windows.zip (+ .sha256) and the unpacked folder <Out>\LunarisClient\.
# Every text patch is checked: if a newer OTClient changed the patched line, the build stops instead of shipping it.
param(
	[string]$Version = '4.1',
	[string]$LoginUrl = 'http://127.0.0.1:8088/login',
	[string]$WebsiteUrl = 'http://localhost:8080',
	[string]$Out = ''
)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $Out) { $Out = "$R\deploy\out" }
$src = "$R\otclient\$Version"
$winZip = "$src\otclient-windows-solution-opengl.zip"
$androidZip = "$src\otclient-android-release.zip"
foreach ($f in $winZip, $androidZip) { if (-not (Test-Path $f)) { throw "missing $f (OTClient $Version release files)" } }
Add-Type -AssemblyName System.IO.Compression.FileSystem

$stage = "$Out\LunarisClient"
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force $stage | Out-Null

# 1. the program (Windows, OpenGL) and OTClient's Lua/data (the same release's data.zip, carried inside its APK)
$tmp = "$Out\ltc-tmp"
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
New-Item -ItemType Directory -Force $tmp | Out-Null
[IO.Compression.ZipFile]::ExtractToDirectory($winZip, "$tmp\win")
Copy-Item "$tmp\win\otclient_gl_x64.exe" "$stage\LunarisClient.exe"
[IO.Compression.ZipFile]::ExtractToDirectory($androidZip, "$tmp\android")
$apk = [IO.Compression.ZipFile]::OpenRead("$tmp\android\app-release.apk")
try { [IO.Compression.ZipFileExtensions]::ExtractToFile($apk.GetEntry('assets/data.zip'), "$tmp\data.zip", $true) } finally { $apk.Dispose() }
[IO.Compression.ZipFile]::ExtractToDirectory("$tmp\data.zip", $stage)

# 2. what LTC leaves out: the bot (cavebot/targeting, D6) and the Wheel of Destiny window (proprietary licence,
#    replaced by our stub), plus the Microsoft and unknown-licence TrueType fonts the client does not need
Remove-Item "$stage\mods\game_bot" -Recurse -Force
Remove-Item "$stage\modules\game_wheel" -Recurse -Force
Get-ChildItem "$stage\data\fonts" -Recurse -Filter *.ttf | Remove-Item -Force

# 3. our overlay (helpers, wheel stub, art)
Copy-Item "$PSScriptRoot\client\*" $stage -Recurse -Force

# 4. patches (each must match exactly once)
function Edit-Text([string]$file, [string]$old, [string]$new) {
	$path = "$stage\$file"
	$text = [IO.File]::ReadAllText($path)
	$count = ([regex]::Matches($text, [regex]::Escape($old))).Count
	if ($count -ne 1) { throw "patch for $file matched $count times: $old" }
	[IO.File]::WriteAllText($path, $text.Replace($old, $new), (New-Object Text.UTF8Encoding $false))
}
function Edit-Regex([string]$file, [string]$pattern, [string]$replacement) {
	$path = "$stage\$file"
	$text = [IO.File]::ReadAllText($path)
	$count = ([regex]::Matches($text, $pattern)).Count
	if ($count -ne 1) { throw "patch for $file matched $count times: $pattern" }
	[IO.File]::WriteAllText($path, [regex]::Replace($text, $pattern, $replacement), (New-Object Text.UTF8Encoding $false))
}
$loginUri = [Uri]$LoginUrl
# our login server and website; no download of CipSoft files from a third-party repository (we ship our own copy)
Edit-Text 'init.lua' '--status = "http://localhost/login.php"' "status = `"$LoginUrl`""
Edit-Text 'init.lua' '--websites = "http://localhost/?subtopic=accountmanagement"' "websites = `"$WebsiteUrl/account/manage`""
Edit-Text 'init.lua' '--createAccount = "http://localhost/clientcreateaccount.php"' "createAccount = `"$WebsiteUrl/account/create`""
Edit-Text 'init.lua' '--getCoinsUrl = "http://localhost/?subtopic=shop&step=terms"' "getCoinsUrl = `"$WebsiteUrl/coins`""
Edit-Regex 'init.lua' '(clientAssets = \{\s*enabled = )true' '${1}false'
Edit-Regex 'init.lua' '\["http://127\.0\.0\.1/login\.php"\] = \{\s*port = 80,' ('["' + $LoginUrl + '"] = {' + "`n            port = $($loginUri.Port),")
# plain HTTP only for an http:// address (local tests); https:// (the VPS) makes the client use HTTPS
Edit-Regex 'init.lua' ('(\["' + [regex]::Escape($LoginUrl) + '"\] = \{\s*port = \d+,\s*protocol = 1511,\s*httpLogin = )true') ('${1}' + $(if ($loginUri.Scheme -eq 'http') { 'true' } else { 'false' }))
Edit-Regex 'init.lua' '(?s)\s*-- External server.*?\["ip\.net"\] = \{.*?\}\s*(?=\}\s*end)' "`n    "
Edit-Text 'init.lua' 'g_app.setName("OTClient - Redemption");' 'g_app.setName("Lunaris Client");'
Edit-Text 'init.lua' 'g_app.setCompactName("otclient");' 'g_app.setCompactName("lunarisclient");'
Edit-Text 'init.lua' 'g_app.setOrganizationName("otcr");' 'g_app.setOrganizationName("lunarisot");'
# the bot is gone, so the mod loader must not ask for it
Edit-Text 'mods\client_mods\mods.otmod' "    - game_bot`n" ''
# keep the login request alive while it runs: it was only a local, and the garbage collector could free it while the
# request ran on another thread (OTClient 4.1 crashed after loading the game files in our feasibility run)
Edit-Text 'modules\client_entergame\entergame.lua' "    local http = LoginHttp.create()`n" "    G.loginHttp = LoginHttp.create() -- Lunaris Client: kept until the next login (used by another thread)`n    local http = G.loginHttp`n"
# what players see of OTClient itself: the login screen's big "OTClient Redemption" title (our background already says
# LunarisOT; its font is a 1998 Scriptorium Fonts typeface, not shipped), a developer hint about the boosted-creature panel
# with OTClient's wiki, the store's "get coins" button and Options > Help opening OTClient's GitHub, and "Create New
# Account" opening an in-client form that talks to CipSoft's account API (our website makes accounts)
Edit-Text 'modules\client_bottommenu\bottommenu.otui' "    text: OTClient Redemption`n    ttf-font: martel`n    ttf-font-size: 90`n" "    visible: false`n"
Edit-Text 'modules\client_bottommenu\bottommenu.otui' "    ttf-font: verdana-bold`n    ttf-font-size: 10`n" "    font: verdana-11px-rounded`n"
$hints = @'
local default_info = {
    {
        image = "images/randomhint",
        Title = "Welcome to LunarisOT",
        description = "Say !commands in the game for the player commands, and !serverinfo for the rates and rules."
    },
    {
        image = "images/randomhint",
        Title = "Built-in Helpers",
        description = "The Helpers button in the top bar can heal you, restore your mana, keep you hasted and keep a ring on. They are all off until you turn them on."
    },
    {
        image = "images/randomhint",
        Title = "Events",
        description = "See what is on and what comes next in the Event Schedule on this screen, or say !events in the game."
    },
    {
        image = "images/randomhint",
        Title = "Wheel of Destiny",
        description = "The Wheel of Destiny window is not in the Lunaris Client. Set your wheel in the official client: it is saved on your character."
    },
}
'@
Edit-Regex 'modules\client_bottommenu\bottommenu.lua' '(?s)local default_info = \{.*?\n\}\n' ($hints.Replace("`r`n", "`n"))
function Edit-All([string]$file, [string]$old, [string]$new, [int]$expected) {
	$path = "$stage\$file"
	$text = [IO.File]::ReadAllText($path)
	$count = ([regex]::Matches($text, [regex]::Escape($old))).Count
	if ($count -ne $expected) { throw "patch for $file matched $count times (expected $expected): $old" }
	[IO.File]::WriteAllText($path, $text.Replace($old, $new), (New-Object Text.UTF8Encoding $false))
}
Edit-All 'modules\client_options\styles\misc\help.otui' 'g_platform.openUrl("https://github.com/mehah/otclient/wiki")' "g_platform.openUrl(`"$WebsiteUrl`")" 2
Edit-Text 'modules\game_store\game_store.lua' 'WEBSITE_GETCOINS = "https://github.com/mehah/otclient",' "WEBSITE_GETCOINS = `"$WebsiteUrl/coins`","
Edit-Text 'modules\client_entergame\entergame.otui' "    @onClick: |`n      self:disable()`n      createWidgetAccount()`n" "    @onClick: g_platform.openUrl(Services.createAccount)`n"
# the first start's language picker: its title font (sans-bold-16px, cp1252 texture) draws garbled letters in 4.1
Edit-Text 'modules\client_locales\locales.otui' "LocalesMainLabel < Label`n  font: sans-bold-16px`n" "LocalesMainLabel < Label`n  font: Verdana Bold-11px`n"
# the top bar's Discord and YouTube stream counters (always 0 here, links to nowhere): hidden until LunarisOT has them
Edit-Text 'modules\client_topmenu\topmenu.otui' "    id: topLeftDiscord`n    anchors.verticalCenter: parent.verticalCenter`n    anchors.left: parent.left`n    margin-left: 10`n    size: 110 32`n" "    id: topLeftDiscord`n    anchors.verticalCenter: parent.verticalCenter`n    anchors.left: parent.left`n    margin-left: 10`n    size: 0 32`n    visible: false`n"
Edit-Text 'modules\client_topmenu\topmenu.otui' "    id: topLeftYoutube`n    anchors.verticalCenter: parent.verticalCenter`n    anchors.left: topLeftDiscord.right`n    margin-left: 10`n    size: 100 32`n" "    id: topLeftYoutube`n    anchors.verticalCenter: parent.verticalCenter`n    anchors.left: topLeftDiscord.right`n    margin-left: 10`n    size: 0 32`n    visible: false`n"
Edit-Text 'modules\client_topmenu\topmenu.lua' "        topMenu.topLeftDiscord:setWidth(110)`n        topMenu.topLeftYoutube:setWidth(100)`n" "        topMenu.topLeftDiscord:setWidth(0)`n        topMenu.topLeftYoutube:setWidth(0)`n"
Edit-Text 'modules\client_topmenu\topmenu.lua' "        topMenu.topLeftDiscord:show()`n        topMenu.topLeftYoutube:show()`n" "        topMenu.topLeftDiscord:hide()`n        topMenu.topLeftYoutube:hide()`n"
Edit-Text 'modules\client_topmenu\topmenu.lua' "topLeftOnlinePlayersLabel:setText(value .. `" `" .. tr('players online'))" "topLeftOnlinePlayersLabel:setText(tonumber(value) == 1 and tr('1 player online') or (value .. `" `" .. tr('players online')))"
# server windows with choices (Moon Hunts, hirelings...): OTClient cut every choice after 28 letters ("L3 Dragon Lords: 500
# kills,") in a 245-pixel window; choices keep up to 64 letters and the window grows to the widest one (up to 600 px)
$md = 'modules\game_modaldialog\modaldialog.lua'
Edit-Text $md "local MAX_CHOICE_TEXT = 28`n" "local MAX_CHOICE_TEXT = 64 -- Lunaris Client (was 28)`n"
Edit-Text $md "local function calculateAndSetWidth(ui, messageLabel, buttonsWidth, message)`n" "local function calculateAndSetWidth(ui, messageLabel, buttonsWidth, message, choicesWidth)`n"
Edit-Text $md "        MINIMUM_WIDTH_OLD or MINIMUM_WIDTH_QT)`n    if calculatedWidth > MAXIMUM_WIDTH then" "        MINIMUM_WIDTH_OLD or MINIMUM_WIDTH_QT)`n    calculatedWidth = math.max(calculatedWidth, (choicesWidth or 0) + horizontalPadding + 40) -- Lunaris Client`n    if calculatedWidth > MAXIMUM_WIDTH then"
Edit-Text $md "    local buttonsWidth = 0`n" "    local buttonsWidth = 0`n    local choicesWidth = 0 -- Lunaris Client: the widest choice`n"
Edit-Text $md "                choiceWidget.choiceIndex = i`n" "                choiceWidget.choiceIndex = i`n                choicesWidth = math.max(choicesWidth, choiceWidget:getTextSize().width, #displayName * 7) -- (text size is 0 before layout: ~7 px a letter)`n"
Edit-Text $md "    calculateAndSetWidth(ui, messageLabel, buttonsWidth, message)`n" "    calculateAndSetWidth(ui, messageLabel, buttonsWidth, message, choicesWidth)`n"
Edit-Text $md "    controllerModal:findWidget('#choiceList'):setWidth(ui:getWidth() * 0.9) -- html not work `"Width:100%`"`n" "    controllerModal:findWidget('#choiceList'):setWidth(ui:getWidth() * 0.9) -- html not work `"Width:100%`"`n    local list = controllerModal:findWidget('#choiceList') -- Lunaris Client: each choice as wide as the list`n    for _, child in ipairs(list:getChildren()) do`n        child:setWidth(list:getWidth() - 16)`n    end`n"

# 5. the game files of our 15.11 client (assets, sounds)
$client = "$R\client"
New-Item -ItemType Directory -Force "$stage\data\things\1511", "$stage\data\sounds\1511" | Out-Null
Copy-Item "$client\assets\*" "$stage\data\things\1511" -Recurse -Force
Copy-Item "$client\assets.json", "$client\assets.json.sha256" "$stage\data\things\1511" -Force
Copy-Item "$client\sounds\*" "$stage\data\sounds\1511" -Recurse -Force

# 6. licences and a short read-me
Copy-Item "$PSScriptRoot\LICENSES.txt" "$stage\LICENSES.txt" -Force

Remove-Item $tmp -Recurse -Force
$zip = "$Out\LunarisClient-$Version-windows.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
[IO.Compression.ZipFile]::CreateFromDirectory($stage, $zip, [IO.Compression.CompressionLevel]::Optimal, $true)
$hash = (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
[IO.File]::WriteAllText("$zip.sha256", "$hash  $(Split-Path -Leaf $zip)`n")
"{0}  {1:N1} MB  sha256 {2}" -f (Split-Path -Leaf $zip), ((Get-Item $zip).Length / 1MB), $hash
