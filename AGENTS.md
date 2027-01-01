# AGENTS.md — Руководство для ИИ-ассистентов и разработчиков

Этот файл помогает любому новому ИИ-агенту или разработчику быстро понять архитектуру **Win11 Gaming & Latency Optimizer** (`Vektor010/windows-11-gaming-optimizer`), правила внесения изменений и проверки перед релизом — без привязки к конкретному ПК.

---

## 1. Цель проекта

Открытый набор скриптов на чистом **PowerShell 5.1** для максимального облегчения официальной Windows 11 под соревновательные игры и минимальной задержки ввода (`1% Low`, `FrameTotal`, сеть) с обязательным сохранением стабильности системы:
- **Должны оставаться рабочими:** Microsoft Store, Брандмауэр Windows (`EnableFirewall = 1`), Wi-Fi, Bluetooth и античиты (FACEIT, EAC, Vanguard и др.).
- **Безопасность и обратимость:** все системные и сетевые изменения должны поддерживать проверку без записи (`-Mode Audit`, `-DryRun`, `-CheckOnly`), резервное копирование (`backups\`) и откат (`-Mode Rollback`, `-Rollback`).

---

## 2. Структура репозитория

| Файл / папка | Назначение | Безопасная проверка / откат |
| :--- | :--- | :--- |
| `Start-Optimizer.bat` | Интерактивное меню запуска `[0-9, V, S, L]` (UTF-8, RU/EN/Auto) | — |
| `Win11-System-Optimizer.ps1` | Главный системный модуль: питание, USB/NVMe, MSI Mode, планировщик, память, службы, телеметрия, Steam | `-Mode Audit` / `-Mode Rollback` |
| `Win11-Network-Optimizer.ps1` | Оптимизация сетевого адаптера и TCP/IP (`*RSS = 1`, отключение энергосбережения, NetBIOS/LLMNR/WPAD) | Встроенный отчёт / `-Rollback` |
| `Win11-Nvidia-Debloater.ps1` | Чистая установка драйвера NVIDIA через 7-Zip (без телеметрии) + импорт `.nip` | `-CheckOnly` |
| `nvidia-profiles/NV-Global-Gaming.nip` | Глобальный игровой профиль NVIDIA (`FRL Low Latency = 0`, сохранены rBAR и RTX) | Сброс в панели NVIDIA |
| `Win11-Cleaner.ps1` | Очистка `%TEMP%`, кэшей шейдеров DirectX/GPU и логов (предупреждает об открытых играх/Steam/Discord) | `-DryRun` / `-KeepShaders` |
| `Restore-Win11-Animations-Snap.ps1` | Возврат плавных анимаций Windows 11, теней значков и прилипания окон (Snap) (`[V]`) | — |
| `MSI-Afterburner-Moi.ps1` | Установка MSI Afterburner + RTSS с готовым OSD-профилем (`[8]`) | — |
| `Win11-StartAllBack-Config.ps1` | Конфигурация StartAllBack (если установлен) | — |
| `Install_Russian_Windows.bat` | Установка пакета русского языка (`ru-RU`) на EN-сборку Windows (`[9]`) | — |
| `README.md` / `README.ru.md` | Английская (основная) и русская документация (должны быть синхронизированы) | — |

---

## 3. Обязательные правила при доработке

1. **Совместимость с PowerShell 5.1:** не использовать синтаксис, работающий только в PowerShell 7+ (`??`, `?:`, `&&` в командной строке и т.п.). Скрипты должны запускаться на чистой Windows 11 из коробки.
2. **Эталон твиков и брендинг:**
   - При анализе и выборе новых твиков опираться на проверенные разборы (`noverse.dev` / `nohuto`) и официальную документацию Windows.
   - В названиях твиков, профилей и тексте README использовать **только собственные названия этого проекта** (не вставлять чужие названия вроде `Nohuto` или `NV-Minimal`).
3. **Защита от поломки системы и чужих сборок:**
   - Не перезаписывать насильно сторонние схемы питания и параметры `bcdedit` (при обнаружении чужих настроек выводить статус `CONFLICT` и пропускать).
   - Не отключать Брандмауэр Windows, службы Microsoft Store (в меню есть отдельная кнопка `[S]`) и необходимые драйверные зависимости.
   - В `NV-Global-Gaming.nip` не отключать глобально RTX и не ломать `rBAR` / `Ambient Occlusion` там, где они нужны для корректного рендера игр.
   - Перед изменениями не перезаписывать стартовый снимок `backups\backup_initial.json` (он хранит исходное состояние ПК до оптимизации).
4. **Документация и оформление:**
   - Отвечать пользователям простым и понятным языком: объяснять, *что* делает твик, *зачем* он нужен и *что изменится на практике*.
   - Не выдумывать цифры FPS, задержек и результаты тестов.
   - Любые обновления функциональности синхронизировать в `README.md` и `README.ru.md`. Не менять верхние `for-the-badge` бейджи шапки README без явного запроса.

---

## 4. Критические технические решения и ловушки для новых ИИ (НЕ менять вслепую!)

Перед тем как «исправлять» параметры в скриптах, обязательно сверься с первоисточниками ниже. Эти решения уже проверены и выбраны осознанно:

1. **`WaitToKillTimeout`, а НЕ `WaitToKillAppTimeout` (`HKCU:\Control Panel\Desktop`):**
   - По прямому дизассемблированию `win32kfull.sys` (`xxxUpdatePerUserSystemParameters` → `gdwWaitToKillTimeout`), Windows 11 читает именно **`WaitToKillTimeout`**.
   - `WaitToKillAppTimeout` — распространённая ошибка из старых гайдов; менять `WaitToKillTimeout` на `WaitToKillAppTimeout` **запрещено**.
2. **Полное отключение IPv6 для РФ (`DisabledComponents = 255` / `0xFF` + снятие `ms_tcpip6`):**
   - Намеренное требование проекта для пользователей из РФ (защита от утечек DNS, пробивания маршрутов и проблем на домашних провайдерах).
   - Не заменять на `0x20` (`Prefer IPv4`) и не оставлять `ms_tcpip6` включённым.
3. **Игровой профиль NVIDIA (`nvidia-profiles/NV-Global-Gaming.nip`):**
   - `FRL Low Latency = 0` и `Threaded optimization = 0` (снижают лишний сон кадров `LowLatencySleep` в играх с высоким FPS вроде CS2), `Texture filtering - Quality = High performance (20)`, `Anisotropic filtering mode = Application-controlled (0)`.
   - Сохранены `rBAR` и `2048 MB Shader Heap`; **запрещено** отключать глобально RTX-тени или Ambient Occlusion.
4. **Защита стабильности Windows 11 (`25H2` / `26H2`):**
   - `TdrLevel = 3` и `TdrDebugMode = 2` (не ставить `TdrLevel = 0`, иначе при малейшем сбое видеодрайвера ПК зависнет намертво).
   - Отключается задача `\Microsoft\Windows\Flighting\FeatureConfig\GovernedFeatureUsageProcessing` (фикс бага зацикливания `taskhostw.exe` и нагрузки ЦП в простое на 25H2/26H2).
   - Не отключать C-States, не удалять Pagefile и не добавлять спорные BCD-таймерные твики (`disabledynamictick` не перезаписывается на чужих сборках).
5. **Оптимизация Steam без 0-го ядра (`Install-SteamNoCore0Shortcut` / `steam_nocore0.bat`):**
   - `Win11-System-Optimizer.ps1` создаёт `steam_nocore0.bat` и обновляет ярлык Steam на Рабочем столе (с бэкапом), чтобы клиент Steam запускался **без 0-го ядра** (affinity mask без Core 0, чтобы фоновые процессы Steam не мешали игровым потокам и прерываниям на нулевом ядре), а также ставит `NoSteamWebHelper-Reloaded` (`umpdc.dll`) и облегчает `localconfig.vdf`. Не удалять и не ломать эту логику.
6. **Производительность и кэширование (не возвращать медленные циклы):**
   - В `Win11-System-Optimizer.ps1` `Get-PowerAcSetting` кэширует `powercfg.exe /q SCHEME_CURRENT` в один вызов (`$script:PowerAcCache`), а `Win11-Network-Optimizer.ps1` кэширует `Get-NetAdapterAdvancedProperty` и `Win11-StartAllBack-Config.ps1` держит один открытый хэндл реестра на цикл. Не заменять обратно на вызовы процессов на каждый параметр.
7. **Идемпотентность `DWord >= 0x80000000` и отсутствие `Invoke-Expression`:**
   - В `Set-RegVerified` большие беззнаковые `DWord` (например `0xFF191919`) нормализуются к знаковому `Int32` через `[BitConverter]::ToInt32`, иначе повторный запуск всегда считает параметр несовпавшим.
   - Вместо `Invoke-Expression` для P/Invoke используется `Add-Type -Language CSharp` (`PSScriptAnalyzer` `PSAvoidUsingInvokeExpression = 0`).
8. **Сетевой перезапуск, `explorer.exe` и обработка ошибок:**
   - В `Win11-Network-Optimizer.ps1` отключение привязок (`Disable-NetAdapterBinding`, включая `ms_tcpip6`) выполняется **до** `Restart-NetAdapter`, чтобы адаптер сбрасывался один раз вместо двух.
   - В `Win11-StartAllBack-Config.ps1` `Start-Process explorer.exe` вызывается только если Windows сама не перезапустила процесс (иначе открывается лишнее окно Проводника).
   - В `Start-Optimizer.bat` после каждого пункта проверяется `$LASTEXITCODE -ne 0` с паузой, чтобы ошибки не стирались `Clear-Host`.
   - В `Win11-Nvidia-Debloater.ps1` при неверном явном `-DriverPath` скрипт завершается с `throw`, а не уходит в `Read-Host`.

### Где брать первоисточники и для чего проверять
- **Документация и разборы драйверов/ядра:** `https://noverse.dev/docs/win-config/`
- **Исходные скрипты и таблицы реестра:** `https://github.com/nohuto/win-config`
- **Псевдокод системных библиотек Windows (`win32kfull.sys`, `ntoskrnl.exe`, `mmcss.sys`):** `https://github.com/nohuto/pseudocode`
- **Инструмент отслеживания изменений реестра:** `https://github.com/nohuto/regkit`

> **Зачем это нужно:** на эти источники опираемся для проверки реального существования параметров, их типов (`DWord`/`String`/`Binary`) и поведения в ядре Windows 11 `24H2/25H2/26H2`, чтобы отсеивать мифы и не допускать поломок. При этом в публичных текстах и названиях твиков всегда используем **только собственные названия этого проекта**.

---

## 5. Чек-лист перед коммитом и релизом

1. Проверить синтаксис всех изменённых `.ps1`-файлов через `[System.Management.Automation.Language.Parser]::ParseFile(...)` (`0` ошибок) и `Invoke-ScriptAnalyzer -Path . -Recurse -Severity Error` (`0` ошибок).
2. Запустить Pester-тесты (`Invoke-Pester -Path .\tests\Optimizer.Tests.ps1`) — должны пройти `7 / 7`.
3. Прогнать `Win11-System-Optimizer.ps1 -Mode Audit -NoPause`, `Win11-Network-Optimizer.ps1 -DryRun`, `Win11-Cleaner.ps1 -DryRun -NoPause`, `Win11-StartAllBack-Config.ps1 -Mode Audit` и `Win11-Nvidia-Debloater.ps1 -CheckOnly` (`0` ошибок).
4. Проверить локальные ссылки в `README.md` и `README.ru.md`, а также актуальность номеров версий в командах быстрого запуска.
5. После `gh release upload ... --clobber` **обязательно проверить** `gh release view <tag> --json assets` — при временном `HTTP 500` от GitHub API ассет может не прикрепиться.

---

## 6. Готовый промпт для нового ИИ-агента

Скопируйте этот текст в начало нового диалога после клонирования репозитория:

```text
Изучи AGENTS.md, NOHUTO_FULL_AUDIT.md, README.md и README.ru.md в корне этого репозитория (Win11 Gaming & Latency Optimizer).
Обязательно учти раздел 4 из AGENTS.md:
- WaitToKillTimeout вместо WaitToKillAppTimeout (по win32kfull.sys), обязательное полное отключение IPv6 0xFF + ms_tcpip6 для РФ;
- запуск Steam без 0-го ядра через Install-SteamNoCore0Shortcut / steam_nocore0.bat, сохранение RTX/rBAR в NV-Global-Gaming.nip, фикс GovernedFeatureUsageProcessing и защита чужих сборок CONFLICT;
- сохраняй кэширование (powercfg /q SCHEME_CURRENT, свойства сетевого адаптера), нормализацию Int32 для DWord >= 0x80000000, Add-Type вместо Invoke-Expression и порядок Disable-NetAdapterBinding ДО Restart-NetAdapter.
Все факты проверяй по первоисточникам (https://noverse.dev/docs/win-config/, https://github.com/nohuto/win-config, https://github.com/nohuto/pseudocode), но используй только собственные названия проекта.
Перед любыми изменениями и коммитом прогоняй AST-парсер PowerShell 5.1, PSScriptAnalyzer (Severity Error = 0), Pester (tests\Optimizer.Tests.ps1, 7/7), -Mode Audit и -DryRun, а после загрузки релиза проверяй gh release view --json assets.
Проверь git status и последние коммиты, затем скажи, что готов к работе — я дам следующую задачу.
```
