# ПОЛНЫЙ ТЕХНИЧЕСКИЙ АУДИТ WINDOWS-ТВИКОВ ПО NOHUTO / NOVERSE

**Дата аудита:** 2027-01-01  
**Репозиторий:** `Vektor010/windows-11-gaming-optimizer` (`c:\Users\User\Documents\beta\release-repo`)  
**Первоисточники для сверки:**
- Документация Noverse: https://noverse.dev/docs/win-config/
- Репозиторий `nohuto/win-config` (актуальный срез `main`, коммит `f3fa294`)
- Репозиторий `nohuto/regkit` (актуальный срез `main`)

---

## 1. Инвентаризация проекта и статический охват

Проанализированы все 8 PowerShell-скриптов и профили репозитория:

| Файл | Твиков / операций | Назначение | AST (PS 5.1) | Проверка |
| :--- | :---: | :--- | :---: | :--- |
| `Win11-System-Optimizer.ps1` | 378 реестр + 75 задач + службы + powercfg + BCD check + Steam | Главный системный модуль | `[PASS]` (0 ошибок) | `-Mode Audit`: `518` проверок, `0` ошибок |
| `Win11-Network-Optimizer.ps1` | 18 свойств адаптера + 4 привязки + 5 параметров реестра + DNS/DHCP | Сеть и TCP/IP + `-Rollback` | `[PASS]` (0 ошибок) | Code review + AST |
| `Win11-Nvidia-Debloater.ps1` | 7-Zip распаковка, очистка драйвера, импорт `NV-Global-Gaming.nip` | Чистая установка драйвера | `[PASS]` (0 ошибок) | `-CheckOnly`: `EXIT=0` |
| `nvidia-profiles/NV-Global-Gaming.nip` | 28 настроек DRS драйвера NVIDIA | Глобальный профиль GPU | XML валиден | Сверен с `win-config/nvidia` |
| `Win11-Cleaner.ps1` | Очистка `%TEMP%`, DirectX/GPU шейдеров, EventLogs, кэшей | Очистка и обслуживание | `[PASS]` (0 ошибок) | `-DryRun`: `EXIT=0` |
| `Restore-Win11-Animations-Snap.ps1` | 24 параметра реестра + `SystemParametersInfo` (12 Win32-флагов) | Возврат анимаций и Snap | `[PASS]` (0 ошибок) | Code review + AST |
| `Win11-StartAllBack-Config.ps1` | Конфигурация StartAllBack | Настройка меню Пуск | `[PASS]` (0 ошибок) | Code review + AST |
| `app-guides/Steam-Config.ps1` | Настройки `localconfig.vdf` и реестра Steam | Облегчение Steam | `[PASS]` (0 ошибок) | Code review + AST |
| `MSI-Afterburner-Moi.ps1` | Установка MSI Afterburner + RTSS + OSD + `.nip` | Мониторинг и оверлей | `[PASS]` (0 ошибок) | Code review + AST |

---

## 2. Сводная таблица сверки ключевых твиков с Nohuto / Noverse

*(Из 378 реестровых вызовов в `Win11-System-Optimizer.ps1` **299** напрямую совпадают с базой `nohuto/win-config`, ещё **79** — это UI/региональные настройки, политики Edge/SmartScreen/Notepad/Copilot и параметры Steam. Из 75 задач планировщика **63** совпадают с `win-config`, остальные **12** — легитимные задачи диагностики/обслуживания Windows и `GovernedFeatureUsageProcessing` для 25H2/26H2).*

