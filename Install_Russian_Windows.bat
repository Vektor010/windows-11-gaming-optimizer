@echo off
chcp 65001 >nul
title Установка русского языка (без лишнего хлама Store/Xbox)

set "SCRIPT_PATH=%~f0"

:: Проверка прав администратора и автоматический перезапуск от имени администратора
net session >nul 2>&1
if errorlevel 1 (
    echo Запрос прав администратора...
    powershell -NoProfile -Command "Start-Process -FilePath $env:SCRIPT_PATH -Verb RunAs"
    exit /b
)

:: Запуск встроенного PowerShell-скрипта
powershell -NoProfile -ExecutionPolicy Bypass -Command "$raw = Get-Content -LiteralPath $env:SCRIPT_PATH -Raw -Encoding UTF8; $marker = '###POWERSHELL_START###'; $idx = $raw.LastIndexOf($marker); if ($idx -lt 0) { throw 'Marker not found' }; $code = $raw.Substring($idx + $marker.Length); Invoke-Expression $code"
echo.
pause
exit /b

###POWERSHELL_START###
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  Чистая установка русского языка (без Xbox и Store в фоне)" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host ""

# 1. Проверка интернета
Write-Host "[1/5] Проверка подключения к интернету..." -ForegroundColor Yellow
try {
    $null = Invoke-WebRequest -Uri "https://storeedgefd.dsx.mp.microsoft.com/v9.0/products/9NMJCX77QKPX?market=US&locale=en-us&deviceFamily=Windows.Desktop" -UseBasicParsing -TimeoutSec 15 -ErrorAction Stop
    Write-Host "  Интернет доступен." -ForegroundColor Green
}
catch {
    Write-Host "  ОШИБКА: Нет подключения к интернету или сервер Microsoft недоступен." -ForegroundColor Red
    Write-Host "  Подключите интернет и запустите скрипт ещё раз." -ForegroundColor Red
    return
}

# 2. Временное включение служб, нужных только на момент установки пакета
Write-Host "`n[2/5] Временное включение служб установки пакетов..." -ForegroundColor Yellow
$tempServices = @('AppXSvc', 'ClipSVC', 'InstallService', 'LicenseManager', 'StateRepository')
foreach ($svc in $tempServices) {
    if (Get-Service $svc -ErrorAction SilentlyContinue) {
        & sc.exe config $svc start= demand 2>&1 | Out-Null
        & sc.exe start $svc 2>&1 | Out-Null
    }
}
Write-Host "  Службы временно запущены." -ForegroundColor Green

# 3. Установка русского языкового пакета (без установки Microsoft Store и Xbox)
Write-Host "`n[3/5] Установка русского языкового пакета..." -ForegroundColor Yellow
$fullPackInstalled = $false

# На обычной Windows 11 ставится полноценный системный языковой пакет
if (Get-Command Install-Language -ErrorAction SilentlyContinue) {
    try {
        $null = Get-InstalledLanguage -ErrorAction Stop
        Write-Host "  Устанавливаем полный языковой пакет (Install-Language ru-RU)..." -ForegroundColor Cyan
        Install-Language -Language ru-RU -CopyToSettings -ErrorAction Stop
        $fullPackInstalled = $true
        Write-Host "  Полный языковой пакет ru-RU установлен!" -ForegroundColor Green
    }
    catch {
        Write-Host "  Сборка без стандартного Install-Language — ставим Language Experience Pack напрямую." -ForegroundColor Gray
    }
}

if (-not $fullPackInstalled) {
    $lxpPkg = Get-AppxPackage -Name "Microsoft.LanguageExperiencePackru-RU" -ErrorAction SilentlyContinue
    $cactusLinksScript = "C:\Windows\Setup\Get-MSStoreDownloadLinks.ps1"
    $downloadDir = "C:\Windows\Setup\DownloadedPackages"

    if ($lxpPkg) {
        Write-Host "  Русский Language Experience Pack уже установлен ($($lxpPkg.Version))." -ForegroundColor Green
    }
    elseif (Test-Path $cactusLinksScript) {
        New-Item -ItemType Directory -Path $downloadDir -Force | Out-Null
        $osBuild = [System.Environment]::OSVersion.Version.Build
        Write-Host "  Поиск русского Language Experience Pack для сборки $osBuild..." -ForegroundColor Cyan
        $links = & $cactusLinksScript -ProductId "9NMJCX77QKPX" -Architecture x64

        $candidates = foreach ($item in $links) {
            if ($item.FileName -match '^Microsoft\.LanguageExperiencePackru-RU_(\d+\.\d+\.\d+\.\d+)_.*\.appx$') {
                $ver = [version]$Matches[1]
                if ($ver.Major -ge 17000 -and $ver.Major -lt 45000) {
                    [PSCustomObject]@{ Version = $ver; FileName = $item.FileName; Url = $item.Url }
                }
            }
        }

        $selected = $candidates | Where-Object { $_.Version.Major -le $osBuild } | Sort-Object Version -Descending | Select-Object -First 1
        if (-not $selected) {
            $selected = $candidates | Sort-Object Version -Descending | Select-Object -First 1
        }

        if ($selected) {
            $lxpPath = Join-Path $downloadDir ("Microsoft.LanguageExperiencePackru-RU_{0}_neutral__8wekyb3d8bbwe.appx" -f $selected.Version)
            Write-Host "  -> Скачивание LXP версии $($selected.Version)..." -ForegroundColor Gray
            & curl.exe --location --fail --retry 3 --retry-delay 2 --output $lxpPath $selected.Url
            if ($LASTEXITCODE -eq 0 -and (Test-Path $lxpPath)) {
                Add-AppxPackage -Path $lxpPath -ErrorAction Continue
                $lxpPkg = Get-AppxPackage -Name "Microsoft.LanguageExperiencePackru-RU" -ErrorAction SilentlyContinue
                if ($lxpPkg) {
                    Write-Host "  Русский Language Experience Pack установлен ($($lxpPkg.Version))!" -ForegroundColor Green
                }
            }
            else {
                Write-Host "  ОШИБКА скачивания русского LXP." -ForegroundColor Red
            }
        }
        else {
            Write-Host "  ОШИБКА: Не удалось найти ссылки на русский LXP." -ForegroundColor Red
        }
    }
    else {
        Write-Host "  Скрипт CactusOS не найден. Запускаем wsreset -i для установки Store..." -ForegroundColor Yellow
        Start-Process -FilePath "wsreset.exe" -ArgumentList "-i" -NoNewWindow -Wait -ErrorAction SilentlyContinue
    }
}

