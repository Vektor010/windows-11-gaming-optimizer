# Configuration Validation & Diagnostic Accuracy Audit

**Date:** 2026-12-20  
**Audited System (Read-Only):** `Microsoft Windows 11 Pro` (`26H2`, Build `26300.10075`, custom build `CactusOS AMD`) | CPU: `AMD Ryzen 7 9850X3D` (8C/16T) | RAM: `63.4 GB` | GPU: `NVIDIA GeForce RTX 5080`  
**Audited Scripts:** `c:\Users\User\Documents\beta\release-repo\Win11-System-Optimizer.ps1` (commit `5fe632d`)  
**Policy:** Zero system modifications performed during audit. Registry presence is NOT treated as proof of runtime behavior.

---

## 1. Executive Summary

Running read-only inspection on a **real, already-modified Windows 11 26H2 (`26300`) gaming build (`CactusOS AMD`)** plus an 8-case in-memory diagnostic test suite exposed **critical blind spots** in how `Win11-System-Optimizer.ps1` currently detects system state:

1. **Critical False Negative — PCI MSI Mode (`Enum\PCI\*\*`):**  
   On this Windows 11 `26H2` (`26300`) build, PCI device registry keys under `HKLM\SYSTEM\CurrentControlSet\Enum\PCI\*\*` do **not** have a `Class` string value (`<none>`), but **all 14** MSI-capable devices have `ClassGUID`. Because our optimizer filters strictly by `Class`, it silently skips **100% of PCI devices** (including `RTX 5080`, `USB xHCI`, `NVMe`, `Realtek 5GbE`, and `High Definition Audio Controller` where `MSISupported = 0`).
2. **False Positives on Windows Defaults (`<absent>` vs. Default):**  
   `Set-RegVerified` treats `<absent>` as needing change even when Windows' built-in default already matches the target behavior (e.g., `HwSchMode` absent = enabled on Win11, `DisableOverlays` absent = MPO enabled).
3. **Unchecked Conflicts on Modified Builds (`MPO`, `BCD`, Custom Power Plan):**  
   - The optimizer overwrites custom power plans (`65363733-... (CactusOS AMD)`) with `8c5e7fda...` without warning.
   - It does not inspect `bcdedit` timer conflicts (`disabledynamictick Yes` is active on this build) or `OverlayTestMode = 5` / `DisableOverlays = 1` (MPO disabled by another tweaker).
   - It does not flag clamped or invalid `MMCSS` values (`SystemResponsiveness = 0` silently clamped to `20`, `100` disabling MMCSS, or `QWord` type errors).

---

## 2. Parameter-by-Parameter Validation Matrix

