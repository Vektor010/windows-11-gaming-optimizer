<div align="center">

# 🛠️ Detailed Tweaks & Architecture Reference

[![English](https://img.shields.io/badge/Language-English-00F0FF?style=for-the-badge&labelColor=0A0F1A)](TWEAKS.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6?style=for-the-badge&labelColor=0A0F1A)](TWEAKS.ru.md)
[![Back](https://img.shields.io/badge/Back-README-10B981?style=for-the-badge&labelColor=0A0F1A)](../README.md)

<br/>

<img src="../assets/divider.svg" width="100%" alt=""/>

</div>

## 1. `Win11-System-Optimizer.ps1` (390+ Live Checks)

### GPU, Display & Latency

| Area | Applied Configuration | Why It Matters |
| :--- | :--- | :--- |
| **GPU Scheduling** | `HwSchMode = 2` (HAGS enabled) | Moves GPU scheduling closer to hardware to lower queue latency |
| **MPO & FSO** | `OverlayTestMode` removed (MPO enabled)<br/>`GameDVR_FSEBehavior = 0`, `GameDVR_FSEBehaviorMode = 2` | Restores clean DWM overlay composition and standard FSO flip behavior |
| **Windowed Optimizations** | `DirectXUserGlobalSettings`:<br/>`SwapEffectUpgradeEnable=1;VRROptimizeEnable=0;` | Optimal DXGI flip-model presentation in borderless/windowed games |
| **Scheduler & Game Mode** | `Win32PrioritySeparation = 38` (`0x26`), `SystemResponsiveness = 10`<br/>`AllowAutoGameMode = 1`, `AutoGameModeEnabled = 1`, `ShowStartupPanel = 0` | Prioritizes foreground game threads without starving background audio/input |
| **GPU TDR Recovery** | `TdrLevel = 3`, `TdrDebugMode = 2` | Prevents silent GPU hangs while preserving safe driver recovery |
| **Memory & Power** | `MemoryCompression = False`, `DisablePageCombining = 1` (`>= 32 GB`)<br/>`HibernateEnabled = 0`, `HibernateEnabledDefault = 0`, `HiberbootEnabled = 0`<br/>`EnergyEstimationEnabled = 0` | Eliminates CPU memory-compression overhead and Fast Startup sleep stalls |

### AI, Privacy, Telemetry & Security

| Area | Applied Configuration | Why It Matters |
| :--- | :--- | :--- |
| **Windows Recall & AI** | `AllowRecallEnablement = 0`, `DisableAIDataAnalysis = 1`<br/>`DisableClickToDo = 1`, Paint AI (`DisableCocreator`, `DisableGenerativeFill`, `DisableImageCreator`) | Stops background screen indexing, AI snapshots, and generative Paint bloat |
| **Telemetry & Diagnostics** | `MaxTelemetryAllowed = 0`, `CEIPEnable = 0`, `DisableInventory = 1`<br/>`AllowDeviceNameInTelemetry = 0`, `DoNotShowFeedbackNotifications = 1`<br/>`LimitDiagnosticLogCollection = 1`, `LimitDumpCollection = 1`<br/>`DisableFileSyncNGSC = 1`, `NumberOfSIUFInPeriod = 0` | Blocks OS telemetry pipelines, feedback popups, and OneDrive policy sync |
| **Ads, Tips & Spotlight** | `10` `ContentDeliveryManager` keys (`0`), `5` `CloudContent` policies (`1`)<br/>`DisableWindowsSpotlightFeatures = 1`, `Start_IrisRecommendations = 0` | Removes Start menu recommendations, ads, and silent app installations |
| **Security & Remote Access** | `fDenyTSConnections = 1`, `fAllowToGetHelp = 0`, `fAllowUnsolicited = 0`<br/>`DisablePasswordReveal = 1`, `DisableLocationScripting = 1`<br/>`AllowBuildPreview = 0`, `DontOfferThroughWUAU = 1`, `DontReportInfectionInformation = 1` | Disables Remote Desktop/Assistance, Insider previews, and MRT WU offers |

### Services, Debloat, Classic UX & Steam

| Area | Applied Configuration | Why It Matters |
| :--- | :--- | :--- |
| **Disabled Services** | `WSearch`, `DiagTrack`, `dmwappushservice`, `WerSvc`, `SysMain`, `MapsBroker`<br/>`RetailDemo`, `RemoteRegistry`, `Fax`, `wisvc`, `lfsvc`, `WbioSrvc`, `TrkWks`<br/>`edgeupdate`, `WMPNetworkSvc`, `diagnosticshub.standardcollector.service`<br/>`InventorySvc`, `ADPSvc`, `whesvc`, `wuqisvc`, `PushToInstall`, `CscService`<br/>`fhsvc`, `WpcMonSvc`, `XblAuthManager`, `XblGameSave`, `XboxNetApiSvc`, `XboxGipSvc` | Stops background indexing, telemetry, and Xbox service overhead (`edgeupdatem` & `MicrosoftEdgeElevationService` kept `Stopped` + `Manual`) |
| **Preserved Core Services** | Microsoft Store (`wuauserv`, `ClipSVC`), Firewall (`BFE`, `mpssvc`)<br/>Bluetooth, Wi-Fi, and anti-cheat drivers | Keeps OS updates for Store, networking, and competitive anti-cheats working |
| **Classic UX & Debloat** | Win10 right-click menu (`{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}`)<br/>Classic `notepad.exe` (`UseFilter = 0`; removes UWP only if `System32\notepad.exe` exists)<br/>Classic `PhotoViewer.dll` (when present) | Instant classic desktop shell without breaking missing binaries on custom builds |
| **Steam & Time Sync** | x64 `NoSteamWebHelper` (`umpdc.dll` + `umpdc_system.dll`), `localconfig.vdf`<br/>Timezone + one-shot UDP `123` SNTP (`time.cloudflare.com`, `time.windows.com`, `pool.ntp.org`) | Frees Steam CEF RAM during games without tray clutter; accurate clock with zero background tasks |

## 2. Companion Modules

| Script | Applied Configuration | Why It Matters |
| :--- | :--- | :--- |
| **`Win11-Network-Optimizer.ps1`** | Tunes TCP/IP stack and physical NIC (`EEE`, power saving, buffers, interrupts, NetBIOS/LLMNR/WPAD) | Reduces network jitter while preserving DNS settings and Firewall rules |
| **`Win11-Nvidia-Debloater.ps1`** | Clean NVIDIA driver installation without telemetry + imports `NV-Global-Gaming.nip` | Removes telemetry containers and applies deterministic 3D settings |
| **`Win11-Cleaner.ps1`** | Cleans `D3DSCache`, `NVIDIA`, `AMD` shaders (`-KeepShaders`), `%TEMP%`, `Windows\Temp`, `thumbcache_*.db`, `CrashDumps`, `WER`, `SoftwareDistribution\Download`, `Steam/Edge/Discord` caches, Event Logs (`-DryRun`, `-IncludeRecycleBin`) | Frees SSD space safely without touching passwords, bookmarks, or browser sessions |
| **`Win11-StartAllBack-Config.ps1`** | Idempotent StartAllBack taskbar/Explorer config with `-Mode Audit` / `-Mode Apply` verification and Explorer restart | Clean classic shell with safe read-back checks |
| **`MSI-Afterburner-Moi.ps1`** | Installs & configures MSI Afterburner + RTSS (`CPU0–CPU7` sensors, `EnableOSD=0`, `Alt+1` toggle, `EnableServer=0`, anti-cheat exclusions) | Ready-to-use per-core OSD monitoring without background RTSS clutter |
| **`Install_Russian_Windows.bat`** | Temporarily enables package services, installs `ru-RU` (`Install-Language` or `LXP .appx`), sets `ru-RU` UI/system locale & layouts, then disables temporary Store/Xbox services | Clean Russian localization on stock and stripped Windows 11 builds |
