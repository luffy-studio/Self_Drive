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

        static int Main(string[] args)
        {
            try
            {
                Console.Title = "SelfDrive - Autonomous Driving Controller";
            }
            catch { }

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

            string baseDir = AppDomain.CurrentDomain.BaseDirectory.TrimEnd('\\', '/');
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

            // CHECK: Is project code already present?
            bool hasCode = File.Exists(Path.Combine(projectDir, "drive.py"));

            // If code is already present and reinstall was NOT explicitly requested, RUN DIRECTLY!
            if (forceReinstall || !hasCode)
            {
                Console.ForegroundColor = ConsoleColor.Cyan;
                Console.WriteLine("======================================================================");
                Console.WriteLine(" SELF-DRIVE - CODE DOWNLOAD & REINSTALLATION MANAGER");
                Console.WriteLine("======================================================================\n");
                Console.ResetColor();

                if (forceReinstall)
                {
                    Console.WriteLine("[INFO] Reinstallation requested by user.");
                }
                else
                {
                    Console.ForegroundColor = ConsoleColor.Yellow;
                    Console.WriteLine("[NOTICE] Project source code (drive.py) is not present in this folder.");
                    Console.ResetColor();
                    Console.WriteLine("Target installation directory: " + projectDir);
                }

                Console.WriteLine("\nWould you like to download and install the complete Self_Drive project");
                Console.Write("from GitHub (https://github.com/luffy-studio/Self_Drive)? [Y/n]: ");
                string choice = Console.ReadLine();
                if (string.IsNullOrEmpty(choice) || choice.Trim().StartsWith("y", StringComparison.OrdinalIgnoreCase))
                {
                    bool success = DownloadAndExtractProject(projectDir);
                    if (!success)
                    {
                        Console.ForegroundColor = ConsoleColor.Red;
                        Console.WriteLine("\n[ERROR] Failed to download or install project code.");
                        Console.ResetColor();
                        Console.WriteLine("Please check your internet connection and try again.");
                        Console.WriteLine("\nPress any key to exit...");
                        Console.ReadKey();
                        return 1;
                    }
                }
                else
                {
                    Console.WriteLine("Aborted by user.");
                    return 0;
                }
            }

            // At this point, code is confirmed present. Proceed DIRECTLY to execution!
            string drivePy = Path.Combine(projectDir, "drive.py");
            string launcherScript = Path.Combine(projectDir, "Self_Drive_Launcher", "launcher.ps1");

            if (!File.Exists(drivePy) || !File.Exists(launcherScript))
            {
                Console.ForegroundColor = ConsoleColor.Red;
                Console.WriteLine("\n[ERROR] Required project files are still missing.");
                Console.WriteLine("Expected: " + drivePy);
                Console.ResetColor();
                Console.WriteLine("Run with 'SelfDrive.exe --reinstall' to download fresh files from GitHub.");
                Console.WriteLine("\nPress any key to exit...");
                Console.ReadKey();
                return 1;
            }

            // Launch PowerShell orchestrator with ExecutionPolicy Bypass - Runs immediately!
            ProcessStartInfo startInfo = new ProcessStartInfo();
            startInfo.FileName = "powershell.exe";
            startInfo.Arguments = string.Format("-NoLogo -NoProfile -ExecutionPolicy Bypass -File \"{0}\"", launcherScript);
            startInfo.WorkingDirectory = projectDir;
            startInfo.UseShellExecute = false;

            Process process = null;
            try
            {
                process = Process.Start(startInfo);
                process.WaitForExit();
                int exitCode = process.ExitCode;

                if (exitCode != 0)
                {
                    Console.ForegroundColor = ConsoleColor.Yellow;
                    Console.WriteLine("\n[Process exited with code " + exitCode + "]");
                    Console.ResetColor();
                    Console.WriteLine("Press any key to exit...");
                    Console.ReadKey();
                }

                return exitCode;
            }
            catch (Exception ex)
            {
                Console.ForegroundColor = ConsoleColor.Red;
                Console.WriteLine("\n[ERROR] Failed to start launcher: " + ex.Message);
                Console.ResetColor();
                Console.WriteLine("Press any key to exit...");
                Console.ReadKey();
                return 1;
            }
            finally
            {
                if (process != null && !process.HasExited)
                {
                    try { process.Kill(); } catch { }
                    process.Dispose();
                }
            }
        }

        static bool DownloadAndExtractProject(string targetDir)
        {
            Console.ForegroundColor = ConsoleColor.White;
            Console.WriteLine("\n[1/3] Downloading latest repository archive from GitHub...");
            Console.ResetColor();

            string psScript = @"
                $ErrorActionPreference = 'Stop'
                [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
                $zipPath = Join-Path $env:TEMP ('self_drive_' + [Guid]::NewGuid().ToString('N') + '.zip')
                $tempExtract = Join-Path $env:TEMP ('self_drive_extract_' + [Guid]::NewGuid().ToString('N'))
                $target = '" + targetDir.Replace("'", "''") + @"'

                Write-Host '      Downloading from " + RepoZipUrl + @"...' -ForegroundColor Gray
                Invoke-WebRequest -Uri '" + RepoZipUrl + @"' -OutFile $zipPath -UseBasicParsing

                Write-Host '[2/3] Extracting project files...' -ForegroundColor White
                Expand-Archive -Path $zipPath -DestinationPath $tempExtract -Force

                $subDir = Join-Path $tempExtract 'Self_Drive-main'
                if (-not (Test-Path $subDir)) {
                    $subDir = (Get-ChildItem -Path $tempExtract -Directory | Select-Object -First 1).FullName
                }

                Write-Host '[3/3] Installing and unblocking files...' -ForegroundColor White
                Copy-Item -Path (Join-Path $subDir '*') -Destination $target -Recurse -Force

                # Remove Windows Mark-of-the-Web (Zone.Identifier) on all extracted files
                Get-ChildItem -Path $target -Recurse | Unblock-File -ErrorAction SilentlyContinue

                # Cleanup
                Remove-Item -Path $zipPath -Force -ErrorAction SilentlyContinue
                Remove-Item -Path $tempExtract -Recurse -Force -ErrorAction SilentlyContinue
                Write-Host '      [SUCCESS] Project code installed and unblocked successfully!' -ForegroundColor Green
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
