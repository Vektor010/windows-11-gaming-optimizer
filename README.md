<div align="center">

<img src="assets/hero_banner_v2.gif" width="100%" alt="Win11 Gaming & Latency Optimizer — Futuristic 3D Dashboard"/>

<br/>

# ⚡ Win11 Gaming & Latency Optimizer

**Safe, Open-Source Windows 11 Optimization Suite in Pure PowerShell 5.1**  
*Lower background overhead, reduce input latency, clean NVIDIA & shader caches, and restore your original system anytime with one snapshot.*

<br/>

[![English](https://img.shields.io/badge/Language-English-42DDF5?style=for-the-badge&labelColor=080D18)](README.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-A78BFA?style=for-the-badge&labelColor=080D18)](README.ru.md)
[![Release](https://img.shields.io/github/v/release/Vektor010/windows-11-gaming-optimizer?style=for-the-badge&color=43D9A3&labelColor=080D18)](https://github.com/Vektor010/windows-11-gaming-optimizer/releases/latest)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%20.NET%204.8-568CFF?style=for-the-badge&labelColor=080D18)](#-9-quick-start--installation--launch)
[![License](https://img.shields.io/badge/License-MIT-568CFF?style=for-the-badge&labelColor=080D18)](LICENSE)

<br/>

<img src="assets/stats_card.svg" width="100%" alt="Win11 Gaming Optimizer Key Metrics"/>

</div>

---

## 🚀 One-Command Quick Launch (For Everyone — Zero Manual Setup)

Open **PowerShell as Administrator** (`Win + X` → *Terminal (Admin)*), paste this command, and press **Enter** — it automatically downloads **`v1.0.2`**, extracts it, and opens the menu:

```powershell
irm "https://github.com/Vektor010/windows-11-gaming-optimizer/releases/download/v1.0.2/Win11-Gaming-Optimizer-v1.0.2.zip" -OutFile "$env:TEMP\opt.zip"; Expand-Archive "$env:TEMP\opt.zip" "$env:USERPROFILE\Desktop\Win11-Optimizer" -Force; Start-Process "$env:USERPROFILE\Desktop\Win11-Optimizer\Start-Optimizer.bat"
```

---

## 📑 Contents

1. [Project Overview](#-1-project-overview)
2. [What Is This Program in Simple Words?](#-2-what-is-this-program-in-simple-words)
3. [Who Is It For?](#-3-who-is-it-for)
4. [What Problems Does It Solve?](#-4-what-problems-does-it-solve)
5. [Key Features](#-5-key-features)
6. [What Changes in Windows (Module by Module)](#-6-what-changes-in-windows-module-by-module)
7. [Supported Windows Versions](#-7-supported-windows-versions)
8. [System Requirements](#-8-system-requirements)
9. [Quick Start — Installation & Launch](#-9-quick-start--installation--launch)
10. [Usage Examples](#-10-usage-examples)
11. [Safety & Backup](#-11-safety--backup)
12. [Verifying Applied Changes](#-12-verifying-applied-changes)
13. [Restoring Original Settings (Rollback)](#-13-restoring-original-settings-rollback)
14. [Beginner FAQ](#-14-beginner-faq)
15. [Troubleshooting Common Issues](#-15-troubleshooting-common-issues)
16. [Complete Technical Documentation](#-16-complete-technical-documentation)
17. [License & Contributing](#-17-license--contributing)

---

<a id="-1-project-overview"></a>
## 1. Project Overview

**Win11 Gaming & Latency Optimizer** is a transparent, modular collection of five PowerShell 5.1 scripts designed to strip unnecessary Windows 11 background load, optimize GPU/CPU/network behavior for gaming responsiveness, and preserve critical OS functionality such as **Microsoft Store, Windows Firewall, Wi-Fi, Bluetooth, and Anti-Cheats**.

---

<a id="-2-what-is-this-program-in-simple-words"></a>
## 2. What Is This Program in Simple Words (and What Does It Give You?)

Even on a fast gaming PC, a fresh Windows 11 install runs dozens of hidden tasks by default: telemetry collectors, search indexing, ad suggestions, RAM compression, and aggressive power-saving on USB ports, SSDs, and network cards. In games, that turns into **micro-stutters (`1% Low` drops), extra mouse latency, and wasted background CPU/RAM**.

**Win11 Gaming & Latency Optimizer** cleans this up transparently in plain-text PowerShell 5.1—no shady `.exe` files, and no broken Windows features:

- **Smoother Frame Pacing & Snappier Mouse:** Switches GPU, USB, and NVMe controllers to direct `MSI Mode` interrupts and disables USB/SSD micro-sleep—reducing frame-time spikes and input delay.
- **More Free RAM & Less Background Noise:** Disables telemetry, AI Copilot/Recall clutter, unnecessary services (`DiagTrack`, `WSearch`, `SysMain`, Xbox), and Steam's heavy built-in browser helper.
- **Consistent Ping Without Breaking Online Games:** Disables network adapter power-saving (`EEE Off`), enables `RSS` multi-core packet scaling (`*RSS = 1`), and keeps Windows Firewall enabled so anti-cheats and game servers keep working.
- **100% Beginner-Safe:**
  1. **Preview first** with zero changes (`-Mode Audit`).
  2. **Automatic snapshot backup** before the first change (`backups\backup_initial.json`).
  3. **One-click full undo** (`-Mode Rollback`), plus a dedicated **`[V]`** menu option (`Restore-Win11-Animations-Snap.ps1`) if you ever want Windows 11 animations, icon shadows, and Snap multitasking back.

> [!TIP]
> **New to PowerShell? Run everything with one command:** open **PowerShell as Administrator** and paste this line to download `v1.0.2` and launch the interactive menu:
> ```powershell
> irm "https://github.com/Vektor010/windows-11-gaming-optimizer/releases/download/v1.0.2/Win11-Gaming-Optimizer-v1.0.2.zip" -OutFile "$env:TEMP\opt.zip"; Expand-Archive "$env:TEMP\opt.zip" "$env:USERPROFILE\Desktop\Win11-Optimizer" -Force; Start-Process "$env:USERPROFILE\Desktop\Win11-Optimizer\Start-Optimizer.bat"
> ```

---

<a id="-3-who-is-it-for"></a>
## 3. Who Is It For?

- **Gamers** who want cleaner frame pacing, lower input/render queue latency, and zero background ad/telemetry interruptions.
- **Beginners** who have never used PowerShell and want step-by-step instructions with a guaranteed undo button.
- **Custom Windows Build Users** who want a script that checks 518 parameters live instead of blindly overwriting existing tweaks.
- **Engineers & Auditors** who want readable, plain-text PowerShell code rather than black-box executables.

---

<a id="-4-what-problems-does-it-solve"></a>
## 4. What Problems Does It Solve?

- Background CPU/RAM spikes from telemetry (`DiagTrack`), Windows Search (`WSearch`), RAM compression (`MemoryCompression`), and Steam's built-in Chromium helper.
- Micro-stutters caused by network adapter energy saving (`EEE`) and unoptimized interrupt/offload settings.
- Bloated NVIDIA driver installations that leave telemetry containers running in the background.
- Gigabytes of leftover DirectX/NVIDIA/AMD shader caches, crash dumps, and temporary files.
- Slow Windows 11 right-click context menus and UI transition animations.

---

<a id="-5-key-features"></a>
## 5. Key Features

| Capability | Win11 Gaming Optimizer | Typical Closed Tweakers |
| :--- | :---: | :---: |
| **Source Code** | ✅ 100% Open PowerShell 5.1 | ❌ Closed `.exe` Binaries |
| **Live Verification** | ✅ 518 Read-Back Checks | ❌ Blind Registry Writes |
| **Backup Safety** | ✅ Single `backup_initial.json` | ❌ Partial / Overwritten |
| **Store, Firewall & Anti-Cheats** | ✅ Explicitly Preserved | ❌ Frequently Broken |
| **Bilingual Output** | ✅ Auto RU / EN (`-Lang`) | ❌ Single Language |

<table>
<tr>
<td width="50%" align="center">
  <b>🔴 BEFORE · Stock / Overloaded Build</b><br/><br/>
  <img src="assets/before_telemetry_v2.jpg" width="100%" alt="Before Windows 11 Optimization"/>
</td>
<td width="50%" align="center">
  <b>🟢 AFTER · Verified Gaming Baseline</b><br/><br/>
  <img src="assets/after_telemetry_v2.jpg" width="100%" alt="After Windows 11 Optimization"/>
</td>
</tr>
</table>

> *Note: The Before / After renders above are illustrative 3D visualizations of cluttered vs. clean system states, not FPS benchmark captures.*

---

<a id="-6-what-changes-in-windows-module-by-module"></a>
## 6. What Changes in Windows (Module by Module)

Each of the 5 modules is independent—you only run what you need.

| Script | Purpose | Safe Preview Flag |
| :--- | :--- | :--- |
| [`Win11-System-Optimizer.ps1`](Win11-System-Optimizer.ps1) | Core Windows 11 performance, privacy, UX & Steam | `-Mode Audit` |
| [`Win11-Network-Optimizer.ps1`](Win11-Network-Optimizer.ps1) | Network adapter & TCP/IP latency tuning | Built-in summary |
| [`Win11-Nvidia-Debloater.ps1`](Win11-Nvidia-Debloater.ps1) | Clean NVIDIA driver install + gaming `.nip` profile | `-CheckOnly` |
| [`Win11-Cleaner.ps1`](Win11-Cleaner.ps1) | Temporary files, crash dumps & GPU shader cleanup | `-DryRun` |
| [`Win11-StartAllBack-Config.ps1`](Win11-StartAllBack-Config.ps1) | Classic taskbar & Explorer layout for StartAllBack | `-Mode Audit` |
| [`MSI-Afterburner-Moi.ps1`](MSI-Afterburner-Moi.ps1) | Automated MSI Afterburner + RTSS installer & per-core OSD preset | Config read-back verify |
| [`Restore-Win11-Animations-Snap.ps1`](Restore-Win11-Animations-Snap.ps1) | Restores Windows 11 animations, icon shadows, ClearType & Snap Windows (`[V]`) | — |
| [`Install_Russian_Windows.bat`](Install_Russian_Windows.bat) | Clean Russian (`ru-RU`) language pack installer for stock & stripped builds | Auto-detects `Install-Language` / LXP |

<div align="center">
<img src="assets/divider.svg" width="100%" alt=""/>
</div>

### Module 1 · System, Kernel, Gaming & Privacy (`Win11-System-Optimizer.ps1`)

<div align="center">
  <img src="assets/system_hardware_v2.gif" width="100%" alt="System Optimization 3D Hardware Visualization"/>
</div>

- **What is it?** The primary Windows 11 tuning engine with 518 live checks covering CPU/GPU scheduling, memory, privacy, services, Steam, and classic desktop responsiveness.
- **What does it change?** Configures `Win32PrioritySeparation = 38`, Hardware-Accelerated GPU Scheduling (`HwSchMode = 2`), disables `MemoryCompression` and `DisablePageCombining` (on 32+ GB RAM), disables I/O timer coalescing (`CoalescingTimerInterval = 0`), disables Windows telemetry (including `24H2+/26H2` `AppCompat` policies)/AI Recall/ClickToDo/ads, disables `DiagTrack`/`SysMain`/`WerSvc`/`WSearch`/Xbox/NVIDIA Container (creating `Nvcpl.lnk`), imports [`NV-Global-Gaming.nip`](nvidia-profiles/NV-Global-Gaming.nip), restores the Windows 10 right-click menu and instant animations (easily restored via **`[V]`** — [`Restore-Win11-Animations-Snap.ps1`](Restore-Win11-Animations-Snap.ps1)), and optionally applies silent `NoSteamWebHelper` (`umpdc.dll`) + one-shot NTP clock sync.
- **Why does it matter?** Reduces background CPU wakes, disk I/O contention, and UI input delay so foreground games and apps get consistent resources.
- **What changes in practice?** Snappier menus and context clicks, fewer background processes, no Start Menu ads/AI popups, and reduced Steam background RAM usage.
- **Trade-offs & limitations:** Disabling `WSearch` removes instant background file indexing; disabling Xbox services (`Xbl*`/`Xbox*`) stops background Xbox Live sync; disabling hibernation removes Fast Startup. Microsoft Store, Wi-Fi, Bluetooth, MPO, and Windows Firewall stay intact.
- **How to verify:** Run `-Mode Audit` after applying—all verified items appear as `AlreadyValid` with a final compliance percentage.
- **How to undo:** Run `Win11-System-Optimizer.ps1 -Mode Rollback`.

<details>
<summary><b>🎮 See Gaming Frame Pacing &amp; Privacy 3D Visuals</b></summary>
<br/>
<div align="center">
  <img src="assets/gaming_rig_v2.gif" width="100%" alt="Gaming Performance 3D Hardware Visualization"/>
  <br/><br/>
  <img src="assets/security_tpm_v2.gif" width="100%" alt="Privacy and Hardware Security 3D Visualization"/>
</div>
</details>

---

### Module 2 · Network & Latency (`Win11-Network-Optimizer.ps1`)

<div align="center">
  <img src="assets/network_nic_v2.gif" width="100%" alt="Network and Latency 3D Hardware Visualization"/>
</div>

- **What is it?** An idempotent network adapter and protocol optimizer.
- **What does it change?** Disables adapter power-saving (`EEE`), Interrupt Moderation, Flow Control, NetBIOS, LLMNR, and WPAD, **enables RSS (`*RSS = 1`)** across CPU cores while keeping Checksum/LSO offloads, Windows Firewall, and your existing router/ISP configuration untouched. Saves initial settings to `backups\network_backup.json` on first run.
- **Why does it matter?** Prevents your network card from entering low-power micro-sleep states or flooding the local link with legacy discovery packets.
- **What changes in practice?** More consistent packet delivery timing without modifying ISP or router settings.
- **Trade-offs & limitations:** Disabling NetBIOS/LLMNR only affects legacy local Windows hostname discovery on old LAN shares.
- **How to verify:** Re-running the script reports `AlreadyValid` for every applied adapter property.
- **How to undo:** Run `Win11-Network-Optimizer.ps1 -Rollback` to restore all saved settings from `backups\network_backup.json`.

---

### Module 3 · NVIDIA Clean Driver & Profile (`Win11-Nvidia-Debloater.ps1`)

<div align="center">
  <img src="assets/nvidia_gpu_v2.gif" width="100%" alt="NVIDIA Optimization 3D GPU Visualization"/>
</div>

- **What is it?** An automated helper that installs a clean NVIDIA driver package without telemetry bloat and imports [`nvidia-profiles/NV-Global-Gaming.nip`](nvidia-profiles/NV-Global-Gaming.nip).
- **What does it change?** Strips NVIDIA telemetry containers/tasks from the installer via 7-Zip, applies stable TDR settings (`TdrLevel = 3`, `TdrDebugMode = 2`), and loads clean 3D gaming defaults.
- **Why does it matter?** Removes unnecessary background telemetry services while keeping the display driver and NVIDIA Control Panel clean.
- **What changes in practice?** Fewer NVIDIA background processes and pre-configured low-latency 3D global defaults.
- **Trade-offs & limitations:** Requires **7-Zip** and an NVIDIA `.exe` driver installer (not needed for AMD/Intel GPUs).
- **How to verify:** Run `-CheckOnly` before installing, or check NVIDIA Control Panel → Manage 3D Settings afterwards.
- **How to undo:** Restore default 3D settings in NVIDIA Control Panel or reinstall the standard NVIDIA package.

---

### Module 4 · Deep System & Shader Cleaner (`Win11-Cleaner.ps1`)

- **What is it?** A safe cleanup utility for GPU shader caches, Windows temporary folders, and crash logs.
- **What does it change?** Clears DirectX / NVIDIA / AMD shader caches, `%TEMP%`, `C:\Windows\Temp`, `CrashDumps`, `WER`, `SoftwareDistribution\Download`, `thumbcache`, and Steam/Edge/Discord cache folders (warns if `cs2`, `steam`, or `Discord` are currently running).
- **Why does it matter?** Reclaims gigabytes of wasted SSD space and removes corrupted shader caches after driver updates.
- **What changes in practice?** More free disk space; browser passwords, bookmarks, cookies, and active logins remain completely safe.
- **Trade-offs & limitations:** The first launch of a game after clearing shaders will briefly recompile its shader cache.
- **How to verify:** Run with `-DryRun` first to inspect exact target paths and reclaimable MB before deleting anything.
- **How to undo:** Caches regenerate automatically as you use Windows and games (use `-KeepShaders` to skip shaders).

---

### Module 5 · Classic Desktop Shell (`Win11-StartAllBack-Config.ps1`)

- **What is it?** Optional configuration helper for **StartAllBack** users (`HKCU\Software\StartIsBack`).
- **What does it change?** Sets a clean classic taskbar and Explorer appearance and exports a `.reg` backup beforehand.
- **Why does it matter?** Gives StartAllBack users a reproducible, clutter-free taskbar layout in one command.
- **What changes in practice?** Applies classic StartAllBack styling and restarts `explorer.exe` if changes were made.
- **Trade-offs & limitations:** Only useful if **StartAllBack** is installed.
- **How to verify:** Run `Win11-StartAllBack-Config.ps1 -Mode Audit`.
- **How to undo:** Double-click the `.reg` backup created alongside the script.

### Module 6 · MSI Afterburner & RTSS Telemetry Preset (`MSI-Afterburner-Moi.ps1`)

- **What is it?** Automated installer and configurator for **MSI Afterburner + RivaTuner Statistics Server (RTSS)** with the per-core **"Moi"** OSD preset.
- **What does it change?** Downloads and silently installs MSI Afterburner and RTSS if missing, writes `MSIAfterburner.cfg` (per-core `CPU0–CPU7`, GPU, RAM, and FPS sensors, `StartMinimized=1`, `EnableServer=0`), configures RTSS `Profiles\Global` with anti-cheat exclusions and `EnableOSD=0` by default, sets `Alt + 1` to toggle OSD (`Alt + F1` / `Alt + F2` for GPU profiles), and cleans temporary `%TEMP%` files.
- **Why does it matter?** Gives you clean, instant on-demand hardware monitoring (`Alt + 1`) without RTSS hanging in the background or cluttering the screen on startup.
- **What changes in practice?** MSI Afterburner starts minimized in the tray; RTSS stays decoupled (`EnableServer=0`) until you launch it manually or press `Alt + 1` when active.
- **Trade-offs & limitations:** Overwrites existing `MSIAfterburner.cfg` and RTSS `Profiles\Global` settings; downloads official setup packages if not already installed.
- **How to verify:** Step 8 automatically reads back `MSIAfterburner.cfg`, `Profiles\Global`, and `HotkeyHandler.cfg` to confirm `EnableServer`, `EnableOSD=0`, and `Alt + 1`.
- **How to undo:** Uninstall MSI Afterburner / RTSS via Windows Settings or edit/reset settings inside MSI Afterburner.

### Module 7 · Russian Language Pack Installer (`Install_Russian_Windows.bat`)

- **What is it?** A one-click `.bat` + PowerShell helper to install the **Russian (`ru-RU`)** Windows 11 language pack cleanly on both stock builds and stripped custom builds (where Windows Settings / Store are disabled).
- **What does it change?** Temporarily starts package services (`AppXSvc`, `ClipSVC`, `InstallService`, `LicenseManager`, `StateRepository`), installs `ru-RU` via `Install-Language` (or downloads the matching `Microsoft.LanguageExperiencePackru-RU` `.appx` on stripped builds), configures `ru-RU` + `en-US` layouts, UI language, culture, region, and non-Unicode system locale, registers `Pictures\Screenshots` (`Win + PrtScn`), disables NIC `EEE` / `Green Ethernet` / `IPv6`, and disables temporary Store/Xbox/EdgeUpdate background services afterwards.
- **Why does it matter?** Stripped gaming builds often fail to download language packs from Windows Settings—this automates the exact package installation cleanly.
- **What changes in practice?** Full Russian Windows 11 UI and Cyrillic support in legacy programs after a reboot.
- **Trade-offs & limitations:** Sets `GeoId 203` (Russia) and `ru-RU` UI/system locale; disables `IPv6` and Xbox/Store background services afterwards (`wuauserv`/`BITS` set to Manual).
- **How to verify:** Check Windows Settings → Time & language → Language & region after rebooting.
- **How to undo:** Switch display language back to English in Windows Settings or run `Win11-System-Optimizer.ps1 -Mode Rollback` for OS tweaks.

> Want every exact registry path and value? See **[Full Tweaks Reference (`docs/TWEAKS.md`)](docs/TWEAKS.md)**.

---

<a id="-7-supported-windows-versions"></a>
## 7. Supported Windows Versions

- **Windows 11 24H2 / 25H2 / 26H2** (Home, Pro, Enterprise, IoT LTSC)
- **Custom Stripped Windows 11 Builds** (automatically adapts when optional apps or components are missing)

---

<a id="-8-system-requirements"></a>
## 8. System Requirements

- **OS:** Windows 11 (64-bit)
- **Runtime:** Built-in **Windows PowerShell 5.1** and **.NET Framework 4.8** (no extra installs needed)
- **Permissions:** Administrator privileges (`Run as administrator`)
- **Optional (NVIDIA module only):** 7-Zip and an NVIDIA driver `.exe` installer

---

<a id="-9-quick-start--installation--launch"></a>
## 9. Quick Start — Installation & Launch

### Option A · Download Ready-to-Run ZIP (Recommended for Beginners)

1. Go to [**Releases → Latest (`v1.0.2`)**](https://github.com/Vektor010/windows-11-gaming-optimizer/releases/latest) and download **`Win11-Gaming-Optimizer-v1.0.2.zip`** (or clone the repo).
2. Right-click the ZIP → **Extract All...** (e.g. to `C:\Win11-Optimizer`).
3. **Easiest way:** Double-click **`Start-Optimizer.bat`** (Windows opens `.ps1` files in Notepad by default—the `.bat` launcher automatically requests Admin rights, unblocks downloaded `.ps1` files, and gives you a simple menu: `[1–9]`, `[S]` to re-enable Microsoft Store services anytime, `[L]` to switch `RU/EN`).
4. **Windows Defender (`Tamper Protection`) note:** When running `[2]` (`Apply`), if Tamper Protection is enabled, the script opens Windows Security so you can toggle it off manually and press `Enter` to disable Defender background scanning (or simply press `Enter` to keep Defender active). **Reboot your PC** after applying so kernel/driver tweaks (`MSI Mode`, Hypervisor, USB idle, Memory Compression, IPv6) take full effect.
5. Or run manually in **Windows PowerShell (Administrator)**:

```powershell
# Step 1: Safe scan (changes NOTHING on your PC)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit

# Step 2: Apply tweaks (saves backups\backup_initial.json automatically)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Apply
```

### Option B · One-Line PowerShell Quick Launch (Downloads `v1.0.2` & Opens Menu)

```powershell
irm "https://github.com/Vektor010/windows-11-gaming-optimizer/releases/download/v1.0.2/Win11-Gaming-Optimizer-v1.0.2.zip" -OutFile "$env:TEMP\opt.zip"; Expand-Archive "$env:TEMP\opt.zip" "$env:USERPROFILE\Desktop\Win11-Optimizer" -Force; Start-Process "$env:USERPROFILE\Desktop\Win11-Optimizer\Start-Optimizer.bat"
```

### Option C · Clone via Git

```powershell
git clone https://github.com/Vektor010/windows-11-gaming-optimizer.git
cd windows-11-gaming-optimizer
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit
```

---

<a id="-10-usage-examples"></a>
## 10. Usage Examples

```powershell
# Preview disk cleanup without deleting any files
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -DryRun

# Clean temporary files while keeping GPU shader caches intact
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -KeepShaders

# Optimize network adapter settings (keeps Windows Firewall active)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Network-Optimizer.ps1

# Check 7-Zip and NVIDIA installer readiness without modifying drivers
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Nvidia-Debloater.ps1 -CheckOnly

# Install & configure MSI Afterburner + RTSS ("Moi" per-core OSD, toggle with Alt+1)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\MSI-Afterburner-Moi.ps1

# Force English or Russian console output (auto-detected by default)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit -Lang EN
```

---

<a id="-11-safety--backup"></a>
## 11. Safety & Backup

<div align="center">
  <img src="assets/architecture.svg" width="100%" alt="Audit Snapshot Apply Verify Rollback Pipeline"/>
</div>

- **Single-Snapshot Rule:** On your first `-Mode Apply`, `Win11-System-Optimizer.ps1` atomically writes your original registry keys, services, scheduled tasks, power plan, hibernation/memory-compression state, and Steam files into `backups\backup_initial.json`.
- **Never Overwritten:** Re-running `-Mode Apply` later will **never** overwrite `backup_initial.json`, so your true baseline stays intact.

---

<a id="-12-verifying-applied-changes"></a>
## 12. Verifying Applied Changes

<div align="center">
  <img src="assets/audit_hud.png" width="100%" alt="PowerShell Audit HUD Verification Output"/>
</div>

Every write in `Win11-System-Optimizer.ps1` is immediately followed by a **read-back check**—it never assumes a registry write succeeded. After applying tweaks and rebooting, run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit
```

You will receive a column-aligned summary showing `AlreadyValid`, `Applied`, `Pending`, `Skipped`, and `Errors`.

---

<a id="-13-restoring-original-settings-rollback"></a>
## 13. Restoring Original Settings (Rollback)

<div align="center">
  <img src="assets/rollback_nvme_v2.gif" width="100%" alt="Backup and Rollback NVMe 3D Visualization"/>
</div>

To restore every value captured in `backups\backup_initial.json`:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Rollback
```

Full recovery instructions: **[Rollback Guide (`docs/ROLLBACK.md`)](docs/ROLLBACK.md)**.

---

<a id="-14-beginner-faq"></a>
## 14. Beginner FAQ

- **Do I need PowerShell experience?** No—just copy and paste the 2 commands in Quick Start into Administrator PowerShell.
- **Will it delete my browser passwords or cookies?** No—`Win11-Cleaner.ps1` leaves passwords, bookmarks, cookies, and active sessions untouched.
- **Will it break Microsoft Store or Windows Firewall?** No—both are explicitly preserved.

Read all answers: **[Full Beginner FAQ (`docs/FAQ.md`)](docs/FAQ.md)**.

---

<a id="-15-troubleshooting-common-issues"></a>
## 15. Troubleshooting Common Issues

- **"Running scripts is disabled on this system"** → Use `-ExecutionPolicy Bypass` as shown in Quick Start.
- **"Access Denied"** → Open PowerShell **as Administrator**.
- **Brief shader compilation stutter after cleanup** → Normal on first game launch; use `-KeepShaders` next time if you prefer.

Read all fixes: **[Troubleshooting Guide (`docs/TROUBLESHOOTING.md`)](docs/TROUBLESHOOTING.md)**.

---

<a id="-16-complete-technical-documentation"></a>
## 16. Complete Technical Documentation

| Document | Contents |
| :--- | :--- |
| **[`docs/TWEAKS.md`](docs/TWEAKS.md)** ([RU](docs/TWEAKS.ru.md)) | Complete list of registry paths, services, scheduled tasks & cleaner targets |
| **[`docs/ROLLBACK.md`](docs/ROLLBACK.md)** ([RU](docs/ROLLBACK.ru.md)) | Backup JSON schema, atomic `.tmp` writes & recovery lifecycle |
| **[`docs/FAQ.md`](docs/FAQ.md)** ([RU](docs/FAQ.ru.md)) | Beginner-friendly Q&A without jargon |
| **[`docs/TROUBLESHOOTING.md`](docs/TROUBLESHOOTING.md)** ([RU](docs/TROUBLESHOOTING.ru.md)) | Fixes for common PowerShell & Windows 11 issues |

---

<a id="-17-license--contributing"></a>
## 17. License & Contributing

- **License:** Released under the [MIT License](LICENSE).
- **Contributing:** Read [`CONTRIBUTING.md`](CONTRIBUTING.md) and [`SECURITY.md`](SECURITY.md) before opening a Pull Request or Issue.
- **Changelog:** See [`CHANGELOG.md`](CHANGELOG.md) for verified release history.

---

## 🏷️ Search Tags (Topics)

`windows-11` · `windows-optimizer` · `gaming-optimization` · `input-lag` · `latency-optimization` · `windows-tweaks` · `powershell` · `windows-debloat` · `nvidia-optimization` · `network-optimization` · `registry-tweaks` · `telemetry-blocker` · `custom-windows` · `rollback`

---

<div align="center">

### 🌐 Community, Updates & Socials · NexCore PC / Vektor010

> Subscribe to catch new utilities, configs, benchmarks, and updates:

[![Telegram](https://img.shields.io/badge/Telegram-%40nexcorepc-080D18?style=for-the-badge&logo=telegram&logoColor=42DDF5)](https://t.me/nexcorepc/)
[![YouTube](https://img.shields.io/badge/YouTube-%40Skylake159-080D18?style=for-the-badge&logo=youtube&logoColor=FF2E93)](https://www.youtube.com/@Skylake159/videos)
[![Steam](https://img.shields.io/badge/Steam-159rus-080D18?style=for-the-badge&logo=steam&logoColor=A78BFA)](https://steamcommunity.com/id/159rus/)
[![GitHub](https://img.shields.io/badge/GitHub-Vektor010-080D18?style=for-the-badge&logo=github&logoColor=42DDF5)](https://github.com/Vektor010)

<br/>

<sub>⭐ If this repository helped your setup — drop a <b>Star</b> and join our Telegram community! Your support motivates new updates and releases.</sub>

</div>
