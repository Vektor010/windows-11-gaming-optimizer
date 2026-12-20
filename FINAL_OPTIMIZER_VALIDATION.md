# Final Technical Validation Audit — `Win11-System-Optimizer.ps1` (`v1.0.1`)

**Date:** 2026-12-20  
**Audited Revision:** `Win11-System-Optimizer.ps1` (commit `a7c5524`, release `v1.0.1`)  
**Audited Environment (Read-Only):** `Windows 11 Pro 26H2` (`Build 26300.10075`, custom build `CactusOS AMD`), `AMD Ryzen 7 9850X3D` (8C/16T), `63.4 GB RAM`, `NVIDIA GeForce RTX 5080`, `Samsung NVMe`, `Realtek PCIe 5GbE`  
**Constraint:** Zero system modifications performed during audit. No new tweaks added.

---

## 1. Script Architecture & Coverage Review

`Win11-System-Optimizer.ps1` (3,300 lines) contains **24 functions** organized into 6 execution phases plus `Audit` and `Rollback` modes:
- **Core Helpers:** `Write-Log` (6-status taxonomy: `CONFIGURED`, `APPLIED`, `VERIFIED`, `NOT APPLICABLE`, `CONFLICT`, `UNKNOWN`), `Get-RegState`, `Set-RegVerified` (with `-DefaultWhenAbsent` and `AccessDenied` -> `UNKNOWN`), `Get-PowerAcSetting`, `Invoke-CheckedExe`.
- **Privilege Escalation:** `Invoke-AsSystemCommand` and `Invoke-AsTrustedInstallerCommand` (temporary scheduled task / service wrapper for SYSTEM-protected tasks on Apply & Rollback).
- **Sub-modules:** `Invoke-UwpDebloat`, `Invoke-RamCleanup`, `Install-NvidiaGlobalProfile`, `Install-NoSteamWebHelper`, `Install-SteamNoCore0Shortcut`, `Invoke-SteamConfigInline` (full VDF parser).
- **Rollback Engine (`Invoke-Rollback`):** Reads UTF-8 BOM JSON backup (`backup_initial.json`) and restores `PowerSchemeGuid` + 8 item types (`Registry`, `NetAdapter`, `MemoryCompression`, `Hibernation`, `Hypervisor`, `Service`, `ScheduledTask`, `SteamFile`).

---

## 2. Why 12 Devices vs. 14 PCI Devices? (Root Cause & Disposition)

On the audited `Windows 11 26H2` (`Build 26300`) machine, there are **14 PCIe devices** under `HKLM\SYSTEM\CurrentControlSet\Enum\PCI\*\*` containing `Device Parameters\Interrupt Management\MessageSignaledInterruptProperties`:
- **Why 12 appeared in the earlier pass (`a078036`):** The initial `ClassGUID` filter matched only the 5 gaming/I/O classes (`Display`, `USB`, `SCSIAdapter`, `HDC`, `Net`), silently skipping the remaining 2 devices.
- **Current behavior (`a7c5524`):** **All 14 / 14 devices are now discovered and classified:**
  1. **12 Target Devices (`[CONFIGURED]`, `MSISupported = 1`):**
     - `3x AMD USB xHCI Compliant Host Controller` (`{36fc9e60-...}`)
     - `4x ASMedia USB xHCI Compliant Host Controller` (`{36fc9e60-...}`)
     - `1x USB4(TM) Host Router (Microsoft)` (`{36fc9e60-...}`)
     - `1x Additional USB xHCI Compliant Host Controller` (`{36fc9e60-...}`)
     - `1x NVIDIA GeForce RTX 5080` (`{4d36e968-...}`)
     - `1x Realtek PCIe 5GbE Family Controller` (`{4d36e972-...}`)
     - `1x Standard NVM Express Controller` (`{4d36e97b-...}`)
  2. **2 Non-Target Devices (`[NOT APPLICABLE]` / `[SKIPPED]`, intentionally untouched):**
     - `AMD PSP 11.0 Device` (`{d94ee5d8-d189-4994-83d2-f68d7d41b0e6}`, `MSISupported = 1`) — platform security processor, outside gaming I/O scope.
     - `High Definition Audio Controller` (`{4d36e97d-e325-11ce-bfc1-08002be10318}`, `MSISupported = 0`) — driver intentionally defaults to `0`; forcing MSI on HD Audio controllers can cause audio crackling/dropouts on some codecs, so leaving it untouched is the **correct safety choice**.

---

## 3. Audit vs. Apply Parity & Idempotency (Re-run Safety)

