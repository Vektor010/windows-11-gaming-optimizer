# Подробный справочник твиков и архитектуры

[English](TWEAKS.md) · **Русский** · [Назад к README.ru.md](../README.ru.md)

## 1. `Win11-System-Optimizer.ps1` (390+ проверок с повторным чтением)
- **GPU, вывод изображения и задержка:**
  - `HwSchMode = 2` (аппаратное планирование GPU / HAGS включено)
  - MPO сохранён (удаляется `OverlayTestMode`, если был отключён сторонней сборкой)
  - Штатный FSO Windows 11 (`GameDVR_FSEBehavior=0`, `GameDVR_FSEBehaviorMode=2`)
  - `DirectXUserGlobalSettings`: `SwapEffectUpgradeEnable=1;VRROptimizeEnable=0;`
  - `Win32PrioritySeparation = 38` (`0x26`), `SystemResponsiveness = 20`, `AllowAutoGameMode = 1`, `AutoGameModeEnabled = 1`, `ShowStartupPanel = 0`
  - `TdrLevel = 3`, `TdrDebugMode = 2` (безопасное восстановление видеодрайвера без маскировки ошибок)
  - `DisablePageCombining = 1` (только при объёме ОЗУ `>= 32 ГБ`)
  - `MemoryCompression` отключено для снятия нагрузки CPU на сжатие страниц памяти
  - `HibernateEnabled = 0`, `HibernateEnabledDefault = 0`, `HiberbootEnabled = 0`, `EnergyEstimationEnabled = 0`
- **ИИ, приватность, телеметрия и безопасность:**
  - Отключение Windows Recall и Click to Do (`AllowRecallEnablement = 0`, `DisableAIDataAnalysis = 1`, `DisableClickToDo = 1`), отключение ИИ в Paint (`DisableCocreator = 1`, `DisableGenerativeFill = 1`, `DisableImageCreator = 1`).
  - Отключение телеметрии (`MaxTelemetryAllowed = 0`, `CEIPEnable = 0`, `DisableInventory = 1`, `AllowDeviceNameInTelemetry = 0`, `DoNotShowFeedbackNotifications = 1`, `LimitDiagnosticLogCollection = 1`, `LimitDumpCollection = 1`, `DisableFileSyncNGSC = 1`, `NumberOfSIUFInPeriod = 0`).
  - Отключение рекламы, советов и Spotlight (`10` ключей `ContentDeliveryManager`, `5` политик `CloudContent`, `DisableWindowsSpotlightFeatures = 1`, `Start_IrisRecommendations = 0`).
  - Отключение Remote Desktop / Remote Assistance (`fDenyTSConnections = 1`, `fAllowToGetHelp = 0`, `fAllowUnsolicited = 0`), кнопки показа пароля (`DisablePasswordReveal = 1`), Location Scripting (`DisableLocationScripting = 1`), Preview Builds (`AllowBuildPreview = 0`) и MRT-предложений через WU (`DontOfferThroughWUAU = 1`, `DontReportInfectionInformation = 1`).
- **Службы и планировщик задач:**
  - Отключение `WSearch`, `DiagTrack`, `dmwappushservice`, `WerSvc`, `SysMain`, `MapsBroker`, `RetailDemo`, `RemoteRegistry`, `Fax`, `wisvc`, `lfsvc`, `WbioSrvc`, `TrkWks`, `edgeupdate`, `WMPNetworkSvc`, `diagnosticshub.standardcollector.service`, `InventorySvc`, `ADPSvc`, `whesvc`, `wuqisvc`, `PushToInstall`, `CscService`, `fhsvc`, `WpcMonSvc`, `XblAuthManager`, `XblGameSave`, `XboxNetApiSvc`, `XboxGipSvc`.
  - `edgeupdatem` и `MicrosoftEdgeElevationService` переведены в `Stopped` + `Manual`.
  - Microsoft Store (`wuauserv`/`ClipSVC`), Брандмауэр (`BFE`/`mpssvc`), Bluetooth, Wi-Fi и античиты сохраняются рабочими.
- **Классический UI, UWP-деблоат, Steam и время:**
  - Старое ПКМ-меню Windows 10 (`{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}`), классический Блокнот (`UseFilter = 0`, удаление `Microsoft.WindowsNotepad` только при наличии `System32\notepad.exe`) и классический Photo Viewer (`PhotoViewer.dll` при наличии).
  - Тихий `NoSteamWebHelper` (`umpdc.dll` + `umpdc_system.dll`) без иконки в трее и оптимизация `localconfig.vdf`.
  - Настройка часового пояса и разовая SNTP-синхронизация (UDP `123`) без фоновых задач.

## 2. `Win11-Network-Optimizer.ps1`
- Оптимизирует TCP/IP стек и параметры физического сетевого адаптера (`EEE`, энергосбережение, буферы, прерывания, NetBIOS/LLMNR/WPAD) с сохранением DNS и правил Брандмауэра.

## 3. `Win11-Nvidia-Debloater.ps1`
- Чистая установка драйвера NVIDIA без телеметрии + импорт `.nip` профилей (`NV-Global-Gaming.nip`, `NV-Compatible.nip`, `NV-Minimal.nip`).

## 4. `Win11-Cleaner.ps1`
- Очистка кэшей шейдеров (`D3DSCache`, `NVIDIA`, `AMD` — пропускается флагом `-KeepShaders`), `%TEMP%`, `Windows\Temp`, `thumbcache_*.db`, `CrashDumps`, `WER`, `SoftwareDistribution\Download`, кэшей `Steam/Edge/Discord` и журналов Event Log (`wevtutil`).
- Поддерживает `-DryRun` и `-IncludeRecycleBin`, не затрагивает пароли, закладки и сессии браузеров.

## 5. `Win11-StartAllBack-Config.ps1`
- Перед применением настроек StartAllBack создаёт `.reg` бэкап с меткой времени.
