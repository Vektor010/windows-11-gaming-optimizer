# Detailed Tweaks & Architecture Reference

**English** · [Русский](TWEAKS.ru.md) · [Back to README](../README.md)

## 1. `Win11-System-Optimizer.ps1` (390+ Live Checks)
- **GPU, Display & Latency:**
  - `HwSchMode = 2` (Hardware-Accelerated GPU Scheduling enabled)
  - `MPO` preserved (removes `OverlayTestMode` if disabled by third-party builds)
  - `FSO` standard Windows 11 defaults (`GameDVR_FSEBehavior=0`, `GameDVR_FSEBehaviorMode=2`)
  - `DirectXUserGlobalSettings`: `SwapEffectUpgradeEnable=1;VRROptimizeEnable=0;`
  - `Win32PrioritySeparation = 38` (`0x26`), `SystemResponsiveness = 20`, `AllowAutoGameMode = 1`, `AutoGameModeEnabled = 1`, `ShowStartupPanel = 0`
  - `TdrLevel = 3`, `TdrDebugMode = 2` (prevents silent GPU hang without masking driver resets)
  - `DisablePageCombining = 1` (applied conditionally when RAM >= 32 GB)
  - `MemoryCompression` disabled to eliminate CPU compression overhead on 32+ GB systems
  - `HibernateEnabled = 0`, `HibernateEnabledDefault = 0`, `HiberbootEnabled = 0`, `EnergyEstimationEnabled = 0`
- **AI, Privacy, Telemetry & Security:**
  - Disables Windows Recall & Click to Do (`AllowRecallEnablement = 0`, `DisableAIDataAnalysis = 1`, `DisableClickToDo = 1`) and Paint AI (`DisableCocreator = 1`, `DisableGenerativeFill = 1`, `DisableImageCreator = 1`).
  - Disables telemetry (`MaxTelemetryAllowed = 0`, `CEIPEnable = 0`, `DisableInventory = 1`, `AllowDeviceNameInTelemetry = 0`, `DoNotShowFeedbackNotifications = 1`, `LimitDiagnosticLogCollection = 1`, `LimitDumpCollection = 1`, `DisableFileSyncNGSC = 1`, `NumberOfSIUFInPeriod = 0`).
  - Disables ads, suggestions, and Spotlight (`10` `ContentDeliveryManager` keys, `5` `CloudContent` policies, `DisableWindowsSpotlightFeatures = 1`, `Start_IrisRecommendations = 0`).
  - Disables Remote Desktop/Assistance (`fDenyTSConnections = 1`, `fAllowToGetHelp = 0`, `fAllowUnsolicited = 0`), Password Reveal (`DisablePasswordReveal = 1`), Location Scripting (`DisableLocationScripting = 1`), Preview Builds (`AllowBuildPreview = 0`), and MRT WU offers (`DontOfferThroughWUAU = 1`, `DontReportInfectionInformation = 1`).
- **Services & Scheduled Tasks:**
  - Disables `WSearch`, `DiagTrack`, `dmwappushservice`, `WerSvc`, `SysMain`, `MapsBroker`, `RetailDemo`, `RemoteRegistry`, `Fax`, `wisvc`, `lfsvc`, `WbioSrvc`, `TrkWks`, `edgeupdate`, `WMPNetworkSvc`, `diagnosticshub.standardcollector.service`, `InventorySvc`, `ADPSvc`, `whesvc`, `wuqisvc`, `PushToInstall`, `CscService`, `fhsvc`, `WpcMonSvc`, `XblAuthManager`, `XblGameSave`, `XboxNetApiSvc`, `XboxGipSvc`.
  - Sets `edgeupdatem` & `MicrosoftEdgeElevationService` to `Stopped` + `Manual`.
  - Keeps Microsoft Store (`wuauserv`/`ClipSVC`), Windows Firewall (`BFE`/`mpssvc`), Bluetooth, Wi-Fi, and anti-cheats intact.
- **Classic UX, Debloat, Steam & Time:**
  - Restores **Classic Windows 10 Context Menu** (`{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}`), **Classic Notepad** (`UseFilter = 0`, removes `Microsoft.WindowsNotepad` only when `System32\notepad.exe` exists), and **Classic Photo Viewer** (`PhotoViewer.dll` if present).
  - Installs x64-verified `NoSteamWebHelper` (`umpdc.dll` + `umpdc_system.dll`) silently without tray clutter and tunes `localconfig.vdf`.
  - Sets timezone and runs a one-shot SNTP check (`time.cloudflare.com` / `time.windows.com` / `pool.ntp.org`, UDP `123`) with zero background tasks.

## 2. `Win11-Network-Optimizer.ps1`
- Configures TCP/IP parameters and physical NIC properties (`EEE`, power saving, interrupt/buffer tuning, NetBIOS/LLMNR/WPAD) while preserving DNS settings, VPNs, and firewall rules.

## 3. `Win11-Nvidia-Debloater.ps1`
- Clean NVIDIA driver setup without telemetry bloat + `.nip` gaming profile import (`NV-Global-Gaming.nip`, `NV-Compatible.nip`, `NV-Minimal.nip`).

## 4. `Win11-Cleaner.ps1`
- Cleans shader caches (`D3DSCache`, `NVIDIA`, `AMD` — skippable via `-KeepShaders`), `%TEMP%`, `Windows\Temp`, `thumbcache_*.db`, `CrashDumps`, `WER`, `SoftwareDistribution\Download`, `Steam/Edge/Discord` cache folders, and Event Logs (`wevtutil`).
- Supports `-DryRun` size estimation and `-IncludeRecycleBin` opt-in without touching browser passwords, sessions, or bookmarks.

## 5. `Win11-StartAllBack-Config.ps1`
- Exports a timestamped `.reg` backup before applying classic StartAllBack taskbar/Explorer preferences.