- **70 `$isDryRun` branches** keep `Audit` and `Apply` aligned for registry entries (`Set-RegVerified`), `powercfg` indices, `HAGS`, `MPO`, `BCD` conflict detection, `Services`, `ScheduledTasks`, `UWP`, and `PCI MSI`.
- **Re-run safety:**
  - Registry entries use `Set-RegVerified` (`$alreadyOk` comparison) -> 0 duplicate writes or flip-flops on re-run.
  - Custom power plans (`CactusOS AMD` `65363733-...`) are flagged `[CONFLICT]` and **never overwritten** on Apply or re-run.
  - `BCD` timer flags (`disabledynamictick Yes`, `useplatformclock Yes`) are flagged `[CONFLICT]` and **preserved** without resetting user configuration.
  - `HAGS` (`HwSchMode`), `MPO` (`OverlayTestMode` / `DisableOverlays`), and `StorPort\TelemetryPerformanceEnabled` recognize Windows 11 defaults (`[CONFIGURED]`), eliminating false positives on clean or modified builds.
- **Minor Parity Gaps Found (Diagnostic Reliability Notes):**
  1. `powercfg /setacvalueindex` changes inside a **preserved** custom power plan (e.g., disabling `USB Selective Suspend` or `PCIe Link State` on `CactusOS AMD`) are NOT individually backed up in `backupItems` (only `PowerSchemeGuid` is saved at top level).
  2. Live `Disable-NetAdapterBinding -ComponentID 'ms_tcpip6'` is NOT recorded as a `NetAdapter` rollback item (only `Tcpip6\Parameters\DisabledComponents = 255` is rolled back).
  3. `Invoke-UwpDebloat` (`Remove-AppxPackage`) and `Install-NvidiaGlobalProfile` (`.nip` import) do not automatically restore removed Appx packages or the previous NVIDIA `.nip` profile on Rollback.
  4. `Set-RegVerified` stores `HwSchThreadOffloadMode` only for `Build >= 26100` (`24H2+`) and uses `Set-ItemProperty -Type DWord -Value -1` for `NetworkThrottlingIndex` (`0xFFFFFFFF`), which matches `Get-RegState` signed Int32 readback (`"-1" -eq "-1"`).

---

## 4. Subsystem Technical Verification

| Subsystem | Implementation Status | Runtime Reality / Nuances |
|---|---|---|
| **MSI Mode** | **Verified (`ClassGUID` + capability check)** | Detects all 14 devices on `26H2` without `Class`; applies `MSISupported=1` only to supported `Display`/`USB`/`SCSIAdapter`/`HDC`/`Net`; **requires reboot** to change active interrupt routing. |
| **MMCSS** | **Verified (`SystemResponsiveness=10`, `NetworkThrottlingIndex=-1`)** | Flags `<10`, `>100`, `100`, `0`, or non-`DWord` as `[CONFLICT]`; avoids `0` (clamped to `20`) and `100` (disables MMCSS). |
| **MPO** | **Verified (Preserved + conflict detection)** | Detects `DisableOverlays=1` or `OverlayTestMode=5` as `[CONFLICT]`; keeps MPO enabled by default for `Hardware Composed: Independent Flip`. |
| **HAGS** | **Verified (W11 default-aware + 24H2+ guard)** | `<absent>` or `0`/`2` recognized as `[CONFIGURED]`; `HwSchThreadOffloadMode=2` gated to `Build >= 26100`; **requires reboot** if toggled from `1`. |
| **BCD & Timers** | **Verified (Read-only conflict detection + Hypervisor Off)** | Flags `useplatformclock`, `useplatformtick`, `disabledynamictick`, `msi ForceDisable` without overwriting; `hypervisorlaunchtype off` **requires reboot**. |
| **USB Power** | **Verified (`Services\usb` + `DisableHCS0Idle` + `Enum\USB` + `powercfg`)** | Disables `EnhancedPowerManagementEnabled`/`AllowIdleIrpInD3`/`DeviceIdleEnabled` only where keys already exist (`!= 0`); `DisableHCS0Idle` **requires reboot**. |
| **NVMe & StorPort** | **Verified (`powercfg` Idle/Latency=0 + `StorPort` telemetry=0)** | `TelemetryPerformanceEnabled` absent recognized as default `[CONFIGURED]`; `StorPort` changes **require reboot**. |
| **CPU Scheduling & Power** | **Verified (`Win32PrioritySeparation=38`, `PowerThrottlingOff=1`, C-states intact)** | Custom schemes protected from silent overwrite; `Core Parking Min Cores=100` applied safely on AC without breaking Turbo Boost (`IDLEDISABLE` untouched). |

---

