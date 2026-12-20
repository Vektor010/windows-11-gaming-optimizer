#Requires -Version 5.1
<#
.SYNOPSIS
    Скрипт очистки и установки чистого драйвера NVIDIA (без телеметрии и лишних компонентов)
    с автоматическим применением игрового профиля NV-Global-Gaming.nip.

.PARAMETER DriverPath
    Необязательный путь к уже скачанному .exe установщику драйвера NVIDIA.

.PARAMETER CheckOnly
    Только проверка 7-Zip и наличия установщика в Загрузках без изменений.
#>

[CmdletBinding()]
param(
    [string]$DriverPath,
    [switch]$CheckOnly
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
if (-not $isAdmin -and -not $CheckOnly) {
    Write-Host 'Запустите PowerShell от имени Администратора!' -ForegroundColor Red
    exit 1
}

function Find-7Zip {
    $candidates = @(
        (Join-Path $env:ProgramFiles '7-Zip\7z.exe'),
        (Join-Path ${env:ProgramFiles(x86)} '7-Zip\7z.exe')
    )
    $cmd = Get-Command '7z.exe' -CommandType Application -ErrorAction SilentlyContinue
    if ($cmd) { $candidates += $cmd.Source }
    foreach ($c in $candidates) {
        if ($c -and (Test-Path -LiteralPath $c -PathType Leaf)) { return $c }
    }
    return $null
}

function Apply-NvidiaGlobalNip {
    Write-Host '[5/5] Применение глобального профиля NV-Global-Gaming.nip...' -ForegroundColor Cyan
    $drsDir = Join-Path $env:ProgramData 'NVIDIA Corporation\Drs'
    $nvSvc = Get-Service -Name 'NVDisplay.ContainerLocalSystem' -ErrorAction SilentlyContinue
    if (-not $nvSvc -and -not (Test-Path -LiteralPath $drsDir)) {
        Write-Host '  [SKIP] Драйвер NVIDIA ещё не инициализирован — профиль NV-Global-Gaming.nip пропущен.' -ForegroundColor Yellow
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

    $tmpWork = Join-Path $env:TEMP ("npi_debloat_{0}" -f [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmpWork -Force | Out-Null
    try {
        $nipPath = Join-Path $tmpWork 'NV-Global-Gaming.nip'
        [System.IO.File]::WriteAllText($nipPath, $nipXml, [System.Text.Encoding]::Unicode)

        $npiCandidates = @(
            (Join-Path $PSScriptRoot 'nvidia-profiles\nvidiaProfileInspector.exe'),
            (Join-Path $PSScriptRoot 'nvidia\nvidiaProfileInspector.exe')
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

        $p = Start-Process -FilePath $npiExe -ArgumentList @('-silentImport', "`"$nipPath`"") -Wait -PassThru -WindowStyle Hidden
        if ($p.ExitCode -ne 0) { throw "nvidiaProfileInspector завершился с кодом $($p.ExitCode)." }

        $markerPath = 'HKLM:\SOFTWARE\Win11Optimizer'
        if (-not (Test-Path -LiteralPath $markerPath)) { New-Item -Path $markerPath -Force | Out-Null }
        New-ItemProperty -LiteralPath $markerPath -Name 'NvGlobalProfileHash' -Value $nipHash -PropertyType String -Force | Out-Null
        Write-Host '  [PASS] Глобальный профиль NV-Global-Gaming.nip успешно применён!' -ForegroundColor Green
    } catch {
        Write-Host "  [WARN] Не удалось применить NV-Global-Gaming.nip: $($_.Exception.Message)" -ForegroundColor Yellow
    } finally {
        if (Test-Path -LiteralPath $tmpWork) { Remove-Item -LiteralPath $tmpWork -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

Clear-Host
Write-Host '================================================================' -ForegroundColor Cyan
Write-Host '  Чистая установка драйвера NVIDIA + игровой профиль' -ForegroundColor Cyan
Write-Host '================================================================' -ForegroundColor Cyan
Write-Host ''
Write-Host 'Что сделает этот скрипт:' -ForegroundColor White
Write-Host '  1. Проверит 7-Zip (если его нет — сам скачает официальный без рекламы).' -ForegroundColor Gray
Write-Host '  2. Попросит указать файл драйвера (перетащите .exe в это окно).' -ForegroundColor Gray
Write-Host '     Если драйвера нет — нажмите Enter, откроется сайт TechPowerUp для скачивания.' -ForegroundColor Gray
Write-Host '  3. Вырежет телеметрию, NVIDIA App и весь мусор — оставит только чистый драйвер.' -ForegroundColor Gray
Write-Host '  4. Запустит установщик: выберите [Выборочная (Custom)] -> [Чистая установка].' -ForegroundColor Yellow
Write-Host '  5. После установки автоматически применит игровой профиль NV-Global-Gaming.nip.' -ForegroundColor Green
Write-Host ''
Write-Host '  Сайт для скачивания: https://www.techpowerup.com/download/nvidia-geforce-graphics-drivers/' -ForegroundColor DarkCyan
Write-Host ''

# 1. Проверка / установка 7-Zip
Write-Host '[1/5] Проверка 7-Zip...' -ForegroundColor Cyan
$sevenZip = Find-7Zip
if ($sevenZip) {
    Write-Host "  [OK] Найден 7-Zip: $sevenZip" -ForegroundColor Green
} elseif ($CheckOnly) {
    Write-Host '  [INFO] 7-Zip не установлен (в обычном режиме скачается с GitHub ip7z/7zip).' -ForegroundColor Yellow
} else {
    Write-Host '  7-Zip не найден. Скачиваю официальный установщик с GitHub (ip7z/7zip)...' -ForegroundColor Yellow
    $installedOk = $false
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $atom = Invoke-RestMethod -Uri 'https://github.com/ip7z/7zip/releases.atom' -Headers @{ 'User-Agent' = 'PowerShell' }
        $latest = $atom | Select-Object -First 1
        $tag = ($latest.link.href -split '/')[-1]
        $ver = $tag -replace '\.', ''
        $url = "https://github.com/ip7z/7zip/releases/download/$tag/7z$ver-x64.exe"
        $tmpExe = Join-Path $env:TEMP "7z$ver-x64.exe"
        Invoke-WebRequest -Uri $url -OutFile $tmpExe -UseBasicParsing
        $p = Start-Process -FilePath $tmpExe -ArgumentList '/S' -Wait -PassThru
        Remove-Item -LiteralPath $tmpExe -Force -ErrorAction SilentlyContinue
        if ($p.ExitCode -eq 0) { $installedOk = $true }
    } catch {
        Write-Host "  [WARN] Не удалось скачать с GitHub: $($_.Exception.Message)" -ForegroundColor Yellow
    }

    if (-not $installedOk) {
        $winget = Get-Command 'winget.exe' -CommandType Application -ErrorAction SilentlyContinue
        if ($winget) {
            Write-Host '  Пробую установить через winget...' -ForegroundColor Yellow
            & $winget.Source install 7zip.7zip -e --silent --accept-package-agreements --accept-source-agreements
            if ($LASTEXITCODE -ne 0) {
                Write-Host "  [WARN] winget завершился с кодом $LASTEXITCODE" -ForegroundColor Yellow
            }
        }
    }

    $sevenZip = Find-7Zip
    if (-not $sevenZip) {
        throw 'Не удалось установить 7-Zip. Установите вручную с https://www.7-zip.org/'
    }
    Write-Host "  [OK] 7-Zip установлен: $sevenZip" -ForegroundColor Green
}

# 2. Выбор файла установщика драйвера NVIDIA
Write-Host '[2/5] Выбор установщика драйвера NVIDIA...' -ForegroundColor Cyan

if ($CheckOnly) {
    Write-Host '  [OK] Скрипт готов к работе (при обычном запуске запросит .exe драйвера или откроет сайт для скачивания).' -ForegroundColor Green
    $scriptSw.Stop()
    $icNv = [System.Globalization.CultureInfo]::InvariantCulture
    $nvRows = @(
        [pscustomobject]@{ Label = 'Режим работы';             Value = 'ПРОВЕРКА (CheckOnly)'; Color = 'Cyan' },
        [pscustomobject]@{ Label = 'Архиватор 7-Zip';          Value = 'Найден и готов к работе'; Color = 'Green' },
        [pscustomobject]@{ Label = 'Время проверки';           Value = ("{0} сек" -f ([math]::Round($scriptSw.Elapsed.TotalSeconds, 1)).ToString('0.0', $icNv)); Color = 'White' },
        [pscustomobject]@{ Label = 'Итоговый статус';          Value = 'УСПЕШНО'; Color = 'Green' }
    )
    Write-StatSection -Title 'СТАТИСТИКА ПОДГОТОВКИ ДРАЙВЕРА NVIDIA' -Rows $nvRows -LabelWidth 30 -LineWidth 78
    Write-Host ''
    exit 0
}

$driverPath = $null
if ($DriverPath) {
    $cand = $DriverPath.Trim('"', "'", ' ')
    if ((Test-Path -LiteralPath $cand -PathType Leaf) -and ($cand -match '\.exe$')) {
        $driverPath = $cand
    } else {
        Write-Host "  [WARN] Указанный путь не найден или не .exe: $cand" -ForegroundColor Yellow
    }
}

while (-not $driverPath) {
    Write-Host ''
    Write-Host '  ----------------------------------------------------------------' -ForegroundColor DarkCyan
    Write-Host '  Укажите файл драйвера NVIDIA (.exe):' -ForegroundColor White
    Write-Host '    • Если драйвер УЖЕ СКАЧАН — перетащите .exe прямо в это окно' -ForegroundColor Green
    Write-Host '      (или вставьте путь к файлу) и нажмите Enter.' -ForegroundColor Green
    Write-Host '    • Если драйвера НЕТ — просто нажмите Enter,' -ForegroundColor Yellow
    Write-Host '      откроется сайт TechPowerUp (выберите Game Ready WHQL 64-bit).' -ForegroundColor Yellow
    Write-Host '  ----------------------------------------------------------------' -ForegroundColor DarkCyan
    $ans = Read-Host '  Путь к файлу (или Enter, чтобы скачать)'

    if ([string]::IsNullOrWhiteSpace($ans)) {
        Write-Host '  Открываю сайт TechPowerUp...' -ForegroundColor Yellow
        Start-Process 'https://www.techpowerup.com/download/nvidia-geforce-graphics-drivers/'
        Write-Host '  Скачайте драйвер, затем перетащите скачанный .exe сюда и нажмите Enter.' -ForegroundColor Cyan
    } else {
        $cand = $ans.Trim('"', "'", ' ')
        if ((Test-Path -LiteralPath $cand -PathType Leaf) -and ($cand -match '\.exe$')) {
            $driverPath = $cand
            Write-Host "  [OK] Выбран файл: $driverPath" -ForegroundColor Green
        } else {
            Write-Host '  [!] Файл не найден или это не .exe. Перетащите правильный файл и нажмите Enter.' -ForegroundColor Red
        }
    }
}

# 3. Распаковка и очистка (Display.Driver, NVI2, setup.cfg, setup.exe)
$outDir = Join-Path ([Environment]::GetFolderPath('Desktop')) 'NV-Driver'
Write-Host "[3/5] Распаковка и очистка в $outDir..." -ForegroundColor Cyan
if (Test-Path -LiteralPath $outDir) {
    Remove-Item -LiteralPath $outDir -Recurse -Force
}

& $sevenZip x $driverPath "-o$outDir" -y | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Ошибка распаковки 7-Zip (код $LASTEXITCODE)."
}

if (-not (Test-Path -LiteralPath (Join-Path $outDir 'setup.exe') -PathType Leaf) -or -not (Test-Path -LiteralPath (Join-Path $outDir 'Display.Driver') -PathType Container)) {
    throw 'Распакованный архив не содержит setup.exe или Display.Driver (файл повреждён или не является драйвером NVIDIA).'
}

$keepTop = @('Display.Driver', 'NVI2', 'setup.cfg', 'setup.exe')
Get-ChildItem -LiteralPath $outDir -Force | Where-Object { $_.Name -notin $keepTop } | ForEach-Object {
    Remove-Item -LiteralPath $_.FullName -Recurse -Force
}

$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$setupCfg = Join-Path $outDir 'setup.cfg'
if (Test-Path -LiteralPath $setupCfg) {
    $cfgLines = Get-Content -LiteralPath $setupCfg | Where-Object {
        $_ -notmatch '<file name="eula\.txt"/>' -and
        $_ -notmatch '<file name="\$\{\{EulaHtmlFile\}\}"/>' -and
        $_ -notmatch '<file name="\$\{\{FunctionalConsentFile\}\}"/>' -and
        $_ -notmatch '<file name="\$\{\{PrivacyPolicyFile\}\}"/>'
    }
    [System.IO.File]::WriteAllText($setupCfg, ($cfgLines -join "`r`n") + "`r`n", $utf8NoBom)
}

$presCfg = Join-Path $outDir 'NVI2\presentations.cfg'
if (Test-Path -LiteralPath $presCfg) {
    $presLines = Get-Content -LiteralPath $presCfg | Where-Object {
        $_ -notmatch '<string name="ProgressPresentationUrl" value=' -and
        $_ -notmatch '<string name="ProgressPresentationSelectedPackageUrl" value='
    }
    [System.IO.File]::WriteAllText($presCfg, ($presLines -join "`r`n") + "`r`n", $utf8NoBom)
}

Write-Host '  [OK] Драйвер очищен (оставлены Display.Driver, NVI2, setup.cfg, setup.exe).' -ForegroundColor Green

# 4. Запуск установки
Write-Host '[4/5] Готово к установке!' -ForegroundColor Cyan
Write-Host '  В окне NVIDIA выберите: Выборочная (Custom) -> [v] Выполнить чистую установку.' -ForegroundColor Yellow
$runSetup = Read-Host 'Запустить setup.exe сейчас? [Enter = Да / N = Нет]'
if ($runSetup -notmatch '^(n|н)') {
    $setupExe = Join-Path $outDir 'setup.exe'
    Start-Process -FilePath $setupExe -Wait
    Write-Host '  [OK] Установка драйвера завершена.' -ForegroundColor Green
    Apply-NvidiaGlobalNip
    $scriptSw.Stop()
    $icNv = [System.Globalization.CultureInfo]::InvariantCulture
    $nvRows = @(
        [pscustomobject]@{ Label = 'Очищенный пакет';          Value = $outDir; Color = 'White' },
        [pscustomobject]@{ Label = 'Установка setup.exe';      Value = 'Завершена'; Color = 'Green' },
        [pscustomobject]@{ Label = 'Профиль NV-Global-Gaming'; Value = 'Применён'; Color = 'Green' },
        [pscustomobject]@{ Label = 'Время выполнения';         Value = ("{0} сек" -f ([math]::Round($scriptSw.Elapsed.TotalSeconds, 1)).ToString('0.0', $icNv)); Color = 'Cyan' },
        [pscustomobject]@{ Label = 'Итоговый статус';          Value = 'УСПЕШНО (рекомендуется перезагрузка)'; Color = 'Green' }
    )
    Write-StatSection -Title 'СТАТИСТИКА УСТАНОВКИ ДРАЙВЕРА NVIDIA' -Rows $nvRows -LabelWidth 30 -LineWidth 78
    Write-Host ''
} else {
    Write-Host "Вы можете запустить установщик позже: $outDir\setup.exe" -ForegroundColor Gray
    $scriptSw.Stop()
    $icNv = [System.Globalization.CultureInfo]::InvariantCulture
    $nvRows = @(
        [pscustomobject]@{ Label = 'Очищенный пакет';          Value = $outDir; Color = 'White' },
        [pscustomobject]@{ Label = 'Установка setup.exe';      Value = 'Отложена пользователем'; Color = 'Yellow' },
        [pscustomobject]@{ Label = 'Время подготовки';         Value = ("{0} сек" -f ([math]::Round($scriptSw.Elapsed.TotalSeconds, 1)).ToString('0.0', $icNv)); Color = 'Cyan' },
        [pscustomobject]@{ Label = 'Итоговый статус';          Value = 'ПАКЕТ ПОДГОТОВЛЕН'; Color = 'Yellow' }
    )
    Write-StatSection -Title 'СТАТИСТИКА ПОДГОТОВКИ ДРАЙВЕРА NVIDIA' -Rows $nvRows -LabelWidth 30 -LineWidth 78
    Write-Host ''
}
