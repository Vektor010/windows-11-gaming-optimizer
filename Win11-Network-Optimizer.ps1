#Requires -Version 5.1
<#
.SYNOPSIS
    Отдельный идемпотентный твик интернета/сети (без изменения DNS).
    Отключает энергосбережение физического адаптера, Interrupt Moderation, Flow Control, NetBIOS и LLMNR.
    Включает RSS (Receive Side Scaling) и сохраняет статические оффлоады (Checksum, LSO).
    Создаёт backups\network_backup.json и поддерживает откат (-Rollback). Запускать от имени Администратора.
#>
param(
    [switch]$Rollback,
    [switch]$DryRun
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
$netStats = @{ Applied = 0; AlreadyValid = 0; AuditPending = 0; Warnings = 0; Errors = 0; NotApplicable = 0 }

function Get-RegDwordSafe {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Name
    )
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    $obj = Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction SilentlyContinue
    if ($null -eq $obj) { return $null }
    $prop = $obj.PSObject.Properties[$Name]
    if ($null -ne $prop) { return $prop.Value }
    return $null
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

$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin -and -not $DryRun) {
    Write-Host "Запустите PowerShell от имени Администратора!" -ForegroundColor Red
    exit 1
}

$physicalUp = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' -and $_.HardwareInterface -eq $true })
if ($physicalUp.Count -eq 0 -and -not $Rollback) {
    Write-Host '[NOT APPLICABLE] Активный физический сетевой адаптер не найден.' -ForegroundColor Yellow
    exit 0
}

$netRoot = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$netBackupDir = Join-Path $netRoot 'backups'
$netBackupFile = Join-Path $netBackupDir 'network_backup.json'

if ($Rollback) {
    if (-not (Test-Path -LiteralPath $netBackupFile -PathType Leaf)) {
        Write-Host "[WARN] Файл бэкапа сети не найден: $netBackupFile" -ForegroundColor Yellow
        exit 1
    }
    Write-Host "Выполняется откат сетевых настроек из $netBackupFile..." -ForegroundColor Cyan
    $bk = [System.IO.File]::ReadAllText($netBackupFile, $utf8NoBom) | ConvertFrom-Json
    $restarted = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $restored = 0
    foreach ($it in @($bk.Items)) {
        try {
            switch ($it.Type) {
                'AdapterProp' {
                    Set-NetAdapterAdvancedProperty -Name $it.Adapter -RegistryKeyword $it.Keyword -RegistryValue $it.OldValue -NoRestart -ErrorAction Stop
                    $afterProp = (Get-NetAdapterAdvancedProperty -Name $it.Adapter -RegistryKeyword $it.Keyword -ErrorAction SilentlyContinue).RegistryValue | Select-Object -First 1
                    if ("$afterProp" -ne "$($it.OldValue)") {
                        throw "Rollback Read-Back mismatch for $($it.Adapter)\$($it.Keyword): expected $($it.OldValue), got $afterProp"
                    }
                    $null = $restarted.Add($it.Adapter)
                    $restored++
                }
                'AdapterBinding' {
                    if ($it.Enabled) {
                        Enable-NetAdapterBinding -Name $it.Adapter -ComponentID $it.Id -ErrorAction Stop
                    } else {
                        Disable-NetAdapterBinding -Name $it.Adapter -ComponentID $it.Id -ErrorAction Stop
                    }
                    $afterBind = Get-NetAdapterBinding -Name $it.Adapter -ComponentID $it.Id -ErrorAction SilentlyContinue
                    if ($afterBind -and ([bool]$afterBind.Enabled -ne [bool]$it.Enabled)) {
                        throw "Rollback Read-Back mismatch for $($it.Adapter)\$($it.Id)"
                    }
                    $restored++
                }
                'RegDword' {
                    if (-not $it.Existed) {
                        Remove-ItemProperty -LiteralPath $it.Path -Name $it.Name -ErrorAction SilentlyContinue
                        $stillProp = Get-ItemProperty -LiteralPath $it.Path -Name $it.Name -ErrorAction SilentlyContinue
                        if ($stillProp -and $null -ne $stillProp.($it.Name)) {
                            throw "Rollback Read-Back mismatch for $($it.Path)\$($it.Name): failed to remove"
                        }
                    } else {
                        if (-not (Test-Path -LiteralPath $it.Path)) { New-Item -Path $it.Path -Force | Out-Null }
                        Set-ItemProperty -LiteralPath $it.Path -Name $it.Name -Value ([int]$it.OldValue) -Type DWord -Force
                        $afterReg = Get-RegDwordSafe -Path $it.Path -Name $it.Name
                        if ($null -eq $afterReg -or [int]$afterReg -ne [int]$it.OldValue) {
                            throw "Rollback Read-Back mismatch for $($it.Path)\$($it.Name): expected $($it.OldValue), got $afterReg"
                        }
                    }
                    $restored++
                }
            }
        } catch {
            Write-Host "  [WARN] Ошибка отката ($($it.Type)): $($_.Exception.Message)" -ForegroundColor Yellow
        }
    }
    foreach ($ad in $restarted) {
        Restart-NetAdapter -Name $ad -ErrorAction SilentlyContinue
        Write-Host "  [RESTORE] Перезапущен адаптер $ad" -ForegroundColor Green
    }
    Write-Host "[PASS] Откат сети завершён (восстановлено параметров: $restored)." -ForegroundColor Green
    exit 0
}

