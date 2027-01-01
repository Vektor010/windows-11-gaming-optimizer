<div align="center">

<img src="assets/hero_banner_v2.gif" width="100%" alt="Win11 Gaming & Latency Optimizer — Оптимизация Windows 11 для игр"/>

# ⚡ Win11 Gaming & Latency Optimizer

**Открытый комплекс оптимизации Windows 11 для игр на чистом PowerShell 5.1**  
*Снижение фоновой нагрузки, оптимизация задержек ввода и сети, чистая настройка NVIDIA и полный откат по единому снимку.*

<br/>

[![Русский](https://img.shields.io/badge/Язык-Русский-42DDF5?style=for-the-badge&labelColor=080D18)](README.ru.md)
[![English](https://img.shields.io/badge/Language-English-A78BFA?style=for-the-badge&labelColor=080D18)](README.md)
[![Release](https://img.shields.io/github/v/release/Vektor010/windows-11-gaming-optimizer?style=for-the-badge&color=43D9A3&labelColor=080D18)](https://github.com/Vektor010/windows-11-gaming-optimizer/releases/latest)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%20.NET%204.8-568CFF?style=for-the-badge&labelColor=080D18)](#-быстрый-запуск-одной-командой)
[![License: MIT](https://img.shields.io/badge/License-MIT-568CFF?style=for-the-badge&labelColor=080D18)](LICENSE)

</div>

---

## 🚀 Быстрый запуск одной командой

Откройте **PowerShell от имени Администратора** (`Win + X` → *Терминал (Администратор)*), вставьте строчку ниже и нажмите **Enter** — она сама скачает **`v1.0.2`**, распакует на рабочий стол и откроет меню (`Start-Optimizer.bat`):

```powershell
irm "https://github.com/Vektor010/windows-11-gaming-optimizer/releases/download/v1.0.2/Win11-Gaming-Optimizer-v1.0.2.zip" -OutFile "$env:TEMP\opt.zip"; Expand-Archive "$env:TEMP\opt.zip" "$env:USERPROFILE\Desktop\Win11-Optimizer" -Force; Start-Process "$env:USERPROFILE\Desktop\Win11-Optimizer\Start-Optimizer.bat"
```

---

## 📑 Оглавление

1. [Что это за проект простыми словами?](#-что-это-за-проект-простыми-словами)
2. [Почему это лучше закрытых твикеров?](#-почему-это-лучше-закрытых-твикеров)
3. [Состав набора (5 основных модулей + 3 утилиты)](#-состав-набора-5-основных-модулей--3-утилиты)
4. [Как это работает: Audit → Apply → Verify → Rollback](#-как-это-работает-audit--apply--verify--rollback)
5. [Реальная проверка и тестовый стенд](#-реальная-проверка-и-тестовый-стенд)
6. [Прозрачность: обратимость, ограничения и риски безопасности](#-прозрачность-обратимость-ограничения-и-риски-безопасности)
7. [Совместимость и системные требования](#-совместимость-и-системные-требования)
8. [Ручной запуск и примеры команд](#-ручной-запуск-и-примеры-команд)
9. [Частые вопросы и решение проблем](#-частые-вопросы-и-решение-проблем)
10. [Документация и лицензия](#-документация-и-лицензия)

---

## 🎯 Что это за проект простыми словами?

Даже на мощном игровом ПК чистая Windows 11 по умолчанию запускает десятки фоновых процессов: сбор телеметрии, фоновую индексацию диска, рекламные подсказки, сжатие памяти и агрессивное энергосбережение USB-портов, SSD и сетевой карты. В играх это даёт **микрофризы (`1% Low`), лишнюю задержку мыши и фоновую нагрузку на процессор**.

**Win11 Gaming & Latency Optimizer** — это открытый набор скриптов на чистом PowerShell 5.1, который убирает лишнюю нагрузку Windows 11, но при этом **принудительно сохраняет рабочими Microsoft Store, Брандмауэр Windows, Wi-Fi, Bluetooth и античиты**.

### Что меняется на практике?
- **Ровнее кадр и отзывчивее мышь:** видеокарта, USB-контроллеры и NVMe-диски переводятся на прямые прерывания (`MSI Mode`), отключаются `CoalescingTimerInterval` и засыпание USB/SSD в простое.
- **Меньше фонового шума:** отключаются телеметрия (`DiagTrack`), `WSearch`, `SysMain`, фоновая синхронизация Xbox и прожорливый браузер внутри Steam (`umpdc.dll`).
- **Стабильная сеть без поломки игр:** отключается энергосбережение сетевой карты (`EEE`), `Interrupt Moderation`, `Flow Control`, `NetBIOS`, `LLMNR` и `WPAD`, включается `RSS` (`*RSS = 1`), а Брандмауэр Windows остаётся активным.
- **Безопасно для новичка:** сначала можно проверить ПК без изменений (`-Mode Audit`), перед первым запуском сохраняется снимок (`backups\backup_initial.json`), а при желании всё откатывается (`-Mode Rollback`).

---

## ⚖️ Почему это лучше закрытых твикеров?

| Возможность | Win11 Gaming Optimizer | Обычные закрытые `.exe`-твикеры |
| :--- | :---: | :---: |
| **Исходный код** | ✅ 100% открытый PowerShell 5.1 | ❌ Закрытые бинарники |
| **Живая проверка записи** | ✅ 518 проверок Read-Back (`CONFIGURED / APPLIED / VERIFIED`) | ❌ Запись вслепую |
| **Защита кастомных сборок** | ✅ Не трогает чужие схемы питания и BCD (`CONFLICT`) | ❌ Перезаписывает всё подряд |
| **Резервная копия и откат** | ✅ Единый снимок `backup_initial.json` (не перезаписывается) | ❌ Частичный или отсутствует |
| **Store, Firewall и античиты** | ✅ Сохраняются (`EnableFirewall = 1`, кнопка `[S]` для Store) | ❌ Часто ломаются |
| **Язык вывода** | ✅ Авто / RU / EN (`-Lang`) | ❌ Один язык |

---

## 🧩 Состав набора (5 основных модулей + 3 утилиты)

Все скрипты независимы — пользуйтесь удобным меню [`Start-Optimizer.bat`](Start-Optimizer.bat) или запускайте нужные модули по отдельности.

### Основные модули

| Модуль | Назначение | Безопасная проверка | Откат |
| :--- | :--- | :---: | :---: |
| [`Win11-System-Optimizer.ps1`](Win11-System-Optimizer.ps1) | 518 проверок: CPU/GPU планировщик, MSI Mode, питание USB/NVMe, память, телеметрия, службы, Steam | `-Mode Audit` | `-Mode Rollback` |
| [`Win11-Network-Optimizer.ps1`](Win11-Network-Optimizer.ps1) | Отключение энергосбережения сети, `*RSS = 1`, NetBIOS/LLMNR/WPAD Off, очистка DNS (Firewall сохранён) | Встроенный отчёт | `-Rollback` |
| [`Win11-Nvidia-Debloater.ps1`](Win11-Nvidia-Debloater.ps1) | Установка чистого драйвера NVIDIA без телеметрии через 7-Zip + импорт [`NV-Global-Gaming.nip`](nvidia-profiles/NV-Global-Gaming.nip) | `-CheckOnly` | Сброс в панели NVIDIA |
| [`Win11-Cleaner.ps1`](Win11-Cleaner.ps1) | Очистка кэшей шейдеров DirectX/NVIDIA/AMD, `%TEMP%`, дампов и кэшей программ (предупреждает, если открыты `cs2`/`steam`/`Discord`) | `-DryRun` | Пересоздаются сами (`-KeepShaders` пропускает шейдеры) |
| [`Win11-StartAllBack-Config.ps1`](Win11-StartAllBack-Config.ps1) | Классическая панель задач и проводник для **StartAllBack** (`HKCU\Software\StartIsBack`) | `-Mode Audit` | `.reg`-бэкап рядом со скриптом |

### Дополнительные утилиты

| Утилита | Назначение | Кнопка в меню |
| :--- | :--- | :---: |
| [`Restore-Win11-Animations-Snap.ps1`](Restore-Win11-Animations-Snap.ps1) | Возврат анимаций Windows 11, теней значков, ClearType и многозадачности (Snap Windows) в 1 клик | `[V]` |
| [`MSI-Afterburner-Moi.ps1`](MSI-Afterburner-Moi.ps1) | Автоустановка и настройка MSI Afterburner + RTSS (поядерный оверлей по `Alt + 1`, исключения для античитов) | `[8]` |
| [`Install_Russian_Windows.bat`](Install_Russian_Windows.bat) | Установка русского языка (`ru-RU`) на официальных и урезанных сборках Windows 11 | `[9]` |

> Полный список всех ключей реестра, служб и задач планировщика: **[`docs/TWEAKS.ru.md`](docs/TWEAKS.ru.md)** ([EN](docs/TWEAKS.md)).

---

## 🔄 Как это работает: Audit → Apply → Verify → Rollback

<div align="center">
  <img src="assets/architecture.ru.svg" width="100%" alt="Архитектура: Аудит, Снимок, Применение, Проверка, Откат"/>
</div>

1. **Audit (`-Mode Audit`):** сканирует систему без единой записи и делит каждый параметр на понятные статусы: `CONFIGURED`, `APPLIED`, `VERIFIED`, `NOT APPLICABLE`, `CONFLICT`, `UNKNOWN`.
2. **Снимок (`backup_initial.json`):** при первом `-Mode Apply` сохраняет исходные значения реестра, служб, задач, схемы питания и файлов Steam. Повторный `Apply` никогда не перезаписывает этот снимок.
3. **Apply и перепроверка (`Read-Back`):** после каждой записи скрипт перечитывает значение из Windows, чтобы убедиться, что настройка действительно применилась.
4. **Rollback (`-Mode Rollback`):** возвращает исходные параметры из снимка и удаляет временный ярлык `Nvcpl.lnk` с рабочего стола.

---

## 📊 Реальная проверка и тестовый стенд

<div align="center">
  <img src="assets/audit_hud.ru.png" width="100%" alt="HUD-панель реального результата проверки Audit"/>
</div>

- **Точность диагностики:** проверено на 12 синтетических сценариях и живой Windows 11 Pro 26H2 (Build 26300) — **518 проверок**, `0` ошибок синтаксиса, `0` ошибок аудита.
- **Без пустых обещаний:** итоговый FPS и задержка зависят от конкретного железа, охлаждения, движка игры и фоновой нагрузки — гарантированный процент прироста FPS для всех ПК не заявляется.

<details>
<summary><b>🏆 Пример реального замера в CS2 (1920×1440) и конфигурация стенда (RTX 5080 + Ryzen 7 9850X3D)</b></summary>

<br/>

Тест проведён на **Windows 11 Pro 26H2 (Build 26300)** · **AMD Ryzen 7 9850X3D** (`FMax 5650 MHz`, PBO CO `-12/-4/-14/-7/-13/-13/-18/-16`) · **NVIDIA RTX 5080** (`PCIe 5.0 x16`, `NV-Global-Gaming.nip`) · **64 GB DDR5 6000 MT/s** (`CL28-36-28-40-76 1T`, `FCLK=2100`, `tRFC 384`, `tREFI 65535`, `Nitro 1/2/0`):

| Этап настройки | Средний FPS (`Avg`) | 1% Low (`P1`) | `FrameTotal` (`Avg / P99`) |
| :--- | :---: | :---: | :---: |
| До оптимизации (Окно без рамки + Reflex Boost + старый `.nip`) | `1018.3` | `394.2` | `0.98 / 2.54 мс` |
| Полный экран + Reflex Выкл + настройка движка CS2 | `1096.0` | `389.5` | `0.91 / 2.57 мс` |
| `NV-Global-Gaming.nip` + фильтрация от игры (`FCLK 2000`, `tRP 36`) | `1122.2` | `425.0` | `0.89 / 2.35 мс` |
| **Финал: новые тайминги ОЗУ (`FCLK 2100`, `tRP 28`, `Nitro 1/2/0`)** | **`1104.5`** | **`442.3`** | **`0.91 / 2.26 мс`** |

<div align="center">
  <img src="assets/cs2_vprof_1104fps_442p1.png" width="85%" alt="CS2 VProf Benchmark 1104.5 FPS Avg / 442.3 P1"/>
  <br/><br/>
  <img src="assets/bios_ram_pbo_timings.png" width="85%" alt="ZenTimings и Ryzen SDT — настройки BIOS, ОЗУ и PBO"/>
</div>

<details>
<summary><b>⚙️ Полные настройки BIOS, напряжения, тайминги DDR5 и тесты стабильности (9850X3D · 64 GB DR)</b></summary>

<br/>

| Раздел | Параметры |
| :--- | :--- |
| **Платформа и ОЗУ** | AMD Ryzen 7 9850X3D · MSI MPG X870E EDGE TI WIFI (`1.A93`, AGESA `1.3.0.1d`) · `2×32 ГБ` Hynix Dual Rank (`6000 MT/s` 1:1, активный обдув P12) |
| **Частоты и опции** | `MCLK=UCLK=3000 MHz` · `FCLK=2100` (`2167` в тесте) · `GDM=Disabled` · `Power Down=Disabled` · `Nitro=1/2/0` · `BankSwapMode=Swap APU` · `Spread Spectrum=Disabled` · `Curve Optimizer=Disabled` (стабильность FCLK) |
| **Напряжения** | `VSOC 1.185V` · `MEM VDD 1.400V` · `MEM VDDQ 1.300V` · `CPU VDDIO 1.300V` · `CLDO VDDP 0.90–0.95V` · `VDDG=Auto` · `ODT/RTT=Auto` |
| **Основные тайминги** | `tCL 28` · `tRCDWR 16` · `tRCDRD 36` · `tRP 28` · `tRAS 40` · `tRC 76` · `tWR 48` · `tRFC1 384` · `tREFI 65535` |
| **Вторичные и Turn Around** | `tRTP 12` · `tRRDL 12` · `tRRDS 8` · `tFAW 32` · `tWTRL 14` · `tWTRS 3` · `tRDRDSCL 5` · `tWRWRSCL 6` · `tRDRDSC/tWRWRSC 1/1` · `tRDRDSD/DD 8/8` · `tWRWRSD/DD 8/8` · `tWRRD 7` · `tRDWR 16` |
| **Тесты стабильности** | **Linpack Xtreme** (`FCLK 2167`, `Nitro 1/2/0`, план без парковки ядер): `636.82 Avg / 638.31 Max GFlops` (`PASSED`) · **TM5** (`DDR5 Ryzen3D`, 4+ цикла): `0` ошибок · **AIDA64** (`FCLK 2000`): `63927 / 89154 / 63202 МБ/с`, `67.2 нс` |

</details>

</details>

---

## 🛡️ Прозрачность: обратимость, ограничения и риски безопасности

### Что откатывается через `-Mode Rollback`, а что — нет

| Операция | Откатывается? | Примечание |
| :--- | :---: | :--- |
| Ключи реестра, службы и задачи планировщика | ✅ Да | Восстанавливаются из `backups\backup_initial.json` |
| Схема питания, гибернация, `MemoryCompression` и Steam `umpdc.dll` | ✅ Да | Восстанавливаются из `backups\backup_initial.json` |
| Свойства сетевой карты, привязки и NetBIOS/LLMNR | ✅ Да | Командой `Win11-Network-Optimizer.ps1 -Rollback` |
| Анимации Windows 11, тени значков и Snap Windows | ✅ Да | Через `-Mode Rollback` или пункт меню **`[V]`** |
| Удалённые UWP-приложения (мусорный софт) | ❌ Нет | При необходимости переустанавливаются из **Microsoft Store** |
| Очищенные кэши шейдеров и `Temp` (`Win11-Cleaner.ps1`) | ❌ Нет | Автоматически создаются заново при работе Windows и игр |
| Вырезанные компоненты драйвера (`Win11-Nvidia-Debloater.ps1`) | ❌ Нет | Возвращаются переустановкой официального драйвера NVIDIA |

### Предупреждения по безопасности и кастомным сборкам
> [!WARNING]
> **Windows Defender, VBS/HVCI и список уязвимых драйверов:** `-Mode Apply` отключает `VBS`/`HVCI` (`KernelShadowStacks`), `VulnerableDriverBlocklistEnable` и по запросу пользователя отключает фоновые службы Windows Defender (только если вручную выключена **Защита от подделки / Tamper Protection**). Это снижает уровень защиты ОС ради максимальной игровой отзывчивости — **используйте только на игровых ПК**, не на рабочих или банковских машинах.

- **Кастомные сборки:** `Win11-System-Optimizer.ps1` распознаёт нестандартные схемы питания (например, `CactusOS AMD`) и сторонние флаги BCD (`disabledynamictick Yes`) как `CONFLICT` и **не перезаписывает их автоматически**.
- **Перезагрузка обязательна:** после `-Mode Apply` перезагрузите ПК, чтобы применились твики ядра, `MSI Mode`, сжатия памяти, USB и `IPv6`.

---

## 💻 Совместимость и системные требования

- **ОС:** Windows 11 64-bit (`24H2`, `25H2`, `26H2` — Home, Pro, Enterprise, IoT LTSC и кастомные сборки)
- **Среда:** встроенные **Windows PowerShell 5.1** и **.NET Framework 4.8** (ничего доустанавливать не нужно)
- **Права:** Администратор (`Start-Optimizer.bat` сам запрашивает UAC)
- **Дополнительно:** **7-Zip** + `.exe` драйвера NVIDIA (только для `Win11-Nvidia-Debloater.ps1`)

---

## 🛠️ Ручной запуск и примеры команд

Если вы скачали и распаковали ZIP вручную (или клонировали через `git`), откройте **PowerShell от имени Администратора**:

```powershell
# 1. Безопасная проверка (518 пунктов, НИЧЕГО не меняет)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit

# 2. Применение твиков (при первом запуске сохраняет backups\backup_initial.json)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Apply

# 3. Проверка после перезагрузки ПК
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit

# 4. Полный откат к исходному состоянию
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Rollback

# Настройка сети (*RSS = 1 + анти-сон) и откат сети
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Network-Optimizer.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Network-Optimizer.ps1 -Rollback

# Очистка диска и кэшей шейдеров (сначала проверка -DryRun, или пропуск шейдеров)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -DryRun
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -KeepShaders

# Вернуть анимации Windows 11, тени значков и многозадачность (Snap)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Restore-Win11-Animations-Snap.ps1
```

---

## ❓ Частые вопросы и решение проблем

- **«Выполнение сценариев отключено в этой системе»** → запускайте через `Start-Optimizer.bat` или с флагом `-ExecutionPolicy Bypass`.
- **«Отказано в доступе»** → откройте PowerShell **от имени Администратора**.
- **Небольшие фризы при первом запуске игры после очистки** → обычная перекомпиляция шейдеров; используйте `-KeepShaders`, если не хотите чистить кэш видеокарты.
- **Нужно вернуть анимации или прилипание окон?** → нажмите **`[V]`** в меню `Start-Optimizer.bat` или запустите `Restore-Win11-Animations-Snap.ps1`.
- **Не качаются приложения из Microsoft Store?** → нажмите **`[S]`** в меню `Start-Optimizer.bat`, чтобы быстро включить службы Store.

Подробнее: **[`docs/FAQ.ru.md`](docs/FAQ.ru.md)** · **[`docs/TROUBLESHOOTING.ru.md`](docs/TROUBLESHOOTING.ru.md)**

---

## 📚 Документация и лицензия

| Документ | Содержание |
| :--- | :--- |
| **[`docs/TWEAKS.ru.md`](docs/TWEAKS.ru.md)** ([EN](docs/TWEAKS.md)) | Полный перечень ключей реестра, служб, задач и путей очистки |
| **[`docs/ROLLBACK.ru.md`](docs/ROLLBACK.ru.md)** ([EN](docs/ROLLBACK.md)) | Структура JSON-снимка, атомарная запись `.tmp` и механика отката |
| **[`docs/FAQ.ru.md`](docs/FAQ.ru.md)** ([EN](docs/FAQ.md)) | Ответы на частые вопросы для новичков |
| **[`docs/TROUBLESHOOTING.ru.md`](docs/TROUBLESHOOTING.ru.md)** ([EN](docs/TROUBLESHOOTING.md)) | Решения типовых ошибок PowerShell и Windows 11 |
| **[`CHANGELOG.md`](CHANGELOG.md)** | История версий (`v1.0.0` – `v1.0.2`) |
| **[`CONTRIBUTING.md`](CONTRIBUTING.md)** / **[`SECURITY.md`](SECURITY.md)** | Правила участия в разработке и политика безопасности |

---

## 🏷️ Теги поиска (Topics)

`windows-11` · `windows-11-optimization` · `windows-11-debloat` · `gaming-tweaks` · `input-lag` · `latency-optimization` · `fps-optimization` · `nvidia-optimization` · `network-optimization` · `powershell` · `windows-tweaks` · `telemetry-blocker` · `rollback` · `custom-windows`

---

<div align="center">

[![Telegram](https://img.shields.io/badge/Telegram-%40nexcorepc-080D18?style=for-the-badge&logo=telegram&logoColor=42DDF5)](https://t.me/nexcorepc/)
[![YouTube](https://img.shields.io/badge/YouTube-%40Skylake159-080D18?style=for-the-badge&logo=youtube&logoColor=FF2E93)](https://www.youtube.com/@Skylake159/videos)
[![Steam](https://img.shields.io/badge/Steam-159rus-080D18?style=for-the-badge&logo=steam&logoColor=A78BFA)](https://steamcommunity.com/id/159rus/)
[![GitHub](https://img.shields.io/badge/GitHub-Vektor010-080D18?style=for-the-badge&logo=github&logoColor=42DDF5)](https://github.com/Vektor010)

**⭐ Если проект оказался полезен — поставь [Star](https://github.com/Vektor010/windows-11-gaming-optimizer/stargazers) репозиторию и заходи в наш [Telegram](https://t.me/nexcorepc/)!**

</div>

<p align="center">Проект распространяется под <a href="LICENSE"><b>лицензией MIT</b></a>.</p>
