; Inno Setup 6 script for MaterialSIP (Windows x64)
; Build with: powershell -ExecutionPolicy Bypass -File scripts\build_installer.ps1

#ifndef MyAppVersion
  #define MyAppVersion "1.0.0"
#endif

#define MyAppName "MaterialSIP"
#define MyAppPublisher "Gazyava Technologies LTD"
#define MyAppURL "https://github.com/Gazyava-Technologies-LTD/MaterialSIP"
#define MyAppExeName "materialsip.exe"

[Setup]
AppId={{9F4C2E71-6B38-4D15-9A82-3E7C5D1B4F20}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}/issues
AppUpdatesURL={#MyAppURL}/releases
DefaultDirName={autopf}\MaterialSIP
DefaultGroupName={#MyAppName}
AllowNoIcons=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=..\..\dist
OutputBaseFilename=MaterialSIP-Setup-Windows-x64
SetupIconFile=..\..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#MyAppExeName}
UninstallDisplayName={#MyAppName}
WizardStyle=modern dynamic
WizardImageFile=wizard_sidebar.bmp
WizardImageFileDynamicDark=wizard_sidebar.bmp
WizardSmallImageFile=wizard_small.png
WizardSmallImageFileDynamicDark=wizard_small.png
WizardImageStretch=yes
Compression=lzma2/ultra64
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
CloseApplications=yes
CloseApplicationsFilter={#MyAppExeName}
RestartApplications=no
DisableWelcomePage=no
ShowLanguageDialog=auto

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[CustomMessages]
russian.ProtocolTask=Ассоциировать ссылки sip:, sips: и tel: с MaterialSIP
english.ProtocolTask=Associate sip:, sips:, and tel: links with MaterialSIP
russian.AutostartTask=Запускать MaterialSIP автоматически при входе в систему
english.AutostartTask=Launch MaterialSIP automatically at startup
russian.IntegrationGroup=Интеграция с Windows:
english.IntegrationGroup=Windows integration:
russian.LaunchAfterInstall=Запустить MaterialSIP
english.LaunchAfterInstall=Launch MaterialSIP
russian.AppRunningUninstall=MaterialSIP сейчас запущен (возможно, свёрнут в системный трей).%n%nНажмите «ОК», чтобы закрыть приложение и полностью удалить его, или «Отмена» для выхода.
english.AppRunningUninstall=MaterialSIP is currently running (it may be minimized to the system tray).%n%nClick OK to close it and remove the application completely, or Cancel to abort.
russian.AppRunningInstall=MaterialSIP сейчас запущен (возможно, свёрнут в системный трей).%n%nНажмите «ОК», чтобы закрыть приложение и продолжить установку, или «Отмена» для выхода.
english.AppRunningInstall=MaterialSIP is currently running (it may be minimized to the system tray).%n%nClick OK to close it and continue installation, or Cancel to abort.
russian.AppCloseFailed=Не удалось закрыть запущенный процесс MaterialSIP. Закройте его вручную (через трей или Диспетчер задач) и повторите попытку.
english.AppCloseFailed=Failed to close the running MaterialSIP process. Please close it manually (from the system tray or Task Manager) and try again.

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "protocol"; Description: "{cm:ProtocolTask}"; GroupDescription: "{cm:IntegrationGroup}"
Name: "autostart"; Description: "{cm:AutostartTask}"; GroupDescription: "{cm:IntegrationGroup}"; Flags: unchecked

[Files]
Source: "..\..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Registry]
; sip:, sips:, tel: URI scheme handlers
Root: HKA; Subkey: "Software\Classes\sip"; ValueType: string; ValueData: "URL:SIP Protocol"; Flags: uninsdeletekey; Tasks: protocol
Root: HKA; Subkey: "Software\Classes\sip"; ValueType: string; ValueName: "URL Protocol"; ValueData: ""; Tasks: protocol
Root: HKA; Subkey: "Software\Classes\sip\DefaultIcon"; ValueType: string; ValueData: """{app}\{#MyAppExeName}"",0"; Tasks: protocol
Root: HKA; Subkey: "Software\Classes\sip\shell\open\command"; ValueType: string; ValueData: """{app}\{#MyAppExeName}"" ""%1"""; Tasks: protocol

Root: HKA; Subkey: "Software\Classes\sips"; ValueType: string; ValueData: "URL:SIPS Protocol"; Flags: uninsdeletekey; Tasks: protocol
Root: HKA; Subkey: "Software\Classes\sips"; ValueType: string; ValueName: "URL Protocol"; ValueData: ""; Tasks: protocol
Root: HKA; Subkey: "Software\Classes\sips\DefaultIcon"; ValueType: string; ValueData: """{app}\{#MyAppExeName}"",0"; Tasks: protocol
Root: HKA; Subkey: "Software\Classes\sips\shell\open\command"; ValueType: string; ValueData: """{app}\{#MyAppExeName}"" ""%1"""; Tasks: protocol

Root: HKA; Subkey: "Software\Classes\tel"; ValueType: string; ValueData: "URL:TEL Protocol"; Flags: uninsdeletekey; Tasks: protocol
Root: HKA; Subkey: "Software\Classes\tel"; ValueType: string; ValueName: "URL Protocol"; ValueData: ""; Tasks: protocol
Root: HKA; Subkey: "Software\Classes\tel\DefaultIcon"; ValueType: string; ValueData: """{app}\{#MyAppExeName}"",0"; Tasks: protocol
Root: HKA; Subkey: "Software\Classes\tel\shell\open\command"; ValueType: string; ValueData: """{app}\{#MyAppExeName}"" ""%1"""; Tasks: protocol

; Optional autostart on Windows sign-in
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "MaterialSIP"; ValueData: """{app}\{#MyAppExeName}"""; Flags: uninsdeletevalue; Tasks: autostart

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchAfterInstall}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
Type: filesandordirs; Name: "{app}"

[Code]
function IsAppRunning(): Boolean;
var
  ResultCode: Integer;
begin
  Result := False;
  if Exec(
    ExpandConstant('{cmd}'),
    '/C tasklist /FI "IMAGENAME eq {#MyAppExeName}" /NH | find /I "{#MyAppExeName}" > nul',
    '',
    SW_HIDE,
    ewWaitUntilTerminated,
    ResultCode
  ) then
    Result := (ResultCode = 0);
end;

function CloseRunningApp(): Boolean;
var
  ResultCode, Attempts: Integer;
begin
  Exec(
    ExpandConstant('{sys}\taskkill.exe'),
    '/F /T /IM {#MyAppExeName}',
    '',
    SW_HIDE,
    ewWaitUntilTerminated,
    ResultCode
  );
  Attempts := 0;
  while IsAppRunning() and (Attempts < 30) do
  begin
    Sleep(200);
    Attempts := Attempts + 1;
  end;
  // Let Windows release file handles on DLLs after process termination.
  Sleep(500);
  Result := not IsAppRunning();
end;

function InitializeUninstall(): Boolean;
begin
  Result := True;
  if IsAppRunning() then
  begin
    if not UninstallSilent() then
    begin
      if MsgBox(CustomMessage('AppRunningUninstall'), mbConfirmation, MB_OKCANCEL) <> IDOK then
      begin
        Result := False;
        Exit;
      end;
    end;
    if not CloseRunningApp() then
    begin
      if not UninstallSilent() then
        MsgBox(CustomMessage('AppCloseFailed'), mbError, MB_OK);
      Result := False;
      Exit;
    end;
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  AppDir: String;
begin
  if CurUninstallStep = usUninstall then
  begin
    if IsAppRunning() then
      CloseRunningApp();
  end
  else if CurUninstallStep = usPostUninstall then
  begin
    AppDir := ExpandConstant('{app}');
    if DirExists(AppDir) then
      DelTree(AppDir, True, True, True);
  end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  Result := '';
  if IsAppRunning() then
  begin
    if not WizardSilent() then
    begin
      if MsgBox(CustomMessage('AppRunningInstall'), mbConfirmation, MB_OKCANCEL) <> IDOK then
      begin
        Result := CustomMessage('AppRunningInstall');
        Exit;
      end;
    end;
    if not CloseRunningApp() then
    begin
      Result := CustomMessage('AppCloseFailed');
      Exit;
    end;
  end;
end;
