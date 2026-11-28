# SelfDrive - Build Launcher Executable (PowerShell version)
$ErrorActionPreference = "Stop"

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host " SelfDrive - Build Launcher Executable (SelfDrive.exe)" -ForegroundColor White
Write-Host "======================================================================`n" -ForegroundColor Cyan

$LauncherDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectDir = Split-Path -Parent $LauncherDir

$cscPath = $null
$candidates = @(
    "C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe",
    "C:\Windows\Microsoft.NET\Framework\v4.0.30319\csc.exe"
)

foreach ($c in $candidates) {
    if (Test-Path $c) {
        $cscPath = $c
        break
    }
}

if (-not $cscPath) {
    $cmd = Get-Command csc -ErrorAction SilentlyContinue
    if ($cmd) { $cscPath = $cmd.Source }
}

if (-not $cscPath) {
    Write-Host "[ERROR] Microsoft C# compiler (csc.exe) not found." -ForegroundColor Red
    exit 1
}

Write-Host "[INFO] Using C# Compiler: $cscPath" -ForegroundColor Gray
Write-Host "[INFO] Compiling SelfDrive.cs with embedded manifest..." -ForegroundColor Gray

$outExe = "$LauncherDir\SelfDrive.exe"
$srcCs = "$LauncherDir\SelfDrive.cs"
$manifest = "$LauncherDir\app.manifest"

& $cscPath /target:exe /platform:anycpu /optimize+ /win32manifest:"$manifest" /out:"$outExe" "$srcCs"

if ($LASTEXITCODE -eq 0 -and (Test-Path $outExe)) {
    Write-Host "[SUCCESS] Built: $outExe" -ForegroundColor Green
    Copy-Item -Path $outExe -Destination "$ProjectDir\SelfDrive.exe" -Force
    Write-Host "[SUCCESS] Copied to project root: $ProjectDir\SelfDrive.exe" -ForegroundColor Green
    Write-Host "`nBuild completed successfully!" -ForegroundColor Cyan
} else {
    Write-Host "[ERROR] Compilation failed with exit code $LASTEXITCODE" -ForegroundColor Red
    exit 1
}
