@echo off
cd /d "%~dp0"
set "engine=%LOCALAPPDATA%\CheonwonGodot\Godot_v4.5.1-stable_win64.exe"
if not exist "%engine%" set "engine=godot.exe"
if not exist ".godot\imported\GowunBatang-Bold.ttf-*.fontdata" goto import_assets
if not exist ".godot\imported\GowunDodum-Regular.ttf-*.fontdata" goto import_assets
if not exist ".godot\imported\male_gasp.wav-*.sample" goto import_assets
if not exist ".godot\imported\knock4.wav-*.sample" goto import_assets
if not exist ".godot\imported\game_start.mp3-*.mp3str" goto import_assets
if not exist ".godot\imported\theme.mp3-*.mp3str" goto import_assets
if exist ".godot\imported\cookie-01.png-*.ctex" if exist ".godot\imported\cookie-02.png-*.ctex" if exist ".godot\imported\cookie-03.png-*.ctex" goto run_game
:import_assets
"%engine%" --headless --editor --import --path .
:run_game
start "" "%engine%" --path . %*