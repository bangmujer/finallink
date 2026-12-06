; FinalLink Windows installer (Inno Setup 6).
; Dibangun di CI: iscc windows/installer.iss
; Hasil: windows/installer-out/FinalLink-Windows-Setup.exe
; Versi disuntik CI dari pubspec.yaml (job build-windows);
; nilai di bawah ini hanya fallback untuk build lokal.

#define MyAppName "FinalLink"
#define MyAppVersion "1.3.0"
#define MyAppPublisher "Bang Mujer"
#define MyAppExeName "FinalLink.exe"

[Setup]
AppId={{2C962367-938B-4F20-8549-3EF2700DC7BD}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
OutputDir={#SourcePath}\installer-out
OutputBaseFilename=FinalLink-Windows-Setup
Compression=lzma
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent
