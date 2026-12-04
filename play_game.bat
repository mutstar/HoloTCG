@echo off
set "GODOT_DIR=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe"
set "GODOT=%GODOT_DIR%\Godot_v4.7.2-stable_win64.exe"
set "GODOT_CON=%GODOT_DIR%\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%GODOT%" (
  echo Godot 4.7.2 not found at %GODOT%
  pause
  exit /b 1
)
if exist "%GODOT_CON%" (
  "%GODOT_CON%" --headless --path "%~dp0." --import >nul 2>&1
)
start "" "%GODOT%" --path "%~dp0."
