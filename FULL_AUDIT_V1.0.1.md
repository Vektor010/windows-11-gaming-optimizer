# Technical Audit Report — Win11 Gaming & Latency Optimizer v1.0.1

**Test Environment:** AppOnFly Cloud Windows VPS (`Microsoft Windows Server 2025 Standard`, Build `26100`, `1,674,184 KB` RAM, `Ethernet 2` Hyper-V NIC, English `en-US` system locale)  
**Audit Date:** 2026-12-20 (UTC+5)  
**Scope:** Live execution of `Win11-Gaming-Optimizer-v1.0.1.zip` across `Start-Optimizer.bat`, `Win11-System-Optimizer.ps1`, `Win11-Network-Optimizer.ps1`, `Win11-Cleaner.ps1`, `Win11-StartAllBack-Config.ps1`, logs, registry state, and Rollback.

---

## 1. Executive Summary

Live testing on a clean Windows Server 2025 (Build 26100) RDP instance uncovered **four High-severity functional/UX defects** that did not show up in static syntax checks:
1. Disabling Remote Desktop (`fDenyTSConnections = 1`) forcibly terminated active RDP sessions mid-run.
2. Removing `Microsoft.WindowsTerminal` closed the host terminal mid-run when launched from Windows Terminal with a reparented PID.
3. `Win11-Cleaner.ps1` deleted the optimizer's own directory (`backups\`, `logs\`, and scripts) when extracted inside `%TEMP%`.
4. `Start-Optimizer.bat` had Unix `LF` line endings (causing an infinite loop in `cmd.exe`), and `cmd.exe` `echo` on an English locale rendered Cyrillic menu items as `????`.

All four defects were fixed in commits `fbfa22b`, `f19db3c`, `53ea90d`, and `def3a7d`, and `v1.0.1` release assets were updated. Subsequent live re-tests verified the RDP guard, Windows Terminal guard, `%TEMP%` self-preservation, `Win11-Network-Optimizer.ps1` (`100%`), `Win11-Cleaner.ps1` (`790.31 MB` freed), `Win11-StartAllBack-Config.ps1`, post-Apply Audit (`99.5%` compliance, `0` errors), and `Rollback` (`3/3` restored, `0` warnings/errors).

**Release Readiness Verdict:** **CONDITIONAL / NOT FULLY SIGNED OFF FOR ALL TARGETS.** Core logic is verified on Build `26100` Server RDP, while post-reboot stability, non-admin execution, real gaming benchmarks (FPS/frametime/input lag), Windows 10, local Russian Windows 11, and live visual re-check of commit `def3a7d` remain **`[NOT RUN]`** due to the 15-minute AppOnFly trial limit.

---

## 2. Findings & Defects (Severity Classified)

