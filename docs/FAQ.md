# Frequently Asked Questions (FAQ)

> Plain-language answers for beginners and first-time users.  
> [🇷🇺 Русская версия](FAQ.ru.md) · [← Back to README](../README.md)

---

## 1. Is this safe if I have never used PowerShell before?

Yes, as long as you follow the two-step flow:
1. Run **`-Mode Audit`** first. It only *reads* your system and prints what would be changed—nothing is modified.
2. Run **`-Mode Apply`** next. On the first run, the script automatically saves your original settings into `backups\backup_initial.json` before applying changes.

## 2. Will it break Microsoft Store, Wi-Fi, Bluetooth, Firewall, or Anti-Cheats?

No. The optimizer explicitly preserves:
- **Microsoft Store & Windows Update core services** (`wuauserv`, `ClipSVC`)
- **Windows Defender Firewall** (`BFE`, `mpssvc`)
- **Wi-Fi and Bluetooth adapters/services**
- **Multi-Plane Overlay (MPO)** and standard kernel timers
- **Anti-cheat drivers** (no kernel-patch hacks or test-signing flags are used)

## 3. Will my browser passwords, cookies, or active logins be deleted by `Win11-Cleaner.ps1`?

No. `Win11-Cleaner.ps1` only targets temporary caches, crash dumps, Windows Update download caches, and GPU shader caches. Browser passwords, bookmarks, cookies, and active sessions are **not** deleted. You can always preview exact paths and sizes first with `-DryRun`.

## 4. Should I run all 5 scripts?

No—only run what matches your setup:
- **Everyone:** `Win11-System-Optimizer.ps1` (core Windows 11 tuning)
- **Optional (Ethernet / Wi-Fi):** `Win11-Network-Optimizer.ps1`
- **NVIDIA GPU users only:** `Win11-Nvidia-Debloater.ps1`
- **Periodic cleanup:** `Win11-Cleaner.ps1`
- **StartAllBack users only:** `Win11-StartAllBack-Config.ps1`

## 5. What if I do not like the changes?

You can undo `Win11-System-Optimizer.ps1` at any time with a single command:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Rollback
```

For full details, see **[Rollback Guide](ROLLBACK.md)**.

## 6. Does this promise "+200 FPS" or "0 ms ping"?

No. Software tweaks cannot replace faster hardware. What this suite actually does is remove background CPU/RAM contention (telemetry, indexing, ads, RAM compression, unnecessary background services), align GPU/CPU scheduling, and reduce driver/network power-saving delays.
