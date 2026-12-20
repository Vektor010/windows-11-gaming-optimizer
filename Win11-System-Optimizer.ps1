#Requires -Version 5.1
<#
.SYNOPSIS
    Безопасная, идемпотентная настройка и оптимизация Windows 11
    для Windows PowerShell 5.1 (.NET Framework 4.8) с резервным копированием,
    верификацией и контролируемым откатом.

.PARAMETER Mode
    Audit    - только проверка текущего состояния без изменений (dry-run).
    Apply    - создание бэкапа и применение настроек с верификацией (по умолчанию).
    Rollback - откат по последнему (или указанному в -BackupFile) файлу бэкапа.

.PARAMETER IncludeSteam
    Дополнительно применить оригинальный app-guides\Steam-Config.ps1 (если Steam установлен).

.PARAMETER BackupFile
    Путь к конкретному JSON-файлу бэкапа для режима Rollback.
#>

[CmdletBinding()]
param(
    [ValidateSet('Audit', 'Apply', 'Rollback')]
    [string]$Mode = 'Apply',

    [switch]$IncludeSteam,

    [switch]$NoPause,

    [ValidateSet('Auto', 'RU', 'EN')]
    [string]$Lang = 'Auto',

    [string]$BackupFile
)

$script:IsEn = switch ($Lang) {
    'EN' { $true }
    'RU' { $false }
    default { [System.Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName -ine 'ru' }
}

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
[Console]::InputEncoding  = $utf8NoBom
[Console]::OutputEncoding = $utf8NoBom
$OutputEncoding           = $utf8NoBom
$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'
try { if ([Environment]::UserInteractive) { & chcp.com 65001 2>$null | Out-Null } } catch {}

$Root      = $PSScriptRoot
$BackupDir = Join-Path $Root 'backups'
$LogDir    = Join-Path $Root 'logs'
$Utf8Bom   = [System.Text.UTF8Encoding]::new($true)
$Timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$script:RunLogFile     = Join-Path $LogDir ("optimizer_{0}.log" -f (Get-Date -Format 'yyyy-MM-dd'))
$script:InitialLogFile = $null
try {
    if (-not (Test-Path -LiteralPath $LogDir)) {
        New-Item -ItemType Directory -Path $LogDir -Force -ErrorAction Stop | Out-Null
    }
    $initCand = Join-Path $LogDir 'optimizer_initial.log'
    if (-not (Test-Path -LiteralPath $initCand)) {
        $script:InitialLogFile = $initCand
    }
    $hdr = "`r`n=== Run: {0} | Mode: {1} | Build: {2} ===" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Mode, [System.Environment]::OSVersion.Version.Build
    [System.IO.File]::AppendAllText($script:RunLogFile, $hdr + "`r`n", $Utf8Bom)
    if ($script:InitialLogFile) {
        [System.IO.File]::AppendAllText($script:InitialLogFile, $hdr + "`r`n", $Utf8Bom)
    }
} catch {
    $script:RunLogFile = $null
    $script:InitialLogFile = $null
}

$script:QaStats = @{
    Applied        = 0
    Verified       = 0
    Configured     = 0
    AlreadyValid   = 0
    AuditPending   = 0
    NotApplied     = 0
    NotApplicable  = 0
    Conflict       = 0
    Unknown        = 0
    Warnings       = 0
    Errors         = 0
    NotTestable    = 0
    RebootRequired = $false
    UwpFound       = 0
    UwpRemoved     = 0
    UwpRemaining   = 0
}

function Write-Log {
    param(
        [Parameter(Mandatory)][string]$Message,
        [ConsoleColor]$Color = [ConsoleColor]::White
    )
    $t = $Message.Trim()
    if ($t -match 'REBOOT REQUIRED|требуется перезагрузка|НУЖНА ПЕРЕЗАГРУЗКА') {
        $script:QaStats.RebootRequired = $true
    }
    if ($t -match '^\[FAIL\]|^\[ERROR\]|^\[ОШИБКА\]') {
        $script:QaStats.Errors++
    } elseif ($t -match '^\[CONFLICT\]') {
        $script:QaStats.Conflict++
        $script:QaStats.Warnings++
    } elseif ($t -match '^\[UNKNOWN\]') {
        $script:QaStats.Unknown++
        $script:QaStats.Warnings++
    } elseif ($t -match '^\[WARN\]|^\[WARNING\]|^\[ВНИМАНИЕ\]') {
        $script:QaStats.Warnings++
    } elseif ($t -match '^\[VERIFIED\]') {
        $script:QaStats.Verified++
    } elseif ($t -match '^\[APPLIED\]|^\[PASS\]|^\[SET\]|^\[ПРИМЕНЕНО\]') {
        $script:QaStats.Applied++
        $script:QaStats.Verified++
    } elseif ($t -match '^\[CONFIGURED\]|^\[SKIPPED\]|^\[OK\]|^\[УЖЕ НАСТРОЕНО\]') {
        $script:QaStats.Configured++
        $script:QaStats.AlreadyValid++
    } elseif ($t -match '^\[AUDIT\]|^\[ПРОВЕРКА\]') {
        $script:QaStats.AuditPending++
    } elseif ($t -match '^\[NOT APPLICABLE\]|^\[NOT TESTABLE\]|^\[SKIP\]|^\[ПРОПУЩЕНО\]') {
        $script:QaStats.NotApplicable++
        $script:QaStats.NotTestable++
    }
    if ($script:IsEn) {
        $enMsg = $Message `
            -replace '\[PASS\]\[REBOOT REQUIRED\]', '[APPLIED][REBOOT REQUIRED]' `
            -replace '\[PASS\]|\[SET\]', '[APPLIED]' `
            -replace '\[SKIPPED\]|\[OK\]', '[VALID]' `
            -replace '\[AUDIT\]', '[CHECK]' `
            -replace '\[WARN\]|\[WARNING\]', '[WARNING]' `
            -replace '\[FAIL\]|\[ERROR\]', '[ERROR]' `
            -replace '\[NOT APPLICABLE\]|\[NOT TESTABLE\]|\[SKIP\]', '[SKIPPED]' `
            -replace '\[RESTORE\]', '[RESTORED]' `
            -replace 'уже = ', 'already = ' `
            -replace 'отсутствует', 'absent' `
            -replace 'Будет удалён ', 'Will remove ' `
            -replace 'Будет установлен/обновлён ', 'Will install/update ' `
            -replace 'Будет отключён ', 'Will disable ' `
            -replace 'уже установлен и актуален', 'already installed and up to date' `
            -replace 'уже установлен', 'already installed' `
            -replace 'уже настроены', 'already configured' `
            -replace 'уже актуален', 'already up to date' `
            -replace 'уже отключён', 'already disabled' `
            -replace 'уже отключено', 'already disabled' `
            -replace 'уже включена', 'already enabled' `
            -replace 'уже включён', 'already enabled' `
            -replace 'уже отсутствует в системе', 'already absent' `
            -replace 'уже \(', 'already (' `
            -replace 'Служба ', 'Service ' `
            -replace ' уже Stopped и Disabled\.', ' already Stopped and Disabled.' `
            -replace ' уже Stopped и Manual\.', ' already Stopped and Manual.' `
            -replace 'отсутствует в системе\.', 'not present on this OS.' `
            -replace 'Задача ', 'Task ' `
            -replace 'уже Disabled\.', 'already Disabled.' `
            -replace 'Часовой пояс уже = ', 'Timezone already = ' `
            -replace 'Системное время уже точно: расхождение ', 'System time accurate: offset ' `
            -replace ' сек ', ' s ' `
            -replace ' мс\)', ' ms)' `
            -replace 'Целевой UWP-хлам уже отсутствует в системе\.', 'Target UWP bloatware already absent.' `
            -replace 'Лишний автозапуск \(OneDrive / MicrosoftEdgeAutoLaunch\) отсутствует\.', 'Extra startup entries (OneDrive / EdgeAutoLaunch) absent.' `
            -replace 'Глобальный Segment Heap\\Enabled отсутствует \(штатный режим по стандарту оптимизации\)\.', 'Global Segment Heap\Enabled absent (default mode).' `
            -replace 'MPO уже включён \(OverlayTestMode отсутствует\)\.', 'MPO already enabled (OverlayTestMode absent).' `
            -replace 'Защита от подделки \(Tamper Protection\)', 'Tamper Protection' `
            -replace 'не найден \(', 'not found (' `
            -replace 'пропущено, чтобы не создавать мёртвые ключи\.', 'skipped cleanly.' `
            -replace 'Профиль ', 'Profile ' `
            -replace 'уже применено \(хеш совпадает\)\.', 'already applied (hash match).' `
            -replace 'Мастер настройка и профили питания\.\.\.', 'Power plan & hibernation...' `
            -replace 'Политики реестра \(UWP, GameDVR, Анимации, Подсказки, Телеметрия\)\.\.\.', 'Registry policies (UWP, GameDVR, Animations, Privacy, Telemetry)...' `
            -replace 'Проверка MemoryCompression\.\.\.', 'Checking MemoryCompression...' `
            -replace 'Проверка задач планировщика и служб\.\.\.', 'Checking scheduled tasks & services...' `
            -replace 'Проверка Steam\.\.\.', 'Checking Steam...' `
            -replace 'Проверка Windows Photo Viewer \(PhotoViewer\.dll\)\.\.\.', 'Checking Windows Photo Viewer (PhotoViewer.dll)...'
        $line = "[{0:HH:mm:ss}] {1}" -f (Get-Date), $enMsg
    } else {
        $ruMsg = $Message `
            -replace '\[PASS\]\[REBOOT REQUIRED\]', '[ПРИМЕНЕНО][НУЖНА ПЕРЕЗАГРУЗКА]' `
            -replace '\[PASS\]', '[ПРИМЕНЕНО]' `
            -replace '\[SET\]', '[ПРИМЕНЕНО]' `
            -replace '\[SKIPPED\]', '[УЖЕ НАСТРОЕНО]' `
            -replace '\[OK\]', '[УЖЕ НАСТРОЕНО]' `
            -replace '\[AUDIT\]', '[ПРОВЕРКА]' `
            -replace '\[WARN\]|\[WARNING\]', '[ВНИМАНИЕ]' `
            -replace '\[FAIL\]|\[ERROR\]', '[ОШИБКА]' `
            -replace '\[NOT APPLICABLE\]|\[NOT TESTABLE\]|\[SKIP\]', '[ПРОПУЩЕНО]' `
            -replace '\[INFO\]', '[ИНФО]' `
            -replace '\[RESTORE\]', '[ВОССТАНОВЛЕНО]'
        $line = "[{0:HH:mm:ss}] {1}" -f (Get-Date), $ruMsg
    }
    Write-Host $line -ForegroundColor $Color
    if ($script:RunLogFile) {
        try { [System.IO.File]::AppendAllText($script:RunLogFile, $line + "`r`n", $Utf8Bom) } catch {}
    }
    if ($script:InitialLogFile) {
        try { [System.IO.File]::AppendAllText($script:InitialLogFile, $line + "`r`n", $Utf8Bom) } catch {}
    }
}

function Write-SectionBanner {
    param(
        [int]$Step,
        [int]$Total,
        [string]$Title
    )
    $pct = [math]::Min(100, [math]::Round(($Step / $Total) * 100))
    Write-Progress -Activity "Win11-System-Optimizer ($Mode)" -Status "[$Step/$Total] $Title" -PercentComplete $pct
    Write-Host ''
    Write-Host ('--------------------------------------------------------------------') -ForegroundColor DarkCyan
    Write-Log ("[{0}/{1}] {2}" -f $Step, $Total, $Title) Cyan
}

function Test-IsAdministrator {
    $identity  = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Invoke-CheckedExe {
    param(
        [Parameter(Mandatory)][string]$File,
        [string[]]$Arguments = @()
    )
    $output = (& $File @Arguments 2>&1 | Out-String).Trim()
    if ($LASTEXITCODE -ne 0) {
        throw "$File завершился с кодом ${LASTEXITCODE}: $output"
    }
    return $output
}

function Get-RegState {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Name
    )
    if (-not (Test-Path -LiteralPath $Path)) {
        return [pscustomobject]@{ KeyExists = $false; ValueExists = $false; Value = $null; Kind = $null }
    }
    try {
        $key = Get-Item -LiteralPath $Path -ErrorAction Stop
    } catch [System.Security.SecurityException], [System.UnauthorizedAccessException] {
        return [pscustomobject]@{ KeyExists = $true; ValueExists = $false; Value = $null; Kind = $null; AccessDenied = $true }
    }
    try {
        $val = $key.GetValue($Name, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
        if ($null -eq $val) {
            return [pscustomobject]@{ KeyExists = $true; ValueExists = $false; Value = $null; Kind = $null }
        }
        $kind = $key.GetValueKind($Name).ToString()
        return [pscustomobject]@{ KeyExists = $true; ValueExists = $true; Value = $val; Kind = $kind }
    } finally {
        $key.Close()
    }
}

function Set-RegVerified {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Name,
        [Parameter(Mandatory)]$Value,
        [Parameter(Mandatory)][Microsoft.Win32.RegistryValueKind]$Kind,
        [AllowEmptyCollection()][Parameter(Mandatory)][System.Collections.Generic.List[object]]$BackupList,
        [switch]$DryRun,
        [switch]$RebootRequired,
        [switch]$DefaultWhenAbsent
    )
    $dispName = if ($Name -eq '') { '(Default)' } else { $Name }
    $before = Get-RegState -Path $Path -Name $Name
    if ($before.PSObject.Properties['AccessDenied'] -and $before.AccessDenied) {
        Write-Log "  [UNKNOWN] Нет прав на чтение (защищено системой): $Path\$dispName" DarkGray
        return
    }
    if (-not $before.ValueExists -and $DefaultWhenAbsent) {
        Write-Log "  [CONFIGURED] $Path\$dispName = <отсутствует = штатный дефолт Windows>" DarkGray
        return
    }
    $alreadyOk = $before.ValueExists -and ($before.Kind -eq $Kind.ToString()) -and ("$($before.Value)" -eq "$Value")

    if ($alreadyOk) {
        Write-Log "  [CONFIGURED] $Path\$dispName уже = $Value ($Kind)" DarkGray
        return
    }

    if ($DryRun) {
        $curDesc = if ($before.ValueExists) { "$($before.Value) ($($before.Kind))" } else { '<отсутствует>' }
        Write-Log "  [AUDIT] $Path\$dispName : $curDesc -> $Value ($Kind)" Yellow
        return
    }

    try {
        if (-not $before.KeyExists) {
            New-Item -Path $Path -Force -ErrorAction Stop | Out-Null
        }
        $psName = if ($Name -eq '') { '(default)' } else { $Name }
        Set-ItemProperty -LiteralPath $Path -Name $psName -Value $Value -Type $Kind -Force -ErrorAction Stop
    } catch [System.Security.SecurityException], [System.UnauthorizedAccessException] {
        Write-Log "  [SKIP] Нет прав на запись (защищено системой): $Path\$dispName" Yellow
        return
    }

    $BackupList.Add([pscustomobject]@{
        Type        = 'Registry'
        Path        = $Path
        Name        = $Name
        KeyExists   = $before.KeyExists
        ValueExists = $before.ValueExists
        Value       = $before.Value
        Kind        = $before.Kind
    })

    $after = Get-RegState -Path $Path -Name $Name
    if (-not $after.ValueExists -or ($after.Kind -ne $Kind.ToString()) -or ("$($after.Value)" -ne "$Value")) {
        Write-Log "  [FAIL] Верификация реестра не пройдена для $Path\$dispName" Red
        throw "Верификация реестра не пройдена для $Path\$dispName"
    }
    $tag = if ($RebootRequired) { '[PASS][REBOOT REQUIRED]' } else { '[PASS]' }
    Write-Log "  $tag $Path\$dispName = $Value ($Kind)" Green
}

function Get-PowerAcSetting {
    param(
        [Parameter(Mandatory)][string]$SubGroup,
        [Parameter(Mandatory)][string]$Setting
    )
    try {
        $q = & powercfg.exe /qh SCHEME_CURRENT $SubGroup $Setting 2>$null | Out-String
        if ($LASTEXITCODE -ne 0) { return $null }
        $matches = [regex]::Matches($q, ':\s*0x([0-9a-fA-F]+)')
        if ($matches.Count -ge 2) {
            return [Convert]::ToInt32($matches[$matches.Count - 2].Groups[1].Value, 16)
        }
        return $null
    } catch {
        return $null
    }
}

function Find-SteamInstallDir {
    $candidates = New-Object System.Collections.Generic.List[string]
    $hkcu = Get-RegState -Path 'HKCU:\Software\Valve\Steam' -Name 'SteamPath'
    if ($hkcu.ValueExists -and $hkcu.Value) { $candidates.Add(("$($hkcu.Value)" -replace '/', '\')) }
    $hkcuExe = Get-RegState -Path 'HKCU:\Software\Valve\Steam' -Name 'SteamExe'
    if ($hkcuExe.ValueExists -and $hkcuExe.Value) {
        $parent = Split-Path -Parent ("$($hkcuExe.Value)" -replace '/', '\')
        if ($parent) { $candidates.Add($parent) }
    }
    foreach ($lmPath in @('HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'HKLM:\SOFTWARE\Valve\Steam')) {
        $reg = Get-RegState -Path $lmPath -Name 'InstallPath'
        if ($reg.ValueExists -and $reg.Value) { $candidates.Add("$($reg.Value)") }
    }
    if (${env:ProgramFiles(x86)}) { $candidates.Add((Join-Path ${env:ProgramFiles(x86)} 'Steam')) }

    foreach ($drv in [System.IO.DriveInfo]::GetDrives()) {
        if ($drv.IsReady -and $drv.DriveType -eq 'Fixed') {
            $candidates.Add((Join-Path $drv.RootDirectory.FullName 'Steam'))
            $candidates.Add((Join-Path $drv.RootDirectory.FullName 'Games\Steam'))
        }
    }

    foreach ($dir in ($candidates | Select-Object -Unique)) {
        if (-not $dir) { continue }
        $exe = Join-Path $dir 'steam.exe'
        if (Test-Path -LiteralPath $exe -PathType Leaf) { return $dir }
    }
    return $null
}

function Get-PEArchMachine {
    param([Parameter(Mandatory)][string]$FilePath)
    $fs = $null; $br = $null
    try {
        $fs = [System.IO.File]::OpenRead($FilePath)
        if ($fs.Length -lt 64) { return 0 }
        $br = New-Object System.IO.BinaryReader($fs)
        $fs.Seek(0x3C, 'Begin') | Out-Null
        $peOffset = $br.ReadInt32()
        if ($peOffset -lt 0 -or ($peOffset + 6) -gt $fs.Length) { return 0 }
        $fs.Seek($peOffset + 4, 'Begin') | Out-Null
        return [int]$br.ReadUInt16()
    } catch {
        return 0
    } finally {
        if ($br) { $br.Close() }
        if ($fs) { $fs.Close() }
    }
}

function Stop-SteamProcessGracefully {
    param([Parameter(Mandatory)][string]$SteamDir)
    $steamProc = Get-Process -Name 'steam' -ErrorAction SilentlyContinue
    if (-not $steamProc) { return }
    $steamExe = Join-Path $SteamDir 'steam.exe'
    if (Test-Path -LiteralPath $steamExe -PathType Leaf) {
        Start-Process -FilePath $steamExe -ArgumentList '-shutdown' -ErrorAction SilentlyContinue
        for ($i = 0; $i -lt 8; $i++) {
            if (-not (Get-Process -Name 'steam' -ErrorAction SilentlyContinue)) { break }
            Start-Sleep -Seconds 1
        }
    }
    Get-Process -Name 'steam', 'steamwebhelper' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 500
}

function Install-NoSteamWebHelper {
    param(
        [Parameter(Mandatory)][string]$SteamDir,
        [Parameter(Mandatory)][AllowEmptyCollection()][System.Collections.IList]$BackupList,
        [switch]$DryRun
    )

    $steamExe = Join-Path $SteamDir 'steam.exe'
    $arch = Get-PEArchMachine -FilePath $steamExe
    if ($arch -ne 0x8664) {
        Write-Log ("  [SKIP] steam.exe не x64 (Machine=0x{0:X4}) — NoSteamWebHelper-Reloaded требует x64 Steam." -f $arch) Yellow
        return
    }

    $sysUmpdc = Join-Path $env:SystemRoot 'System32\umpdc.dll'
    if (-not (Test-Path -LiteralPath $sysUmpdc -PathType Leaf)) {
        Write-Log "  [SKIP] Не найден системный $sysUmpdc." Yellow
        return
    }

    $localProxy = Join-Path $Root 'steam\umpdc.dll'
    $dstProxy = Join-Path $SteamDir 'umpdc.dll'
    $dstSystem = Join-Path $SteamDir 'umpdc_system.dll'

    $srcSysHash = (Get-FileHash -LiteralPath $sysUmpdc -Algorithm SHA256).Hash
    $localValid = (Test-Path -LiteralPath $localProxy -PathType Leaf) -and ((Get-PEArchMachine -FilePath $localProxy) -eq 0x8664)
    $dstProxyValid = (Test-Path -LiteralPath $dstProxy -PathType Leaf) -and ((Get-PEArchMachine -FilePath $dstProxy) -eq 0x8664)
    $dstSysOk = (Test-Path -LiteralPath $dstSystem -PathType Leaf) -and ((Get-FileHash -LiteralPath $dstSystem -Algorithm SHA256).Hash -eq $srcSysHash)

    if ($DryRun) {
        if ($dstProxyValid -and $dstSysOk) {
            Write-Log "  [SKIPPED] NoSteamWebHelper-Reloaded (umpdc.dll + umpdc_system.dll) уже установлен ($SteamDir)." DarkGray
        } else {
            Write-Log "  [AUDIT] Будет установлен/обновлён NoSteamWebHelper-Reloaded в $SteamDir" Yellow
        }
        return
    }

    if ($dstProxyValid -and $dstSysOk) {
        $matchesLocal = (-not $localValid) -or ((Get-FileHash -LiteralPath $dstProxy -Algorithm SHA256).Hash -eq (Get-FileHash -LiteralPath $localProxy -Algorithm SHA256).Hash)
        if ($matchesLocal) {
            Write-Log "  [SKIPPED] NoSteamWebHelper-Reloaded (umpdc.dll + umpdc_system.dll) уже установлен и актуален ($SteamDir)." DarkGray
            return
        }
    }

    $downloadedTmp = $null
    $proxySource = $null
    if ($localValid) {
        $proxySource = $localProxy
    } else {
        $downloadedTmp = Join-Path $env:TEMP ("nswh_umpdc_{0}.dll" -f [guid]::NewGuid().ToString('N'))
        $url = 'https://raw.githubusercontent.com/xowny/NoSteamWebHelper-Reloaded/main/release/steam/umpdc.dll'
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            Invoke-WebRequest -Uri $url -OutFile $downloadedTmp -UseBasicParsing -TimeoutSec 5
            $proxySource = $downloadedTmp
        } catch {
            if (Test-Path -LiteralPath $downloadedTmp) { Remove-Item -LiteralPath $downloadedTmp -Force -ErrorAction SilentlyContinue }
            $downloadedTmp = $null
            Write-Log "  [FAIL] Не удалось скачать свежий umpdc.dll с GitHub и локальный steam\umpdc.dll отсутствует: $($_.Exception.Message)" Yellow
            return
        }
    }

    try {
        if ((Get-PEArchMachine -FilePath $proxySource) -ne 0x8664) {
            Write-Log '  [WARN] Исходный umpdc.dll не прошёл проверку x64 PE-заголовка — пропущено.' Yellow
            return
        }

        $srcProxyHash = (Get-FileHash -LiteralPath $proxySource -Algorithm SHA256).Hash

        $proxyOk = (Test-Path -LiteralPath $dstProxy -PathType Leaf) -and ((Get-FileHash -LiteralPath $dstProxy -Algorithm SHA256).Hash -eq $srcProxyHash)
        $sysOk = $dstSysOk

        if ($proxyOk -and $sysOk) {
            Write-Log "  [SKIPPED] NoSteamWebHelper-Reloaded (umpdc.dll + umpdc_system.dll) уже установлен и актуален ($SteamDir)." DarkGray
            return
        }

        Stop-SteamProcessGracefully -SteamDir $SteamDir

        $pairs = @(
            @{ Src = $proxySource; Dst = $dstProxy; Hash = $srcProxyHash; Name = 'umpdc.dll' },
            @{ Src = $sysUmpdc;    Dst = $dstSystem; Hash = $srcSysHash;  Name = 'umpdc_system.dll' }
        )
        foreach ($p in $pairs) {
            $existed = Test-Path -LiteralPath $p.Dst -PathType Leaf
            $backupCopy = $null
            if ($existed) {
                $backupCopy = Join-Path $BackupDir ("{0}_{1}.bak" -f $p.Name, $Timestamp)
                Copy-Item -LiteralPath $p.Dst -Destination $backupCopy -Force
            }
            $BackupList.Add([pscustomobject]@{
                Type       = 'SteamFile'
                Path       = $p.Dst
                Existed    = $existed
                BackupCopy = $backupCopy
            })
            Copy-Item -LiteralPath $p.Src -Destination $p.Dst -Force
            $actualHash = (Get-FileHash -LiteralPath $p.Dst -Algorithm SHA256).Hash
            if ($actualHash -ne $p.Hash) {
                throw "Ошибка проверки SHA256 после копирования $($p.Dst)"
            }
        }
        Write-Log "  [OK] NoSteamWebHelper-Reloaded (umpdc.dll + umpdc_system.dll) установлен в $SteamDir" Green
    } finally {
        if ($downloadedTmp -and (Test-Path -LiteralPath $downloadedTmp)) {
            Remove-Item -LiteralPath $downloadedTmp -Force -ErrorAction SilentlyContinue
        }
    }
}

function Install-SteamNoCore0Shortcut {
    param(
        [Parameter(Mandatory)][string]$SteamDir,
        [Parameter(Mandatory)][AllowEmptyCollection()][System.Collections.IList]$BackupList,
        [switch]$DryRun
    )

    $cpu = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $cpu) {
        Write-Log '  [SKIP] Не удалось определить CPU для расчёта маски No-Core-0.' Yellow
        return
    }
    $cores = [int]$cpu.NumberOfCores
    $logical = [int]$cpu.NumberOfLogicalProcessors
    $exclude = if ($logical -gt $cores) { 2 } else { 1 }
    if ($logical -le $exclude -or $logical -gt 64) {
        Write-Log "  [SKIP] Конфигурация CPU ($cores/$logical) не подходит для 64-битной маски No-Core-0." Yellow
        return
    }

    $binMask = ('1' * ($logical - $exclude)) + ('0' * $exclude)
    $affinityHex = [Convert]::ToString([Convert]::ToInt64($binMask, 2), 16).ToUpper()

    $batPath = Join-Path $SteamDir 'steam_nocore0.bat'
    $steamExe = Join-Path $SteamDir 'steam.exe'
    $batContent = "@echo off`r`ncd /d `"%~dp0`"`r`nstart `"`" /affinity $affinityHex `"%~dp0steam.exe`"`r`n"
    $iconLoc = "$steamExe,0"

    $batOk = (Test-Path -LiteralPath $batPath -PathType Leaf) -and
        ([System.IO.File]::ReadAllText($batPath, [System.Text.Encoding]::ASCII) -eq $batContent)

    $ws = $null
    try {
        $ws = New-Object -ComObject WScript.Shell

        # Ищем родной ярлык Steam на пользовательском и общем Рабочем столе
        $steamLnk = $null
        foreach ($desk in @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('CommonDesktopDirectory'))) {
            if (-not $desk -or -not (Test-Path -LiteralPath $desk)) { continue }
            $found = Get-ChildItem -LiteralPath $desk -Filter '*.lnk' -ErrorAction SilentlyContinue | Where-Object {
                $scTmp = $ws.CreateShortcut($_.FullName)
                $scTmp.TargetPath -ieq $steamExe -or $scTmp.TargetPath -ieq $batPath
            } | Select-Object -First 1
            if ($found) { $steamLnk = $found.FullName; break }
        }

        if (-not $steamLnk) {
            if (-not $batOk) {
                if ($DryRun) {
                    Write-Log "  [AUDIT] Будет создан $batPath (маска 0x$affinityHex); родной ярлык Steam.lnk на Рабочем столе не найден." Yellow
                } else {
                    $batExisted = Test-Path -LiteralPath $batPath -PathType Leaf
                    $batBackup = if ($batExisted) { $b = Join-Path $BackupDir ("steam_nocore0_bat_{0}.bak" -f $Timestamp); Copy-Item -LiteralPath $batPath -Destination $b -Force; $b } else { $null }
                    $BackupList.Add([pscustomobject]@{ Type = 'SteamFile'; Path = $batPath; Existed = $batExisted; BackupCopy = $batBackup })
                    [System.IO.File]::WriteAllText($batPath, $batContent, [System.Text.Encoding]::ASCII)
                    Write-Log "  [OK] Создан $batPath (маска 0x$affinityHex); ярлык Steam.lnk на Рабочем столе не найден." Green
                }
            } else {
                Write-Log "  [SKIP] $batPath актуален; ярлык Steam.lnk на Рабочем столе не найден." DarkGray
            }
            return
        }

        $existing = $ws.CreateShortcut($steamLnk)
        $lnkOk = ($existing.TargetPath -ieq $batPath) -and ($existing.WorkingDirectory -ieq $SteamDir) -and ($existing.IconLocation -ieq $iconLoc)

        if ($batOk -and $lnkOk) {
            Write-Log "  [SKIP] $batPath и родной ярлык $steamLnk уже настроены (маска 0x$affinityHex)." DarkGray
            return
        }

        if ($DryRun) {
            Write-Log "  [AUDIT] Будут обновлены $batPath (маска 0x$affinityHex) и родной ярлык $steamLnk (цель -> steam_nocore0.bat, иконка -> steam.exe)." Yellow
            return
        }

        if (-not $batOk) {
            $batExisted = Test-Path -LiteralPath $batPath -PathType Leaf
            $batBackup = if ($batExisted) { $b = Join-Path $BackupDir ("steam_nocore0_bat_{0}.bak" -f $Timestamp); Copy-Item -LiteralPath $batPath -Destination $b -Force; $b } else { $null }
            $BackupList.Add([pscustomobject]@{ Type = 'SteamFile'; Path = $batPath; Existed = $batExisted; BackupCopy = $batBackup })
            [System.IO.File]::WriteAllText($batPath, $batContent, [System.Text.Encoding]::ASCII)
        }

        if (-not $lnkOk) {
            $backupCopy = Join-Path $BackupDir ("Steam_lnk_{0}.bak" -f $Timestamp)
            Copy-Item -LiteralPath $steamLnk -Destination $backupCopy -Force
            $BackupList.Add([pscustomobject]@{
                Type       = 'SteamFile'
                Path       = $steamLnk
                Existed    = $true
                BackupCopy = $backupCopy
            })

            $existing.TargetPath = $batPath
            $existing.Arguments = ''
            $existing.WorkingDirectory = $SteamDir
            $existing.IconLocation = $iconLoc
            $existing.WindowStyle = 7
            $existing.Save()
        }
        Write-Log "  [OK] Создан $batPath и обновлён родной ярлык $steamLnk (маска 0x$affinityHex, иконка steam.exe)" Green
    } finally {
        if ($ws) { [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($ws) }
    }
}

function Invoke-SteamConfigInline {
    param(
        [Parameter(Mandatory)][string]$SteamDir,
        [Parameter(Mandatory)][string[]]$VdfPaths,
        [switch]$DryRun
    )

    $vdfCode = @'
class VdfNode { [System.Collections.Generic.List[object]]$entries = [System.Collections.Generic.List[object]]::new() }
class VdfEntry {
    [string]$kind; [string]$name; [string]$value; [VdfNode]$node
    VdfEntry([string]$kind, [string]$name, [string]$value, [VdfNode]$node) {
        $this.kind = $kind; $this.name = $name; $this.value = $value; $this.node = $node
    }
}
'@
    if (-not ('VdfNode' -as [type])) { Invoke-Expression $vdfCode }

    function Read-VdfStr([string]$t, [ref]$p) {
        $ch = [System.Collections.Generic.List[char]]::new(); $null = $p.Value++
        while ($p.Value -lt $t.Length) {
            $c = $t[$p.Value]
            if ($c -eq '\') {
                if ($p.Value + 1 -ge $t.Length) { throw 'unterminated escape' }
                $p.Value++; $ch.Add($t[$p.Value]); $null = $p.Value++; continue
            }
            if ($c -eq '"') { $null = $p.Value++; return -join $ch }
            $ch.Add($c); $null = $p.Value++
        }
        throw 'unterminated string'
    }
    function Skip-VdfWs([string]$t, [ref]$p) {
        while ($p.Value -lt $t.Length) {
            $c = $t[$p.Value]
            if ([char]::IsWhiteSpace($c)) { $null = $p.Value++; continue }
            if ($c -eq '/' -and $p.Value + 1 -lt $t.Length -and $t[$p.Value + 1] -eq '/') {
                while ($p.Value -lt $t.Length -and $t[$p.Value] -notin "`r", "`n") { $null = $p.Value++ }
                continue
            }
            break
        }
    }
    function Parse-VdfObj([string]$t, [ref]$p) {
        $n = [VdfNode]::new()
        while ($true) {
            Skip-VdfWs $t $p
            if ($p.Value -ge $t.Length) { throw 'unexpected EOF' }
            if ($t[$p.Value] -eq '}') { $null = $p.Value++; return $n }
            if ($t[$p.Value] -ne '"') { throw "expected key at $($p.Value)" }
            $nm = Read-VdfStr $t $p; Skip-VdfWs $t $p
            if ($p.Value -ge $t.Length) { throw "missing value for '$nm'" }
            if ($t[$p.Value] -eq '{') {
                $null = $p.Value++
                $n.entries.Add([VdfEntry]::new('block', $nm, $null, (Parse-VdfObj $t $p)))
                continue
            }
            if ($t[$p.Value] -ne '"') { throw "expected string or block for '$nm'" }
            $n.entries.Add([VdfEntry]::new('value', $nm, (Read-VdfStr $t $p), $null))
        }
    }
    function Parse-VdfTree([string]$t) {
        $p = 0; Skip-VdfWs $t ([ref]$p)
        $nm = Read-VdfStr $t ([ref]$p); Skip-VdfWs $t ([ref]$p)
        $p++
        $tr = [pscustomobject]@{ name = $nm; node = Parse-VdfObj $t ([ref]$p) }
        $tr
    }
    function Esc-Vdf([string]$s) { $s.Replace('\', '\\').Replace('"', '\"') }
    function Write-VdfNode([VdfNode]$n, [int]$d) {
        $ls = [System.Collections.Generic.List[string]]::new(); $pad = "`t" * $d
        foreach ($e in $n.entries) {
            $nm = Esc-Vdf $e.name
            if ($e.kind -eq 'value') { $ls.Add($pad + '"' + $nm + '"' + "`t`t" + '"' + (Esc-Vdf $e.value) + '"'); continue }
            $ls.Add($pad + '"' + $nm + '"'); $ls.Add($pad + '{')
            foreach ($l in Write-VdfNode $e.node ($d + 1)) { $ls.Add($l) }
            $ls.Add($pad + '}')
        }
        $ls
    }
    function Find-VdfEntry([VdfNode]$n, [string]$nm) {
        for ($i = 0; $i -lt $n.entries.Count; $i++) { if ($n.entries[$i].name -ceq $nm) { return $i } }
        -1
    }
    function Get-VdfVal([VdfNode]$n, [string]$nm) {
        $i = Find-VdfEntry $n $nm
        if ($i -ge 0 -and $n.entries[$i].kind -eq 'value') { return $n.entries[$i].value }
        return $null
    }
    function Set-VdfVal([VdfNode]$n, [string]$nm, [string]$val) {
        $i = Find-VdfEntry $n $nm
        if ($i -ge 0) { $n.entries[$i].value = $val; return }
        $n.entries.Add([VdfEntry]::new('value', $nm, $val, $null))
    }
    function Ensure-VdfBlock([VdfNode]$n, [string]$nm) {
        $i = Find-VdfEntry $n $nm
        if ($i -ge 0) { return $n.entries[$i].node }
        $c = [VdfNode]::new(); $n.entries.Add([VdfEntry]::new('block', $nm, $null, $c)); $c
    }

    $vdfSettings = [ordered]@{
        Broadcast     = [ordered]@{ Permissions = '0'; FirstTimeComplete = '1' }
        system        = [ordered]@{
            displayratesasbits = '0'; EnableGameOverlay = '0'
            InGameOverlayRestoreBrowserTabs = '0'; InGameOverlayScreenshotNotification = '0'
            InGameOverlayScreenshotPlaySound = '0'; NetworkingAllowShareIP = '1'
        }
        streaming_v2  = [ordered]@{ EnableStreaming = '0' }
        friends       = [ordered]@{ SignIntoFriends = '0' }
        GameRecording = [ordered]@{ BackgroundRecordMode = '0' }
        news          = [ordered]@{ NotifyAvailableGames = '0' }
        root          = [ordered]@{
            LibraryLowBandwidthMode = '1'; LibraryLowPerfMode = '1'
            LibraryDisableCommunityContent = '1'; ReadyToPlayIncludesStreaming = '0'
            SteamController_Enable_Chord = '0'; Controller_CheckGuideButton = '0'
            SteamController_PSSupport = '0'
        }
        Accessibility = [ordered]@{ ReduceMotion = '1' }
    }

    $steamClosed = $false
    foreach ($vp in $VdfPaths) {
        if (-not (Test-Path -LiteralPath $vp -PathType Leaf)) { continue }
        $txt = [System.IO.File]::ReadAllText($vp, [System.Text.Encoding]::UTF8)
        $tree = Parse-VdfTree $txt
        if ($tree.name -ne 'UserLocalConfigStore') { continue }

        $rootNode = $tree.node
        $needsUpdate = $false
        foreach ($sc in $vdfSettings.Keys) {
            if ($sc -eq 'root') { $nd = $rootNode }
            else {
                $idx = Find-VdfEntry $rootNode $sc
                if ($idx -lt 0) { $needsUpdate = $true; break }
                $nd = $rootNode.entries[$idx].node
            }
            foreach ($k in $vdfSettings[$sc].Keys) {
                if ((Get-VdfVal $nd $k) -cne $vdfSettings[$sc][$k]) { $needsUpdate = $true; break }
            }
            if ($needsUpdate) { break }
        }

        if (-not $needsUpdate) {
            Write-Log "  [SKIP] Конфиг Steam уже актуален: $vp" DarkGray
            continue
        }
        if ($DryRun) {
            Write-Log "  [AUDIT] Будет обновлён $vp (с .bak бэкапом)." Yellow
            continue
        }
        if (-not $steamClosed) {
            Stop-SteamProcessGracefully -SteamDir $SteamDir
            $steamClosed = $true
        }
        foreach ($sc in $vdfSettings.Keys) {
            $nd = if ($sc -eq 'root') { $rootNode } else { Ensure-VdfBlock $rootNode $sc }
            foreach ($k in $vdfSettings[$sc].Keys) { Set-VdfVal $nd $k $vdfSettings[$sc][$k] }
        }
        [System.IO.File]::Copy($vp, "$vp.bak", $true)
        $ls = [System.Collections.Generic.List[string]]::new()
        $ls.Add('"' + (Esc-Vdf $tree.name) + '"'); $ls.Add('{')
        foreach ($l in Write-VdfNode $tree.node 1) { $ls.Add($l) }
        $ls.Add('}')
        $outTxt = [string]::Join("`r`n", $ls) + "`r`n"
        [System.IO.File]::WriteAllText("$vp.tmp", $outTxt, [System.Text.UTF8Encoding]::new($false))
        Move-Item -LiteralPath "$vp.tmp" -Destination $vp -Force
        Write-Log "  [OK] Обновлён конфиг Steam: $vp" Green
    }
}

function Install-NvidiaGlobalProfile {
    param(
        [Parameter(Mandatory)][AllowEmptyCollection()][System.Collections.IList]$BackupList,
        [switch]$DryRun
    )

    $drsDir = Join-Path $env:ProgramData 'NVIDIA Corporation\Drs'
    $nvSvc = Get-Service -Name 'NVDisplay.ContainerLocalSystem' -ErrorAction SilentlyContinue
    if (-not $nvSvc -and -not (Test-Path -LiteralPath $drsDir)) {
        Write-Log '  [SKIP] Драйвер NVIDIA не обнаружен — профиль NV-Global-Gaming.nip пропущен.' DarkGray
        return
    }

    $nipXml = @'
<?xml version="1.0" encoding="utf-16"?>
<ArrayOfProfile>
  <Profile>
    <ProfileName>Base Profile</ProfileName>
    <Executeables />
    <Settings>
      <ProfileSetting>
        <SettingNameInfo>Shader Cache</SettingNameInfo>
        <SettingID>1675263</SettingID>
        <SettingValue>1</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Texture filtering - Negative LOD bias</SettingNameInfo>
        <SettingID>1686376</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo />
        <SettingID>2623616</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo />
        <SettingID>2945366</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Texture filtering - Trilinear optimization</SettingNameInfo>
        <SettingID>3066610</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Sharpening Value</SettingNameInfo>
        <SettingID>3070157</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Sharpening - Denoising Factor</SettingNameInfo>
        <SettingID>3070158</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo />
        <SettingID>4530452</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Sharpening Filter</SettingNameInfo>
        <SettingID>5867816</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>NVIDIA Predefined Sharpen Usage</SettingNameInfo>
        <SettingID>5867849</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Vertical Sync Tear Control</SettingNameInfo>
        <SettingID>5912412</SettingID>
        <SettingValue>2525368439</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Preferred refresh rate</SettingNameInfo>
        <SettingID>6600001</SettingID>
        <SettingValue>1</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>NVIDIA Predefined Ambient Occlusion Usage</SettingNameInfo>
        <SettingID>6701881</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo> </SettingNameInfo>
        <SettingID>6710836</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Ambient Occlusion</SettingNameInfo>
        <SettingID>6714153</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Maximum pre-rendered frames</SettingNameInfo>
        <SettingID>8102046</SettingID>
        <SettingValue>1</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Texture filtering - Anisotropic filter optimization</SettingNameInfo>
        <SettingID>8703344</SettingID>
        <SettingValue>1</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo />
        <SettingID>9303312</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>SILK Smoothness</SettingNameInfo>
        <SettingID>9990737</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Enable sample interleaving (MFAA)</SettingNameInfo>
        <SettingID>10011052</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Vertical Sync</SettingNameInfo>
        <SettingID>11041231</SettingID>
        <SettingValue>138504007</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Sharpening Value for NIS 2.0</SettingNameInfo>
        <SettingID>11250465</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Enable NIS 2.0</SettingNameInfo>
        <SettingID>11250721</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Shader disk cache maximum size</SettingNameInfo>
        <SettingID>11306135</SettingID>
        <SettingValue>4294967295</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Texture filtering - Quality</SettingNameInfo>
        <SettingID>13510289</SettingID>
        <SettingValue>20</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Enable TrueHDR Feature</SettingNameInfo>
        <SettingID>14502139</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo />
        <SettingID>14566042</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Texture filtering - Anisotropic sample optimization</SettingNameInfo>
        <SettingID>15151633</SettingID>
        <SettingValue>1</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Display the VRR Indicator</SettingNameInfo>
        <SettingID>268604728</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo />
        <SettingID>268833313</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Flag to control smooth AFR behavior</SettingNameInfo>
        <SettingID>270198627</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Anisotropic filtering setting</SettingNameInfo>
        <SettingID>270426537</SettingID>
        <SettingValue>1</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>NVIDIA Predefined FXAA Usage</SettingNameInfo>
        <SettingID>271895433</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Power management mode</SettingNameInfo>
        <SettingID>274197361</SettingID>
        <SettingValue>1</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Enable FXAA Indicator</SettingNameInfo>
        <SettingID>275315612</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Enable FXAA</SettingNameInfo>
        <SettingID>276089202</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Enable Ansel</SettingNameInfo>
        <SettingID>276158834</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Antialiasing - Gamma correction</SettingNameInfo>
        <SettingID>276652957</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Antialiasing - Mode</SettingNameInfo>
        <SettingID>276757595</SettingID>
        <SettingValue>1</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>FRL Low Latency</SettingNameInfo>
        <SettingID>277041152</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Frame Rate Limiter</SettingNameInfo>
        <SettingID>277041154</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Background Application Max Frame Rate</SettingNameInfo>
        <SettingID>277041157</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Idle Application Max FPS Limit</SettingNameInfo>
        <SettingID>277041174</SettingID>
        <SettingValue>30</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Idle Application Threshold Time out in seconds</SettingNameInfo>
        <SettingID>277041175</SettingID>
        <SettingValue>501</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Toggle the VRR global feature</SettingNameInfo>
        <SettingID>278196567</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Display the PhysX indicator</SettingNameInfo>
        <SettingID>278196591</SettingID>
        <SettingValue>877871204</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>VRR requested state</SettingNameInfo>
        <SettingID>278196727</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>G-SYNC</SettingNameInfo>
        <SettingID>279476652</SettingID>
        <SettingValue>1</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>G-SYNC</SettingNameInfo>
        <SettingID>279476687</SettingID>
        <SettingValue>1</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Anisotropic filtering mode</SettingNameInfo>
        <SettingID>282245910</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Antialiasing - Transparency Supersampling</SettingNameInfo>
        <SettingID>282364549</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Antialiasing - Setting</SettingNameInfo>
        <SettingID>282555346</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Antialiasing - Behavior Flags</SettingNameInfo>
        <SettingID>283958146</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Antialiasing - Transparency Multisampling</SettingNameInfo>
        <SettingID>284962204</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Enable G-SYNC globally</SettingNameInfo>
        <SettingID>294973784</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Enable overlay</SettingNameInfo>
        <SettingID>543959236</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Antialiasing - Line gamma</SettingNameInfo>
        <SettingID>545898348</SettingID>
        <SettingValue>16</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Maximum frames allowed</SettingNameInfo>
        <SettingID>546199011</SettingID>
        <SettingValue>1</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo />
        <SettingID>549198379</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Threaded optimization</SettingNameInfo>
        <SettingID>549528094</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Triple buffering</SettingNameInfo>
        <SettingID>553505273</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo />
        <SettingID>1306200500</SettingID>
        <SettingValue>7886</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo />
        <SettingID>1343646814</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
    </Settings>
  </Profile>
</ArrayOfProfile>
'@

    $sha = [System.Security.Cryptography.SHA256]::Create()
    $nipHash = ([System.BitConverter]::ToString($sha.ComputeHash([System.Text.Encoding]::Unicode.GetBytes($nipXml)))).Replace('-', '')
    $sha.Dispose()

    $markerPath = 'HKLM:\SOFTWARE\Win11Optimizer'
    $curMarker = Get-RegState -Path $markerPath -Name 'NvGlobalProfileHash'
    if ($curMarker.ValueExists -and ("$($curMarker.Value)" -eq $nipHash)) {
        Write-Log '  [OK] Глобальный профиль NVIDIA (NV-Global-Gaming.nip) уже применён.' DarkGray
        return
    }

    if ($DryRun) {
        Write-Log '  [AUDIT] Будет применён глобальный профиль NVIDIA (NV-Global-Gaming.nip через nvidiaProfileInspector -silentImport).' Yellow
        return
    }

    $tmpWork = Join-Path $env:TEMP ("npi_global_{0}" -f [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmpWork -Force | Out-Null
    try {
        $nipPath = Join-Path $tmpWork 'NV-Global-Gaming.nip'
        [System.IO.File]::WriteAllText($nipPath, $nipXml, [System.Text.Encoding]::Unicode)

        $npiCandidates = @(
            (Join-Path $Root 'nvidia-profiles\nvidiaProfileInspector.exe'),
            (Join-Path $Root 'nvidia\nvidiaProfileInspector.exe')
        )
        $npiExe = $npiCandidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
        if ($npiExe) {
        } else {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            $rel = Invoke-WebRequest -Uri 'https://github.com/Orbmu2k/nvidiaProfileInspector/releases/latest' -UseBasicParsing -TimeoutSec 15
            $tag = $rel.BaseResponse.ResponseUri.AbsoluteUri.Split('/')[-1]
            $assets = (Invoke-WebRequest -Uri "https://github.com/Orbmu2k/nvidiaProfileInspector/releases/expanded_assets/$tag" -UseBasicParsing -TimeoutSec 15).Content
            $m = [regex]::Match($assets, 'href="(/Orbmu2k/nvidiaProfileInspector/releases/download/[^"]+\.zip)"')
            if (-not $m.Success) { throw 'Не найден архив nvidiaProfileInspector.zip на GitHub.' }
            $zipUrl = 'https://github.com' + $m.Groups[1].Value
            $zipFile = Join-Path $tmpWork 'npi.zip'
            Invoke-WebRequest -Uri $zipUrl -OutFile $zipFile -UseBasicParsing -TimeoutSec 30
            Expand-Archive -LiteralPath $zipFile -DestinationPath $tmpWork -Force
            $foundExe = Get-ChildItem -LiteralPath $tmpWork -Filter 'nvidiaProfileInspector.exe' -Recurse -File | Select-Object -First 1
            if (-not $foundExe) { throw 'nvidiaProfileInspector.exe не найден внутри архива.' }
            $npiExe = $foundExe.FullName
        }

        $null = Invoke-CheckedExe $npiExe @('-silentImport', $nipPath)
        Set-RegVerified -Path $markerPath -Name 'NvGlobalProfileHash' -Value $nipHash -Kind String -BackupList $BackupList -DryRun:$false
        Write-Log '  [OK] Глобальный профиль NVIDIA (NV-Global-Gaming.nip) импортирован.' Green
    } catch {
        Write-Log "  [WARN] Не удалось применить NV-Global-Gaming.nip: $($_.Exception.Message)" Yellow
    } finally {
        if (Test-Path -LiteralPath $tmpWork) { Remove-Item -LiteralPath $tmpWork -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

function Invoke-AsSystemCommand {
    param([Parameter(Mandatory)][string]$CommandText)
    $tmpTask = 'Win11Opt_SysRun_' + ([Guid]::NewGuid().ToString('N').Substring(0, 8))
    $enc = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($CommandText))
    try {
        $psExe = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $act   = New-ScheduledTaskAction -Execute $psExe -Argument "-NoProfile -ExecutionPolicy Bypass -EncodedCommand $enc"
        $prin  = New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\SYSTEM' -LogonType ServiceAccount -RunLevel Highest
        $set   = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
        $null  = Register-ScheduledTask -TaskName $tmpTask -TaskPath '\' -Action $act -Principal $prin -Settings $set -Force -ErrorAction Stop
        Start-ScheduledTask -TaskName $tmpTask -TaskPath '\' -ErrorAction Stop
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        while ($sw.Elapsed.TotalSeconds -lt 15) {
            $tk = Get-ScheduledTask -TaskName $tmpTask -TaskPath '\' -ErrorAction SilentlyContinue
            if (-not $tk -or $tk.State -ne 'Running') { break }
            Start-Sleep -Milliseconds 150
        }
        return $true
    } catch {
        return $false
    } finally {
        Unregister-ScheduledTask -TaskName $tmpTask -TaskPath '\' -Confirm:$false -ErrorAction SilentlyContinue
    }
}

function Invoke-AsTrustedInstallerCommand {
    param([Parameter(Mandatory)][string]$CommandText)
    $defaultPath = Join-Path $env:WINDIR 'servicing\TrustedInstaller.exe'
    $curBin = $defaultPath
    try {
        $svcCim = Get-CimInstance -ClassName Win32_Service -Filter "Name='TrustedInstaller'" -ErrorAction SilentlyContinue
        if ($svcCim -and -not [string]::IsNullOrWhiteSpace($svcCim.PathName)) { $curBin = $svcCim.PathName }
    } catch {}
    $enc   = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($CommandText))
    $psExe = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    try {
        try { Stop-Service -Name 'TrustedInstaller' -Force -ErrorAction Stop -WarningAction Stop } catch { & taskkill.exe /im trustedinstaller.exe /f 2>$null | Out-Null }
        & sc.exe config TrustedInstaller "binPath= `"cmd.exe /c $psExe -NoProfile -ExecutionPolicy Bypass -EncodedCommand $enc`"" 2>$null | Out-Null
        & sc.exe start TrustedInstaller 2>$null | Out-Null
        Start-Sleep -Milliseconds 700
        return $true
    } catch {
        return $false
    } finally {
        & sc.exe config TrustedInstaller "binPath= `"$curBin`"" 2>$null | Out-Null
        try { Stop-Service -Name 'TrustedInstaller' -Force -ErrorAction Stop -WarningAction Stop } catch { & taskkill.exe /im trustedinstaller.exe /f 2>$null | Out-Null }
    }
}

function Invoke-Rollback {
    param([string]$FilePath)

    if (-not $FilePath) {
        $initialPath = Join-Path $BackupDir 'backup_initial.json'
        if (Test-Path -LiteralPath $initialPath -PathType Leaf) {
            $FilePath = $initialPath
        } else {
            $latest = Get-ChildItem -LiteralPath $BackupDir -Filter 'backup_*.json' -File -ErrorAction SilentlyContinue |
                Sort-Object LastWriteTime -Descending | Select-Object -First 1
            if (-not $latest) {
                throw "Файлы бэкапа в $BackupDir не найдены."
            }
            $FilePath = $latest.FullName
        }
    }
    if (-not (Test-Path -LiteralPath $FilePath)) {
        throw "Файл бэкапа не найден: $FilePath"
    }

    Write-Log "Выполняется откат по файлу: $FilePath" Cyan
    $data = [System.IO.File]::ReadAllText($FilePath, $Utf8Bom) | ConvertFrom-Json

    if ($data.PowerSchemeGuid) {
        $null = Invoke-CheckedExe 'powercfg.exe' @('/setactive', $data.PowerSchemeGuid)
        Write-Log "  [RESTORE] Схема питания: $($data.PowerSchemeGuid)" Green
    }

    $restartedAdapters = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $restoredCount = 0
    $rollbackErrors = 0

    foreach ($item in @($data.Items)) {
        try {
            switch ($item.Type) {
                'Registry' {
                    $psName = if ([string]::IsNullOrEmpty($item.Name)) { '(default)' } else { $item.Name }
                    if (-not $item.ValueExists) {
                        if (Test-Path -LiteralPath $item.Path) {
                            Remove-ItemProperty -LiteralPath $item.Path -Name $psName -ErrorAction SilentlyContinue
                            Write-Log "  [RESTORE] Удалён параметр $($item.Path)\$($item.Name)" Green
                        }
                        if ($item.PSObject.Properties['KeyExists'] -and (-not $item.KeyExists) -and (Test-Path -LiteralPath $item.Path)) {
                            $kObj = Get-Item -LiteralPath $item.Path -ErrorAction SilentlyContinue
                            if ($kObj -and $kObj.ValueCount -eq 0 -and $kObj.SubKeyCount -eq 0) {
                                Remove-Item -LiteralPath $item.Path -ErrorAction SilentlyContinue
                            }
                        }
                        $restoredCount++
                    } else {
                        if (-not (Test-Path -LiteralPath $item.Path)) {
                            New-Item -Path $item.Path -Force | Out-Null
                        }
                        $kind = [Microsoft.Win32.RegistryValueKind]::Parse([Microsoft.Win32.RegistryValueKind], $item.Kind)
                        $valToSet = switch ($kind) {
                            ([Microsoft.Win32.RegistryValueKind]::Binary)      { [byte[]]@($item.Value) }
                            ([Microsoft.Win32.RegistryValueKind]::MultiString) { [string[]]@($item.Value) }
                            ([Microsoft.Win32.RegistryValueKind]::DWord)       {
                                $n64 = [int64]$item.Value
                                if ($n64 -gt [int]::MaxValue) {
                                    [System.BitConverter]::ToInt32([System.BitConverter]::GetBytes([uint32]($n64 -band 0xFFFFFFFFL)), 0)
                                } else {
                                    [int]$n64
                                }
                            }
                            ([Microsoft.Win32.RegistryValueKind]::QWord)       { [int64]$item.Value }
                            default                                            { $item.Value }
                        }
                        Set-ItemProperty -LiteralPath $item.Path -Name $psName -Value $valToSet -Type $kind -Force -ErrorAction Stop
                        Write-Log "  [RESTORE] $($item.Path)\$($item.Name) = $($item.Value) ($($item.Kind))" Green
                        $restoredCount++
                    }
                }
                'NetAdapter' {
                    Set-NetAdapterAdvancedProperty -Name $item.AdapterName -RegistryKeyword $item.Keyword -RegistryValue $item.Value -NoRestart -ErrorAction Stop
                    $null = $restartedAdapters.Add($item.AdapterName)
                    Write-Log "  [RESTORE] $($item.AdapterName)\$($item.Keyword) = $($item.Value)" Green
                    $restoredCount++
                }
                'MemoryCompression' {
                    if ($item.Value -eq $true) {
                        Enable-MMAgent -MemoryCompression -ErrorAction Stop
                        Write-Log '  [RESTORE] MemoryCompression = True' Green
                        $restoredCount++
                    }
                }
                'Hibernation' {
                    if ($item.Value -eq $true) {
                        $null = Invoke-CheckedExe 'powercfg.exe' @('/h', 'on')
                        Write-Log '  [RESTORE] Гибернация (powercfg /h on)' Green
                        $restoredCount++
                    }
                }
                'Hypervisor' {
                    if ($item.Value) {
                        $null = Invoke-CheckedExe 'bcdedit.exe' @('/set', 'hypervisorlaunchtype', $item.Value)
                        Write-Log "  [RESTORE] Гипервизор (bcdedit /set hypervisorlaunchtype $($item.Value))" Green
                        $restoredCount++
                    }
                }
                'Service' {
                    $svc = Get-Service -Name $item.ServiceName -ErrorAction SilentlyContinue
                    if ($svc) {
                        Set-Service -Name $item.ServiceName -StartupType $item.StartType -ErrorAction Stop
                        if ($item.Status -eq 'Running' -and $svc.Status -ne 'Running') {
                            Start-Service -Name $item.ServiceName -ErrorAction SilentlyContinue
                        }
                        Write-Log "  [RESTORE] Служба $($item.ServiceName): StartType=$($item.StartType), Status=$($item.Status)" Green
                        $restoredCount++
                    }
                }
                'ScheduledTask' {
                    $tsk = Get-ScheduledTask -TaskPath $item.TaskPath -TaskName $item.TaskName -ErrorAction SilentlyContinue
                    if ($tsk -and $item.State -ne 'Disabled') {
                        try {
                            Enable-ScheduledTask -TaskPath $item.TaskPath -TaskName $item.TaskName -ErrorAction Stop | Out-Null
                        } catch {
                            $tpEsc = $item.TaskPath.Replace("'", "''")
                            $tnEsc = $item.TaskName.Replace("'", "''")
                            $cmd = "Enable-ScheduledTask -TaskPath '$tpEsc' -TaskName '$tnEsc' -ErrorAction SilentlyContinue | Out-Null"
                            $null = Invoke-AsSystemCommand -CommandText $cmd
                            $tskCheck = Get-ScheduledTask -TaskPath $item.TaskPath -TaskName $item.TaskName -ErrorAction SilentlyContinue
                            if ($tskCheck -and $tskCheck.State -eq 'Disabled') {
                                $null = Invoke-AsTrustedInstallerCommand -CommandText $cmd
                            }
                        }
                        Write-Log "  [RESTORE] Задача $($item.TaskPath)$($item.TaskName) -> Enabled" Green
                        $restoredCount++
                    }
                }
                'SteamFile' {
                    if (-not $item.Existed) {
                        if (Test-Path -LiteralPath $item.Path -PathType Leaf) {
                            Remove-Item -LiteralPath $item.Path -Force -ErrorAction Stop
                            Write-Log "  [RESTORE] Удалён добавленный файл $($item.Path)" Green
                        }
                        $restoredCount++
                    } elseif ($item.BackupCopy -and (Test-Path -LiteralPath $item.BackupCopy -PathType Leaf)) {
                        Copy-Item -LiteralPath $item.BackupCopy -Destination $item.Path -Force -ErrorAction Stop
                        Write-Log "  [RESTORE] Восстановлен $($item.Path)" Green
                        $restoredCount++
                    } else {
                        Write-Log "  [WARN] Резервная копия не найдена для $($item.Path): $($item.BackupCopy)" Yellow
                        $rollbackErrors++
                    }
                }
            }
        } catch {
            $rollbackErrors++
            Write-Log "  [WARN] Ошибка отката ($($item.Type)): $($_.Exception.Message)" Yellow
        }
    }

    foreach ($adName in $restartedAdapters) {
        try {
            Restart-NetAdapter -Name $adName -ErrorAction Stop
            Write-Log "  [RESTORE] Перезапущен адаптер $adName" Cyan
        } catch {
            $rollbackErrors++
            Write-Log "  [WARN] Не удалось перезапустить адаптер $adName : $($_.Exception.Message)" Yellow
        }
    }

    Write-Log ("=== Откат завершён (восстановлено: {0}, предупреждений/ошибок: {1}) ===" -f $restoredCount, $rollbackErrors) $(if ($rollbackErrors -gt 0) { 'Yellow' } else { 'Green' })
    if ($rollbackErrors -eq 0 -and (Split-Path -Leaf $FilePath) -eq 'backup_initial.json') {
        $restoredArchive = Join-Path $BackupDir ("backup_restored_{0}.json" -f $Timestamp)
        Move-Item -LiteralPath $FilePath -Destination $restoredArchive -Force -ErrorAction SilentlyContinue
        Write-Log "  [ИНФО] Исходный бэкап перемещён в архив: $restoredArchive" DarkGray
    } elseif ($rollbackErrors -gt 0 -and (Split-Path -Leaf $FilePath) -eq 'backup_initial.json') {
        Write-Log "  [WARN] backup_initial.json сохранён из-за ошибок при откате — можно повторить откат после устранения причины." Yellow
    }
}

function Get-SystemSnapshot {
    $osSnap = Get-CimInstance Win32_OperatingSystem
    $totalKB = [double]$osSnap.TotalVisibleMemorySize
    $freeKB  = [double]$osSnap.FreePhysicalMemory
    $usedMB  = [math]::Round(($totalKB - $freeKB) / 1024.0, 1)
    $freeMB  = [math]::Round($freeKB / 1024.0, 1)
    $totalMB = [math]::Round($totalKB / 1024.0, 1)

    $allSvcs = @(Get-Service -ErrorAction SilentlyContinue)
    $runningSvcs = @($allSvcs | Where-Object { $_.Status -eq 'Running' }).Count
    $disabledSvcs = @($allSvcs | Where-Object { $_.StartType -eq 'Disabled' }).Count
    $procCount = @(Get-Process -ErrorAction SilentlyContinue).Count

    $appxCount = $null
    if (Get-Command Get-AppxPackage -ErrorAction SilentlyContinue) {
        try { $appxCount = @(Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue).Count } catch { $appxCount = $null }
    }

    $memComp = $null
    try {
        $mmSnap = Get-MMAgent -ErrorAction SilentlyContinue
        if ($mmSnap) { $memComp = [bool]$mmSnap.MemoryCompression }
    } catch {}

    $schemeName = 'Неизвестно'
    $schemeGuid = ''
    try {
        $pOut = (& powercfg.exe /getactivescheme 2>$null | Out-String).Trim()
        if ($pOut -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') { $schemeGuid = $matches[1].ToLowerInvariant() }
        if ($pOut -match '\(([^()]+)\)\s*$') { $schemeName = $matches[1].Trim() }
    } catch {}

    return [pscustomobject]@{
        UsedMB       = $usedMB
        FreeMB       = $freeMB
        TotalMB      = $totalMB
        RunningSvcs  = $runningSvcs
        DisabledSvcs = $disabledSvcs
        Processes    = $procCount
        AppxCount    = $appxCount
        MemComp      = $memComp
        SchemeName   = $schemeName
        SchemeGuid   = $schemeGuid
    }
}

function Invoke-RamCleanup {
    Write-Log '  Очистка ОЗУ (Working Sets + Standby List)...' Cyan
    if (-not ([System.Management.Automation.PSTypeName]'WinOptRamHelper').Type) {
        $ramCs = @'
using System;
using System.Runtime.InteropServices;

public static class WinOptRamHelper {
    [StructLayout(LayoutKind.Sequential, Pack = 1)]
    private struct TokPriv1Luid {
        public int Count;
        public long Luid;
        public int Attr;
    }

    [DllImport("kernel32.dll", ExactSpelling = true)]
    private static extern IntPtr GetCurrentProcess();

    [DllImport("advapi32.dll", ExactSpelling = true, SetLastError = true)]
    private static extern bool OpenProcessToken(IntPtr h, int acc, ref IntPtr phtok);

    [DllImport("advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    private static extern bool LookupPrivilegeValue(string host, string name, ref long pluid);

    [DllImport("advapi32.dll", ExactSpelling = true, SetLastError = true)]
    private static extern bool AdjustTokenPrivileges(IntPtr htok, bool disall, ref TokPriv1Luid newst, int len, IntPtr prev, IntPtr relen);

    [DllImport("kernel32.dll", ExactSpelling = true, SetLastError = true)]
    private static extern bool CloseHandle(IntPtr hObject);

    [DllImport("psapi.dll", SetLastError = true)]
    public static extern bool EmptyWorkingSet(IntPtr hProcess);

    [DllImport("ntdll.dll")]
    private static extern int NtSetSystemInformation(int InfoClass, ref int Info, int Length);

    public static bool EnablePrivilege(string privilege) {
        IntPtr htok = IntPtr.Zero;
        try {
            if (!OpenProcessToken(GetCurrentProcess(), 0x0028, ref htok)) return false;
            TokPriv1Luid tp = new TokPriv1Luid();
            tp.Count = 1;
            tp.Luid = 0;
            tp.Attr = 0x00000002; // SE_PRIVILEGE_ENABLED
            if (!LookupPrivilegeValue(null, privilege, ref tp.Luid)) return false;
            return AdjustTokenPrivileges(htok, false, ref tp, 0, IntPtr.Zero, IntPtr.Zero);
        } finally {
            if (htok != IntPtr.Zero) CloseHandle(htok);
        }
    }

    public static int PurgeStandbyList() {
        EnablePrivilege("SeProfileSingleProcessPrivilege");
        int cmdFlushMod = 3; // MemoryFlushModifiedList
        NtSetSystemInformation(80, ref cmdFlushMod, sizeof(int));
        int cmdPurgeStandby = 4; // MemoryPurgeStandbyList
        return NtSetSystemInformation(80, ref cmdPurgeStandby, sizeof(int));
    }
}
'@
        Add-Type -TypeDefinition $ramCs -Language CSharp
    }

    [System.GC]::Collect()
    [System.GC]::WaitForPendingFinalizers()

    $trimmed = 0
    foreach ($p in (Get-Process -ErrorAction SilentlyContinue)) {
        try {
            if ($p.Id -le 4) { continue }
            $h = $p.Handle
            if ($h -ne [IntPtr]::Zero) {
                if ([WinOptRamHelper]::EmptyWorkingSet($h)) { $trimmed++ }
            }
        } catch {
            # Защищённые/системные процессы пропускаем тихо
        }
    }
    $ntStatus = [WinOptRamHelper]::PurgeStandbyList()
    if ($ntStatus -eq 0) {
        Write-Log "  [ИНФО] Очистка ОЗУ выполнена (процессов сжато: $trimmed, Standby List сброшен)." DarkGray
    } else {
        Write-Log "  [PASS] Рабочие наборы ОЗУ сжаты (процессов: $trimmed; Standby List код=$ntStatus)." Yellow
    }
}

function Invoke-UwpDebloat {
    param([switch]$DryRun)

    Write-Log '  [4.3] Удаление UWP-хлама (Bloatware) и OneDrive...' Cyan
    $prevProg = $ProgressPreference
    $ProgressPreference = 'SilentlyContinue'
    $bloatList = @(
        'Clipchamp.Clipchamp',
        'Microsoft.549981C3F5F10',
        'Microsoft.BingNews',
        'Microsoft.BingSearch',
        'Microsoft.BingWeather',
        'Microsoft.Copilot',
        'Microsoft.GamingApp',
        'Microsoft.GamingServices',
        'Microsoft.GetHelp',
        'Microsoft.Getstarted',
        'Microsoft.Messaging',
        'Microsoft.Microsoft3DViewer',
        'Microsoft.MicrosoftOfficeHub',
        'Microsoft.MicrosoftSolitaireCollection',
        'Microsoft.MicrosoftStickyNotes',
        'Microsoft.MixedReality.Portal',
        'Microsoft.Office.OneNote',
        'Microsoft.OneConnect',
        'Microsoft.OneDriveSync',
        'Microsoft.OutlookForWindows',
        'Microsoft.People',
        'Microsoft.PowerAutomateDesktop',
        'Microsoft.SkypeApp',
        'Microsoft.StartExperiencesApp',
        'Microsoft.Todos',
        'Microsoft.Wallet',
        'Microsoft.WidgetsPlatformRuntime',
        'Microsoft.Windows.DevHome',
        'Microsoft.Windows.Photos',
        'Microsoft.WindowsAlarms',
        'Microsoft.WindowsCamera',
        'Microsoft.WindowsCommunicationsApps',
        'Microsoft.WindowsFeedbackHub',
        'Microsoft.WindowsMaps',
        'Microsoft.WindowsSoundRecorder',
        'Microsoft.WindowsTerminal',
        'Microsoft.WindowsTerminalPreview',
        'Microsoft.Xbox.TCUI',
        'Microsoft.XboxApp',
        'Microsoft.XboxGameCallableUI',
        'Microsoft.XboxGameOverlay',
        'Microsoft.XboxGamingOverlay',
        'Microsoft.XboxIdentityProvider',
        'Microsoft.XboxSpeechToTextOverlay',
        'Microsoft.YourPhone',
        'Microsoft.ZuneVideo',
        'MicrosoftCorporationII.MicrosoftFamily',
        'MicrosoftCorporationII.QuickAssist',
        'MicrosoftTeams',
        'MicrosoftWindows.Client.WebExperience',
        'MicrosoftWindows.CrossDevice',
        'MSTeams',
        'Microsoft.Copilot',
        'Microsoft.Windows.Ai.Copilot.Provider',
        'Microsoft.Edge.GameAssist',
        'Microsoft.Office.ActionsServer',
        'Microsoft.WritingAssistant',
        'aimgr'
    )

    $hasClassicNotepadCap = $false
    if (Get-Command Get-WindowsCapability -ErrorAction SilentlyContinue) {
        try {
            $cap = Get-WindowsCapability -Online -Name 'Microsoft.Windows.Notepad.System*' -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($cap -and $cap.State -eq 'Installed') { $hasClassicNotepadCap = $true }
        } catch {}
    }
    if ($hasClassicNotepadCap -and (Test-Path -LiteralPath (Join-Path $env:SystemRoot 'System32\notepad.exe') -PathType Leaf)) {
        $bloatList += 'Microsoft.WindowsNotepad'
        if (-not $DryRun) {
            Remove-Item -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\App Paths\notepad.exe' -Force -ErrorAction SilentlyContinue
            Remove-ItemProperty -Path 'HKLM:\SOFTWARE\Classes\Applications\notepad.exe' -Name 'NoOpenWith' -Force -ErrorAction SilentlyContinue
        }
    }

    if (-not (Get-Command Get-AppxPackage -ErrorAction SilentlyContinue)) {
        Write-Log '  [SKIPPED] Модуль Appx недоступен в этой редакции ОС.' DarkGray
    } else {
        $installed = @(Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue | Where-Object { ($bloatList -contains $_.Name) -and (-not $_.NonRemovable) -and (-not $_.IsFramework) })
        $provisioned = @()
        try {
            $provisioned = @(Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $bloatList -contains $_.DisplayName })
        } catch {
            $provisioned = @()
        }

        if ($installed.Count -eq 0 -and $provisioned.Count -eq 0) {
            Write-Log '  [OK] Целевой UWP-хлам уже отсутствует в системе.' DarkGray
        } elseif ($DryRun) {
            $script:QaStats.UwpFound = $installed.Count + $provisioned.Count
            $script:QaStats.UwpRemaining = $script:QaStats.UwpFound
            foreach ($pkg in $installed) {
                Write-Log "  [AUDIT] Будет удалён UWP-пакет: $($pkg.Name)" Yellow
            }
            foreach ($prov in $provisioned) {
                Write-Log "  [AUDIT] Будет удалён Provisioned UWP-пакет: $($prov.DisplayName)" Yellow
            }
        } else {
            $script:QaStats.UwpFound = $installed.Count + $provisioned.Count
            $removedCount = 0
            $failedCount  = 0
            $runningInsideWt = (-not [string]::IsNullOrWhiteSpace($env:WT_SESSION)) -or ($null -ne (Get-Process -Name 'WindowsTerminal', 'OpenConsole' -ErrorAction SilentlyContinue))
            if (-not $runningInsideWt) {
                try {
                    $curPid = $PID
                    for ($hop = 0; $hop -lt 8 -and $curPid -gt 4; $hop++) {
                        $procInfo = Get-CimInstance -ClassName Win32_Process -Filter "ProcessId=$curPid" -ErrorAction SilentlyContinue
                        if (-not $procInfo) { break }
                        if ($procInfo.Name -match '^(WindowsTerminal|OpenConsole)\.exe$') {
                            $runningInsideWt = $true
                            break
                        }
                        $curPid = [int]$procInfo.ParentProcessId
                    }
                } catch {}
            }
            # Сначала удаляем Provisioned-образы, пока каталог пакета ещё на месте
            foreach ($prov in $provisioned) {
                if ($runningInsideWt -and $prov.DisplayName -like 'Microsoft.WindowsTerminal*') {
                    Write-Log "  [WARN] Скрипт запущен внутри Windows Terminal — удаление Provisioned $($prov.DisplayName) отложено." Yellow
                    $script:QaStats.NotTestable++
                    continue
                }
                try {
                    Remove-AppxProvisionedPackage -Online -PackageName $prov.PackageName -ErrorAction Stop | Out-Null
                    Write-Log "  [PASS] Удалён Provisioned UWP-пакет: $($prov.DisplayName)" Green
                    $removedCount++
                } catch {
                    $stillProv = @(Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $_.PackageName -eq $prov.PackageName })
                    if ($stillProv.Count -eq 0) {
                        Write-Log "  [OK] Provisioned UWP-пакет $($prov.DisplayName) уже отсутствует." DarkGray
                    } else {
                        Write-Log "  [FAIL] Ошибка удаления Provisioned $($prov.DisplayName): $($_.Exception.Message)" Red
                        $failedCount++
                    }
                }
            }
            foreach ($pkg in $installed) {
                if ($pkg.Name -like 'Microsoft.WindowsTerminal*') {
                    if ($runningInsideWt) {
                        Write-Log "  [WARN] Скрипт запущен внутри Windows Terminal — удаление $($pkg.Name) отложено (запустите через классический powershell.exe, чтобы не прерывать сессию)." Yellow
                        $script:QaStats.NotTestable++
                        continue
                    }
                    Get-Process -Name 'WindowsTerminal', 'OpenConsole' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
                }
                try {
                    Remove-AppxPackage -Package $pkg.PackageFullName -AllUsers -ErrorAction Stop
                    $stillThere = Get-AppxPackage -Name $pkg.Name -AllUsers -ErrorAction SilentlyContinue
                    if ($stillThere) {
                        Write-Log "  [FAIL] Не удалось удалить UWP-пакет: $($pkg.Name)" Red
                        $failedCount++
                    } else {
                        Write-Log "  [PASS] Удалён UWP-пакет: $($pkg.Name)" Green
                        $removedCount++
                    }
                } catch {
                    Write-Log "  [FAIL] Ошибка удаления UWP-пакета $($pkg.Name): $($_.Exception.Message)" Red
                    $failedCount++
                }
            }
            # Очистка остаточных псевдонимов Windows Terminal (wt.exe), если пакет удалён
            $termLeft = @(Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'Microsoft.WindowsTerminal*' })
            if ($termLeft.Count -eq 0) {
                $wtAliasReg = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\App Execution Aliases\wt.exe'
                if (Test-Path -LiteralPath $wtAliasReg) {
                    Remove-Item -LiteralPath $wtAliasReg -Recurse -Force -ErrorAction SilentlyContinue
                    Write-Log '  [PASS] Удалён остаточный App Execution Alias: wt.exe' Green
                }
                $wtExe = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\wt.exe'
                if (Test-Path -LiteralPath $wtExe) {
                    Remove-Item -LiteralPath $wtExe -Force -ErrorAction SilentlyContinue
                }
            }
            $script:QaStats.UwpRemoved = $removedCount
            $script:QaStats.UwpRemaining = [math]::Max(0, ($script:QaStats.UwpFound - $removedCount))
            Write-Log "  [INFO] Итого по UWP: обнаружено=$($script:QaStats.UwpFound), удалено=$removedCount, осталось=$($script:QaStats.UwpRemaining), ошибок=$failedCount" Cyan
        }
    }

    # Деинсталляция OneDriveSetup.exe (если присутствует)
    $odPaths = @(
        (Join-Path $env:WINDIR 'System32\OneDriveSetup.exe'),
        (Join-Path $env:WINDIR 'SysWOW64\OneDriveSetup.exe')
    )
    $odExe = $odPaths | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    $odInstalled = (Test-Path -LiteralPath (Join-Path $env:LOCALAPPDATA 'Microsoft\OneDrive\OneDrive.exe')) -or (Test-Path -LiteralPath (Join-Path $env:ProgramFiles 'Microsoft OneDrive\OneDrive.exe'))
    if ($odExe -and $odInstalled) {
        if ($DryRun) {
            Write-Log "  [AUDIT] Будет удалён OneDrive через $odExe /uninstall" Yellow
        } else {
            Get-Process -Name 'OneDrive' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
            Start-Process -FilePath $odExe -ArgumentList '/uninstall' -Wait -WindowStyle Hidden -ErrorAction SilentlyContinue
            Write-Log '  [PASS] Выполнен деинсталлятор OneDrive (/uninstall).' Green
        }
    } else {
        Write-Log '  [SKIPPED] OneDrive не установлен.' DarkGray
    }
    $ProgressPreference = $prevProg
}

# --- Точка входа ---
if (-not (Test-IsAdministrator)) {
    Write-Log 'Запрос прав Администратора...' Yellow
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-Mode', $Mode)
    if ($IncludeSteam) { $argList += '-IncludeSteam' }
    if ($BackupFile)   { $argList += @('-BackupFile', "`"$BackupFile`"") }
    Start-Process -FilePath (Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe') -Verb RunAs -ArgumentList $argList
    exit 0
}

if (-not [Environment]::Is64BitOperatingSystem) {
    Write-Log 'Поддерживается только 64-битная ОС Windows.' Red
    exit 1
}

$os = Get-CimInstance Win32_OperatingSystem
$build = [int]$os.BuildNumber
Write-Log "=== WinConfig-Reconstruct | Режим: $Mode | OS: $($os.Caption) (Build $build) ===" Cyan

if ($Mode -eq 'Rollback') {
    Invoke-Rollback -FilePath $BackupFile
    exit 0
}

$isDryRun = ($Mode -eq 'Audit')
$scriptSw = [System.Diagnostics.Stopwatch]::StartNew()
$snapBefore = Get-SystemSnapshot
Write-Log ("  [INFO] Старт: ОЗУ занято {0} / {1} МБ (свободно {2} МБ) | Служб: {3} запущено, {4} отключено | Процессов: {5}" -f $snapBefore.UsedMB, $snapBefore.TotalMB, $snapBefore.FreeMB, $snapBefore.RunningSvcs, $snapBefore.DisabledSvcs, $snapBefore.Processes) DarkGray
$backupItems = [System.Collections.Generic.List[object]]::new()
$activeSchemeBefore = $null

$curEp = Get-ExecutionPolicy -Scope LocalMachine
if ($curEp -in @('Restricted', 'Undefined')) {
    if ($isDryRun) {
        Write-Log "  [AUDIT] ExecutionPolicy (LocalMachine): $curEp -> RemoteSigned" Yellow
    } else {
        try {
            Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope LocalMachine -Force -ErrorAction Stop
            Write-Log "  [PASS] ExecutionPolicy (LocalMachine) = RemoteSigned" Green
        } catch {
            Write-Log "  [WARN] ExecutionPolicy: $($_.Exception.Message)" Yellow
        }
    }
} else {
    Write-Log "  [SKIPPED] ExecutionPolicy (LocalMachine) уже = $curEp" DarkGray
}

# 1. Питание и USB
Write-SectionBanner -Step 1 -Total 6 -Title 'Электропитание и USB...'
$hpGuid = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$stockPowerGuids = @(
    '381b4222-f694-41f0-9685-ff5bb260df2e', # Balanced
    '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c', # High performance
    'a1841308-3541-4fab-bc81-f71556f20b4a', # Power saver
    'e9a42b02-d5df-448d-aa00-03f14749eb61'  # Ultimate Performance
)
$schemes = Invoke-CheckedExe 'powercfg.exe' @('/list')
$activeOut = Invoke-CheckedExe 'powercfg.exe' @('/getactivescheme')
$activeMatch = [regex]::Match($activeOut, '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}')
if ($activeMatch.Success) { $activeSchemeBefore = $activeMatch.Value }

if ($activeSchemeBefore -and ($activeSchemeBefore.ToLowerInvariant() -notin $stockPowerGuids)) {
    Write-Log "  [CONFLICT] Обнаружена нестандартная схема питания ($activeSchemeBefore) — не переключаем без разрешения, настраиваем только безопасные параметры текущей схемы." Yellow
} elseif ($schemes -match $hpGuid) {
    if ($activeSchemeBefore -ieq $hpGuid) {
        Write-Log '  [OK] Схема High Performance уже активна.' DarkGray
    } elseif ($isDryRun) {
        Write-Log "  [AUDIT] Схема питания: $activeSchemeBefore -> $hpGuid (High Performance)" Yellow
    } else {
        $null = Invoke-CheckedExe 'powercfg.exe' @('/setactive', $hpGuid)
        Write-Log '  [SET] Включена схема High Performance.' Green
    }
} else {
    Write-Log '  [INFO] Встроенная схема High Performance отсутствует, настройка текущего плана.' Yellow
}

$powerTweaks = @(
    @{ Sub = '2a737441-1930-4402-8d77-b2bebba308a3'; Set = '48e6b7a6-50f5-4782-a5d4-53bb8f07e226'; Val = 0;   Desc = 'USB Selective Suspend (AC)' },
    @{ Sub = '501a4d13-42af-4429-9fd1-a8218c268e20'; Set = 'ee12f906-d277-404b-b6da-e5fa1a576df5'; Val = 0;   Desc = 'PCIe Link State (AC)' },
    @{ Sub = '54533251-82be-4824-96c1-47b60b740d00'; Set = '0cc5b647-c1df-4637-891a-dec35c318583'; Val = 100; Desc = 'Core Parking Min Cores (AC)' },
    @{ Sub = '0012ee47-9041-4b5d-9b77-535fba8b1442'; Set = '6738e2c4-e8a5-4a42-b16a-e040e769756e'; Val = 0;   Desc = 'HDD Idle Timeout (AC)' },
    @{ Sub = '0012ee47-9041-4b5d-9b77-535fba8b1442'; Set = 'd639518a-e56d-4345-8af2-b9f32fb26109'; Val = 0;   Desc = 'Primary NVMe Idle Timeout (AC)' },
    @{ Sub = '0012ee47-9041-4b5d-9b77-535fba8b1442'; Set = 'd3d55efd-c1ff-424e-9dc3-441be7833010'; Val = 0;   Desc = 'Secondary NVMe Idle Timeout (AC)' },
    @{ Sub = '0012ee47-9041-4b5d-9b77-535fba8b1442'; Set = 'fc95af4d-40e7-4b6d-835a-56d131dbc80e'; Val = 0;   Desc = 'Primary NVMe Power State Transition Latency Tolerance (AC)' },
    @{ Sub = '0012ee47-9041-4b5d-9b77-535fba8b1442'; Set = 'dbc9e238-6de9-49e3-92cd-8c2b4946b472'; Val = 0;   Desc = 'Secondary NVMe Power State Transition Latency Tolerance (AC)' },
    @{ Sub = '0012ee47-9041-4b5d-9b77-535fba8b1442'; Set = 'fc7372b6-ab2d-43ee-8797-15e9841f2cca'; Val = 0;   Desc = 'NVMe NOPPME (AC)' },
    @{ Sub = '0012ee47-9041-4b5d-9b77-535fba8b1442'; Set = '0b2d69d7-a2a1-449c-9680-f91c70521c60'; Val = 0;   Desc = 'AHCI HIPM/DIPM (AC)' },
    @{ Sub = '0012ee47-9041-4b5d-9b77-535fba8b1442'; Set = 'dab60367-53fe-4fbc-825e-521d069d2456'; Val = 0;   Desc = 'AHCI Link Power Management Adaptive (AC)' },
    @{ Sub = '0012ee47-9041-4b5d-9b77-535fba8b1442'; Set = '80e3c60e-bb94-4ad8-bbe0-0d3195efc663'; Val = 0;   Desc = 'Disk Burst Ignore Time (AC)' },
    @{ Sub = '238c9fa8-0aad-41ed-83f4-97be242c8f20'; Set = '29f6c1db-86da-48c5-9fdb-f2b67b1f44da'; Val = 0;   Desc = 'Sleep Idle Timeout (AC: Never)' },
    @{ Sub = '238c9fa8-0aad-41ed-83f4-97be242c8f20'; Set = '9d7815a6-7ee4-497e-8888-515a05f02364'; Val = 0;   Desc = 'Hibernate Idle Timeout (AC: Never)' },
    @{ Sub = '7516b95f-f776-4464-8c53-06167f40cc99'; Set = '3c0bc021-c8a8-4e07-a973-6b14cbcb2b7e'; Val = 1200; Desc = 'Display Idle Timeout (AC: 20 min)' }
)

$powerChanged = $false
foreach ($pt in $powerTweaks) {
    $curAc = Get-PowerAcSetting -SubGroup $pt.Sub -Setting $pt.Set
    if ($null -eq $curAc) {
        Write-Log "  [NOT APPLICABLE] $($pt.Desc) не поддерживается текущим планом/ОС." DarkGray
        continue
    }
    if ($curAc -eq $pt.Val) {
        Write-Log "  [SKIPPED] $($pt.Desc) уже = $($pt.Val)" DarkGray
        continue
    }
    if ($isDryRun) {
        Write-Log "  [AUDIT] $($pt.Desc): $curAc -> $($pt.Val)" Yellow
        continue
    }
    try {
        $null = Invoke-CheckedExe 'powercfg.exe' @('/setacvalueindex', 'SCHEME_CURRENT', $pt.Sub, $pt.Set, "$($pt.Val)")
        $afterAc = Get-PowerAcSetting -SubGroup $pt.Sub -Setting $pt.Set
        if ($afterAc -ne $pt.Val) {
            Write-Log "  [FAIL] $($pt.Desc): ожидалось $($pt.Val), фактически $afterAc" Red
        } else {
            Write-Log "  [PASS] $($pt.Desc) = $($pt.Val)" Green
            $powerChanged = $true
        }
    } catch {
        Write-Log "  [FAIL] $($pt.Desc): $($_.Exception.Message)" Red
    }
}
if (-not $isDryRun -and $powerChanged) {
    $null = Invoke-CheckedExe 'powercfg.exe' @('/setactive', 'SCHEME_CURRENT')
}

if (Test-Path -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Services\usb') {
    Set-RegVerified -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\usb' -Name 'DisableSelectiveSuspend' -Value 1 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun
}

# power/docs/hibernation.md (отключение гибернации, Fast Startup и удаление hiberfil.sys)
$hibState = Get-RegState -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -Name 'HibernateEnabled'
$hibFile = ($env:SystemDrive.TrimEnd('\') + '\hiberfil.sys')
$hibFileExists = [System.IO.File]::Exists($hibFile)
$hibSizeGb = if ($hibFileExists) { [math]::Round(((Get-Item -LiteralPath $hibFile -Force -ErrorAction SilentlyContinue).Length / 1GB), 2) } else { 0 }
$hibEnabled = $hibState.ValueExists -and ([int]$hibState.Value -ne 0)

if ($hibEnabled -or $hibFileExists) {
    if ($isDryRun) {
        if ($hibFileExists) {
            Write-Log "  [AUDIT] Будет отключена гибернация (powercfg /h off) и удалён файл $hibFile ($hibSizeGb ГБ)." Yellow
        } else {
            Write-Log '  [AUDIT] Будет отключена гибернация (powercfg /h off).' Yellow
        }
    } else {
        if ($hibEnabled) {
            $backupItems.Add([pscustomobject]@{ Type = 'Hibernation'; Value = $true })
        }
        $null = Invoke-CheckedExe 'powercfg.exe' @('/h', 'off')
        if ([System.IO.File]::Exists($hibFile)) {
            try {
                [System.IO.File]::SetAttributes($hibFile, [System.IO.FileAttributes]::Normal)
                Remove-Item -LiteralPath $hibFile -Force -ErrorAction Stop
            } catch {}
        }
        if (-not [System.IO.File]::Exists($hibFile)) {
            $freedMsg = if ($hibSizeGb -gt 0) { " (освобождено $hibSizeGb ГБ: hiberfil.sys удалён)" } else { '' }
            Write-Log "  [PASS] Гибернация отключена$freedMsg." Green
        } else {
            Write-Log "  [PASS][REBOOT REQUIRED] Гибернация отключена; $hibFile ($hibSizeGb ГБ) занят системой и удалится после перезагрузки." Yellow
        }
    }
} else {
    Write-Log '  [CONFIGURED] Гибернация уже отключена и hiberfil.sys отсутствует.' DarkGray
}

# security/docs/vbs-hvci.md & system/docs/hyper-v.md (отключение гипервизора для прямого доступа к железу в играх)
$bcdOut = (& bcdedit.exe /enum '{current}' 2>$null | Out-String)
if ($bcdOut -match '(?im)^\s*useplatformclock\s+Yes') {
    Write-Log '  [CONFLICT] Конфликт BCD: включён useplatformclock Yes (заставляет QPC работать через HPET вместо TSC — замедляет игры).' Yellow
}
if ($bcdOut -match '(?im)^\s*useplatformtick\s+Yes') {
    Write-Log '  [CONFLICT] Конфликт BCD: включён useplatformtick Yes (отключает LAPIC-таймер).' Yellow
}
if ($bcdOut -match '(?im)^\s*disabledynamictick\s+Yes') {
    Write-Log '  [CONFLICT] Обнаружен сторонний флаг BCD: disabledynamictick Yes (устаревший твик; не перезаписываем автоматически).' Yellow
}
if ($bcdOut -match '(?im)^\s*msi\s+ForceDisable') {
    Write-Log '  [CONFLICT] Конфликт BCD: msi ForceDisable принудительно блокирует режим MSI Mode на PCIe-устройствах!' Yellow
}
if ($bcdOut -match '(?im)^\s*hypervisorlaunchtype\s+(\S+)') {
    $hvCur = $matches[1].Trim()
    if ($hvCur -ieq 'Off') {
        Write-Log '  [OK] Гипервизор уже отключён (hypervisorlaunchtype = Off).' DarkGray
    } elseif ($isDryRun) {
        Write-Log "  [AUDIT] Гипервизор: hypervisorlaunchtype $hvCur -> Off" Yellow
    } else {
        $backupItems.Add([pscustomobject]@{ Type = 'Hypervisor'; Value = $hvCur })
        $null = Invoke-CheckedExe 'bcdedit.exe' @('/set', 'hypervisorlaunchtype', 'off')
        $script:QaStats.RebootRequired = $true
        Write-Log '  [PASS][REBOOT REQUIRED] Гипервизор отключён (bcdedit /set hypervisorlaunchtype off).' Green
    }
} else {
    Write-Log '  [OK] Параметр hypervisorlaunchtype не задан (гипервизор не активен).' DarkGray
}

# Сброс накопленного списка Fault Tolerant Heap (чтобы Windows не замедляла игры после вылета)
$fthDllPath = Join-Path $env:WINDIR 'System32\fthsvc.dll'
if (-not (Test-Path -LiteralPath $fthDllPath -PathType Leaf)) {
    Write-Log '  [NOT APPLICABLE] fthsvc.dll отсутствует в сборке — сброс Fault Tolerant Heap пропущен.' DarkGray
} elseif (-not $isDryRun) {
    Start-Process -FilePath 'rundll32.exe' -ArgumentList 'fthsvc.dll,FthSysprepSpecialize' -Wait -WindowStyle Hidden -ErrorAction SilentlyContinue
}

# Часовой пояс: Екатеринбург (UTC+05:00) + разовая SNTP-синхронизация (работает даже при отключённом W32Time)
$targetTz = 'Ekaterinburg Standard Time'
$curTz = (& tzutil.exe /g 2>$null | Out-String).Trim()
if ($curTz -eq $targetTz) {
    Write-Log "  [SKIPPED] Часовой пояс уже = $targetTz" DarkGray
} elseif ($isDryRun) {
    Write-Log "  [AUDIT] Часовой пояс: '$curTz' -> '$targetTz'" Yellow
} else {
    $null = Invoke-CheckedExe 'tzutil.exe' @('/s', $targetTz)
    $afterTz = (& tzutil.exe /g 2>$null | Out-String).Trim()
    if ($afterTz -ne $targetTz) {
        Write-Log "  [FAIL] Часовой пояс не применился (ожидалось $targetTz, фактически $afterTz)" Red
    } else {
        Write-Log "  [PASS] Часовой пояс установлен: $targetTz (Екатеринбург, UTC+05:00)" Green
    }
}

$ntpResult = $null
foreach ($ntpSrv in @('time.cloudflare.com', 'time.windows.com', 'pool.ntp.org')) {
    $udp = $null
    try {
        $udp = New-Object System.Net.Sockets.UdpClient
        $udp.Client.ReceiveTimeout = 1500
        $udp.Connect($ntpSrv, 123)
        $req = New-Object byte[] 48
        $req[0] = 0x1B
        $t1 = [DateTime]::UtcNow
        $null = $udp.Send($req, 48)
        $ep = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Any, 0)
        $res = $udp.Receive([ref]$ep)
        $t4 = [DateTime]::UtcNow
        if ($res.Length -ge 48 -and (($res[0] -band 7) -eq 4) -and ($res[1] -ne 0)) {
            $ntpEpoch = [DateTime]::new(1900, 1, 1, 0, 0, 0, [DateTimeKind]::Utc)
            $parseNtp = {
                param([int]$off)
                $sec  = [BitConverter]::ToUInt32($res[($off + 3)..$off], 0)
                $frac = [BitConverter]::ToUInt32($res[($off + 7)..($off + 4)], 0)
                $ntpEpoch.AddTicks(([long]$sec * 10000000L) + [long]([double]$frac / 4294967296.0 * 10000000.0))
            }
            $t2 = & $parseNtp 32
            $t3 = & $parseNtp 40
            $ntpResult = [pscustomobject]@{
                Server = $ntpSrv
                Offset = [TimeSpan]::FromTicks(((($t2 - $t1).Ticks) + (($t3 - $t4).Ticks)) / 2)
                Delay  = ($t4 - $t1) - ($t3 - $t2)
            }
            break
        }
    } catch {
        # Пробуем следующий NTP-сервер
    } finally {
        if ($udp) { $udp.Close() }
    }
}
if (-not $ntpResult) {
    Write-Log '  [SKIP] SNTP-серверы недоступны — синхронизация времени пропущена.' DarkGray
} else {
    $offSec = $ntpResult.Offset.TotalSeconds
    $offText = ('{0:+0.00;-0.00} сек ({1}, RTT {2:0} мс)' -f $offSec, $ntpResult.Server, $ntpResult.Delay.TotalMilliseconds)
    if ([math]::Abs($offSec) -lt 1.0) {
        Write-Log "  [SKIPPED] Системное время уже точно: расхождение $offText" DarkGray
    } elseif ($isDryRun) {
        Write-Log "  [AUDIT] Системное время: расхождение $offText -> будет скорректировано по SNTP" Yellow
    } else {
        try {
            $null = Set-Date -Adjust $ntpResult.Offset -ErrorAction Stop
            Write-Log "  [PASS] Системное время синхронизировано по SNTP: сдвиг $offText" Green
        } catch {
            Write-Log "  [FAIL] Не удалось скорректировать системное время по SNTP: $($_.Exception.Message)" Red
        }
    }
}

# 2. UWP (фоновая работа), GameDVR, Анимации, Подсказки, NVIDIA Telemetry, PowerShell/.NET Telemetry
Write-SectionBanner -Step 2 -Total 6 -Title 'Политики реестра (UWP, GameDVR, Анимации, Подсказки, Телеметрия)...'
$regEntries = @(
    # privacy/docs/background-apps.md
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy';    Name = 'LetAppsRunInBackground';   Value = 2; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # privacy/docs/xbox-game-bar.md
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR';       Name = 'AllowGameDVR';             Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'; Name = 'AppCaptureEnabled';        Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'; Name = 'HistoricalCaptureEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\System\GameConfigStore';                            Name = 'GameDVR_Enabled';          Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # system/docs/fso.md (восстановление штатного FSO, если сломано в сборке)
    @{ Path = 'HKCU:\System\GameConfigStore'; Name = 'GameDVR_FSEBehavior';                   Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\System\GameConfigStore'; Name = 'GameDVR_FSEBehaviorMode';               Value = 2; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\System\GameConfigStore'; Name = 'GameDVR_HonorUserFSEBehaviorMode';      Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\System\GameConfigStore'; Name = 'GameDVR_DXGIHonorFSEWindowsCompatible'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # Мышь 1:1 (без акселерации) + MenuShowDelay = 0
    @{ Path = 'HKCU:\Control Panel\Mouse'; Name = 'MouseSensitivity'; Value = '10'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Control Panel\Mouse'; Name = 'MouseSpeed';       Value = '0';  Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Control Panel\Mouse'; Name = 'MouseThreshold1';  Value = '0';  Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Control Panel\Mouse'; Name = 'MouseThreshold2';  Value = '0';  Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Control Panel\Desktop'; Name = 'MouseWheelRouting'; Value = 2; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Control Panel\Desktop'; Name = 'MenuShowDelay';  Value = '0';  Kind = [Microsoft.Win32.RegistryValueKind]::String },
    # visibility/docs/animations.md & minimal-visual-effects.md (только эскизы, перетаскивание и шрифты) + отключение Snap windows
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects'; Name = 'VisualFXSetting';           Value = 3;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Control Panel\Desktop';                                           Name = 'UserPreferencesMask';       Value = ([byte[]](0x90, 0x00, 0x00, 0x80, 0x10, 0x00, 0x00, 0x00)); Kind = [Microsoft.Win32.RegistryValueKind]::Binary },
    @{ Path = 'HKCU:\Control Panel\Desktop';                                           Name = 'DragFullWindows';           Value = '1'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Control Panel\Desktop';                                           Name = 'FontSmoothing';             Value = '2'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Control Panel\Desktop';                                           Name = 'WindowArrangementActive';   Value = '0'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';     Name = 'SnapAssist';                Value = 0;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';     Name = 'EnableSnapAssistFlyout';    Value = 0;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';     Name = 'EnableSnapBar';             Value = 0;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';     Name = 'DITest';                    Value = 0;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';     Name = 'EnableTaskGroups';          Value = 0;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';     Name = 'SnapFill';                  Value = 0;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';     Name = 'JointResize';               Value = 0;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';     Name = 'IconsOnly';                 Value = 0;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';     Name = 'ListviewAlphaSelect';       Value = 0;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';     Name = 'ListviewShadow';            Value = 0;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced';     Name = 'TaskbarAnimations';         Value = 0;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\DWM';                                  Name = 'EnableAeroPeek';            Value = 0;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\DWM';                                  Name = 'AlwaysHibernateThumbnails'; Value = 0;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\SOFTWARE\Policies\Microsoft\Windows\DWM';                     Name = 'DisallowAnimations';        Value = 1;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DWM';                     Name = 'DisallowAnimations';        Value = 1;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer'; Name = 'TurnOffSPIAnimations';      Value = 1;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System';   Name = 'EnableFirstLogonAnimation'; Value = 0;   Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Control Panel\Desktop\WindowMetrics';                         Name = 'MinAnimate';                Value = '0'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    # privacy/docs/suggestions-tips-tricks.md
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SubscribedContent-338388Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SubscribedContent-338389Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SubscribedContent-338393Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SubscribedContent-353694Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SubscribedContent-353696Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SubscribedContent-310093Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SystemPaneSuggestionsEnabled';    Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SoftLandingEnabled';              Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # privacy/docs/powershell-net-telemetry.md
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment'; Name = 'POWERSHELL_TELEMETRY_OPTOUT'; Value = '1'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment'; Name = 'DOTNET_CLI_TELEMETRY_OPTOUT'; Value = '1'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    # security/docs/p2p-updates.md (0 = HTTP Only, отключение P2P-раздачи обновлений)
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'; Name = 'DODownloadMode'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # security/docs/vbs-hvci.md + AutoSettingsPS VBSDisable (отключение VBS / HVCI / KernelShadowStacks / CredentialGuard)
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard'; Name = 'EnableVirtualizationBasedSecurity'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard'; Name = 'HVCIMATRequired'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard'; Name = 'EnableVirtualizationBasedSecurity'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard'; Name = 'HyperVVirtualizationBasedSecurityOptOut'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard'; Name = 'RequirePlatformSecurityFeatures'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard'; Name = 'Locked'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity'; Name = 'Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity'; Name = 'HVCIMATRequired'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity'; Name = 'Locked'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\KernelShadowStacks'; Name = 'Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\KernelShadowStacks'; Name = 'AuditModeEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\CredentialGuard'; Name = 'Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # nohuto security/process-mitigations.md & windows-defender.md (скорость CPU, отключение проверок CFG/ASLR/Spectre и блокировки утилит мониторинга)
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management'; Name = 'FeatureSettingsOverride'; Value = 3; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management'; Name = 'FeatureSettingsOverrideMask'; Value = 3; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Config'; Name = 'VulnerableDriverBlocklistEnable'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel'; Name = 'MitigationOptions'; Value = ([byte[]](0x22,0x22,0x22,0x00,0x00,0x02,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00)); Kind = [Microsoft.Win32.RegistryValueKind]::Binary },
    # AutoSettingsPS SmartScreenDisable + Smart App Control (убирает проверки и задержки при запуске .exe/.dll)
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy'; Name = 'VerifiedAndReputablePolicyState'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Name = 'EnableSmartScreen'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\SmartScreen'; Name = 'ConfigureAppInstallControlEnabled'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\SmartScreen'; Name = 'ConfigureAppInstallControl'; Value = 'Anywhere'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer'; Name = 'SmartScreenEnabled'; Value = 'Off'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer'; Name = 'AicEnabled'; Value = 'Anywhere'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppHost'; Name = 'EnableWebContentEvaluation'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AppHost'; Name = 'EnableWebContentEvaluation'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AppHost'; Name = 'PreventOverride'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Policies\Microsoft\Edge'; Name = 'SmartScreenEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Policies\Microsoft\Edge'; Name = 'SmartScreenPuaEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\SmartScreen'; Name = 'AppAndBrowser_EdgeSmartScreenOff'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\SmartScreen'; Name = 'AppAndBrowser_StoreAppsSmartScreenOff'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\SmartScreen'; Name = 'AppAndBrowser_PuaSmartScreenOff'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows Defender Security Center\Virus and threat protection'; Name = 'SummaryNotificationDisabled'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows Defender Security Center\Virus and threat protection'; Name = 'NoActionNotificationDisabled'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows Defender Security Center\Virus and threat protection'; Name = 'FilesBlockedNotificationDisabled'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\FTH'; Name = 'Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # visibility/docs/transparency.md
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'; Name = 'EnableTransparency'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # Качество JPEG-обоев 100% (без сжатия до 85%)
    @{ Path = 'HKCU:\Control Panel\Desktop'; Name = 'JPEGImportQuality'; Value = 100; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # privacy/docs/general-telemetry.md (0 = Off на Enterprise, Required на Pro)
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Appx'; Name = 'AllowAutomaticAppArchiving'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection'; Name = 'AllowTelemetry'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # AutoSettingsPS (Set-Configs-Telemetry: блокировка телеметрии, Autologger, CompatTelRunner, A/B экспериментов и рекламного ID)
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Diagnostics\DiagTrack\EventTranscriptKey'; Name = 'EnableEventTranscript'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\TelemetryController'; Name = 'RunsBlocked'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\System'; Name = 'AllowExperimentation'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Bluetooth'; Name = 'AllowAdvertising'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\WMI\Autologger\AutoLogger-Diagtrack-Listener'; Name = 'Start'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\WMI\Autologger\Diagtrack-Listener'; Name = 'Start'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\WMI\Autologger\SetupPlatformTel'; Name = 'Start'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo'; Name = 'Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\InputPersonalization'; Name = 'RestrictImplicitInkCollection'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\InputPersonalization'; Name = 'RestrictImplicitTextCollection'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Personalization\Settings'; Name = 'AcceptedPrivacyPolicy'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # Windows 11 Privacy (Cross-Device, Phone Linking, Find My Device, SettingSync, Font Providers, Cloud Clipboard)
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CDP'; Name = 'RomeSdkChannelUserAuthzPolicy'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CDP'; Name = 'CdpSessionUserAuthzPolicy'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CDP'; Name = 'EnableRemoteLaunchToast'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CrossDeviceResume\Configuration'; Name = 'IsResumeAllowed'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Name = 'EnableMmx'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\FindMyDevice'; Name = 'AllowFindMyDevice'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\SettingSync'; Name = 'DisableSettingSync'; Value = 2; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\SettingSync'; Name = 'DisableSettingSyncUserOverride'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Name = 'EnableFontProviders'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Name = 'AllowCrossDeviceClipboard'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Name = 'DisableOneSettingsDownloads'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\WindowsMitigation'; Name = 'UserPreference'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\FileHistory'; Name = 'Disabled'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\NetCache'; Name = 'Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # Windows 11 24H2-26H2: отключение AI (Copilot, Recall), Bing-поиска, Виджетов, Activity History и фонового Edge
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot'; Name = 'TurnOffWindowsCopilot'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot'; Name = 'TurnOffWindowsCopilot'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI'; Name = 'DisableRecall'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Policies\Microsoft\Windows\Explorer'; Name = 'DisableSearchBoxSuggestions'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer'; Name = 'DisableSearchBoxSuggestions'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'TaskbarDa'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh'; Name = 'AllowNewsAndInterests'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\NewsAndInterests\AllowNewsAndInterests'; Name = 'value'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Name = 'EnableActivityFeed'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Name = 'EnableCdp'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Name = 'PublishUserActivities'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Name = 'UploadUserActivities'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'; Name = 'StartupBoostEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'; Name = 'BackgroundModeEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'; Name = 'StandaloneHubsSidebarEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate'; Name = 'AutoUpdateCheckPeriodMinutes'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\EdgeUpdate\Clients\{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}\Commands\on-logon-autolaunch'; Name = 'Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}\Commands\on-logon-autolaunch'; Name = 'AutoRunOnLogon'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}\Commands\on-logon-startup-boost'; Name = 'AutoRunOnLogon'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}\Commands\on-os-upgrade'; Name = 'AutoRunOnOSUpgrade'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # Windows Search: отключение веб-поиска, истории, удалённых запросов, индексации съёмных дисков и Search UI (без переименования exe)
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'DisableSearch'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'DisableWebSearch'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'ConnectedSearchUseWeb'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'ConnectedSearchUseWebOverMeteredConnections'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'AllowCloudSearch'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'AllowSearchToUseLocation'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'PreventRemoteQueries'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'DisableRemovableDriveIndexing'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Name = 'EnableDynamicContentInWSB'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Policies\Microsoft\Windows\Explorer'; Name = 'DisableSearchHistory'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings'; Name = 'IsDynamicSearchBoxEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings'; Name = 'IsMSACloudSearchEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings'; Name = 'IsAADCloudSearchEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'; Name = 'BingSearchEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # Брандмауэр Windows оставляем включённым (нужно для ServerPickerX, античитов и правил фильтрации), но отключаем всплывающие уведомления
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\DomainProfile'; Name = 'EnableFirewall'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\StandardProfile'; Name = 'EnableFirewall'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\PublicProfile'; Name = 'EnableFirewall'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\DomainProfile'; Name = 'DisableNotifications'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\StandardProfile'; Name = 'DisableNotifications'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\PublicProfile'; Name = 'DisableNotifications'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsFirewall\DomainProfile'; Name = 'DisableNotifications'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsFirewall\PrivateProfile'; Name = 'DisableNotifications'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsFirewall\PublicProfile'; Name = 'DisableNotifications'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # Отключение всплывающих уведомлений Windows (Toasts)
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications'; Name = 'ToastEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings'; Name = 'NOC_GLOBAL_SETTING_TOASTS_ENABLED'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings'; Name = 'NOC_GLOBAL_SETTING_ALLOW_NOTIFICATION_SOUND'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings'; Name = 'NOC_GLOBAL_SETTING_ALLOW_CRITICAL_TOASTS_ABOVE_LOCK'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings'; Name = 'NOC_GLOBAL_SETTING_ALLOW_TOASTS_ABOVE_LOCK'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.Suggested'; Name = 'Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.AutoPlay'; Name = 'Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.SecurityAndMaintenance'; Name = 'Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.StartupApp'; Name = 'Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement'; Name = 'ScoobeSystemSettingEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # Классический Блокнот (notepad.exe без UWP-редиректа и баннера Store) и классическое ПКМ-меню Windows 10
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\notepad.exe'; Name = 'UseFilter'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Notepad'; Name = 'ShowStoreBanner'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32'; Name = ''; Value = ''; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    # privacy/docs/recall.md & microsoft-copilot.md (Recall, Click to Do, Paint AI)
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI'; Name = 'AllowRecallEnablement'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI'; Name = 'DisableAIDataAnalysis'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI'; Name = 'DisableClickToDo'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint'; Name = 'DisableCocreator'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint'; Name = 'DisableGenerativeFill'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint'; Name = 'DisableImageCreator'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # privacy/docs/suggestions-tips-tricks.md (ContentDeliveryManager, CloudContent, Spotlight)
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'ContentDeliveryAllowed'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'FeatureManagementEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'OemPreInstalledAppsEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'PreInstalledAppsEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'PreInstalledAppsEverEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'RotatingLockScreenOverlayEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SilentInstalledAppsEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SubscribedContentEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SubscribedContent-338387Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name = 'SubscribedContent-353698Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent'; Name = 'DisableCloudOptimizedContent'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent'; Name = 'DisableConsumerAccountStateContent'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent'; Name = 'DisableSoftLanding'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent'; Name = 'DisableThirdPartySuggestions'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent'; Name = 'DisableWindowsConsumerFeatures'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Policies\Microsoft\Windows\CloudContent'; Name = 'DisableWindowsSpotlightFeatures'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'Start_IrisRecommendations'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # privacy/docs/general-telemetry.md, onedrive.md, find-my-device.md, wer.md
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection'; Name = 'MaxTelemetryAllowed'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Name = 'AllowDeviceNameInTelemetry'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Name = 'DoNotShowFeedbackNotifications'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Name = 'LimitDiagnosticLogCollection'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Name = 'LimitDumpCollection'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Policies\Microsoft\Windows\CloudContent'; Name = 'DisableTailoredExperiencesWithDiagnosticData'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy'; Name = 'TailoredExperiencesWithDiagnosticDataEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\SQMClient\Windows'; Name = 'CEIPEnable'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppCompat'; Name = 'DisableInventory'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\InputPersonalization'; Name = 'AllowInputPersonalization'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\TextInput'; Name = 'AllowLinguisticDataCollection'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\TabletPC'; Name = 'PreventHandwritingDataSharing'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Siuf\Rules'; Name = 'NumberOfSIUFInPeriod'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive'; Name = 'DisableFileSyncNGSC'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Windows\Pen\PLOC\Settings'; Name = 'TrackingEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting'; Name = 'AutoApproveOSDumps'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors'; Name = 'DisableLocationScripting'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # security/docs/password-reveal.md, remote-desktop, mrt/insider, gamebar, hibernation
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CredUI'; Name = 'DisablePasswordReveal'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance'; Name = 'fAllowToGetHelp'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services'; Name = 'fAllowToGetHelp'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services'; Name = 'fAllowUnsolicited'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\MRT'; Name = 'DontOfferThroughWUAU'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\MRT'; Name = 'DontReportInfectionInformation'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PreviewBuilds'; Name = 'AllowBuildPreview'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\GameBar'; Name = 'ShowStartupPanel'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Power'; Name = 'HibernateEnabledDefault'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # security/docs/wpbt.md
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager'; Name = 'DisableWpbtExecution'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # security/docs/bitlocker-efs.md & downloads-blocking.md
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\BitLocker'; Name = 'PreventDeviceEncryption'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Attachments'; Name = 'SaveZoneInformation'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Attachments'; Name = 'SaveZoneInformation'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Associations'; Name = 'LowRiskFileTypes'; Value = '.exe;.bat;.cmd;.ps1;.msi;.msp;.reg;.vbs;.js;.zip;.7z;.rar'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Associations'; Name = 'LowRiskFileTypes'; Value = '.exe;.bat;.cmd;.ps1;.msi;.msp;.reg;.vbs;.js;.zip;.7z;.rar'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings\Zones\3'; Name = '1806'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # security/docs/windows-update.md (Security Only: без автообновлений, драйверов, опционального хлама и CFR-фич)
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Name = 'ExcludeWUDriversInQualityUpdate'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DriverSearching'; Name = 'DontSearchWindowsUpdate'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DriverSearching'; Name = 'SearchOrderConfig'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching'; Name = 'SearchOrderConfig'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching'; Name = 'DontSearchWindowsUpdate'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'; Name = 'ExcludeWUDriversInQualityUpdate'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Device Metadata'; Name = 'PreventDeviceMetadataFromNetwork'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Name = 'AllowOptionalContent'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Name = 'AllowTemporaryEnterpriseFeatureControl'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Name = 'ManagePreviewBuildsPolicyValue'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; Name = 'AUOptions'; Value = 2; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; Name = 'NoAutoUpdate'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; Name = 'AutomaticMaintenanceEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; Name = 'NoAutoRebootWithLoggedOnUsers'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # power/docs/energy-estimation.md & hibernation.md (Fast Startup)
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Power'; Name = 'EnergyEstimationEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power'; Name = 'HiberbootEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # privacy/docs/location.md & biometrics.md
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors'; Name = 'DisableLocation'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # AutoSettingsPS (Set-UAC DisableUAC: всегда полные права администратора без всплывающих запросов UAC)
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'; Name = 'EnableLUA'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'; Name = 'ConsentPromptBehaviorAdmin'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'; Name = 'PromptOnSecureDesktop'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'; Name = 'EnableVirtualization'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # Классический консольный хост для PowerShell (вместо Windows Terminal)
    @{ Path = 'HKCU:\Console\%%Startup'; Name = 'DelegationConsole'; Value = '{B23D10C0-E52E-411E-9D5B-C09FDF709C7D}'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Console\%%Startup'; Name = 'DelegationTerminal'; Value = '{B23D10C0-E52E-411E-9D5B-C09FDF709C7D}'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    # AutoSettingsPS (полезные: открывать "Этот компьютер" в Проводнике + системный значок "Этот компьютер" на рабочем столе + запрет пробуждения для обслуживания)
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'LaunchTo'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel'; Name = '{20D04FE0-3AEA-1069-A2D8-08002B30309D}'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\ClassicStartMenu'; Name = '{20D04FE0-3AEA-1069-A2D8-08002B30309D}'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\Maintenance'; Name = 'WakeUp'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Biometrics'; Name = 'Enabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # visibility/docs/hide-lock-screen.md, file extensions, hide-shortcut-icon.md (- Ярлык), dark-mode, taskbar cleanup
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Personalization'; Name = 'NoLockScreen'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'HideFileExt'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'Hidden'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'UseCompactMode'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\NamingTemplates'; Name = 'ShortcutNameTemplate'; Value = '%s.lnk'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'; Name = 'AppsUseLightTheme'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'; Name = 'SystemUsesLightTheme'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize'; Name = 'AppsUseLightTheme'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # Игры, GPU, звук (Discord) и удобство Windows 11 (DirectX Windowed Optimizations, Game Mode, End Task, LongPaths)
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'; Name = 'HwSchTreatExperimentalAsStable'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\Scheduler'; Name = 'HwQueuedRenderPacketGroupLimit'; Value = 2; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'; Name = 'TdrLevel'; Value = 3; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'; Name = 'TdrDebugMode'; Value = 2; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem'; Name = 'DisableDeleteNotification'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control'; Name = 'WaitToKillServiceTimeout'; Value = '5000'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Control Panel\Desktop'; Name = 'WaitToKillTimeout'; Value = '5000'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Control Panel\Desktop'; Name = 'HungAppTimeout'; Value = '5000'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Control Panel\Desktop'; Name = 'AutoEndTasks'; Value = '0'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'; Name = 'SystemResponsiveness'; Value = 10; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'; Name = 'NetworkThrottlingIndex'; Value = -1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters'; Name = 'DisabledComponents'; Value = 255; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl'; Name = 'Win32PrioritySeparation'; Value = 38; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'; Name = 'DirectXUserGlobalSettings'; Value = 'SwapEffectUpgradeEnable=1;VRROptimizeEnable=0;'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Software\Microsoft\GameBar'; Name = 'AutoGameModeEnabled'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR'; Name = 'AllowAutoGameMode'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\GameBar'; Name = 'UseNexusForGameBarEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\GameBar'; Name = 'GamepadNexusChordEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Multimedia\Audio'; Name = 'UserDuckingPreference'; Value = 3; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Authentication\LogonUI\BootAnimation'; Name = 'DisableStartupSound'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarDeveloperSettings'; Name = 'TaskbarEndTask'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem'; Name = 'LongPathsEnabled'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'MultiTaskingAltTabFilter'; Value = 3; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CDP'; Name = 'DragTrayEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'DisallowShaking'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control'; Name = 'SvcHostSplitThresholdInKB'; Value = 3670016; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\EnergyEstimation\TaggedEnergy'; Name = 'DisableTaggedEnergyLogging'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling'; Name = 'PowerThrottlingOff'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\StorPort'; Name = 'TelemetryCriticalEventEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\usbflags'; Name = 'DisableHCS0Idle'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters'; Name = 'SMB1'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\OperationStatusManager'; Name = 'EnthusiastMode'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Winlogon'; Name = 'RestartApps'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\AutoplayHandlers'; Name = 'DisableAutoplay'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # Формат времени (24 часа) и дата по-русски (число.месяц.год)
    @{ Path = 'HKCU:\Control Panel\International'; Name = 'sShortTime'; Value = 'H:mm'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Control Panel\International'; Name = 'sTimeFormat'; Value = 'H:mm:ss'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Control Panel\International'; Name = 'iTime'; Value = '1'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Control Panel\International'; Name = 'sShortDate'; Value = 'dd.MM.yyyy'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Control Panel\International'; Name = 'sLongDate'; Value = "d MMMM yyyy 'г.'"; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    @{ Path = 'HKCU:\Control Panel\International'; Name = 'iFirstDayOfWeek'; Value = '0'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    # Чёрная панель задач и Пуск (#000000/#191919) + синий акцент Windows 11 (слоты 0-3 синие, 4-7 чёрные)
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'; Name = 'ColorPrevalence'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\DWM'; Name = 'ColorPrevalence'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent'; Name = 'AccentPalette'; Value = ([byte[]](0x99,0xeb,0xff,0x00,0x4c,0xc2,0xff,0x00,0x00,0x91,0xf8,0x00,0x00,0x78,0xd4,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00)); Kind = [Microsoft.Win32.RegistryValueKind]::Binary },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent'; Name = 'StartColorMenu'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent'; Name = 'AccentColorMenu'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\DWM'; Name = 'EnableWindowColorization'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\DWM'; Name = 'AccentColor'; Value = ([int]0xff191919); Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\DWM'; Name = 'ColorizationColor'; Value = ([int]0xc4191919); Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\DWM'; Name = 'ColorizationAfterglow'; Value = ([int]0xc4191919); Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Control Panel\Colors'; Name = 'Background'; Value = '0 0 0'; Kind = [Microsoft.Win32.RegistryValueKind]::String },
    # Настройки Проводника FR33THY (без рекламы OneDrive/Office, без лишних подсказок, полный путь)
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer'; Name = 'ShowFrequent'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer'; Name = 'ShowCloudFilesInQuickAccess'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'ShowSyncProviderNotifications'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings'; Name = 'IsDeviceSearchHistoryEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\CabinetState'; Name = 'FullPath'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'FolderContentsInfoTip'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'ShowInfoTip'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'ShowPreviewHandlers'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'SharingWizardOn'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'ShowStatusBar'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Classes\CLSID\{F02C1A0D-BE21-4350-88B0-7367FC96EF3C}'; Name = 'System.IsPinnedToNameSpaceTree'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'; Name = 'SearchboxTaskbarMode'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'ShowTaskViewButton'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'TaskbarMn'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'ShowCopilotButton'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer'; Name = 'EnableAutoTray'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # Дополнения 24H2/25H2: фоновые UWP-приложения, приватность AI/датчиков, NTFS LastAccess, Dynamic Lighting, Store AutoDownload
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'; Name = 'BackgroundAppGlobalToggle'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications'; Name = 'GlobalUserDisabled'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy'; Name = 'LetAppsAccessSystemAIModels'; Value = 2; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy'; Name = 'LetAppsAccessHumanPresence'; Value = 2; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy'; Name = 'LetAppsAccessBackgroundSpatialPerception'; Value = 2; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy'; Name = 'LetAppsAccessGazeInput'; Value = 2; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy'; Name = 'LetAppsGetDiagnosticInfo'; Value = 2; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy'; Name = 'LetAppsAccessMotion'; Value = 2; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem'; Name = 'NtfsDisableLastAccessUpdate'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'ShouldPrelaunchFileExplorer'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power'; Name = 'SleepStudyDisabled'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\StorageSense'; Name = 'AllowStorageSenseGlobal'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Lighting'; Name = 'AmbientLightingEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Lighting'; Name = 'ControlledByForegroundApp'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\WindowsNotepad'; Name = 'DisableAIFeatures'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\input\Settings'; Name = 'InsightsEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CrossDeviceResume\Configuration'; Name = 'IsOneDriveResumeAllowed'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lock Screen'; Name = 'LockScreenWidgetsEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'; Name = 'AudioCaptureEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'; Name = 'CursorCaptureEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'; Name = 'MicrophoneCaptureEnabled'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard'; Name = 'LsaCfgFlags'; Value = 0; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore'; Name = 'AutoDownload'; Value = 2; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    # Запрет автовозврата AI/Bloat UWP-пакетов политикой Windows 11 24H2/25H2 (RemoveDefaultMicrosoftStorePackages)
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Appx\RemoveDefaultMicrosoftStorePackages'; Name = 'Enabled'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Appx\RemoveDefaultMicrosoftStorePackages\Microsoft.Copilot_8wekyb3d8bbwe'; Name = 'RemovePackage'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Appx\RemoveDefaultMicrosoftStorePackages\Microsoft.MicrosoftOfficeHub_8wekyb3d8bbwe'; Name = 'RemovePackage'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord },
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Appx\RemoveDefaultMicrosoftStorePackages\Clipchamp.Clipchamp_yxz26nhyzhsrt'; Name = 'RemovePackage'; Value = 1; Kind = [Microsoft.Win32.RegistryValueKind]::DWord }
)

foreach ($entry in $regEntries) {
    Set-RegVerified -Path $entry.Path -Name $entry.Name -Value $entry.Value -Kind $entry.Kind -BackupList $backupItems -DryRun:$isDryRun
}

# Мгновенное отключение всплывающих запросов Брандмауэра ("Разрешить доступ к сетям?") без перезагрузки
if (Get-Command Get-NetFirewallProfile -ErrorAction SilentlyContinue) {
    $fwProfilesToMute = @(Get-NetFirewallProfile -ErrorAction SilentlyContinue | Where-Object { $_.NotifyOnListen -ne 'False' })
    if ($fwProfilesToMute.Count -eq 0) {
        Write-Log '  [CONFIGURED] Уведомления Брандмауэра (NotifyOnListen = False) уже отключены.' DarkGray
    } elseif ($isDryRun) {
        Write-Log "  [AUDIT] Будут отключены всплывающие запросы Брандмауэра (NotifyOnListen = False) для профилей: $(($fwProfilesToMute.Name) -join ', ')" Yellow
    } else {
        try {
            Set-NetFirewallProfile -Profile Domain,Private,Public -NotifyOnListen False -ErrorAction Stop
            Write-Log '  [PASS] Отключены всплывающие запросы Брандмауэра (NotifyOnListen = False).' Green
        } catch {
            Write-Log "  [WARN] Не удалось отключить NotifyOnListen через NetSecurity: $($_.Exception.Message)" Yellow
        }
    }
}

# Pin current Windows 11 release version (prevents forced feature upgrades while keeping Microsoft Store functional)
$winDisplayVer = (Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -Name 'DisplayVersion' -ErrorAction SilentlyContinue).DisplayVersion
if (-not [string]::IsNullOrWhiteSpace($winDisplayVer)) {
    Set-RegVerified -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' -Name 'TargetReleaseVersion' -Value 1 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun
    Set-RegVerified -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' -Name 'ProductVersion' -Value 'Windows 11' -Kind String -BackupList $backupItems -DryRun:$isDryRun
    Set-RegVerified -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' -Name 'TargetReleaseVersionInfo' -Value $winDisplayVer -Kind String -BackupList $backupItems -DryRun:$isDryRun
}

if ($env:SESSIONNAME -like 'RDP-*') {
    Write-Log '  [SKIPPED] Active RDP session detected — skipping fDenyTSConnections=1 to preserve connection.' DarkGray
} else {
    Set-RegVerified -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' -Name 'fDenyTSConnections' -Value 1 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun
}

# Immediate IPv6 (ms_tcpip6) binding removal on adapters (complements Tcpip6\Parameters\DisabledComponents=255)
if ($env:SESSIONNAME -like 'RDP-*') {
    Write-Log '  [SKIPPED] Active RDP session — skipping live ms_tcpip6 unbind (DisabledComponents=255 applies on reboot).' DarkGray
} elseif (Get-Command Get-NetAdapterBinding -ErrorAction SilentlyContinue) {
    $v6Bindings = @(Get-NetAdapterBinding -ComponentID 'ms_tcpip6' -ErrorAction SilentlyContinue | Where-Object { $_.Enabled })
    if ($v6Bindings.Count -eq 0) {
        Write-Log '  [OK] Привязка IPv6 (ms_tcpip6) уже отключена на всех адаптерах.' DarkGray
        $script:QaStats.AlreadyValid++
    } else {
        foreach ($v6b in $v6Bindings) {
            if ($isDryRun) {
                Write-Log "  [AUDIT] Будет отключён IPv6 (ms_tcpip6) на адаптере: $($v6b.Name)" Yellow
                $script:QaStats.AuditPending++
            } else {
                try {
                    Disable-NetAdapterBinding -Name $v6b.Name -ComponentID 'ms_tcpip6' -ErrorAction Stop | Out-Null
                    Write-Log "  [PASS] Отключён IPv6 (ms_tcpip6) на адаптере: $($v6b.Name)" Green
                    $script:QaStats.Applied++
                } catch {
                    Write-Log "  [WARN] Не удалось отключить ms_tcpip6 на $($v6b.Name): $($_.Exception.Message)" Yellow
                    $script:QaStats.Warnings++
                }
            }
        }
    }
}

# Page Combining: по стандарту оптимизации отключаем только при достаточном объёме ОЗУ (>= 32 ГБ)
$totalRamBytes = (Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction SilentlyContinue).TotalPhysicalMemory
if ($totalRamBytes -ge 30GB) {
    Set-RegVerified -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' -Name 'DisablePageCombining' -Value 1 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun
} else {
    Write-Log '  [SKIPPED] DisablePageCombining не применяется при ОЗУ < 32 ГБ.' DarkGray
}

# Nohuto: отключение энергосбережения USB-устройств (EnhancedPowerManagementEnabled, AllowIdleIrpInD3, DeviceIdleEnabled)
$usbDevParamKeys = @(Get-ChildItem -Path 'HKLM:\SYSTEM\CurrentControlSet\Enum\USB\*\*\Device Parameters' -ErrorAction SilentlyContinue)
$usbPmNames = @('EnhancedPowerManagementEnabled', 'AllowIdleIrpInD3', 'DeviceIdleEnabled')
foreach ($udp in $usbDevParamKeys) {
    $udpHklmPath = $udp.Name -replace '^HKEY_LOCAL_MACHINE\\', 'HKLM:\'
    foreach ($pmName in $usbPmNames) {
        $pmState = Get-RegState -Path $udpHklmPath -Name $pmName
        if ($pmState.ValueExists -and [int]$pmState.Value -ne 0) {
            Set-RegVerified -Path $udpHklmPath -Name $pmName -Value 0 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun
        }
    }
}

# Проверка HAGS (на Windows 11 отсутствие HwSchMode = включённый HAGS по умолчанию), HwSchThreadOffloadMode (24H2+), StorPort (отсутствие = off по умолчанию), конфликтов MPO и MMCSS
Set-RegVerified -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\StorPort' -Name 'TelemetryPerformanceEnabled' -Value 0 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun -DefaultWhenAbsent
$osBuildInt = [int]((Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -Name 'CurrentBuildNumber' -ErrorAction SilentlyContinue).CurrentBuildNumber)
$hagsState = Get-RegState -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode'
if (-not $hagsState.ValueExists -or [int]$hagsState.Value -in @(0, 2)) {
    Write-Log "  [CONFIGURED] HAGS (HwSchMode) уже включён (фактически: $(if ($hagsState.ValueExists) { $hagsState.Value } else { '<отсутствует = 0/вкл. на Win11>' }))." DarkGray
} else {
    Set-RegVerified -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode' -Value 2 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun
}
if ($osBuildInt -ge 26100) {
    Set-RegVerified -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\Scheduler' -Name 'HwSchThreadOffloadMode' -Value 2 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun -DefaultWhenAbsent
} else {
    Write-Log "  [NOT APPLICABLE] HwSchThreadOffloadMode применяется только на Windows 11 24H2+ (текущий билд: $osBuildInt)." DarkGray
}

$mpoGfx = Get-RegState -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'DisableOverlays'
$mpoDwm = Get-RegState -Path 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm' -Name 'OverlayTestMode'
if (($mpoGfx.ValueExists -and [int]$mpoGfx.Value -eq 1) -or ($mpoDwm.ValueExists -and [int]$mpoDwm.Value -eq 5)) {
    Write-Log '  [CONFLICT] Обнаружен сторонний конфликт: MPO (Multiplane Overlay) отключён — в оконном/borderless режиме возможна лишняя задержка кадра DWM.' Yellow
} else {
    Write-Log '  [CONFIGURED] MPO (Multiplane Overlay) активен по умолчанию (Hardware Independent Flip).' DarkGray
}

$srState = Get-RegState -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'SystemResponsiveness'
if ($srState.ValueExists -and $srState.Kind -eq 'DWord') {
    if ([int]$srState.Value -eq 100) {
        Write-Log '  [CONFLICT] Конфликт MMCSS: SystemResponsiveness=100 полностью отключал приоритет аудио/игровых потоков MMCSS -> исправляем на 10.' Yellow
    } elseif ([int]$srState.Value -lt 10 -or [int]$srState.Value -gt 100) {
        Write-Log "  [CONFLICT] Конфликт MMCSS: SystemResponsiveness=$($srState.Value) игнорировался ядром и сбрасывался в 20 -> исправляем на 10." Yellow
    }
}
$ntState = Get-RegState -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'NetworkThrottlingIndex'
if ($ntState.ValueExists) {
    if ($ntState.Kind -ne 'DWord') {
        Write-Log "  [CONFLICT] Конфликт MMCSS: NetworkThrottlingIndex имеет неверный тип ($($ntState.Kind) вместо DWord) -> исправляем на DWord -1 (0xFFFFFFFF)." Yellow
    } elseif ([int]$ntState.Value -eq 0) {
        Write-Log '  [CONFLICT] Конфликт MMCSS: NetworkThrottlingIndex=0 ограничивался драйвером до 1 пакета -> исправляем на -1 (без лимита).' Yellow
    }
}

# Nohuto: диагностика всех PCIe-устройств с MessageSignaledInterruptProperties по ClassGUID и применение MSISupported=1 только к поддерживаемым игровым классам
$msiTargetGuids = @{
    '{4d36e968-e325-11ce-bfc1-08002be10318}' = 'Display'
    '{36fc9e60-c465-11cf-8056-444553540000}' = 'USB'
    '{4d36e97b-e325-11ce-bfc1-08002be10318}' = 'SCSIAdapter'
    '{4d36e96a-e325-11ce-bfc1-08002be10318}' = 'HDC'
    '{4d36e972-e325-11ce-bfc1-08002be10318}' = 'Net'
}
$pciDevices = @(Get-ChildItem -Path 'HKLM:\SYSTEM\CurrentControlSet\Enum\PCI\*\*' -ErrorAction SilentlyContinue)
foreach ($pdev in $pciDevices) {
    $pdevHklmPath = $pdev.Name -replace '^HKEY_LOCAL_MACHINE\\', 'HKLM:\'
    $msiPath = Join-Path $pdevHklmPath 'Device Parameters\Interrupt Management\MessageSignaledInterruptProperties'
    if (-not (Test-Path -LiteralPath $msiPath)) { continue }

    $cgState = Get-RegState -Path $pdevHklmPath -Name 'ClassGUID'
    $clsState = Get-RegState -Path $pdevHklmPath -Name 'Class'
    $descState = Get-RegState -Path $pdevHklmPath -Name 'DeviceDesc'
    $devName = if ($descState.ValueExists) { ($descState.Value.ToString() -replace '^.*;', '') } else { $pdev.PSChildName }

    $guidStr = if ($cgState.ValueExists) { $cgState.Value.ToString().ToLowerInvariant() } else { '' }
    $resolvedClass = if ($guidStr -and $msiTargetGuids.ContainsKey($guidStr)) {
        $msiTargetGuids[$guidStr]
    } elseif ($clsState.ValueExists) {
        $clsState.Value.ToString()
    } else {
        $guidStr
    }

    $msiValState = Get-RegState -Path $msiPath -Name 'MSISupported'
    $msgLimState = Get-RegState -Path $msiPath -Name 'MessageNumberLimit'
    $msiCapable = $msiValState.ValueExists -or ($msgLimState.ValueExists -and [int]$msgLimState.Value -gt 0)
    $isTargetClass = ($guidStr -and $msiTargetGuids.ContainsKey($guidStr)) -or ($clsState.ValueExists -and ($clsState.Value -in $msiTargetGuids.Values))

    if (-not $msiCapable) {
        Write-Log "  [NOT APPLICABLE] PCI [$resolvedClass] $devName : драйвер не подтверждает поддержку MSI (не изменяем)." DarkGray
    } elseif (-not $isTargetClass) {
        $curMsiText = if ($msiValState.ValueExists) { "$($msiValState.Value)" } else { '<absent>' }
        Write-Log "  [NOT APPLICABLE] PCI [$resolvedClass] $devName : нецелевой класс (MSISupported=$curMsiText, не трогаем автоматически)." DarkGray
    } else {
        Set-RegVerified -Path $msiPath -Name 'MSISupported' -Value 1 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun
    }
}

# Раскрытие всех значков приложений в трее справа (Windows 11 NotifyIconSettings)
$notifyRoot = 'HKCU:\Control Panel\NotifyIconSettings'
if (Test-Path -LiteralPath $notifyRoot) {
    $notifyKeys = @(Get-ChildItem -LiteralPath $notifyRoot -ErrorAction SilentlyContinue)
    $promotedTodo = @()
    foreach ($nk in $notifyKeys) {
        $stProm = Get-RegState -Path $nk.PSPath -Name 'IsPromoted'
        if (-not ($stProm.ValueExists -and [int]$stProm.Value -eq 1)) {
            $promotedTodo += $nk
        }
    }
    if ($promotedTodo.Count -eq 0) {
        Write-Log '  [OK] Все значки приложений в трее справа уже раскрыты (IsPromoted = 1).' DarkGray
    } elseif ($isDryRun) {
        Write-Log "  [AUDIT] Будут раскрыты все значки в трее справа (IsPromoted = 1 для $($promotedTodo.Count) приложений)." Yellow
    } else {
        foreach ($nk in $promotedTodo) {
            Set-RegVerified -Path $nk.PSPath -Name 'IsPromoted' -Value 1 -Kind DWord -BackupList $backupItems -DryRun:$false
        }
        Write-Log "  [PASS] Раскрыты значки приложений в трее справа ($($promotedTodo.Count) шт.)." Green
    }
}

# Диспетчер задач: отключение столбца Status (TmColAppStatus) в settings.json
$tmJsonPath = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\TaskManager\settings.json'
if (-not (Test-Path -LiteralPath $tmJsonPath -PathType Leaf)) {
    if ($isDryRun) {
        Write-Log '  [AUDIT] TaskManager settings.json ещё не создан — при Apply будет инициализирован и отключён столбец Status.' Yellow
    } else {
        try {
            $tmProc = Start-Process -FilePath 'taskmgr.exe' -WindowStyle Minimized -PassThru -ErrorAction SilentlyContinue
            Start-Sleep -Milliseconds 1500
            if ($tmProc -and -not $tmProc.HasExited) {
                $null = $tmProc.CloseMainWindow()
                Start-Sleep -Milliseconds 800
                if (-not $tmProc.HasExited) { Stop-Process -Id $tmProc.Id -Force -ErrorAction SilentlyContinue }
            }
        } catch {}
    }
}
if (Test-Path -LiteralPath $tmJsonPath -PathType Leaf) {
    try {
        $tmRaw = [System.IO.File]::ReadAllText($tmJsonPath, [System.Text.Encoding]::UTF8)
        $tmObj = $tmRaw | ConvertFrom-Json
        $tab0 = $tmObj.ListSettings.Lists | Where-Object { $_.TabId -eq 0 } | Select-Object -First 1
        $statusCol = if ($tab0) { $tab0.Columns | Where-Object { $_.ColElementId -eq 'TmColAppStatus' } | Select-Object -First 1 } else { $null }
        if ($statusCol) {
            $curFlags = [int64]$statusCol.Flags
            $curChildIdx = [int64]$statusCol.ChildColIndex
            $targetFlags = ($curFlags -bor 16777216L) -band (-bnot 1L)
            if (($curFlags -eq $targetFlags) -and ($curChildIdx -eq 4294967295L)) {
                Write-Log '  [OK] Диспетчер задач: столбец Status уже отключён.' DarkGray
            } elseif ($isDryRun) {
                Write-Log "  [AUDIT] Диспетчер задач: будет снят столбец Status (Flags: $curFlags -> $targetFlags, ChildColIndex: $curChildIdx -> 4294967295)." Yellow
            } else {
                Get-Process -Name 'Taskmgr' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
                Start-Sleep -Milliseconds 300
                $backupCopy = Join-Path $BackupDir ("taskmgr_settings_{0}.json.bak" -f $Timestamp)
                if (-not (Test-Path -LiteralPath $BackupDir)) { New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null }
                Copy-Item -LiteralPath $tmJsonPath -Destination $backupCopy -Force
                $backupItems.Add([pscustomobject]@{ Type = 'SteamFile'; Path = $tmJsonPath; Existed = $true; BackupCopy = $backupCopy })
                $statusCol.Flags = $targetFlags
                $statusCol.ChildColIndex = 4294967295L
                $newJson = $tmObj | ConvertTo-Json -Depth 12 -Compress
                [System.IO.File]::WriteAllText($tmJsonPath, $newJson, [System.Text.UTF8Encoding]::new($false))
                $verifyObj = ([System.IO.File]::ReadAllText($tmJsonPath, [System.Text.Encoding]::UTF8)) | ConvertFrom-Json
                $vCol = ($verifyObj.ListSettings.Lists | Where-Object { $_.TabId -eq 0 } | Select-Object -First 1).Columns | Where-Object { $_.ColElementId -eq 'TmColAppStatus' } | Select-Object -First 1
                if ($vCol -and ([int64]$vCol.Flags -eq $targetFlags) -and ([int64]$vCol.ChildColIndex -eq 4294967295L)) {
                    Write-Log '  [PASS] Диспетчер задач: столбец Status отключён.' Green
                } else {
                    Write-Log '  [FAIL] Диспетчер задач: не удалось отключить столбец Status.' Red
                }
            }
        }
    } catch {
        Write-Log "  [WARN] TaskManager settings.json: $($_.Exception.Message)" Yellow
    }
}

# Открепление стандартного хлама с панели задач (Microsoft Edge / Microsoft Store / Mail — оставляем Проводник)
$taskbarPinDir = Join-Path $env:APPDATA 'Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar'
if (Test-Path -LiteralPath $taskbarPinDir) {
    $bloatPins = @(Get-ChildItem -LiteralPath $taskbarPinDir -Filter '*.lnk' -File -ErrorAction SilentlyContinue | Where-Object {
        $_.BaseName -match '^(Microsoft Edge|Microsoft Store|Mail|Почта)'
    })
    if ($bloatPins.Count -eq 0) {
        Write-Log '  [SKIPPED] Стандартный хлам (Edge/Store) на панели задач отсутствует.' DarkGray
    } else {
        $shApp = $null
        $shFolder = $null
        if (-not $isDryRun) {
            try {
                $shApp = New-Object -ComObject Shell.Application
                $shFolder = $shApp.Namespace($taskbarPinDir)
            } catch {}
        }
        foreach ($pin in $bloatPins) {
            if ($isDryRun) {
                Write-Log "  [AUDIT] Будет откреплён ярлык с панели задач: $($pin.Name)" Yellow
            } else {
                $backupCopy = Join-Path $BackupDir ("taskbar_{0}_{1}.bak" -f $pin.BaseName, $Timestamp)
                if (-not (Test-Path -LiteralPath $BackupDir)) { New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null }
                Copy-Item -LiteralPath $pin.FullName -Destination $backupCopy -Force
                $backupItems.Add([pscustomobject]@{ Type = 'SteamFile'; Path = $pin.FullName; Existed = $true; BackupCopy = $backupCopy })
                if ($shFolder) {
                    try {
                        $item = $shFolder.ParseName($pin.Name)
                        if ($item) {
                            foreach ($v in $item.Verbs()) {
                                $vn = ($v.Name -replace '&', '').Trim()
                                if ($vn -match 'Unpin from taskbar|Открепить от панели задач') {
                                    $v.DoIt()
                                    Start-Sleep -Milliseconds 300
                                    break
                                }
                            }
                        }
                    } catch {}
                }
                if (Test-Path -LiteralPath $pin.FullName) {
                    Remove-Item -LiteralPath $pin.FullName -Force -ErrorAction SilentlyContinue
                }
                if (Test-Path -LiteralPath $pin.FullName) {
                    Write-Log "  [FAIL] Не удалось удалить ярлык $($pin.Name)" Red
                } else {
                    Write-Log "  [PASS] Откреплён хлам с панели задач: $($pin.Name)" Green
                }
            }
        }
        if ($shApp) { [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($shApp) }
    }
}

# Страховка: если призрак Edge/Store остался в бинарном кэше Taskband (Favorites) после удаления .lnk
$tbPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Taskband'
$tbFav = Get-RegState -Path $tbPath -Name 'Favorites'
if ($tbFav.ValueExists -and $tbFav.Value -is [byte[]]) {
    $tbText = [System.Text.Encoding]::Unicode.GetString([byte[]]$tbFav.Value)
    if ($tbText -match 'msedge\.exe|MicrosoftEdge|Microsoft\.MicrosoftEdge') {
        if ($isDryRun) {
            Write-Log '  [AUDIT] В кэше Taskband найден закреплённый Microsoft Edge — кэш Taskband будет очищен.' Yellow
        } else {
            Remove-ItemProperty -LiteralPath $tbPath -Name 'Favorites' -ErrorAction SilentlyContinue
            Remove-ItemProperty -LiteralPath $tbPath -Name 'FavoritesResolve' -ErrorAction SilentlyContinue
            Write-Log '  [PASS] Очищен кэш Taskband от закреплённого Microsoft Edge.' Green
        }
    }
}

# system/docs/dwm-values.md (восстановление MPO: удаление OverlayTestMode, если отключено в сборке)
$mpoPath = 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm'
$mpoState = Get-RegState -Path $mpoPath -Name 'OverlayTestMode'
if ($mpoState.ValueExists) {
    if ($isDryRun) {
        Write-Log "  [AUDIT] Будет удалён $mpoPath\OverlayTestMode (= $($mpoState.Value)) для включения MPO по стандарту оптимизации." Yellow
    } else {
        $backupItems.Add([pscustomobject]@{
            Type        = 'Registry'
            Path        = $mpoPath
            Name        = 'OverlayTestMode'
            ValueExists = $true
            Kind        = $mpoState.Kind
            Value       = $mpoState.Value
        })
        Remove-ItemProperty -LiteralPath $mpoPath -Name 'OverlayTestMode' -ErrorAction SilentlyContinue
        $mpoAfter = Get-RegState -Path $mpoPath -Name 'OverlayTestMode'
        if ($mpoAfter.ValueExists) {
            Write-Log '  [FAIL] Не удалось удалить OverlayTestMode.' Red
            throw 'Верификация удаления OverlayTestMode не пройдена'
        }
        Write-Log '  [PASS][REBOOT REQUIRED] Удалён OverlayTestMode — MPO включён.' Green
    }
} else {
    Write-Log '  [SKIPPED] MPO уже включён (OverlayTestMode отсутствует).' DarkGray
}

# system/docs/heap-type (по стандарту оптимизации глобальный Segment Heap ломает совместимость; удаляем, если включён в сборке)
$segHeapPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Segment Heap'
$segHeapState = Get-RegState -Path $segHeapPath -Name 'Enabled'
if ($segHeapState.ValueExists) {
    if ($isDryRun) {
        Write-Log "  [AUDIT] Будет удалён $segHeapPath\Enabled (= $($segHeapState.Value)) для стабильности (Heap Type)." Yellow
    } else {
        $backupItems.Add([pscustomobject]@{
            Type        = 'Registry'
            Path        = $segHeapPath
            Name        = 'Enabled'
            ValueExists = $true
            Kind        = $segHeapState.Kind
            Value       = $segHeapState.Value
        })
        Remove-ItemProperty -LiteralPath $segHeapPath -Name 'Enabled' -ErrorAction SilentlyContinue
        $segHeapAfter = Get-RegState -Path $segHeapPath -Name 'Enabled'
        if ($segHeapAfter.ValueExists) {
            Write-Log '  [FAIL] Не удалось удалить Segment Heap\Enabled.' Red
            throw 'Верификация удаления Segment Heap\Enabled не пройдена'
        }
        Write-Log '  [PASS][REBOOT REQUIRED] Удалён глобальный Segment Heap\Enabled (возврат штатного Heap Type).' Green
    }
} else {
    Write-Log '  [SKIPPED] Глобальный Segment Heap\Enabled отсутствует (штатный режим по стандарту оптимизации).' DarkGray
}

# power/docs/audio-idle.md (отключение энергосбережения аудиокодеков без изменения новых устройств)
$audioClass = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e96c-e325-11ce-bfc1-08002be10318}'
if (Test-Path -LiteralPath $audioClass) {
    $zero4 = [byte[]](0, 0, 0, 0)
    Get-ChildItem -LiteralPath $audioClass -ErrorAction SilentlyContinue | ForEach-Object {
        $psKey = Join-Path $_.PSPath 'PowerSettings'
        if (Test-Path -LiteralPath $psKey) {
            foreach ($aName in @('ConservationIdleTime', 'PerformanceIdleTime', 'CSConservationIdleTime', 'CSPerformanceIdleTime')) {
                $st = Get-RegState -Path $psKey -Name $aName
                if ($st.ValueExists) {
                    Set-RegVerified -Path $psKey -Name $aName -Value $zero4 -Kind Binary -BackupList $backupItems -DryRun:$isDryRun
                }
            }
        }
    }
}

# visibility/docs/hide-shortcut-icon.md (убрать стрелки ярлыков через Blank.ico без чёрного квадрата)
$blankDir = Join-Path $env:ProgramData 'Win11Optimizer'
$blankIco = Join-Path $blankDir 'Blank.ico'
$blankUrl = 'https://github.com/nohuto/Files/releases/download/miscellaneous/Blank.ico'
if (-not (Test-Path -LiteralPath $blankIco -PathType Leaf)) {
    if ($isDryRun) {
        Write-Log "  [AUDIT] Будет скачан Blank.ico и убраны стрелки ярлыков (Shell Icons\29)." Yellow
    } else {
        try {
            if (-not (Test-Path -LiteralPath $blankDir)) { New-Item -ItemType Directory -Path $blankDir -Force | Out-Null }
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            Invoke-WebRequest -Uri $blankUrl -OutFile $blankIco -UseBasicParsing -TimeoutSec 15
        } catch {
            Write-Log "  [WARN] Не удалось скачать Blank.ico (нет интернета) — стрелки ярлыков пропущены." Yellow
        }
    }
}
if (Test-Path -LiteralPath $blankIco -PathType Leaf) {
    Set-RegVerified -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons' -Name '29' -Value "$blankIco,0" -Kind String -BackupList $backupItems -DryRun:$isDryRun
}

# 3. Сжатие памяти (отключается всегда, если включено)
Write-SectionBanner -Step 3 -Total 6 -Title 'Проверка MemoryCompression...'
$mm = Get-MMAgent -ErrorAction SilentlyContinue
if (-not $mm) {
    Write-Log '  [SKIP] Get-MMAgent недоступен.' Yellow
} elseif (-not $mm.MemoryCompression) {
    Write-Log '  [OK] MemoryCompression уже отключено.' DarkGray
} elseif ($isDryRun) {
    Write-Log '  [AUDIT] MemoryCompression: True -> False' Yellow
} else {
    $backupItems.Add([pscustomobject]@{ Type = 'MemoryCompression'; Value = $true })
    Disable-MMAgent -MemoryCompression
    $mmAfter = Get-MMAgent
    if ($mmAfter.MemoryCompression) {
        Write-Log '  [FAIL] Не удалось отключить MemoryCompression' Red
        throw 'Не удалось отключить MemoryCompression'
    }
    Write-Log '  [PASS][REBOOT REQUIRED] MemoryCompression = False' Green
}

# 4. Задачи планировщика (NVIDIA + CEIP/WER) и службы (WSearch + телеметрия DiagTrack/dmwappushservice/WerSvc)
Write-SectionBanner -Step 4 -Total 6 -Title 'Проверка задач планировщика и служб...'
$nvTasks = @(Get-ScheduledTask -TaskName 'NvTm*' -ErrorAction SilentlyContinue | Where-Object {
    $_.TaskName -like 'NvTmRep_*' -or $_.TaskName -like 'NvTmRepOnLogon*' -or $_.TaskName -like 'NvTmMon_*'
})
$winTelemetryTasks = @(
    @{ TaskPath = '\Microsoft\Windows\Autochk\'; TaskName = 'Proxy' },
    @{ TaskPath = '\Microsoft\Windows\Customer Experience Improvement Program\'; TaskName = 'UsbCeip' },
    @{ TaskPath = '\Microsoft\Windows\Customer Experience Improvement Program\'; TaskName = 'Consolidator' },
    @{ TaskPath = '\Microsoft\Windows\Sustainability\'; TaskName = 'SustainabilityTelemetry' },
    @{ TaskPath = '\Microsoft\Windows\Windows Error Reporting\'; TaskName = 'QueueReporting' },
    # AutoSettingsPS (фоновые диагностика/обслуживание/карты/речь)
    @{ TaskPath = '\Microsoft\Windows\Maintenance\'; TaskName = 'WinSAT' },
    @{ TaskPath = '\Microsoft\Windows\Power Efficiency Diagnostics\'; TaskName = 'AnalyzeSystem' },
    @{ TaskPath = '\Microsoft\Windows\DiskFootprint\'; TaskName = 'Diagnostics' },
    @{ TaskPath = '\Microsoft\Windows\DiskFootprint\'; TaskName = 'StorageSense' },
    @{ TaskPath = '\Microsoft\Windows\MemoryDiagnostic\'; TaskName = 'ProcessMemoryDiagnosticEvents' },
    @{ TaskPath = '\Microsoft\Windows\MemoryDiagnostic\'; TaskName = 'RunFullMemoryDiagnostic' },
    @{ TaskPath = '\Microsoft\Windows\Speech\'; TaskName = 'SpeechModelDownloadTask' },
    @{ TaskPath = '\Microsoft\Windows\RetailDemo\'; TaskName = 'CleanupOfflineContent' },
    @{ TaskPath = '\Microsoft\Windows\Location\'; TaskName = 'Notifications' },
    @{ TaskPath = '\Microsoft\Windows\Location\'; TaskName = 'WindowsActionDialog' },
    @{ TaskPath = '\Microsoft\Windows\Maps\'; TaskName = 'MapsToastTask' },
    @{ TaskPath = '\Microsoft\Windows\Maps\'; TaskName = 'MapsUpdateTask' },
    @{ TaskPath = '\Microsoft\Windows\Sysmain\'; TaskName = 'WsSwapAssessmentTask' },
    @{ TaskPath = '\Microsoft\Windows\Windows Media Sharing\'; TaskName = 'UpdateLibrary' },
    # AutoSettingsPS (Set-Configs-Telemetry: CompatTelRunner и диагностика)
    @{ TaskPath = '\Microsoft\Windows\Application Experience\'; TaskName = 'Microsoft Compatibility Appraiser' },
    @{ TaskPath = '\Microsoft\Windows\Application Experience\'; TaskName = 'ProgramDataUpdater' },
    @{ TaskPath = '\Microsoft\Windows\Application Experience\'; TaskName = 'PcaPatchDbTask' },
    @{ TaskPath = '\Microsoft\Windows\DiskDiagnostic\'; TaskName = 'Microsoft-Windows-DiskDiagnosticDataCollector' },
    @{ TaskPath = '\Microsoft\Windows\DiskDiagnostic\'; TaskName = 'Microsoft-Windows-DiskDiagnosticResolver' },
    @{ TaskPath = '\Microsoft\Windows\Shell\'; TaskName = 'FamilySafetyMonitor' },
    @{ TaskPath = '\Microsoft\Windows\Shell\'; TaskName = 'FamilySafetyRefreshTask' },
    @{ TaskPath = '\Microsoft\Windows\NetTrace\'; TaskName = 'GatherNetworkInfo' },
    @{ TaskPath = '\Microsoft\Windows\PI\'; TaskName = 'Sqm-Tasks' },
    @{ TaskPath = '\Microsoft\Windows\WDI\'; TaskName = 'ResolutionHost' },
    @{ TaskPath = '\Microsoft\Windows\Device Information\'; TaskName = 'Device' },
    @{ TaskPath = '\Microsoft\Windows\Device Information\'; TaskName = 'Device User' },
    @{ TaskPath = '\Microsoft\Windows\DUSM\'; TaskName = 'dusmtask' },
    # AI (Windows 11 25H2: Recall & ClickToDo кэширование/конфигурация)
    @{ TaskPath = '\Microsoft\Windows\WindowsAI\Recall\'; TaskName = 'InitialConfiguration' },
    @{ TaskPath = '\Microsoft\Windows\WindowsAI\Recall\'; TaskName = 'PolicyConfiguration' },
    @{ TaskPath = '\Microsoft\Windows\WindowsAI\Settings\'; TaskName = 'InitialConfiguration' },
    @{ TaskPath = '\Microsoft\Windows\WindowsAI\ClickToDo\'; TaskName = 'ModelCachingIdle' },
    @{ TaskPath = '\Microsoft\Windows\WindowsAI\ClickToDo\'; TaskName = 'ModelCachingLimit' },
    @{ TaskPath = '\Microsoft\Windows\WindowsAI\ClickToDo\'; TaskName = 'ModelCachingUpdate' },
    # Feedback, Diagnostics, App Experience, Office Telemetry
    @{ TaskPath = '\Microsoft\Windows\Feedback\Siuf\'; TaskName = 'DmClient' },
    @{ TaskPath = '\Microsoft\Windows\Feedback\Siuf\'; TaskName = 'DmClientOnScenarioDownload' },
    @{ TaskPath = '\Microsoft\Windows\PerformanceTrace\'; TaskName = 'WhesvcToast' },
    @{ TaskPath = '\Microsoft\Windows\Diagnosis\'; TaskName = 'RecommendedTroubleshootingScanner' },
    @{ TaskPath = '\Microsoft\Windows\Diagnosis\'; TaskName = 'UnexpectedCodePath' },
    @{ TaskPath = '\Microsoft\Windows\Flighting\OneSettings\'; TaskName = 'RefreshCache' },
    @{ TaskPath = '\Microsoft\Windows\AccountHealth\'; TaskName = 'RecoverabilityToastTask' },
    @{ TaskPath = '\Microsoft\Windows\CloudExperienceHost\'; TaskName = 'CreateObjectTask' },
    @{ TaskPath = '\Microsoft\Windows\Application Experience\'; TaskName = 'MareBackup' },
    @{ TaskPath = '\Microsoft\Windows\Application Experience\'; TaskName = 'Microsoft Compatibility Appraiser Exp' },
    @{ TaskPath = '\Microsoft\Windows\Application Experience\'; TaskName = 'PcaWallpaperAppDetect' },
    @{ TaskPath = '\Microsoft\Windows\Application Experience\'; TaskName = 'SdbinstMergeDbTask' },
    @{ TaskPath = '\Microsoft\Windows\Application Experience\'; TaskName = 'StartupAppTask' },
    @{ TaskPath = '\Microsoft\Office\'; TaskName = 'OfficeTelemetryAgentFallBack' },
    @{ TaskPath = '\Microsoft\Office\'; TaskName = 'OfficeTelemetryAgentFallBack2016' },
    @{ TaskPath = '\Microsoft\Office\'; TaskName = 'OfficeTelemetryAgentLogOn' },
    @{ TaskPath = '\Microsoft\Office\'; TaskName = 'OfficeTelemetryAgentLogOn2016' },
    # UpdateOrchestrator & WindowsUpdate (фоновые автосканирования/перезагрузки без поломки Store)
    @{ TaskPath = '\Microsoft\Windows\UpdateOrchestrator\'; TaskName = 'Report policies' },
    @{ TaskPath = '\Microsoft\Windows\UpdateOrchestrator\'; TaskName = 'Schedule Maintenance Work' },
    @{ TaskPath = '\Microsoft\Windows\UpdateOrchestrator\'; TaskName = 'Schedule Scan' },
    @{ TaskPath = '\Microsoft\Windows\UpdateOrchestrator\'; TaskName = 'Schedule Scan Static Task' },
    @{ TaskPath = '\Microsoft\Windows\UpdateOrchestrator\'; TaskName = 'Schedule Wake To Work' },
    @{ TaskPath = '\Microsoft\Windows\UpdateOrchestrator\'; TaskName = 'Schedule Work' },
    @{ TaskPath = '\Microsoft\Windows\UpdateOrchestrator\'; TaskName = 'Start Oobe Expedite Work' },
    @{ TaskPath = '\Microsoft\Windows\UpdateOrchestrator\'; TaskName = 'StartOobeAppsScanAfterUpdate' },
    @{ TaskPath = '\Microsoft\Windows\UpdateOrchestrator\'; TaskName = 'UUS Failover Task' },
    @{ TaskPath = '\Microsoft\Windows\WindowsUpdate\'; TaskName = 'Scheduled Start' },
    @{ TaskPath = '\Microsoft\Windows\WindowsUpdate\'; TaskName = 'Refresh Group Policy Cache' },
    # Offline Files, Work Folders, RemoteAssistance, MemoryDiagnostic, Chkdsk
    @{ TaskPath = '\Microsoft\Windows\Offline Files\'; TaskName = 'Background Synchronization' },
    @{ TaskPath = '\Microsoft\Windows\Offline Files\'; TaskName = 'Logon Synchronization' },
    @{ TaskPath = '\Microsoft\Windows\Work Folders\'; TaskName = 'Work Folders Logon Synchronization' },
    @{ TaskPath = '\Microsoft\Windows\Work Folders\'; TaskName = 'Work Folders Maintenance Work' },
    @{ TaskPath = '\Microsoft\Windows\RemoteAssistance\'; TaskName = 'RemoteAssistanceTask' },
    @{ TaskPath = '\Microsoft\Windows\MemoryDiagnostic\'; TaskName = 'AutomaticOfflineMemoryDiagnostic' },
    @{ TaskPath = '\Microsoft\Windows\Chkdsk\'; TaskName = 'ProactiveScan' },
    @{ TaskPath = '\Microsoft\Windows\Chkdsk\'; TaskName = 'SyspartRepair' }
)
$searchTasks = @(Get-ScheduledTask -TaskPath '\Microsoft\Windows\Search\*' -ErrorAction SilentlyContinue)
$rootWildcardTasks = @(Get-ScheduledTask -TaskPath '\' -ErrorAction SilentlyContinue | Where-Object {
    $_.TaskName -like 'OneDrive *' -or $_.TaskName -like 'MicrosoftEdgeUpdateTaskMachine*'
})
$allTasks = [System.Collections.Generic.List[object]]::new()
foreach ($t in $nvTasks) { $allTasks.Add($t) }
foreach ($t in $searchTasks) { $allTasks.Add($t) }
foreach ($t in $rootWildcardTasks) { $allTasks.Add($t) }
foreach ($wt in $winTelemetryTasks) {
    $found = Get-ScheduledTask -TaskPath $wt.TaskPath -TaskName $wt.TaskName -ErrorAction SilentlyContinue
    if ($found) { $allTasks.Add($found) }
}

if ($allTasks.Count -eq 0) {
    Write-Log '  [OK] Целевые задачи телеметрии отсутствуют.' DarkGray
} else {
    $elevatedTasks = [System.Collections.Generic.List[object]]::new()
    foreach ($t in $allTasks) {
        if ($t.State -eq 'Disabled' -or $t.Settings.Enabled -eq $false) {
            Write-Log "  [OK] Задача $($t.TaskPath)$($t.TaskName) уже Disabled." DarkGray
        } elseif ($isDryRun) {
            Write-Log "  [AUDIT] Задача $($t.TaskPath)$($t.TaskName): $($t.State) -> Disabled" Yellow
        } else {
            try {
                if ($t.State -eq 'Running') {
                    Stop-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -ErrorAction SilentlyContinue
                }
                Disable-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -ErrorAction Stop | Out-Null
                $tAfter = Get-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -ErrorAction SilentlyContinue
                if (-not $tAfter -or ($tAfter.State -ne 'Disabled' -and $tAfter.Settings.Enabled -ne $false)) {
                    $elevatedTasks.Add($t)
                } else {
                    $backupItems.Add([pscustomobject]@{
                        Type     = 'ScheduledTask'
                        TaskPath = $t.TaskPath
                        TaskName = $t.TaskName
                        State    = $t.State.ToString()
                    })
                    Write-Log "  [PASS] Задача $($t.TaskPath)$($t.TaskName) -> Disabled" Green
                }
            } catch {
                $elevatedTasks.Add($t)
            }
        }
    }
    if ($elevatedTasks.Count -gt 0 -and -not $isDryRun) {
        $buildElevatedCmd = {
            param($taskList)
            $cmds = foreach ($et in $taskList) {
                $tpEsc = $et.TaskPath.Replace("'", "''")
                $tnEsc = $et.TaskName.Replace("'", "''")
                "Stop-ScheduledTask -TaskPath '$tpEsc' -TaskName '$tnEsc' -ErrorAction SilentlyContinue; Disable-ScheduledTask -TaskPath '$tpEsc' -TaskName '$tnEsc' -ErrorAction SilentlyContinue | Out-Null"
            }
            $cmds -join '; '
        }
        $null = Invoke-AsSystemCommand -CommandText (& $buildElevatedCmd $elevatedTasks)
        $stillLocked = [System.Collections.Generic.List[object]]::new()
        foreach ($et in $elevatedTasks) {
            $tAfter = Get-ScheduledTask -TaskName $et.TaskName -TaskPath $et.TaskPath -ErrorAction SilentlyContinue
            if ($tAfter -and ($tAfter.State -eq 'Disabled' -or $tAfter.Settings.Enabled -eq $false)) {
                $backupItems.Add([pscustomobject]@{
                    Type     = 'ScheduledTask'
                    TaskPath = $et.TaskPath
                    TaskName = $et.TaskName
                    State    = $et.State.ToString()
                })
                Write-Log "  [PASS] Задача $($et.TaskPath)$($et.TaskName) -> Disabled (SYSTEM)" Green
            } else {
                $stillLocked.Add($et)
            }
        }
        if ($stillLocked.Count -gt 0) {
            $null = Invoke-AsTrustedInstallerCommand -CommandText (& $buildElevatedCmd $stillLocked)
            foreach ($et in $stillLocked) {
                $tAfter = Get-ScheduledTask -TaskName $et.TaskName -TaskPath $et.TaskPath -ErrorAction SilentlyContinue
                if ($tAfter -and ($tAfter.State -eq 'Disabled' -or $tAfter.Settings.Enabled -eq $false)) {
                    $backupItems.Add([pscustomobject]@{
                        Type     = 'ScheduledTask'
                        TaskPath = $et.TaskPath
                        TaskName = $et.TaskName
                        State    = $et.State.ToString()
                    })
                    Write-Log "  [PASS] Задача $($et.TaskPath)$($et.TaskName) -> Disabled (TrustedInstaller)" Green
                } else {
                    Write-Log "  [WARN] Задача $($et.TaskPath)$($et.TaskName) защищена ядром даже от SYSTEM/TI — пропущено." Yellow
                    $script:QaStats.Warnings++
                }
            }
        }
    }
}

foreach ($svcName in @('WSearch', 'DiagTrack', 'dmwappushservice', 'WerSvc', 'SysMain', 'MapsBroker', 'RetailDemo', 'RemoteRegistry', 'Fax', 'wisvc', 'lfsvc', 'WbioSrvc', 'TrkWks', 'edgeupdate', 'WMPNetworkSvc', 'diagnosticshub.standardcollector.service', 'InventorySvc', 'ADPSvc', 'whesvc', 'wuqisvc', 'uhssvc', 'PushToInstall', 'CscService', 'fhsvc', 'WpcMonSvc', 'XblAuthManager', 'XblGameSave', 'XboxNetApiSvc', 'XboxGipSvc', 'WSAIFabricSvc', 'IsoEnvBroker', 'IsolationSession', 'IsoSessionCore', 'MicrosoftCopilotElevationService', 'diagsvc', 'PhoneSvc', 'AssignedAccessManagerSvc', 'Netlogon', 'WalletService', 'shpamsvc', 'TabletInputService', 'SCardSvr', 'ScDeviceEnum', 'SCPolicySvc', 'HvHost', 'vmicguestinterface', 'vmicheartbeat', 'vmickvpexchange', 'vmicrdv', 'vmicshutdown', 'vmictimesync', 'vmicvmsession', 'vmicvss', 'webthreatdefsvc', 'webthreatdefusersvc')) {
    $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
    if (-not $svc) {
        Write-Log "  [SKIP] Служба $svcName отсутствует в системе." Yellow
    } elseif ($svc.Status -eq 'Stopped' -and $svc.StartType -eq 'Disabled') {
        Write-Log "  [OK] Служба $svcName уже Stopped и Disabled." DarkGray
    } elseif ($isDryRun) {
        Write-Log "  [AUDIT] Служба ${svcName}: Status=$($svc.Status), StartType=$($svc.StartType) -> Stopped, Disabled" Yellow
    } else {
        $prevStartType = $svc.StartType.ToString()
        $prevStatus = $svc.Status.ToString()
        if ($svc.Status -ne 'Stopped') { Stop-Service -Name $svcName -Force -ErrorAction SilentlyContinue }
        if ($svc.StartType -ne 'Disabled') { Set-Service -Name $svcName -StartupType Disabled -ErrorAction SilentlyContinue }
        $svcAfter = Get-Service -Name $svcName
        if ($svcAfter.Status -ne 'Stopped' -or $svcAfter.StartType -ne 'Disabled') {
            Write-Log "  [WARN] Служба $svcName защищена или не остановлена (Status=$($svcAfter.Status), StartType=$($svcAfter.StartType)) — пропущено." Yellow
            $script:QaStats.Warnings++
        } else {
            $backupItems.Add([pscustomobject]@{
                Type        = 'Service'
                ServiceName = $svcName
                StartType   = $prevStartType
                Status      = $prevStatus
            })
            Write-Log "  [SET] Служба $svcName -> Stopped, Disabled" Green
        }
    }
}
foreach ($manualSvcName in @('edgeupdatem', 'MicrosoftEdgeElevationService')) {
    $mSvc = Get-Service -Name $manualSvcName -ErrorAction SilentlyContinue
    if (-not $mSvc) {
        Write-Log "  [SKIP] Служба $manualSvcName отсутствует в системе." DarkGray
    } elseif ($mSvc.Status -eq 'Stopped' -and $mSvc.StartType -eq 'Manual') {
        Write-Log "  [OK] Служба $manualSvcName уже Stopped и Manual." DarkGray
    } elseif ($isDryRun) {
        Write-Log "  [AUDIT] Служба ${manualSvcName}: Status=$($mSvc.Status), StartType=$($mSvc.StartType) -> Stopped, Manual" Yellow
    } else {
        $prevStartType = $mSvc.StartType.ToString()
        $prevStatus = $mSvc.Status.ToString()
        if ($mSvc.Status -ne 'Stopped') { Stop-Service -Name $manualSvcName -Force -ErrorAction SilentlyContinue }
        if ($mSvc.StartType -ne 'Manual') { Set-Service -Name $manualSvcName -StartupType Manual -ErrorAction SilentlyContinue }
        $mSvcAfter = Get-Service -Name $manualSvcName
        if ($mSvcAfter.Status -ne 'Stopped' -or $mSvcAfter.StartType -ne 'Manual') {
            Write-Log "  [WARN] Служба $manualSvcName защищена или не остановлена (Status=$($mSvcAfter.Status), StartType=$($mSvcAfter.StartType)) — пропущено." Yellow
            $script:QaStats.Warnings++
        } else {
            $backupItems.Add([pscustomobject]@{
                Type        = 'Service'
                ServiceName = $manualSvcName
                StartType   = $prevStartType
                Status      = $prevStatus
            })
            Write-Log "  [SET] Служба $manualSvcName -> Stopped, Manual" Green
        }
    }
}
if (-not $isDryRun) {
    Get-Process -Name 'SearchIndexer', 'SearchHost', 'SearchApp', 'Widgets', 'WidgetService' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
}

# 4.0b Отключение Microsoft Defender и Центра безопасности (если Tamper Protection отключена)
$tamperState = Get-RegState -Path 'HKLM:\SOFTWARE\Microsoft\Windows Defender\Features' -Name 'TamperProtection'
$tamperLocked = $tamperState.ValueExists -and ("$($tamperState.Value)" -notin @('0', '4'))
$winDefSvc = Get-Service -Name 'WinDefend' -ErrorAction SilentlyContinue
if (-not $winDefSvc -and -not $tamperState.ValueExists) {
    Write-Log '  [OK] Windows Defender отсутствует в системе.' DarkGray
} else {
    if ($tamperLocked) {
        if ($isDryRun) {
            Write-Log "  [AUDIT] Включена Защита от подделки (TamperProtection=$($tamperState.Value)) — при Apply откроется окно для её отключения." Yellow
        } else {
            Write-Log "  [INFO] Включена Защита от подделки (TamperProtection=$($tamperState.Value)) — без её отключения Windows блокирует остановку Defender." Yellow
            if (-not $NoPause) {
                try { Start-Process 'windowsdefender://threatsettings/' -ErrorAction SilentlyContinue } catch {}
                $null = Read-Host '  >>> В открывшемся окне выключите [Защита от подделки] и нажмите Enter (или просто Enter, чтобы пропустить)'
                $tamperState = Get-RegState -Path 'HKLM:\SOFTWARE\Microsoft\Windows Defender\Features' -Name 'TamperProtection'
                $tamperLocked = $tamperState.ValueExists -and ("$($tamperState.Value)" -notin @('0', '4'))
            }
        }
    }

    if ($tamperLocked) {
        if (-not $isDryRun) {
            Write-Log '  [WARN] Защита от подделки осталась включённой — отключение Defender пропущено.' Yellow
        }
    } else {
        if (-not $isDryRun -and (Get-Command Set-MpPreference -ErrorAction SilentlyContinue)) {
            try {
                Set-MpPreference -DisableRealtimeMonitoring $true -DisableBehaviorMonitoring $true -DisableIOAVProtection $true -DisableScriptScanning $true -DisableArchiveScanning $true -DisableCatchupFullScan $true -DisableCatchupQuickScan $true -ScanScheduleDay 8 -ErrorAction SilentlyContinue
                Write-Log '  [PASS] Отключено фоновое сканирование Defender (Set-MpPreference).' Green
            } catch {}
        }
        $defPolicies = @(
            @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender'; Name = 'DisableAntiSpyware'; Value = 1 },
            @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender'; Name = 'DisableRoutinelyTakingAction'; Value = 1 },
            @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender'; Name = 'ServiceKeepAlive'; Value = 0 },
            @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection'; Name = 'DisableRealtimeMonitoring'; Value = 1 },
            @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection'; Name = 'DisableBehaviorMonitoring'; Value = 1 },
            @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection'; Name = 'DisableOnAccessProtection'; Value = 1 },
            @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection'; Name = 'DisableScanOnRealtimeEnable'; Value = 1 },
            @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection'; Name = 'DisableIOAVProtection'; Value = 1 },
            @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Spynet'; Name = 'SpynetReporting'; Value = 0 },
            @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Spynet'; Name = 'SubmitSamplesConsent'; Value = 2 },
            @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender'; Name = 'DisableCoreService1DSTelemetry'; Value = 1 },
            @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender'; Name = 'DisableCoreServiceECSIntegration'; Value = 1 },
            @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows Defender Security Center\Notifications'; Name = 'DisableEnhancedNotifications'; Value = 1 }
        )
        foreach ($dp in $defPolicies) {
            Set-RegVerified -Path $dp.Path -Name $dp.Name -Value $dp.Value -Kind DWord -BackupList $backupItems -DryRun:$isDryRun
        }
        foreach ($defTask in @(Get-ScheduledTask -TaskPath '\Microsoft\Windows\Windows Defender\*' -ErrorAction SilentlyContinue)) {
            if ($defTask.State -eq 'Disabled' -or $defTask.Settings.Enabled -eq $false) { continue }
            if ($isDryRun) {
                Write-Log "  [AUDIT] Задача $($defTask.TaskPath)$($defTask.TaskName): $($defTask.State) -> Disabled" Yellow
            } else {
                Disable-ScheduledTask -TaskName $defTask.TaskName -TaskPath $defTask.TaskPath -ErrorAction SilentlyContinue | Out-Null
            }
        }
        foreach ($secSvcName in @('WinDefend', 'WdNisSvc', 'Sense', 'wscsvc', 'SgrmBroker', 'SecurityHealthService')) {
            $ss = Get-Service -Name $secSvcName -ErrorAction SilentlyContinue
            if (-not $ss) { continue }
            if ($ss.Status -eq 'Stopped' -and $ss.StartType -eq 'Disabled') {
                Write-Log "  [OK] Служба $secSvcName уже Stopped и Disabled." DarkGray
            } elseif ($isDryRun) {
                Write-Log "  [AUDIT] Служба ${secSvcName}: Status=$($ss.Status), StartType=$($ss.StartType) -> Stopped, Disabled" Yellow
            } else {
                try {
                    if ($ss.Status -ne 'Stopped') { Stop-Service -Name $secSvcName -Force -ErrorAction SilentlyContinue }
                    Set-Service -Name $secSvcName -StartupType Disabled -ErrorAction Stop
                    $ssAfter = Get-Service -Name $secSvcName -ErrorAction SilentlyContinue
                    if ($ssAfter -and $ssAfter.StartType -eq 'Disabled') {
                        Write-Log "  [PASS] Служба $secSvcName -> Stopped, Disabled" Green
                    } else {
                        Write-Log "  [WARN] Служба $secSvcName защищена ядром (требуется перезагрузка)." Yellow
                    }
                } catch {
                    Write-Log "  [WARN] Служба $secSvcName защищена ядром (требуется перезагрузка или отключение Tamper Protection)." Yellow
                }
            }
        }
    }
}

# 4.1 Службы NVIDIA (NVDisplay.ContainerLocalSystem, NvTelemetryContainer -> Stopped + Disabled даже без интернета) + nvcpl.ps1
if ((Get-Service -Name 'NVDisplay.ContainerLocalSystem' -ErrorAction SilentlyContinue) -or (Test-Path -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Services\nvlddmkm')) {
    Set-RegVerified -Path 'HKCU:\Software\NVIDIA Corporation\NVControlPanel2\Client' -Name 'OptInOrOutPreference' -Value 0 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun
    Set-RegVerified -Path 'HKCU:\Software\NVIDIA Corporation\NvTray' -Name 'StartOnLogin' -Value 0 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun
    Set-RegVerified -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\nvlddmkm\Global\NVTweak' -Name 'HideXGpuTrayIcon' -Value 1 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun
    Set-RegVerified -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\nvlddmkm\Global\NVTweak' -Name 'RmProfilingAdminOnly' -Value 0 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun
    Set-RegVerified -Path 'HKCU:\Software\NVIDIA Corporation\Global\CoProcManager' -Name 'ShowTrayIcon' -Value 0 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun
} else {
    Write-Log '  [SKIP] Драйвер NVIDIA ещё не установлен — ключи NVIDIA пропущены без создания мусора.' DarkGray
}
foreach ($nvName in @('NVDisplay.ContainerLocalSystem', 'NvTelemetryContainer')) {
    $nvS = Get-Service -Name $nvName -ErrorAction SilentlyContinue
    if (-not $nvS) { continue }
    if ($nvS.Status -eq 'Stopped' -and $nvS.StartType -eq 'Disabled') {
        Write-Log "  [OK] Служба $nvName уже Stopped и Disabled." DarkGray
    } elseif ($isDryRun) {
        Write-Log "  [AUDIT] Служба ${nvName}: Status=$($nvS.Status), StartType=$($nvS.StartType) -> Stopped, Disabled" Yellow
    } else {
        $backupItems.Add([pscustomobject]@{
            Type        = 'Service'
            ServiceName = $nvName
            StartType   = $nvS.StartType.ToString()
            Status      = $nvS.Status.ToString()
        })
        if ($nvS.Status -ne 'Stopped') { Stop-Service -Name $nvName -Force }
        if ($nvS.StartType -ne 'Disabled') { Set-Service -Name $nvName -StartupType Disabled }
        $nvAfter = Get-Service -Name $nvName
        if ($nvAfter.Status -ne 'Stopped' -or $nvAfter.StartType -ne 'Disabled') {
            Write-Log "  [FAIL] Служба $nvName не отключена (Status=$($nvAfter.Status), StartType=$($nvAfter.StartType))" Red
            throw "Верификация $nvName не пройдена"
        }
        Write-Log "  [PASS] Служба $nvName -> Stopped, Disabled" Green
    }
}

$nvcplScript = Join-Path $Root 'nvidia\nvcpl.ps1'
$nvSvc = Get-Service -Name 'NVDisplay.ContainerLocalSystem' -ErrorAction SilentlyContinue
if ($nvSvc) {
    $desktopLnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Nvcpl.lnk'
    $nvLocalPs  = Join-Path $env:LOCALAPPDATA 'Win11Optimizer\NV-nvcpl.ps1'
    $nvUiExe    = Join-Path $env:LOCALAPPDATA 'Win11Optimizer\nvcplui.exe'
    $uiValid    = $false
    if ((Test-Path -LiteralPath $nvUiExe -PathType Leaf) -and ((Get-Item -LiteralPath $nvUiExe).Length -ge 10240)) {
        $b = [System.IO.File]::ReadAllBytes($nvUiExe)
        $uiValid = ($b.Length -ge 2 -and $b[0] -eq 0x4D -and $b[1] -eq 0x5A)
    }

    if ((Test-Path -LiteralPath $desktopLnk) -and (Test-Path -LiteralPath $nvLocalPs) -and $uiValid) {
        Write-Log '  [OK] Ярлык Nvcpl.lnk и nvcplui.exe уже на месте.' DarkGray
    } elseif ($isDryRun) {
        Write-Log '  [AUDIT] Будет выполнена настройка Nvcpl (скачивание nvcplui.exe и создание ярлыка Nvcpl.lnk).' Yellow
    } else {
        try {
            if (Test-Path -LiteralPath $nvcplScript -PathType Leaf) {
                $psExe = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
                $null = Invoke-CheckedExe $psExe @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $nvcplScript)
            } else {
                $nvlocal = Join-Path $env:LOCALAPPDATA 'Win11Optimizer'
                if (-not (Test-Path -LiteralPath $nvlocal)) { New-Item -ItemType Directory -Path $nvlocal -Force | Out-Null }
                [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
                Invoke-WebRequest -Uri 'https://github.com/nohuto/Files/releases/download/driver/nvcplui.exe' -OutFile $nvUiExe -UseBasicParsing -TimeoutSec 30
                Invoke-WebRequest -Uri 'https://github.com/nohuto/Files/releases/download/driver/Nvcpl.ico' -OutFile (Join-Path $nvlocal 'Nvcpl.ico') -UseBasicParsing -TimeoutSec 15
                $nvcplcon = @"
`$ErrorActionPreference = "silentlycontinue"
`$nvsrv='NVDisplay.ContainerLocalSystem','NvContainerLocalSystem'
foreach (`$s in `$nvsrv){if(gsv `$s){Set-Service `$s -StartupType Manual
if ((gsv `$s).Status -ne 'Running'){sasv `$s}}}
saps -FilePath "$nvUiExe" -Wait
foreach (`$s in `$nvsrv){if(gsv `$s){if((gsv `$s).Status -eq 'Running'){spsv `$s -Force}
Set-Service `$s -StartupType Disabled}}
"@
                [System.IO.File]::WriteAllText($nvLocalPs, $nvcplcon, [System.Text.Encoding]::ASCII)
                $nvsh = $null
                try {
                    $nvsh = New-Object -ComObject WScript.Shell
                    $scNv = $nvsh.CreateShortcut($desktopLnk)
                    $scNv.TargetPath = 'powershell.exe'
                    $scNv.Arguments = "-ExecutionPolicy Unrestricted -WindowStyle Hidden -File `"$nvLocalPs`""
                    $scNv.WorkingDirectory = $nvlocal
                    $scNv.IconLocation = Join-Path $nvlocal 'Nvcpl.ico'
                    $scNv.Save()
                } finally {
                    if ($nvsh) { [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($nvsh) }
                }
            }
            $uiAfter = $false
            if ((Test-Path -LiteralPath $nvUiExe -PathType Leaf) -and ((Get-Item -LiteralPath $nvUiExe).Length -ge 10240)) {
                $b2 = [System.IO.File]::ReadAllBytes($nvUiExe)
                $uiAfter = ($b2.Length -ge 2 -and $b2[0] -eq 0x4D -and $b2[1] -eq 0x5A)
            }
            if ($uiAfter) {
                Write-Log '  [SET] Nvcpl настроен, nvcplui.exe проверен (PE OK).' Green
            } else {
                Write-Log '  [WARN] nvcplui.exe не скачался (нет интернета). Службы NVIDIA всё равно оставлены Disabled.' Yellow
            }
        } catch {
            Write-Log "  [WARN] Nvcpl: $($_.Exception.Message). Службы NVIDIA оставлены Disabled." Yellow
        }
    }
}
Install-NvidiaGlobalProfile -BackupList $backupItems -DryRun:$isDryRun

# 4.2 Очистка лишнего автозапуска (OneDrive / MicrosoftEdgeAutoLaunch по system/docs/autoruns.md)
$autorunFound = $false
foreach ($runPath in @('HKCU:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run')) {
    if (-not (Test-Path -LiteralPath $runPath)) { continue }
    $runKey = Get-Item -LiteralPath $runPath -ErrorAction SilentlyContinue
    if (-not $runKey) { continue }
    $props = try { @($runKey.GetValueNames()) } finally { $runKey.Close() }
    foreach ($pName in $props) {
        if ($pName -notmatch '^(OneDrive|OneDriveSetup|MicrosoftEdgeAutoLaunch_.*)$') { continue }
        $autorunFound = $true
        $st = Get-RegState -Path $runPath -Name $pName
        if ($isDryRun) {
            Write-Log "  [AUDIT] Будет удалён автозапуск: $runPath\$pName" Yellow
        } else {
            $backupItems.Add([pscustomobject]@{
                Type        = 'Registry'
                Path        = $runPath
                Name        = $pName
                ValueExists = $true
                Kind        = $st.Kind
                Value       = $st.Value
            })
            Remove-ItemProperty -LiteralPath $runPath -Name $pName -ErrorAction SilentlyContinue
            $afterRun = Get-RegState -Path $runPath -Name $pName
            if ($afterRun.ValueExists) {
                Write-Log "  [FAIL] Не удалось удалить автозапуск: $runPath\$pName" Red
            } else {
                Write-Log "  [PASS] Удалён автозапуск: $runPath\$pName" Green
            }
        }
    }
}
if (-not $autorunFound) {
    Write-Log '  [OK] Лишний автозапуск (OneDrive / MicrosoftEdgeAutoLaunch) отсутствует.' DarkGray
}

Invoke-UwpDebloat -DryRun:$isDryRun

# 5. Steam: NoSteamWebHelper-Reloaded (авто) + Steam-Config.ps1 (при флаге -IncludeSteam)
Write-SectionBanner -Step 5 -Total 6 -Title 'Проверка Steam...'
$steamScript = Join-Path $Root 'app-guides\Steam-Config.ps1'
$steamPath = Find-SteamInstallDir

if (-not $steamPath) {
    Write-Log '  [SKIP] Steam не установлен (steam.exe не найден в реестре и стандартных путях) — пропущено без создания мусора.' DarkGray
} else {
    Install-NoSteamWebHelper -SteamDir $steamPath -BackupList $backupItems -DryRun:$isDryRun
    Install-SteamNoCore0Shortcut -SteamDir $steamPath -BackupList $backupItems -DryRun:$isDryRun

    $vdfFiles = if (Test-Path -LiteralPath (Join-Path $steamPath 'userdata')) {
        @(Get-ChildItem -Path (Join-Path $steamPath 'userdata\*\config\localconfig.vdf') -File -ErrorAction SilentlyContinue)
    } else { @() }

    Set-RegVerified -Path 'HKCU:\Software\Valve\Steam' -Name 'GPUAccelWebViewsV3' -Value 0 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun
    Set-RegVerified -Path 'HKCU:\Software\Valve\Steam' -Name 'H264HWAccel' -Value 0 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun
    Set-RegVerified -Path 'HKCU:\Software\Valve\Steam' -Name 'SmoothScrollWebViews' -Value 0 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun
    Set-RegVerified -Path 'HKCU:\Software\Valve\Steam' -Name 'DPIScaling' -Value 0 -Kind DWord -BackupList $backupItems -DryRun:$isDryRun

    $runSteam = Get-RegState -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'Steam'
    if ($runSteam.ValueExists) {
        if ($isDryRun) {
            Write-Log '  [AUDIT] Будет отключён автозапуск Steam (HKCU\...\Run\Steam).' Yellow
        } else {
            $backupItems.Add([pscustomobject]@{
                Type        = 'Registry'
                Path        = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
                Name        = 'Steam'
                ValueExists = $true
                Kind        = $runSteam.Kind
                Value       = $runSteam.Value
            })
            Remove-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'Steam' -ErrorAction SilentlyContinue
            $afterSteamRun = Get-RegState -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'Steam'
            if ($afterSteamRun.ValueExists) {
                Write-Log '  [FAIL] Не удалось удалить автозапуск Steam (HKCU\...\Run\Steam).' Red
            } else {
                Write-Log '  [PASS] Отключён автозапуск Steam (HKCU\...\Run\Steam).' Green
            }
        }
    } else {
        Write-Log '  [SKIPPED] Автозапуск Steam уже отключён.' DarkGray
    }

    if (@($vdfFiles).Count -eq 0) {
        Write-Log '  [SKIP] Файлы localconfig.vdf не найдены (пользователь ещё не входил в Steam).' DarkGray
    } else {
        $vdfList = @($vdfFiles | ForEach-Object { $_.FullName })
        Invoke-SteamConfigInline -SteamDir $steamPath -VdfPaths $vdfList -DryRun:$isDryRun
    }
}

# 6. Классический Windows Photo Viewer (если PhotoViewer.dll присутствует в ОС)
Write-SectionBanner -Step 6 -Total 6 -Title 'Проверка Windows Photo Viewer (PhotoViewer.dll)...'
$pvDll = Join-Path $env:ProgramFiles 'Windows Photo Viewer\PhotoViewer.dll'
if (Test-Path -LiteralPath $pvDll -PathType Leaf) {
    $pvCmd = '%SystemRoot%\System32\rundll32.exe "%ProgramFiles%\Windows Photo Viewer\PhotoViewer.dll", ImageView_Fullscreen %1'
    Set-RegVerified -Path 'HKLM:\SOFTWARE\Classes\PhotoViewer.FileAssoc.Tiff\shell\open\command' -Name '' -Value $pvCmd -Kind ExpandString -BackupList $backupItems -DryRun:$isDryRun
    $pvExts = @('.bmp', '.cr2', '.dib', '.gif', '.jfif', '.jpe', '.jpeg', '.jpg', '.jxr', '.png', '.tif', '.tiff', '.wdp')
    foreach ($ext in $pvExts) {
        Set-RegVerified -Path 'HKLM:\SOFTWARE\Microsoft\Windows Photo Viewer\Capabilities\FileAssociations' -Name $ext -Value 'PhotoViewer.FileAssoc.Tiff' -Kind String -BackupList $backupItems -DryRun:$isDryRun
    }
} else {
    Write-Log "  [NOT APPLICABLE] PhotoViewer.dll не найден ($pvDll) — пропущено, чтобы не создавать мёртвые ключи." DarkGray
}

# Сохранение единого базового бэкапа при Apply (только если были реальные изменения; запись атомарная)
if (-not $isDryRun) {
    if ($backupItems.Count -eq 0) {
        Write-Log '[OK] Изменений не потребовалось — файл бэкапа не создавался.' DarkGray
    } else {
        if (-not (Test-Path -LiteralPath $BackupDir)) {
            New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
        }
        $backupPath = Join-Path $BackupDir 'backup_initial.json'
        $backupTmp  = "$backupPath.tmp"
        $getBackupItemKey = {
            param($it)
            switch ($it.Type) {
                'Registry'      { "REG|$($it.Path)|$($it.Name)" }
                'Service'       { "SVC|$($it.ServiceName)" }
                'ScheduledTask' { "TSK|$($it.TaskPath)$($it.TaskName)" }
                'NetAdapter'    { "NIC|$($it.AdapterName)|$($it.Keyword)" }
                'SteamFile'     { "FIL|$($it.Path)" }
                default         { "$($it.Type)" }
            }
        }
        if (-not (Test-Path -LiteralPath $backupPath -PathType Leaf)) {
            $payload = [pscustomobject]@{
                CreatedAt       = (Get-Date).ToString('o')
                OSBuild         = $build
                PowerSchemeGuid = $activeSchemeBefore
                Items           = $backupItems
            }
            [System.IO.File]::WriteAllText($backupTmp, ($payload | ConvertTo-Json -Depth 6), $Utf8Bom)
            Move-Item -LiteralPath $backupTmp -Destination $backupPath -Force
            Write-Log "Создан единый базовый бэкап системы: $backupPath (элементов: $($backupItems.Count))" Cyan
        } else {
            try {
                $existing = [System.IO.File]::ReadAllText($backupPath, $Utf8Bom) | ConvertFrom-Json
                if ($null -eq $existing -or $null -eq $existing.Items) {
                    throw 'Существующий файл бэкапа не содержит поля Items'
                }
                $seenKeys = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
                $mergedItems = [System.Collections.Generic.List[object]]::new()
                foreach ($ex in @($existing.Items)) {
                    $mergedItems.Add($ex)
                    $null = $seenKeys.Add((& $getBackupItemKey $ex))
                }
                $addedNew = 0
                foreach ($it in $backupItems) {
                    if ($seenKeys.Add((& $getBackupItemKey $it))) {
                        $mergedItems.Add($it)
                        $addedNew++
                    }
                }
                if ($addedNew -gt 0) {
                    $payload = [pscustomobject]@{
                        CreatedAt       = $existing.CreatedAt
                        OSBuild         = $existing.OSBuild
                        PowerSchemeGuid = $existing.PowerSchemeGuid
                        Items           = $mergedItems
                    }
                    [System.IO.File]::WriteAllText($backupTmp, ($payload | ConvertTo-Json -Depth 6), $Utf8Bom)
                    Move-Item -LiteralPath $backupTmp -Destination $backupPath -Force
                    Write-Log "Базовый бэкап $backupPath дополнен новыми элементами (+$addedNew, старые исходники сохранены)." Cyan
                } else {
                    Write-Log "[OK] Базовый бэкап $backupPath уже сохранён (исходное состояние не перезаписано)." DarkGray
                }
            } catch {
                if (Test-Path -LiteralPath $backupTmp) { Remove-Item -LiteralPath $backupTmp -Force -ErrorAction SilentlyContinue }
                Write-Log "[WARN] Не удалось обновить $backupPath ($($_.Exception.Message)) — исходный бэкап не тронут." Yellow
            }
        }
    }
}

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

if (-not $isDryRun) {
    if ($backupItems.Count -gt 0) {
        Write-Log '  Обновление интерфейса (тёмная тема, трей, панель задач)...' Cyan
        try {
            if (-not ([System.Management.Automation.PSTypeName]'WinOptUiNotify').Type) {
                Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class WinOptUiNotify {
    [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    public static extern bool SendNotifyMessage(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam);

    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, IntPtr pvParam, uint fWinIni);
}
'@ -Language CSharp
            }
            # Применяем визуальные эффекты мгновенно: убираем лишние анимации/тени, оставляем только перетаскивание и сглаживание шрифтов
            [void][WinOptUiNotify]::SystemParametersInfo(0x1003, 0, [IntPtr]::Zero, 2) # SPI_SETMENUANIMATION = 0
            [void][WinOptUiNotify]::SystemParametersInfo(0x1013, 0, [IntPtr]::Zero, 2) # SPI_SETMENUFADE = 0
            [void][WinOptUiNotify]::SystemParametersInfo(0x1005, 0, [IntPtr]::Zero, 2) # SPI_SETCOMBOBOXANIMATION = 0
            [void][WinOptUiNotify]::SystemParametersInfo(0x1007, 0, [IntPtr]::Zero, 2) # SPI_SETLISTBOXSMOOTHSCROLLING = 0
            [void][WinOptUiNotify]::SystemParametersInfo(0x1015, 0, [IntPtr]::Zero, 2) # SPI_SETSELECTIONFADE = 0
            [void][WinOptUiNotify]::SystemParametersInfo(0x1017, 0, [IntPtr]::Zero, 2) # SPI_SETTOOLTIPANIMATION = 0
            [void][WinOptUiNotify]::SystemParametersInfo(0x101B, 0, [IntPtr]::Zero, 2) # SPI_SETCURSORSHADOW = 0
            [void][WinOptUiNotify]::SystemParametersInfo(0x1025, 0, [IntPtr]::Zero, 2) # SPI_SETDROPSHADOW = 0
            [void][WinOptUiNotify]::SystemParametersInfo(0x1043, 0, [IntPtr]::Zero, 2) # SPI_SETCLIENTAREAANIMATION = 0
            [void][WinOptUiNotify]::SystemParametersInfo(0x0025, 1, [IntPtr]::Zero, 2) # SPI_SETDRAGFULLWINDOWS = 1
            [void][WinOptUiNotify]::SystemParametersInfo(0x004B, 1, [IntPtr]::Zero, 2) # SPI_SETFONTSMOOTHING = 1
            [void][WinOptUiNotify]::SystemParametersInfo(0x0083, 0, [IntPtr]::Zero, 3) # SPI_SETWINARRANGING = 0 (Snap windows Off)
            $darkThemePath = Join-Path $env:WINDIR 'Resources\Themes\dark.theme'
            if (Test-Path -LiteralPath $darkThemePath -PathType Leaf) {
                $curTheme = (Get-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes' -Name 'CurrentTheme' -ErrorAction SilentlyContinue).CurrentTheme
                if (-not $curTheme -or $curTheme -match 'aero\.theme$') {
                    Set-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes' -Name 'CurrentTheme' -Value $darkThemePath -Force -ErrorAction SilentlyContinue
                }
            }
            [void][WinOptUiNotify]::SendNotifyMessage([IntPtr]0xFFFF, 0x001A, [UIntPtr]::Zero, 'ImmersiveColorSet')
            [void][WinOptUiNotify]::SendNotifyMessage([IntPtr]0xFFFF, 0x001A, [UIntPtr]::Zero, 'TraySettings')
        } catch {}
        try {
            $expRunning = @(Get-Process -Name 'explorer' -ErrorAction SilentlyContinue)
            if ($expRunning.Count -gt 0) {
                $expRunning | Stop-Process -Force -ErrorAction SilentlyContinue
                Start-Sleep -Milliseconds 600
                if (@(Get-Process -Name 'explorer' -ErrorAction SilentlyContinue).Count -eq 0) {
                    Start-Process -FilePath (Join-Path $env:WINDIR 'explorer.exe')
                }
            }
        } catch {}
    }
    $snapAfter = Get-SystemSnapshot
    $scriptSw.Stop()
    $elapsedSec = [math]::Round($scriptSw.Elapsed.TotalSeconds, 1)

    $ic = [System.Globalization.CultureInfo]::InvariantCulture
    $dUsedMB    = [math]::Round($snapAfter.UsedMB - $snapBefore.UsedMB, 1)
    $dFreeMB    = [math]::Round($snapAfter.FreeMB - $snapBefore.FreeMB, 1)
    $dUsedPct   = if ($snapBefore.TotalMB -gt 0) { [math]::Round(($dUsedMB / $snapBefore.TotalMB) * 100.0, 1) } else { 0.0 }
    $dFreePct   = if ($snapBefore.TotalMB -gt 0) { [math]::Round(($dFreeMB / $snapBefore.TotalMB) * 100.0, 1) } else { 0.0 }
    $dRunSvc    = $snapAfter.RunningSvcs - $snapBefore.RunningSvcs
    $dDisSvc    = $snapAfter.DisabledSvcs - $snapBefore.DisabledSvcs
    $dProc      = $snapAfter.Processes - $snapBefore.Processes
    $mcBefore   = if ($null -eq $snapBefore.MemComp) { if ($script:IsEn) { 'N/A' } else { 'Н/Д' } } elseif ($snapBefore.MemComp) { if ($script:IsEn) { 'Enabled' } else { 'Включено' } } else { if ($script:IsEn) { 'Disabled' } else { 'Выключено' } }
    $mcAfter    = if ($null -eq $snapAfter.MemComp)  { if ($script:IsEn) { 'N/A' } else { 'Н/Д' } } elseif ($snapAfter.MemComp)  { if ($script:IsEn) { 'Enabled' } else { 'Включено' } } else { if ($script:IsEn) { 'Disabled' } else { 'Выключено' } }
    $mcText     = if ($mcBefore -eq $mcAfter) { $mcAfter } else { "$mcBefore -> $mcAfter" }
    $unchanged  = if ($script:IsEn) { 'unchanged' } else { 'без изменений' }
    $runSvcNote = if ($dRunSvc -eq 0) { $unchanged } else { $dRunSvc.ToString('+#;-#;0', $ic) }
    $disSvcNote = if ($dDisSvc -eq 0) { $unchanged } else { ($dDisSvc.ToString('+#;-#;0', $ic) + $(if ($script:IsEn) { ' disabled' } else { ' откл.' })) }
    $procNote   = if ($dProc -eq 0)   { $unchanged } else { $dProc.ToString('+#;-#;0', $ic) }
    $uwpStr     = if ($null -ne $snapBefore.AppxCount -and $null -ne $snapAfter.AppxCount) {
        if ($script:IsEn) { "{0} / {1} / {2} (OS packages: {3} -> {4})" -f $script:QaStats.UwpFound, $script:QaStats.UwpRemoved, $script:QaStats.UwpRemaining, $snapBefore.AppxCount, $snapAfter.AppxCount }
        else { "{0} / {1} / {2} (пакетов в ОС: {3} -> {4})" -f $script:QaStats.UwpFound, $script:QaStats.UwpRemoved, $script:QaStats.UwpRemaining, $snapBefore.AppxCount, $snapAfter.AppxCount }
    } else {
        "{0} / {1} / {2}" -f $script:QaStats.UwpFound, $script:QaStats.UwpRemoved, $script:QaStats.UwpRemaining
    }
    $schemeBeforeStr = if ($snapBefore.SchemeGuid) { "$($snapBefore.SchemeName) ($($snapBefore.SchemeGuid))" } else { $snapBefore.SchemeName }
    $schemeAfterStr  = if ($snapAfter.SchemeGuid)  { "$($snapAfter.SchemeName) ($($snapAfter.SchemeGuid))" } else { $snapAfter.SchemeName }
    $schemeDisplay   = if ($schemeBeforeStr -eq $schemeAfterStr) { $schemeAfterStr } else { "$($snapBefore.SchemeName) -> $schemeAfterStr" }

    $optRows = @(
        [pscustomobject]@{ Label = $(if ($script:IsEn) { 'RAM Used' } else { 'ОЗУ занято' });                    Value = ("{0} MB -> {1} MB ({2} MB, {3}%)" -f $snapBefore.UsedMB.ToString('0.0', $ic), $snapAfter.UsedMB.ToString('0.0', $ic), $dUsedMB.ToString('+0.0;-0.0;0.0', $ic), $dUsedPct.ToString('+0.0;-0.0;0.0', $ic)); Color = 'Green' },
        [pscustomobject]@{ Label = $(if ($script:IsEn) { 'RAM Free' } else { 'ОЗУ свободно' });                  Value = ("{0} MB -> {1} MB ({2} MB, {3}%)" -f $snapBefore.FreeMB.ToString('0.0', $ic), $snapAfter.FreeMB.ToString('0.0', $ic), $dFreeMB.ToString('+0.0;-0.0;0.0', $ic), $dFreePct.ToString('+0.0;-0.0;0.0', $ic)); Color = 'White' },
        [pscustomobject]@{ Label = $(if ($script:IsEn) { 'Processes' } else { 'Процессы' });                     Value = ("{0} -> {1} ({2})" -f $snapBefore.Processes, $snapAfter.Processes, $procNote); Color = 'White' },
        [pscustomobject]@{ Label = $(if ($script:IsEn) { 'Services (running)' } else { 'Службы (работают)' });   Value = ("{0} -> {1} ({2})" -f $snapBefore.RunningSvcs, $snapAfter.RunningSvcs, $runSvcNote); Color = 'White' },
        [pscustomobject]@{ Label = $(if ($script:IsEn) { 'Services (disabled)' } else { 'Службы (отключены)' }); Value = ("{0} -> {1} ({2})" -f $snapBefore.DisabledSvcs, $snapAfter.DisabledSvcs, $disSvcNote); Color = 'Green' },
        [pscustomobject]@{ Label = $(if ($script:IsEn) { 'Memory Compression (CPU)' } else { 'Сжатие памяти (CPU)' }); Value = $mcText; Color = 'White' },
        [pscustomobject]@{ Label = $(if ($script:IsEn) { 'UWP (found/removed/left)' } else { 'UWP (найдено/удалено/ост.)' }); Value = $uwpStr; Color = 'White' },
        [pscustomobject]@{ Label = $(if ($script:IsEn) { 'Power Plan' } else { 'План питания' });                Value = $schemeDisplay; Color = 'White' },
        [pscustomobject]@{ Label = $(if ($script:IsEn) { 'Parameters Changed' } else { 'Реально изменено параметров' }); Value = "$($script:QaStats.Applied)"; Color = 'Cyan' }
    )
    $optTitle = if ($script:IsEn) { 'OPTIMIZATION SUMMARY (BEFORE -> AFTER)' } else { 'РЕЗУЛЬТАТ ОПТИМИЗАЦИИ (БЫЛО ДО -> СТАЛО ПОСЛЕ)' }
    Write-StatSection -Title $optTitle -Rows $optRows -LabelWidth 33 -LineWidth 82
}

Write-Progress -Activity "Win11-System-Optimizer ($Mode)" -Completed
$scriptSw.Stop()
$icGlobal       = [System.Globalization.CultureInfo]::InvariantCulture
$elapsedSec     = [math]::Round($scriptSw.Elapsed.TotalSeconds, 1)
$notAppliedVal  = if ($Mode -eq 'Audit') { $script:QaStats.AuditPending } else { $script:QaStats.NotApplied }
$totalChecked   = $script:QaStats.Applied + $script:QaStats.AlreadyValid + $notAppliedVal + $script:QaStats.NotTestable + $script:QaStats.Errors
$applicableCnt  = [math]::Max(1, ($totalChecked - $script:QaStats.NotTestable))
$passPct = if ($Mode -eq 'Audit') {
    [math]::Round(($script:QaStats.AlreadyValid / $applicableCnt) * 100, 1)
} else {
    [math]::Round((($script:QaStats.Applied + $script:QaStats.AlreadyValid) / $applicableCnt) * 100, 1)
}
$rebootText = if ($script:QaStats.RebootRequired) { if ($script:IsEn) { 'Yes (recommended)' } else { 'Да (рекомендуется)' } } else { if ($script:IsEn) { 'No' } else { 'Нет' } }
$finalVerdict = if ($script:QaStats.Errors -gt 0 -or ($Mode -ne 'Audit' -and $script:QaStats.NotApplied -gt 0)) {
    if ($script:IsEn) { 'FAILED / INCOMPLETE' } else { 'С ОШИБКАМИ / НЕ ВСЁ ПРИМЕНЕНО' }
} elseif ($script:QaStats.Warnings -gt 0) {
    if ($script:IsEn) { 'COMPLETED WITH WARNINGS' } else { 'ВЫПОЛНЕНО С ПРЕДУПРЕЖДЕНИЯМИ' }
} elseif ($script:QaStats.RebootRequired) {
    if ($script:IsEn) { 'SUCCESS (REBOOT REQUIRED)' } else { 'УСПЕШНО (ТРЕБУЕТСЯ ПЕРЕЗАГРУЗКА)' }
} else {
    if ($script:IsEn) { 'SUCCESS' } else { 'УСПЕШНО' }
}
$verdictColor = if ($script:QaStats.Errors -gt 0 -or ($Mode -ne 'Audit' -and $script:QaStats.NotApplied -gt 0)) { 'Red' } elseif ($script:QaStats.Warnings -gt 0) { 'Yellow' } else { 'Green' }
$modeDisp = if ($script:IsEn) { $Mode.ToUpper() } else { switch ($Mode) { 'Apply' { 'ПРИМЕНЕНИЕ' } 'Audit' { 'ПРОВЕРКА' } 'Rollback' { 'ОТКАТ' } default { $Mode } } }
$pctLabel = if ($script:IsEn) {
    if ($Mode -eq 'Audit') { 'Compliance (applicable)' } else { 'Verified (applicable)' }
} else {
    if ($Mode -eq 'Audit') { 'Соответствует (из применимых)' } else { 'Подтверждено (из применимых)' }
}
$timeUnit = if ($script:IsEn) { 's' } else { 'сек' }
$timeWord = if ($script:IsEn) { 'Time' } else { 'Время' }

$qaRows = New-Object System.Collections.Generic.List[object]
$qaRows.Add([pscustomobject]@{ Label = $(if ($script:IsEn) { 'Total Checks' } else { 'Всего проверок' });                     Value = "$totalChecked"; Color = 'White' })
$qaRows.Add([pscustomobject]@{ Label = $(if ($script:IsEn) { 'Applied & Verified' } else { 'Изменено и подтверждено' });    Value = "$($script:QaStats.Applied)"; Color = 'Green' })
$qaRows.Add([pscustomobject]@{ Label = $(if ($script:IsEn) { 'Already Configured' } else { 'Уже было настроено' });         Value = "$($script:QaStats.AlreadyValid)"; Color = 'Gray' })
$qaRows.Add([pscustomobject]@{ Label = $(if ($script:IsEn) { if ($Mode -eq 'Audit') { 'Pending Apply' } else { 'Not Applied' } } else { if ($Mode -eq 'Audit') { 'Ожидает применения' } else { 'Не применено' } }); Value = "$notAppliedVal"; Color = $(if ($notAppliedVal -gt 0) { 'Yellow' } else { 'Gray' }) })
$qaRows.Add([pscustomobject]@{ Label = $(if ($script:IsEn) { 'Skipped (N/A)' } else { 'Пропущено (не применимо)' });        Value = "$($script:QaStats.NotTestable)"; Color = 'DarkGray' })
$qaRows.Add([pscustomobject]@{ Label = $(if ($script:IsEn) { 'Status Breakdown' } else { 'Статусы диагностики' });          Value = ("CONFIGURED={0} | APPLIED={1} | VERIFIED={2} | N/A={3} | CONFLICT={4} | UNKNOWN={5}" -f $script:QaStats.Configured, $script:QaStats.Applied, $script:QaStats.Verified, $script:QaStats.NotApplicable, $script:QaStats.Conflict, $script:QaStats.Unknown); Color = 'White' })
$qaRows.Add([pscustomobject]@{ Label = $(if ($script:IsEn) { 'Errors' } else { 'Ошибки' });                                 Value = "$($script:QaStats.Errors)"; Color = $(if ($script:QaStats.Errors -gt 0) { 'Red' } else { 'Green' }) })
$qaRows.Add([pscustomobject]@{ Label = $(if ($script:IsEn) { 'Warnings' } else { 'Предупреждения' });                       Value = "$($script:QaStats.Warnings)"; Color = $(if ($script:QaStats.Warnings -gt 0) { 'Yellow' } else { 'Gray' }) })
$qaRows.Add([pscustomobject]@{ Label = $pctLabel;                                                                           Value = ("{0}% | {1}: {2} {3}" -f $passPct.ToString('0.#', $icGlobal), $timeWord, $elapsedSec.ToString('0.0', $icGlobal), $timeUnit); Color = 'Cyan' })
$qaRows.Add([pscustomobject]@{ Label = $(if ($script:IsEn) { 'Reboot Required' } else { 'Требуется перезагрузка' });        Value = $rebootText; Color = $(if ($script:QaStats.RebootRequired) { 'Yellow' } else { 'Gray' }) })
$qaRows.Add([pscustomobject]@{ Label = $(if ($script:IsEn) { 'Final Status' } else { 'Итоговый статус' });                  Value = $finalVerdict; Color = $verdictColor })
$qaTitle = if ($script:IsEn) { "VERIFICATION SUMMARY ({0})" -f $modeDisp } else { "ПРОВЕРКА ПРИМЕНЕНИЯ ({0})" -f $modeDisp }
Write-StatSection -Title $qaTitle -Rows $qaRows -LabelWidth 33 -LineWidth 82
Write-Host ''

if (-not $isDryRun) {
    if ($script:IsEn) {
        Write-Host '  NEXT STEPS:' -ForegroundColor Yellow
        Write-Host '  1. Reboot your PC now so kernel/driver tweaks (MSI Mode, Hypervisor, Memory Compression, USB, IPv6, StorPort) take full effect.' -ForegroundColor White
        Write-Host '  2. Run [2] Apply a second time if you just turned off Tamper Protection (to finish disabling Defender services) or want to remove Windows Terminal.' -ForegroundColor Gray
        Write-Host '  3. Need Microsoft Store later? Open the menu and press [S] (Fix Store).' -ForegroundColor Gray
    } else {
        Write-Host '  ЧТО ДЕЛАТЬ ДАЛЬШЕ:' -ForegroundColor Yellow
        Write-Host '  1. Обязательно перезагрузите ПК — без перезагрузки не заработают твики ядра и драйверов (MSI Mode, гипервизор, сжатие памяти, сон USB, IPv6, StorPort).' -ForegroundColor White
        Write-Host '  2. Запустите [2] повторно (при необходимости), если вы отключили Защиту от подделки только сейчас (чтобы добить службы Defender) или чтобы удалить лишний Windows Terminal.' -ForegroundColor Gray
        Write-Host '  3. Если позже понадобится Microsoft Store — откройте меню и нажмите [S] («Исправить Store»).' -ForegroundColor Gray
    }
    Write-Host ''
}

Write-Log $(if ($script:IsEn) { "=== Completed ($modeDisp) ===" } else { "=== Завершено ($modeDisp) ===" }) Green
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
