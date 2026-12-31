#define AppName "Ironwake"
#define AppVersion "0.1.0"
#define AppPublisher "Ironwake"
#define BuildDir "..\dist\windows"

[Setup]
AppId={{D6E8F2D8-3A4C-4AE7-94AA-4C3F7D6B98A2}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
DefaultDirName={autopf}\Ironwake
DefaultGroupName=Ironwake
DisableProgramGroupPage=yes
OutputDir=..\dist\installer
OutputBaseFilename=IronwakeSetup
SetupIconFile={#BuildDir}\assets\icon.ico
UninstallDisplayIcon={app}\assets\icon.ico
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=lowest
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional shortcuts:"; Flags: unchecked

[Files]
Source: "{#BuildDir}\game.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#BuildDir}\game-2d.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#BuildDir}\SDL2.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#BuildDir}\wgpu_native.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#BuildDir}\assets\*"; DestDir: "{app}\assets"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#BuildDir}\shaders\*"; DestDir: "{app}\shaders"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Ironwake — 3D"; Filename: "{app}\game.exe"; IconFilename: "{app}\assets\icon.ico"
Name: "{group}\Ironwake — 2D"; Filename: "{app}\game-2d.exe"; IconFilename: "{app}\assets\icon.ico"
Name: "{autodesktop}\Ironwake"; Filename: "{app}\game.exe"; IconFilename: "{app}\assets\icon.ico"; Tasks: desktopicon

[Run]
Filename: "{app}\game.exe"; Description: "Launch Ironwake"; Flags: postinstall nowait skipifsilent
