# Changelog

All notable changes to **Win11 Gaming & Latency Optimizer** are documented in this file.

## [1.0.3] - 2027-01-01

### Added
- **Windows 11 25H2 / 26H2 Idle CPU Loop Fix (`Win11-System-Optimizer.ps1`):** Disabled `\Microsoft\Windows\Flighting\FeatureConfig\GovernedFeatureUsageProcessing` scheduled task to prevent `taskhostw.exe` / Defender idle CPU spikes on 25H2/26H2 builds.
- **Full Technical Audit (`NOHUTO_FULL_AUDIT.md`) & `AGENTS.md`:** Documented verification of 378 registry tweaks, 75 scheduled tasks, services, network, and NVIDIA DRS settings (`AST 0 errors`, `-Mode Audit 518 checks / 0 errors`).
- **Updated CS2 Benchmark & BIOS Showcase (`README.md` / `README.ru.md`):** Added `1104.5 Avg / 442.3 P1` (1% Low record) dashboard (`cs2_1104fps_9850x3d_en.png` / `_ru.png`) and collapsible full DDR5 / BIOS / stability test table (`FCLK 2100–2167`, `CL28-36-28-40-76 1T`, `Nitro 1/2/0`).

### Fixed & Improved
- **Network Optimizer Hardening (`Win11-Network-Optimizer.ps1`):** Enabled `Set-StrictMode -Version Latest`, added `$LASTEXITCODE` checks for `ipconfig.exe` commands, and added **Read-Back verification** inside `-Rollback` for adapter properties, bindings, and registry DWORDs (while preserving full IPv6 disable `ms_tcpip6` + `0xFF` for RU).
- **Restore Script Hardening (`Restore-Win11-Animations-Snap.ps1`):** Added `Set-StrictMode -Version Latest`, `$ErrorActionPreference = 'Stop'`, and Read-Back verification in `Set-RegVal`.

## [1.0.2] - 2026-12-26

### Added
- **Restore Visuals & Multitasking (`Restore-Win11-Animations-Snap.ps1`):** Added standalone restore script and launcher menu option `[V]` in `Start-Optimizer.bat` to restore Windows 11 animations, icon drop shadows, ClearType font smoothing, transparency, and Snap Windows multitasking in one click.
- **Network Optimizer Rollback & RSS (`Win11-Network-Optimizer.ps1`):** Added initial snapshot backup (`backups\network_backup.json`), full `-Rollback` restore mode, and forced Receive Side Scaling (`*RSS = 1`) on physical network adapters.
- **I/O Timer Coalescing Disabled (`Win11-System-Optimizer.ps1`):** Added `CoalescingTimerInterval = 0` and `DeepIoCoalescingEnabled = 0` under `HKLM:\SYSTEM\CurrentControlSet\Control\Power`.
- **24H2+/26H2 AppCompat Telemetry Policies (`Win11-System-Optimizer.ps1`):** Added `DisableAPISampling = 1` (plus `DisableAPISamping = 1` for pre-`26100.8737` builds), `DisableApplicationFootprint = 1`, `DisableInstallTracing = 1`, and `DisableWin32AppBackup = 1`.
- **Active Process Warning (`Win11-Cleaner.ps1`):** Warns if `cs2`, `steam`, or `Discord` are running before cleanup so locked cache files are expected.

### Fixed & Changed
- **Clean NVIDIA Profile (`NV-Global-Gaming.nip`):** Removed undocumented driver flags & `Ambient Occlusion = 0` that broke shadows in DX12/RT games, restored `rBAR` + `2048 MB Shader Heap`, kept `High performance (20)`, `Application-controlled AF (0)`, and `VSync Force Off`.
- **Rollback & Menu Polish:** `Win11-System-Optimizer.ps1 -Mode Rollback` now cleans up `Nvcpl.lnk` from Desktop; fixed local `nvidia-profiles\nvcpl.ps1` lookup; updated `README.md`, `README.ru.md`, and `SHA256SUMS.txt` for `v1.0.2`.

## [1.0.1] - 2026-12-20

### Added
- Ready-to-run release archive `Win11-Gaming-Optimizer-v1.0.1.zip` with `README_START.txt` (EN + RU) and `SHA256SUMS.txt`.
- Bilingual `-Lang Auto | RU | EN` support in `Win11-System-Optimizer.ps1` and `Win11-Cleaner.ps1`.
- Complete bilingual technical documentation: `docs/TWEAKS.md`, `docs/TWEAKS.ru.md`, `docs/ROLLBACK.md`, and `docs/ROLLBACK.ru.md`.
- 6-status diagnostic taxonomy (`CONFIGURED / APPLIED / VERIFIED / NOT APPLICABLE / CONFLICT / UNKNOWN`) with custom power plan & BCD protection (`disabledynamictick`).
- Bilingual `NEXT STEPS / ЧТО ДЕЛАТЬ ДАЛЬШЕ` reboot & re-run guidance at the end of `Win11-System-Optimizer.ps1`.

### Fixed & Changed
- **NVIDIA Global Gaming Profile (`nvidia-profiles/NV-Global-Gaming.nip`, 63 settings):** Fixed `Vertical Sync` (`1199655232 -> 138504007` Force Off), set `Texture filtering - Quality = High performance (20)`, `Anisotropic filtering mode = Application-controlled (0)`, and synced across `Win11-System-Optimizer.ps1`, `Win11-Nvidia-Debloater.ps1`, and `MSI-Afterburner-Moi.ps1`.
- **Verified CS2 Benchmark (`1920x1440`, RTX 5080 + 9850X3D):** **`Avg = 1122.2 FPS` / `P1 (1% Low) = 425.0 FPS`** (`FrameTotal Avg = 0.89 ms`, `P99 = 2.35 ms`).
- Fixed local `nvidiaProfileInspector.exe` lookup to check `nvidia-profiles\` before `nvidia\` or downloading from GitHub.
- Kept Windows Firewall enabled (`EnableFirewall = 1`) with silent notifications (`DisableNotifications = 1`, `NotifyOnListen False`) to preserve `ServerPickerX` and anti-cheat compatibility.
- Added `fthsvc.dll` existence guard before FTH reset and automatic `hiberfil.sys` cleanup when disabling hibernation.
- Fixed PCIe MSI discovery via `ClassGUID` on Windows 11 26H2 (Build 26300) and guarded `HwSchThreadOffloadMode` for Build >= 26100.
- Guarded classic `notepad.exe` UWP removal so it only runs when `C:\Windows\System32\notepad.exe` is present.
- Optimized Steam `NoSteamWebHelper` (`umpdc.dll`) SHA-256 verification locally before network checks.

## [1.0.0] - 2026-12-19

### Added
- Initial public release of the 5-module PowerShell 5.1 optimization suite:
  - `Win11-System-Optimizer.ps1` (`-Mode Audit`, `Apply`, `Rollback`, `backup_initial.json` single snapshot)
  - `Win11-Network-Optimizer.ps1` (TCP/IP and NIC energy/interrupt tuning while keeping Windows Firewall active)
  - `Win11-Nvidia-Debloater.ps1` (clean NVIDIA driver telemetry removal + `.nip` profile import)
  - `Win11-Cleaner.ps1` (`-DryRun`, `-KeepShaders`, `-IncludeRecycleBin`, DirectX/NVIDIA/AMD shader cache cleanup)
  - `Win11-StartAllBack-Config.ps1` (`-Mode Audit`, `Apply` for classic taskbar/Explorer layout)
