; Inno Setup script for Mizan (Windows x64).
;
; 1. flutter build windows --release
; 2. Open this file in Inno Setup 6 and press Compile (or: iscc installer\mizan.iss)
; The installer is written to installer\Output\MizanSetup-<version>.exe

#define AppName "Mizan"
#define AppVersion "1.0.0"
#define AppPublisher "Mizan"
#define AppExe "mizan.exe"
#define BuildDir "..\build\windows\x64\runner\Release"

[Setup]
; Keep this AppId the same for every release so upgrades replace the old version.
AppId={{6A1F3C52-9B7E-4E0A-8F2D-4C1B7E9A2D31}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
OutputDir=Output
OutputBaseFilename=MizanSetup-{#AppVersion}
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExe}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=admin
; Shop data (database, license, backups) lives in the user's AppData and Documents, not here,
; so uninstalling or upgrading never deletes sales data.

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "arabic"; MessagesFile: "compiler:Languages\Arabic.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#BuildDir}\{#AppExe}"; DestDir: "{app}"; Flags: ignoreversion
; All DLLs, including the Visual C++ runtime that the CMake build copies next to the exe.
Source: "{#BuildDir}\*.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#BuildDir}\data\*"; DestDir: "{app}\data"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{group}\{cm:UninstallProgram,{#AppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
