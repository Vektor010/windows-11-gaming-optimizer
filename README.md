<div align="center">

<img src="assets/banner.gif" width="100%" alt="Windows 11 Gaming Optimizer Banner"/>

# ⚡ Win11 Gaming & Latency Optimizer (2026)

### Open-source PowerShell optimizer for Windows 11 — lower input lag, Windows tweaks, NVIDIA optimization, network tuning, shader cleanup, and single-snapshot rollback

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](README.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](README.ru.md)
[![Release](https://img.shields.io/github/v/release/Vektor010/windows-11-gaming-optimizer?style=flat-square&color=10B981)](https://github.com/Vektor010/windows-11-gaming-optimizer/releases/latest)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%20.NET%204.8-00F0FF.svg?style=flat-square)](#-quick-start)
[![License](https://img.shields.io/badge/License-MIT-8B5CF6.svg?style=flat-square)](LICENSE)

<br/>

<img src="assets/stats_card.svg" width="100%" alt="Optimizer Stats"/>

<br/>

<img src="assets/divider.svg" width="100%" alt=""/>

</div>

<a id="toc"></a>
## 📑 Contents

- [🎯 Why Use This Optimizer](#-why-use-this-optimizer)
- [🚀 Quick Start (3 Steps)](#-quick-start)
- [📦 5 Modular Scripts](#-5-modular-scripts)
- [🛠️ Complete Tweaks Breakdown](#️-complete-tweaks-breakdown)
- [⚡ Architecture & Pipeline](#-architecture--pipeline)
- [🔄 Safe Rollback](#-safe-rollback)
- [❓ FAQ & Compatibility](#-faq--compatibility)
- [🏷️ Search Tags (Topics)](#️-search-tags-topics)

---

<a id="why-use-this-optimizer"></a>
## 🎯 Why Use This Optimizer

> [!TIP]
> Built for **stock Windows 11 (24H2 / 25H2 / 26H2)** and **custom stripped builds**—automatically detects altered registry keys, enforces verified gaming defaults, and keeps **Firewall, Bluetooth, Wi-Fi, Anti-Cheats, and Microsoft Store** working.

| Feature | Win11 Gaming Optimizer | Generic Tweakers |
| :--- | :---: | :---: |
| **Pure PowerShell 5.1 (100% Open Source)** | ✅ Yes | ❌ Closed EXE |
| **Read-Back Verification (`Audit` / `Apply`)** | ✅ 390+ Live Checks | ❌ Blind Writes |
| **Single Initial Snapshot (`backup_initial.json`)** | ✅ Never Overwritten | ❌ Partial |
| **Firewall, Anti-Cheats & Store Safe** | ✅ Preserved | ❌ Often Broken |

<br/>

<table>
<tr>
<td width="50%" align="center">
  <b>🔴 BEFORE: Stock / Overloaded Build</b><br/><br/>
  <img src="assets/before_bloat.jpg" width="100%" alt="Before Windows 11 Optimization"/>
</td>
<td width="50%" align="center">
  <b>🟢 AFTER: Verified &amp; Decluttered State</b><br/><br/>
  <img src="assets/after_optimized.jpg" width="100%" alt="After Windows 11 Optimization"/>
</td>
</tr>
</table>

> *Note: The Before / After renders above are illustrative 3D visuals of system clutter vs. clean state, not FPS benchmark captures.*

<div align="center">
  <img src="assets/before_after.svg" width="100%" alt="Before vs After 60fps Architecture"/>
</div>

---

<a id="quick-start"></a>
## 🚀 Quick Start

**For Beginners (Safe 3-Step Flow):**
1. Download **`Win11-Gaming-Optimizer-v1.0.1.zip`** from [**Releases → Latest**](https://github.com/Vektor010/windows-11-gaming-optimizer/releases/latest) (extract it and read `README_START.txt`), or clone via Git, then open **PowerShell** (`powershell.exe`) **as Administrator**:

```powershell
git clone https://github.com/Vektor010/windows-11-gaming-optimizer.git
cd windows-11-gaming-optimizer
```

2. Preview all checks without modifying anything (**Audit Mode**):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit
```

3. Apply optimizations (automatically saves `backups\backup_initial.json` on first run):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Apply
```

**For Engineers & Power Users (Optional Modules & Flags):**

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Network-Optimizer.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -DryRun
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -KeepShaders
```

> Both `Win11-System-Optimizer.ps1` and `Win11-Cleaner.ps1` auto-detect your Windows UI language (`-Lang Auto`), or accept `-Lang EN` / `-Lang RU`.

---

<a id="5-modular-scripts"></a>
## 📦 5 Modular Scripts

| Script | Primary Goal | Key Capability |
| :--- | :--- | :--- |
| **[`Win11-System-Optimizer.ps1`](Win11-System-Optimizer.ps1)** | Core Windows 11 tuning | GPU/CPU scheduling, privacy, debloat, Steam, classic UX, rollback |
| **[`Win11-Network-Optimizer.ps1`](Win11-Network-Optimizer.ps1)** | Lower ping & jitter | TCP/IP & NIC offload tuning while keeping Firewall active |
| **[`Win11-Nvidia-Debloater.ps1`](Win11-Nvidia-Debloater.ps1)** | Clean NVIDIA driver | Strips NVIDIA telemetry & imports `.nip` gaming profiles |
| **[`Win11-Cleaner.ps1`](Win11-Cleaner.ps1)** | Deep cache & dump cleaner | Cleans shaders, `%TEMP%`, WER, CrashDumps & app caches (`-DryRun`) |
| **[`Win11-StartAllBack-Config.ps1`](Win11-StartAllBack-Config.ps1)** | Classic desktop shell | Fast StartAllBack taskbar/Explorer config with `.reg` backup |

---

<a id="complete-tweaks-breakdown"></a>
## 🛠️ Complete Tweaks Breakdown

### 🖥️ 1. System Optimization (`Win11-System-Optimizer.ps1`)

<div align="center">
  <img src="assets/system_optimization.gif" width="100%" alt="System Optimization 3D AI Animation"/>
</div>

| Area | Applied Configuration | Why It Matters |
| :--- | :--- | :--- |
| **Memory & Power** | `MemoryCompression = False`, `DisablePageCombining = 1` (`>= 32 GB`), Fast Startup/Hibernation off | Eliminates background CPU compression & disk sleep overhead |
| **Classic Windows UX** | Classic Win10 right-click menu, Classic `notepad.exe` (when `System32\notepad.exe` exists), `PhotoViewer.dll`, zero UI animations | Instant menu & window response without visual delay |
| **Steam & Time Sync** | Silent `NoSteamWebHelper` (`umpdc.dll`, zero tray icon), `localconfig.vdf` flags, one-shot UDP `123` SNTP sync | Stops Steam browser RAM/CPU spikes during games and keeps clock accurate |

### 🎮 2. Gaming Performance & Frame Pacing

<div align="center">
  <img src="assets/gaming_performance.gif" width="100%" alt="Gaming Performance 3D AI Animation"/>
</div>

| Area | Applied Configuration | Why It Matters |
| :--- | :--- | :--- |
| **GPU Scheduling & MPO** | `HwSchMode = 2`, MPO enabled (`OverlayTestMode` removed) | Lowers render queue latency & prevents DWM overlay stutters |
| **Fullscreen & Windowed** | Default FSO (`0` / `2`), `SwapEffectUpgradeEnable=1;VRROptimizeEnable=0;` | Optimal flip-model latency in borderless & windowed games |
| **CPU Scheduler & Game Mode** | `Win32PrioritySeparation = 38`, `SystemResponsiveness = 20`, `AllowAutoGameMode = 1` | Prioritizes active foreground game threads for steadier 1% lows |

### 🌐 3. Network & Latency (`Win11-Network-Optimizer.ps1`)

<div align="center">
  <img src="assets/network_latency.gif" width="100%" alt="Network and Latency 3D AI Animation"/>
</div>

| Area | Applied Configuration | Why It Matters |
| :--- | :--- | :--- |
| **Network Stack & NIC** | Disables NIC energy saving (`EEE`), NetBIOS, LLMNR, WPAD; tunes buffers & interrupts | Reduces micro-jitter and packet delay with Firewall intact |

### 🟢 4. NVIDIA Optimization (`Win11-Nvidia-Debloater.ps1`)

<div align="center">
  <img src="assets/nvidia_optimization.gif" width="100%" alt="NVIDIA Optimization 3D AI Animation"/>
</div>

| Area | Applied Configuration | Why It Matters |
| :--- | :--- | :--- |
| **GPU Driver & TDR** | Clean install without telemetry services, `TdrLevel = 3`, `TdrDebugMode = 2`, `NV-Global-Gaming.nip` | Removes background NVIDIA containers and enforces clean 3D defaults |

### 🛡️ 5. Privacy, Security & Deep Cleaner (`Win11-Cleaner.ps1`)

<div align="center">
  <img src="assets/privacy_security.gif" width="100%" alt="Privacy Security and Cleaner 3D AI Animation"/>
</div>

| Area | Applied Configuration | Why It Matters |
| :--- | :--- | :--- |
| **AI, Recall & Copilot** | `AllowRecallEnablement = 0`, `DisableAIDataAnalysis = 1`<br/>`DisableClickToDo = 1`, Paint AI policies off | Stops background screen indexing and AI snapshots |
| **Telemetry & Ads** | `MaxTelemetryAllowed = 0`, `CEIPEnable = 0`<br/>`10` `ContentDeliveryManager` + `5` `CloudContent` keys | Removes OS telemetry, ads, tips, and forced app suggestions |
| **Services & UWP Bloat** | Disables `DiagTrack`, `SysMain`, `WerSvc`, `WSearch`, `WpcMonSvc`<br/>Xbox services (`XblAuthManager`, `XblGameSave`, `XboxNetApiSvc`, `XboxGipSvc`) + UWP bloat | Frees RAM & CPU cycles while keeping **Microsoft Store**, Wi-Fi, Bluetooth & Firewall working |
| **Deep Cleaner** | DirectX/NVIDIA/AMD shaders, `%TEMP%`, `Windows\Temp`<br/>`thumbcache`, `CrashDumps`, `WER`, `SoftwareDistribution\Download`<br/>`Steam/Edge/Discord` caches, Event Logs | Preserves all browser passwords, bookmarks, cookies, active sessions, and folder views (`-KeepShaders`, `-DryRun`) |

> Full key-by-key reference: **[`docs/TWEAKS.md`](docs/TWEAKS.md)** · Rollback architecture: **[`docs/ROLLBACK.md`](docs/ROLLBACK.md)**

---

<a id="architecture--pipeline"></a>
## ⚡ Architecture & Pipeline

<div align="center">
  <img src="assets/architecture.svg" width="100%" alt="Win11 Gaming Optimizer Architecture"/>
</div>

1. **01 / Audit Mode (`-Mode Audit`):** Scans 390+ registry keys, services, scheduled tasks, power settings, and UWP packages without writing anything.
2. **02 / Apply & Read-Back Verify (`-Mode Apply`):** Writes only keys that differ from the target baseline and immediately reads each value back to confirm persistence.
3. **03 / Single Snapshot (`backup_initial.json`):** Captures original values atomically via `.tmp` on the first run and never overwrites baseline values on re-runs.
4. **04 / Rollback & Live Stats (`-Mode Rollback`):** Restores captured registry, service, task, power plan, memory compression, and file states inside isolated `try/catch` blocks.

---

<a id="safe-rollback"></a>
## 🔄 Safe Rollback

<div align="center">
  <img src="assets/backup_rollback.gif" width="100%" alt="Backup and Rollback 3D AI Animation"/>
</div>

All original registry values, services, tasks, power plan, hibernation, memory compression, and Steam files are captured once into `backups\backup_initial.json` and restored safely via:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Rollback
```

---

<a id="faq--compatibility"></a>
## ❓ FAQ & Compatibility

### Does this Windows 11 optimizer work on 24H2, 25H2, and 26H2?
Yes. Every script runs natively on **Windows PowerShell 5.1 / .NET 4.8** and has been verified against stock Windows 11 and custom builds up to `26H2` (`26xxx`).

### Will it break Microsoft Store, Wi-Fi, Bluetooth, or anti-cheats?
No. Core Store services (`wuauserv`, `ClipSVC`), Windows Firewall (`BFE`/`mpssvc`), Wi-Fi, Bluetooth, MPO, and kernel timers are preserved.

### Does it promise fake FPS numbers?
No. The optimizer reduces background CPU/RAM overhead, DPC clutter, and input-queue latency for more consistent frame pacing and 1% low stability—without false "+200 FPS" claims.

---

<a id="search-tags-topics"></a>
## 🏷️ Search Tags (Topics)

`windows-11` · `windows-optimizer` · `gaming-optimization` · `input-lag` · `latency-optimization` · `windows-tweaks` · `powershell` · `windows-debloat` · `nvidia-optimization` · `network-optimization` · `registry-tweaks` · `telemetry-blocker` · `custom-windows` · `rollback`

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
