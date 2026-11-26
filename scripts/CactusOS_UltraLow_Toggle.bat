@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion
cd /d "%~dp0"

:: ==============================================================================
:: CactusOS Ultra-Low Services & Processes Toggle (Выключить / Включить обратно)
:: Режим максимальной экономии процессов/служб для чистого гейминга (Ethernet)
:: ==============================================================================

set "BACKUP_DIR=%~dp0_backup_cactus"
set "REG_SVC=HKLM\SYSTEM\CurrentControlSet\Services"

set "CORE_SERVICES=Appinfo AppReadiness AppXSvc camsvc CaptureService cbdhsvc ClipSVC Dhcp DispBrokerDesktopSvc EventLog FontCache FrameServer FrameServerMonitor Hidserv LicenseManager mpsdrv mpssvc msisadrv NcbService Netman Netprofm NetSetupSvc NlaSvc NPSMSvc nsi PlugPlay sppsvc tzautoupdate UdkUserSvc W32Time WpnUserService"
set "USER_BASES=CaptureService cbdhsvc NPSMSvc UdkUserSvc WpnUserService"
set "DRV_SERVICES=NVDisplay.ContainerLocalSystem NvContainerLocalSystem ipfsvc esif_svc"

if /i "%~1"=="--status" goto :STATUS

:: 1. Проверка прав Администратора
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [UAC] Требуются права Администратора. Перезапуск...
    powershell -NoProfile -Command "Start-Process -FilePath 'cmd.exe' -ArgumentList '/c \"\"%~f0\"\"' -Verb RunAs"
    exit /b
)

:MENU
cls
echo ============================================================================
echo   CACTUSOS ULTRA-LOW TOGGLE  ^|  Экстремальное снижение служб и процессов
echo ============================================================================
echo.
echo   ВНИМАНИЕ: Предназначено ТОЛЬКО для проводного Ethernet и обычного аудио.
echo   Ломает: Microsoft Store, Wi-Fi, Bluetooth, историю буфера, Брандмауэр,
echo   веб-камеры, микрофоны в UWP, Ножницы/Paint/Блокнот, авто-определение новых
echo   USB-устройств (PlugPlay) и активацию Windows (если не активирована заранее).
echo.
echo   Папка бэкапа для отката: "%BACKUP_DIR%"
echo.
echo   [1] ВЫКЛЮЧИТЬ службы и твики (создаст бэкап и применит режим CactusOS)
echo   [2] ВКЛЮЧИТЬ всё обратно (полный откат реестра из бэкапа и .old файлов)
echo   [3] ПРОВЕРИТЬ текущий статус (службы, бэкап, сеть DHCP/Static)
echo   [0] Выход
echo.
echo ============================================================================
set "CHOICE="
set /p "CHOICE=Выберите действие [1, 2, 3, 0]: "

if "%CHOICE%"=="1" goto :APPLY
if "%CHOICE%"=="2" goto :REVERT
if "%CHOICE%"=="3" goto :STATUS
if "%CHOICE%"=="0" exit /b 0
goto :MENU

:: ==============================================================================
:: [1] ПРИМЕНЕНИЕ (ВЫКЛЮЧИТЬ СЛУЖБЫ + ОПЦИИ)
:: ==============================================================================
:APPLY
cls
echo === ОБЯЗАТЕЛЬНЫЙ ЧЕК-ЛИСТ ПЕРЕД ПРИМЕНЕНИЕМ ===
echo.
echo   Убедитесь, что вы УЖЕ сделали ДО запуска:
echo     [1] Установили ВСЕ драйверы ^(чипсет, видеокарта, LAN, звук^) + перезагрузились
echo     [2] Установили ВСЕ нужные программы ^(браузер, Steam, лаунчеры, игры^)
echo     [3] Активировали Windows ^(потом служба sppsvc будет выключена!^)
echo     [4] Подключили всю USB-периферию и выставили герцовку монитора
echo     [5] Прописали статический IP на Ethernet ^(иначе при выкл. Dhcp пропадет сеть!^)
echo.
set "PRE_OK="
set /p "PRE_OK=Все 5 пунктов выше выполнены? Продолжить? [Y/N]: "
if /i not "!PRE_OK!"=="Y" (
    echo Отмена. Сначала выполните подготовку и возвращайтесь.
    pause
    goto :MENU
)
echo.

