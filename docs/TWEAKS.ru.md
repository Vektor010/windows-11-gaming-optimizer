<div align="center">

# 🛠️ Подробный справочник твиков и архитектуры

[![Русский](https://img.shields.io/badge/Язык-Русский-00F0FF?style=for-the-badge&labelColor=0A0F1A)](TWEAKS.ru.md)
[![English](https://img.shields.io/badge/Language-English-8B5CF6?style=for-the-badge&labelColor=0A0F1A)](TWEAKS.md)
[![Back](https://img.shields.io/badge/Назад-README-10B981?style=for-the-badge&labelColor=0A0F1A)](../README.ru.md)

<br/>

<img src="../assets/divider.svg" width="100%" alt=""/>

</div>

## 1. `Win11-System-Optimizer.ps1` (390+ живых проверок)

### GPU, вывод изображения и задержка

| Раздел | Что выставляется | Зачем это нужно |
| :--- | :--- | :--- |
| **Планирование GPU** | `HwSchMode = 2` (HAGS включён) | Переносит планирование очереди рендера ближе к GPU для снижения задержек |
| **MPO и FSO** | `OverlayTestMode` удалён (MPO включён)<br/>`GameDVR_FSEBehavior = 0`, `GameDVR_FSEBehaviorMode = 2` | Сохраняет чистую композицию DWM и штатное поведение полноэкранных игр |
| **Оптимизации оконного режима** | `DirectXUserGlobalSettings`:<br/>`SwapEffectUpgradeEnable=1;VRROptimizeEnable=0;` | Оптимальный Flip-model вывод в полноэкранных играх без рамок |
| **Планировщик и Game Mode** | `Win32PrioritySeparation = 38` (`0x26`), `SystemResponsiveness = 10`<br/>`AllowAutoGameMode = 1`, `AutoGameModeEnabled = 1`, `ShowStartupPanel = 0` | Отдаёт приоритет активному окну игры без просадок звука и ввода |
| **Восстановление GPU (TDR)** | `TdrLevel = 3`, `TdrDebugMode = 2` | Защищает от мёртвого зависания видеодрайвера без сокрытия ошибок |
| **Память и питание** | `MemoryCompression = False`, `DisablePageCombining = 1` (`>= 32 ГБ`)<br/>`HibernateEnabled = 0`, `HibernateEnabledDefault = 0`, `HiberbootEnabled = 0`<br/>`EnergyEstimationEnabled = 0` | Убирает фоновую нагрузку CPU на сжатие страниц памяти и сон диска |

### ИИ, приватность, телеметрия и безопасность

| Раздел | Что выставляется | Зачем это нужно |
| :--- | :--- | :--- |
| **Windows Recall и ИИ** | `AllowRecallEnablement = 0`, `DisableAIDataAnalysis = 1`<br/>`DisableClickToDo = 1`, Paint AI (`DisableCocreator`, `DisableGenerativeFill`, `DisableImageCreator`) | Запрещает фоновую индексацию экрана, снимки ИИ и нейрофункции Paint |
| **Телеметрия и диагностика** | `MaxTelemetryAllowed = 0`, `CEIPEnable = 0`, `DisableInventory = 1`<br/>`AllowDeviceNameInTelemetry = 0`, `DoNotShowFeedbackNotifications = 1`<br/>`LimitDiagnosticLogCollection = 1`, `LimitDumpCollection = 1`<br/>`DisableFileSyncNGSC = 1`, `NumberOfSIUFInPeriod = 0` | Отключает каналы диагностики ОС, запросы отзывов и синхронизацию OneDrive |
| **Реклама, советы и Spotlight** | `10` ключей `ContentDeliveryManager` (`0`), `5` политик `CloudContent` (`1`)<br/>`DisableWindowsSpotlightFeatures = 1`, `Start_IrisRecommendations = 0` | Убирает рекомендации в меню «Пуск», рекламу и тихую установку приложений |
| **Безопасность и удалёнка** | `fDenyTSConnections = 1`, `fAllowToGetHelp = 0`, `fAllowUnsolicited = 0`<br/>`DisablePasswordReveal = 1`, `DisableLocationScripting = 1`<br/>`AllowBuildPreview = 0`, `DontOfferThroughWUAU = 1`, `DontReportInfectionInformation = 1` | Отключает удалённый рабочий стол/помощь, Insider-сборки и предложения MRT |

### Службы, деблоат, классический UI и Steam

| Раздел | Что выставляется | Зачем это нужно |
| :--- | :--- | :--- |
| **Отключаемые службы** | `WSearch`, `DiagTrack`, `dmwappushservice`, `WerSvc`, `SysMain`, `MapsBroker`<br/>`RetailDemo`, `RemoteRegistry`, `Fax`, `wisvc`, `lfsvc`, `WbioSrvc`, `TrkWks`<br/>`edgeupdate`, `WMPNetworkSvc`, `diagnosticshub.standardcollector.service`<br/>`InventorySvc`, `ADPSvc`, `whesvc`, `wuqisvc`, `PushToInstall`, `CscService`<br/>`fhsvc`, `WpcMonSvc`, `XblAuthManager`, `XblGameSave`, `XboxNetApiSvc`, `XboxGipSvc` | Останавливает фоновую индексацию, телеметрию и службы Xbox (`edgeupdatem` и `MicrosoftEdgeElevationService` переведены в `Stopped` + `Manual`) |
| **Сохраняемые службы** | Microsoft Store (`wuauserv`, `ClipSVC`), Брандмауэр (`BFE`, `mpssvc`)<br/>Bluetooth, Wi-Fi и драйверы античитов | Сохраняет магазин приложений, сеть и стабильную работу античитов |
| **Классический UI и деблоат** | Старое ПКМ-меню Windows 10 (`{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}`)<br/>Классический `notepad.exe` (`UseFilter = 0`; UWP удаляется только при наличии `System32\notepad.exe`)<br/>Классический `PhotoViewer.dll` (при наличии) | Моментальный классический интерфейс без поломки отсутствующих компонентов на урезанных сборках |
| **Steam и точное время** | x64 `NoSteamWebHelper` (`umpdc.dll` + `umpdc_system.dll`), `localconfig.vdf`<br/>Часовой пояс + разовая SNTP-синхронизация UDP `123` (`time.cloudflare.com`, `time.windows.com`, `pool.ntp.org`) | Убирает жор ОЗУ браузером Steam в игре без иконки в трее; точные часы без фоновых задач |

## 2. Дополнительные модули

| Скрипт | Что выставляется | Зачем это нужно |
| :--- | :--- | :--- |
| **`Win11-Network-Optimizer.ps1`** | Тюнинг TCP/IP стека и физического адаптера (`EEE`, энергосбережение, буферы, прерывания, NetBIOS/LLMNR/WPAD) | Снижает сетевые задержки при сохранении DNS и правил Брандмауэра |
| **`Win11-Nvidia-Debloater.ps1`** | Чистая установка драйвера NVIDIA без телеметрии + импорт `NV-Global-Gaming.nip` | Убирает лишние фоновые контейнеры и задаёт чистый 3D-профиль |
| **`Win11-Cleaner.ps1`** | Очистка шейдеров `D3DSCache`, `NVIDIA`, `AMD` (`-KeepShaders`), `%TEMP%`, `Windows\Temp`, `thumbcache_*.db`, `CrashDumps`, `WER`, `SoftwareDistribution\Download`, кэшей `Steam/Edge/Discord`, Event Logs (`-DryRun`, `-IncludeRecycleBin`) | Безопасно освобождает место на SSD без удаления паролей, закладок и сессий браузеров |
| **`Win11-StartAllBack-Config.ps1`** | Идемпотентная настройка панели задач и Проводника StartAllBack с режимами `-Mode Audit` / `-Mode Apply` и перезапуском Explorer | Быстрый классический интерфейс с проверкой записи |
| **`MSI-Afterburner-Moi.ps1`** | Устанавливает и настраивает MSI Afterburner + RTSS (датчики `CPU0–CPU7`, `EnableOSD=0`, хоткей `Alt+1`, `EnableServer=0`, античит-исключения) | Готовый поядерный OSD-мониторинг без лишнего фонового RTSS |
| **`Install_Russian_Windows.bat`** | Временно запускает службы пакетов, ставит `ru-RU` (`Install-Language` или `LXP .appx`), настраивает раскладки/локаль и затем отключает обратно лишние службы Store/Xbox | Чистая установка русского языка на обычные и урезанные сборки Windows 11 |
