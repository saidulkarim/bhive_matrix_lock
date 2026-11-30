$ErrorActionPreference = "Stop"

Set-Location $PSScriptRoot

Clear-Host

Write-Host "========================================" -ForegroundColor Green
Write-Host "       bHiVE Matrix Lock Builder" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green

# Application configuration
$AppName = "bHiVE Matrix Lock"
$AppExe = "bhive_matrix_lock.exe"
$AppPublisher = "bHiVE"
$AppId = "com.bhive.matrix_lock"

# Read version automatically from pubspec.yaml
$VersionLine = Get-Content ".\pubspec.yaml" |
    Where-Object { $_ -match '^version:\s*' } |
    Select-Object -First 1

$AppVersion = (($VersionLine -replace '^version:\s*', '') -split '\+')[0].Trim()

# Inno Setup compiler
$InnoSetup = "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"

if (!(Test-Path $InnoSetup)) {
    throw "Inno Setup compiler not found."
}

# Stop running application
Write-Host "`nStopping running application..." -ForegroundColor Cyan

Get-Process bhive_matrix_lock -ErrorAction SilentlyContinue |
    Stop-Process -Force

# Format source code
Write-Host "`nFormatting source code..." -ForegroundColor Cyan

dart format .

if ($LASTEXITCODE -ne 0) {
    throw "Dart formatting failed."
}

# Install dependencies
Write-Host "`nInstalling dependencies..." -ForegroundColor Cyan

flutter pub get

if ($LASTEXITCODE -ne 0) {
    throw "Dependency installation failed."
}

# Analyze source code
Write-Host "`nAnalyzing source code..." -ForegroundColor Cyan

flutter analyze

if ($LASTEXITCODE -ne 0) {
    throw "Flutter analysis failed."
}

# Build Windows release
Write-Host "`nBuilding Windows release..." -ForegroundColor Cyan

flutter build windows --release

if ($LASTEXITCODE -ne 0) {
    throw "Windows build failed."
}

# Create required directories
New-Item -ItemType Directory -Force -Path ".\installer" | Out-Null
New-Item -ItemType Directory -Force -Path ".\dist" | Out-Null

# Generate Inno Setup configuration
Write-Host "`nGenerating installer configuration..." -ForegroundColor Cyan

$SetupContent = @"
#define MyAppName "$AppName"
#define MyAppVersion "$AppVersion"
#define MyAppPublisher "$AppPublisher"
#define MyAppExeName "$AppExe"

[Setup]
AppId=$AppId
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
"@

Set-Content `
    -Path ".\installer\setup.iss" `
    -Value $SetupContent `
    -Encoding UTF8

# Compile installer
Write-Host "`nCompiling installer..." -ForegroundColor Cyan

& $InnoSetup "$PSScriptRoot\installer\setup.iss"

if ($LASTEXITCODE -ne 0) {
    throw "Installer compilation failed."
}

# Verify output
$InstallerExe = Join-Path $PSScriptRoot `
    "dist\bHiVE_Matrix_Lock_Setup.exe"

if (!(Test-Path $InstallerExe)) {
    throw "Installer EXE was not generated."
}

# Build completed
Write-Host "`n========================================" -ForegroundColor Green
Write-Host "     BUILD COMPLETED SUCCESSFULLY" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green

Write-Host "`nApplication : $AppName" -ForegroundColor Cyan
Write-Host "Version     : $AppVersion" -ForegroundColor Cyan
Write-Host "Installer   : $InstallerExe" -ForegroundColor Yellow

# Open output directory
explorer.exe "$PSScriptRoot\dist"