| ID | Severity | Component | Defect & Reproduction | Status & Fix |
| :--- | :--- | :--- | :--- | :--- |
| **AUD-01** | **High** | `Win11-System-Optimizer.ps1` | Setting `fDenyTSConnections = 1` during `[2/6]` immediately severed the active AppOnFly RDP connection (`HTTP 403` on reconnect). | **Fixed (`fbfa22b`)**: Skips `fDenyTSConnections = 1` when `$env:SESSIONNAME -like 'RDP-*'`. Verified live in `opt2` & `opt3`. |
| **AUD-02** | **High** | `Win11-System-Optimizer.ps1` | Removing `Microsoft.WindowsTerminal` in `[4.3]` terminated the running PowerShell window mid-execution when `ParentProcessId` lookup missed `WindowsTerminal.exe`. | **Fixed (`f19db3c`)**: Checks `$env:WT_SESSION` in addition to parent process traversal. |
| **AUD-03** | **High** | `Win11-Cleaner.ps1` / `Cleaner-Tweaks.ps1` | When extracted to `%TEMP%\opt2`, `%TEMP%` cleanup deleted all `.ps1` files, `logs\`, and `backups\backup_initial.json`. | **Fixed (`f19db3c`)**: Excludes `$PSScriptRoot` and its ancestor path chain during cleanup. Verified live in `opt3`. |
| **AUD-04** | **High** | `Start-Optimizer.bat` | (a) Saved with Unix `LF` (`LF=44, CRLF=0`), causing `cmd.exe` `goto menu` byte-offset failure and an infinite error loop; (b) `cmd.exe` `echo` printed `????` for Cyrillic on `en-US` Windows. | **Fixed (`53ea90d`, `def3a7d`)**: Enforced Windows `CRLF` via `.gitattributes` and switched menu rendering inside `Start-Optimizer.bat` to UTF-8 PowerShell `Write-Host`. Local `cmd.exe` exit `0` verified; live AppOnFly visual check of `def3a7d` **`[NOT RUN]`** (trial expired). |
| **AUD-05** | **Medium** | `Win11-System-Optimizer.ps1` | `Sense` and `SecurityHealthService` remained `Pending Apply` (`2` warnings) when Windows Defender Tamper Protection was left enabled. | **By Design / Open**: Expected Windows kernel protection; requires manual Tamper Protection disable or reboot. |
| **AUD-06** | **Low** | `Win11-System-Optimizer.ps1` | First-run inside Windows Terminal defers `Microsoft.WindowsTerminal` removal until a second run in classic `conhost`. | **Documented**: Intentional two-step behavior so the active terminal does not crash mid-run. |

---

## 3. Script & Dependency Verification

| File | Static Parse | Live Execution Result (AppOnFly Build 26100) |
| :--- | :--- | :--- |
| `Win11-System-Optimizer.ps1` | `0` syntax errors | `Apply` (`417` checks, `0` errors, `2` Defender warnings); `Audit` (`418` checks, `401` valid, `99.5%`, `0` errors); `Rollback` (`3/3` restored, `0` errors). |
| `Win11-Network-Optimizer.ps1` | `0` syntax errors | `Apply`: `11/11` verified on `Ethernet 2` (`100%`, `2.1–2.4 s`, `УСПЕШНО`). |
| `Win11-Cleaner.ps1` | `0` syntax errors | `Apply`: `790.31 MB` freed (`opt2`), `4.57 MB` freed (`opt3`), `1151` EventLog channels cleared, `opt3` folder preserved. `DryRun`: `27.62 MB`, `1.0 s`, `AUDIT COMPLETED`. |
| `Win11-StartAllBack-Config.ps1` | `0` syntax errors | `Apply`: Cleanly exited `[NOT APPLICABLE] StartAllBack не обнаружен`. |
| `Win11-Nvidia-Debloater.ps1` | `0` syntax errors | `[SKIPPED]` cleanly by main optimizer (no NVIDIA GPU on Hyper-V VPS); standalone interactive run **`[NOT RUN]`**. |
| `MSI-Afterburner-Moi.ps1` | `0` syntax errors | Interactive installer **`[NOT RUN]`** on headless VPS. |
| `Install_Russian_Windows.bat` | `LF=183, CRLF=183` | Full `ru-RU` language pack install **`[NOT RUN]`** (would require reboot). |
| `Start-Optimizer.bat` | `CRLF` enforced | `53ea90d` tested `[1]`, `[5]`, `[0]` cleanly (no errors); `def3a7d` UTF-8 PowerShell menu tested locally (`CMD_EXIT=0`), AppOnFly visual check **`[NOT RUN]`**. |

---

## 4. Registry Tweaks: Expected vs. Observed State

Verified directly via `Get-ItemProperty` after `Win11-System-Optimizer.ps1 -Mode Apply` on AppOnFly Build `26100`:

| Registry Path | Value Name | Expected | Observed | Status |
| :--- | :--- | :---: | :---: | :---: |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU` | `NoAutoUpdate` | `1` (DWord) | `1` | **Verified** |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU` | `AUOptions` | `2` (DWord) | `2` | **Verified** |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU` | `NoAutoRebootWithLoggedOnUsers` | `1` (DWord) | `1` | **Verified** |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` | `TargetReleaseVersion` | `1` (DWord) | `1` | **Verified** |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` | `ProductVersion` | `Windows 11` | `Windows 11` | **Verified** |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` | `TargetReleaseVersionInfo` | `<DisplayVersion>` | `24H2` | **Verified** |
| `HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server` | `fDenyTSConnections` | `0` (in RDP) / `1` (Console) | `0` (RDP kept alive) | **Verified** |
| `HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management` | `DisablePageCombining` | Skipped if RAM `< 32 GB` | Skipped (`1.6 GB` VPS) | **Verified** |
| `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System` | `EnableLUA` | `0` (effective after reboot) | Applied in `Apply`; reboot effect **`[NOT RUN]`** | **Partial** |

---

## 5. Windows Event Log & Optimizer Logs

- **Optimizer Logs (`logs\`):** Created automatically with UTF-8 BOM (`optimizer_initial.log` `50,006–51,526 B`; `optimizer_2026-12-20.log` `49,275–99,278 B`). Zero script errors recorded (`Errors: 0`).
- **Windows Event Log (`System` & `Application`, Level `1`–`2`, last 30 minutes):** Checked at `04:19` via `Get-WinEvent`. Result: **0 Critical/Error events** after `Win11-Cleaner.ps1` cleared `1,151` channels and through all subsequent `Audit` and `Rollback` runs. Pre-Cleaner baseline Event Log errors were cleared during the `Cleaner` test and not archived separately.

---

## 6. Benchmark: Before / After (AppOnFly Build 26100)

*Note: All numbers below are direct observations on a 1.6 GB RAM Hyper-V VPS. No synthetic speed claims are made.*

| Metric | Before | After | Delta / Notes |
| :--- | :---: | :---: | :--- |
| **RAM Used (Run `opt2`)** | `1108.7 MB` | `721.1 MB` | `-387.6 MB` (`-27.7%`) |
| **RAM Free (Run `opt2`)** | `292.3 MB` | `679.8 MB` | `+387.5 MB` (`+27.7%`) |
| **RAM Used (Run `opt3`)** | `1057.7 MB` | `797.2 MB` | `-260.5 MB` (`-15.2%`) |
| **Free Disk Space (`C:`)** | `36.72 GB` | `37.59 GB` | `+790.31 MB` est. freed (`opt2` Cleaner) |
| **Processes** | `79 -> 81` (`opt2`) | `81 -> 80` (`opt3`) | Within normal variance |
| **Audit Execution Time** | — | `15.7–39.0 s` | Across `418–421` checks |
| **Network Optimizer Time** | — | `2.1–2.4 s` | `11/11` checks |
| **Boot / App Launch Time** | — | **`[NOT RUN]`** | Requires OS reboot |
| **CPU / Scheduler / Timer Latency** | — | **`[NOT RUN]`** | No kernel trace/LatencyMon run |
| **Gaming FPS / Frametime / Input Lag** | — | **`[NOT RUN]`** | No GPU / game installed on VPS |

---

## 7. Rollback & Idempotency (Re-Run) Verification

- **Re-Run Idempotency:** Running `Win11-System-Optimizer.ps1 -Mode Audit` after `Apply` reported `401` Already Configured, `2` Pending Apply (Defender kernel services), `15` Skipped (N/A), `0` Errors, **`99.5%` Compliance**. Running `Apply` a second time (`opt3`) modified only `4` remaining items with `0` errors.
- **Rollback (`-Mode Rollback`):** Executed on `opt3\backups\backup_initial.json`:
  - Restored power plan (`8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c`) and `3` EdgeUpdate registry entries (`0` warnings/errors).
  - Archived consumed snapshot to `backups\backup_restored_20261220_041831.json`.

---

## 8. Modified Files & Commits

- `fbfa22b` — `Win11-System-Optimizer.ps1`: Skip `fDenyTSConnections = 1` inside active `RDP-*` sessions.
- `f19db3c` — `Win11-System-Optimizer.ps1`, `Win11-Cleaner.ps1`, `Start-Optimizer.bat`: Guard Windows Terminal via `$env:WT_SESSION`; protect `$PSScriptRoot` from `%TEMP%` cleanup; Russian menu translation.
- `53ea90d` — `Start-Optimizer.bat`, `.gitattributes`: Enforce Windows `CRLF` line endings and full `%SystemRoot%\System32\chcp.com` path.
- `def3a7d` — `Start-Optimizer.bat`: Render UTF-8 Russian menu via PowerShell `Write-Host` to eliminate `????` in `cmd.exe` on non-RU locales.

---

## 9. Remaining `[NOT RUN]` Items & Risks

- **`[NOT RUN]`** Post-reboot verification (`EnableLUA = 0` token elevation, Defender kernel services stopped, boot time).
- **`[NOT RUN]`** Non-administrator user execution test (verifying UAC prompt behavior on standard user accounts).
- **`[NOT RUN]`** Windows 10 compatibility, local Russian Windows 11 24H2/25H2/26H2 physical hardware test, NVIDIA `.nip` + `MSI-Afterburner-Moi.ps1`, and gaming FPS/frametime/input lag benchmarks.
- **`[NOT RUN]`** Live AppOnFly screenshot of `def3a7d` UTF-8 PowerShell menu inside `Start-Optimizer.bat` (trial expired before re-upload).

---

## 10. Overall Assessment

- **Stability:** **High** on tested Windows Server 2025 Build `26100` once RDP, Terminal, Cleaner-TEMP, and `CRLF` fixes were applied (`0` script errors, `0` Event Log errors).
- **Security:** **Acceptable with caveats** — preserves Microsoft Store, Firewall service (`mpssvc`), Wi-Fi, Bluetooth, and MPO; disables UAC (`EnableLUA = 0`) and Defender when Tamper Protection is off, which is explicitly intended by the optimizer's profile.
- **Performance:** **Measured RAM & Disk reductions only** (`-260.5` to `-387.6 MB` RAM immediately; `790.31 MB` disk freed); gaming FPS/frametime/latency gains remain **`[NOT RUN]`** until tested on physical hardware with a GPU.