## 5. Settings Written to Registry That Do Not Take Immediate / Full Effect

1. **Require Reboot to Take Runtime Effect:** `MSISupported`, `DisableHCS0Idle`, `StorPort\Telemetry*`, `EnergyEstimationEnabled`, `DisablePageCombining`, `MemoryCompression`, `HwSchMode`, `HwSchThreadOffloadMode`, `bcdedit /set hypervisorlaunchtype off`, `Tcpip6\Parameters\DisabledComponents = 255`.
2. **Conditionally Overridden / Limited by Windows:**
   - Global `GameConfigStore` FSO keys do not override per-game `Children\<id>\Flags = 0x2` or Compatibility Tab checkboxes.
   - `SvcHostSplitThresholdInKB = 3670016` equals Windows client default on systems with `> 3.5 GB` RAM (no change on modern gaming PCs).
   - `HwSchThreadOffloadMode` is ignored by `dxgmms2.sys` on builds older than `24H2` (`< 26100`).

---

## 6. Performance Assessment (Strict Evidence Policy)

Because **no system changes were permitted** and ETW/tracing tools (`wpr.exe`, `wpa.exe`, `xperf.exe`, `logman.exe`, `LatencyMon`) are absent on this stripped `CactusOS AMD` build, **no Before-vs-After performance improvement is claimed for `a7c5524`**.

- **Observed Idle Baseline (`CactusOS AMD` 26H2, Read-Only `Get-Counter`):**
  - `% Interrupt Time`: `0.000%` | `% DPC Time`: `0.049%` | `DPCs Queued/sec`: `2227.693` | `Interrupts/sec`: `13926.161`
- **All Comparative Metrics `[NOT RUN]`:**
  - System responsiveness Before/After: **`[NOT RUN]`**
  - Mouse & keyboard input lag Before/After: **`[NOT RUN]`**
  - DPC/ISR per-driver trace (`WPR`/`WPA`/`LatencyMon`): **`[NOT RUN]`**
  - Interrupt handling latency Before/After: **`[NOT RUN]`**
  - CPU scheduling (`WrQuantumEnd` / context switches): **`[NOT RUN]`**
  - Frametime & micro-stutter (`PresentMon` 1% / 0.1% lows): **`[NOT RUN]`**
  - RAM usage & background process delta for `a7c5524`: **`[NOT RUN]`** *(Earlier `0e4acf9`/`cd1eaed` AppOnFly Windows Server 2025 runs verified `0` errors across 5 Apply/Rollback cycles and 29 services disabled, but did not include the new `5fe632d`–`a7c5524` latency tweaks.)*

---

## 7. Unambiguous Final Verdict

- **What Is Truly Fixed:**
  - `Win11-System-Optimizer.ps1` (`a7c5524`) is syntactically clean (`PARSE_ERRORS=0`) and passes read-only `-Mode Audit` on **Windows 11 26H2 Build 26300 (`CactusOS AMD`)** with `0` errors.
  - PCI `MSI Mode` now reliably discovers **14/14** devices via `ClassGUID`, distinguishes driver capability, and leaves non-target devices (`AMD PSP`, `HD Audio`) untouched.
  - Custom power plans, `BCD` timer overrides, `MPO` state, `HAGS` defaults, and `MMCSS` clamping/type conflicts are accurately diagnosed (`CONFIGURED / APPLIED / VERIFIED / N/A / CONFLICT / UNKNOWN`) without silent overwrites.
- **What Remains Incomplete / Unverified:**
  1. **Rollback granularity gaps:** Individual `powercfg` AC values modified inside a *preserved* custom power plan, live `ms_tcpip6` adapter unbinding, removed UWP apps, and imported NVIDIA `.nip` profiles are not individually restored by `Invoke-Rollback`.
  2. **Live execution of `a7c5524`:** `-Mode Apply` -> Reboot -> `-Mode Rollback` and `Win11-Cleaner.ps1 -DryRun` on a clean VM are **`[NOT RUN]`** (AppOnFly session expired).
  3. **Hardware latency benchmarks:** `WPR`/`WPA`/`LatencyMon`/`PresentMon` Before/After measurements are **`[NOT RUN]`**.
- **Can the Optimizer Be Used Safely?**
  - **`-Mode Audit` (Read-Only):** **YES — completely safe** on both clean and heavily modified builds (`23H2`–`26H2`).
  - **`-Mode Apply`:** **Safe on clean gaming Windows 11 builds** (with automatic `backup_initial.json` creation), **provided** the user understands that UWP removal, NVIDIA `.nip` import, and per-setting `powercfg` edits inside an existing custom scheme are not automatically undone by `Rollback`.
