<p align="right">
  <a href="README.md"><b>🇷🇺 Русский</b></a> &bull; <b>🇺🇸 English</b>
</p>

<div align="center">

<img src="./assets/banner.gif" width="100%" alt="Cyberpunk Purple Header">

<br>

<img src="https://readme-typing-svg.herokuapp.com?font=Fira+Code&weight=800&size=45&duration=3000&pause=1000&color=9D00FF&center=true&vCenter=true&width=800&lines=NOVA+CORE+OPTIMIZER+v3.1;DPC+LATENCY+%3C+1+MS;MAX+FPS+FOR+ALL+SYSTEMS;ZERO+INPUT+LAG" alt="Typing SVG">

# 🌌 Ultimate Esports Tweaker for Windows 11 / 10

[![Windows 11](https://img.shields.io/badge/Windows_11-26H2%20%7C%2025H2-0078D4?logo=windows11&logoColor=white)](https://microsoft.com/windows)
[![CPU](https://img.shields.io/badge/CPU-Intel_Core_%7C_AMD_Ryzen-ED1C24?logo=amd&logoColor=white)](#)
[![GPU](https://img.shields.io/badge/GPU-NVIDIA_%7C_AMD_%7C_Intel-76B900?logo=nvidia&logoColor=white)](#)
[![Latency](https://img.shields.io/badge/DPC_Latency-%3C_1_ms-00FF00)](#)
[![Release](https://img.shields.io/badge/Release-v3.1.0-9D00FF?logo=github&logoColor=white)](https://github.com/Vektor010/windows-optimizer/releases/latest)
[![Telegram](https://img.shields.io/badge/Telegram-NexCore_PC-26A5E4?logo=telegram&logoColor=white)](https://t.me/nexcorepc)

<p align="center">
  <b>Aggressive yet 100% reversible Windows 10/11 latency &amp; debloat tuning for competitive gaming on ANY hardware.</b><br>
  Eliminates Windows AI bloat (Copilot / Recall), disables telemetry, stabilizes DPC interrupts, and optimizes mouse input.<br>
  <i>Zero bloat. Pure performance. By <b>Vektor010</b>.</i>
</p>

[🚀 Download Release](https://github.com/Vektor010/windows-optimizer/releases/latest) &bull; [📘 Windows Setup Guide](./docs/WINDOWS_INSTALL_GUIDE.md) &bull; [⚡ CactusOS Ultra-Low](./docs/CACTUSOS_EXTREME_SERVICES.md) &bull; [🛡️ Safety & Rollback](#-safety--rollback)

</div>

---

## 🚀 Quick Start

1. Download [**`NOVA_Optimizer_v3.1.0.zip`**](https://github.com/Vektor010/windows-optimizer/releases/latest) and extract the archive.
2. Right-click **`NOVA.ps1`** -> **Run with PowerShell** (UAC Administrator prompt will appear automatically).
3. Press **`[B]`** first to create an isolated system state snapshot, then apply individual categories `[1]-[11]` or **`[A]`** for recommended esports presets.

---

## ✨ Core Modules

| Module | What It Tunes |
| :--- | :--- |
| 🧠 **AI & UWP Debloat** | Blocks Copilot & Windows Recall AI (`DisableAIDataAnalysis=1`), restores classic Notepad/Calc/PhotoViewer |
| 🌐 **Esports Network Stack** | Disables Nagle's Algorithm, tunes RSS/RSC/LSO, removes MMCSS `NetworkThrottlingIndex` throttle |
| ⚡ **Kernel & Timers** | Tunes `useplatformclock`, disables Dynamic Tick & heavy DWM compositor overhead |
| 🖱️ **1:1 Mouse & Peripherals** | Disables pointer acceleration (`EnhancePointerPrecision=0`), raw mouse throttling, optional Fluent Dark cursors |
| 🟩 **NVIDIA & GPU** | MSI Mode, TDR & telemetry cleanup, game launcher cleanup (Steam / Discord / Epic / Spotify) |
| ⚡ **CactusOS Ultra-Low** | Advanced toggle (`scripts/CactusOS_UltraLow_Toggle.bat`) disabling 31+ non-essential background services |

---

## 🛡️ Safety & Rollback

> [!IMPORTANT]
> Always press **`[B]`** inside `NOVA.ps1` before making changes to capture a live registry + services snapshot (`Backup-SystemState.ps1`). Use **`[D]`** at any time to revert cleanly.

---

<div align="center">

### 📣 Telegram Community — **NexCore PC**

[![Telegram](https://img.shields.io/badge/Telegram-NexCore_PC_%7C_@nexcorepc-26A5E4?style=for-the-badge&logo=telegram&logoColor=white)](https://t.me/nexcorepc)

Low-latency Windows guides, DPC benchmarks, clean drivers & releases: **[https://t.me/nexcorepc](https://t.me/nexcorepc)**

</div>

---

## 🏷️ Search Tags

`windows-11-optimizer` `nova-core` `dpc-latency` `debloat-windows-11` `copilot-remover` `recall-disable` `cactusos` `nvidia-tweaks` `esports-windows` `nexcorepc` `vektor010`
