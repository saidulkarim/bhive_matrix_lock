#define MyAppName "bHiVE Matrix Lock"
#define MyAppVersion "0.0.1"
#define MyAppPublisher "bHiVE"
#define MyAppExeName "bhive_matrix_lock.exe"

[Setup]
AppId=com.bhive.matrix_lock
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}

DefaultDirName={localappdata}\Programs\bHiVE\MatrixLock
DefaultGroupName={#MyAppName}

OutputDir=..\dist
OutputBaseFilename=bHiVE_Matrix_Lock_Setup

Compression=lzma2
SolidCompression=yes
WizardStyle=modern

PrivilegesRequired=lowest

ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

UninstallDisplayIcon={app}\{#MyAppExeName}

CloseApplications=yes
RestartApplications=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional shortcuts:"

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"

Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "Launch bHiVE Matrix Lock"; Flags: nowait postinstall skipifsilent
