<div align="center">

# 🔄 Single-Snapshot Backup & Rollback Guide

[![English](https://img.shields.io/badge/Language-English-00F0FF?style=for-the-badge&labelColor=0A0F1A)](ROLLBACK.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6?style=for-the-badge&labelColor=0A0F1A)](ROLLBACK.ru.md)
[![Back](https://img.shields.io/badge/Back-README-10B981?style=for-the-badge&labelColor=0A0F1A)](../README.md)

<br/>

<img src="../assets/rollback_nvme_v2.gif" width="100%" alt="Twin NVMe Snapshot Sync 3D Hardware Visualization"/>

<br/>

<img src="../assets/architecture.svg" width="100%" alt="Audit Snapshot Apply Verify Rollback Pipeline"/>

</div>

## How `backup_initial.json` Works

1. On the first `Win11-System-Optimizer.ps1 -Mode Apply` run, the script captures the original pre-tweak state of every modified item before applying changes.
2. The snapshot is written atomically via `backup_initial.json.tmp` → `backups\backup_initial.json`.
3. On subsequent `-Mode Apply` runs, **original values are never overwritten**—only newly introduced items are appended.

## Supported Snapshot & Rollback Types

| Item Type | Captured Fields | Rollback Behavior |
| :--- | :--- | :--- |
| **`Registry`** | `Path`, `Name`, `KeyExists`, `ValueExists`, `Kind`, `Value` | Restores original value/type (safe 32-bit/64-bit `DWord`/`QWord`/`Binary`) or deletes added keys/values |
| **`Service`** | `ServiceName`, `StartType`, `Status` | Restores original startup type (`Automatic`/`Manual`/`Disabled`) and restarts if previously running |
| **`ScheduledTask`** | `TaskPath`, `TaskName`, `State` | Re-enables tasks that were enabled before optimization |
| **`NetAdapter`** | `AdapterName`, `Keyword`, `Value` | Restores adapter advanced properties and restarts affected NICs once |
| **`PowerSchemeGuid`** | Active power plan `GUID` | Re-activates original Windows power scheme via `powercfg /setactive` |
| **`MemoryCompression`** | Boolean state (`True`/`False`) | Re-enables memory compression via `Enable-MMAgent -MemoryCompression` if originally enabled |
| **`Hibernation`** | Boolean state (`True`/`False`) | Re-enables hibernation via `powercfg /h on` if originally enabled |
| **`SteamFile`** | `Path`, `Existed`, `BackupCopy` | Restores backed-up files (`.bak`) or removes newly created helper files |

## How to Roll Back

Run in an elevated PowerShell window:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Rollback
```

- Every item is restored inside an isolated `try/catch` block so a single protected system entry never aborts the rest of the rollback.
- If rollback completes with `0` errors, `backup_initial.json` is archived to `backups\backup_restored_<timestamp>.json`.