| Parameter | Expected State | Actual State (`CactusOS AMD` 26H2) | Detection Result | Runtime Verification | Compatibility | Risk | Fix | Rollback |
|---|---|---|---|---|---|---|---|---|
| **MSI Mode** (`MSISupported`) | `1` (`DWord`) on GPU, USB xHCI, NVMe, NIC | `RTX 5080=1`, `NVMe=1`, `Realtek 5GbE=1`, `xHCI=1`, **`HDAudio=0`** (`Class=<none>`, `ClassGUID` present) | **FAIL (100% False Negative)** — `Class` missing, 0 devices detected | Verify `MessageNumberLimit` + `WPR`/`MXA` vector routing (requires reboot if changed) | Win 10/11 PCIe (`ClassGUID` reliable across 23H2–26H2) | Low when limited to existing `MessageSignaledInterruptProperties` | Match by **`ClassGUID`** instead of `Class` (`{4d36e968...}`, `{36fc9e60...}`, `{4d36e97b...}`, `{4d36e972...}`) | Restore saved `MSISupported` or delete if absent |
| **MMCSS `SystemResponsiveness`** | `10` (`DWord`) | `20` (`DWord`) | **PARTIAL** — detects `20 -> 10`, but misses `<10` clamp / `100` disable warnings | Kernel `mmcss.sys` clamps `<10` / `>100` to `20`; `100` returns `STATUS_SERVER_DISABLED` | Win 10/11 (`mmcss.sys`) | Very Low | Warn explicitly if actual value is `<10` (clamped) or `100` (MMCSS off) | Restore original `DWord` |
| **MMCSS `NetworkThrottlingIndex`** | `-1` (`0xFFFFFFFF`, `DWord`) | `10` (`DWord`) | **PARTIAL** — detects `10 -> -1`, no explicit warning on `0` (clamped to `1`) or `QWord` mismatch | Kernel `mmcss.sys` sets `NDIS_INDICATE_ALL_NBLS` only for `0xFFFFFFFF` (`-1` signed) | Win 10/11 (`mmcss.sys` + NDIS) | Very Low | Explicitly flag `Kind != DWord` and clamped values (`0`, `>70`) | Restore original `DWord` |
| **USB Selective Suspend** (`Services\usb`) | `DisableSelectiveSuspend = 1` + `powercfg` AC `0` | `DisableSelectiveSuspend = 1` (`DWord`) | **PASS** — accurately detected | Requires reboot / USB replug; check `powercfg /qh` | Win 10/11 desktop AC | Low (skip on battery) | Keep; also verify `powercfg` AC setting | Restore `DWord` & `powercfg` AC index |
| **USB xHCI Idle** (`DisableHCS0Idle` + `Enum\USB`) | `DisableHCS0Idle = 1`; HID `EnhancedPowerManagementEnabled = 0` | `DisableHCS0Idle = <absent>`; multiple USB HID `EnhancedPowerManagementEnabled = 1` | **PASS** — accurately flagged `<absent> -> 1` and USB `1 -> 0` | `USBXHCI` reads `DisableHCS0Idle` at controller start (reboot needed) | Win 10/11 USB 3.0 xHCI | Low (higher idle power on laptops) | Guard `DisableHCS0Idle` on desktop/AC only | Restore original values |
| **`PowerThrottlingOff`** | `1` (`DWord`) | `1` (`DWord`) | **PASS** — accurately detected `already = 1` | Prevents EcoQoS throttling (`PpmPerfUpdateDomainPolicy`) | Win 10/11 (impactful on hybrid CPUs) | Very Low | Keep | Restore original `DWord` |
| **`EnergyEstimationEnabled`** | `0` (`DWord`) | `0` (`DWord`) | **PASS** (duplicate entry removed in `5fe632d`) | Stops `PopEnergyEstimationEnabled` kernel energy tagging | Win 10 1709+ / Win 11 | Very Low | Keep | Restore `1` |
| **NVMe Power & Latency** (`powercfg`) | Idle Timeout `0`, Transition Latency Tolerance `0` | Latency Tolerance `already = 0` on active scheme | **PASS** — queries live active scheme via `powercfg /qh` | Applies immediately on `powercfg /setactive` | Win 10/11 NVMe (`stornvme.sys`) | Very Low | Keep `[NOT APPLICABLE]` guard if GUID unsupported | Restore original AC indices |
| **StorPort Telemetry** (`Control\StorPort`) | `TelemetryPerformanceEnabled = 0`, `TelemetryCriticalEventEnabled = 0` | `[KEY_ABSENT]` | **PARTIAL** — `<absent>` treated as needing write; by Nohuto `TelemetryPerformanceEnabled` defaults off, `CriticalEvent` auto-enables for some disks | Read at `storport.sys` initialization (reboot required) | Win 10/11 (`storport.sys`) | Very Low | Clarify Windows default vs. explicit override in Audit | Delete added values / key |
| **MPO** (`Multiplane Overlay`) | Enabled (`DisableOverlays` & `OverlayTestMode` absent/`0`) | Both `[VALUE_ABSENT]` (MPO active) | **FAIL (False Negative if modified)** — optimizer never checks `DisableOverlays` or `OverlayTestMode = 5` | Runtime proof requires `PresentMon` (`Hardware Composed: Independent Flip`) | Win 10/11 WDDM 2.x/3.x | None (keep enabled unless flickering) | Add read-only Audit check for `DisableOverlays=1` / `OverlayTestMode=5` | Do not auto-overwrite without warning |
| **HAGS** (`HwSchMode`) | `2` (or `<absent>` on Win11 = `0`, equivalent to `2`) | `2` (`DWord`) | **PARTIAL (False Positive on clean Win11)** — flags `<absent> -> 2` even though W11 `0 == 2` | Verify `dxdiag` / `dxgkrnl!DpGlobals` (reboot required to switch) | Win 11 (`HwSchThreadOffloadMode` is `24H2+`) | None | Recognize `<absent>`/`0` on Win11 as already enabled; guard `HwSchThreadOffloadMode` to `Build >= 26100` | Restore original `DWord` |
| **FSO** (`GameConfigStore`) | `GameDVR_FSEBehavior = 0`, `GameDVR_FSEBehaviorMode = 2` | `0`, `2` (`DWord`) | **PARTIAL** — ignores per-app `Children\<id>\Flags = 0x2` and `AppCompatFlags\Layers` | Runtime check via `PresentMon` / DXGI | Win 10/11 | None | Note per-app overrides in Audit | Restore original `DWord`s |
| **BCD Timers & Hypervisor** | `hypervisorlaunchtype off`; `useplatformclock`/`useplatformtick`/`disabledynamictick` default | `hypervisor=<absent>`, **`disabledynamictick = Yes`** | **FAIL (Conflict Blind Spot)** — Audit only checks `hypervisorlaunchtype`, ignores `disabledynamictick Yes` / `useplatformclock Yes` | `bcdedit /enum "{current}"` (active at boot) | `disabledynamictick Yes` fixed in `24H2+` (`ClockTickIdleEstimateFix`), risky on `23H2` | Medium if altered blindly | Report existing custom BCD timer flags in Audit without auto-overwriting | `bcdedit /deletevalue` only for values our script set |
| **CPU Scheduling (`Win32PrioritySeparation` & Power Plan)** | `Win32PrioritySeparation = 38`, responsive power plan | `Win32PrioritySeparation = 38`, **Custom plan `CactusOS AMD`** | **FAIL (Overwrite Risk)** — Apply switches custom plan `65363733...` to `8c5e7fda` without warning | Active scheme immediately changes via `powercfg /setactive` | All Win 10/11; custom plans (`CactusOS`, `Bitsum`) may already tune AMD/X3D | Medium (loses custom plan tuning) | Warn in Audit when active scheme is non-stock (`!= Balanced/HighPerf/PowerSaver`) | `powercfg /setactive <savedGUID>` |
| **Memory (`MemoryCompression`, `PageCombining`)** | `MemoryCompression = False`, `DisablePageCombining = 1` (>=32 GB) | `False`, `False`, `DisablePageCombining = 1` | **PASS** — accurately checks both `Get-MMAgent` and registry | `MemCompression` process absent + `STATUS_NOT_SUPPORTED` on `MiCombineIdenticalPages` | Guarded `>= 30 GB` RAM | Low | Keep | `Enable-MMAgent` + restore `DisablePageCombining` |

