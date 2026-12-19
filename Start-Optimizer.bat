@echo off
"%SystemRoot%\System32\chcp.com" 65001 >nul 2>&1
title Win11 Gaming ^& Latency Optimizer — Лаунчер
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
echo   Win11 Gaming ^& Latency Optimizer  (Авто-права + Разблокировка + Bypass)
echo ============================================================================
echo.
echo   [1] Аудит системы        (Проверка без изменений)
echo   [2] Применить твики     (Оптимизация + Бэкап + Логи)
echo   [3] Откат системы        (Восстановление из backups\backup_initial.json)
echo   [4] Оптимизация сети     (Сетевая карта + TCP/IP)
echo   [5] Анализ очистки       (Показать размер кэша без удаления)
echo   [6] Глубокая очистка     (Temp, шейдеры DirectX/GPU, EventLogs)
echo   [7] Очистка NVIDIA       (Отключение телеметрии и фоновых задач)
echo   [8] MSI Afterburner      (Установка + RTSS + готовый OSD-профиль)
echo   [9] Русский язык Windows (Установка пакета ru-RU на EN-сборку)
echo   [0] Выход
echo.
set /p "choice=Выберите пункт [0-9]: "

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