# 4. Настройка русского языка и региона для Windows и программ
Write-Host "`n[4/5] Настройка языка, региона и раскладок..." -ForegroundColor Yellow
$langList = New-WinUserLanguageList -Language "ru-RU"
$langList.Add("en-US")
Set-WinUserLanguageList -LanguageList $langList -Force

Set-WinUILanguageOverride -Language "ru-RU"
Set-Culture -CultureInfo "ru-RU"
Set-WinHomeLocation -GeoId 203
Set-WinSystemLocale -SystemLocale "ru-RU"

if (Get-Command Copy-UserInternationalSettingsToSystem -ErrorAction SilentlyContinue) {
    Copy-UserInternationalSettingsToSystem -WelcomeScreen $true -NewUser $true -ErrorAction SilentlyContinue
}

# Регистрация папки скриншотов Windows (Win + PrtScn)
$screenshotsDir = Join-Path $env:USERPROFILE "Pictures\Screenshots"
New-Item -ItemType Directory -Path $screenshotsDir -Force | Out-Null
$screenshotsGuid = "{B7BEDE81-DF94-4682-A7D8-57A52620B86F}"
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders" /v $screenshotsGuid /t REG_EXPAND_SZ /d "%USERPROFILE%\Pictures\Screenshots" /f 2>&1 | Out-Null
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders" /v $screenshotsGuid /t REG_SZ /d $screenshotsDir /f 2>&1 | Out-Null

# Сетевые настройки для игр (без вредных твиков)
Set-NetOffloadGlobalSetting -PacketCoalescingFilter Disabled -ErrorAction SilentlyContinue
Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' } | ForEach-Object {
    Disable-NetAdapterBinding -Name $_.Name -ComponentID ms_tcpip6 -ErrorAction SilentlyContinue
    Set-NetAdapterAdvancedProperty -Name $_.Name -DisplayName "Green Ethernet" -DisplayValue "Disabled" -ErrorAction SilentlyContinue
    Set-NetAdapterAdvancedProperty -Name $_.Name -DisplayName "Energy-Efficient Ethernet" -DisplayValue "Disabled" -ErrorAction SilentlyContinue
}

Write-Host "  Язык, регион, скриншоты и сеть настроены (ru-RU, Russia, IPv6/EEE/Coalescing Off)." -ForegroundColor Green

# 5. Отключение обратно всех лишних служб (Store / Update / Xbox / EdgeUpdate)
Write-Host "`n[5/5] Отключение обратно служб Store, обновлений и Xbox..." -ForegroundColor Yellow
foreach ($svc in @('InstallService', 'DoSvc', 'UsoSvc', 'XboxService', 'GameInputRedistService', 'XblAuthManager', 'GamingServices', 'GamingServicesNet')) {
    if (Get-Service $svc -ErrorAction SilentlyContinue) {
        Stop-Service $svc -Force -ErrorAction SilentlyContinue
        & sc.exe config $svc start= disabled 2>&1 | Out-Null
    }
}
foreach ($svc in @('wuauserv', 'BITS', 'wlidsvc', 'TokenBroker', 'LicenseManager', 'NgcSvc', 'NgcCtnrSvc')) {
    if (Get-Service $svc -ErrorAction SilentlyContinue) {
        Stop-Service $svc -Force -ErrorAction SilentlyContinue
        & sc.exe config $svc start= demand 2>&1 | Out-Null
    }
}

Unregister-ScheduledTask -TaskName "MicrosoftEdgeUpdateTaskMachineCore*" -Confirm:$false -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName "MicrosoftEdgeUpdateTaskMachineUA*" -Confirm:$false -ErrorAction SilentlyContinue

Write-Host "  Все фоновые службы Store/Xbox отключены обратно." -ForegroundColor Green

Write-Host "`n==========================================================" -ForegroundColor Cyan
Write-Host "  Готово! Перезагрузите ПК для применения всех настроек." -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

$ans = Read-Host "Перезагрузить компьютер прямо сейчас? (Y/N)"
if ($ans -match '^(y|yes|д|да)$') {
    Restart-Computer -Force
}
