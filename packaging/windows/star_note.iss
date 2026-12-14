; Star Note (觀星手帖) — Windows x64 Inno Setup 6 Installer Script
;
; Build the Flutter Windows release bundle first:
;   flutter build windows --release
; Verify the release bundle before packaging:
;   tool\.venv\Scripts\python tool\packaging\verify_windows_release.py --smoke-test
; Compile this installer with Inno Setup 6:
;   iscc packaging\windows\star_note.iss
;
; Optional overrides on the command line:
;   iscc /DAppVersion=1.0.0 /DAppVersionBuild=1.0.0.1 packaging\windows\star_note.iss
;   iscc /DVcRedistDir="C:\path\to\vc_redist_dlls" packaging\windows\star_note.iss
;
; Version sync:
;   Keep AppVersion and AppVersionBuild in sync with pubspec.yaml (`version:`)
;   and lib/core/update/app_version.dart (`AppVersion.currentRaw`).
;   Verified automatically by test/packaging/windows_packaging_test.dart.
;
; Code signing:
;   Star Note v1.0 does not bundle or commit any signing certificate or key.
;   See docs/RELEASE_WINDOWS.md section 6 for SmartScreen guidance and optional
;   signing with an external signtool step.

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif

#ifndef AppVersionBuild
  #define AppVersionBuild "1.0.0.1"
#endif

#ifndef ReleaseDir
  #define ReleaseDir "..\..\build\windows\x64\runner\Release"
#endif

#ifndef OutputDir
  #define OutputDir "..\..\build\windows\installer"
#endif

#define MyAppName "Star Note"
#define MyAppPublisher "Star Note"
#define MyAppExeName "star_note.exe"

[Setup]
; Stable GUID so upgrades replace the previous installation cleanly.
AppId={{B4E7C2A1-8F3D-4E5B-9A12-6D3F8E4C1B20}}
AppName={#MyAppName}
AppVersion={#AppVersion}
AppVerName={#MyAppName} {#AppVersion}
AppPublisher={#MyAppPublisher}
VersionInfoVersion={#AppVersionBuild}
VersionInfoProductName={#MyAppName}
VersionInfoProductVersion={#AppVersion}
VersionInfoDescription={#MyAppName} Windows Installer
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
; Default to per-user installation (no UAC elevation required), while allowing
; the user to choose all-users installation if desired.
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; Flutter Windows requires Windows 10 version 1809 (build 17763) or later.
MinVersion=10.0.17763
OutputDir={#OutputDir}
OutputBaseFilename=StarNote-{#AppVersion}-windows-x64-setup
SetupIconFile=..\..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#MyAppExeName}
UninstallDisplayName={#MyAppName}
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
#if FileExists(AddBackslash(CompilerPath) + "Languages\ChineseTraditional.isl")
Name: "chinesetraditional"; MessagesFile: "compiler:Languages\ChineseTraditional.isl"
#endif

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
; Explicitly list required runtime binaries so compilation fails immediately if
; the release build is incomplete.
Source: "{#ReleaseDir}\{#MyAppExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#ReleaseDir}\flutter_windows.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#ReleaseDir}\sn_astro.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#ReleaseDir}\sqlite3.dll"; DestDir: "{app}"; Flags: ignoreversion
; Bundle any additional plugin or runtime DLLs produced in ReleaseDir.
Source: "{#ReleaseDir}\*.dll"; Excludes: "flutter_windows.dll,sn_astro.dll,sqlite3.dll"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist
Source: "{#ReleaseDir}\data\app.so"; DestDir: "{app}\data"; Flags: ignoreversion
Source: "{#ReleaseDir}\data\icudtl.dat"; DestDir: "{app}\data"; Flags: ignoreversion
; Full Flutter assets tree (catalog.sqlite, skyglow.bin, target_notes.json,
; timezones.bin, tutorials, fonts, manifests).
Source: "{#ReleaseDir}\data\flutter_assets\*"; DestDir: "{app}\data\flutter_assets"; Flags: ignoreversion recursesubdirs createallsubdirs

#ifdef VcRedistDir
; Optional app-local Visual C++ 2015-2022 runtime DLLs for clean Windows PCs.
Source: "{#VcRedistDir}\msvcp140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#VcRedistDir}\vcruntime140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#VcRedistDir}\vcruntime140_1.dll"; DestDir: "{app}"; Flags: ignoreversion
#endif

[Icons]
Name: "{autoprograms}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent

; Note: Uninstalling Star Note intentionally preserves user data under
; %APPDATA%\io.starnote\Star Note (sites, equipment, display preferences,
; safety acknowledgements) so upgrades and reinstalls never lose user data.
