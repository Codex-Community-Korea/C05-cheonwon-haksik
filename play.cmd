@echo off
cd /d "%~dp0"
set "engine=%LOCALAPPDATA%\CheonwonGodot\Godot_v4.5.1-stable_win64.exe"
if not exist "%engine%" set "engine=godot.exe"
if not exist ".godot\imported\epilouge-15.png-*.ctex" "%engine%" --headless --editor --import --path .
start "" "%engine%" --path .