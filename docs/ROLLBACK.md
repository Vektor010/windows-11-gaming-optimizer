# Single-Snapshot Backup & Rollback Guide

**English** · [Русский](ROLLBACK.ru.md) · [Back to README](../README.md)

## How `backup_initial.json` Works

1. When you run `Win11-System-Optimizer.ps1 -Mode Apply` for the first time, it captures the original state of every modified item before applying changes:
   - Registry keys & values (including `KeyExists`, `ValueExists`, `Kind`, `Value`)
   - Windows Services (`StartType`, `Status`)
   - Scheduled Tasks (`State`)
   - Network Adapter properties
   - Power Scheme GUID, Hibernation & Memory Compression state
   - File backups (`umpdc.dll`, shortcuts, configs)
2. The snapshot is written atomically via `backup_initial.json.tmp` -> `backups\backup_initial.json`.
3. On subsequent `-Mode Apply` runs, **original values are never overwritten** — only newly introduced keys/items are appended.

## How to Roll Back

Run in an elevated PowerShell window:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Rollback
```

- All items are restored in `try/catch` blocks with proper 32-bit/64-bit registry type handling.
- Empty registry keys newly created by the optimizer are cleanly removed.
- If rollback finishes with `0` errors, `backup_initial.json` is archived to `backups\backup_restored_<timestamp>.json`.