:: Проверка DHCP на активном Ethernet перед отключением службы Dhcp
set "HAS_DHCP=0"
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "$a = Get-NetIPInterface -AddressFamily IPv4 -ConnectionState Connected -ErrorAction SilentlyContinue | Where-Object { $_.InterfaceAlias -notmatch 'Loopback' -and $_.Dhcp -eq 'Enabled' }; if ($a) { 'DHCP_ON' }"`) do (
    if "%%A"=="DHCP_ON" set "HAS_DHCP=1"
)

if "!HAS_DHCP!"=="1" (
    echo [КРИТИЧЕСКОЕ ПРЕДУПРЕЖДЕНИЕ!]
    echo На вашем активном подключении сейчас включен DHCP!
    echo Если отключить службу Dhcp БЕЗ настройки статического IP в ncpa.cpl,
    echo после перезагрузки ПРОПАДЕТ ИНТЕРНЕТ!
    echo.
    set "GO_DHCP="
    set /p "GO_DHCP=Вы уверены, что настроили статический IP или хотите продолжить? [Y/N]: "
    if /i not "!GO_DHCP!"=="Y" (
        echo Отмена. Сначала пропишите статический IP в ncpa.cpl ^(ipconfig /all^).
        pause
        goto :MENU
    )
)

set "DO_SHELL=N"
set /p "DO_SHELL=Отключить также StartMenuExperienceHost, ShellExperienceHost и ShellHost.exe ^(ломает ЛКМ по Пуску^)? [Y/N]: "

set "DO_DRV=N"
set /p "DO_DRV=Отключить доп. службы драйверов ^(NVIDIA Display/LocalSystem Container, AMD Crash Defender, Intel DPTF^)? [Y/N]: "

echo.
echo [Шаг 1/4] Создание резервной копии оригинальных настроек реестра...
if not exist "%BACKUP_DIR%" mkdir "%BACKUP_DIR%"

if exist "%BACKUP_DIR%\_INITIALIZED.flag" (
    echo [INFO] Первичный бэкап уже существует — оригинальные значения не перезаписываются.
) else (
    for %%S in (%CORE_SERVICES% CryptSvc Dnscache %DRV_SERVICES%) do (
        reg query "%REG_SVC%\%%S" >nul 2>&1
        if !errorlevel! equ 0 (
            reg export "%REG_SVC%\%%S" "%BACKUP_DIR%\%%S.reg" /y >nul 2>&1
        )
    )
    reg query "%REG_SVC%\AMD Crash Defender Service" >nul 2>&1
    if !errorlevel! equ 0 (
        reg export "%REG_SVC%\AMD Crash Defender Service" "%BACKUP_DIR%\AMD_Crash_Defender.reg" /y >nul 2>&1
    )
    for %%B in (%USER_BASES%) do (
        for /f "delims=" %%K in ('reg query "%REG_SVC%" /k /f "%%B_" 2^>nul ^| findstr /i "HKEY_"') do (
            for %%N in ("%%K") do (
                reg export "%%K" "%BACKUP_DIR%\%%~nxN.reg" /y >nul 2>&1
            )
        )
    )
    echo Backup created %DATE% %TIME% > "%BACKUP_DIR%\_INITIALIZED.flag"
    echo [OK] Бэкап сохранён в "%BACKUP_DIR%".
)

echo.
echo [Шаг 2/4] Удаление nsi из зависимостей Dnscache и консолидация Dnscache + CryptSvc...
reg add "%REG_SVC%\Dnscache" /v DependOnService /t REG_MULTI_SZ /d "Afd" /f >nul
if !errorlevel! equ 0 (echo [OK] Dnscache DependOnService = Afd) else (echo [FAIL] Не удалось изменить DependOnService у Dnscache)

reg add "%REG_SVC%\CryptSvc" /v Type /t REG_DWORD /d 0x20 /f >nul
if !errorlevel! equ 0 (echo [OK] CryptSvc Type = 0x20) else (echo [FAIL] Не удалось изменить Type у CryptSvc)

reg add "%REG_SVC%\Dnscache" /v Type /t REG_DWORD /d 0x20 /f >nul
if !errorlevel! equ 0 (echo [OK] Dnscache Type = 0x20) else (echo [FAIL] Не удалось изменить Type у Dnscache)

echo.
echo [Шаг 3/4] Отключение ненужных служб ^(Start = 4^)...
set /a CNT_OK=0
set /a CNT_SKIP=0

for %%S in (%CORE_SERVICES%) do (
    reg query "%REG_SVC%\%%S" >nul 2>&1
    if !errorlevel! equ 0 (
        reg add "%REG_SVC%\%%S" /v Start /t REG_DWORD /d 4 /f >nul 2>&1
        if !errorlevel! equ 0 (
            set /a CNT_OK+=1
        ) else (
            echo [WARN] Ошибка прав при изменении %%S ^(проверьте защищённость службы^)
        )
    ) else (
        set /a CNT_SKIP+=1
    )
)

:: Пользовательские службы вида ServiceName_xxxxx
for %%B in (%USER_BASES%) do (
    for /f "delims=" %%K in ('reg query "%REG_SVC%" /k /f "%%B_" 2^>nul ^| findstr /i "HKEY_"') do (
        reg add "%%K" /v Start /t REG_DWORD /d 4 /f >nul 2>&1
        if !errorlevel! equ 0 set /a CNT_OK+=1
    )
)

if /i "%DO_DRV%"=="Y" (
    for %%D in (%DRV_SERVICES%) do (
        reg query "%REG_SVC%\%%D" >nul 2>&1
        if !errorlevel! equ 0 (
            reg add "%REG_SVC%\%%D" /v Start /t REG_DWORD /d 4 /f >nul 2>&1
            if !errorlevel! equ 0 (
                echo [OK] Отключена служба драйвера: %%D
                set /a CNT_OK+=1
            )
        )
    )
    reg query "%REG_SVC%\AMD Crash Defender Service" >nul 2>&1
    if !errorlevel! equ 0 (
        reg add "%REG_SVC%\AMD Crash Defender Service" /v Start /t REG_DWORD /d 4 /f >nul 2>&1
        if !errorlevel! equ 0 (
            echo [OK] Отключена служба драйвера: AMD Crash Defender Service
            set /a CNT_OK+=1
        )
    )
)

echo [INFO] Отключено ключей служб: !CNT_OK!, отсутствовало в системе: !CNT_SKIP!.

echo.
echo [Шаг 4/4] Оболочка Windows ^(SystemApps / System32^)...
if /i "%DO_SHELL%"=="Y" (
    call :RENAME_HOST "C:\Windows\SystemApps\Microsoft.Windows.StartMenuExperienceHost_cw5n1h2txyewy\StartMenuExperienceHost.exe" "StartMenuExperienceHost.exe"
    call :RENAME_HOST "C:\Windows\SystemApps\ShellExperienceHost_cw5n1h2txyewy\ShellExperienceHost.exe" "ShellExperienceHost.exe"
    call :RENAME_HOST "C:\Windows\System32\ShellHost.exe" "ShellHost.exe"
) else (
    echo [SKIP] Переименование процессов оболочки пропущено по выбору пользователя.
)

echo.
echo ============================================================================
echo [ГОТОВО] Режим CactusOS Ultra-Low применен. ПЕРЕЗАГРУЗИТЕ ПК для эффекта!
echo Для полного отката в любой момент запустите этот скрипт и выберите [2].
echo ============================================================================
pause
goto :MENU

:: ==============================================================================
:: [2] ПОЛНЫЙ ОТКАТ (ВКЛЮЧИТЬ ВСЁ ОБРАТНО)
:: ==============================================================================
:REVERT
cls
echo === ПОЛНЫЙ ОТКАТ И ВОССТАНОВЛЕНИЕ СЛУЖБ ===
echo.

if not exist "%BACKUP_DIR%\*.reg" (
    echo [ВНИМАНИЕ] Папка бэкапа "%BACKUP_DIR%" не найдена или пуста!
    echo Без первичного .reg бэкапа невозможно точно узнать, какие службы были Auto ^(2^),
    echo а какие Manual ^(3^). Проверьте, не удаляли ли вы папку _backup_cactus.
    pause
    goto :MENU
)

set /a RESTORED=0
for %%F in ("%BACKUP_DIR%\*.reg") do (
    reg import "%%F" >nul 2>&1
    if !errorlevel! equ 0 (
        set /a RESTORED+=1
    ) else (
        echo [WARN] Не удалось полностью импортировать %%~nxF ^(часть параметров защищена системой^)
    )
)
echo [OK] Импортировано резервных файлов реестра: !RESTORED!.

echo.
echo Восстановление переименованных файлов оболочки ^(.old -^> .exe^)...
call :RESTORE_HOST "C:\Windows\SystemApps\Microsoft.Windows.StartMenuExperienceHost_cw5n1h2txyewy\StartMenuExperienceHost.exe"
call :RESTORE_HOST "C:\Windows\SystemApps\ShellExperienceHost_cw5n1h2txyewy\ShellExperienceHost.exe"
call :RESTORE_HOST "C:\Windows\System32\ShellHost.exe"

echo.
echo ============================================================================
echo [ГОТОВО] Откат выполнен! ОБЯЗАТЕЛЬНО ПЕРЕЗАГРУЗИТЕ ПК, чтобы службы запустились.
echo ============================================================================
pause
goto :MENU

:: ==============================================================================
:: [3] СТАТУС
:: ==============================================================================
:STATUS
if /i not "%~1"=="--status" cls
echo === ТЕКУЩЕЕ СОСТОЯНИЕ СИСТЕМЫ ===
echo.
if exist "%BACKUP_DIR%\_INITIALIZED.flag" (
    echo [Бэкап] Найден в "%BACKUP_DIR%"
) else (
    echo [Бэкап] НЕ СОЗДАН ^(изменения еще не применялись этим скриптом^)
)
echo.
echo --- Ключевые параметры ^(Start: 2=Auto, 3=Manual, 4=Disabled^) ---
for %%S in (Dnscache CryptSvc nsi Dhcp EventLog PlugPlay mpssvc sppsvc FontCache NVDisplay.ContainerLocalSystem) do (
    for /f "tokens=3" %%V in ('reg query "%REG_SVC%\%%S" /v Start 2^>nul ^| findstr /i /r "\<Start\>"') do (
        echo   %%S : Start=%%V
    )
)
for /f "tokens=2*" %%A in ('reg query "%REG_SVC%\Dnscache" /v DependOnService 2^>nul ^| findstr /i "DependOnService"') do (
    echo   Dnscache DependOnService : %%B
)
for /f "tokens=3" %%V in ('reg query "%REG_SVC%\Dnscache" /v Type 2^>nul ^| findstr /i "Type"') do (
    echo   Dnscache Type : %%V ^(0x20 = объединен с CryptSvc^)
)
for /f "tokens=3" %%V in ('reg query "%REG_SVC%\CryptSvc" /v Type 2^>nul ^| findstr /i "Type"') do (
    echo   CryptSvc Type : %%V
)
echo.
echo --- Файлы оболочки ---
for %%P in (
    "C:\Windows\SystemApps\Microsoft.Windows.StartMenuExperienceHost_cw5n1h2txyewy\StartMenuExperienceHost.exe"
    "C:\Windows\SystemApps\ShellExperienceHost_cw5n1h2txyewy\ShellExperienceHost.exe"
    "C:\Windows\System32\ShellHost.exe"
) do (
    if exist "%%~P.old" (
        echo   [ОТКЛЮЧЕН .old] %%~nxP
    ) else if exist %%P (
        echo   [АКТИВЕН .exe]  %%~nxP
    ) else (
        echo   [ОТСУТСТВУЕТ]   %%~nxP
    )
)
echo.
if /i "%~1"=="--status" exit /b 0
pause
goto :MENU

:: ==============================================================================
:: ВСПОМОГАТЕЛЬНЫЕ ПОДПРОГРАММЫ
:: ==============================================================================
:RENAME_HOST
set "TARGET_EXE=%~1"
set "PROC_NAME=%~2"
if exist "%TARGET_EXE%.old" (
    echo [INFO] %PROC_NAME% уже переименован в .old
    exit /b 0
)
if not exist "%TARGET_EXE%" (
    echo [SKIP] Не найден: %TARGET_EXE%
    exit /b 0
)
takeown /f "%TARGET_EXE%" /a >nul 2>&1
icacls "%TARGET_EXE%" /grant "*S-1-5-32-544":F >nul 2>&1
taskkill /f /im "%PROC_NAME%" >nul 2>&1
ren "%TARGET_EXE%" "%PROC_NAME%.old" >nul 2>&1
if exist "%TARGET_EXE%.old" (
    echo [OK] Переименован: %PROC_NAME% -^> %PROC_NAME%.old
) else (
    echo [WARN] Не удалось переименовать %PROC_NAME% ^(возможно защищен PPL/TrustedInstaller^).
)
exit /b 0

:RESTORE_HOST
set "ORIG_EXE=%~1"
set "OLD_EXE=%~1.old"
for %%X in ("%ORIG_EXE%") do set "BASE_NAME=%%~nxX"
if exist "%OLD_EXE%" (
    takeown /f "%OLD_EXE%" /a >nul 2>&1
    icacls "%OLD_EXE%" /grant "*S-1-5-32-544":F >nul 2>&1
    ren "%OLD_EXE%" "%BASE_NAME%" >nul 2>&1
    if exist "%ORIG_EXE%" (
        echo [OK] Восстановлен: %BASE_NAME%.old -^> %BASE_NAME%
    ) else (
        echo [WARN] Не удалось переименовать обратно %OLD_EXE%
    )
) else (
    echo [SKIP] Не требует отката: %BASE_NAME%
)
exit /b 0
