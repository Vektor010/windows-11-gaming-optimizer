<div align="center">

<img src="assets/banner.gif" width="100%" alt="Win11 Gaming & Latency Optimizer — Futuristic 3D Dashboard"/>

<br/>

# ⚡ Win11 Gaming & Latency Optimizer

**Open-Source PowerShell 5.1 Suite for Windows 11 (24H2 / 25H2 / 26H2)**  
*Kernel & GPU Scheduling · Network Tuning · NVIDIA Debloat · Deep Shader Cleanup · Atomic Single-Snapshot Rollback*

<br/>

[![English](https://img.shields.io/badge/Language-English-00F0FF?style=for-the-badge&labelColor=0A0F1A)](README.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6?style=for-the-badge&labelColor=0A0F1A)](README.ru.md)
[![Release](https://img.shields.io/github/v/release/Vektor010/windows-11-gaming-optimizer?style=for-the-badge&color=10B981&labelColor=0A0F1A)](https://github.com/Vektor010/windows-11-gaming-optimizer/releases/latest)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%20.NET%204.8-38BDF8?style=for-the-badge&labelColor=0A0F1A)](#-quick-start)
[![License](https://img.shields.io/badge/License-MIT-2563EB?style=for-the-badge&labelColor=0A0F1A)](LICENSE)

<br/>

**[🚀 Quick Start](#-quick-start)** · **[📦 5 Modules](#-5-modular-scripts)** · **[🛠️ Tweaks Showcase](#️-tweaks-showcase)** · **[⚡ Architecture](#-architecture--pipeline)** · **[🔄 Rollback](#-safe-rollback)** · **[❓ FAQ](#-faq--compatibility)**

<br/>

<img src="assets/stats_card.svg" width="100%" alt="Win11 Gaming Optimizer Live Metrics"/>

<br/>

<img src="assets/divider.svg" width="100%" alt=""/>

</div>

## 🎯 Why This Suite Exists

> [!TIP]
> Engineered for both **stock Windows 11** and **custom stripped builds**. Every change is verified by **live read-back (`Audit` / `Apply`)**, captured once in `backups\backup_initial.json`, and keeps **Windows Firewall (`BFE`/`mpssvc`), Microsoft Store, Wi-Fi, Bluetooth, MPO, and Anti-Cheats** intact.

| Capability | Win11 Gaming Optimizer | Generic Closed Tweakers |
| :--- | :---: | :---: |
| **Source Code & Runtime** | ✅ Pure PowerShell 5.1 (Auditable) | ❌ Opaque `.exe` Binaries |
| **Verification Engine** | ✅ 390+ Live Read-Back Checks | ❌ Blind Registry Writes |
| **Baseline Snapshot** | ✅ Single `backup_initial.json` | ❌ Partial / Overwritten |
| **Core OS Integrity** | ✅ Store, Firewall & Anti-Cheats Safe | ❌ Frequently Broken |

---

<a id="quick-start"></a>
## 🚀 Quick Start

### Option A · Release Package (Recommended for Most Users)

1. Download **`Win11-Gaming-Optimizer-v1.0.1.zip`** from [**Releases → Latest**](https://github.com/Vektor010/windows-11-gaming-optimizer/releases/latest) and extract it.
2. Read `README_START.txt` inside the archive, then open **Windows PowerShell (`powershell.exe`) as Administrator**.
3. Run a **zero-write Audit** first, then **Apply**:

```powershell
# 1. Preview all 390+ checks without changing anything
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit

# 2. Apply verified tweaks (creates backups\backup_initial.json on first run)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Apply
```

### Option B · Git Clone & Modular CLI

```powershell
git clone https://github.com/Vektor010/windows-11-gaming-optimizer.git
cd windows-11-gaming-optimizer

# Optional specialized modules:
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Network-Optimizer.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -DryRun
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -KeepShaders
```

> `Win11-System-Optimizer.ps1` and `Win11-Cleaner.ps1` auto-detect your Windows UI language (`-Lang Auto`), or accept `-Lang EN` / `-Lang RU`.

---

<a id="5-modular-scripts"></a>
## 📦 5 Modular Scripts

| Module | Role | Key Highlights |
| :--- | :--- | :--- |
| **[`Win11-System-Optimizer.ps1`](Win11-System-Optimizer.ps1)** | Core OS, Kernel & UX | 390+ checks, GPU/CPU scheduling, privacy, debloat, Steam, rollback |
| **[`Win11-Network-Optimizer.ps1`](Win11-Network-Optimizer.ps1)** | Network & NIC Stack | TCP/IP tuning, disables `EEE` / NetBIOS / LLMNR, keeps Firewall on |
| **[`Win11-Nvidia-Debloater.ps1`](Win11-Nvidia-Debloater.ps1)** | NVIDIA Driver Pipeline | Removes telemetry containers & imports [`NV-Global-Gaming.nip`](nvidia-profiles/NV-Global-Gaming.nip) |
| **[`Win11-Cleaner.ps1`](Win11-Cleaner.ps1)** | Deep Cache & Dump Cleaner | DirectX / NVIDIA / AMD shaders, `%TEMP%`, WER, dumps (`-DryRun`) |
| **[`Win11-StartAllBack-Config.ps1`](Win11-StartAllBack-Config.ps1)** | Classic Desktop Shell | Clean StartAllBack taskbar/Explorer profile with `.reg` backup |

<div align="center">
<img src="assets/divider.svg" width="100%" alt=""/>
</div>

<a id="tweaks-showcase"></a>
## 🛠️ Tweaks Showcase

### 01 · System, Kernel & Classic UX (`Win11-System-Optimizer.ps1`)

<div align="center">
  <img src="assets/system_optimization.gif" width="100%" alt="System Optimization 3D Hardware Visualization"/>
</div>

| Subsystem | Applied Baseline | Technical Effect |
| :--- | :--- | :--- |
| **Memory & Power** | `MemoryCompression = False`, `DisablePageCombining = 1` (`>= 32 GB`), Fast Startup / Hibernation off | Eliminates background RAM compression CPU cycles & hybrid sleep overhead |
| **Classic Shell UX** | Win10 right-click menu (`{86ca1aa0-...}`), Classic `notepad.exe` (when present), `PhotoViewer.dll`, zero UI animations | Instant context menu and window opening without animation delay |
| **Steam & Clock Sync** | Silent `NoSteamWebHelper` (`umpdc.dll`, zero tray icon), `localconfig.vdf` flags, one-shot UDP `123` SNTP sync | Stops Steam Chromium RAM/CPU spikes during play & syncs system time cleanly |

---

### 02 · Gaming Performance & Frame Pacing

<div align="center">
  <img src="assets/gaming_performance.gif" width="100%" alt="Gaming Performance Liquid-Cooled 3D Hardware Visualization"/>
</div>

| Subsystem | Applied Baseline | Technical Effect |
| :--- | :--- | :--- |
| **GPU Scheduling & MPO** | `HwSchMode = 2`, MPO kept active (`OverlayTestMode` removed if set by third-party builds) | Lowers GPU command submission latency & avoids DWM overlay micro-stutter |
| **Windowed & FSO** | Standard FSO (`0` / `2`), `SwapEffectUpgradeEnable=1;VRROptimizeEnable=0;` | Optimal DXGI flip-model presentation in borderless & windowed titles |
| **CPU Scheduler & Game Mode** | `Win32PrioritySeparation = 38`, `SystemResponsiveness = 20`, `AllowAutoGameMode = 1` | Prioritizes active foreground game threads for steadier frame pacing |

---

### 03 · Network & Packet Latency (`Win11-Network-Optimizer.ps1`)

<div align="center">
  <img src="assets/network_latency.gif" width="100%" alt="Network and Latency 3D Hardware Visualization"/>
</div>

| Subsystem | Applied Baseline | Technical Effect |
| :--- | :--- | :--- |
| **NIC & TCP/IP Stack** | Disables NIC energy saving (`EEE`), NetBIOS, LLMNR, WPAD; tunes buffers & interrupt moderation | Minimizes NIC wake-up jitter & broadcast overhead with Firewall active |

---

### 04 · NVIDIA Optimization (`Win11-Nvidia-Debloater.ps1`)

<div align="center">
  <img src="assets/nvidia_optimization.gif" width="100%" alt="NVIDIA Optimization 3D GPU Visualization"/>
</div>

| Subsystem | Applied Baseline | Technical Effect |
| :--- | :--- | :--- |
| **Driver & TDR** | Removes NVIDIA telemetry tasks/containers, sets `TdrLevel = 3`, `TdrDebugMode = 2`, imports `NV-Global-Gaming.nip` | Clean GPU driver footprint with stable driver recovery defaults |

---

### 05 · Privacy, Security & Deep Cleaner (`Win11-Cleaner.ps1`)

<div align="center">
  <img src="assets/privacy_security.gif" width="100%" alt="Hardware Security TPM Shield 3D Visualization"/>
</div>

| Subsystem | Applied Baseline | Technical Effect |
| :--- | :--- | :--- |
| **AI, Recall & Copilot** | `AllowRecallEnablement = 0`, `DisableAIDataAnalysis = 1`, `DisableClickToDo = 1`, Paint AI policies off | Stops background screen capture indexing & AI background workers |
| **Telemetry & Ads** | `MaxTelemetryAllowed = 0`, `CEIPEnable = 0`, `10` `ContentDeliveryManager` + `5` `CloudContent` flags | Removes OS telemetry, ads, tips, and silent app installations |
| **Services & UWP Bloat** | Disables `DiagTrack`, `SysMain`, `WerSvc`, `WSearch`, `WpcMonSvc`, Xbox services (`Xbl*` / `Xbox*`) + UWP bloat | Frees background RAM/I/O while keeping **Microsoft Store**, Wi-Fi, Bluetooth & Firewall working |
| **Deep Cleaner** | Clears DirectX / NVIDIA / AMD shaders, `%TEMP%`, WER, `CrashDumps`, `SoftwareDistribution\Download`, Steam/Edge/Discord caches | Preserves browser passwords, bookmarks, cookies, active sessions & Explorer folder views (`-KeepShaders`, `-DryRun`) |

> Full key-by-key technical reference: **[`docs/TWEAKS.md`](docs/TWEAKS.md)** · Rollback engineering spec: **[`docs/ROLLBACK.md`](docs/ROLLBACK.md)**

---

## 📊 Visual State Comparison

<table>
<tr>
<td width="50%" align="center">
  <b>🔴 BEFORE · Stock / Overloaded Build</b><br/><br/>
  <img src="assets/before_bloat.jpg" width="100%" alt="Before Windows 11 Optimization"/>
</td>
<td width="50%" align="center">
  <b>🟢 AFTER · Verified Gaming Baseline</b><br/><br/>
  <img src="assets/after_optimized.jpg" width="100%" alt="After Windows 11 Optimization"/>
</td>
</tr>
</table>

<div align="center">
  <img src="assets/before_after.svg" width="100%" alt="Before vs After Technical Architecture"/>
</div>

> *Note: The Before / After 3D renders above illustrate system clutter vs. clean state visually and are not FPS benchmark screenshots.*

<div align="center">
<img src="assets/divider.svg" width="100%" alt=""/>
</div>

<a id="architecture--pipeline"></a>
## ⚡ Architecture & Pipeline

<div align="center">
  <img src="assets/architecture.svg" width="100%" alt="Audit Snapshot Apply Verify Rollback Pipeline"/>
</div>

1. **01 / Audit Scan (`-Mode Audit`):** Inspects 390+ registry keys, services, scheduled tasks, power settings, and UWP packages with zero disk/registry writes.
2. **02 / Single Snapshot (`backup_initial.json`):** Atomically saves original OS state via `.tmp` on first `-Mode Apply` and never overwrites it on subsequent runs.
3. **03 / Delta Apply & Read-Back:** Writes only values that differ from the target baseline and immediately reads them back to confirm persistence.
4. **04 / Safe Rollback (`-Mode Rollback`):** Restores registry keys, services, tasks, power plan, memory compression, and Steam files inside isolated `try/catch` blocks.

---

<a id="safe-rollback"></a>
## 🔄 Safe Rollback

<div align="center">
  <img src="assets/backup_rollback.gif" width="100%" alt="Twin NVMe Snapshot Sync 3D Visualization"/>
</div>

Restore your system back to its exact pre-optimization state at any time:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Rollback
```

---

<a id="faq--compatibility"></a>
## ❓ FAQ & Compatibility

<details>
<summary><b>Does this work on Windows 11 24H2, 25H2, and 26H2 (stock & custom builds)?</b></summary>
<br/>
Yes. All 5 scripts run natively on <b>Windows PowerShell 5.1 / .NET Framework 4.8</b> and normalize both stock Windows 11 and stripped custom builds up to <code>26H2</code> (<code>26xxx</code>).
</details>

<details>
<summary><b>Will it break Microsoft Store, Wi-Fi, Bluetooth, Windows Firewall, or Anti-Cheats?</b></summary>
<br/>
No. Core Store services (<code>wuauserv</code>, <code>ClipSVC</code>), Windows Firewall (<code>BFE</code> / <code>mpssvc</code>), Wi-Fi, Bluetooth, MPO, and kernel timers are explicitly preserved.
</details>

<details>
<summary><b>Why are there no "+200 FPS" or "0ms Latency" claims?</b></summary>
<br/>
Software optimization cannot fabricate hardware performance. This suite eliminates background CPU/RAM contention, telemetry wakes, and power-saving DPC delays for cleaner frame pacing and responsiveness—with transparent, auditable PowerShell code.
</details>

---

## 🏷️ Topics

`windows-11` · `windows-optimizer` · `gaming-optimization` · `input-lag` · `latency-optimization` · `windows-tweaks` · `powershell` · `windows-debloat` · `nvidia-optimization` · `network-optimization` · `registry-tweaks` · `telemetry-blocker` · `custom-windows` · `rollback`

---

<div align="center">

### 🌐 Community & Updates · NexCore PC / Vektor010

[![Telegram](https://img.shields.io/badge/Telegram-%40nexcorepc-0A0F1A?style=for-the-badge&logo=telegram&logoColor=00F0FF)](https://t.me/nexcorepc/)
[![YouTube](https://img.shields.io/badge/YouTube-%40Skylake159-0A0F1A?style=for-the-badge&logo=youtube&logoColor=FF2E93)](https://www.youtube.com/@Skylake159/videos)
[![Steam](https://img.shields.io/badge/Steam-159rus-0A0F1A?style=for-the-badge&logo=steam&logoColor=8B5CF6)](https://steamcommunity.com/id/159rus/)
[![GitHub](https://img.shields.io/badge/GitHub-Vektor010-0A0F1A?style=for-the-badge&logo=github&logoColor=00F0FF)](https://github.com/Vektor010)

<br/>

<sub>If this project helped your setup, consider giving it a ⭐ Star and joining our Telegram channel.</sub>

</div>