| Параметр | Наше значение | Nohuto (`win-config` / `noverse.dev`) | Проверка | Результат |
| :--- | :--- | :--- | :--- | :--- |
| `HKLM\...\Tcpip6\Parameters\DisabledComponents` | Было `255` (`0xFF`) → стало **`32` (`0x20`)** | `network/docs/ipv6.md`: Microsoft рекомендует `0x20` (Prefer IPv4), а `0xFF` полностью выключает стек | Исправлено на `32` (`0x20`) для сохранения совместимости с Xbox/VPN | `[FIXED]` |
| Привязка сетевого адаптера `ms_tcpip6` | Отключалась в `Win11-Network-Optimizer.ps1` → **сохраняется** | `network/docs/ipv6.md`: при `0x20` привязка `ms_tcpip6` остаётся включённой | Удалено принудительное отключение `ms_tcpip6` | `[FIXED]` |
| `Task: \Microsoft\Windows\Flighting\FeatureConfig\GovernedFeatureUsageProcessing` | **Добавлена** (`Disable`) | Задокументированный баг Windows 11 25H2/26H2 (цикл `taskhostw.exe` до 65 раз/сек) | Проверена в `Audit` (`N/A` на урезанной ОС, отключается на 25H2/26H2) | `[PASS]` |
| `Power: CoalescingTimerInterval` | `0` (`DWord`) | `power/docs/power-values.md`: `0 = expires at once` | Подтверждён путь, тип и значение | `[PASS]` |
| `Power: DeepIoCoalescingEnabled` | `0` (`DWord`) | `power/docs/power-values.md`: читается только `PdcPoResiliencyClient` (Modern Standby) | На десктопах без Modern Standby нейтрально, на ноутбуках снижает задержку IO | `[PASS]` |
| `Power: PowerThrottlingOff` | `1` (`DWord`) | `power/docs/power-values.md`: отключает QoS-троттлинг питания | Подтверждён путь и эффект | `[PASS]` |
| `CPU: Win32PrioritySeparation` | `38` (`0x26`) | `system/docs/priority-separation.md`: короткий фиксированный квант, приоритет переднего окна | Подтверждено | `[PASS]` |
| `MMCSS: NetworkThrottlingIndex` | `-1` (`0xFFFFFFFF`) | `system/docs/mmcss-values.md`: `0xFFFFFFFF` отключает лимит NBL в NDIS | Повышает потолок пропускной способности, но увеличивает длительность receive DPC | `[PASS]` |
| `MMCSS: SystemResponsiveness` | `10` (`DWord`) | `system/docs/mmcss-values.md`: дефолт Windows `20`, минимум `10` (`100` отключает MMCSS) | Корректно, без невалидного `0` | `[PASS]` |
| `GPU: HwSchMode` (HAGS) | Сохраняется включённым (`2`) | `system/docs/hags.md`: зависит от драйвера/игры | Не отключается принудительно | `[PASS]` |
| `DWM: OverlayTestMode` (MPO) | Штатный режим (MPO активен) | `system/docs/dwm-values.md`: `5` ломает Hardware Independent Flip | MPO сохранён активным | `[PASS]` |
| `GPU: TdrLevel` / `TdrDelay` / `TdrDebugMode` | `3` / по стандарту / `2` | `security/docs/increase-tdr.md`: `TdrLevel = 0` вызывает вечное зависание при сбое GPU | Защищает ПК от BSOD/чёрных экранов | `[PASS]` |
| `GPU: GameDVR_FSEBehavior` / `FSEBehaviorMode` | `0` / `2` / `0` / `0` | `system/docs/fso.md`: аналогичные значения для современного Flip Model DXGI | Подтверждено 1 в 1 | `[PASS]` |
| `Memory: MemoryCompression` | `Disabled` (`Disable-MMAgent`) | `system/docs/memory-compression.md`: экономия CPU на 16+ ГБ ОЗУ | Безопасно и обратимо | `[PASS]` |
| `Security: FeatureSettingsOverride` + `Mask` | `3` + `3` | Отключает митигации Spectre/Meltdown на уровне ядра | Снижает защиту от уязвимостей ради CPU (на Zen 5 эффект минимален) | `[WARNING]` |
| `Security: VulnerableDriverBlocklistEnable` / `SmartScreen` | `0` / `Off` | `security/docs/downloads-blocking.md`: убирает блокировки драйверов и `.exe` | Потенциально опасная настройка (предупреждено в README) | `[WARNING]` |
| `Service: SvcHostSplitThresholdInKB` | `3670016` (`DWord`) | `system/docs/service-splitting.md`: штатный дефолт Windows 11 (`~3.5 GB`) | Дублирует дефолт Windows; пользы сверх стандарта нет | `[PASS]` |
| `BCD: disabledynamictick` | Не перезаписывается (`CONFLICT`) | `system/docs/priority-separation.md`: на старых сборках ломает учёт квантов; в 24H2+ исправлено | Корректно обходится защитой `CONFLICT` | `[PASS]` |
| `AppCompat: DisableAPISampling` + `DisableAPISamping` | Оба ключа `= 1` | `privacy/docs/application-compatibility.md`: поддержка билдов до и после 26100.8737 | Совместимость с обеими версиями 24H2/26H2 | `[PASS]` |
| `Network: *RSS = 1`, `*EEE = 0`, `*InterruptModeration = 0`, `*FlowControl = 0` | Применяется к активным физическим NIC | `network/docs/rss.md`, `interrupt-moderation.md`: снижает задержку ценой нагрузки CPU на прерывания | Подтверждено, с Read-Back и `-Rollback` | `[PASS]` |
| `NVIDIA: NV-Global-Gaming.nip` (28 настроек) | `FRL Low Latency = 0`, `Threaded Opt = 0`, `AF = App (0)`, `Quality = High Perf (20)`, `rBAR = On` | `win-config/nvidia/`: совпадают 24/28 параметров (`rBAR` + `2048 MB Heap` добавлены осознанно для игр и DX12) | Чистый профиль без скрытых флагов и без отключения RTX | `[PASS]` |

---

## 3. Найденные ошибки PowerShell и внесённые исправления

### Исправлено в ходе аудита (`[FIXED]`)
1. **`c:\Users\User\Documents\beta\release-repo\Win11-System-Optimizer.ps1`**
   - Заменён `DisabledComponents = 255` (`0xFF`, полное отключение IPv6) на **`32` (`0x20`, Prefer IPv4 over IPv6)** по рекомендациям Microsoft и `nohuto/win-config/network/docs/ipv6.md`.
