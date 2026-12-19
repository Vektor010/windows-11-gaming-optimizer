@echo off
"%SystemRoot%\System32\chcp.com" 65001 >nul 2>&1
title Win11 Gaming & Latency Optimizer
set "SCRIPT_DIR=%~dp0"

net session >nul 2>&1
if errorlevel 1 (
    powershell.exe -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

cd /d "%SCRIPT_DIR%"
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command ^
  "[Console]::OutputEncoding = [System.Text.Encoding]::UTF8; [Console]::InputEncoding = [System.Text.Encoding]::UTF8;" ^
  "Get-ChildItem -LiteralPath '%SCRIPT_DIR%' -Filter '*.ps1' | Unblock-File -ErrorAction SilentlyContinue;" ^
  "while ($true) {" ^
  "  Clear-Host;" ^
  "  Write-Host '============================================================================' -ForegroundColor DarkCyan;" ^
  "  Write-Host '  Win11 Gaming & Latency Optimizer  (Авто-права + Разблокировка + Bypass)' -ForegroundColor Cyan;" ^
  "  Write-Host '============================================================================' -ForegroundColor DarkCyan;" ^
  "  Write-Host '';" ^
  "  Write-Host '  [1] Аудит системы        (Проверка без изменений)';" ^
  "  Write-Host '  [2] Применить твики     (Оптимизация + Бэкап + Логи)';" ^
  "  Write-Host '  [3] Откат системы        (Восстановление из backups\backup_initial.json)';" ^
  "  Write-Host '  [4] Оптимизация сети     (Сетевая карта + TCP/IP)';" ^
  "  Write-Host '  [5] Анализ очистки       (Показать размер кэша без удаления)';" ^
  "  Write-Host '  [6] Глубокая очистка     (Temp, шейдеры DirectX/GPU, EventLogs)';" ^
  "  Write-Host '  [7] Очистка NVIDIA       (Отключение телеметрии и фоновых задач)';" ^
  "  Write-Host '  [8] MSI Afterburner      (Установка + RTSS + готовый OSD-профиль)';" ^
  "  Write-Host '  [9] Русский язык Windows (Установка пакета ru-RU на EN-сборку)';" ^
  "  Write-Host '  [0] Выход';" ^
  "  Write-Host '';" ^
  "  $c = Read-Host 'Выберите пункт [0-9]';" ^
  "  switch ($c) {" ^
  "    '1' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File '%SCRIPT_DIR%Win11-System-Optimizer.ps1' -Mode Audit }" ^
  "    '2' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File '%SCRIPT_DIR%Win11-System-Optimizer.ps1' -Mode Apply }" ^
  "    '3' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File '%SCRIPT_DIR%Win11-System-Optimizer.ps1' -Mode Rollback }" ^
  "    '4' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File '%SCRIPT_DIR%Win11-Network-Optimizer.ps1' }" ^
  "    '5' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File '%SCRIPT_DIR%Win11-Cleaner.ps1' -DryRun }" ^
  "    '6' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File '%SCRIPT_DIR%Win11-Cleaner.ps1' }" ^
  "    '7' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File '%SCRIPT_DIR%Win11-Nvidia-Debloater.ps1' }" ^
  "    '8' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File '%SCRIPT_DIR%MSI-Afterburner-Moi.ps1' }" ^
  "    '9' { & cmd.exe /c '\"%SCRIPT_DIR%Install_Russian_Windows.bat\"' }" ^
  "    '0' { exit 0 }" ^
  "  }" ^
  "}"