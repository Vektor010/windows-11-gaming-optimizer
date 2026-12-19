@echo off
chcp 65001 >nul
title Win11 Gaming & Latency Optimizer - Launcher
set "SCRIPT_DIR=%~dp0"

net session >nul 2>&1
if errorlevel 1 (
    powershell.exe -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

cd /d "%SCRIPT_DIR%"
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Get-ChildItem -LiteralPath '%SCRIPT_DIR%' -Filter '*.ps1' | Unblock-File -ErrorAction SilentlyContinue"

:menu
cls
echo ============================================================================
echo   Win11 Gaming ^& Latency Optimizer  (Auto Unblock + Admin + Bypass)
echo ============================================================================
echo.
echo   [1] System Audit (Read-Only Preview / Proverka bez izmeneniy)
echo   [2] System Apply (Optimize + Backup / Primenit tviki)
echo   [3] System Rollback (Restore Initial Backup / Otkat)
echo   [4] Network Optimizer (NIC + TCP/IP)
echo   [5] Deep Cleaner DryRun (Preview Cache Size)
echo   [6] Deep Cleaner Run (Clean Temp + Shaders)
echo   [7] NVIDIA Clean Driver + Profile
echo   [8] MSI Afterburner + RTSS ("Moi" OSD)
echo   [9] Install Russian Windows Language Pack (ru-RU)
echo   [0] Exit
echo.
set /p "choice=Select [0-9]: "

if "%choice%"=="1" powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%Win11-System-Optimizer.ps1" -Mode Audit & goto menu
if "%choice%"=="2" powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%Win11-System-Optimizer.ps1" -Mode Apply & goto menu
if "%choice%"=="3" powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%Win11-System-Optimizer.ps1" -Mode Rollback & goto menu
if "%choice%"=="4" powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%Win11-Network-Optimizer.ps1" & goto menu
if "%choice%"=="5" powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%Win11-Cleaner.ps1" -DryRun & goto menu
if "%choice%"=="6" powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%Win11-Cleaner.ps1" & goto menu
if "%choice%"=="7" powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%Win11-Nvidia-Debloater.ps1" & goto menu
if "%choice%"=="8" powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%MSI-Afterburner-Moi.ps1" & goto menu
if "%choice%"=="9" call "%SCRIPT_DIR%Install_Russian_Windows.bat" & goto menu
if "%choice%"=="0" exit /b
goto menu
