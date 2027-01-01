<div align="center">

<img src="assets/hero_banner_v2.gif" width="100%" alt="Win11 Gaming & Latency Optimizer — Windows 11 Optimization Suite"/>

# ⚡ Win11 Gaming & Latency Optimizer

**Transparent, Open-Source Windows 11 Gaming Optimization & Debloat Suite in Pure PowerShell 5.1**  
*Reduce background CPU/RAM overhead, tune input lag & network latency, apply clean NVIDIA settings, and restore your baseline anytime with a single snapshot.*

<br/>

[![English](https://img.shields.io/badge/Language-English-42DDF5?style=for-the-badge&labelColor=080D18)](README.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-A78BFA?style=for-the-badge&labelColor=080D18)](README.ru.md)
[![Release](https://img.shields.io/github/v/release/Vektor010/windows-11-gaming-optimizer?style=for-the-badge&color=43D9A3&labelColor=080D18)](https://github.com/Vektor010/windows-11-gaming-optimizer/releases/latest)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%20.NET%204.8-568CFF?style=for-the-badge&labelColor=080D18)](#-quick-launch-one-command-for-everyone)
[![License: MIT](https://img.shields.io/badge/License-MIT-568CFF?style=for-the-badge&labelColor=080D18)](LICENSE)

</div>

---

## 🚀 Quick Launch (One Command for Everyone)

Open **PowerShell as Administrator** (`Win + X` → *Terminal (Admin)*), paste this line, and press **Enter** — it downloads **`v1.0.2`**, extracts it to your Desktop, and opens the interactive menu (`Start-Optimizer.bat`):

```powershell
irm "https://github.com/Vektor010/windows-11-gaming-optimizer/releases/download/v1.0.2/Win11-Gaming-Optimizer-v1.0.2.zip" -OutFile "$env:TEMP\opt.zip"; Expand-Archive "$env:TEMP\opt.zip" "$env:USERPROFILE\Desktop\Win11-Optimizer" -Force; Start-Process "$env:USERPROFILE\Desktop\Win11-Optimizer\Start-Optimizer.bat"
```

---

## 📑 Contents

1. [What Is This Project?](#-what-is-this-project)
2. [Why Use This Instead of Closed Tweakers?](#-why-use-this-instead-of-closed-tweakers)
3. [Suite Architecture (5 Core Modules + 3 Utilities)](#-suite-architecture-5-core-modules--3-utilities)
4. [How It Works: Audit → Apply → Verify → Rollback](#-how-it-works-audit--apply--verify--rollback)
5. [Real-World Verification & Evidence](#-real-world-verification--evidence)
6. [Transparency: Reversible vs. Irreversible & Security Risks](#-transparency-reversible-vs-irreversible--security-risks)
7. [Compatibility & Requirements](#-compatibility--requirements)
8. [Manual Usage & CLI Examples](#-manual-usage--cli-examples)
9. [Troubleshooting & FAQ](#-troubleshooting--faq)
10. [Technical Documentation & License](#-technical-documentation--license)

---

## 🎯 What Is This Project?

Out of the box, Windows 11 runs background telemetry collectors, AI Copilot/Recall services, search indexing, memory compression, and aggressive power-saving timers on USB ports, NVMe drives, and network adapters. On gaming PCs, those background tasks compete with games for CPU time, memory bandwidth, and interrupt latency.

**Win11 Gaming & Latency Optimizer** is a readable, auditable PowerShell 5.1 toolkit designed to strip unnecessary Windows 11 bloat and tune latency-sensitive subsystems while **explicitly preserving Microsoft Store, Windows Firewall, Wi-Fi, Bluetooth, and Anti-Cheats**.

### What Changes in Practice?
- **Lower Interrupt & Input Latency:** Enables PCIe `MSI Mode` on supported GPUs/USB/NVMe devices, sets `MMCSS Games` priorities, disables `CoalescingTimerInterval`, and stops USB/NVMe idle sleep.
- **Reduced Background Load:** Disables telemetry (`DiagTrack`), `WSearch`, `SysMain`, Xbox background sync, and optionally trims Steam's heavy Chromium helper (`umpdc.dll`).
- **Cleaner Network Behavior:** Disables adapter energy-saving (`EEE`), `Interrupt Moderation`, `Flow Control`, `NetBIOS`, `LLMNR`, and `WPAD` while enabling `RSS` (`*RSS = 1`) across CPU cores.
- **Beginner-Safe Workflow:** Inspect your system with zero writes first (`-Mode Audit`), save an automatic baseline snapshot (`backups\backup_initial.json`), and undo anytime (`-Mode Rollback`).

---

## ⚖️ Why Use This Instead of Closed Tweakers?

| Feature | Win11 Gaming Optimizer | Typical Closed `.exe` Tweakers |
| :--- | :---: | :---: |
| **Source Code** | ✅ 100% plain-text PowerShell 5.1 | ❌ Opaque binaries |
| **Live Read-Back Verification** | ✅ 518 checks (`CONFIGURED / APPLIED / VERIFIED`) | ❌ Blind registry writes |
| **Custom Build Protection** | ✅ Preserves custom power plans & BCD flags (`CONFLICT` status) | ❌ Overwrites user tuning |
| **Backup & Rollback** | ✅ Single-snapshot `backup_initial.json` (never overwritten) | ❌ Partial or missing undo |
| **Store, Firewall & Anti-Cheats** | ✅ Explicitly preserved (`EnableFirewall = 1`, Store `[S]` helper) | ❌ Frequently broken |
| **Bilingual Support** | ✅ Auto / RU / EN (`-Lang`) | ❌ Single language |

---

## 🧩 Suite Architecture (5 Core Modules + 3 Utilities)

All scripts are independent — use the interactive launcher [`Start-Optimizer.bat`](Start-Optimizer.bat) or run individual scripts directly.

### Core Optimization Modules

| Module | Purpose | Preview / Dry-Run | Rollback |
| :--- | :--- | :---: | :---: |
| [`Win11-System-Optimizer.ps1`](Win11-System-Optimizer.ps1) | 518 checks: CPU/GPU scheduling, MSI Mode, USB/NVMe power, memory, telemetry, services, Steam & UI | `-Mode Audit` | `-Mode Rollback` |
| [`Win11-Network-Optimizer.ps1`](Win11-Network-Optimizer.ps1) | NIC power-saving off, `*RSS = 1`, NetBIOS/LLMNR/WPAD off, DNS flush (keeps Firewall on) | Built-in summary | `-Rollback` |
| [`Win11-Nvidia-Debloater.ps1`](Win11-Nvidia-Debloater.ps1) | Strips NVIDIA telemetry containers from driver installer via 7-Zip & imports [`NV-Global-Gaming.nip`](nvidia-profiles/NV-Global-Gaming.nip) | `-CheckOnly` | Restore in NVCP |
| [`Win11-Cleaner.ps1`](Win11-Cleaner.ps1) | Clears DirectX/NVIDIA/AMD shader caches, `%TEMP%`, WER/dumps & app caches (warns if `cs2`/`steam`/`Discord` run) | `-DryRun` | Auto-regenerates (`-KeepShaders` skips GPU caches) |
| [`Win11-StartAllBack-Config.ps1`](Win11-StartAllBack-Config.ps1) | Applies classic taskbar/Explorer layout for StartAllBack (`HKCU\Software\StartIsBack`) | `-Mode Audit` | `.reg` backup beside script |

### Companion Utilities

| Utility | Purpose | Menu Key |
| :--- | :--- | :---: |
| [`Restore-Win11-Animations-Snap.ps1`](Restore-Win11-Animations-Snap.ps1) | One-click restore of Windows 11 animations, icon drop shadows, ClearType & Snap Windows multitasking | `[V]` |
| [`MSI-Afterburner-Moi.ps1`](MSI-Afterburner-Moi.ps1) | Installs & configures MSI Afterburner + RTSS with per-core OSD (`Alt + 1`, anti-cheat exclusions) | `[8]` |
| [`Install_Russian_Windows.bat`](Install_Russian_Windows.bat) | Installs the `ru-RU` language pack on stock or stripped custom Windows 11 builds | `[9]` |

> Full registry, service, and scheduled-task reference: **[`docs/TWEAKS.md`](docs/TWEAKS.md)** ([RU](docs/TWEAKS.ru.md)).

---

## 🔄 How It Works: Audit → Apply → Verify → Rollback

<div align="center">
  <img src="assets/architecture.svg" width="100%" alt="Audit Snapshot Apply Verify Rollback Pipeline"/>
</div>

1. **Audit (`-Mode Audit`):** Scans your live system (registry, services, tasks, power plan, PCIe MSI capability, BCD) without modifying anything and classifies each check as `CONFIGURED`, `APPLIED`, `VERIFIED`, `NOT APPLICABLE`, `CONFLICT`, or `UNKNOWN`.
2. **Snapshot (`backup_initial.json`):** On your first `-Mode Apply`, original values are written atomically to `backups\backup_initial.json`. Re-running `-Mode Apply` never overwrites this baseline.
3. **Apply & Read-Back Verify:** Every registry write, service state, and task change is immediately re-read from Windows to confirm it actually took effect.
4. **Rollback (`-Mode Rollback`):** Restores captured registry keys, services, tasks, power scheme, Steam files, and cleans up `Nvcpl.lnk` from Desktop.

---

## 📊 Real-World Verification & Evidence

<div align="center">
  <img src="assets/audit_hud.png" width="100%" alt="Win11-System-Optimizer Live Audit Summary Output"/>
</div>

- **Diagnostic Accuracy:** Verified across 12 synthetic test scenarios and live Windows 11 26H2 (Build 26300) — **518 total checks**, `0` syntax errors, `0` audit errors.
- **No Unverified FPS Claims:** FPS and input latency improvements vary significantly by hardware, cooling, game engine, and background load. No universal FPS percentage gain is guaranteed.

<details>
<summary><b>🏆 Optional Reference Case: CS2 1920×1440 Benchmark & Test Bench Specs (RTX 5080 + Ryzen 7 9850X3D)</b></summary>

<br/>

Tested on **Windows 11 Pro 26H2 (Build 26300)** · **AMD Ryzen 7 9850X3D** (`FMax 5650 MHz`, PBO CO `-12/-4/-14/-7/-13/-13/-18/-16`) · **NVIDIA RTX 5080** (`PCIe 5.0 x16`, `NV-Global-Gaming.nip`) · **64 GB DDR5 6000 MT/s** (`CL28-36-28-40-76 1T`, `FCLK=2100`, `tRFC 384`, `tREFI 65535`, `Nitro 1/2/0`):

| Stage | Avg FPS | 1% Low (`P1`) | `FrameTotal` (`Avg / P99`) |
| :--- | :---: | :---: | :---: |
| Baseline (Borderless + Reflex Boost + old `.nip`) | `1018.3` | `394.2` | `0.98 / 2.54 ms` |
| Exclusive Fullscreen + Reflex Off + Engine Tune | `1096.0` | `389.5` | `0.91 / 2.57 ms` |
| `NV-Global-Gaming.nip` + App-Controlled AF (`FCLK 2000`, `tRP 36`) | `1122.2` | `425.0` | `0.89 / 2.35 ms` |
| **Latest: Retuned RAM (`FCLK 2100`, `tRP 28`, `Nitro 1/2/0`)** | **`1104.5`** | **`442.3`** | **`0.91 / 2.26 ms`** |

<div align="center">
  <img src="assets/cs2_vprof_1104fps_442p1.png" width="85%" alt="CS2 VProf Benchmark 1104.5 FPS Avg / 442.3 P1"/>
  <br/><br/>
  <img src="assets/bios_ram_pbo_timings.png" width="85%" alt="ZenTimings and Ryzen SDT BIOS/RAM/PBO Configuration"/>
</div>

<details>
<summary><b>⚙️ Full BIOS, Voltages, DDR5 Timings & Stability Results (9850X3D · 64 GB DR)</b></summary>

<br/>

| Category | Parameters |
| :--- | :--- |
| **Platform & RAM** | AMD Ryzen 7 9850X3D · MSI MPG X870E EDGE TI WIFI (`1.A93`, AGESA `1.3.0.1d`) · `2×32 GB` Hynix Dual Rank (`6000 MT/s` 1:1, active P12 fan) |
| **Clocks & Switches** | `MCLK=UCLK=3000 MHz` · `FCLK=2100` (`2167` testing) · `GDM=Disabled` · `Power Down=Disabled` · `Nitro=1/2/0` · `BankSwapMode=Swap APU` · `Spread Spectrum=Disabled` · `Curve Optimizer=Disabled` (FCLK stability) |
| **Voltages** | `VSOC 1.185V` · `MEM VDD 1.400V` · `MEM VDDQ 1.300V` · `CPU VDDIO 1.300V` · `CLDO VDDP 0.90–0.95V` · `VDDG=Auto` · `ODT/RTT=Auto` |
| **Main Timings** | `tCL 28` · `tRCDWR 16` · `tRCDRD 36` · `tRP 28` · `tRAS 40` · `tRC 76` · `tWR 48` · `tRFC1 384` · `tREFI 65535` |
| **Sub & Turn Around** | `tRTP 12` · `tRRDL 12` · `tRRDS 8` · `tFAW 32` · `tWTRL 14` · `tWTRS 3` · `tRDRDSCL 5` · `tWRWRSCL 6` · `tRDRDSC/tWRWRSC 1/1` · `tRDRDSD/DD 8/8` · `tWRWRSD/DD 8/8` · `tWRRD 7` · `tRDWR 16` |
| **Verified Stability** | **Linpack Xtreme** (`FCLK 2167`, `Nitro 1/2/0`, no core parking): `636.82 Avg / 638.31 Max GFlops` (`PASSED`) · **TM5** (`DDR5 Ryzen3D`, 4+ cycles): `0` errors · **AIDA64** (`FCLK 2000`): `63927 / 89154 / 63202 MB/s`, `67.2 ns` |

</details>

</details>

---

## 🛡️ Transparency: Reversible vs. Irreversible & Security Risks

### What Rollback Restores vs. What It Does Not

| Operation | Reversible via `-Mode Rollback`? | Notes |
| :--- | :---: | :--- |
| Registry tweaks, services & scheduled tasks | ✅ Yes | Restored from `backups\backup_initial.json` |
| Power plan, hibernation, `MemoryCompression` & Steam `umpdc.dll` | ✅ Yes | Restored from `backups\backup_initial.json` |
| Network adapter properties, bindings & NetBIOS/LLMNR | ✅ Yes | Use `Win11-Network-Optimizer.ps1 -Rollback` |
| Visual animations, icon shadows & Snap multitasking | ✅ Yes | Restored via `-Mode Rollback` or menu **`[V]`** |
| Removed UWP bloatware packages | ❌ No | Must be reinstalled from **Microsoft Store** if needed |
| Deleted temp files & GPU shader caches (`Win11-Cleaner.ps1`) | ❌ No | Automatically regenerated by Windows and games |
| Stripped NVIDIA driver install (`Win11-Nvidia-Debloater.ps1`) | ❌ No | Reinstall official NVIDIA package to restore telemetry |

### Security & Custom Build Warnings
> [!WARNING]
> **Windows Defender, VBS/HVCI & Driver Blocklist:** Applying `-Mode Apply` disables `VBS`/`HVCI` (`KernelShadowStacks`), `VulnerableDriverBlocklistEnable`, and optionally disables Windows Defender background services (only if you manually turn off **Tamper Protection** when prompted). This reduces OS security in exchange for lower gaming overhead—**use only on dedicated gaming PCs**, never on work/banking machines.

- **Custom Stripped Builds:** `Win11-System-Optimizer.ps1` detects custom power plans (e.g., `CactusOS AMD`) and custom BCD flags (`disabledynamictick Yes`) as `CONFLICT` and **refuses to overwrite them automatically**.
- **Reboot Required:** Kernel, driver, and memory tweaks (`MSI Mode`, `MemoryCompression`, `IPv6`, USB idle) require a full system reboot after `-Mode Apply`.

---

## 💻 Compatibility & Requirements

- **OS:** Windows 11 64-bit (`24H2`, `25H2`, `26H2` — Home, Pro, Enterprise, IoT LTSC, and stripped custom builds)
- **Runtime:** Built-in **Windows PowerShell 5.1** & **.NET Framework 4.8** (no external dependencies)
- **Privileges:** Administrator (`Start-Optimizer.bat` auto-elevates via UAC)
- **Optional:** **7-Zip** + NVIDIA `.exe` installer (only for `Win11-Nvidia-Debloater.ps1`)

---

## 🛠️ Manual Usage & CLI Examples

If you downloaded and extracted the ZIP manually (or cloned via `git`), run from **PowerShell (Administrator)**:

```powershell
# 1. Safe Audit (reads 518 checks, modifies NOTHING)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit

# 2. Apply tweaks (saves backups\backup_initial.json on first run)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Apply

# 3. Verify after reboot
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit

# 4. Full Rollback to baseline
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Rollback

# Network tuning & network rollback
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Network-Optimizer.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Network-Optimizer.ps1 -Rollback

# Disk & shader cache cleanup (preview first, or skip GPU shaders)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -DryRun
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -KeepShaders

# Restore Windows 11 animations, icon shadows & Snap multitasking anytime
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Restore-Win11-Animations-Snap.ps1
```

---

## ❓ Troubleshooting & FAQ

- **"Running scripts is disabled on this system"** → Always use `Start-Optimizer.bat` or `-ExecutionPolicy Bypass`.
- **"Access Denied"** → Run PowerShell **as Administrator**.
- **Brief stutter on first game launch after cleaning** → Normal shader recompilation; use `-KeepShaders` next time if preferred.
- **Want Windows 11 animations or window snapping back?** → Press **`[V]`** in `Start-Optimizer.bat` or run `Restore-Win11-Animations-Snap.ps1`.
- **Microsoft Store won't download apps?** → Press **`[S]`** in `Start-Optimizer.bat` to re-enable Store services.

More details: **[`docs/FAQ.md`](docs/FAQ.md)** · **[`docs/TROUBLESHOOTING.md`](docs/TROUBLESHOOTING.md)**

---

## 📚 Technical Documentation & License

| Document | Contents |
| :--- | :--- |
| **[`docs/TWEAKS.md`](docs/TWEAKS.md)** ([RU](docs/TWEAKS.ru.md)) | Complete list of registry paths, services, scheduled tasks & cleaner targets |
| **[`docs/ROLLBACK.md`](docs/ROLLBACK.md)** ([RU](docs/ROLLBACK.ru.md)) | Backup JSON schema, atomic `.tmp` writes & recovery lifecycle |
| **[`docs/FAQ.md`](docs/FAQ.md)** ([RU](docs/FAQ.ru.md)) | Beginner-friendly Q&A |
| **[`docs/TROUBLESHOOTING.md`](docs/TROUBLESHOOTING.md)** ([RU](docs/TROUBLESHOOTING.ru.md)) | Fixes for common PowerShell & Windows 11 issues |
| **[`CHANGELOG.md`](CHANGELOG.md)** | Verified release history (`v1.0.0` – `v1.0.2`) |
| **[`CONTRIBUTING.md`](CONTRIBUTING.md)** / **[`SECURITY.md`](SECURITY.md)** | Contribution guidelines & security policy |

---

## 🏷️ Search Tags (Topics)

`windows-11` · `windows-11-optimization` · `windows-11-debloat` · `gaming-tweaks` · `input-lag` · `latency-optimization` · `fps-optimization` · `nvidia-optimization` · `network-optimization` · `powershell` · `windows-tweaks` · `telemetry-blocker` · `rollback` · `custom-windows`

---

<div align="center">

[![Telegram](https://img.shields.io/badge/Telegram-%40nexcorepc-080D18?style=for-the-badge&logo=telegram&logoColor=42DDF5)](https://t.me/nexcorepc/)
[![YouTube](https://img.shields.io/badge/YouTube-%40Skylake159-080D18?style=for-the-badge&logo=youtube&logoColor=FF2E93)](https://www.youtube.com/@Skylake159/videos)
[![Steam](https://img.shields.io/badge/Steam-159rus-080D18?style=for-the-badge&logo=steam&logoColor=A78BFA)](https://steamcommunity.com/id/159rus/)
[![GitHub](https://img.shields.io/badge/GitHub-Vektor010-080D18?style=for-the-badge&logo=github&logoColor=42DDF5)](https://github.com/Vektor010)

**⭐ If this repository helped your setup — drop a [Star](https://github.com/Vektor010/windows-11-gaming-optimizer/stargazers) and join our [Telegram](https://t.me/nexcorepc/) community!**

</div>

<p align="center">Released under the <a href="LICENSE"><b>MIT License</b></a>.</p>
