@echo off
setlocal
echo ======================================================================
echo  SelfDrive - Build Launcher Executable (SelfDrive.exe)
echo ======================================================================
echo.

set "SCRIPT_DIR=%~dp0"
set "CSC_PATH=C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe"

if not exist "%CSC_PATH%" set "CSC_PATH=C:\Windows\Microsoft.NET\Framework\v4.0.30319\csc.exe"
if not exist "%CSC_PATH%" (
    echo [ERROR] C# compiler csc.exe not found in Microsoft.NET Framework.
    exit /b 1
)

echo [INFO] Using C# Compiler: %CSC_PATH%
echo [INFO] Compiling SelfDrive.cs with embedded manifest...

"%CSC_PATH%" /target:exe /platform:anycpu /optimize+ /win32manifest:"%SCRIPT_DIR%app.manifest" /out:"%SCRIPT_DIR%SelfDrive.exe" "%SCRIPT_DIR%SelfDrive.cs"
if errorlevel 1 (
    echo [ERROR] Compilation failed.
    exit /b 1
)

echo [SUCCESS] Built: %SCRIPT_DIR%SelfDrive.exe
copy /y "%SCRIPT_DIR%SelfDrive.exe" "%SCRIPT_DIR%..\SelfDrive.exe" >nul
echo [SUCCESS] Copied to project root: %SCRIPT_DIR%..\SelfDrive.exe
echo.
echo Build completed successfully!