$needNetBackup = (-not $DryRun) -and (-not (Test-Path -LiteralPath $netBackupFile -PathType Leaf))
$netBackupItems = [System.Collections.Generic.List[object]]::new()

try {

$changes = @(
    @{ Keyword = '*RSS';                 Value = 1; Desc = 'Receive Side Scaling (RSS)' },
    @{ Keyword = '*EEE';                 Value = 0; Desc = 'Energy-Efficient Ethernet' },
    @{ Keyword = 'AdvancedEEE';          Value = 0; Desc = 'Advanced EEE' },
    @{ Keyword = 'EnableGreenEthernet';  Value = 0; Desc = 'Green Ethernet' },
    @{ Keyword = 'PowerSavingMode';      Value = 0; Desc = 'Power Saving Mode' },
    @{ Keyword = '*FlowControl';         Value = 0; Desc = 'Flow Control' },
    @{ Keyword = '*InterruptModeration'; Value = 0; Desc = 'Interrupt Moderation' },
    @{ Keyword = '*SelectiveSuspend';    Value = 0; Desc = 'Selective Suspend' },
    @{ Keyword = 'GigaLite';             Value = 0; Desc = 'Gigabit Lite' },
    @{ Keyword = '*PMARPOffload';        Value = 0; Desc = 'ARP Offload' },
    @{ Keyword = '*PMNSOffload';         Value = 0; Desc = 'NS Offload' },
    @{ Keyword = '*WakeOnMagicPacket';   Value = 0; Desc = 'Wake on Magic Packet' },
    @{ Keyword = '*WakeOnPattern';       Value = 0; Desc = 'Wake on pattern match' },
    @{ Keyword = 'S5WakeOnLan';          Value = 0; Desc = 'Shutdown Wake-On-Lan' },
    @{ Keyword = 'ULPMode';              Value = 0; Desc = 'Ultra Low Power Mode' },
    @{ Keyword = 'SipsEnabled';          Value = 0; Desc = 'System Idle Power Saver' },
    @{ Keyword = 'EEELinkAdvertisement'; Value = 0; Desc = 'EEE Link Advertisement' },
    @{ Keyword = 'WakeOnLink';           Value = 0; Desc = 'Wake on Link' }
)

foreach ($adapter in $physicalUp) {
    Write-Host "Адаптер: $($adapter.Name) ($($adapter.InterfaceDescription))" -ForegroundColor Cyan
    $changedCount = 0
    $propsByKey = @{}
    foreach ($ap in @(Get-NetAdapterAdvancedProperty -Name $adapter.Name -ErrorAction SilentlyContinue)) {
        if ($ap.RegistryKeyword -and -not $propsByKey.ContainsKey($ap.RegistryKeyword)) {
            $propsByKey[$ap.RegistryKeyword] = $ap
        }
    }
    foreach ($c in $changes) {
        $prop = $propsByKey[$c.Keyword]
        if (-not $prop) { continue }

        $current = ($prop.RegistryValue | Select-Object -First 1)
        if ($needNetBackup) {
            $netBackupItems.Add([pscustomobject]@{ Type = 'AdapterProp'; Adapter = $adapter.Name; Keyword = $c.Keyword; OldValue = "$current" })
        }
        if ("$current" -eq "$($c.Value)") {
            Write-Host "  [УЖЕ НАСТРОЕНО] $($c.Desc): уже = $($c.Value)" -ForegroundColor DarkGray
            $netStats.AlreadyValid++
            continue
        }

        if ($DryRun) {
            Write-Host "  [AUDIT] $($c.Desc): '$current' -> $($c.Value)" -ForegroundColor Yellow
            $netStats.AuditPending++
            $changedCount++
            continue
        }

        try {
            Set-NetAdapterAdvancedProperty -Name $adapter.Name -RegistryKeyword $c.Keyword -RegistryValue $c.Value -NoRestart -ErrorAction Stop
            $afterProp = Get-NetAdapterAdvancedProperty -Name $adapter.Name -RegistryKeyword $c.Keyword -ErrorAction SilentlyContinue
            $after = if ($null -ne $afterProp) { $afterProp.RegistryValue | Select-Object -First 1 } else { $null }
            if ("$after" -ne "$($c.Value)") {
                Write-Host "  [ОШИБКА] Верификация не пройдена для $($adapter.Name)\$($c.Keyword)" -ForegroundColor Red
                $netStats.Errors++
            } else {
                Write-Host "  [ПРИМЕНЕНО] $($c.Desc) -> $($c.Value) (проверено)" -ForegroundColor Green
                $netStats.Applied++
                $changedCount++
            }
        } catch {
            Write-Host "  [ОШИБКА] Не удалось применить $($adapter.Name)\$($c.Keyword): $($_.Exception.Message)" -ForegroundColor Red
            $netStats.Errors++
        }
    }

    # Отключение IPv6 и лишних сетевых привязок (обязательно для РФ: защита от утечек DNS/маршрутов)
    $bindingsToDisable = @(
        @{ Id = 'ms_tcpip6'; Desc = 'IPv6 (TCP/IPv6)' },
        @{ Id = 'ms_lldp';   Desc = 'Microsoft LLDP Protocol Driver' },
        @{ Id = 'ms_lltdio'; Desc = 'Link-Layer Topology Discovery Mapper I/O' },
        @{ Id = 'ms_rspndr'; Desc = 'Link-Layer Topology Discovery Responder' },
        @{ Id = 'ms_pacer';  Desc = 'QoS Packet Scheduler' }
    )
    foreach ($b in $bindingsToDisable) {
        $curBind = Get-NetAdapterBinding -Name $adapter.Name -ComponentID $b.Id -ErrorAction SilentlyContinue
        if (-not $curBind) { continue }
        if ($needNetBackup) {
            $netBackupItems.Add([pscustomobject]@{ Type = 'AdapterBinding'; Adapter = $adapter.Name; Id = $b.Id; Enabled = [bool]$curBind.Enabled })
        }
        if (-not $curBind.Enabled) {
            Write-Host "  [УЖЕ НАСТРОЕНО] $($b.Desc): уже Disabled" -ForegroundColor DarkGray
            $netStats.AlreadyValid++
            continue
        }
        if ($DryRun) {
            Write-Host "  [AUDIT] $($b.Desc) -> Disabled" -ForegroundColor Yellow
            $netStats.AuditPending++
            continue
        }
        Disable-NetAdapterBinding -Name $adapter.Name -ComponentID $b.Id -ErrorAction SilentlyContinue
        $afterBind = Get-NetAdapterBinding -Name $adapter.Name -ComponentID $b.Id -ErrorAction SilentlyContinue
        if ($afterBind -and -not $afterBind.Enabled) {
            Write-Host "  [ПРИМЕНЕНО] $($b.Desc) -> Disabled (проверено)" -ForegroundColor Green
            $netStats.Applied++
        } else {
            Write-Host "  [ВНИМАНИЕ] Не удалось отключить привязку $($b.Id)" -ForegroundColor Yellow
            $netStats.Warnings++
        }
    }

    if ($changedCount -gt 0) {
        if ($DryRun) {
            Write-Host "  [AUDIT] Адаптер $($adapter.Name) будет перезапущен ($changedCount изм.)." -ForegroundColor Yellow
        } else {
            Write-Host "Перезапуск адаптера $($adapter.Name) ($changedCount изм.)..." -ForegroundColor Cyan
            Restart-NetAdapter -Name $adapter.Name
            Write-Host "  [PASS] Адаптер $($adapter.Name) перезапущен." -ForegroundColor Green
        }
    } else {
        Write-Host "  [SKIPPED] Все параметры $($adapter.Name) уже применены, перезапуск не требуется." -ForegroundColor DarkGray
    }

    # NetBIOS over TCP/IP = Disabled (2)
    $netbtPath = "HKLM:\SYSTEM\CurrentControlSet\Services\NetBT\Parameters\Interfaces\Tcpip_$($adapter.InterfaceGuid)"
    if (Test-Path -LiteralPath $netbtPath) {
        $nb = Get-RegDwordSafe -Path $netbtPath -Name 'NetbiosOptions'
        if ($needNetBackup) {
            $netBackupItems.Add([pscustomobject]@{ Type = 'RegDword'; Path = $netbtPath; Name = 'NetbiosOptions'; Existed = ($null -ne $nb); OldValue = $(if ($null -ne $nb) { [int]$nb } else { 0 }) })
        }
        if ($nb -ne 2) {
            if ($DryRun) {
                Write-Host "  [AUDIT] NetbiosOptions: '$nb' -> 2 (Disabled)" -ForegroundColor Yellow
                $netStats.AuditPending++
                continue
            }
            Set-ItemProperty -LiteralPath $netbtPath -Name 'NetbiosOptions' -Value 2 -Type DWord -Force
            $nbAfter = Get-RegDwordSafe -Path $netbtPath -Name 'NetbiosOptions'
            if ($nbAfter -ne 2) {
                Write-Host "  [ОШИБКА] Верификация NetbiosOptions не пройдена ($nbAfter)" -ForegroundColor Red
                $netStats.Errors++
            } else {
                Write-Host '  [ПРИМЕНЕНО] NetbiosOptions = 2 (Disabled, проверено)' -ForegroundColor Green
                $netStats.Applied++
            }
        } else {
            Write-Host '  [УЖЕ НАСТРОЕНО] NetbiosOptions уже = 2 (Disabled)' -ForegroundColor DarkGray
            $netStats.AlreadyValid++
        }
    } else {
        Write-Host "  [ПРОПУЩЕНО] Ветка NetBT не найдена: $netbtPath" -ForegroundColor DarkGray
        $netStats.NotApplicable++
    }
}

# LLMNR = Disabled (0) + mDNS = Disabled (0) + LMHOSTS = Disabled (0) + WPAD = Disabled (1)
$netRegTweaks = @(
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient'; Name = 'EnableMulticast'; Value = 0; Desc = 'LLMNR (EnableMulticast)' },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters'; Name = 'EnableMDNS'; Value = 0; Desc = 'mDNS (EnableMDNS)' },
    @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Services\NetBT\Parameters'; Name = 'EnableLMHOSTS'; Value = 0; Desc = 'LMHOSTS Lookup' },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Internet Settings\WinHttp'; Name = 'DisableWpad'; Value = 1; Desc = 'WPAD Auto-Proxy (WinHttp)' },
    @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'; Name = 'AutoDetect'; Value = 0; Desc = 'WPAD Auto-Detect (IE/WinINet)' }
)
foreach ($nr in $netRegTweaks) {
    if (-not (Test-Path -LiteralPath $nr.Path)) {
        if (-not $DryRun) { New-Item -Path $nr.Path -Force | Out-Null }
    }
    $curVal = Get-RegDwordSafe -Path $nr.Path -Name $nr.Name
    if ($needNetBackup) {
        $netBackupItems.Add([pscustomobject]@{ Type = 'RegDword'; Path = $nr.Path; Name = $nr.Name; Existed = ($null -ne $curVal); OldValue = $(if ($null -ne $curVal) { [int]$curVal } else { 0 }) })
    }
    if ($curVal -ne $nr.Value) {
        if ($DryRun) {
            Write-Host "  [AUDIT] $($nr.Desc): '$curVal' -> $($nr.Value)" -ForegroundColor Yellow
            $netStats.AuditPending++
            continue
        }
        Set-ItemProperty -LiteralPath $nr.Path -Name $nr.Name -Value $nr.Value -Type DWord -Force
        $afterVal = Get-RegDwordSafe -Path $nr.Path -Name $nr.Name
        if ($afterVal -ne $nr.Value) {
            Write-Host "  [ОШИБКА] Верификация $($nr.Desc) не пройдена ($afterVal)" -ForegroundColor Red
            $netStats.Errors++
        } else {
            Write-Host "  [ПРИМЕНЕНО] $($nr.Desc) = $($nr.Value) (проверено)" -ForegroundColor Green
            $netStats.Applied++
        }
    } else {
        Write-Host "  [УЖЕ НАСТРОЕНО] $($nr.Desc) уже = $($nr.Value)" -ForegroundColor DarkGray
        $netStats.AlreadyValid++
    }
}

