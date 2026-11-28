using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;

[assembly: AssemblyTitle("SelfDrive")]
[assembly: AssemblyDescription("Self-Driving Car Autonomous Controller Launcher")]
[assembly: AssemblyConfiguration("")]
[assembly: AssemblyCompany("luffy-studio")]
[assembly: AssemblyProduct("SelfDrive Autonomous Vehicle")]
[assembly: AssemblyCopyright("Copyright (C) 2026 luffy-studio")]
[assembly: AssemblyTrademark("")]
[assembly: AssemblyCulture("")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]

namespace SelfDriveLauncher
{
    class Program
    {
        const string RepoZipUrl = "https://github.com/luffy-studio/Self_Drive/archive/refs/heads/main.zip";
        static string LogFile = "";

        static void Log(string msg)
        {
            Console.WriteLine(msg);
            try
            {
                if (!string.IsNullOrEmpty(LogFile))
                {
                    File.AppendAllText(LogFile, DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + " " + msg + Environment.NewLine);
                }
            }
            catch { }
        }

        static int Main(string[] args)
        {
            try
            {
                Console.Title = "SelfDrive - Autonomous Driving Controller";
            }
            catch { }

            int finalExitCode = 0;
            try
            {
                string baseDir = AppDomain.CurrentDomain.BaseDirectory.TrimEnd('\\', '/');

                // Check if running from inside an unextracted ZIP temp directory
                if (baseDir.IndexOf("Temp\\Temp", StringComparison.OrdinalIgnoreCase) >= 0 ||
                    baseDir.IndexOf(".zip", StringComparison.OrdinalIgnoreCase) >= 0)
                {
                    Console.ForegroundColor = ConsoleColor.Red;
                    Console.WriteLine("======================================================================");
                    Console.WriteLine(" [ERROR] RUNNING FROM INSIDE ZIP ARCHIVE!");
                    Console.WriteLine("======================================================================\n");
                    Console.ResetColor();
                    Console.WriteLine("You double-clicked SelfDrive.exe directly inside a ZIP file.");
                    Console.WriteLine("Please right-click the ZIP -> select 'Extract All',");
                    Console.WriteLine("and then open SelfDrive.exe from the extracted folder.\n");
                    Console.WriteLine("Press any key to exit...");
                    Console.ReadKey();
                    return 1;
                }

                bool forceReinstall = false;
                foreach (string arg in args)
                {
                    if (arg.Equals("--reinstall", StringComparison.OrdinalIgnoreCase) ||
                        arg.Equals("-r", StringComparison.OrdinalIgnoreCase) ||
                        arg.Equals("/reinstall", StringComparison.OrdinalIgnoreCase))
                    {
                        forceReinstall = true;
                        break;
                    }
                }

                string projectDir = baseDir;

                // Check if running from Self_Drive_Launcher subfolder
                if (!File.Exists(Path.Combine(projectDir, "drive.py")))
                {
                    DirectoryInfo parent = Directory.GetParent(projectDir);
                    if (parent != null && File.Exists(Path.Combine(parent.FullName, "drive.py")))
                    {
                        projectDir = parent.FullName;
                    }
                }

                // If standalone on Desktop or Downloads, avoid cluttering
                if (!File.Exists(Path.Combine(projectDir, "drive.py")))
                {
                    string desktopPath = Environment.GetFolderPath(Environment.SpecialFolder.Desktop).TrimEnd('\\', '/');
                    string downloadsPath = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), "Downloads").TrimEnd('\\', '/');

                    if (projectDir.Equals(desktopPath, StringComparison.OrdinalIgnoreCase) ||
                        projectDir.Equals(downloadsPath, StringComparison.OrdinalIgnoreCase))
                    {
                        projectDir = Path.Combine(projectDir, "Self_Driving_Car");
                        if (!Directory.Exists(projectDir))
                        {
                            Directory.CreateDirectory(projectDir);
                        }
                    }
                }

                LogFile = Path.Combine(projectDir, "SelfDrive_debug.log");

                // Check: Are all components present (code, model, simulator)?
                bool hasSimulator = File.Exists(Path.Combine(projectDir, "Udasity_simulator", "Default Windows desktop 64-bit.exe"));
                bool hasCode = File.Exists(Path.Combine(projectDir, "drive.py")) &&
                               File.Exists(Path.Combine(projectDir, "model", "model.h5")) &&
                               hasSimulator;

                // If code or simulator is missing, or reinstall requested -> Auto-download & install!
                if (forceReinstall || !hasCode)
                {
                    Console.ForegroundColor = ConsoleColor.Cyan;
                    Console.WriteLine("======================================================================");
                    Console.WriteLine(" SELFDRIVE - ONE-CLICK INSTALLER (CODE, MODEL & SIMULATOR)");
                    Console.WriteLine("======================================================================\n");
                    Console.ResetColor();

                    if (forceReinstall)
                    {
                        Console.WriteLine("[INFO] Reinstallation requested by user.");
                    }
                    else
                    {
                        Console.ForegroundColor = ConsoleColor.Green;
                        Console.WriteLine("[INFO] Setup required. Automatically installing Code, ML Model & Simulator...");
                        Console.ResetColor();
                        Console.WriteLine("Target path: " + projectDir + "\n");
                    }

                    bool success = DownloadAndExtractProject(projectDir);
                    if (!success)
                    {
                        Console.ForegroundColor = ConsoleColor.Red;
                        Console.WriteLine("\n[ERROR] Failed to download or install project files.");
                        Console.ResetColor();
                        Console.WriteLine("Please check your internet connection and try again.");
                        Console.WriteLine("\nPress any key to exit...");
                        Console.ReadKey();
                        return 1;
                    }
                }

