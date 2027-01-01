#Requires -Version 5.1
<#
.SYNOPSIS
    Отдельный идемпотентный твик настроек StartAllBack
    (visibility/docs/startallback-config.md). Применяет конфигурацию HKCU\Software\StartIsBack.

.PARAMETER Mode
    Audit - только проверка текущих значений без изменений.
    Apply - применение настроек реестра и перезапуск explorer.exe при наличии изменений (по умолчанию).
#>

[CmdletBinding()]
param(
    [ValidateSet('Audit', 'Apply')]
    [string]$Mode = 'Apply'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
[Console]::InputEncoding  = $utf8NoBom
[Console]::OutputEncoding = $utf8NoBom
$OutputEncoding           = $utf8NoBom
$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'
try { if ([Environment]::UserInteractive) { & chcp.com 65001 2>$null | Out-Null } } catch {}
$scriptSw = [System.Diagnostics.Stopwatch]::StartNew()
$sabStats = @{ Applied = 0; AlreadyValid = 0; AuditPending = 0; Errors = 0 }

function Write-StatSection {
    param(
        [Parameter(Mandatory)][string]$Title,
        [Parameter(Mandatory)][object[]]$Rows,
        [int]$LabelWidth = 30,
        [int]$LineWidth  = 78
    )
    $ansiRegex = '\x1B\[[0-9;]*m'
    $maxLabel = $LabelWidth
    foreach ($r in $Rows) {
        $vis = ([regex]::Replace([string]$r.Label, $ansiRegex, '')).Length
        if ($vis -gt $maxLabel) { $maxLabel = $vis }
    }
    $maxRowWidth = $LineWidth
    foreach ($r in $Rows) {
        $valVis = ([regex]::Replace([string]$r.Value, $ansiRegex, '')).Length
        $totalVis = 2 + $maxLabel + 3 + $valVis
        if ($totalVis -gt $maxRowWidth) { $maxRowWidth = $totalVis }
    }
    $bar = '=' * $maxRowWidth
    Write-Host ''
    Write-Host $bar -ForegroundColor Cyan
    Write-Host ("  {0}" -f $Title) -ForegroundColor Cyan
    Write-Host $bar -ForegroundColor Cyan
    foreach ($r in $Rows) {
        $lbl = [string]$r.Label
        $visLen = ([regex]::Replace($lbl, $ansiRegex, '')).Length
        $pad = ' ' * [math]::Max(1, ($maxLabel - $visLen))
        $col = if ($r.PSObject.Properties['Color'] -and $r.Color) { $r.Color } else { [ConsoleColor]::White }
        Write-Host ("  {0}{1} : {2}" -f $lbl, $pad, $r.Value) -ForegroundColor $col
    }
    Write-Host $bar -ForegroundColor Cyan
}

$basePath = 'HKCU:\Software\StartIsBack'
$isDryRun = ($Mode -eq 'Audit')

# Проверка наличия StartAllBack (ключ реестра или каталог установки)
$installPaths = @(
    (Join-Path $env:ProgramFiles 'StartAllBack\StartAllBackCfg.exe'),
    (Join-Path $env:LOCALAPPDATA 'StartAllBack\StartAllBackCfg.exe')
)
$installed = (Test-Path -LiteralPath $basePath) -or (@($installPaths | Where-Object { Test-Path -LiteralPath $_ }).Count -gt 0)
if (-not $installed) {
    Write-Host '[NOT APPLICABLE] StartAllBack не обнаружен. Установите: winget install StartIsBack.StartAllBack --scope machine' -ForegroundColor Yellow
    exit 0
}

$settings = @(
    # Общие и меню Пуск
    @{ Name = 'Disabled';                             Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'AlterStyle';                           Value = '';                Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Name = 'Start_LargeAllAppsIcons';              Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'AllProgramsFlyout';                    Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'StartMetroAppsFolder';                 Value = 2;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_SortOverride';                   Value = 10;                Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_NotifyNewApps';                  Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_AutoCascade';                    Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_LargeSearchIcons';               Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_AskCortana';                     Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'HideUserFrame';                        Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_RightPaneIcons';                 Value = 2;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowMyDocs';                     Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowMyPics';                     Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowMyMusic';                    Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowDownloads';                  Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowRecentDocs';                 Value = 2;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowNetPlaces';                  Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowNetConn';                    Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowMyComputer';                 Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowControlPanel';               Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowPCSettings';                 Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowPrinters';                   Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowSetProgramAccessAndDefaults';Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowCommandPrompt';              Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowRun';                        Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_MinMFU';                         Value = 10;                Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_LargeMFUIcons';                  Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },

    # Панель задач и Проводник
    @{ Name = 'TaskbarStyle';                         Value = '';                Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Name = 'TaskbarLargerIcons';                   Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'TaskbarOneSegment';                    Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'TaskbarCenterIcons';                   Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'FatTaskbar';                           Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'TaskbarGrouping';                      Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'TaskbarTranslucentEffect';             Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'FrameStyle';                           Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'NavBarGlass';                          Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'DriveGrouping';                        Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'NoXAMLMenus';                          Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'BottomDetails';                        Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'RestyleControls';                      Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'UndeadControlPanel';                   Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'RestyleIcons';                         Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },

    # Меню Пуск: дополнительные параметры пользователя
    @{ Name = 'StartMenuFavorites';                   Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_AdminToolsRoot';                 Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'WinkeyFunction';                       Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },

    # Системный трей
    @{ Name = 'SysTrayStyle';                         Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'SysTrayLocation';                      Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'SysTrayMicrophone';                    Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'SysTrayVolume';                        Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'SysTrayNetwork';                       Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'SysTrayPower';                         Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'SysTrayInputSwitch';                   Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'TaskbarControlCenter';                 Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'SysTraySpacierIcons';                  Value = -1;                Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'TaskbarSpacierIcons';                  Value = -2;                Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'AutoUpdates';                          Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowVideos';                     Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowSkyDrive';                   Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowTerminal';                   Value = 0;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Name = 'Start_ShowUser';                       Value = 1;                 Kind = [Microsoft.Win32.RegistryValueKind]::DWord }
)

Write-Host "=== StartAllBack Tweak ($Mode) ===" -ForegroundColor Cyan
$changed = 0

if (-not $isDryRun -and -not (Test-Path -LiteralPath $basePath)) {
    New-Item -Path $basePath -Force | Out-Null
}

$baseKey = if (Test-Path -LiteralPath $basePath) { Get-Item -LiteralPath $basePath } else { $null }
try {
foreach ($s in $settings) {
    $cur = $null
    $kindMatch = $false
    if ($baseKey) {
        $cur = $baseKey.GetValue($s.Name, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
        if ($null -ne $cur) {
            try { $kindMatch = ($baseKey.GetValueKind($s.Name) -eq $s.Kind) } catch { $kindMatch = $false }
        }
    }

    $note = ''
    if ($s.Name -eq 'SysTrayInputSwitch') {
        $langState = if ([int]$s.Value -eq 1) { 'Включён (язык отображается в трее)' } else { 'Отключён' }
        $note = " [$langState]"
    }

    if ($kindMatch -and ("$cur" -eq "$($s.Value)")) {
        Write-Host "  [УЖЕ НАСТРОЕНО] $($s.Name) уже = '$($s.Value)'$note" -ForegroundColor DarkGray
        $sabStats.AlreadyValid++
        continue
    }

    if ($isDryRun) {
        $desc = if ($null -ne $cur) { "'$cur'" } else { '<отсутствует>' }
        Write-Host "  [ПРОВЕРКА] $($s.Name): $desc -> '$($s.Value)' ($($s.Kind))$note" -ForegroundColor Yellow
        $sabStats.AuditPending++
    } else {
        Set-ItemProperty -LiteralPath $basePath -Name $s.Name -Value $s.Value -Type $s.Kind -Force
        $keyAfter = Get-Item -LiteralPath $basePath
        try {
            $afterVal = $keyAfter.GetValue($s.Name, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
            $afterKind = $keyAfter.GetValueKind($s.Name)
        } finally {
            $keyAfter.Close()
        }
        if (($afterKind -ne $s.Kind) -or ("$afterVal" -ne "$($s.Value)")) {
            Write-Host "  [ОШИБКА] Верификация не пройдена для $($s.Name)" -ForegroundColor Red
            $sabStats.Errors++
            throw "Верификация не пройдена для $basePath\$($s.Name)"
        }
        Write-Host "  [ПРИМЕНЕНО] $($s.Name) = '$($s.Value)' ($($s.Kind))" -ForegroundColor Green
        $sabStats.Applied++
        $changed++
    }
}
} finally {
    if ($baseKey) { $baseKey.Close() }
}

$expPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer'
$expObj = Get-ItemProperty -LiteralPath $expPath -Name 'EnableAutoTray' -ErrorAction SilentlyContinue
$curAutoTray = if ($expObj -and $expObj.PSObject.Properties['EnableAutoTray']) { $expObj.EnableAutoTray } else { $null }
if ($curAutoTray -eq 0) {
    Write-Host "  [УЖЕ НАСТРОЕНО] Explorer\EnableAutoTray уже = '0'" -ForegroundColor DarkGray
    $sabStats.AlreadyValid++
} elseif ($isDryRun) {
    Write-Host "  [ПРОВЕРКА] Explorer\EnableAutoTray: '$curAutoTray' -> '0' (DWord)" -ForegroundColor Yellow
    $sabStats.AuditPending++
} else {
    Set-ItemProperty -LiteralPath $expPath -Name 'EnableAutoTray' -Value 0 -Type DWord -Force
    $afterExpObj = Get-ItemProperty -LiteralPath $expPath -Name 'EnableAutoTray' -ErrorAction SilentlyContinue
    $afterAutoTray = if ($afterExpObj -and $afterExpObj.PSObject.Properties['EnableAutoTray']) { $afterExpObj.EnableAutoTray } else { $null }
    if ($afterAutoTray -ne 0) {
        Write-Host "  [ОШИБКА] Верификация Explorer\EnableAutoTray не пройдена" -ForegroundColor Red
        $sabStats.Errors++
        throw 'Верификация Explorer\EnableAutoTray не пройдена'
    }
    Write-Host "  [ПРИМЕНЕНО] Explorer\EnableAutoTray = '0' (Всегда отображать все значки)" -ForegroundColor Green
    $sabStats.Applied++
    $changed++
}

if (-not $isDryRun -and $changed -gt 0) {
    Write-Host "Перезапуск explorer.exe для применения настроек ($changed изм.)..." -ForegroundColor Cyan
    Get-Process -Name 'explorer' -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 1
    if (-not (Get-Process -Name 'explorer' -ErrorAction SilentlyContinue)) {
        Start-Process 'explorer.exe'
    }
}

$scriptSw.Stop()
$icSab = [System.Globalization.CultureInfo]::InvariantCulture
$elapsedSab = ([math]::Round($scriptSw.Elapsed.TotalSeconds, 1)).ToString('0.0', $icSab)
$totalSab = $sabStats.Applied + $sabStats.AlreadyValid + $sabStats.AuditPending + $sabStats.Errors
$denomSab = [math]::Max(1, $totalSab)
$pctSab = ([math]::Round((($sabStats.Applied + $sabStats.AlreadyValid + $sabStats.AuditPending) / $denomSab) * 100, 1)).ToString('0.#', $icSab)
$modeRuSab = if ($Mode -eq 'Audit') { 'ПРОВЕРКА' } else { 'ПРИМЕНЕНИЕ' }
$verdictSab = if ($sabStats.Errors -gt 0) { 'С ОШИБКАМИ' } else { 'УСПЕШНО' }
$vColSab = if ($sabStats.Errors -gt 0) { 'Red' } else { 'Green' }

$sabRows = New-Object System.Collections.Generic.List[object]
$sabRows.Add([pscustomobject]@{ Label = 'Всего проверено параметров';     Value = "$totalSab"; Color = 'White' })
$sabRows.Add([pscustomobject]@{ Label = 'Успешно применено';              Value = "$($sabStats.Applied)"; Color = 'Green' })
$sabRows.Add([pscustomobject]@{ Label = 'Уже имело правильные значения';  Value = "$($sabStats.AlreadyValid)"; Color = 'Gray' })
if ($Mode -eq 'Audit') {
    $sabRows.Add([pscustomobject]@{ Label = 'Ожидает применения';         Value = "$($sabStats.AuditPending)"; Color = 'Yellow' })
}
$sabRows.Add([pscustomobject]@{ Label = 'Ошибок / не применилось';        Value = "$($sabStats.Errors)"; Color = $(if ($sabStats.Errors -gt 0) { 'Red' } else { 'Green' }) })
$sabRows.Add([pscustomobject]@{ Label = 'Процент успешной проверки';      Value = ("{0}% | Время: {1} сек" -f $pctSab, $elapsedSab); Color = 'Cyan' })
$sabRows.Add([pscustomobject]@{ Label = 'Итоговый статус';                Value = $verdictSab; Color = $vColSab })
Write-StatSection -Title ("ЖИВАЯ СТАТИСТИКА STARTALLBACK ({0})" -f $modeRuSab) -Rows $sabRows -LabelWidth 30 -LineWidth 78
Write-Host ''
