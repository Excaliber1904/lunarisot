; The Lunaris Client's Setup (client launch chat, 2026-10-04; brief E; owner D74; deploy/CLIENT-LAUNCH-RESEARCH.md 5.1).
; Built by deploy\ltc\installer\make-installer.ps1, which passes the defines below. Per user, no administrator: the
; client goes to %LOCALAPPDATA%\Programs\LunarisOT and updates itself there (an install by an administrator would leave
; files the player's own client cannot replace). The settings, hotkeys, minimap and screenshots live elsewhere
; (%APPDATA%\lunarisot) and stay unless the player asks to delete them when uninstalling. Signing comes with D72 (the
; SignTool lines stay off until the owner's Microsoft Artifact Signing account exists).
;   /DSourceDir=<client folder>  /DAppVersion=<text>  /DOutputDir=<folder>  [/DTest] (a test Setup: its own name, id
;   and folder, so it never touches a real install)

#ifndef SourceDir
  #error SourceDir is required (make-installer.ps1)
#endif
#ifndef AppVersion
  #define AppVersion "0"
#endif
#ifndef OutputDir
  #define OutputDir "."
#endif
; (the client's own settings folder under %APPDATA%\lunarisot: its g_app.setCompactName)
#ifndef SettingsName
  #error SettingsName is required (make-installer.ps1)
#endif

#ifdef Test
  #define AppName "LunarisOT Test"
  #define AppIdGuid "{{A5B82093-C15F-4E90-8CE8-1932B2241CD5}"
  #define AppFolder "LunarisOT-Test"
  #define SetupName "LunarisOT-Test-Setup"
#else
  #define AppName "LunarisOT"
  #define AppIdGuid "{{A276DA23-F92D-4E2A-93DB-D11723765D52}"
  #define AppFolder "LunarisOT"
  #define SetupName "LunarisOT-Setup"
#endif

[Setup]
; (the id never changes: it is how Windows knows a later Setup is the same program)
AppId={#AppIdGuid}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName}
AppPublisher=LunarisOT
AppPublisherURL=https://lunarisot.com
AppSupportURL=https://lunarisot.com/support
DefaultDirName={autopf}\{#AppFolder}
DisableDirPage=yes
DisableProgramGroupPage=yes
DefaultGroupName={#AppName}
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir={#OutputDir}
OutputBaseFilename={#SetupName}
SetupIconFile=lunarisot.ico
UninstallDisplayIcon={app}\LunarisClient.exe
UninstallDisplayName={#AppName}
WizardStyle=modern
Compression=lzma2/max
SolidCompression=yes
; (a client still open at the login screen is closed for the update; one in the game asks the player to log out)
CloseApplications=yes
RestartApplications=no
SetupLogging=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Messages]
english.WelcomeLabel2=This installs the Lunaris Client, LunarisOT's own game client, on your computer.%n%nIt updates itself from then on, and your settings stay when you install it again.

[Tasks]
Name: "desktopicon"; Description: "Put a LunarisOT shortcut on the desktop"; GroupDescription: "Shortcuts:"

[InstallDelete]
; (OTClient loads every module folder it finds: an older Setup's or update's leftovers must not stay)
Type: filesandordirs; Name: "{app}\modules"
Type: filesandordirs; Name: "{app}\mods"
; (the minimap's map files: the client takes the first file it finds by name for each part of the map, so an older
; copy's files, CipSoft's or ours, must not stay beside this Setup's; client chat 2, 2026-10-07)
Type: files; Name: "{app}\data\things\1511\minimap-*.bmp.lzma"
; (the updater's state of the copy installed before: this Setup brings its own baseline, the files it holds; an update
; cut short there must not be finished over them; security review, 2026-10-04)
Type: filesandordirs; Name: "{app}\.lunaris-update\staging"
Type: filesandordirs; Name: "{app}\.lunaris-update\rollback"
Type: filesandordirs; Name: "{app}\.lunaris-update\lists"
Type: files; Name: "{app}\.lunaris-update\journal.lua"
Type: files; Name: "{app}\.lunaris-update\check.lock"
Type: files; Name: "{app}\.lunaris-update\restart.lua"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
; (the working folder is the client's: OTClient looks for its init.lua there first)
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\LunarisClient.exe"; WorkingDir: "{app}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\LunarisClient.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\LunarisClient.exe"; WorkingDir: "{app}"; Description: "Start LunarisOT"; Flags: postinstall nowait skipifsilent

[UninstallDelete]
; (what the client writes beside itself: its log, the updater's folders, the crash files of a crash before its settings
; were set up, and an exe a restart left behind)
Type: files; Name: "{app}\*.log"
Type: filesandordirs; Name: "{app}\.lunaris-update"
Type: filesandordirs; Name: "{app}\crashes"
Type: files; Name: "{app}\LunarisClient-*.exe"
Type: dirifempty; Name: "{app}"

[Code]
// Setup started "as administrator" while Windows' UAC is on: the files would belong to the administrators and the
// player's own client, started normally, could not update them, so it asks for a normal start (with UAC off every
// program runs that way, the client too: nothing to fear)
function InitializeSetup(): Boolean;
var
  Lua: Cardinal;
begin
  Result := True;
  if IsAdmin() and RegQueryDWordValue(HKLM, 'Software\Microsoft\Windows\CurrentVersion\Policies\System', 'EnableLUA', Lua) and (Lua = 1) then
  begin
    SuppressibleMsgBox('Please start Setup normally, not as administrator: the Lunaris Client installs for you alone and updates itself in your own folder.', mbInformation, MB_OK, IDOK);
    Result := False;
  end;
end;

// uninstalling: the settings, hotkeys, minimap and screenshots stay unless the player says to delete them (No first;
// a silent uninstall answers No)
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Settings: String;
begin
  if CurUninstallStep = usPostUninstall then
  begin
    Settings := ExpandConstant('{userappdata}\lunarisot\{#SettingsName}');
    if DirExists(Settings) then
      if SuppressibleMsgBox('Also delete your LunarisOT settings, hotkeys, minimap and screenshots?' + #13#10 + '(They stay for a later install if you answer No.)', mbConfirmation, MB_YESNO or MB_DEFBUTTON2, IDNO) = IDYES then
        DelTree(Settings, True, True, True);
  end;
end;
