<div align="center">

<img src="assets/banner.gif" width="100%" alt="Оптимизатор Windows 11 для игр"/>

# ⚡ Win11 Gaming & Latency Optimizer (2026)

### Открытый PowerShell-оптимизатор для Windows 11 — снижение input lag, системные твики, оптимизация NVIDIA и сети, очистка кэшей и откат из единого снимка

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](README.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](README.ru.md)
[![Release](https://img.shields.io/github/v/release/Vektor010/windows-11-gaming-optimizer?style=flat-square&color=10B981)](https://github.com/Vektor010/windows-11-gaming-optimizer/releases/latest)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%20.NET%204.8-00F0FF.svg?style=flat-square)](#-быстрый-старт)
[![License](https://img.shields.io/badge/License-MIT-8B5CF6.svg?style=flat-square)](LICENSE)

<br/>

<img src="assets/stats_card.svg" width="100%" alt="Статистика проверок и модулей"/>

<br/>

<img src="assets/divider.svg" width="100%" alt=""/>

</div>

<a id="toc"></a>
## 📑 Содержание

- [🎯 Зачем этот оптимизатор](#-зачем-этот-оптимизатор)
- [🚀 Быстрый старт (3 шага)](#-быстрый-старт)
- [📦 5 модулей проекта](#-5-модулей-проекта)
- [🛠️ Полный список твиков (что делает и зачем)](#️-полный-список-твиков-что-делает-и-зачем)
- [⚡ Архитектура и конвейер](#-архитектура-и-конвейер)
- [🔄 Безопасный откат](#-безопасный-откат)
- [❓ Частые вопросы (FAQ)](#-частые-вопросы-faq)
- [🏷️ Теги для поиска (Topics)](#️-теги-для-поиска-topics)

---

<a id="зачем-этот-оптимизатор"></a>
## 🎯 Зачем этот оптимизатор

> [!TIP]
> Работает одинаково предсказуемо на **чистой Windows 11 (24H2 / 25H2 / 26H2)** и на **любых кастомных сборках** — находит изменённые/битые ключи, проверяет запись повторным чтением и сохраняет **Брандмауэр, Bluetooth, Wi-Fi, античиты и Microsoft Store**.

| Возможность | Win11 Gaming Optimizer | Обычные твикеры |
| :--- | :---: | :---: |
| **Чистый PowerShell 5.1 (100% открытый код)** | ✅ Да | ❌ Закрытые `.exe` |
| **Проверка повторным чтением (`Audit` / `Apply`)** | ✅ 390+ живых проверок | ❌ Запись вслепую |
| **Единый базовый снимок (`backup_initial.json`)** | ✅ Не перезаписывается | ❌ Частично |
| **Безопасность Firewall, античитов и Store** | ✅ Всё работает | ❌ Часто ломается |

<br/>

<table>
<tr>
<td width="50%" align="center">
  <b>🔴 ДО: Обычная / перегруженная сборка</b><br/><br/>
  <img src="assets/before_bloat.jpg" width="100%" alt="ДО оптимизации Windows 11"/>
</td>
<td width="50%" align="center">
  <b>🟢 ПОСЛЕ: Проверенная и очищенная система</b><br/><br/>
  <img src="assets/after_optimized.jpg" width="100%" alt="ПОСЛЕ оптимизации Windows 11"/>
</td>
</tr>
</table>

> *Примечание: изображения «ДО / ПОСЛЕ» выше — это иллюстративная 3D-визуализация перегруженной и очищенной системы, а не скриншоты бенчмарков.*

<div align="center">
  <img src="assets/before_after.svg" width="100%" alt="Сравнение ДО и ПОСЛЕ 60fps"/>
</div>

---

<a id="быстрый-старт"></a>
## 🚀 Быстрый старт

**Для новичков (3 безопасных шага):**
1. Скачайте готовый архив **`Win11-Gaming-Optimizer-v1.0.1.zip`** со страницы [**Releases → Latest**](https://github.com/Vektor010/windows-11-gaming-optimizer/releases/latest) (распакуйте — внутри есть `README_START.txt` с инструкцией по всем 5 файлам), или клонируйте через Git, и откройте **PowerShell** (`powershell.exe`) **от имени Администратора**:

```powershell
git clone https://github.com/Vektor010/windows-11-gaming-optimizer.git
cd windows-11-gaming-optimizer
```

2. Сначала проверьте систему без изменений (**режим аудита**):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit
```

3. Примените оптимизацию (при первом запуске создаётся `backups\backup_initial.json`):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Apply
```

**Для технических специалистов (дополнительные модули и флаги):**

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Network-Optimizer.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -DryRun
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -KeepShaders
```

> `Win11-System-Optimizer.ps1` и `Win11-Cleaner.ps1` автоматически определяют язык Windows (`-Lang Auto`), либо принимают `-Lang RU` / `-Lang EN`.

---

<a id="5-модулей-проекта"></a>
## 📦 5 модулей проекта

| Скрипт | Главная задача | Что умеет |
| :--- | :--- | :--- |
| **[`Win11-System-Optimizer.ps1`](Win11-System-Optimizer.ps1)** | Главный оптимизатор ОС | GPU/CPU/память, приватность, деблоат, Steam, классика UI, откат |
| **[`Win11-Network-Optimizer.ps1`](Win11-Network-Optimizer.ps1)** | Снижение пинга и джиттера | Тюнинг TCP/IP и адаптера без отключения Брандмауэра |
| **[`Win11-Nvidia-Debloater.ps1`](Win11-Nvidia-Debloater.ps1)** | Чистый драйвер NVIDIA | Удаление телеметрии NVIDIA + импорт игровых `.nip` профилей |
| **[`Win11-Cleaner.ps1`](Win11-Cleaner.ps1)** | Глубокая очистка системы | Шейдеры, `%TEMP%`, WER, CrashDumps, кэши программ (`-DryRun`) |
| **[`Win11-StartAllBack-Config.ps1`](Win11-StartAllBack-Config.ps1)** | Классическая панель задач | Быстрая настройка StartAllBack с `.reg` бэкапом |

---

<a id="полный-список-твиков-что-делает-и-зачем"></a>
## 🛠️ Полный список твиков (что делает и зачем)

### 🖥️ 1. Оптимизация системы (`Win11-System-Optimizer.ps1`)

<div align="center">
  <img src="assets/system_optimization.gif" width="100%" alt="Анимация оптимизации системы"/>
</div>

| Раздел | Что выставляется | Зачем это нужно |
| :--- | :--- | :--- |
| **Память и питание** | `MemoryCompression = False`, `DisablePageCombining = 1` (`>= 32 ГБ`), гибернация и Fast Startup выкл. | Убирает фоновую нагрузку CPU на сжатие страниц памяти и сон диска |
| **Классический интерфейс** | Старое ПКМ-меню Windows 10, классический `notepad.exe` (если есть `System32\notepad.exe`), `PhotoViewer.dll`, откл. лишних анимаций | Моментальный отклик меню и окон при сохранении чётких шрифтов |
| **Steam и точное время** | Тихий `NoSteamWebHelper` (`umpdc.dll`, без значков в трее), `localconfig.vdf`, разовая SNTP-синхронизация (UDP `123`) | Убирает жор ОЗУ браузером Steam в игре и держит точное время без служб в фоне |

### 🎮 2. Игровая производительность и фреймтайм

<div align="center">
  <img src="assets/gaming_performance.gif" width="100%" alt="Анимация игровой производительности"/>
</div>

| Раздел | Что выставляется | Зачем это нужно |
| :--- | :--- | :--- |
| **GPU и вывод кадра** | `HwSchMode = 2` (HAGS), MPO включён, штатный FSO (`0` / `2`) | Снижает задержку очереди рендера и убирает микрофризы DWM |
| **Оконный режим** | `SwapEffectUpgradeEnable=1;VRROptimizeEnable=0;` | Оптимальная задержка Flip-модели в полноэкранном/оконном режимах |
| **Планировщик и Game Mode** | `Win32PrioritySeparation = 38` (`0x26`), `SystemResponsiveness = 20`, `AllowAutoGameMode = 1` | Отдаёт приоритет активному окну игры для ровного 1% Low FPS |

### 🌐 3. Сеть и задержки (`Win11-Network-Optimizer.ps1`)

<div align="center">
  <img src="assets/network_latency.gif" width="100%" alt="Анимация сети и задержек"/>
</div>

| Раздел | Что выставляется | Зачем это нужно |
| :--- | :--- | :--- |
| **Сеть и адаптер** | Отключает энергосбережение (`EEE`), NetBIOS, LLMNR, WPAD; настраивает буферы и прерывания | Снижает сетевые задержки и джиттер без поломки сети |

### 🟢 4. Оптимизация NVIDIA (`Win11-Nvidia-Debloater.ps1`)

<div align="center">
  <img src="assets/nvidia_optimization.gif" width="100%" alt="Анимация оптимизации NVIDIA"/>
</div>

| Раздел | Что выставляется | Зачем это нужно |
| :--- | :--- | :--- |
| **Драйвер GPU и TDR** | Чистая установка без телеметрии, `TdrLevel = 3`, `TdrDebugMode = 2`, профили `NV-Global-Gaming.nip` / `NV-Compatible.nip` | Убирает лишние фоновые контейнеры NVIDIA и задаёт чистый 3D-профиль |

### 🛡️ 5. Приватность, безопасность и очистка (`Win11-Cleaner.ps1`)

<div align="center">
  <img src="assets/privacy_security.gif" width="100%" alt="Анимация приватности и очистки"/>
</div>

| Раздел | Что выставляется | Зачем это нужно |
| :--- | :--- | :--- |
| **ИИ, Recall и Copilot** | `AllowRecallEnablement = 0`, `DisableAIDataAnalysis = 1`<br/>`DisableClickToDo = 1`, откл. Paint AI | Запрещает фоновую индексацию экрана и лишние ИИ-сервисы |
| **Телеметрия и реклама** | `MaxTelemetryAllowed = 0`, `CEIPEnable = 0`<br/>`10` ключей `ContentDeliveryManager`, `5` политик `CloudContent` | Отключает сбор диагностики, советы, рекламу в Пуске и автоустановку |
| **Службы и UWP-деблоат** | Откл. `DiagTrack`, `SysMain`, `WerSvc`, `WSearch`, `WpcMonSvc`<br/>Службы Xbox (`XblAuthManager`, `XblGameSave`, `XboxNetApiSvc`, `XboxGipSvc`) + UWP-хлам | Освобождает ОЗУ и CPU; **Microsoft Store**, Wi-Fi, Bluetooth и Firewall остаются рабочими |
| **Глубокая очистка** | Шейдеры DirectX/NVIDIA/AMD, `%TEMP%`, `Windows\Temp`<br/>`thumbcache`, `CrashDumps`, `WER`, `SoftwareDistribution\Download`<br/>Кэши `Steam/Edge/Discord`, журналы Event Logs | Не трогает пароли, закладки, cookies, активные сессии браузеров и настройки папок (`-KeepShaders`, `-DryRun`) |

> Полная таблица всех параметров: **[`docs/TWEAKS.ru.md`](docs/TWEAKS.ru.md)** · Архитектура отката: **[`docs/ROLLBACK.ru.md`](docs/ROLLBACK.ru.md)**

---

<a id="архитектура-и-конвейер"></a>
## ⚡ Архитектура и конвейер

<div align="center">
  <img src="assets/architecture.svg" width="100%" alt="Архитектура Win11 Gaming Optimizer"/>
</div>

1. **01 / Audit Mode (`-Mode Audit`):** сканирует 390+ ключей реестра, служб, задач планировщика, параметров питания и UWP-пакетов без записи в систему.
2. **02 / Apply и Read-Back Verify (`-Mode Apply`):** меняет только отличающиеся параметры и сразу перечитывает каждое значение для подтверждения записи.
3. **03 / Единый снимок (`backup_initial.json`):** атомарно сохраняет исходные значения через `.tmp` при первом запуске и не затирает их при повторных прогонах.
4. **04 / Rollback и живая статистика (`-Mode Rollback`):** возвращает реестр, службы, задачи, схему питания, сжатие памяти и файлы в изолированных `try/catch` блоках.

---

<a id="безопасный-откат"></a>
## 🔄 Безопасный откат

<div align="center">
  <img src="assets/backup_rollback.gif" width="100%" alt="Анимация бэкапа и отката"/>
</div>

Все исходные значения реестра, служб, задач, схемы питания, гибернации, сжатия памяти и файлов Steam сохраняются при первом запуске `-Mode Apply` в `backups\backup_initial.json` и возвращаются одной командой:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Rollback
```

---

<a id="частые-вопросы-faq"></a>
## ❓ Частые вопросы (FAQ)

### Подходит ли оптимизатор для Windows 11 24H2, 25H2 и 26H2?
Да. Все скрипты написаны на штатном **Windows PowerShell 5.1 / .NET 4.8** и проверялись на чистой Windows 11 и кастомных сборках вплоть до `26H2` (`26xxx`).

### Сломает ли это Microsoft Store, Wi-Fi, Bluetooth или античиты?
Нет. Базовые службы Store (`wuauserv`, `ClipSVC`), Брандмауэр (`BFE`/`mpssvc`), Wi-Fi, Bluetooth, MPO и таймеры ядра сохраняются рабочими.

### Почему здесь нет обещаний «+200 FPS»?
Мы не используем фейковые обещания: задача оптимизатора — убрать фоновую нагрузку на CPU/ОЗУ, телеметрию и лишние очереди рендера ради ровного фреймтайма и стабильного 1% Low FPS.

---

<a id="теги-для-поиска-topics"></a>
## 🏷️ Теги для поиска (Topics)

`windows-11` · `windows-optimizer` · `gaming-optimization` · `input-lag` · `latency-optimization` · `windows-tweaks` · `powershell` · `windows-debloat` · `nvidia-optimization` · `network-optimization` · `registry-tweaks` · `telemetry-blocker` · `custom-windows` · `rollback`

---

<div align="center">

### 🌐 Наши группы, новости и соцсети · NexCore PC / Vektor010

> Подписывайтесь, чтобы не пропускать новые утилиты, гайды, конфиги и обновления:

[![Telegram](https://img.shields.io/badge/Telegram-%40nexcorepc-050814?style=for-the-badge&logo=telegram&logoColor=00F5FF)](https://t.me/nexcorepc/)
[![YouTube](https://img.shields.io/badge/YouTube-%40Skylake159-050814?style=for-the-badge&logo=youtube&logoColor=FF00E5)](https://www.youtube.com/@Skylake159/videos)
[![Steam](https://img.shields.io/badge/Steam-159rus-050814?style=for-the-badge&logo=steam&logoColor=BD00FF)](https://steamcommunity.com/id/159rus/)
[![GitHub](https://img.shields.io/badge/GitHub-Vektor010-050814?style=for-the-badge&logo=github&logoColor=00F0FF)](https://github.com/Vektor010)

<br>

<sub>Если репозиторий оказался полезен — поставьте ⭐ Star и присоединяйтесь к нашему Telegram-сообществу!</sub>

</div>
