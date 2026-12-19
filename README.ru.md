<div align="center">

<img src="assets/banner.gif" width="100%" alt="Win11 Gaming & Latency Optimizer — Футуристичный 3D-дашборд"/>

<br/>

# ⚡ Win11 Gaming & Latency Optimizer

**Open-Source набор на PowerShell 5.1 для Windows 11 (24H2 / 25H2 / 26H2)**  
*Планировщик ядра и GPU · Настройка сети · Очистка NVIDIA · Глубокая очистка кэшей · Атомарный откат по единому снимку*

<br/>

[![Русский](https://img.shields.io/badge/Язык-Русский-00F0FF?style=for-the-badge&labelColor=0A0F1A)](README.ru.md)
[![English](https://img.shields.io/badge/Language-English-8B5CF6?style=for-the-badge&labelColor=0A0F1A)](README.md)
[![Release](https://img.shields.io/github/v/release/Vektor010/windows-11-gaming-optimizer?style=for-the-badge&color=10B981&labelColor=0A0F1A)](https://github.com/Vektor010/windows-11-gaming-optimizer/releases/latest)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%20.NET%204.8-38BDF8?style=for-the-badge&labelColor=0A0F1A)](#-быстрый-старт)
[![License](https://img.shields.io/badge/License-MIT-2563EB?style=for-the-badge&labelColor=0A0F1A)](LICENSE)

<br/>

**[🚀 Быстрый старт](#-быстрый-старт)** · **[📦 5 модулей](#-5-модульных-скриптов)** · **[🛠️ Разбор твиков](#️-витрина-твиков)** · **[⚡ Архитектура](#-архитектура-и-пайплайн)** · **[🔄 Откат](#-безопасный-откат)** · **[❓ FAQ](#-faq-и-совместимость)**

<br/>

<img src="assets/stats_card.ru.svg" width="100%" alt="Ключевые показатели Win11 Gaming Optimizer"/>

<br/>

<img src="assets/divider.svg" width="100%" alt=""/>

</div>

## 🎯 Зачем нужен этот оптимизатор

> [!TIP]
> Разработан как для **официальной Windows 11**, так и для **кастомных урезанных сборок**. Каждое изменение подтверждается **повторным чтением (`Audit` / `Apply`)**, сохраняется один раз в `backups\backup_initial.json` и оставляет полностью рабочими **Брандмауэр Windows (`BFE`/`mpssvc`), Microsoft Store, Wi-Fi, Bluetooth, MPO и античиты**.

| Возможность | Win11 Gaming Optimizer | Обычные твикеры |
| :--- | :---: | :---: |
| **Открытый код и среда** | ✅ Чистый PowerShell 5.1 | ❌ Закрытые `.exe` |
| **Механизм проверки** | ✅ 390+ живых проверок Read-Back | ❌ Запись вслепую |
| **Снимок отката** | ✅ Единый `backup_initial.json` | ❌ Частичный / перезапись |
| **Целостность ОС** | ✅ Store, Firewall и античиты целы | ❌ Часто ломаются |

---

<a id="быстрый-старт"></a>
## 🚀 Быстрый старт

### Вариант А · Готовый архив из Releases (для большинства пользователей)

1. Скачайте **`Win11-Gaming-Optimizer-v1.0.1.zip`** из [**Releases → Latest**](https://github.com/Vektor010/windows-11-gaming-optimizer/releases/latest) и распакуйте архив.
2. Прочитайте `README_START.txt` внутри архива и запустите **Windows PowerShell (`powershell.exe`) от имени Администратора**.
3. Сначала выполните **безопасный Аудит без записи**, затем **Применение**:

```powershell
# 1. Проверка всех 390+ параметров без изменения системы
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit

# 2. Применение твиков (при первом запуске создаётся backups\backup_initial.json)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Apply
```

### Вариант Б · Git Clone и модульный CLI

```powershell
git clone https://github.com/Vektor010/windows-11-gaming-optimizer.git
cd windows-11-gaming-optimizer

# Дополнительные специализированные модули:
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Network-Optimizer.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -DryRun
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -KeepShaders
```

> Скрипты `Win11-System-Optimizer.ps1` и `Win11-Cleaner.ps1` автоматически определяют язык Windows (`-Lang Auto`), либо принимают `-Lang RU` / `-Lang EN`.

---

<a id="5-модульных-скриптов"></a>
## 📦 5 модульных скриптов

| Модуль | Назначение | Ключевые особенности |
| :--- | :--- | :--- |
| **[`Win11-System-Optimizer.ps1`](Win11-System-Optimizer.ps1)** | Основная система, ядро и UX | 390+ проверок, планировщик GPU/CPU, приватность, Steam, откат |
| **[`Win11-Network-Optimizer.ps1`](Win11-Network-Optimizer.ps1)** | Сетевой стек и адаптер | Настройка TCP/IP, отключение `EEE` / NetBIOS / LLMNR при живом Firewall |
| **[`Win11-Nvidia-Debloater.ps1`](Win11-Nvidia-Debloater.ps1)** | Драйвер NVIDIA | Удаление телеметрии NVIDIA и импорт [`NV-Global-Gaming.nip`](nvidia-profiles/NV-Global-Gaming.nip) |
| **[`Win11-Cleaner.ps1`](Win11-Cleaner.ps1)** | Глубокая очистка кэшей | Шейдеры DirectX / NVIDIA / AMD, `%TEMP%`, WER, дампы (`-DryRun`) |
| **[`Win11-StartAllBack-Config.ps1`](Win11-StartAllBack-Config.ps1)** | Классическая оболочка | Быстрая настройка панели задач и проводника с `.reg` бекапом |

<div align="center">
<img src="assets/divider.svg" width="100%" alt=""/>
</div>

<a id="витрина-твиков"></a>
## 🛠️ Витрина твиков

### 01 · Система, ядро и классический UX (`Win11-System-Optimizer.ps1`)

<div align="center">
  <img src="assets/system_optimization.gif" width="100%" alt="Системная оптимизация — 3D визуализация железа"/>
</div>

| Подсистема | Применяемая конфигурация | Технический эффект |
| :--- | :--- | :--- |
| **Память и питание** | `MemoryCompression = False`, `DisablePageCombining = 1` (`>= 32 ГБ`), отключение гибернации и Fast Startup | Убирает фоновую нагрузку CPU на сжатие ОЗУ и задержки гибридного сна |
| **Классический интерфейс** | ПКМ меню Windows 10 (`{86ca1aa0-...}`), классический `notepad.exe` (при наличии), `PhotoViewer.dll`, 0 анимаций | Мгновенный отклик контекстного меню и окон без задержек отрисовки |
| **Steam и синхронизация времени** | Тихий `NoSteamWebHelper` (`umpdc.dll`, без значка в трее), флаги `localconfig.vdf`, разовый UDP `123` SNTP | Убирает скачки RAM/CPU от браузера Steam в играх и точно синхронизирует часы |

---

### 02 · Игровая производительность и фреймпейсинг

<div align="center">
  <img src="assets/gaming_performance.gif" width="100%" alt="Игровая производительность — 3D визуализация ПК с СВО"/>
</div>

| Подсистема | Применяемая конфигурация | Технический эффект |
| :--- | :--- | :--- |
| **Планировщик GPU и MPO** | `HwSchMode = 2`, MPO сохранён (`OverlayTestMode` удаляется, если был отключён сборками) | Снижает задержку очереди рендера GPU и предотвращает статтеры оверлеев DWM |
| **Оконный режим и FSO** | Стандартный FSO (`0` / `2`), `SwapEffectUpgradeEnable=1;VRROptimizeEnable=0;` | Оптимальная DXGI flip-модель в окне и без рамок |
| **Планировщик CPU и Game Mode** | `Win32PrioritySeparation = 38`, `SystemResponsiveness = 20`, `AllowAutoGameMode = 1` | Приоритизирует активные игровые потоки для стабильности редких событий (1% low) |

---

### 03 · Сеть и сетевая задержка (`Win11-Network-Optimizer.ps1`)

<div align="center">
  <img src="assets/network_latency.gif" width="100%" alt="Сеть и задержка — 3D визуализация сетевого адаптера"/>
</div>

| Подсистема | Применяемая конфигурация | Технический эффект |
| :--- | :--- | :--- |
| **Адаптер и стек TCP/IP** | Отключает энергосбережение NIC (`EEE`), NetBIOS, LLMNR, WPAD; настраивает буферы и прерывания | Снижает микро-джиттер и лишний широковещательный шум при активном Firewall |

---

### 04 · Оптимизация NVIDIA (`Win11-Nvidia-Debloater.ps1`)

<div align="center">
  <img src="assets/nvidia_optimization.gif" width="100%" alt="Оптимизация NVIDIA — 3D макро-визуализация GPU"/>
</div>

| Подсистема | Применяемая конфигурация | Технический эффект |
| :--- | :--- | :--- |
| **Драйвер и TDR** | Удаляет фоновые задачи и контейнеры телеметрии NVIDIA, задаёт `TdrLevel = 3`, `TdrDebugMode = 2`, импортирует `NV-Global-Gaming.nip` | Чистый профиль драйвера без лишних процессов с надёжным восстановлением TDR |

---

### 05 · Приватность, безопасность и очистка (`Win11-Cleaner.ps1`)

<div align="center">
  <img src="assets/privacy_security.gif" width="100%" alt="Безопасность и приватность — 3D визуализация TPM модуля"/>
</div>

| Подсистема | Применяемая конфигурация | Технический эффект |
| :--- | :--- | :--- |
| **AI, Recall и Copilot** | `AllowRecallEnablement = 0`, `DisableAIDataAnalysis = 1`, `DisableClickToDo = 1`, политики Paint AI отключены | Останавливает фоновое индексирование экрана и фоновые AI-процессы |
| **Телеметрия и реклама** | `MaxTelemetryAllowed = 0`, `CEIPEnable = 0`, `10` ключей `ContentDeliveryManager` + `5` политик `CloudContent` | Убирает телеметрию ОС, рекламу, советы и тихую установку мусорных приложений |
| **Службы и UWP-мусор** | Отключает `DiagTrack`, `SysMain`, `WerSvc`, `WSearch`, `WpcMonSvc`, службы Xbox (`Xbl*` / `Xbox*`) + UWP | Освобождает RAM и I/O, сохраняя **Microsoft Store**, Wi-Fi, Bluetooth и Firewall |
| **Глубокая очистка** | Удаляет кэши шейдеров DirectX / NVIDIA / AMD, `%TEMP%`, WER, `CrashDumps`, `SoftwareDistribution\Download`, Steam/Edge/Discord | Сохраняет пароли браузеров, закладки, cookies, активные сессии и настройки папок (`-KeepShaders`, `-DryRun`) |

> Полный справочник всех ключей: **[`docs/TWEAKS.ru.md`](docs/TWEAKS.ru.md)** · Архитектура отката: **[`docs/ROLLBACK.ru.md`](docs/ROLLBACK.ru.md)**

---

## 📊 Визуальное сравнение состояний

<table>
<tr>
<td width="50%" align="center">
  <b>🔴 ДО · Стоковая / перегруженная сборка</b><br/><br/>
  <img src="assets/before_bloat.jpg" width="100%" alt="До оптимизации Windows 11"/>
</td>
<td width="50%" align="center">
  <b>🟢 ПОСЛЕ · Проверенный игровой базис</b><br/><br/>
  <img src="assets/after_optimized.jpg" width="100%" alt="После оптимизации Windows 11"/>
</td>
</tr>
</table>

<div align="center">
  <img src="assets/before_after.ru.svg" width="100%" alt="Сравнение архитектуры До и После"/>
</div>

> *Примечание: рендеры «До / После» выше являются иллюстративными 3D-визуализациями перегруженного и чистого состояния системы, а не скриншотами FPS-бенчмарков.*

<div align="center">
<img src="assets/divider.svg" width="100%" alt=""/>
</div>

<a id="архитектура-и-пайплайн"></a>
## ⚡ Архитектура и пайплайн

<div align="center">
  <img src="assets/architecture.ru.svg" width="100%" alt="Пайплайн: Аудит, Снимок, Применение, Проверка, Откат"/>
</div>

1. **01 / Живой аудит (`-Mode Audit`):** Сканирует 390+ ключей реестра, служб, задач планировщика, параметров питания и UWP-пакетов без записи в ОС.
2. **02 / Единый снимок (`backup_initial.json`):** Атомарно сохраняет исходное состояние через `.tmp` при первом `-Mode Apply` и никогда не перезаписывает базовые значения.
3. **03 / Дельта-применение и проверка:** Меняет только отличающиеся параметры и сразу перечитывает их из системы для подтверждения.
4. **04 / Безопасный откат (`-Mode Rollback`):** Возвращает ключи реестра, службы, задачи, схему питания, сжатие памяти и файлы Steam в изолированных блоках `try/catch`.

---

<a id="безопасный-откат"></a>
## 🔄 Безопасный откат

<div align="center">
  <img src="assets/backup_rollback.gif" width="100%" alt="Два NVMe SSD — 3D визуализация резервного снимка"/>
</div>

Вернуть систему к исходному состоянию до оптимизации можно одной командой:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Rollback
```

---

<a id="faq-и-совместимость"></a>
## ❓ FAQ и совместимость

<details>
<summary><b>Подходит ли оптимизатор для Windows 11 24H2, 25H2 и 26H2 (официальных и кастомных сборок)?</b></summary>
<br/>
Да. Все 5 скриптов работают нативно на <b>Windows PowerShell 5.1 / .NET Framework 4.8</b> и приводят к единому проверенному стандарту как чистую Windows 11, так и урезанные сборки вплоть до <code>26H2</code> (<code>26xxx</code>).
</details>

<details>
<summary><b>Не сломаются ли Microsoft Store, Wi-Fi, Bluetooth, Брандмауэр или античиты?</b></summary>
<br/>
Нет. Критические службы Store (<code>wuauserv</code>, <code>ClipSVC</code>), Брандмауэр Windows (<code>BFE</code> / <code>mpssvc</code>), Wi-Fi, Bluetooth, MPO и системные таймеры принудительно сохраняются.
</details>

<details>
<summary><b>Почему здесь нет обещаний «+200 FPS» и «нулевого пинга»?</b></summary>
<br/>
Программный твикер не может выдумать мощность железа. Этот комплекс убирает фоновую конкуренцию за CPU/RAM, пробуждения телеметрии и энергосберегающие задержки для более ровного фреймтайма и отзывчивости — с полностью открытым и проверяемым кодом.
</details>

---

## 🏷️ Теги поиска (Topics)

`windows-11` · `windows-optimizer` · `gaming-optimization` · `input-lag` · `latency-optimization` · `windows-tweaks` · `powershell` · `windows-debloat` · `nvidia-optimization` · `network-optimization` · `registry-tweaks` · `telemetry-blocker` · `custom-windows` · `rollback`

---

<div align="center">

### 🌐 Сообщество и обновления · NexCore PC / Vektor010

[![Telegram](https://img.shields.io/badge/Telegram-%40nexcorepc-0A0F1A?style=for-the-badge&logo=telegram&logoColor=00F0FF)](https://t.me/nexcorepc/)
[![YouTube](https://img.shields.io/badge/YouTube-%40Skylake159-0A0F1A?style=for-the-badge&logo=youtube&logoColor=FF2E93)](https://www.youtube.com/@Skylake159/videos)
[![Steam](https://img.shields.io/badge/Steam-159rus-0A0F1A?style=for-the-badge&logo=steam&logoColor=8B5CF6)](https://steamcommunity.com/id/159rus/)
[![GitHub](https://img.shields.io/badge/GitHub-Vektor010-0A0F1A?style=for-the-badge&logo=github&logoColor=00F0FF)](https://github.com/Vektor010)

<br/>

<sub>Если проект оказался полезен — поставь ⭐ Star репозиторию и заходи в наш Telegram!</sub>

</div>
