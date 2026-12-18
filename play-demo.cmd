@echo off
setlocal
set "GODOT_DEMO=%~dp0.tools\godot\4.8-stable\Godot_v4.8-stable_win64.exe"
if exist "%GODOT_DEMO%" (
    "%GODOT_DEMO%" --path "%~dp0." %*
    exit /b
)
echo Godot 4.8 could not be found in .tools\godot\4.8-stable.
pause
exit /b 1
