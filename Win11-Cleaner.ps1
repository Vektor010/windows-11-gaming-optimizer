# ==============================================================================
# Gaming & System Optimizer - Комплексная очистка кэшей, временных файлов и логов
# Совместимость: Windows PowerShell 5.1 / .NET Framework 4.8
# ==============================================================================
param(
    [switch]$DryRun,
    [switch]$KeepShaders,
    [switch]$IncludeRecycleBin,
    [switch]$NoPause,
    [ValidateSet('Auto', 'RU', 'EN')]
    [string]$Lang = 'Auto'
)

$script:IsEn = switch ($Lang) {
    'EN' { $true }
    'RU' { $false }
    default { [System.Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName -ine 'ru' }
}

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Continue'
$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
[Console]::InputEncoding  = $utf8NoBom
[Console]::OutputEncoding = $utf8NoBom
$OutputEncoding           = $utf8NoBom
$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'
try { if ([Environment]::UserInteractive) { & chcp.com 65001 2>$null | Out-Null } } catch {}
$ic = [System.Globalization.CultureInfo]::InvariantCulture
$script:Sw = [System.Diagnostics.Stopwatch]::StartNew()

function Write-StatSection {
    param(
        [Parameter(Mandatory)][string]$Title,
        [Parameter(Mandatory)][object[]]$Rows,
        [int]$LabelWidth = 32,
        [int]$LineWidth  = 80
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

function Get-DirBytes {
    param(
        [Parameter(Mandatory)][string]$Path,
        [string]$Filter = '*'
    )
    if (-not (Test-Path -LiteralPath $Path)) { return [int64]0 }
    try {
        $sum = [int64]0
        foreach ($f in (Get-ChildItem -LiteralPath $Path -Filter $Filter -Recurse -File -Force -ErrorAction SilentlyContinue)) {
            $sum += $f.Length
        }
        return $sum
    } catch {
        return [int64]0
    }
}

function Clear-CleanTargets {
    param(
        [Parameter(Mandatory)][string]$CategoryName,
        [Parameter(Mandatory)][string[]]$Paths,
        [string]$Filter = '*',
        [switch]$DryRun
    )
    $dirsTouched = 0
    $freedBytes  = [int64]0

    foreach ($p in $Paths) {
        if (-not $p -or -not (Test-Path -LiteralPath $p)) { continue }
        $beforeBytes = Get-DirBytes -Path $p -Filter $Filter
        if ($beforeBytes -eq 0 -and -not (Get-ChildItem -LiteralPath $p -Filter $Filter -Force -ErrorAction SilentlyContinue | Select-Object -First 1)) {
            continue
        }
        $dirsTouched++
        if ($DryRun) {
            $freedBytes += $beforeBytes
            $mbTxt = Format-MB -Bytes $beforeBytes -Culture $ic
            Write-Host $(if ($script:IsEn) { "  [AUDIT] Will clean: {0} ({1})" -f $p, $mbTxt } else { "  [AUDIT] Будет очищен: {0} ({1})" -f $p, $mbTxt }) -ForegroundColor Yellow
            continue
        }
        try {
            if ($Filter -eq '*') {
                $scriptRootNorm = if ($PSScriptRoot) { $PSScriptRoot.TrimEnd('\') } else { '' }
                Get-ChildItem -LiteralPath $p -Force -ErrorAction SilentlyContinue | Where-Object {
                    $itemFull = $_.FullName.TrimEnd('\')
                    -not ($scriptRootNorm -and ($scriptRootNorm -eq $itemFull -or $scriptRootNorm.StartsWith($itemFull + '\', [System.StringComparison]::OrdinalIgnoreCase)))
                } | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
            } else {
                Get-ChildItem -LiteralPath $p -Filter $Filter -Recurse -File -Force -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
            }
        } catch {}
        $afterBytes = Get-DirBytes -Path $p -Filter $Filter
        $delta = [math]::Max([int64]0, ($beforeBytes - $afterBytes))
        $freedBytes += $delta
        $mbTxt = Format-MB -Bytes $delta -Culture $ic
        Write-Host $(if ($script:IsEn) { "  [+] Cleaned: {0} (-{1})" -f $p, $mbTxt } else { "  [+] Очищен: {0} (-{1})" -f $p, $mbTxt }) -ForegroundColor Green
    }

    if ($dirsTouched -eq 0) {
        Write-Host ("  [OK] {0}: уже чисто." -f $CategoryName) -ForegroundColor DarkGray
    }

    return [pscustomobject]@{
        Dirs  = $dirsTouched
        Bytes = $freedBytes
    }
}

function Format-MB {
    param([int64]$Bytes, [System.Globalization.CultureInfo]$Culture)
    $unit = if ($script:IsEn) { ' MB' } else { ' МБ' }
    return (([math]::Round($Bytes / 1MB, 2)).ToString('0.00', $Culture) + $unit)
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host '[WARN] Скрипт запущен без прав администратора — системные каталоги Windows могут быть недоступны.' -ForegroundColor Yellow
}

$sysDrive = Get-PSDrive -Name ($env:SystemDrive.TrimEnd(':')) -ErrorAction SilentlyContinue
$freeBeforeBytes = if ($sysDrive) { [int64]$sysDrive.Free } else { [int64]0 }

$modeTag = if ($DryRun) { 'ПРОВЕРКА' } else { 'ОЧИСТКА' }
Write-Host "[INFO] Запуск комплексной очистки системы ($modeTag)..." -ForegroundColor Cyan

$runningBlockers = @(Get-Process -Name 'cs2', 'steam', 'Discord' -ErrorAction SilentlyContinue | Select-Object -ExpandProperty ProcessName -Unique)
if ($runningBlockers.Count -gt 0) {
    $procList = $runningBlockers -join ', '
    Write-Host "[WARN] Запущены программы: $procList — часть заблокированных файлов кэша будет пропущена. Для полной очистки закройте их заранее." -ForegroundColor Yellow
}

# [1/7] DNS
Write-Host '[1/7] Сброс локального кэша DNS (Clear-DnsClientCache)...' -ForegroundColor Yellow
if ($DryRun) {
    Write-Host '  [AUDIT] Кэш DNS-клиента будет сброшен.' -ForegroundColor Yellow
    $dnsState = 'Ожидает сброса'
} else {
    try {
        Clear-DnsClientCache -ErrorAction Stop
        Write-Host '  [+] Кэш DNS-клиента очищен.' -ForegroundColor Green
        $dnsState = 'Сброшен'
    } catch {
        Write-Host "  [WARN] Не удалось сбросить кэш DNS: $($_.Exception.Message)" -ForegroundColor Yellow
        $dnsState = 'Ошибка'
    }
}

# [2/7] Шейдеры DirectX, NVIDIA и AMD
Write-Host '[2/7] Кэши шейдеров DirectX, NVIDIA и AMD...' -ForegroundColor Yellow
$shaderPaths = @(
    "$env:LOCALAPPDATA\D3DSCache",
    "$env:LOCALAPPDATA\NVIDIA\DXCache",
    "$env:LOCALAPPDATA\NVIDIA\GLCache",
    "$env:LOCALAPPDATA\NVIDIA\OptixCache",
    "$env:LOCALAPPDATA\NVIDIA Corporation\NV_Cache",
    "$env:ProgramData\NVIDIA Corporation\NV_Cache",
    "$env:APPDATA\NVIDIA\ComputeCache",
    "$env:LOCALAPPDATA\AMD\DxCache",
    "$env:LOCALAPPDATA\AMD\DxcCache",
    "$env:LOCALAPPDATA\AMD\VkCache"
)
if ($KeepShaders) {
    Write-Host '  [SKIP] Пропущено по флагу -KeepShaders.' -ForegroundColor DarkGray
    $resShaders = [pscustomobject]@{ Dirs = 0; Bytes = [int64]0 }
} else {
    $resShaders = Clear-CleanTargets -CategoryName 'Шейдеры DirectX/GPU' -Paths $shaderPaths -DryRun:$DryRun
}

# [3/7] Временные файлы (Temp + Thumbcache)
Write-Host '[3/7] Временные файлы Windows, пользователя и кэш эскизов...' -ForegroundColor Yellow
$tempPaths = @(
    $env:TEMP,
    "$env:SystemRoot\Temp",
    "$env:LOCALAPPDATA\Temp"
) | Select-Object -Unique
$resTemp = Clear-CleanTargets -CategoryName 'Временные файлы Temp' -Paths $tempPaths -DryRun:$DryRun
$resThumbs = Clear-CleanTargets -CategoryName 'Кэш эскизов (thumbcache)' -Paths @("$env:LOCALAPPDATA\Microsoft\Windows\Explorer") -Filter 'thumbcache_*.db' -DryRun:$DryRun

# [4/7] Кэш Windows Update и Delivery Optimization
Write-Host '[4/7] Кэш загрузок Windows Update и Delivery Optimization...' -ForegroundColor Yellow
$wuPaths = @(
    "$env:SystemRoot\SoftwareDistribution\DeliveryOptimization",
    "$env:SystemRoot\SoftwareDistribution\Download"
)
$resWu = Clear-CleanTargets -CategoryName 'Windows Update / DO' -Paths $wuPaths -DryRun:$DryRun

# [5/7] Отчёты об ошибках (WER), дампы сбоев и старые логи обновлений
Write-Host '[5/7] Дампы сбоев (CrashDumps), отчёты WER и логи обновлений...' -ForegroundColor Yellow
$dumpPaths = @(
    "$env:LOCALAPPDATA\CrashDumps",
    "$env:ProgramData\Microsoft\Windows\WER\ReportArchive",
    "$env:ProgramData\Microsoft\Windows\WER\ReportQueue",
    "$env:ProgramData\Microsoft\Windows\WER\Temp",
    "$env:LOCALAPPDATA\Microsoft\Windows\WER\ReportArchive",
    "$env:LOCALAPPDATA\Microsoft\Windows\WER\ReportQueue",
    "$env:SystemRoot\Minidump",
    "$env:SystemRoot\Logs\CBS",
    "$env:SystemRoot\Logs\DISM",
    "$env:SystemRoot\Logs\MoSetup"
)
$resDumps = Clear-CleanTargets -CategoryName 'Дампы / WER / Логи' -Paths $dumpPaths -DryRun:$DryRun

# [6/7] Безопасная очистка кэшей программ (без паролей, сессий, истории и закладок)
Write-Host '[6/7] Кэши приложений (Steam, Edge, Discord, NVIDIA логи — без сброса входов)...' -ForegroundColor Yellow
$appCachePaths = @(
    "$env:LOCALAPPDATA\Steam\htmlcache",
    "${env:ProgramFiles(x86)}\Steam\appcache\httpcache",
    "${env:ProgramFiles(x86)}\Steam\logs",
    "${env:ProgramFiles(x86)}\Steam\dumps",
    "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache\Cache_Data",
    "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Code Cache",
    "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\GPUCache",
    "$env:APPDATA\discord\Cache\Cache_Data",
    "$env:APPDATA\discord\Code Cache",
    "$env:APPDATA\discord\GPUCache",
    "$env:ProgramData\NVIDIA Corporation\Downloader"
)
$resApps = Clear-CleanTargets -CategoryName 'Кэши приложений' -Paths $appCachePaths -DryRun:$DryRun

# [7/7] Системные журналы событий Windows (Event Logs)
Write-Host '[7/7] Очистка журналов событий Windows (Event Logs)...' -ForegroundColor Yellow
$clearedLogs = 0
$channels = @(& wevtutil el 2>$null)
if ($DryRun) {
    $clearedLogs = $channels.Count
    Write-Host ("  [AUDIT] Будет очищено каналов Event Log: {0}" -f $clearedLogs) -ForegroundColor Yellow
} else {
    foreach ($chan in $channels) {
        & wevtutil cl "$chan" 2>$null
        if ($LASTEXITCODE -eq 0) { $clearedLogs++ }
    }
    Write-Host ("  [+] Журналы событий очищены ({0} каналов)." -f $clearedLogs) -ForegroundColor Green
}

if ($IncludeRecycleBin) {
    if ($DryRun) {
        Write-Host '  [AUDIT] Корзина будет очищена (-IncludeRecycleBin).' -ForegroundColor Yellow
    } else {
        Clear-RecycleBin -Force -ErrorAction SilentlyContinue
        Write-Host '  [+] Корзина очищена.' -ForegroundColor Green
    }
}

$totalFreedBytes = $resShaders.Bytes + $resTemp.Bytes + $resThumbs.Bytes + $resWu.Bytes + $resDumps.Bytes + $resApps.Bytes
$sysDriveAfter = Get-PSDrive -Name ($env:SystemDrive.TrimEnd(':')) -ErrorAction SilentlyContinue
$freeAfterBytes = if ($sysDriveAfter) { [int64]$sysDriveAfter.Free } else { $freeBeforeBytes }

$script:Sw.Stop()
$elapsedCl = ([math]::Round($script:Sw.Elapsed.TotalSeconds, 1)).ToString('0.0', $ic)
$freeBeforeGb = ([math]::Round($freeBeforeBytes / 1GB, 2)).ToString('0.00', $ic)
$freeAfterGb  = ([math]::Round($freeAfterBytes / 1GB, 2)).ToString('0.00', $ic)

$clRows = @(
    [pscustomobject]@{ Label = $(if ($script:IsEn) { 'DNS Client Cache' } else { 'Локальный кэш DNS' });                       Value = $(if ($script:IsEn) { if ($DryRun) { 'Pending Flush' } elseif ($dnsState -eq 'Сброшен') { 'Flushed' } else { 'Error' } } else { $dnsState }); Color = 'Green' },
    [pscustomobject]@{ Label = $(if ($script:IsEn) { 'DirectX / GPU Shaders' } else { 'Шейдеры DirectX / GPU' });            Value = ("{0} {1} | {2}" -f $resShaders.Dirs, $(if ($script:IsEn) { 'dirs' } else { 'кат.' }), (Format-MB $resShaders.Bytes $ic)); Color = 'Green' },
    [pscustomobject]@{ Label = $(if ($script:IsEn) { 'Temp Files + Thumbnails' } else { 'Временные файлы + эскизы' });       Value = ("{0} {1} | {2}" -f ($resTemp.Dirs + $resThumbs.Dirs), $(if ($script:IsEn) { 'dirs' } else { 'кат.' }), (Format-MB ($resTemp.Bytes + $resThumbs.Bytes) $ic)); Color = 'Green' },
    [pscustomobject]@{ Label = $(if ($script:IsEn) { 'Windows Update / DO' } else { 'Windows Update / DO' });                Value = ("{0} {1} | {2}" -f $resWu.Dirs, $(if ($script:IsEn) { 'dirs' } else { 'кат.' }), (Format-MB $resWu.Bytes $ic)); Color = 'Green' },
    [pscustomobject]@{ Label = $(if ($script:IsEn) { 'CrashDumps / WER / OS Logs' } else { 'Дампы / WER / Логи ОС' });       Value = ("{0} {1} | {2}" -f $resDumps.Dirs, $(if ($script:IsEn) { 'dirs' } else { 'кат.' }), (Format-MB $resDumps.Bytes $ic)); Color = 'Green' },
    [pscustomobject]@{ Label = $(if ($script:IsEn) { 'Steam / Edge / Discord Cache' } else { 'Кэши Steam / Edge / Discord' }); Value = ("{0} {1} | {2}" -f $resApps.Dirs, $(if ($script:IsEn) { 'dirs' } else { 'кат.' }), (Format-MB $resApps.Bytes $ic)); Color = 'Green' },
    [pscustomobject]@{ Label = $(if ($script:IsEn) { 'Event Logs (channels)' } else { 'Журналы событий (каналов)' });        Value = "$clearedLogs"; Color = 'Green' },
    [pscustomobject]@{ Label = $(if ($script:IsEn) { 'Total Space Freed (est.)' } else { 'Всего освобождено (по оценке)' }); Value = (Format-MB $totalFreedBytes $ic); Color = 'Cyan' },
    [pscustomobject]@{ Label = $(if ($script:IsEn) { "Free Space on Drive $($env:SystemDrive)" } else { "Свободно на диске $($env:SystemDrive)" }); Value = ("{0} GB -> {1} GB" -f $freeBeforeGb, $freeAfterGb); Color = 'White' },
    [pscustomobject]@{ Label = $(if ($script:IsEn) { 'Elapsed Time' } else { 'Время выполнения' });                          Value = ("{0} {1}" -f $elapsedCl, $(if ($script:IsEn) { 's' } else { 'сек' })); Color = 'Cyan' },
    [pscustomobject]@{ Label = $(if ($script:IsEn) { 'Final Status' } else { 'Итоговый статус' });                           Value = $(if ($script:IsEn) { if ($DryRun) { 'AUDIT COMPLETED' } else { 'SUCCESS' } } else { if ($DryRun) { 'ПРОВЕРКА ЗАВЕРШЕНА' } else { 'УСПЕШНО' } }); Color = 'Green' }
)
$clTitle = if ($script:IsEn) { "CLEANUP SUMMARY ({0})" -f $(if ($DryRun) { 'AUDIT' } else { 'CLEAN' }) } else { "ИТОГОВАЯ СТАТИСТИКА ОЧИСТКИ ({0})" -f $modeTag }
Write-StatSection -Title $clTitle -Rows $clRows -LabelWidth 32 -LineWidth 80
Write-Host ''

if (-not $NoPause -and [Environment]::UserInteractive -and -not [Console]::IsInputRedirected) {
    Write-Host $(if ($script:IsEn) { 'Press Enter or Space to close...' } else { 'Нажмите Enter или Пробел, чтобы закрыть окно...' }) -ForegroundColor Cyan
    try {
        do {
            $key = [Console]::ReadKey($true)
        } while ($key.Key -ne [ConsoleKey]::Enter -and $key.Key -ne [ConsoleKey]::Spacebar)
    } catch {
        $null = Read-Host
    }
}
