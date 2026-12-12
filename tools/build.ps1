# Builds a playable Windows zip in builds/: Overskilled.exe + Overskilled.pck.
#   ./tools/build.ps1
# No export templates needed: the game data is exported as a .pck, and the stock
# Godot exe is shipped next to it under the same name. Godot loads an adjacent
# <exe-name>.pck at startup and runs it as the game.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$out = Join-Path $root 'builds\Overskilled'
$zip = Join-Path $root 'builds\Overskilled-windows.zip'

# The GUI exe (not _console) so players don't get a console window.
$console = & {
    if ($env:GODOT -and (Test-Path $env:GODOT)) { return $env:GODOT }
    $pkgs = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Packages'
    Get-ChildItem $pkgs -Directory -Filter 'GodotEngine.GodotEngine*' |
        ForEach-Object { Get-ChildItem $_.FullName -Recurse -Filter 'Godot_v4*_console.exe' } |
        Sort-Object Name -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $console) { throw 'Godot not found (see tools/godot.ps1).' }
$gui = $console -replace '_console\.exe$', '.exe'
if (-not (Test-Path $gui)) { throw "GUI Godot exe not found next to $console" }

if (Test-Path $out) { Remove-Item $out -Recurse -Force }
New-Item -ItemType Directory -Force $out | Out-Null

& (Join-Path $PSScriptRoot 'godot.ps1') --headless --path (Join-Path $root 'game') --export-pack 'Windows Desktop' (Join-Path $out 'Overskilled.pck')
if ($LASTEXITCODE -ne 0 -or -not (Test-Path (Join-Path $out 'Overskilled.pck'))) { throw 'Export failed.' }

Copy-Item $gui (Join-Path $out 'Overskilled.exe')
@"
Overskilled: early build
Run Overskilled.exe (keep Overskilled.pck next to it).
Windows may warn about an unrecognized app: More info > Run anyway.
Saves go to %APPDATA%\Godot\app_userdata\Overskilled.
"@ | Out-File (Join-Path $out 'README.txt') -Encoding utf8

if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path $out -DestinationPath $zip
"Built $zip ($([math]::Round((Get-Item $zip).Length / 1MB)) MB)"

# Lite zip (small enough for Discord): just the .pck and a launcher. The player
# downloads the matching Godot version and drops its exe in the folder.
$version = (& (Join-Path $PSScriptRoot 'godot.ps1') --version) -replace '\.stable.*$', ''   # e.g. 4.7.2
$lite = Join-Path $root 'builds\Overskilled-lite'
$liteZip = Join-Path $root 'builds\Overskilled-lite.zip'
if (Test-Path $lite) { Remove-Item $lite -Recurse -Force }
New-Item -ItemType Directory -Force $lite | Out-Null
Copy-Item (Join-Path $out 'Overskilled.pck') $lite
@"
@echo off
cd /d "%~dp0"
set GODOT=
for %%f in (Godot_v4*_win64.exe) do set GODOT=%%f
if "%GODOT%"=="" (
    echo Godot was not found in this folder.
    echo Download Godot $version for Windows ^(standard, not .NET^) from:
    echo   https://godotengine.org/download/archive/$version-stable/
    echo Unzip it and put Godot_v$version-stable_win64.exe next to this file, then run Play.bat again.
    pause
    exit /b 1
)
start "" "%GODOT%" --main-pack Overskilled.pck
"@ | Out-File (Join-Path $lite 'Play.bat') -Encoding ascii
@"
Overskilled: early build (lite)
1. Download Godot $version for Windows (standard, not .NET):
   https://godotengine.org/download/archive/$version-stable/
2. Unzip it and put Godot_v$version-stable_win64.exe in this folder.
3. Double-click Play.bat.
Saves go to %APPDATA%\Godot\app_userdata\Overskilled.
"@ | Out-File (Join-Path $lite 'README.txt') -Encoding utf8
if (Test-Path $liteZip) { Remove-Item $liteZip -Force }
Compress-Archive -Path $lite -DestinationPath $liteZip
"Built $liteZip ($([math]::Round((Get-Item $liteZip).Length / 1KB)) KB)"
