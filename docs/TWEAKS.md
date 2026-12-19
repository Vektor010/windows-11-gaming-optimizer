# Detailed Tweaks & Architecture

[Back to README](../README.md) · [Русский README](../README.ru.md)

## 1. `Win11-System-Optimizer.ps1`
- **System & GPU Latency:**
  - `HwSchMode = 2` (Hardware-Accelerated GPU Scheduling enabled)
  - `MPO` restored (removes `OverlayTestMode` if disabled by third-party builds)
  - `FSO` standard Windows 11 defaults (`GameDVR_FSEBehavior=0`, `GameDVR_FSEBehaviorMode=2`)
  - `DirectXUserGlobalSettings`: `SwapEffectUpgradeEnable=1;VRROptimizeEnable=0;`
  - `Win32PrioritySeparation = 38` (`0x26`), `SystemResponsiveness = 20`, `AllowAutoGameMode = 1`
  - `TdrLevel = 3`, `TdrDebugMode = 2` (prevents silent GPU hang without masking driver resets)
  - `DisablePageCombining = 1` (applied conditionally when RAM >= 32 GB)
  - `MemoryCompression` disabled to remove CPU compression overhead on 32+ GB rigs
- **Services, Telemetry & Privacy:**
  - Disables telemetry services (`DiagTrack`, `dmwappushservice`, `WerSvc`, `SysMain`, etc.) while keeping Windows Store, Bluetooth, Wi-Fi, Windows Firewall (`BFE`/`mpssvc`), and anti-cheats working.
  - Disables Edge startup boost/preloading, Windows tips/suggestions, telemetry tasks, and unnecessary background apps.
- **Debloat & Classic Tools:**
  - Removes preinstalled bloatware UWP apps (including Xbox / Game Bar / Gaming Services) while protecting Microsoft Store and active Windows Terminal sessions.
  - Restores **Classic Notepad** (`UseFilter = 0`, hides Store banner) and **Classic Windows Photo Viewer** (`PhotoViewer.dll` if present).
- **Steam Optimization:**
  - Installs x64-verified `NoSteamWebHelper` (`umpdc.dll` + `umpdc_system.dll`) silently without tray clutter and configures `localconfig.vdf` low-overhead flags.
- **Time & Regional:**
  - Sets timezone and performs a one-shot SNTP check (`time.cloudflare.com` / `time.windows.com` / `pool.ntp.org`, UDP 123) with zero background tasks.

## 2. `Win11-Network-Optimizer.ps1`
- Configures TCP/IP parameters and physical network adapter advanced properties (`EEE`, power saving, interrupt/buffer tuning) while preserving DNS settings, VPNs, and firewall rules.

## 3. `Win11-Nvidia-Debloater.ps1`
- Automates clean NVIDIA driver setup without GeForce Experience/App telemetry bloat and imports clean gaming `.nip` profiles from `nvidia-profiles/`.

## 4. `Win11-Cleaner.ps1`
- Safely cleans shader caches (`D3DSCache`, `NVIDIA`, `AMD` — skippable via `-KeepShaders`), `%TEMP%`, `Windows\Temp`, `thumbcache_*.db`, `CrashDumps`, `WER`, `SoftwareDistribution\Download`, `Steam/Edge/Discord` cache folders, and Event Logs (`wevtutil`).
- Includes `-DryRun` size estimation and `-IncludeRecycleBin` opt-in.

## 5. `Win11-StartAllBack-Config.ps1`
- Exports a timestamped `.reg` backup before applying classic StartAllBack taskbar/Explorer preferences.