# Очистка кэша DNS и обновление DHCP IP (если не DryRun, не RDP и были реальные изменения)
if ($DryRun) {
    Write-Host '  [AUDIT] Кэш DNS будет очищен (flushdns + registerdns).' -ForegroundColor Yellow
} else {
    try {
        if (Get-Command Clear-DnsClientCache -ErrorAction SilentlyContinue) {
            Clear-DnsClientCache -ErrorAction Stop
        } else {
            & ipconfig.exe /flushdns 2>&1 | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "ipconfig /flushdns exit code $LASTEXITCODE" }
        }
        & ipconfig.exe /registerdns 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "ipconfig /registerdns exit code $LASTEXITCODE" }
        Write-Host '  [ПРИМЕНЕНО] Кэш DNS очищен и перерегистрирован (flushdns + registerdns).' -ForegroundColor Green
    } catch {
        Write-Host "  [ПРЕДУПРЕЖДЕНИЕ] Ошибка очистки DNS: $($_.Exception.Message)" -ForegroundColor Yellow
        $netStats.Warnings++
    }

    $hasDhcpUp = @($physicalUp | Where-Object {
        $ipIf = Get-NetIPInterface -InterfaceIndex $_.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue
        $ipIf -and ($ipIf.Dhcp -eq 'Enabled')
    })
    if ($env:SESSIONNAME -like 'RDP-*') {
        Write-Host '  [ПРОПУЩЕНО] Обновление IP (ipconfig /release + /renew) пропущено в активной RDP-сессии.' -ForegroundColor DarkGray
    } elseif ($netStats.Applied -eq 0) {
        Write-Host '  [ПРОПУЩЕНО] Параметры сети не менялись — ipconfig /release + /renew не требуется.' -ForegroundColor DarkGray
    } elseif ($hasDhcpUp.Count -gt 0) {
        try {
            & ipconfig.exe /release 2>&1 | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "ipconfig /release exit code $LASTEXITCODE" }
            & ipconfig.exe /renew 2>&1 | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "ipconfig /renew exit code $LASTEXITCODE" }
            Write-Host '  [ПРИМЕНЕНО] Аренда IP-адреса DHCP обновлена (ipconfig /release + /renew).' -ForegroundColor Green
        } catch {
            Write-Host "  [ПРЕДУПРЕЖДЕНИЕ] Ошибка обновления DHCP IP: $($_.Exception.Message)" -ForegroundColor Yellow
            $netStats.Warnings++
        }
    } else {
        Write-Host '  [ПРОПУЩЕНО] Адаптер на статическом IP — ipconfig /release + /renew пропущено.' -ForegroundColor DarkGray
    }
}
} finally {
    if ($needNetBackup -and $netBackupItems.Count -gt 0) {
        if (-not (Test-Path -LiteralPath $netBackupDir)) { New-Item -ItemType Directory -Path $netBackupDir -Force | Out-Null }
        $bkPayload = [pscustomobject]@{ CreatedAt = (Get-Date -Format 's'); Items = $netBackupItems } | ConvertTo-Json -Depth 4
        [System.IO.File]::WriteAllText($netBackupFile, $bkPayload, $utf8NoBom)
        Write-Host "  [ИНФО] Исходные настройки сети сохранены: $netBackupFile" -ForegroundColor DarkGray
    }
}

