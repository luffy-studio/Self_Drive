# SelfDrive Launcher

A simple, one-click Windows launcher (`SelfDrive.exe`) for the Self-Driving Car project that automates the entire setup, ML model loading, simulator launch, and autonomous driving controller connection.

---

## Features

- **One-Click Native Windows Executable (`SelfDrive.exe`)**:
  Double-click `SelfDrive.exe` at the project root or inside `Self_Drive_Launcher/` to start the entire system.
- **Automatic Python 3.10 Detection & Installation**:
  TensorFlow 2.10 requires Python 3.10 on 64-bit Windows. The launcher checks for an existing compatible Python runtime and automatically installs official Python 3.10 silently (via winget or direct official python.org installer, requiring no admin privileges) if missing.
- **Smart Virtual Environment & Dependency Management**:
  Verifies required packages (`tensorflow`, `keras`, `python-socketio`, `eventlet`, `Flask`, `opencv-python`, `Pillow`, `numpy`). Only installs dependencies on the first run; subsequent runs start in seconds.
- **Model Integrity Verification**:
  Validates `./model/model.h5` and performs a test load before starting the simulator or controller.
- **Simulator Automation**:
  Automatically launches the bundled Udacity Self-Driving Car Simulator (`Udasity_simulator\Default Windows desktop 64-bit.exe`), dismisses the resolution configuration dialog, and selects Autonomous Mode. If the simulator is missing, it automatically downloads and extracts the official release.
- **Real-Time Visible Terminal**:
  Displays clear, color-coded stage status messages and streams live controller logs and telemetry (`Speed`, `Steering`, `Throttle`) in real time.
- **Strict Code Protection**:
  Leaves all existing project files (`drive.py`, `Self_Driving_Car.ipynb`, `model/model.h5`, `requirements.txt`, `Udasity_simulator/`) 100% untouched.

---

## Quick Start

1. Double-click **`SelfDrive.exe`** in the repository root.
2. A visible terminal window will open and display:
   - `[1/5] Checking Python runtime...`
   - `[2/5] Checking project dependencies...`
   - `[3/5] Loading ML model...`
   - `[4/5] Starting Udacity Simulator...`
   - `[5/5] Waiting until Udacity Simulator is ready...`
   - `Connecting to simulator...`
   - `Connected successfully!`
   - `Autonomous driving started.`
3. The simulator window opens, track loads in Autonomous Mode, and real-time telemetry flows immediately.

---

## File Structure

```
Self_Driving_Car/
├── SelfDrive.exe                     <- One-click native launcher executable
├── drive.py                          <- Original Python controller (untouched)
├── requirements.txt                  <- Original dependencies (untouched)
├── model/                            <- Original ML model (untouched)
│   └── model.h5
├── Udasity_simulator/                <- Original Udacity simulator files (untouched)
└── Self_Drive_Launcher/              <- All launcher and build tools
    ├── SelfDrive.exe                 <- Compiled launcher binary
    ├── SelfDrive.cs                  <- C# source code for SelfDrive.exe (C# 5+ compatible)
    ├── launcher.ps1                  <- Main PowerShell orchestration engine
    ├── setup_environment.ps1         <- Standalone environment and dependency installer
    ├── launch.bat                    <- Alternative batch file launcher
    ├── build.bat                     <- Simple build script to recompile SelfDrive.exe (CMD)
    ├── build.ps1                     <- Simple build script to recompile SelfDrive.exe (PowerShell)
    └── README.md                     <- This documentation file
```

---

## Rebuilding `SelfDrive.exe`

To rebuild the executable from source:
- Run `Self_Drive_Launcher\build.bat` in Command Prompt, or
- Run `powershell -ExecutionPolicy Bypass -File Self_Drive_Launcher\build.ps1`

No special compiler installations are required; it uses the standard Microsoft C# compiler (`csc.exe`) built into all Windows 10/11 installations under `%SystemRoot%\Microsoft.NET\Framework64\v4.0.30319\`.
