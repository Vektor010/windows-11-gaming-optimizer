# Changelog

All notable changes to **Win11 Gaming & Latency Optimizer** are documented in this file.

## [1.0.1] - 2026-12-19

### Added
- Ready-to-run release archive `Win11-Gaming-Optimizer-v1.0.1.zip` with `README_START.txt` (EN + RU) and `SHA256SUMS.txt`.
- Bilingual `-Lang Auto | RU | EN` support in `Win11-System-Optimizer.ps1` and `Win11-Cleaner.ps1`.
- Complete bilingual technical documentation: `docs/TWEAKS.md`, `docs/TWEAKS.ru.md`, `docs/ROLLBACK.md`, and `docs/ROLLBACK.ru.md`.

### Changed
- Standardized NVIDIA profile configuration to `nvidia-profiles/NV-Global-Gaming.nip`.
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