---

## 3. Diagnostic Findings Summary

### A. Checks Working Correctly
- `Get-MMAgent` + `DisablePageCombining` (cross-checks runtime agent state AND the kernel registry bit).
- `powercfg /qh SCHEME_CURRENT` queries for NVMe Idle/Latency, Core Parking, and USB Selective Suspend (correctly reports `[NOT APPLICABLE]` when a GUID is absent on the OS/plan).
- `EnergyEstimationEnabled`, `PowerThrottlingOff`, `DisableHCS0Idle`, and `Enum\USB` power-management checks (accurately distinguish `<absent>` vs `0` vs `1` on real hardware).

### B. Checks Misidentifying State (False Positives / False Negatives)
1. **100% False Negative on PCI `MSISupported` (`26H2` Build `26300`):** Filtering `Enum\PCI\*\*` by `Class` returns `0` devices on builds/configs where only `ClassGUID` is populated. **Must switch filter to `ClassGUID`.**
2. **False Negative on Disabled MPO:** `Win11-System-Optimizer.ps1` never checks `GraphicsDrivers\DisableOverlays = 1` or `Dwm\OverlayTestMode = 5`, so it cannot detect if a modified OS has already broken MPO.
3. **False Negative on Conflicting BCD Flags:** `disabledynamictick Yes` (present on the audited `CactusOS` machine) or `useplatformclock Yes` are not surfaced in Audit.
4. **False Positive on `HwSchMode` (Clean Win11):** Flagging `<absent> -> 2` when Win11 defaults `0` to enabled (`HwSchMode = 2` behavior).

