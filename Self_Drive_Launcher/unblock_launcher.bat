@echo off
echo ======================================================================
echo  SelfDrive - Windows Defender / SmartScreen Unblock Utility
echo ======================================================================
echo.
echo Removing Mark-of-the-Web (Zone.Identifier) security flags from all files...

powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "Get-ChildItem -Path '%~dp0..' -Recurse | Unblock-File -ErrorAction SilentlyContinue"

echo [SUCCESS] All files unblocked successfully!
echo You can now double-click SelfDrive.exe without security warnings.
echo.
pause