                string drivePy = Path.Combine(projectDir, "drive.py");
                string launcherScript = Path.Combine(projectDir, "Self_Drive_Launcher", "launcher.ps1");

                if (!File.Exists(drivePy) || !File.Exists(launcherScript))
                {
                    Console.ForegroundColor = ConsoleColor.Red;
                    Console.WriteLine("\n[ERROR] Required project files are missing after setup.");
                    Console.WriteLine("Missing: " + (!File.Exists(drivePy) ? drivePy : launcherScript));
                    Console.ResetColor();
                    Console.WriteLine("Run with 'SelfDrive.exe --reinstall' to download fresh files from GitHub.");
                    Console.WriteLine("\nPress any key to exit...");
                    Console.ReadKey();
                    return 1;
                }

                // Launch PowerShell orchestrator with ExecutionPolicy Bypass
                ProcessStartInfo startInfo = new ProcessStartInfo();
                startInfo.FileName = "powershell.exe";
                startInfo.Arguments = string.Format("-NoLogo -NoProfile -ExecutionPolicy Bypass -File \"{0}\"", launcherScript);
                startInfo.WorkingDirectory = projectDir;
                startInfo.UseShellExecute = false;

                using (Process process = Process.Start(startInfo))
                {
                    process.WaitForExit();
                    finalExitCode = process.ExitCode;

                    if (finalExitCode != 0)
                    {
                        Console.ForegroundColor = ConsoleColor.Yellow;
                        Console.WriteLine("\n[Launcher exited with code " + finalExitCode + "]");
                        Console.ResetColor();
                        Console.WriteLine("See 'SelfDrive_debug.log' for details if available.");
                        Console.WriteLine("Press any key to close...");
                        Console.ReadKey();
                    }
                }
            }
            catch (Exception ex)
            {
                Console.ForegroundColor = ConsoleColor.Red;
                Console.WriteLine("\n[CRITICAL ERROR] " + ex.Message);
                Console.WriteLine(ex.ToString());
                Console.ResetColor();
                Console.WriteLine("\nPress any key to exit...");
                Console.ReadKey();
                return 1;
            }

            return finalExitCode;
        }

        static bool DownloadAndExtractProject(string targetDir)
        {
            Console.ForegroundColor = ConsoleColor.White;
            Console.WriteLine("[1/3] Downloading project, ML model & Udacity simulator from GitHub...");
            Console.ResetColor();

            string psScript = @"
                $ErrorActionPreference = 'Stop'
                [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
                $zipPath = Join-Path $env:TEMP ('self_drive_' + [Guid]::NewGuid().ToString('N') + '.zip')
                $tempExtract = Join-Path $env:TEMP ('self_drive_extract_' + [Guid]::NewGuid().ToString('N'))
                $target = '" + targetDir.Replace("'", "''") + @"'

                if (-not (Test-Path $target)) {
                    New-Item -ItemType Directory -Path $target -Force | Out-Null
                }

                Write-Host '      Source: " + RepoZipUrl + @"' -ForegroundColor Gray
                Invoke-WebRequest -Uri '" + RepoZipUrl + @"' -OutFile $zipPath -UseBasicParsing

                Write-Host '[2/3] Extracting files (Python controller, ML model & Udacity simulator)...' -ForegroundColor White
                Expand-Archive -Path $zipPath -DestinationPath $tempExtract -Force

                $subDir = Join-Path $tempExtract 'Self_Drive-main'
                if (-not (Test-Path $subDir)) {
                    $subDir = (Get-ChildItem -Path $tempExtract -Directory | Select-Object -First 1).FullName
                }

                Write-Host '[3/3] Finalizing installation & removing Windows security blocks...' -ForegroundColor White
                Copy-Item -Path (Join-Path $subDir '*') -Destination $target -Recurse -Force

                Get-ChildItem -Path $target -Recurse | Unblock-File -ErrorAction SilentlyContinue

                Remove-Item -Path $zipPath -Force -ErrorAction SilentlyContinue
                Remove-Item -Path $tempExtract -Recurse -Force -ErrorAction SilentlyContinue
                Write-Host '      [SUCCESS] Simulator, Model & Controller installed successfully!' -ForegroundColor Green
                Write-Host ''
            ";

            ProcessStartInfo psi = new ProcessStartInfo();
            psi.FileName = "powershell.exe";
            psi.Arguments = "-NoLogo -NoProfile -ExecutionPolicy Bypass -Command \"" + psScript.Replace("\"", "\\\"") + "\"";
            psi.WorkingDirectory = targetDir;
            psi.UseShellExecute = false;

            try
            {
                using (Process p = Process.Start(psi))
                {
                    p.WaitForExit();
                    return p.ExitCode == 0;
                }
            }
            catch (Exception ex)
            {
                Console.ForegroundColor = ConsoleColor.Red;
                Console.WriteLine("Download script error: " + ex.Message);
                Console.ResetColor();
                return false;
            }
        }
    }
}
