# Contributing to Win11 Gaming & Latency Optimizer

Thank you for helping improve this project! Every contribution should keep the suite **safe for beginners**, **transparent for auditors**, and **100% compatible with Windows PowerShell 5.1**.

## Core Guidelines

1. **PowerShell 5.1 Compatibility:** All scripts must run natively on Windows PowerShell 5.1 / .NET Framework 4.8 without requiring PowerShell 7+ or external modules.
2. **Audit & Read-Back First:** Any registry, service, or task change added to `Win11-System-Optimizer.ps1` must support `-Mode Audit` (zero writes), read-back verification after `-Mode Apply`, and restoration via `backup_initial.json` in `-Mode Rollback`.
3. **Never Break Core Windows Features:** Do not disable Windows Firewall (`BFE`/`mpssvc`), Microsoft Store (`wuauserv`, `ClipSVC`), Wi-Fi, Bluetooth, or anti-cheat dependencies.
4. **No Fake Claims:** Do not add unverified FPS boost percentages or "zero latency" promises to code comments or documentation.
5. **Bilingual Parity:** Keep English (`*.md`) and Russian (`*.ru.md`) documentation aligned whenever parameters or behavior change.

## Testing Before Opening a Pull Request

Run non-destructive checks in an elevated PowerShell 5.1 session:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit -NoPause
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -DryRun -NoPause
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Nvidia-Debloater.ps1 -CheckOnly
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-StartAllBack-Config.ps1 -Mode Audit
```

## Pull Request Checklist

- [ ] Scripts parse cleanly with zero PowerShell 5.1 syntax errors.
- [ ] New tweaks are documented in `docs/TWEAKS.md` and `docs/TWEAKS.ru.md`.
- [ ] Rollback coverage is verified for any newly modified registry key or service.
- [ ] Screenshots or terminal logs reflect actual runs without altered numbers.