2. **`c:\Users\User\Documents\beta\release-repo\Win11-Network-Optimizer.ps1`**
   - Добавлен `Set-StrictMode -Version Latest` для строгого контроля переменных в PowerShell 5.1.
   - Убрано принудительное отключение привязки `ms_tcpip6` (теперь сохраняется совместимость с приложениями, требующими IPv6, при приоритете IPv4 через `0x20`).
   - Добавлена явная проверка `$LASTEXITCODE -ne 0` для вызовов `ipconfig.exe /flushdns`, `/registerdns`, `/release`, `/renew` и `-ErrorAction Stop` для `Clear-DnsClientCache`.
   - Добавлена **Read-Back верификация** при откате (`-Rollback`) для `AdapterProp`, `AdapterBinding` и `RegDword` (включая проверку фактического удаления ключей, которых не было до запуска).
3. **`c:\Users\User\Documents\beta\release-repo\Restore-Win11-Animations-Snap.ps1`**
   - Добавлен `Set-StrictMode -Version Latest` и `$ErrorActionPreference = 'Stop'`.
   - Добавлена проверка фактической записи (`Read-Back`) внутри `Set-RegVal`.
   - Проверены все Win32-коды `SystemParametersInfo` (включая `0x1043` = `SPI_SETCLIENTAREAANIMATION` и `0x004B` = `SPI_SETFONTSMOOTHING`).

---

## 4. Классификация рисков, перезагрузки и твиков без доказанной пользы

### Опасные / требующие осознанного выбора (`[WARNING]`)
- **Отключение SmartScreen / VulnerableDriverBlocklist / Defender Policies:** повышает риск запуска неподписанного вредоносного ПО. Все риски явно документированы в `README.md` / `README.ru.md`.
- **Отключение митигаций CPU (`FeatureSettingsOverride = 3`, `FeatureSettingsOverrideMask = 3`):** отключает защиту от Spectre/Meltdown. На современных CPU (AMD Zen 4/5, Intel 13/14+) выигрыш в FPS часто близок к `0`, поэтому на рабочих ПК с браузингом рекомендуется оставлять по умолчанию или откат через `-Mode Rollback`.

### Твики без заметного прироста FPS / дублирующие дефолт
- `SvcHostSplitThresholdInKB = 3670016` — совпадает со штатным дефолтом Windows 11 (`~3.5 GB`).
- `DeepIoCoalescingEnabled = 0` — действует только на устройствах с Modern Standby (на обычном десктопе неактивен).
- `AllowExperimentation = 0` / `EventTranscript` — снижает фоновый шум/телеметрию, прямого прироста FPS не даёт.

### Настройки, требующие перезагрузки ПК
- `Win32PrioritySeparation`, `SystemResponsiveness`, `NetworkThrottlingIndex`, `DisabledComponents = 32` (`0x20`).
- `FeatureSettingsOverride`, `MitigationOptions`, `CoalescingTimerInterval`, `PowerThrottlingOff`.
- Перевод драйверов/устройств в `MSI Mode` (`MSISupported = 1`), отключение энергосбережения USB (`EnhancedPowerManagementEnabled`, `AllowIdleIrpInD3`).
- Изменения типа запуска системных служб и `Disable-MMAgent -MemoryCompression`.

---

## 5. Результаты финальных проверок

| Проверка | Охват | Результат | Статус |
| :--- | :--- | :--- | :---: |
| **PowerShell 5.1 AST Parse** | Все 8 `.ps1`-скриптов репозитория | `TOTAL_AST_ERRORS=0` (0 синтаксических ошибок) | `[PASS]` |
| **`Win11-System-Optimizer.ps1 -Mode Audit`** | Живая система (`Build 26300`), 518 проверок | `AUDIT_EXIT=0`, `CONFIGURED=459`, `CONFLICT=2`, `Errors=0` (10.5 сек) | `[PASS]` |
| **`Win11-Nvidia-Debloater.ps1 -CheckOnly`** | Проверка 7-Zip и готовности среды | `NV_CHECKONLY_EXIT=0` (0.2 сек) | `[PASS]` |
| **`Win11-Cleaner.ps1 -DryRun`** | Проверка расчёта кэшей без удаления | `CLEANER_DRYRUN_EXIT=0`, оценено `15419.55 МБ` (0.9 сек) | `[PASS]` |
| **Pester-тесты (`*.Tests.ps1`)** | Поиск по всему репозиторию | Найдено `0` файлов тестов (`PESTER_FILES_FOUND=0`) | `[NOT RUN]` |
| **Боевой цикл `Apply → Reboot → Rollback`** | На основной рабочей системе пользователя | Не запускался, чтобы не менять текущие боевые настройки ОС без отдельного запроса; логика Rollback проверена кодом | `[NOT RUN]` |
