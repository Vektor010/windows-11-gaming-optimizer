<div align="center">

<img src="assets/banner.gif" width="100%" alt="Win11 Gaming & Latency Optimizer Banner"/>

# ⚡ Win11 Gaming & Latency Optimizer

### Модульный оптимизатор Windows 11 на чистом PowerShell 5.1 — снижение input lag, нормализация любых сборок, деблоат NVIDIA, настройка сети, очистка кэшей и откат из единого снимка

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](README.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](README.ru.md)
[![Release](https://img.shields.io/badge/Release-v1.0.0-10B981.svg?style=flat-square)](https://github.com/Vektor010/windows-11-gaming-optimizer/releases/latest)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%20.NET%204.8-00F0FF.svg?style=flat-square)](#-быстрый-старт)
[![License](https://img.shields.io/badge/License-MIT-8B5CF6.svg?style=flat-square)](LICENSE)

<br/>

<img src="assets/divider.svg" width="100%" alt=""/>

</div>

<a id="toc"></a>
## 📑 Содержание

- [🎯 Зачем этот оптимизатор](#-зачем-этот-оптимизатор)
- [🚀 Быстрый старт](#-быстрый-старт)
- [📦 Модули и задачи](#-модули-и-задачи)
- [🛠️ Полный список твиков (что делает и зачем)](#️-полный-список-твиков-что-делает-и-зачем)
- [⚡ Как работает под капотом](#-как-работает-под-капотом)
- [🔄 Откат и диагностика](#-откат-и-диагностика)
- [🏷️ Теги репозитория (Topics)](#️-теги-репозитория-topics)

---

<a id="зачем-этот-оптимизатор"></a>
## 🎯 Зачем этот оптимизатор

Большинство «твикеров» вслепую переписывают реестр, не проверяют результат, ломают VPN или вырезают Microsoft Store. Здесь всё построено на инженерной предсказуемости:

- **390+ живых проверок с повторным чтением:** каждый параметр перечитывается после записи, чтобы гарантировать реальное применение.
- **Нормализация кастомных сборок:** будь у вас чистая Windows 11 `24H2`/`25H2` или любая кастомная сборка, скрипт находит изменённые/битые ключи и приводит систему к эталонному игровому состоянию.
- **Безопасность сети, VPN и античитов:** DNS, служба фильтрации (`BFE`), Брандмауэр, Bluetooth, Wi-Fi, MPO и таймеры ядра не ломаются — VPN, обходы блокировок и античиты работают стабильно.
- **Единый первоначальный снимок (`backup_initial.json`):** исходное состояние фиксируется один раз при первом запуске `-Mode Apply` и не затирается при повторных прогонах.

---

<a id="быстрый-старт"></a>
## 🚀 Быстрый старт

1. Скачайте репозиторий и откройте **PowerShell** (`powershell.exe`) **от имени Администратора**:

```powershell
git clone https://github.com/Vektor010/windows-11-gaming-optimizer.git
cd windows-11-gaming-optimizer
```

2. Сначала проверьте систему без внесения изменений (**режим аудита**):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit
```

3. Примените оптимизацию (при первом запуске создастся `backups\backup_initial.json`):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Apply
```

4. Дополнительные модули (настройка сети, оценка очистки, очистка кэшей):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Network-Optimizer.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -DryRun
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1
```

---

<a id="модули-и-задачи"></a>
## 📦 Модули и задачи

| Задача | Скрипт / Документ | Что получите |
| :--- | :--- | :--- |
| **Система, задержка, приватность, UWP и Steam** | [`Win11-System-Optimizer.ps1`](Win11-System-Optimizer.ps1) | 390+ проверок, единый бэкап, живая статистика и откат |
| **Оптимизация сети и сетевого адаптера** | [`Win11-Network-Optimizer.ps1`](Win11-Network-Optimizer.ps1) | Снижение джиттера без поломки DNS, VPN и Firewall |
| **Чистая установка и деблоат драйвера NVIDIA** | [`Win11-Nvidia-Debloater.ps1`](Win11-Nvidia-Debloater.ps1) | Драйвер без телеметрии + импорт `.nip` профиля |
| **Глубокая очистка кэшей, дампов и логов** | [`Win11-Cleaner.ps1`](Win11-Cleaner.ps1) | Освобождение гигабайтов на SSD с `-DryRun` и `-KeepShaders` |
| **Классическая панель задач StartAllBack** | [`Win11-StartAllBack-Config.ps1`](Win11-StartAllBack-Config.ps1) | Быстрый классический интерфейс с `.reg` бэкапом |
| **Подробный справочник параметров** | [`docs/TWEAKS.md`](docs/TWEAKS.md) | Полный разбор ключей реестра, служб и задач |
| **Архитектура бэкапа и отката** | [`docs/ROLLBACK.md`](docs/ROLLBACK.md) | Как устроен снимок и восстановление системы |

---

<a id="полный-список-твиков-что-делает-и-зачем"></a>
## 🛠️ Полный список твиков (что делает и зачем)

<details>
<summary><b>1. Ядро, GPU, планировщик и память (снижение input lag и стабильный фреймтайм)</b></summary>

- **GPU и вывод изображения:** включает HAGS (`HwSchMode = 2`), сохраняет MPO (удаляет `OverlayTestMode`, если отключён в чужой сборке), держит штатный FSO (`GameDVR_FSEBehavior = 0`, `GameDVR_FSEBehaviorMode = 2`), включает оптимизации для оконных игр (`SwapEffectUpgradeEnable=1;VRROptimizeEnable=0;`), безопасный TDR (`TdrLevel = 3`, `TdrDebugMode = 2`).
- **Планировщик и игровой режим:** `Win32PrioritySeparation = 38` (`0x26`), `SystemResponsiveness = 20`, `AllowAutoGameMode = 1`, `AutoGameModeEnabled = 1`.
- **Память и питание:** отключает `MemoryCompression` и `DisablePageCombining = 1` (только при ОЗУ `>= 32 ГБ`), отключает гибернацию и Fast Startup (`HiberbootEnabled = 0`, `HibernateEnabledDefault = 0`), отключает USB Selective Suspend и Energy Estimation.

</details>

<details>
<summary><b>2. Приватность, телеметрия, ИИ (Recall / Copilot) и деблоат</b></summary>

- **ИИ и Copilot:** отключает Windows Recall (`AllowRecallEnablement = 0`, `DisableAIDataAnalysis = 1`), Click to Do (`DisableClickToDo = 1`), а также ИИ в Paint (`DisableCocreator`, `DisableGenerativeFill`, `DisableImageCreator`).
- **Телеметрия и реклама:** `MaxTelemetryAllowed = 0`, `CEIPEnable = 0`, `DisableInventory = 1`, `DisableFileSyncNGSC = 1` (OneDrive), 10 ключей `ContentDeliveryManager`, 5 политик `CloudContent`, `Start_IrisRecommendations = 0`, `AutoApproveOSDumps = 0`.
- **Службы и задачи:** отключает фоновую телеметрию и лишние службы (`DiagTrack`, `dmwappushservice`, `WerSvc`, `SysMain`, `WSearch`, `MapsBroker`, `RetailDemo`, `RemoteRegistry`, `Fax`, `WpcMonSvc`, `XblAuthManager`, `XblGameSave`, `XboxNetApiSvc`, `XboxGipSvc` и др.) + 25+ задач планировщика, сохраняя Microsoft Store, Bluetooth, Wi-Fi и Брандмауэр.
- **UWP-деблоат:** удаляет предустановленный UWP-хлам (включая Xbox Overlay / Gaming Services), защищая Microsoft Store и активную сессию Windows Terminal.

</details>

<details>
<summary><b>3. Классический интерфейс, Steam, время и отклик оболочки</b></summary>

- **Классика Windows:** возвращает старое ПКМ-меню Windows 10 (`{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}`), классический Блокнот (`notepad.exe` — UWP-Блокнот удаляется только при наличии `System32\notepad.exe`), классический Photo Viewer (`PhotoViewer.dll`), отключает лишние анимации при сохранении чётких шрифтов (`DragFullWindows = 1`, `FontSmoothing = 2`).
- **Оптимизация Steam:** ставит проверенный x64 `NoSteamWebHelper` (`umpdc.dll`) без значков в трее, настраивает `localconfig.vdf`, отключает аппаратное ускорение WebView и автозапуск Steam.
- **Точное время:** выставляет часовой пояс и выполняет разовую SNTP-синхронизацию (UDP `123`: `time.cloudflare.com` / `time.windows.com` / `pool.ntp.org`) без фоновых задач.

</details>

<details>
<summary><b>4. Сеть, драйвер NVIDIA и глубокая очистка кэшей</b></summary>

- **Сеть (`Win11-Network-Optimizer.ps1`):** настраивает TCP/IP и параметры физического адаптера (`EEE`, энергосбережение, буферы/прерывания, NetBIOS/LLMNR/WPAD) без изменения DNS и без поломки VPN / обходов блокировок.
- **NVIDIA (`Win11-Nvidia-Debloater.ps1`):** чистая установка драйвера без телеметрических сервисов + импорт `.nip` профилей (`NV-Global-Gaming.nip`, `NV-Compatible.nip`, `NV-Minimal.nip`).
- **Очистка (`Win11-Cleaner.ps1`):** удаляет кэши шейдеров DirectX/NVIDIA/AMD (можно пропустить флагом `-KeepShaders`), `%TEMP%`, `Windows\Temp`, `thumbcache_*.db`, `CrashDumps`, `WER`, `SoftwareDistribution\Download`, кэши `Steam/Edge/Discord` и журналы Event Log — не затрагивая пароли, закладки и сессии браузеров.

</details>

---

<a id="как-работает-под-капотом"></a>
## ⚡ Как работает под капотом

<div align="center">
  <img src="assets/architecture.svg" width="100%" alt="Архитектура Win11 Gaming Optimizer"/>
</div>

---

<a id="откат-и-диагностика"></a>
## 🔄 Откат и диагностика

Все исходные параметры при первом запуске `-Mode Apply` сохраняются атомарно в `backups\backup_initial.json`. Чтобы вернуть реестр, службы, задачи планировщика, схему питания, гибернацию, сжатие памяти и файлы Steam в исходное состояние:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Rollback
```

---

<a id="теги-репозитория-topics"></a>
## 🏷️ Теги репозитория (Topics)

`windows-11` · `windows-optimizer` · `gaming-optimizer` · `latency-optimization` · `input-lag` · `powershell` · `windows-tweaks` · `debloat` · `nvidia` · `network-optimization` · `fps-boost` · `custom-windows` · `rollback` · `telemetry-blocker` · `gaming-pc`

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