$scriptSw.Stop()
$icNet = [System.Globalization.CultureInfo]::InvariantCulture
$elapsedNet = ([math]::Round($scriptSw.Elapsed.TotalSeconds, 1)).ToString('0.0', $icNet)
$totalNet = $netStats.Applied + $netStats.AlreadyValid + $netStats.AuditPending + $netStats.Errors + $netStats.NotApplicable
$denomNet = [math]::Max(1, ($netStats.Applied + $netStats.AlreadyValid + $netStats.AuditPending + $netStats.Errors))
$pctNet = ([math]::Round((($netStats.Applied + $netStats.AlreadyValid + $netStats.AuditPending) / $denomNet) * 100, 1)).ToString('0.#', $icNet)
$netModeTitle = if ($DryRun) { 'ЖИВАЯ СТАТИСТИКА СЕТИ (ПРОВЕРКА / DRY-RUN)' } else { 'ЖИВАЯ СТАТИСТИКА СЕТИ (ПРИМЕНЕНИЕ)' }
$verdictNet = if ($netStats.Errors -gt 0) { 'С ОШИБКАМИ' } elseif ($netStats.Warnings -gt 0) { 'ВЫПОЛНЕНО С ПРЕДУПРЕЖДЕНИЯМИ' } elseif ($DryRun) { 'ПРОВЕРКА ЗАВЕРШЕНА' } else { 'УСПЕШНО' }
$vColNet = if ($netStats.Errors -gt 0) { 'Red' } elseif ($netStats.Warnings -gt 0) { 'Yellow' } else { 'Green' }

