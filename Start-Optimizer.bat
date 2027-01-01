@echo off
set "OPT_BAT=%~f0"
set "OPT_DIR=%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process powershell.exe -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-EncodedCommand','JAByAD0AWwBJAE8ALgBGAGkAbABlAF0AOgA6AFIAZQBhAGQAQQBsAGwAVABlAHgAdAAoACQAZQBuAHYAOgBPAFAAVABfAEIAQQBUACwAWwBUAGUAeAB0AC4ARQBuAGMAbwBkAGkAbgBnAF0AOgA6AFUAVABGADgAKQA7ACQAbQA9ACcAIwAjACMAUABTAF8ATQBFAE4AVQAjACMAIwAnADsASQBuAHYAbwBrAGUALQBFAHgAcAByAGUAcwBzAGkAbwBuACAAKAAkAHIALgBTAHUAYgBzAHQAcgBpAG4AZwAoACQAcgAuAEwAYQBzAHQASQBuAGQAZQB4AE8AZgAoACQAbQApACsAJABtAC4ATABlAG4AZwB0AGgAKQApAA==' -Verb RunAs"
exit /b
###PS_MENU###
$OptDir = $env:OPT_DIR
if (-not $OptDir -and $env:OPT_BAT) { $OptDir = Split-Path -Parent $env:OPT_BAT }
if (-not $OptDir) { $OptDir = (Get-Location).Path }
$OptDir = $OptDir.TrimEnd('\') + '\'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::InputEncoding  = [System.Text.Encoding]::UTF8
$Host.UI.RawUI.WindowTitle = 'Win11 Gaming & Latency Optimizer'
Get-ChildItem -LiteralPath $OptDir -Filter '*.ps1' -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue
$langMode = 'RU'
while ($true) {
    Clear-Host
    Write-Host '============================================================================' -ForegroundColor DarkCyan
    Write-Host ("  Win11 Gaming & Latency Optimizer  [Язык вывода / Lang: {0}]" -f $langMode) -ForegroundColor Cyan
    Write-Host '============================================================================' -ForegroundColor DarkCyan
    Write-Host ''
    Write-Host ('  [1] {0,-22} {1}' -f 'Аудит системы',        '(Проверка без изменений)')
    Write-Host ('  [2] {0,-22} {1}' -f 'Применить твики',      '(Оптимизация + Бэкап + Логи)')
    Write-Host ('  [3] {0,-22} {1}' -f 'Откат системы',        '(Восстановление из backups\backup_initial.json)')
    Write-Host ('  [4] {0,-22} {1}' -f 'Оптимизация сети',     '(Сетевая карта + TCP/IP)')
    Write-Host ('  [5] {0,-22} {1}' -f 'Анализ очистки',       '(Показать размер кэша без удаления)')
    Write-Host ('  [6] {0,-22} {1}' -f 'Глубокая очистка',     '(Temp, шейдеры DirectX/GPU, EventLogs)')
    Write-Host ('  [7] {0,-22} {1}' -f 'Драйвер NVIDIA',       '(Чистая установка с нуля без телеметрии + профиль)')
    Write-Host ('  [8] {0,-22} {1}' -f 'MSI Afterburner',      '(Установка + RTSS + готовый OSD-профиль)')
    Write-Host ('  [9] {0,-22} {1}' -f 'Русский язык Windows', '(Установка пакета ru-RU на EN-сборку)')
    Write-Host ('  [V] {0,-22} {1}' -f 'Вернуть анимации/окна', '(Анимации Windows 11, тени значков, Snap)')
    Write-Host ('  [S] {0,-22} {1}' -f 'Исправить Store',      '(Включить службы Microsoft Store / Play Market)')
    Write-Host ('  [L] {0,-22} {1}' -f 'Переключить язык',     '(RU / EN / Auto для Оптимизатора и Очистки)')
    Write-Host '  [0] Выход'
    Write-Host ''
    $c = Read-Host 'Выберите пункт [0-9, V, S, L]'
    if ($null -eq $c) { exit 0 }
    switch ($c.Trim().ToUpperInvariant()) {
        '1' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $OptDir 'Win11-System-Optimizer.ps1') -Mode Audit -Lang $langMode; if ($LASTEXITCODE -ne 0) { Write-Host "[WARN] Код завершения: $LASTEXITCODE" -ForegroundColor Yellow; Read-Host 'Нажмите Enter...' | Out-Null } }
        '2' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $OptDir 'Win11-System-Optimizer.ps1') -Mode Apply -Lang $langMode; if ($LASTEXITCODE -ne 0) { Write-Host "[WARN] Код завершения: $LASTEXITCODE" -ForegroundColor Yellow; Read-Host 'Нажмите Enter...' | Out-Null } }
        '3' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $OptDir 'Win11-System-Optimizer.ps1') -Mode Rollback -Lang $langMode; if ($LASTEXITCODE -ne 0) { Write-Host "[WARN] Код завершения: $LASTEXITCODE" -ForegroundColor Yellow; Read-Host 'Нажмите Enter...' | Out-Null } }
        '4' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $OptDir 'Win11-Network-Optimizer.ps1'); if ($LASTEXITCODE -ne 0) { Write-Host "[WARN] Код завершения: $LASTEXITCODE" -ForegroundColor Yellow }; Write-Host ''; Read-Host 'Нажмите Enter для возврата в меню...' | Out-Null }
        '5' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $OptDir 'Win11-Cleaner.ps1') -DryRun -Lang $langMode; if ($LASTEXITCODE -ne 0) { Write-Host "[WARN] Код завершения: $LASTEXITCODE" -ForegroundColor Yellow; Read-Host 'Нажмите Enter...' | Out-Null } }
        '6' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $OptDir 'Win11-Cleaner.ps1') -Lang $langMode; if ($LASTEXITCODE -ne 0) { Write-Host "[WARN] Код завершения: $LASTEXITCODE" -ForegroundColor Yellow; Read-Host 'Нажмите Enter...' | Out-Null } }
        '7' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $OptDir 'Win11-Nvidia-Debloater.ps1'); if ($LASTEXITCODE -ne 0) { Write-Host "[WARN] Код завершения: $LASTEXITCODE" -ForegroundColor Yellow; Read-Host 'Нажмите Enter...' | Out-Null } }
        '8' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $OptDir 'MSI-Afterburner-Moi.ps1'); if ($LASTEXITCODE -ne 0) { Write-Host "[WARN] Код завершения: $LASTEXITCODE" -ForegroundColor Yellow; Read-Host 'Нажмите Enter...' | Out-Null } }
        '9' { & cmd.exe /c "`"$(Join-Path $OptDir 'Install_Russian_Windows.bat')`""; if ($LASTEXITCODE -ne 0) { Write-Host "[WARN] Код завершения: $LASTEXITCODE" -ForegroundColor Yellow; Read-Host 'Нажмите Enter...' | Out-Null } }
        'V' { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $OptDir 'Restore-Win11-Animations-Snap.ps1'); if ($LASTEXITCODE -ne 0) { Write-Host "[WARN] Код завершения: $LASTEXITCODE" -ForegroundColor Yellow; Read-Host 'Нажмите Enter...' | Out-Null } }
        'S' {
            Write-Host ''
            Write-Host '[*] Включение служб Microsoft Store...' -ForegroundColor Yellow
            foreach ($svc in @('wuauserv', 'InstallService', 'ClipSVC', 'DoSvc', 'UsoSvc', 'BITS', 'AppXSvc', 'LicenseManager')) {
                if (Get-Service -Name $svc -ErrorAction SilentlyContinue) {
                    & sc.exe config $svc start= demand 2>&1 | Out-Null
                    Start-Service -Name $svc -ErrorAction SilentlyContinue
                    $st = Get-Service -Name $svc -ErrorAction SilentlyContinue
                    Write-Host ("  [OK] {0,-16} -> Status={1}, StartType={2}" -f $svc, $st.Status, $st.StartType) -ForegroundColor Green
                }
            }
            Write-Host ''
            Read-Host 'Microsoft Store готов к работе. Нажмите Enter для возврата в меню...' | Out-Null
        }
        'L' { $langMode = switch ($langMode) { 'RU' { 'EN' } 'EN' { 'Auto' } default { 'RU' } } }
        '0' { exit 0 }
    }
}