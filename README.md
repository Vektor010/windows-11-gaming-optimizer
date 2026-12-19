<div align="center">

<img src="assets/banner.gif" width="100%" alt="Win11 Gaming & Latency Optimizer Banner"/>

# ⚡ Win11 Gaming & Latency Optimizer

### Modular PowerShell 5.1 suite for Windows 11 — lower input lag, custom-build normalization, NVIDIA debloat, network tuning, cache cleanup & single-snapshot rollback

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](README.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](README.ru.md)
[![Release](https://img.shields.io/badge/Release-v1.0.0-10B981.svg?style=flat-square)](https://github.com/Vektor010/windows-11-gaming-optimizer/releases/latest)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%20.NET%204.8-00F0FF.svg?style=flat-square)](#-quick-start)
[![License](https://img.shields.io/badge/License-MIT-8B5CF6.svg?style=flat-square)](LICENSE)

<br/>

<img src="assets/divider.svg" width="100%" alt=""/>

</div>

<a id="toc"></a>
## 📑 Contents

- [🎯 Why This Optimizer](#-why-this-optimizer)
- [🚀 Quick Start](#-quick-start)
- [📦 Modules & Tasks](#-modules--tasks)
- [🛠️ Complete Tweaks Breakdown](#️-complete-tweaks-breakdown)
- [⚡ How It Works Under the Hood](#-how-it-works-under-the-hood)
- [🔄 Rollback & Troubleshooting](#-rollback--troubleshooting)
- [🏷️ GitHub Topics](#️-github-topics)

---

<a id="why-this-optimizer"></a>
## 🎯 Why This Optimizer

Most Windows 11 "tweakers" blindly overwrite keys, leave no way back, break VPN/DNS, or delete Microsoft Store. **Win11 Gaming & Latency Optimizer** is built around deterministic engineering:

- **390+ Live Verified Checks:** Every registry value, service, and task is read back after writing to confirm it actually stuck.
- **Custom Build Normalization:** Whether you run stock Windows 11 `24H2`/`25H2` or stripped custom builds, broken or altered settings are restored to predictable gaming defaults.
- **Zero-Breakage Guardrails:** DNS settings, Windows Firewall (`BFE`/`mpssvc`), Bluetooth, Wi-Fi, MPO, kernel timers, and Microsoft Store stay intact—VPNs, DPI bypass tools, and anti-cheats work out of the box.
- **Single Baseline Snapshot (`backup_initial.json`):** Only your true pre-tweak state is captured on the first `-Mode Apply` run and never overwritten on re-runs.

---

<a id="quick-start"></a>
## 🚀 Quick Start

1. Clone the repository and open **PowerShell** (`powershell.exe`) **as Administrator**:

```powershell
git clone https://github.com/Vektor010/windows-11-gaming-optimizer.git
cd windows-11-gaming-optimizer
```

2. Inspect your current system first without changing anything (**Audit Mode**):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit
```

3. Apply all system optimizations (creates `backups\backup_initial.json` on first run):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Apply
```

4. Run optional modules as needed (network tuning, cleaner dry-run, cleaner apply):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Network-Optimizer.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -DryRun
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1
```

---

<a id="modules--tasks"></a>
## 📦 Modules & Tasks

| Task | Script / Guide | What You Get |
| :--- | :--- | :--- |
| **Core OS, Latency, Privacy, UWP & Steam** | [`Win11-System-Optimizer.ps1`](Win11-System-Optimizer.ps1) | 390+ verified tweaks, single-snapshot backup, live statistics & rollback |
| **Network Stack & Adapter Tuning** | [`Win11-Network-Optimizer.ps1`](Win11-Network-Optimizer.ps1) | Lower latency/jitter while preserving DNS, VPNs, and Firewall |
| **Clean NVIDIA Driver & Telemetry Removal** | [`Win11-Nvidia-Debloater.ps1`](Win11-Nvidia-Debloater.ps1) | Telemetry-free driver install + `.nip` gaming profile import |
| **Deep Shader, Dump & Cache Cleaner** | [`Win11-Cleaner.ps1`](Win11-Cleaner.ps1) | Frees gigabytes of SSD space with `-DryRun` & `-KeepShaders` safety |
| **Classic Start Menu & Taskbar Layout** | [`Win11-StartAllBack-Config.ps1`](Win11-StartAllBack-Config.ps1) | Snappy StartAllBack configuration with automatic `.reg` backup |
| **Full Parameter Reference** | [`docs/TWEAKS.md`](docs/TWEAKS.md) | Complete registry keys, services, and tasks documentation |
| **Backup & Restore Guide** | [`docs/ROLLBACK.md`](docs/ROLLBACK.md) | Snapshot internals and step-by-step recovery |

---

<a id="complete-tweaks-breakdown"></a>
## 🛠️ Complete Tweaks Breakdown

<details>
<summary><b>1. Kernel, GPU, Scheduler & Memory (Lower Input Lag & Frame Pacing)</b></summary>

- **GPU & Display:** Enables HAGS (`HwSchMode = 2`), preserves MPO (removes `OverlayTestMode` if disabled by third-party builds), restores standard FSO (`GameDVR_FSEBehavior = 0`, `GameDVR_FSEBehaviorMode = 2`), enables Windowed Optimizations (`SwapEffectUpgradeEnable=1;VRROptimizeEnable=0;`), configures safe GPU TDR recovery (`TdrLevel = 3`, `TdrDebugMode = 2`).
- **Scheduler & Game Mode:** `Win32PrioritySeparation = 38` (`0x26`), `SystemResponsiveness = 20`, `AllowAutoGameMode = 1`, `AutoGameModeEnabled = 1`.
- **Memory & Power:** Disables `MemoryCompression` and `DisablePageCombining = 1` (only on `>= 32 GB` RAM), disables Hibernation and Fast Startup (`HiberbootEnabled = 0`, `HibernateEnabledDefault = 0`), disables USB Selective Suspend and Energy Estimation.

</details>

<details>
<summary><b>2. Privacy, Telemetry, AI & Bloatware Removal</b></summary>

- **AI & Copilot:** Disables Windows Recall (`AllowRecallEnablement = 0`, `DisableAIDataAnalysis = 1`), Click to Do (`DisableClickToDo = 1`), and Paint AI (`DisableCocreator`, `DisableGenerativeFill`, `DisableImageCreator`).
- **Telemetry & Ads:** `MaxTelemetryAllowed = 0`, `CEIPEnable = 0`, `DisableInventory = 1`, `DisableFileSyncNGSC = 1` (OneDrive policy), 10 `ContentDeliveryManager` ad flags, 5 `CloudContent` policies, `Start_IrisRecommendations = 0`, `AutoApproveOSDumps = 0`.
- **Services & Tasks:** Stops and disables telemetry/bloat services (`DiagTrack`, `dmwappushservice`, `WerSvc`, `SysMain`, `WSearch`, `MapsBroker`, `RetailDemo`, `RemoteRegistry`, `Fax`, `WpcMonSvc`, `XblAuthManager`, `XblGameSave`, `XboxNetApiSvc`, `XboxGipSvc`, etc.) + 25+ scheduled telemetry tasks while keeping Microsoft Store, Bluetooth, Wi-Fi, and Firewall active.
- **UWP Debloat:** Removes preinstalled bloatware (including Xbox overlay/Gaming Services) while protecting Microsoft Store and active Windows Terminal sessions.

</details>

<details>
<summary><b>3. Classic UX, Steam, Time Sync & Visual Responsiveness</b></summary>

- **Classic Windows UX:** Restores Classic Windows 10 right-click context menu (`{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}`), Classic `notepad.exe` (removes UWP package only when `System32\notepad.exe` exists), Classic Photo Viewer (`PhotoViewer.dll` if present), disables UI/DWM animations while keeping crisp fonts and window drag (`DragFullWindows = 1`, `FontSmoothing = 2`).
- **Steam Optimization:** Installs x64-verified `NoSteamWebHelper` (`umpdc.dll`) without tray clutter, configures `localconfig.vdf` low-overhead flags, disables Steam hardware web acceleration & autostart.
- **Time Sync:** Sets timezone and runs a one-shot UDP `123` SNTP sync (`time.cloudflare.com` / `time.windows.com` / `pool.ntp.org`) with zero background tasks.

</details>

<details>
<summary><b>4. Network, NVIDIA Debloat & Deep Cache Cleaner</b></summary>

- **Network (`Win11-Network-Optimizer.ps1`):** Tunes TCP/IP stack and physical NIC properties (`EEE`, power saving, interrupt/buffer tuning, NetBIOS/LLMNR/WPAD) without altering DNS or breaking VPN/DPI bypass tools.
- **NVIDIA (`Win11-Nvidia-Debloater.ps1`):** Installs clean NVIDIA drivers without telemetry containers and applies `.nip` profiles (`NV-Global-Gaming.nip`, `NV-Compatible.nip`, `NV-Minimal.nip`).
- **Cleaner (`Win11-Cleaner.ps1`):** Cleans DirectX/NVIDIA/AMD shader caches (skippable via `-KeepShaders`), `%TEMP%`, `Windows\Temp`, `thumbcache_*.db`, `CrashDumps`, `WER`, `SoftwareDistribution\Download`, `Steam/Edge/Discord` caches, and Event Logs without touching browser passwords, sessions, or bookmarks.

</details>

---

<a id="how-it-works"></a>
## ⚡ How It Works Under the Hood

<div align="center">
  <img src="assets/architecture.svg" width="100%" alt="Win11 Gaming Optimizer Architecture"/>
</div>

---

<a id="rollback--troubleshooting"></a>
## 🔄 Rollback & Troubleshooting

Every change made on your first `-Mode Apply` run is stored atomically in `backups\backup_initial.json`. To revert all registry keys, services, tasks, power plan, hibernation, memory compression, and Steam files back to their original state:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Rollback
```

---

<a id="github-topics"></a>
## 🏷️ GitHub Topics

`windows-11` · `windows-optimizer` · `gaming-optimizer` · `latency-optimization` · `input-lag` · `powershell` · `windows-tweaks` · `debloat` · `nvidia` · `network-optimization` · `fps-boost` · `custom-windows` · `rollback` · `telemetry-blocker` · `gaming-pc`

---

<div align="center">

### 🌐 Community, Updates & Socials · NexCore PC / Vektor010

> Subscribe to catch new utilities, configs, benchmarks, and updates:

[![Telegram](https://img.shields.io/badge/Telegram-%40nexcorepc-050814?style=for-the-badge&logo=telegram&logoColor=00F5FF)](https://t.me/nexcorepc/)
[![YouTube](https://img.shields.io/badge/YouTube-%40Skylake159-050814?style=for-the-badge&logo=youtube&logoColor=FF00E5)](https://www.youtube.com/@Skylake159/videos)
[![Steam](https://img.shields.io/badge/Steam-159rus-050814?style=for-the-badge&logo=steam&logoColor=BD00FF)](https://steamcommunity.com/id/159rus/)
[![GitHub](https://img.shields.io/badge/GitHub-Vektor010-050814?style=for-the-badge&logo=github&logoColor=00F0FF)](https://github.com/Vektor010)

<br>

<sub>If this repository helped your setup — drop a ⭐ Star and join our Telegram community!</sub>

</div>
