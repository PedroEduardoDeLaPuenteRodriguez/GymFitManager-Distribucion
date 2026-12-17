; Instalador de GymFit Manager - Inno Setup 6
; Compilar: abrir este archivo en Inno Setup Compiler y pulsar Build > Compile (Ctrl+F9)
; Rutas relativas a este archivo. Requiere haber generado antes release\GymFitManager.exe

#define AppName      "GymFit Manager"
#define AppVersion   "1.0.0"
#define AppPublisher "Pedro Eduardo De La Puente Rodriguez"
#define AppExe       "GymFitManager.exe"

[Setup]
AppId={{C189F2FB-3383-48EF-B286-90DAD0DC3232}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
; Instala en Program Files y permite elegir la ruta (página de directorio visible)
DefaultDirName={autopf}\{#AppName}
DisableDirPage=no
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
; Página de licencia
LicenseFile=..\..\LICENSE.txt
; Salida
OutputDir=..\..\installer
OutputBaseFilename=GymFitManager-Setup-{#AppVersion}
SetupIconFile=..\..\assets\gymfit.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName}
; Aspecto y compresión
WizardStyle=modern
Compression=lzma2
SolidCompression=yes
; Program Files requiere permisos de administrador
PrivilegesRequired=admin
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"

[Tasks]
Name: "desktopicon"; Description: "Crear un acceso directo en el &escritorio"; GroupDescription: "Accesos directos:"; Flags: unchecked

[Files]
; Ejecutable, JAR (firmado) e icono
Source: "..\..\release\{#AppExe}";           DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\release\GymFitManager.jar";   DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\assets\gymfit.ico";           DestDir: "{app}"; Flags: ignoreversion
; Librerías de JavaFX
Source: "..\..\release\lib\*";               DestDir: "{app}\lib"; Flags: ignoreversion recursesubdirs createallsubdirs
; Licencia
Source: "..\..\LICENSE.txt";                 DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#AppName}";           Filename: "{app}\{#AppExe}"; IconFilename: "{app}\gymfit.ico"
Name: "{autodesktop}\{#AppName}";            Filename: "{app}\{#AppExe}"; IconFilename: "{app}\gymfit.ico"; Tasks: desktopicon
Name: "{autoprograms}\Desinstalar {#AppName}"; Filename: "{uninstallexe}"

[Run]
; Opción de ejecutar la aplicación al terminar
Filename: "{app}\{#AppExe}"; Description: "Ejecutar {#AppName}"; Flags: nowait postinstall skipifsilent
