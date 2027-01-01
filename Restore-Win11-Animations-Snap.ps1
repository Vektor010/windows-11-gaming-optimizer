#Requires -Version 5.1
<#
.SYNOPSIS
    Восстановление анимаций Windows 11, теней значков, сглаживания шрифтов и многозадачности (Snap Windows) по умолчанию.
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Автоповышение до Администратора (нужно для удаления политики HKLM DisallowAnimations)
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]'Administrator')
if (-not $isAdmin) {
    $scriptPath = if ($PSCommandPath) { $PSCommandPath } else { $MyInvocation.MyCommand.Path }
    Write-Host '[UAC] Перезапуск от имени Администратора...' -ForegroundColor Yellow
    Start-Process -FilePath 'powershell.exe' -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$scriptPath`"") -Verb RunAs
    exit 0
}

try {
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [Console]::OutputEncoding = $utf8
    [Console]::InputEncoding  = $utf8
    if ([Environment]::UserInteractive) { & chcp.com 65001 2>$null | Out-Null }
} catch {}

Write-Host '======================================================================' -ForegroundColor Cyan
Write-Host '  Восстановление анимаций, шрифтов и многозадачности Windows 11' -ForegroundColor Cyan
Write-Host '======================================================================' -ForegroundColor Cyan
Write-Host ''

function Set-RegVal {
    param(
        [string]$Path,
        [string]$Name,
        $Value,
        [Microsoft.Win32.RegistryValueKind]$Kind
    )
    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -Path $Path -Force | Out-Null
    }
    Set-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -Type $Kind -Force
    $readObj = Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction SilentlyContinue
    $readProp = if ($readObj) { $readObj.PSObject.Properties[$Name] } else { $null }
    if ($null -eq $readProp -or $null -eq $readProp.Value) {
        throw "Не удалось подтвердить запись $Path\$Name"
    }
}

Write-Host '[1/4] Снятие политик запрета анимаций (DWM / Explorer)...' -ForegroundColor Yellow
Remove-ItemProperty -LiteralPath 'HKCU:\SOFTWARE\Policies\Microsoft\Windows\DWM' -Name 'DisallowAnimations' -ErrorAction SilentlyContinue
Remove-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DWM' -Name 'DisallowAnimations' -ErrorAction SilentlyContinue
Remove-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' -Name 'TurnOffSPIAnimations' -ErrorAction SilentlyContinue
Set-RegVal -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -Name 'EnableFirstLogonAnimation' -Value 1 -Kind DWord

Write-Host '[2/4] Восстановление всех анимаций, теней значков и шрифтов (ClearType)...' -ForegroundColor Yellow
$desktop = 'HKCU:\Control Panel\Desktop'
$metrics = 'HKCU:\Control Panel\Desktop\WindowMetrics'
$vfx     = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects'
$adv     = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
$dwm     = 'HKCU:\Software\Microsoft\Windows\DWM'

Set-RegVal -Path $vfx     -Name 'VisualFXSetting'     -Value 1 -Kind DWord
Set-RegVal -Path $desktop -Name 'UserPreferencesMask' -Value ([byte[]](0x9E, 0x3E, 0x07, 0x80, 0x12, 0x00, 0x00, 0x00)) -Kind Binary
Set-RegVal -Path $metrics -Name 'MinAnimate'          -Value '1'   -Kind String
Set-RegVal -Path $desktop -Name 'DragFullWindows'     -Value '1'   -Kind String
Set-RegVal -Path $desktop -Name 'MenuShowDelay'       -Value '400' -Kind String
Set-RegVal -Path $desktop -Name 'FontSmoothing'       -Value '2'   -Kind String
Set-RegVal -Path $desktop -Name 'FontSmoothingType'   -Value 2     -Kind DWord
Set-RegVal -Path $desktop -Name 'FontSmoothingGamma'  -Value 1400  -Kind DWord
Set-RegVal -Path $desktop -Name 'FontSmoothingOrientation' -Value 1 -Kind DWord

Set-RegVal -Path $adv -Name 'IconsOnly'           -Value 0 -Kind DWord
Set-RegVal -Path $adv -Name 'ListviewAlphaSelect' -Value 1 -Kind DWord
Set-RegVal -Path $adv -Name 'ListviewShadow'      -Value 1 -Kind DWord
Set-RegVal -Path $adv -Name 'TaskbarAnimations'   -Value 1 -Kind DWord
Set-RegVal -Path $dwm -Name 'EnableAeroPeek'      -Value 1 -Kind DWord
Set-RegVal -Path $dwm -Name 'AlwaysHibernateThumbnails' -Value 1 -Kind DWord
Set-RegVal -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name 'EnableTransparency' -Value 1 -Kind DWord

Write-Host '[3/4] Включение многозадачности (Snap Windows — прикрепление окон)...' -ForegroundColor Yellow
Set-RegVal -Path $desktop -Name 'WindowArrangementActive' -Value '1' -Kind String
foreach ($snapName in @('SnapAssist', 'EnableSnapAssistFlyout', 'EnableSnapBar', 'DITest', 'EnableTaskGroups', 'SnapFill', 'JointResize')) {
    Set-RegVal -Path $adv -Name $snapName -Value 1 -Kind DWord
}

Write-Host '[4/4] Применение настроек в системе и перезапуск Проводника...' -ForegroundColor Yellow
try {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class Win11VisualRestore {
    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, IntPtr pvParam, uint fWinIni);
}
'@ -ErrorAction SilentlyContinue
    # Включаем все анимации, тени и визуальные эффекты (SPI_SET* = 1)
    foreach ($spi in @(0x1003, 0x1013, 0x1005, 0x1007, 0x1015, 0x1017, 0x101B, 0x1025, 0x103F, 0x1043)) {
        [void][Win11VisualRestore]::SystemParametersInfo($spi, 0, [IntPtr]::new(1), 3)
    }
    [void][Win11VisualRestore]::SystemParametersInfo(0x004B, 1, [IntPtr]::Zero, 3)
    [void][Win11VisualRestore]::SystemParametersInfo(0x0025, 1, [IntPtr]::Zero, 3)
} catch {}

Stop-Process -Name 'explorer' -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 1
if (-not (Get-Process -Name 'explorer' -ErrorAction SilentlyContinue)) {
    Start-Process 'explorer.exe'
}

Write-Host ''
Write-Host '[ГОТОВО] Анимации Windows 11, тени значков, ClearType и многозадачность восстановлены!' -ForegroundColor Green
Write-Host 'Если часть эффектов не обновилась сразу — просто перезагрузи ПК.' -ForegroundColor DarkGray
Write-Host ''
Read-Host 'Нажмите Enter для выхода'
