#define MyAppVersion "1.1.0"
[Setup]
AppId={{A3B4E7D2-6C89-4A21-9D51-5E0A9B4C22F1}
AppName=NOVA CLOUD GAMING
AppVersion={#MyAppVersion}
AppPublisher=NOVA
DefaultDirName={autopf}\NOVA CLOUD GAMING
DefaultGroupName=NOVA CLOUD GAMING
ArchitecturesInstallIn64BitMode=x64
OutputDir=..\..
OutputBaseFilename=NOVA-CLOUD-GAMING-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayIcon={app}\NOVA Cloud Gaming.exe

[Files]
Source: "..\..\dist\windows\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\NOVA CLOUD GAMING"; Filename: "{app}\NOVA Cloud Gaming.exe"
Name: "{autodesktop}\NOVA CLOUD GAMING"; Filename: "{app}\NOVA Cloud Gaming.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional icons:"
