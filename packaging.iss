; V-Synth Studio 安装器（Inno Setup 6）。
;
; AppId 是产品身份：改动会让 Inno 当成另一个产品，升级与卸载记录随之分裂。
; 安装在用户目录：更新器不需要提权就能静默替换，可写数据另存在 %LOCALAPPDATA%\V-Synth-Studio。

#define AppName "V-Synth Studio"
#define AppExe "V-Synth-Studio.exe"

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "dist\V-Synth-Studio-" + AppVersion + "-windows-x64"
#endif
#ifndef OutputDir
  #define OutputDir "dist"
#endif

[Setup]
AppId=QingMu39.VSynthStudio
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=QingMu39
AppPublisherURL=https://github.com/QingMu39-Gao/V-Synth-Studio
DefaultDirName={localappdata}\Programs\V-Synth-Studio
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputDir={#OutputDir}
OutputBaseFilename=V-Synth-Studio-{#AppVersion}-windows-x64-setup
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
SetupIconFile=assets\icon.ico
LicenseFile=LICENSE
UninstallDisplayIcon={app}\{#AppExe}
Compression=lzma2
SolidCompression=yes
CloseApplications=yes
RestartApplications=no
#ifdef SIGN
SignTool=vss
SignedUninstaller=yes
#endif

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