$netRows = @(
    [pscustomobject]@{ Label = 'Активных адаптеров';             Value = "$($physicalUp.Count)"; Color = 'White' },
    [pscustomobject]@{ Label = 'Всего проверено параметров';     Value = "$totalNet"; Color = 'White' },
    [pscustomobject]@{ Label = 'Успешно применено';              Value = "$($netStats.Applied)"; Color = 'Green' },
    [pscustomobject]@{ Label = 'Уже имело правильные значения';  Value = "$($netStats.AlreadyValid)"; Color = 'Gray' },
    [pscustomobject]@{ Label = 'Ожидает применения (Audit)';     Value = "$($netStats.AuditPending)"; Color = $(if ($netStats.AuditPending -gt 0) { 'Yellow' } else { 'Gray' }) },
    [pscustomobject]@{ Label = 'Предупреждений';                 Value = "$($netStats.Warnings)"; Color = $(if ($netStats.Warnings -gt 0) { 'Yellow' } else { 'Gray' }) },
    [pscustomobject]@{ Label = 'Ошибок / не применилось';        Value = "$($netStats.Errors)"; Color = $(if ($netStats.Errors -gt 0) { 'Red' } else { 'Green' }) },
    [pscustomobject]@{ Label = 'Пропущено (не применимо)';       Value = "$($netStats.NotApplicable)"; Color = 'DarkGray' },
    [pscustomobject]@{ Label = 'Процент успешной проверки';      Value = ("{0}% | Время: {1} сек" -f $pctNet, $elapsedNet); Color = 'Cyan' },
    [pscustomobject]@{ Label = 'Итоговый статус';                Value = $verdictNet; Color = $vColNet }
)
Write-StatSection -Title $netModeTitle -Rows $netRows -LabelWidth 30 -LineWidth 78
Write-Host ''
