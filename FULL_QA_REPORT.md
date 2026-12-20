# Full QA & Noverse Technical Audit Report — `Win11-System-Optimizer.ps1`

**Date:** 2026-12-20  
**Target Script:** `Win11-System-Optimizer.ps1` (`release-repo`, commits `9add407` tested live -> `bf8947f` fixed)  
**Test Environment:** AppOnFly Trial Windows (`https://app.apponfly.com/trial` -> `Windows Server 2025 Standard`, `DisplayVersion 24H2`, `Build 26100.32690`)  
**Technical Reference:** [Noverse Documentation (`https://noverse.dev/docs/win-config/`)](https://noverse.dev/docs/win-config/)

---

## 1. Executive Summary

| Check | Status | Notes |
| --- | --- | --- |
| **Syntax & Static Parse (`ParseFile`)** | **PASS** | `ParseErrors=0` on `bf8947f` |
| **Local Read-Only Audit (`-Mode Audit -Lang RU`)** | **PASS** | `AUDIT_EXIT=0` on `bf8947f` |
| **AppOnFly Round 1 (`9add407`): Pre-task tweaks & 5x Idempotency** | **PASS** | `354` changed on Run 1; `403` already / `0` changed across 5 consecutive runs |
| **AppOnFly Round 1 (`9add407`): Scheduled Tasks / Services / Rollback** | **FAIL** | Crashed at line `2425` (`HRESULT 0x80070005` on `\Microsoft\Windows\WindowsAI\Settings\InitialConfiguration`), blocking services loop and `backup_initial.json` creation |
| **Post-Fix AppOnFly Re-verification (`bf8947f`)** | **[NOT RUN]** | AppOnFly trial limit reached (`HTTP 429` — 10/10 trial slots used on IP `195.72.61.243`) |
| **Reboot Persistence Verification** | **[NOT RUN]** | Executing `shutdown /r /t 0` inside AppOnFly terminates the trial VM (`HTTP 403` on reconnect) |

---

## 2. AppOnFly Live Execution Results (Round 1, Commit `9add407`)

### 2.1 Environment & Baseline (`BEFORE`)
- **OS:** Microsoft Windows Server 2025 Standard (`EditionID: ServerStandard`, `DisplayVersion: 24H2`, `Build: 26100.32690`)
- **Power Plan:** `381b4222-f694-41f0-9685-ff5bb260df2e` (Balanced)
- **BCD `hypervisorlaunchtype`:** Not set (hypervisor inactive in VM)
- **`FeatureSettingsOverride` / `Mask`:** `(null / not set)`
- **`MitigationOptions` (`Session Manager\kernel`):** `(null / not set)`
- **`HwSchMode`:** `(null / not set)`
- **`OverlayTestMode`:** `(null / not set)`
- **Services:** `DiagTrack = Running (Automatic)`, `HvHost = Stopped (Manual)`, `SCardSvr = Stopped (Manual)`

### 2.2 `Apply -> Rollback -> Apply -> Rollback` & 5x Idempotency Runs
| Run | Exit Code | Changed | Already Configured | Not Applied | Errors | Outcome & Root Cause |
| --- | --- | --- | --- | --- | --- | --- |
| **Apply #1** | `1` | `354` | `51` | `0` | `1` (uncaught) | Applied registry & power plan (`8c5e7fda-... High performance`, `FeatureSettingsOverride=3`, `HwSchMode=2`, `MitigationOptions`), then crashed at line `2425` (`Access is denied`, `HRESULT 0x80070005`) on `\Microsoft\Windows\WindowsAI\Settings\InitialConfiguration` before writing `backup_initial.json` or running Services/Steam/PhotoViewer. |
| **Rollback #1** | `1` | `0` | `0` | `0` | `1` | **FAIL:** `backup_initial.json` did not exist because Apply #1 aborted before Step 6 backup save. |
| **Apply #2** | `1` | `0` | `403` | `0` | `1` (uncaught) | Re-verified all pre-crash entries as already configured, crashed at line `2425`. |
| **Rollback #2** | `1` | `0` | `0` | `0` | `1` | **FAIL:** Same missing `backup_initial.json` consequence. |
| **Idempotency Run 1–5** | `1` (all 5) | `0` (all 5) | `403` (all 5) | `0` (all 5) | `1` (line `2425`) | All 403 items reached prior to line `2425` were strictly idempotent (`Changed=0`, `Already=403` on all 5 runs). |

### 2.3 Reboot Persistence
- **[NOT RUN]:** `shutdown /r /t 0` immediately closed RDP and AppOnFly returned `HTTP 403` (`Subscribe` redirect), terminating the trial session.

---

## 3. Defects Found & Fixes Applied (Commit `bf8947f`)

1. **Critical — Uncaught `Access is denied` (`0x80070005`) on SYSTEM-protected Scheduled Tasks (`Win11-System-Optimizer.ps1:2424–2429`):**
   - **Cause:** `Disable-ScheduledTask` ran without `try/catch` and `throw`ed on verification failure, aborting the entire script before the Services loop, Step 5/6, and `backup_initial.json` persistence.
   - **Fix (`FIX`):** Wrapped each task disablement in `try/catch`. Protected tasks are logged as `[WARN] ... защищена системой — пропущено` (`Warnings++`) and excluded from `$backupItems`, allowing the script to complete all remaining steps and always save `backup_initial.json`.
2. **High — Rigid `throw` in Services Loops (`Win11-System-Optimizer.ps1:2444–2484`):**
   - **Cause:** Protected services (e.g., PPL/SYSTEM-protected services on newer builds) triggered `throw`, risking the same backup-abort failure.
   - **Fix (`FIX`):** Only append services to `$backupItems` if successfully changed; log `[WARN]` and increment `$script:QaStats.Warnings` on protected services.
3. **Medium — Duplicate Registry Entry (`Win11-System-Optimizer.ps1:1697` vs `1784`):**
   - **Cause:** `HKCU:\...\Windows.SystemToast.SecurityAndMaintenance\Enabled = 0` appeared twice in `$regEntries`.
   - **Fix (`FIX`):** Removed duplicate at line `1697`, keeping the canonical entry in the notifications block.
4. **Medium — `Read-Host` Blocking `-NoPause` Runs (`Win11-System-Optimizer.ps1:2502`):**
   - **Cause:** Tamper Protection prompt executed `Read-Host` even when `-NoPause` was passed.
   - **Fix (`FIX`):** Guarded `Start-Process` + `Read-Host` with `if (-not $NoPause)`.

---

## 4. Technical Comparison Against Noverse (`https://noverse.dev/docs/win-config/`)

| Tweak / Area | Noverse Reference | Script Implementation | Verdict | Apply / Undo Status |
| --- | --- | --- | --- | --- |
| **FSO (Fullscreen Optimizations)** | [fso](https://noverse.dev/win-config/system/fso/) | `GameDVR_FSEBehavior=0`, `FSEBehaviorMode=2`, `HonorUserFSEBehaviorMode=0`, `DXGIHonorFSEWindowsCompatible=0` | **KEEP** | **PASS** (Apply #1 verified; Undo **[NOT RUN]** post-fix) |
| **MPO (Multi-Plane Overlay)** | [dwm-values](https://noverse.dev/win-config/system/dwm-values/) | Preserves/restores MPO by removing `OverlayTestMode` if present | **KEEP** | **PASS** (Verified absent/enabled on Apply #1) |
| **HAGS** | [hags](https://noverse.dev/win-config/system/hags/) | `HwSchMode = 2` (hardware GPU scheduling enabled) | **KEEP** | **PASS** (`null -> 2` verified; Undo **[NOT RUN]** post-fix) |
| **Game Mode & GameDVR** | [game-mode](https://noverse.dev/win-config/system/game-mode/), [xbox-game-bar](https://noverse.dev/win-config/privacy/xbox-game-bar/) | `AutoGameModeEnabled=1`, `AllowAutoGameMode=1`; GameDVR/Capture disabled | **KEEP** | **PASS** (Apply #1 verified; Undo **[NOT RUN]** post-fix) |
| **Hyper-V & VBS/HVCI** | [hyper-v](https://noverse.dev/win-config/system/hyper-v/), [vbs-hvci](https://noverse.dev/win-config/security/vbs-hvci/) | `bcdedit /set hypervisorlaunchtype off` + 9 `vmic*`/`HvHost` services + `DeviceGuard` keys | **KEEP** | **PASS** (BCD checked; services **[NOT RUN]** post-fix) |
| **Process Mitigations & Spectre/Meltdown** | [process-mitigations](https://noverse.dev/win-config/security/process-mitigations/), [kernel-values](https://noverse.dev/win-config/system/kernel-values/) | `MitigationOptions` (`22 22 22 00 00 02 ...`), `FeatureSettingsOverride=3`, `Mask=3` | **KEEP** | **PASS** (Apply #1 verified; Undo **[NOT RUN]** post-fix) |
| **Vulnerable Driver Blocklist** | [windows-defender](https://noverse.dev/win-config/security/windows-defender/) | `VulnerableDriverBlocklistEnable = 0` | **KEEP** | **PASS** (Apply #1 verified) |
| **TDR (Timeout Detection & Recovery)** | [increase-tdr](https://noverse.dev/win-config/security/increase-tdr/) | `TdrLevel = 3` (keeps GPU recovery active, avoids hard freeze) | **KEEP** | **PASS** (Apply #1 verified) |
| **Windows Search** | [windows-search](https://noverse.dev/win-config/system/windows-search/) | `DisableSearch=1`, `DisableWebSearch=1`, `DisableSearchHistory=1`, `PreventRemoteQueries=1`, `DisableRemovableDriveIndexing=1` (preserves `StartMenuExperienceHost.exe`) | **KEEP** | **PASS** (Apply #1 verified) |
| **Scheduled Tasks (CEIP, WindowsAI, UpdateOrchestrator, etc.)** | [scheduled-tasks](https://noverse.dev/win-config/system/scheduled-tasks/) | Explicitly disables safe subset; skips `InstallService*`, `LanguageComponentsInstaller*`, `Time Synchronization*`, `ScheduledDefrag` | **FIX -> KEEP** | **FAIL** on `9add407` (`InitialConfiguration` `0x80070005`), fixed in `bf8947f` (re-test **[NOT RUN]**) |
| **Priority Separation & MMCSS** | [priority-separation](https://noverse.dev/win-config/system/priority-separation/), [mmcss-values](https://noverse.dev/win-config/system/mmcss-values/) | `Win32PrioritySeparation = 38` (`0x26`), `SystemResponsiveness = 20` | **KEEP** | **PASS** (Apply #1 verified) |
| **Power Plan, Hibernation & Energy Estimation** | [power-plan](https://noverse.dev/win-config/power/power-plan/), [hibernation](https://noverse.dev/win-config/power/hibernation/), [energy-estimation](https://noverse.dev/win-config/power/energy-estimation/) | High Performance (`8c5e7fda-...`), `powercfg /h off`, `EnergyEstimationEnabled=0` | **KEEP** | **PASS** (`Balanced -> High performance` verified on Apply #1) |
| **Memory Compression, Page Combining, Service Splitting, WPBT** | [memory-compression](https://noverse.dev/win-config/system/memory-compression/), [page-combining](https://noverse.dev/win-config/system/page-combining/), [service-splitting](https://noverse.dev/win-config/system/service-splitting/), [wpbt](https://noverse.dev/win-config/security/wpbt/) | `Disable-MMAgent -mc`, `DisablePageCombining=1` (when RAM >= 32 GB), `SvcHostSplitThresholdInKB=3670016`, `DisableWpbtExecution=1` | **KEEP** | **PASS** (Apply #1 verified) |
| **Windows Update Control (Store-Safe)** | [windows-update](https://noverse.dev/win-config/security/windows-update/) | `NoAutoUpdate=1`, `TargetReleaseVersion` pinned dynamically; `wuauserv`/`InstallService`/`ClipSVC` kept functional | **KEEP** | **PASS** (Apply #1 verified) |
| **Notifications Duplicate (`SecurityAndMaintenance`)** | [notifications](https://noverse.dev/win-config/system/notifications/) | Duplicate entry at line `1697` removed | **REMOVE (dup)** | **PASS** (Verified by static scan + `ParseErrors=0`) |
| **Classic Photo Viewer & Classic Notepad** | — | Registers `PhotoViewer.dll` associations (`.bmp`..`.jxr`) when present; cleans `notepad.exe` App Paths/NoOpenWith only when `Microsoft.Windows.Notepad.System*` is installed | **KEEP** | **[NOT RUN]** in Apply #1 (reached after line `2425`) |

---

## 5. Remaining `[NOT RUN]` Items & Next Verification Step

Because AppOnFly exhausted the 10-slot IP trial quota (`HTTP 429`) right after commit `bf8947f` was pushed, the following items remain **`[NOT RUN]`** on live Windows until a new AppOnFly slot or local VM is available:
1. Full end-to-end execution of `Win11-System-Optimizer.ps1` (`bf8947f`) through Steps `[4/6]`, `[5/6]`, `[6/6]` and `backup_initial.json` creation.
2. Live `Apply -> Rollback -> Apply -> Rollback` verification confirming exact restoration of `High performance -> Balanced`, registry keys, and services.
3. Post-reboot persistence verification (`shutdown /r /t 0` is unsupported on AppOnFly trial VMs).
