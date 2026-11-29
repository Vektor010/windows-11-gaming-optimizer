#Requires -Version 5.1
# ==============================================================================
# Gaming & System Optimizer - Modern Fluent Cursors (NexCore Standard)
# Скачивание и установка плавного курсора Windows 11 (Fluent).
# ==============================================================================
[CmdletBinding()]
param(
    [switch]$DebugMode
)

$ErrorActionPreference = "Stop"
$script:Sw = [System.Diagnostics.Stopwatch]::StartNew()
$script:EnableDebug = $DebugMode -or ($env:NEXCORE_DEBUG -eq "1")
$script:SessionTempDir = $null

function Write-NexCoreLog {
    param(
        [Parameter(Mandatory = $true)][ValidateSet("INFO", "SUCCESS", "WARN", "ERROR", "DEBUG")][string]$Level,
        [Parameter(Mandatory = $true)][string]$Message
    )
    if ($Level -eq "DEBUG" -and -not $script:EnableDebug) { return }
    $color = switch ($Level) {
        "SUCCESS" { "Green" }
        "WARN"    { "Yellow" }
        "ERROR"   { "Red" }
        "DEBUG"   { "DarkGray" }
        default   { "Gray" }
    }
    Write-Host ("[{0,-7}] {1}" -f $Level, $Message) -ForegroundColor $color
}

function Clear-NexCoreSessionTemp {
    if ([string]::IsNullOrWhiteSpace($script:SessionTempDir)) { return }
    $tempRoot = [System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath())
    $candidate = [System.IO.Path]::GetFullPath($script:SessionTempDir)
    if (-not $candidate.StartsWith($tempRoot, [System.StringComparison]::OrdinalIgnoreCase)) { return }
    if ((Split-Path -Leaf $candidate) -notlike "NexCore_FluentCursor_*") { return }
    if (Test-Path -LiteralPath $candidate) {
        try {
            Remove-Item -LiteralPath $candidate -Recurse -Force -ErrorAction Stop
        } catch {
            Write-NexCoreLog -Level "WARN" -Message "Не удалось удалить временный каталог '$candidate': $($_.Exception.Message)"
        }
    }
}

Write-NexCoreLog -Level "INFO" -Message "Запуск установки Modern Cursor Scheme (Windows 11 Fluent)..."

try {
    $cursorDir = "$env:systemroot\Cursors\FluentCursor"
    if (-not (Test-Path -LiteralPath $cursorDir)) {
        New-Item -Path $cursorDir -ItemType Directory -Force | Out-Null
    }

    $script:SessionTempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("NexCore_FluentCursor_{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString("N").Substring(0, 8)))
    New-Item -Path $script:SessionTempDir -ItemType Directory -Force | Out-Null
    $zipPath = Join-Path $script:SessionTempDir "FluentCursor.zip"
    $extractPath = Join-Path $script:SessionTempDir "extract"

    Write-NexCoreLog -Level "INFO" -Message "Скачивание ассетов Fluent Cursor с GitHub..."
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $prevPref = $ProgressPreference
    $ProgressPreference = "SilentlyContinue"
    try {
        Invoke-WebRequest -Uri "https://github.com/tony-sung/FluentCursor-Win11/archive/refs/heads/main.zip" -OutFile $zipPath -UseBasicParsing -TimeoutSec 20
    } finally {
        $ProgressPreference = $prevPref
    }

    Write-NexCoreLog -Level "INFO" -Message "Распаковка курсоров..."
    Expand-Archive -Path $zipPath -DestinationPath $extractPath -Force

    $sourceCursors = Join-Path $extractPath "FluentCursor-Win11-main\DarkCursors"
    if (-not (Test-Path -LiteralPath $sourceCursors)) {
        throw "Каталог DarkCursors не найден в скачанном архиве."
    }
    Copy-Item -Path (Join-Path $sourceCursors "*") -Destination $cursorDir -Force -Recurse

    Write-NexCoreLog -Level "INFO" -Message "Применение новой схемы курсора в реестр..."
    $regPath = "HKCU:\Control Panel\Cursors"
    Remove-ItemProperty -Path $regPath -Name "CursorBaseSize" -ErrorAction SilentlyContinue

    $scheme = @{
        "Arrow"       = "arrow.cur"
        "Help"        = "help.cur"
        "AppStarting" = "appstarting.ani"
        "Wait"        = "wait.ani"
        "Crosshair"   = "crosshair.cur"
        "IBeam"       = "ibeam.cur"
        "NWPen"       = "nwpen.cur"
        "No"          = "no.cur"
        "SizeNS"      = "sizens.cur"
        "SizeWE"      = "sizewe.cur"
        "SizeNWSE"    = "sizenwse.cur"
        "SizeNESW"    = "sizenesw.cur"
        "SizeAll"     = "sizeall.cur"
        "UpArrow"     = "uparrow.cur"
        "Hand"        = "hand.cur"
    }

    foreach ($key in $scheme.Keys) {
        $curPath = Join-Path $cursorDir $scheme[$key]
        Set-ItemProperty -Path $regPath -Name $key -Type ExpandString -Value $curPath
    }

    Set-ItemProperty -Path $regPath -Name "(default)" -Type String -Value "Fluent Cursor Dark"
    Set-ItemProperty -Path $regPath -Name "Scheme Source" -Type DWord -Value 2

    if (-not ([System.Management.Automation.PSTypeName]"MouseParams").Type) {
        $csharp = @'
using System.Runtime.InteropServices;
public class MouseParams {
    [DllImport("user32.dll")]
    public static extern bool SystemParametersInfo(uint uiAction, uint uiParam, string pvParam, uint fWinIni);
}
'@
        Add-Type -TypeDefinition $csharp
    }
    [void][MouseParams]::SystemParametersInfo(0x0057, 0, $null, 3)

    $script:Sw.Stop()
    Write-NexCoreLog -Level "SUCCESS" -Message ("Modern Cursor Dark активирован ({0:N1} ms)." -f $script:Sw.Elapsed.TotalMilliseconds)
    exit 0
} catch {
    Write-NexCoreLog -Level "ERROR" -Message "Ошибка установки курсора: $($_.Exception.Message)"
    exit 1
} finally {
    Clear-NexCoreSessionTemp
}
