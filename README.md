# ⚡ Win11 Gaming & Latency Optimizer (2026)

[English](README.md) | [Русский](README.ru.md)

[![Release: v1.0.0](https://img.shields.io/badge/Release-v1.0.0-2563eb.svg)](https://github.com/Vektor010/windows-11-gaming-optimizer/releases/latest)
[![Telegram: NexCore PC](https://img.shields.io/badge/Telegram-t.me%2Fnexcorepc-26A5E4?logo=telegram&logoColor=white)](https://t.me/nexcorepc)
[![PowerShell: 5.1+](https://img.shields.io/badge/PowerShell-5.1%20%7C%20.NET%204.8-3b82f6.svg)](#-quick-start)
[![Platform: Windows 11](https://img.shields.io/badge/Platform-Windows%2011%2024H2%2F25H2-0ea5e9.svg)](#-why-this-optimizer)
[![Rollback: Single Snapshot](https://img.shields.io/badge/Rollback-Single%20Snapshot-22c55e.svg)](docs/ROLLBACK.md)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

> **Win11 Gaming & Latency Optimizer** is a modular, transparent **PowerShell 5.1** optimization suite for **Windows 11**.
> Built for gaming, competitive FPS stability, custom Windows builds normalization, GPU/NVIDIA debloating, network latency reduction, and safe single-snapshot rollback.

<p align="center">
  <img src="assets/banner.gif" alt="Win11 Gaming Optimizer Banner" width="100%" />
</p>

---

## 🏆 Why This Optimizer

Most "Windows 11 optimizers" blindly overwrite registry keys, break Microsoft Store/Xbox, leave DNS/VPN unusable, or provide no real verification. This suite is engineered around **predictable, verifiable system state**:

| Feature | Win11 Gaming Optimizer | Generic Tweakers |
| :--- | :---: | :---: |
| **Pure PowerShell 5.1 (Zero EXE Bloat)** | **Yes (100% open source)** | No (closed binaries) |
| **Custom Windows Build Normalization** | **Yes (fixes broken/altered keys)** | No |
| **Read-Back Verification (`Audit` / `Apply`)** | **Yes (335+ live checks)** | No |
| **Single Initial Snapshot Rollback** | **Yes (`backup_initial.json`)** | Partial / Overwrites |
| **VPN, DNS & Anti-Cheat Safe** | **Yes (keeps DNS, BFE, MPO, Timers)** | Often breaks networking |
| **Microsoft Store Intact (Xbox/Bloat Removed)** | **Yes (Store works; Xbox/Game Bar stripped)** | Often breaks Store |

---

## 📦 Included Modules (5 Scripts)

| Script | What It Does | Why You Need It |
| :--- | :--- | :--- |
| **[Win11-System-Optimizer.ps1](Win11-System-Optimizer.ps1)** | Kernel, HAGS, MPO, FSO, TDR, Memory Compression, Power Plan, Services, Privacy, UWP Debloat, Classic Notepad & PhotoViewer, Steam WebHelper suppression, Time Sync (SNTP) | Eliminates background stutter, normalizes any custom Windows 11 build, and protects core OS stability |
| **[Win11-Network-Optimizer.ps1](Win11-Network-Optimizer.ps1)** | Tunes TCP/IP stack & physical NIC buffers/offloads without touching DNS or Windows Firewall (`BFE`/`mpssvc`) | Reduces network jitter & bufferbloat while keeping VPNs and DPI bypass tools working |
| **[Win11-Nvidia-Debloater.ps1](Win11-Nvidia-Debloater.ps1)** | Clean NVIDIA driver setup & telemetry removal + `.nip` gaming profile import | Removes NVIDIA telemetry containers, bloat tasks, and background overhead |
| **[Win11-Cleaner.ps1](Win11-Cleaner.ps1)** | Cleans DirectX/NVIDIA/AMD shader caches, `%TEMP%`, CrashDumps, WER, Windows Update cache, Steam/Edge/Discord caches & Event Logs with `-DryRun` & `-KeepShaders` | Frees gigabytes of SSD space safely without wiping browser passwords, sessions, or bookmarks |
| **[Win11-StartAllBack-Config.ps1](Win11-StartAllBack-Config.ps1)** | Configures StartAllBack classic taskbar, Start menu, and Explorer layout with automatic `.reg` backup | Clean, snappy classic Windows desktop shell without UI lag |

> Detailed breakdown of every tweak: **[docs/TWEAKS.md](docs/TWEAKS.md)** · Rollback architecture: **[docs/ROLLBACK.md](docs/ROLLBACK.md)**

---

## 🚀 Quick Start

1. Download or clone this repository:
   ```powershell
   git clone https://github.com/Vektor010/windows-11-gaming-optimizer.git
   cd windows-11-gaming-optimizer
   ```
2. Open **PowerShell** (`powershell.exe`) **as Administrator**.
3. Preview everything first without changing your PC (**Audit Mode**):
   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit
   ```
4. Apply optimizations (automatically creates `backups\backup_initial.json` on first run):
   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Apply
   ```
5. Optional modules (run as needed):
   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Network-Optimizer.ps1
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -DryRun   # preview size first
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1           # run cleanup
   ```

---

## 🔄 Safe Rollback (Undo Everything)

On the very first `-Mode Apply` run, a single baseline snapshot is saved to `backups\backup_initial.json` (never overwritten on re-runs). To restore your original Windows configuration:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Rollback
```

---

## 💬 Community & Support

- Telegram Channel: **[NexCore PC](https://t.me/nexcorepc)**
- Author: **[Vektor010](https://github.com/Vektor010)**
