# SelfDrive - Unified Launcher Script
# Strictly preserves all original project code and files.

$ErrorActionPreference = "Continue"

function Write-Header {
    param([string]$text)
    Write-Host "`n======================================================================" -ForegroundColor Cyan
    Write-Host " $text" -ForegroundColor White
    Write-Host "======================================================================`n" -ForegroundColor Cyan
}

function Write-Step {
    param([string]$step, [string]$msg)
    Write-Host "[$step] " -ForegroundColor Yellow -NoNewline
    Write-Host "$msg" -ForegroundColor White
}

function Write-Success {
    param([string]$msg)
    Write-Host "      [OK] $msg" -ForegroundColor Green
}

function Write-Info {
    param([string]$msg)
    Write-Host "      [INFO] $msg" -ForegroundColor Gray
}

function Write-Err {
    param([string]$msg)
    Write-Host "      [ERROR] $msg" -ForegroundColor Red
}

try {
    Write-Header "SELF-DRIVING CAR - ONE-CLICK AUTONOMOUS LAUNCHER"

    # 1. Resolve Project Root
    $LauncherDir = Split-Path -Parent $MyInvocation.MyCommand.Path
    $ProjectDir = Split-Path -Parent $LauncherDir

    if (-not (Test-Path "$ProjectDir\drive.py")) {
        if (Test-Path "$LauncherDir\drive.py") {
            $ProjectDir = $LauncherDir
            $LauncherDir = "$ProjectDir\Self_Drive_Launcher"
        } else {
            Write-Err "Could not locate project root containing drive.py."
            Read-Host "Press Enter to exit..."
            exit 1
        }
    }

    Set-Location $ProjectDir
    Write-Info "Project Directory: $ProjectDir"

    # ====================================================================
    # STEP 0: Check Microsoft Visual C++ Redistributable (Required by TF)
    # ====================================================================
    $vcRuntime = "$env:WINDIR\System32\vcruntime140.dll"
    if (-not (Test-Path $vcRuntime)) {
        Write-Step "0/5" "Installing Microsoft Visual C++ Runtime (Required for TensorFlow)..."
        try {
            $vcUrl = "https://aka.ms/vs/17/release/vc_redist.x64.exe"
            $vcInstaller = "$env:TEMP\vc_redist.x64.exe"
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            Invoke-WebRequest -Uri $vcUrl -OutFile $vcInstaller -UseBasicParsing
            Start-Process -FilePath $vcInstaller -ArgumentList "/install /quiet /norestart" -Wait
            Write-Success "Visual C++ Runtime installed."
        } catch {
            Write-Info "Could not auto-install VC++ runtime. If TensorFlow errors, please install vc_redist.x64.exe."
        }
    }

    # ====================================================================
    # STEP 1: Check & Setup Compatible Python Runtime (Python 3.10)
    # ====================================================================
    Write-Step "1/5" "Checking Python runtime..."

    $VenvPython = $null

    # Only test venvs if they are valid on THIS system (not copied from another username)
    $CandidateVenvs = @(
        "$LauncherDir\env\Scripts\python.exe",
        "$ProjectDir\.venv10\Scripts\python.exe"
    )

    foreach ($cand in $CandidateVenvs) {
        if (Test-Path $cand) {
            $testVer = & $cand -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')" 2>$null
            if ($LASTEXITCODE -eq 0 -and $testVer -eq "3.10") {
                $VenvPython = $cand
                Write-Success "Found existing compatible virtual environment: $cand"
                break
            }
        }
    }

    if (-not $VenvPython) {
        Write-Info "Searching for installed Python 3.10 runtime on this PC..."
        $BasePythonPath = $null

        # 1. Check py launcher
        if (Get-Command py -ErrorAction SilentlyContinue) {
            $pyVer = & py -3.10 -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')" 2>$null
            if ($LASTEXITCODE -eq 0 -and $pyVer -eq "3.10") {
                $BasePythonPath = "py -3.10"
                Write-Success "Found Python 3.10 via 'py -3.10'"
            }
        }

        # 2. Check standard python command
        if (-not $BasePythonPath -and (Get-Command python -ErrorAction SilentlyContinue)) {
            $pyVer = & python -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')" 2>$null
            if ($LASTEXITCODE -eq 0 -and $pyVer -eq "3.10") {
                $BasePythonPath = (Get-Command python).Source
                Write-Success "Found Python 3.10 at: $BasePythonPath"
            }
        }

        # 3. Check LocalAppData standard locations
        if (-not $BasePythonPath) {
            $LocalPyPaths = @(
                "$env:LOCALAPPDATA\Programs\Python\Python310\python.exe",
                "$env:ProgramFiles\Python310\python.exe",
                "$env:LOCALAPPDATA\Python\pythoncore-3.10-64\python.exe"
            )
            foreach ($lp in $LocalPyPaths) {
                if (Test-Path $lp) {
                    $BasePythonPath = $lp
                    Write-Success "Found Python 3.10 at: $lp"
                    break
                }
            }
        }

        # 4. If missing, auto-install Python 3.10 64-bit
        if (-not $BasePythonPath) {
            Write-Step "-->" "Python 3.10 is required for TensorFlow. Installing now..."
            $installed = $false

            if (Get-Command winget -ErrorAction SilentlyContinue) {
                Write-Info "Attempting installation via winget..."
                try {
                    & winget install --id Python.Python.3.10 --exact --silent --accept-source-agreements --accept-package-agreements
                    if ($LASTEXITCODE -eq 0) { $installed = $true }
                } catch { }
            }

            if (-not $installed) {
                Write-Info "Downloading official Python 3.10 installer from python.org..."
                $installerUrl = "https://www.python.org/ftp/python/3.10.11/python-3.10.11-amd64.exe"
                $installerPath = "$env:TEMP\python-3.10.11-amd64.exe"
                
                [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
                Invoke-WebRequest -Uri $installerUrl -OutFile $installerPath -UseBasicParsing
                
                Write-Info "Running silent per-user installation..."
                $proc = Start-Process -FilePath $installerPath -ArgumentList "/quiet InstallAllUsers=0 PrependPath=1 Include_pip=1 SimpleInstall=1" -Wait -PassThru
                if ($proc.ExitCode -eq 0) { $installed = $true }
            }

            $installedPy = "$env:LOCALAPPDATA\Programs\Python\Python310\python.exe"
            if (Test-Path $installedPy) {
                $BasePythonPath = $installedPy
                Write-Success "Python 3.10 installed successfully."
            } else {
                Write-Err "Could not locate installed Python 3.10. Please install Python 3.10 manually from python.org."
                Read-Host "Press Enter to exit..."
                exit 1
            }
        }

        # Create fresh virtual environment in Self_Drive_Launcher\env
        $targetVenv = "$LauncherDir\env"
        Write-Step "-->" "Creating dedicated virtual environment in $targetVenv..."
        if ($BasePythonPath -eq "py -3.10") {
            & py -3.10 -m venv $targetVenv
        } else {
            & $BasePythonPath -m venv $targetVenv
        }

        $VenvPython = "$targetVenv\Scripts\python.exe"
        if (-not (Test-Path $VenvPython)) {
            Write-Err "Failed to create virtual environment."
            Read-Host "Press Enter to exit..."
            exit 1
        }
        Write-Success "Virtual environment created."
    }

    # ====================================================================
    # STEP 2: Check & Install Required Project Dependencies
    # ====================================================================
    Write-Step "2/5" "Checking project dependencies..."

    $depCheckScript = "import tensorflow, keras, flask, socketio, eventlet, cv2, PIL; print('DEPS_OK')"
    $depCheck = & $VenvPython -c $depCheckScript 2>$null

    if ($depCheck -like "*DEPS_OK*") {
        Write-Success "All required dependencies are installed and verified."
    } else {
        Write-Host "Installing dependencies..." -ForegroundColor Yellow
        Write-Info "Installing packages from requirements.txt (this takes a few minutes on first run)..."
        
        & $VenvPython -m pip install --upgrade pip --quiet
        & $VenvPython -m pip install -r "$ProjectDir\requirements.txt"
        
        $depRecheck = & $VenvPython -c $depCheckScript 2>&1
        if ($depRecheck -notlike "*DEPS_OK*") {
            Write-Err "Dependency installation failed: $depRecheck"
            Read-Host "Press Enter to exit..."
            exit 1
        }
        Write-Success "All dependencies installed successfully."
    }

    # ====================================================================
    # STEP 3: Load Existing ML Model
    # ====================================================================
    Write-Step "3/5" "Loading ML model..."

    $ModelFile = "$ProjectDir\model\model.h5"
    if (-not (Test-Path $ModelFile)) {
        Write-Err "Model file not found at $ModelFile"
        Read-Host "Press Enter to exit..."
        exit 1
    }

    Write-Info "Verifying model architecture and weights ($ModelFile)..."
    $modelTestScript = @"
import os, sys
os.environ['TF_CPP_MIN_LOG_LEVEL'] = '3'
from keras.models import load_model
model = load_model(r'$ModelFile', compile=False)
print('MODEL_OK')
"@

    $modelOutput = & $VenvPython -c $modelTestScript 2>&1
    if ($modelOutput -notlike "*MODEL_OK*") {
        Write-Err "Failed to load ML model: $modelOutput"
        Read-Host "Press Enter to exit..."
        exit 1
    }

    Write-Success "ML model loaded successfully!"

    # ====================================================================
    # STEP 4: Check & Start Udacity Self-Driving Car Simulator
    # ====================================================================
    Write-Step "4/5" "Starting Udacity Simulator..."

    $SimExe = "$ProjectDir\Udasity_simulator\Default Windows desktop 64-bit.exe"

    if (-not (Test-Path $SimExe)) {
        Write-Info "Udacity simulator not found. Downloading simulator package from GitHub repository..."
        $simZipUrl = "https://github.com/luffy-studio/Self_Drive/archive/refs/heads/main.zip"
        $simZipPath = "$env:TEMP\self_drive_sim.zip"
        $simTempExtract = "$env:TEMP\self_drive_sim_extract"
        
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $simZipUrl -OutFile $simZipPath -UseBasicParsing
        
        Write-Info "Extracting Udacity Simulator files..."
        Expand-Archive -Path $simZipPath -DestinationPath $simTempExtract -Force
        
        $srcSim = Get-ChildItem -Path $simTempExtract -Filter "Default Windows desktop 64-bit.exe" -Recurse | Select-Object -First 1
        if ($srcSim) {
            $simDir = "$ProjectDir\Udasity_simulator"
            if (-not (Test-Path $simDir)) { New-Item -ItemType Directory -Path $simDir -Force | Out-Null }
            Copy-Item -Path "$($srcSim.DirectoryName)\*" -Destination $simDir -Recurse -Force
            Get-ChildItem -Path $simDir -Recurse | Unblock-File -ErrorAction SilentlyContinue
            Write-Success "Udacity Simulator installed successfully!"
        }
        
        Remove-Item -Path $simZipPath -Force -ErrorAction SilentlyContinue
        Remove-Item -Path $simTempExtract -Recurse -Force -ErrorAction SilentlyContinue
    }

    if (-not (Test-Path $SimExe)) {
        Write-Err "Could not find simulator executable at: $SimExe"
        Read-Host "Press Enter to exit..."
        exit 1
    }

    # Win32 helper for window management
    $win32Code = @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class SimHelper {
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);
    [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr hWnd, StringBuilder lpString, int nMaxCount);
    [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr hWnd, out RECT lpRect);
    [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr hWnd, ref POINT lpPoint);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
    [DllImport("user32.dll")] public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint cButtons, uint dwExtraInfo);
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    public const uint WM_KEYDOWN = 0x0100;
    public const uint WM_KEYUP = 0x0101;
    public const int VK_RETURN = 0x0D;

    public static bool HandleConfigDialog(uint pid) {
        IntPtr configHwnd = IntPtr.Zero;
        EnumWindows((h, l) => {
            uint p;
            GetWindowThreadProcessId(h, out p);
            if (p == pid) {
                StringBuilder sb = new StringBuilder(256);
                GetWindowText(h, sb, 256);
                if (sb.ToString().Contains("Configuration")) {
                    configHwnd = h;
                    return false;
                }
            }
            return true;
        }, IntPtr.Zero);

        if (configHwnd != IntPtr.Zero) {
            SetForegroundWindow(configHwnd);
            PostMessage(configHwnd, WM_KEYDOWN, (IntPtr)VK_RETURN, IntPtr.Zero);
            PostMessage(configHwnd, WM_KEYUP, (IntPtr)VK_RETURN, IntPtr.Zero);
            return true;
        }
        return false;
    }

    public static IntPtr GetLargestWindow(uint pid) {
        IntPtr best = IntPtr.Zero;
        int maxArea = 0;
        EnumWindows((h, l) => {
            uint p;
            GetWindowThreadProcessId(h, out p);
            if (p == pid) {
                RECT r;
                if (GetClientRect(h, out r)) {
                    int area = r.Right * r.Bottom;
                    if (area > maxArea) {
                        maxArea = area;
                        best = h;
                    }
                }
            }
            return true;
        }, IntPtr.Zero);
        return best;
    }

    public static bool ClickAutonomousMode(IntPtr hWnd) {
        if (hWnd == IntPtr.Zero) return false;
        RECT rect;
        POINT pt = new POINT();
        if (!GetClientRect(hWnd, out rect)) return false;
        if (!ClientToScreen(hWnd, ref pt)) return false;
        if (rect.Right < 400 || rect.Bottom < 300) return false;

        SetForegroundWindow(hWnd);
        int targetX = pt.X + (rect.Right / 2);
        int targetY = pt.Y + (int)(rect.Bottom * 0.66);

        SetCursorPos(targetX, targetY);
        mouse_event(2, 0, 0, 0, 0); // Down
        System.Threading.Thread.Sleep(100);
        mouse_event(4, 0, 0, 0, 0); // Up
        return true;
    }
}
"@

    if (-not ([System.Management.Automation.PSTypeName]'SimHelper').Type) {
        Add-Type -TypeDefinition $win32Code
    }

    # Check if simulator process is already running
    $simProc = Get-Process -Name "Default Windows desktop 64-bit" -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $simProc) {
        Write-Info "Launching simulator process..."
        $simProc = Start-Process -FilePath $SimExe -ArgumentList "-screen-fullscreen 0 -screen-width 960 -screen-height 600" -WorkingDirectory (Split-Path $SimExe) -PassThru
    } else {
        Write-Info "Simulator already running (PID: $($simProc.Id))."
    }

    # ====================================================================
    # STEP 5: Wait Until Simulator is Ready & Automate Mode Selection
    # ====================================================================
    Write-Step "5/5" "Waiting until Udacity Simulator is ready..."

    $simHwnd = [IntPtr]::Zero
    for ($i = 0; $i -lt 20; $i++) {
        Start-Sleep -Milliseconds 500
        $simProc.Refresh()
        if ($simProc.HasExited) {
            Write-Err "Simulator exited unexpectedly."
            Read-Host "Press Enter to exit..."
            exit 1
        }

        [void][SimHelper]::HandleConfigDialog([uint32]$simProc.Id)

        $best = [SimHelper]::GetLargestWindow([uint32]$simProc.Id)
        if ($best -ne [IntPtr]::Zero) {
            $rect = New-Object SimHelper+RECT
            [void][SimHelper]::GetClientRect($best, [ref]$rect)
            if ($rect.Right -ge 500 -and $rect.Bottom -ge 350) {
                $simHwnd = $best
                break
            }
        }
    }

    Write-Success "Udacity Simulator is ready!"

    Write-Info "Selecting Autonomous Mode in Simulator..."
    Start-Sleep -Seconds 1
    if ($simHwnd -ne [IntPtr]::Zero) {
        [void][SimHelper]::ClickAutonomousMode($simHwnd)
    }

    # Clean up stale port 4567 listeners
    $portListeners = Get-NetTCPConnection -LocalPort 4567 -State Listen -ErrorAction SilentlyContinue
    if ($portListeners) {
        Write-Info "Freeing port 4567 from previous session..."
        foreach ($conn in $portListeners) {
            Stop-Process -Id $conn.OwningProcess -Force -ErrorAction SilentlyContinue
        }
        Start-Sleep -Milliseconds 500
    }

    # ====================================================================
    # STEP 6: Connect Controller & Start Autonomous Driving
    # ====================================================================
    Write-Header "STARTING AUTONOMOUS DRIVING CONTROLLER (drive.py)"

    Write-Host "Connecting to simulator..." -ForegroundColor Cyan
    Write-Info "Simulator listening on port 4567."
    Write-Info "If track did not auto-load, click 'AUTONOMOUS MODE' in the simulator window."
    Write-Host ""

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $VenvPython
    $psi.Arguments = "-u drive.py"
    $psi.WorkingDirectory = $ProjectDir
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false

    $procDrive = [System.Diagnostics.Process]::Start($psi)

    # Stderr async reader
    $errTask = [System.Threading.Tasks.Task]::Run([Action]{
        while (-not $procDrive.HasExited) {
            $errLine = $procDrive.StandardError.ReadLine()
            if ($errLine) {
                if ($errLine -notlike "*cpu_feature_guard*" -and $errLine -notlike "*Created device*") {
                    Write-Host "   $errLine" -ForegroundColor DarkGray
                }
            }
        }
    })

    $connected = $false
    $drivingStarted = $false

    try {
        while (-not $procDrive.HasExited) {
            $line = $procDrive.StandardOutput.ReadLine()
            if ($null -eq $line) { continue }

            if ($line -like "*Waiting for simulator on port 4567*") {
                Write-Host "Connecting to simulator..." -ForegroundColor Cyan
            }
            elseif ($line -like "*Simulator connected:*") {
                Write-Host $line -ForegroundColor Green
                if (-not $connected) {
                    $connected = $true
                    Write-Host "Connected successfully!" -ForegroundColor Green
                }
            }
            elseif ($line -like "*Speed:*Steering:*Throttle:*") {
                if (-not $drivingStarted) {
                    $drivingStarted = $true
                    Write-Host "Autonomous driving started." -ForegroundColor Green
                    Write-Host "======================================================================" -ForegroundColor DarkCyan
                    Write-Host " REAL-TIME TELEMETRY STREAM" -ForegroundColor White
                    Write-Host "======================================================================" -ForegroundColor DarkCyan
                }
                Write-Host $line -ForegroundColor White
            }
            else {
                Write-Host $line
            }
        }
    }
    finally {
        if (-not $procDrive.HasExited) {
            try { Stop-Process -Id $procDrive.Id -Force } catch { }
        }
    }

    Write-Host "`nController stopped." -ForegroundColor Yellow
}
catch {
    Write-Err "An unexpected error occurred: $_"
    Write-Host $_.ScriptStackTrace -ForegroundColor DarkRed
}
finally {
    if ([Environment]::UserInteractive -and -not [Console]::IsInputRedirected) {
        Write-Host "`nPress Enter to exit..." -ForegroundColor Gray
        Read-Host
    }
}
