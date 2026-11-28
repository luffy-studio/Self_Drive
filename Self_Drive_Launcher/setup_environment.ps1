# SelfDrive - Standalone Environment Setup Script
# Verifies/Installs Python 3.10 and creates the dedicated virtual environment with all required dependencies.

$ErrorActionPreference = "Stop"

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host " SelfDrive - Environment Setup & Dependency Installer" -ForegroundColor White
Write-Host "======================================================================`n" -ForegroundColor Cyan

$LauncherDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectDir = Split-Path -Parent $LauncherDir

if (-not (Test-Path "$ProjectDir\requirements.txt")) {
    if (Test-Path "$LauncherDir\requirements.txt") {
        $ProjectDir = $LauncherDir
        $LauncherDir = "$ProjectDir\Self_Drive_Launcher"
    }
}

Write-Host "[1/3] Checking for Python 3.10 runtime..." -ForegroundColor Yellow
$BasePython = $null

# Check py launcher
if (Get-Command py -ErrorAction SilentlyContinue) {
    $ver = & py -3.10 -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')" 2>$null
    if ($ver -eq "3.10") {
        $BasePython = "py -3.10"
        Write-Host "      Found Python 3.10 via 'py -3.10'." -ForegroundColor Green
    }
}

# Check standard python
if (-not $BasePython -and (Get-Command python -ErrorAction SilentlyContinue)) {
    $ver = & python -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')" 2>$null
    if ($ver -eq "3.10") {
        $BasePython = "python"
        Write-Host "      Found Python 3.10 on PATH." -ForegroundColor Green
    }
}

# Check standard directory locations
if (-not $BasePython) {
    $standardPaths = @(
        "$env:LOCALAPPDATA\Programs\Python\Python310\python.exe",
        "$env:ProgramFiles\Python310\python.exe"
    )
    foreach ($p in $standardPaths) {
        if (Test-Path $p) {
            $BasePython = "`"$p`""
            Write-Host "      Found Python 3.10 at $p." -ForegroundColor Green
            break
        }
    }
}

# Install if missing
if (-not $BasePython) {
    Write-Host "      Python 3.10 not found. Installing Python 3.10 automatically..." -ForegroundColor Cyan
    $installed = $false

    if (Get-Command winget -ErrorAction SilentlyContinue) {
        Write-Host "      Installing via winget..." -ForegroundColor Gray
        try {
            & winget install --id Python.Python.3.10 --exact --silent --accept-source-agreements --accept-package-agreements
            if ($LASTEXITCODE -eq 0) { $installed = $true }
        } catch { }
    }

    if (-not $installed) {
        Write-Host "      Downloading official Python 3.10.11 installer..." -ForegroundColor Gray
        $url = "https://www.python.org/ftp/python/3.10.11/python-3.10.11-amd64.exe"
        $installer = "$env:TEMP\python-3.10.11-amd64.exe"
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $url -OutFile $installer -UseBasicParsing

        Write-Host "      Running per-user silent installation..." -ForegroundColor Gray
        $p = Start-Process -FilePath $installer -ArgumentList "/quiet InstallAllUsers=0 PrependPath=1 Include_pip=1 SimpleInstall=1" -Wait -PassThru
        if ($p.ExitCode -eq 0) { $installed = $true }
    }

    $localPy = "$env:LOCALAPPDATA\Programs\Python\Python310\python.exe"
    if (Test-Path $localPy) {
        $BasePython = "`"$localPy`""
        Write-Host "      Python 3.10 installed successfully." -ForegroundColor Green
    } else {
        Write-Host "      [ERROR] Could not install Python 3.10 automatically." -ForegroundColor Red
        exit 1
    }
}

Write-Host "`n[2/3] Setting up virtual environment..." -ForegroundColor Yellow
$TargetVenv = "$LauncherDir\env"
if (-not (Test-Path "$TargetVenv\Scripts\python.exe")) {
    Write-Host "      Creating venv at $TargetVenv..." -ForegroundColor Gray
    if ($BasePython -eq "py -3.10") {
        & py -3.10 -m venv $TargetVenv
    } else {
        Invoke-Expression "& $BasePython -m venv `"$TargetVenv`""
    }
}
$VenvPython = "$TargetVenv\Scripts\python.exe"
Write-Host "      Virtual environment ready." -ForegroundColor Green

Write-Host "`n[3/3] Installing and verifying required dependencies..." -ForegroundColor Yellow
$reqFile = "$ProjectDir\requirements.txt"
if (Test-Path $reqFile) {
    Write-Host "      Upgrading pip and installing packages from requirements.txt..." -ForegroundColor Gray
    & $VenvPython -m pip install --upgrade pip --quiet
    & $VenvPython -m pip install -r $reqFile
}

$checkScript = "import tensorflow, keras, flask, socketio, eventlet, cv2, PIL; print('DEPS_OK')"
$res = & $VenvPython -c $checkScript 2>&1
if ($res -like "*DEPS_OK*") {
    Write-Host "      [SUCCESS] All dependencies are verified and operational!" -ForegroundColor Green
} else {
    Write-Host "      [ERROR] Verification failed: $res" -ForegroundColor Red
    exit 1
}

Write-Host "`nSetup complete! You can now launch SelfDrive using SelfDrive.exe.`n" -ForegroundColor Cyan
