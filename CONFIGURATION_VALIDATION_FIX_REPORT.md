# Configuration Validation Fix Report

**Date:** 2026-12-20  
**Target File:** `c:\Users\User\Documents\beta\release-repo\Win11-System-Optimizer.ps1`  
**Verified On (Read-Only):** `Windows 11 Pro 26H2` (`Build 26300.10075`, `CactusOS AMD` custom build, `AMD Ryzen 7 9850X3D`, `63.4 GB RAM`, `RTX 5080`)  
**Policy:** Zero host modifications were applied during validation. All diagnostics were verified via `-Mode Audit -NoPause` and AST parser (`ParseFile`).

---

## 1. Summary of Implemented Fixes

1. **PCIe MSI Mode Discovery via `ClassGUID` + Capability Guard:**
   - Replaced strict `Class` string filtering with `ClassGUID` mapping (`Display`, `USB`, `SCSIAdapter`, `HDC`, `Net`), keeping `Class` only as a fallback when `ClassGUID` is absent.
   - Added per-device MSI capability detection (`MSISupported` or `MessageNumberLimit > 0` under `MessageSignaledInterruptProperties`).
   - Non-target or unsupported PCI devices (e.g., `AMD PSP 11.0 Device`, `High Definition Audio Controller` with `MSISupported=0`) are reported as `[NOT APPLICABLE]` / `[SKIPPED]` and **never modified automatically**.
2. **6-Status Diagnostic Taxonomy (`CONFIGURED / APPLIED / VERIFIED / NOT APPLICABLE / CONFLICT / UNKNOWN`):**
   - Extended `$script:QaStats` and `Write-Log` to track `Configured`, `Applied`, `Verified`, `NotApplicable`, `Conflict`, and `Unknown` independently while preserving legacy fields (`AlreadyValid`, `AuditPending`, `NotTestable`, `Warnings`).
   - Added a `Status Breakdown` summary line in `VERIFICATION SUMMARY`.
3. **Windows Default Awareness (`-DefaultWhenAbsent`):**
   - `Set-RegVerified` now accepts `-DefaultWhenAbsent` so missing keys whose built-in Windows behavior already matches the target (`StorPort\TelemetryPerformanceEnabled`, `HwSchMode` on Windows 11, `HwSchThreadOffloadMode` on `24H2+`, `MPO` absent) report `[CONFIGURED]` instead of false-positive `[AUDIT]`/`[CHECK]` alerts.
   - `AccessDenied` reads report `[UNKNOWN]` rather than silently masking state.
4. **Conflict Detection (`MPO`, `BCD`, `HAGS`, `MMCSS`, Custom Power Plans):**
   - **Custom Power Plans:** Non-stock active schemes (e.g., `CactusOS AMD` `65363733-3237-3035-6837-323835333265`) trigger `[CONFLICT]` and are **never overwritten** to `High Performance`.
   - **BCD:** Detects and warns (`[CONFLICT]`) on `useplatformclock Yes`, `useplatformtick Yes`, `disabledynamictick Yes`, and `msi ForceDisable` without altering user BCD flags.
   - **MPO:** Detects `GraphicsDrivers\DisableOverlays = 1` or `Dwm\OverlayTestMode = 5` as `[CONFLICT]` and `[CONFIGURED]` when active by default.
   - **MMCSS:** Flags clamped/invalid `SystemResponsiveness` (`<10`, `>100`, `100`) and `NetworkThrottlingIndex` (`0` or non-`DWord`) as `[CONFLICT]`.
   - **Build Guard:** Restricts `HwSchThreadOffloadMode` to `CurrentBuildNumber >= 26100` (`24H2+`).

---

## 2. Live Read-Only Verification Results (`Windows 11 26H2 Build 26300`)

- **AST Syntax Check (`Parser::ParseFile`):** `PARSE_ERRORS=0`
- **Audit Execution (`Win11-System-Optimizer.ps1 -Mode Audit -NoPause`):** `AUDIT_EXIT=0`, `Errors=0`, `Warnings=2` (`CONFLICT=2`)
- **Status Breakdown Observed:** `CONFIGURED=396 | APPLIED=0 | VERIFIED=0 | N/A=44 | CONFLICT=2 | UNKNOWN=0`
- **PCI MSI Mode Discovery:** **14 / 14** PCI devices with `MessageSignaledInterruptProperties` detected:
  - **12 Target Devices (`[CONFIGURED]`):** `3x USB xHCI` (AMD), `4x USB xHCI` (ASMedia), `NVIDIA GeForce RTX 5080`, `Realtek PCIe 5GbE`, `Samsung NVMe`, `USB4 Host Router`, `USB xHCI` (`MSISupported = 1`).
  - **2 Non-Target Devices (`[NOT APPLICABLE]` / `[SKIPPED]`, untouched):** `AMD PSP 11.0 Device` (`MSISupported = 1`), `High Definition Audio Controller` (`MSISupported = 0`).
- **Real Conflicts Detected on `CactusOS AMD`:**
  1. `[CONFLICT]` Non-stock active power plan (`65363733-3237-3035-6837-323835333265`) preserved without switching.
  2. `[CONFLICT]` Existing `disabledynamictick Yes` BCD flag flagged without overwriting.

---

## 3. Synthetic Validation Results (12/12 Scenarios)

| ID | Scenario | Expected Behavior | Result |
|---|---|---|---|
| `S01` | `HwSchMode` absent on Win11 26H2 | `[CONFIGURED]` (default-equivalent) | **PASS** |
| `S02` | `SystemResponsiveness = 0` (clamped to 20) | `[CONFLICT]` warning + target `10` | **PASS** |
| `S03` | `SystemResponsiveness = 100` (MMCSS off) | `[CONFLICT]` warning + target `10` | **PASS** |
| `S04` | `NetworkThrottlingIndex = 4294967295` (`QWord`) | `[CONFLICT]` wrong type flagged | **PASS** |
| `S05` | `NetworkThrottlingIndex = 0` (clamped to 1) | `[CONFLICT]` clamped value flagged | **PASS** |
| `S06` | PCI MSI with `Class = <none>`, `ClassGUID` present | 14/14 PCI devices discovered | **PASS** |
| `S07` | PCI device without MSI capability | `[NOT APPLICABLE]`, never forced | **PASS** |
| `S08` | `MPO` disabled (`DisableOverlays=1`/`OverlayTestMode=5`) | `[CONFLICT]` detected | **PASS** |
| `S09` | `MPO` absent (default active) | `[CONFIGURED]`, 0 false positives | **PASS** |
| `S10` | BCD `disabledynamictick=Yes` / `useplatformclock=Yes` | `[CONFLICT]` detected, preserved | **PASS** |
| `S11` | Custom power plan (`CactusOS AMD`) | `[CONFLICT]` detected, not overwritten | **PASS** |
| `S12` | `StorPort\TelemetryPerformanceEnabled` absent | `[CONFIGURED]` (default off) | **PASS** |

---

## 4. Modified Files & `[NOT RUN]` Checks

### Modified / Created Files
- `c:\Users\User\Documents\beta\release-repo\Win11-System-Optimizer.ps1`
- `c:\Users\User\Documents\beta\release-repo\CONFIGURATION_VALIDATION_FIX_REPORT.md`

### `[NOT RUN]` Checks
- **Live `-Mode Apply` + `-Mode Rollback` of the new fixes on a clean VM:** `[NOT RUN]` (host system must remain unmodified; previous AppOnFly trial session expired).
- **WPR / WPA / LatencyMon / PresentMon Before-vs-After trace comparison:** `[NOT RUN]` (tools not installed on host and no modifications applied).