### C. Tweaks Not Applied or Having No Runtime Effect
- Setting `SystemResponsiveness = 0` or `>100` (if present on a pre-tweaked build) has no effect because `mmcss.sys` clamps it to `20`.
- `HwSchThreadOffloadMode = 2` is only read on **`24H2+`** (`Build >= 26100`); on `22H2`/`23H2` it is ignored by `dxgmms2.sys`.
- `MSISupported`, `DisableHCS0Idle`, `StorPort`, `EnergyEstimationEnabled`, `MemoryCompression`, and `bcdedit` changes **do not take effect at runtime until reboot**; registry write alone is not active state.

### D. Settings Dangerous to Apply Automatically (Without Warnings / Guards)
- **Overwriting a non-stock custom power plan** (`CactusOS AMD` / `Bitsum` / vendor X3D plan) silently with `High Performance`.
- **Forcing `MSISupported = 1` without checking `ClassGUID` / `MessageSignaledInterruptProperties`**, or touching legacy/non-MSI audio/bridge controllers blindly.
- **Auto-reverting `bcdedit` timer flags** (`disabledynamictick`, `useplatformclock`) without user confirmation.

---

## 4. Real Measurements & `[NOT RUN]` Scope

### Read-Only Baseline Observed on `CactusOS AMD` (`26H2 Build 26300`, Idle)
Measured via `Get-Counter` (2 samples, 1s interval, no system changes):
- `\Processor(_Total)\% Interrupt Time`: `0.000%`
- `\Processor(_Total)\% DPC Time`: `0.049%`
- `\Processor(_Total)\DPCs Queued/sec`: `2227.693`
- `\Processor(_Total)\Interrupts/sec`: `13926.161`

### `[NOT RUN]` Measurements
- **`WPR` / `WPA` / `xperf` / `logman` ETW DPC/ISR driver breakdown:** `[NOT RUN]` — `wpr.exe`, `wpa.exe`, `xperf.exe`, and `logman.exe` are not present/installed on this stripped Windows build (`WPR=False`, `WPA=False`, `XPERF=False`, `logman=False`).
- **`LatencyMon` / `PresentMon` Before vs. After Latency & Frametime comparison:** `[NOT RUN]` — `LatencyMon` is not installed, `PresentMon` was not run, and no system modifications were permitted during this read-only audit.

---

## 5. Synthetic Diagnostic Validation Results (In-Memory Suite)

All 8 synthetic diagnostic edge cases (`T1`–`T8`) executed in-memory without touching the host registry confirmed **8/8 diagnostic gaps**:
- `T1_HwSchMode_Absent_W11`: False positive (`<absent> -> 2` instead of recognizing Win11 default).
- `T2_SysResp_0_Clamped` & `T3_SysResp_100_Disabled`: Missing `mmcss.sys` clamping/disable conflict explanation.
- `T4_NetThrottle_WrongKind`: Missing explicit type-mismatch alert (`QWord` vs `DWord`).
- `T5_PCI_MSI_MissingClass_26H2`: **100% False Negative** (`0` devices matched when `Class` is absent, despite `14` devices having `ClassGUID` + `MessageSignaledInterruptProperties`).
- `T6_MPO_Disabled_ModBuild`: False negative (`DisableOverlays=1` / `OverlayTestMode=5` undetected).
- `T7_BCD_DynamicTick_Conflict`: False negative (`disabledynamictick=Yes` undetected).
- `T8_CustomPowerPlan_CactusOS`: Silent overwrite risk on custom power plan.
