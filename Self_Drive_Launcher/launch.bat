@echo off
setlocal
set "SCRIPT_DIR=%~dp0"
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%launcher.ps1"
if %ERRORLEVEL% neq 0 (
    echo.
    echo [Launcher stopped with error code %ERRORLEVEL%]
    pause
)
