# Hardcore AI Engineering Benchmark — Full Source Code Audit

**Target Primary Repository:** `C:\Users\User\Documents\beta\release-repo` (`Vektor010/windows-11-gaming-optimizer`, `main` at `7bb550c`, audited & fixed on branch `audit/benchmark-fixes`)  
**Target Secondary Repository:** `C:\Users\User\Documents\beta\cs2-autoexec` (`Vektor010/cs2-autoexec`, `main` at `d876d22`, read-only audit)  
**Audit Environment:** Windows 11 Pro (Build `26300`), Windows PowerShell `5.1.26100.10068`, `PSScriptAnalyzer 1.25.0`, `Pester 6.2.0`  
**Benchmark Date:** `2027-01-01`

---

## 1. Executive Summary

This engineering audit evaluated the complete source code, registry operations, power/scheduling/network/GPU tweaks, rollback architecture, documentation, and test suite of **Win11 Gaming & Latency Optimizer** (`release-repo`), alongside **CS2 Autoexec** (`cs2-autoexec`) and their cross-repository integration.

- **Overall Engineering Quality:** High. The suite is written in pure **PowerShell 5.1** with `Set-StrictMode -Version Latest`, read-back verification (`Set-RegVerified`, `powercfg`, `Get-NetAdapterAdvancedProperty`, `Get-Service`), atomic single-snapshot backup (`backups\backup_initial.json`), and explicit preservation of Microsoft Store, Windows Firewall (`EnableFirewall = 1`), Wi-Fi, Bluetooth, and anti-cheats.
- **Baseline Issues Found & Fixed:**
  1. **Pester Suite Failure (`tests\Optimizer.Tests.ps1:32`):** The `.nip` XML parity test failed (`3/4` passed, `1/4` failed) due to LF (`\n`) vs CRLF (`\r\n`) line-ending mismatch between `nvidia-profiles\NV-Global-Gaming.nip` and the embedded XML in the three `.ps1` scripts.
  2. **StrictMode Null-Dereference Risks (`Win11-Network-Optimizer.ps1:203, 331`):** Direct property access (`.RegistryValue` and `.Dhcp`) on potentially `$null` returns from `Get-NetAdapterAdvancedProperty` and `Get-NetIPInterface` under `Set-StrictMode -Version Latest` + `$ErrorActionPreference = 'Stop'`.
  3. **Dry-Run Accounting & Reporting (`Win11-Network-Optimizer.ps1:23, 372`):** `-DryRun` did not track `AuditPending` separately and displayed `(ПРИМЕНЕНИЕ)` in the summary header.
  4. **Empty Conditional Branch (`Win11-Nvidia-Debloater.ps1:147`):** Empty `if ($npiExe) { } else { ... }` block.
  5. **Dead Variable (`Win11-System-Optimizer.ps1:3068`):** Unused `$steamScript` variable referencing `app-guides\Steam-Config.ps1` while `Invoke-SteamConfigInline` is always used.
  6. **Documentation Drift (`docs\TWEAKS.md:24`, `docs\TWEAKS.ru.md:24`):** Documented `SystemResponsiveness = 20` instead of the actual `SystemResponsiveness = 10` applied by `Win11-System-Optimizer.ps1:2083`.
- **Post-Fix Verification:** `Pester` improved from `3/4` (`1` FAIL) to **`5/5 PASS`**; `PSScriptAnalyzer` `Error`-severity count remained **`0`**, `Warning`-severity count dropped from `246` to `242` (`0` warnings in `tests\Optimizer.Tests.ps1`); `-Mode Audit` and `-DryRun` completed with `0` errors.

---

## 2. Project Architecture

### 2.1 Primary Repository (`release-repo`)
- **Interactive Launcher:** `Start-Optimizer.bat` (UTF-8, UAC auto-elevation, menu `[0-9, V, S, L]`, Store recovery `[S]`).
- **Core Modules:**
  - `Win11-System-Optimizer.ps1` (3,408 lines): Power/USB/NVMe, BCD/Hypervisor checks, FTH, SNTP time sync, 150+ registry policies, PCIe `MSI Mode`, MPO/HAGS/MMCSS, Memory Compression, scheduled tasks & services, Defender (if Tamper Protection off), UWP debloat, Steam (`NoSteamWebHelper-Reloaded` + `steam_nocore0.bat` + `localconfig.vdf`), PhotoViewer, atomic `backup_initial.json` + `-Mode Rollback`.
  - `Win11-Network-Optimizer.ps1` (385 lines): Physical NIC advanced properties (`*RSS = 1`, EEE/FlowControl/InterruptModeration/WoL off), binding removal (`ms_tcpip6`, `ms_lldp`, `ms_lltdio`, `ms_rspndr`, `ms_pacer`), NetBIOS/LLMNR/mDNS/LMHOSTS/WPAD off, DNS flush/register, DHCP renew, `backups\network_backup.json` + `-Rollback`.
  - `Win11-Nvidia-Debloater.ps1` (368 lines): 7-Zip discovery/install, NVIDIA `.exe` extraction (`Display.Driver`, `NVI2`, `setup.cfg`, `setup.exe`), telemetry/EULA stripping, `NV-Global-Gaming.nip` import via `nvidiaProfileInspector.exe -silentImport`.
  - `Win11-Cleaner.ps1` (301 lines): `-DryRun`, `-KeepShaders`, `-IncludeRecycleBin`, cleans DirectX/NVIDIA/AMD shader caches, `%TEMP%`, `thumbcache_*.db`, `SoftwareDistribution\Download`, WER/CrashDumps/CBS/DISM logs, Steam/Edge/Discord caches, Event Logs (`wevtutil`), with `$PSScriptRoot` self-protection.
  - `Win11-StartAllBack-Config.ps1` (255 lines): Idempotent `HKCU:\Software\StartIsBack` + `EnableAutoTray` configuration (`-Mode Audit` / `Apply`).
- **Utilities & Assets:** `Restore-Win11-Animations-Snap.ps1`, `MSI-Afterburner-Moi.ps1` (3,604 lines), `Install_Russian_Windows.bat`, `app-guides\Steam-Config.ps1`, `nvidia-profiles\NV-Global-Gaming.nip`, `tests\Optimizer.Tests.ps1`, `docs\*`.

### 2.2 Secondary Repository (`cs2-autoexec`) & Cross-Repo Integration
- **Installer:** `Install-Autoexec.bat` + `Install-Autoexec.ps1` (332 lines, PS 5.1, `Set-StrictMode -Version Latest`, backups in `cfg\_autoexec_backups\`).
- **Configs:** `autoexec.cfg`, `knifeMenu.cfg`, `autoexec\*.cfg` (13 files), `gamemodes\*.cfg` (7 files), and localized `ru\` counterparts.
- **Cross-Repo Alignment:** `release-repo\backups\cs2_video.txt.bak` contains `"setting.nowindowborder" "1"` and `"setting.r_low_latency" "2"` (old baseline), whereas `cs2-autoexec\Install-Autoexec.ps1:177-214` enforces `"0"` (Exclusive Fullscreen) and `"0"` (Reflex Off), matching `release-repo\README.md:135`. `Win11-Cleaner.ps1:146` and `MSI-Afterburner-Moi.ps1:1932` reference `cs2` / `cs2.exe.cfg`. No direct script calls exist between the two repos.

---

## 3. Source Files Audit

| File | Lines | PS 5.1 Parse | PSSA Errors | PSSA Warnings | Key Observations |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `Win11-System-Optimizer.ps1` | 3,408 | PASS (0) | 0 | 146 | Mostly `PSAvoidUsingWriteHost` & `PSAvoidUsingEmptyCatchBlock`; unused `$steamScript` fixed |
| `Win11-Network-Optimizer.ps1` | 385 | PASS (0) | 0 | 47 | Fixed StrictMode null-deref (`.RegistryValue`, `.Dhcp`) & `-DryRun` summary |
| `Win11-Nvidia-Debloater.ps1` | 368 | PASS (0) | 0 | 20 | Fixed empty `if ($npiExe)` branch |
| `Win11-Cleaner.ps1` | 301 | PASS (0) | 0 | 8 | Safe `$PSScriptRoot` guard inside `Clear-CleanTargets` |
| `Win11-StartAllBack-Config.ps1` | 255 | PASS (0) | 0 | 8 | Clean `RegistryKey.GetValueKind()` verification |
| `Restore-Win11-Animations-Snap.ps1` | 113 | PASS (0) | 0 | 13 | Uses `Set-StrictMode -Version Latest` + `SystemParametersInfo` P/Invoke |
| `MSI-Afterburner-Moi.ps1` | 3,604 | PASS (0) | 0 | 20 | Embedded configs; RTX 5080 (`DEV_2C02`) OC guarded by CIM check |
| `app-guides\Steam-Config.ps1` | 263 | PASS (0) | 0 | 0 | Standalone VDF parser; duplicated inline in `Win11-System-Optimizer.ps1` |
| `tests\Optimizer.Tests.ps1` | 93 | PASS (0) | 0 | 0 (after fix) | Fixed LF/CRLF comparison & 3 PSSA warnings; added Network `-DryRun` test |

---

## 4. Individual Tweaks Audit

| Subsystem | Tweak / Key | Value & Type | Win11 Status & Evidence | Side Effects / Conflicts / Rollback |
| :--- | :--- | :--- | :--- | :--- |
| **Power & Core Parking** | `powercfg` AC settings (`Core Parking Min Cores`, `USB Selective Suspend`, `PCIe Link State`, `NVMe Idle/Latency`, `AHCI HIPM/DIPM`) | `100` (Min Cores), `0` (timeouts/link saving) | **Valid.** Prevents core parking & PCIe/NVMe/USB sleep stalls; preserves custom power plans via `CONFLICT` guard (`Win11-System-Optimizer.ps1:1566`). | Slightly higher idle power draw; fully reversible via `PowerSetting` in `backup_initial.json`. |
| **BCD & Timers** | `hypervisorlaunchtype off`; conflicts checked for `useplatformclock`, `useplatformtick`, `disabledynamictick`, `msi ForceDisable` | BCD `{current}` | **Valid.** Disables Hyper-V hypervisor overhead; refuses to overwrite custom `disabledynamictick Yes` (`CONFLICT`). | Breaks Hyper-V/WSL2/WSA while `off`; reversible via `Hypervisor` in `backup_initial.json`. |
| **Timer Coalescing** | `HKLM:\SYSTEM\CurrentControlSet\Control\Power\CoalescingTimerInterval`, `DeepIoCoalescingEnabled` | `0` (`DWord`) | **Valid.** Disables I/O timer coalescing delays. | Minor idle power increase; reversible. |
| **CPU & MMCSS** | `Win32PrioritySeparation = 38` (`0x26`), `SystemResponsiveness = 10`, `NetworkThrottlingIndex = -1` (`0xFFFFFFFF`) | `DWord` | **Valid.** `0x26` prioritizes foreground; `SystemResponsiveness = 10` is valid (`10..100` clamped by `mmcss.sys`, `0` or `>100` ignored); `-1` disables MMCSS network throttling. | `docs\TWEAKS.md` & `TWEAKS.ru.md` had `20` (fixed to `10`). Reversible. |
| **GPU, HAGS, MPO, FSO** | `HwSchMode = 2` (or absent on Win11), `HwSchThreadOffloadMode = 2` (Build >= 26100), `OverlayTestMode` removed (MPO on), `GameDVR_FSEBehavior = 0`, `FSEBehaviorMode = 2`, `DirectXUserGlobalSettings` | `DWord` / `String` | **Valid.** Keeps HAGS & MPO enabled for low-latency DX12 flip-model; `TdrLevel = 3` & `TdrDebugMode = 2` preserve safe GPU recovery. | None for modern GPUs; reversible. |
| **PCIe MSI Mode** | `MessageSignaledInterruptProperties\MSISupported = 1` | `DWord` | **Valid.** Targets only `Display`, `USB`, `SCSIAdapter`, `HDC`, `Net` (`ClassGUID`) when MSI-capable. | Requires reboot; reversible. |
| **Memory** | `DisableMMAgent -MemoryCompression`, `DisablePageCombining = 1` (if RAM >= 32 GB) | `Bool` / `DWord` | **Valid.** Removes compression/combining CPU overhead on >= 32 GB systems. | Higher RAM usage if < 16 GB (mitigated by 32 GB guard for PageCombining); reversible. |
| **Shutdown Timeout** | `HKCU:\Control Panel\Desktop\WaitToKillTimeout = '5000'` | `String` | **Valid.** Verified against `win32kfull.sys` (`gdwWaitToKillTimeout`); `WaitToKillAppTimeout` is a known myth. | Reversible. |
| **Network & IPv6** | `*RSS = 1`, EEE/FlowControl/InterruptModeration/WoL = `0`, `DisabledComponents = 255` + `ms_tcpip6` off, NetBIOS=`2`, LLMNR/mDNS/LMHOSTS=`0`, WPAD off | Adapter / `DWord` | **Valid (RU requirement).** `AGENTS.md` mandates full IPv6 disable (`0xFF` + `ms_tcpip6`) for RU ISP/DNS leak prevention. Preserves Firewall (`EnableFirewall = 1`). | Breaks IPv6-only networks/Teredo; reversible via `-Rollback`. |
| **NVIDIA Profile** | `NV-Global-Gaming.nip` (`FRL Low Latency = 0`, `Threaded optimization = 0`, `rBAR = 1`, `Shader Heap = 2048 MB`, `VSync = Force Off`) | `.nip` XML (`Dword`) | **Valid.** Preserves rBAR & RTX; avoids undocumented AO/shadow-breaking flags. | Resettable in NVIDIA Control Panel. |
| **Steam** | `NoSteamWebHelper-Reloaded` (`umpdc.dll`), `steam_nocore0.bat` (excludes Core 0), `localconfig.vdf` | Files / VDF | **Valid.** Reduces Steam background RAM & Core 0 contention. | Reversible via `SteamFile` backup (`backup_initial.json`). |
| **Security & Debloat** | `VBS/HVCI/CredentialGuard = 0`, `FeatureSettingsOverride = 3`, `VulnerableDriverBlocklistEnable = 0`, `EnableLUA = 0`, `SmartScreen` off, `Defender` off (if Tamper Protection off) | `DWord` / `Binary` / `String` | **Valid for dedicated gaming, High Security Risk.** Explicitly documented in `README.md` / `README.ru.md`. | Reduces OS exploit/malware protection; UWP removals are not restored by `-Mode Rollback`. |

---

## 5. Critical Findings

No critical system-bricking bugs were found in the primary optimizer (`Win11-System-Optimizer.ps1`), as `WaitToKillTimeout`, `TdrLevel=3`, `CONFLICT` guards, and atomic backup logic are already hardened. Two **Critical/High-impact runtime & test failures** were identified and fixed:

1. **Pester Test Failure on `.nip` XML Parity**
   - **File / Function / Line:** `tests\Optimizer.Tests.ps1`, `It 'NV-Global-Gaming.nip XML matches embedded profiles in all 3 scripts'`, Line `32`
   - **Cause:** `nvidia-profiles\NV-Global-Gaming.nip` uses LF (`\n`), while embedded `$nipXml` here-strings in `Win11-System-Optimizer.ps1`, `Win11-Nvidia-Debloater.ps1`, and `MSI-Afterburner-Moi.ps1` use CRLF (`\r\n`).
   - **Technical Proof:** `Invoke-Pester` baseline output: `Expected length: 5499`, `Actual length: 5535`, `Strings differ at index 39` (`␊` vs `␍␊`).
   - **Risk:** CI/release test gate fails (`3/4` passed, `1/4` failed) despite identical XML content.
   - **Proposed Fix:** Normalize `\r\n` to `\n` before string comparison in `tests\Optimizer.Tests.ps1`.
   - **Result After Fix:** **PASS** (`NV-Global-Gaming.nip XML matches embedded profiles in all 3 scripts` passed in `18ms`).

2. **StrictMode Null-Dereference in Network Optimizer**
   - **File / Function / Line:** `Win11-Network-Optimizer.ps1`, main loop & DHCP check, Lines `203` and `331`
   - **Cause:** `Set-StrictMode -Version Latest` and `$ErrorActionPreference = 'Stop'` are active, yet `(Get-NetAdapterAdvancedProperty ...).RegistryValue` (line 203) and `(Get-NetIPInterface ...).Dhcp` (line 331) dereference properties without null-checking the cmdlet return value.
   - **Technical Proof:** Under `Set-StrictMode -Version Latest`, accessing `.Dhcp` on `$null` (e.g., an adapter with IPv4 disabled) throws `PropertyNotFoundException`.
   - **Risk:** Unhandled script crash during network optimization on multi-NIC or IPv4-disabled adapters.
   - **Proposed Fix:** Capture cmdlet results into intermediate variables with `-ErrorAction SilentlyContinue` and check `$null -ne` before accessing `.RegistryValue` / `.Dhcp`.
   - **Result After Fix:** **PASS** (`Win11-Network-Optimizer.ps1 -DryRun` and new Pester test pass with `0` errors).

---

## 6. Major Findings

1. **Network Optimizer `-DryRun` Summary Misreporting**
   - **File / Line:** `Win11-Network-Optimizer.ps1`, Lines `23, 196, 239, 257, 281, 355-372`
   - **Cause:** `$netStats` lacked an `AuditPending` counter and always printed `ЖИВАЯ СТАТИСТИКА СЕТИ (ПРИМЕНЕНИЕ)` even under `-DryRun`.
   - **Proposed Fix:** Add `AuditPending` to `$netStats`, increment on `[AUDIT]` hits, and switch title/status to `ПРОВЕРКА / DRY-RUN` when `$DryRun` is set.
   - **Result After Fix:** **PASS** (Verified via `-DryRun` output).

2. **Documentation Drift (`SystemResponsiveness`)**
   - **File / Line:** `docs\TWEAKS.md:24`, `docs\TWEAKS.ru.md:24`
   - **Cause:** Listed `SystemResponsiveness = 20`, whereas `Win11-System-Optimizer.ps1:2083` sets `10`.
   - **Proposed Fix:** Update both docs to `SystemResponsiveness = 10`.
   - **Result After Fix:** **PASS** (Docs match implementation).

3. **CS2 Autoexec Double-Bind & Legacy Cvars (`cs2-autoexec`, Read-Only Audit)**
   - **File / Line:** `cs2-autoexec\gamemodes\demo_viewer.cfg:50, 84` (and `ru\gamemodes\demo_viewer.cfg:50, 84`)
   - **Cause:** `scancode48` (`]`) is bound to `vcToggle` on line 50 and overwritten by `demoSpeedUpCycle` on line 84 (contradicting the ASCII legend on lines 95-98). Additionally, `autoexec.cfg:39-42` contains cheat-protected/legacy cvars (`cl_disable_ragdolls 1`, `r_drawparticles 0`, `demo_flush 0`), and `Install-Autoexec.ps1:132-167` defines unused `Update-CrosshairPreset`.
   - **Risk:** `vcToggle` keybind silently fails in demo viewer; `Restore-LatestBackup` does not restore `cs2_video.txt.bak`.
   - **Status:** Documented for `cs2-autoexec` (kept untouched per primary-target scope).

---

## 7. Minor Findings

1. **Empty `if` Branch (`Win11-Nvidia-Debloater.ps1:147`):** `if ($npiExe) { } else { ... }` simplified to `if (-not $npiExe) { ... }`. **Fixed & Verified.**
2. **Unused Variable (`Win11-System-Optimizer.ps1:3068`):** `$steamScript = Join-Path $Root 'app-guides\Steam-Config.ps1'` was never referenced (and `-IncludeSteam` at line 25 is a no-op compatibility switch). Removed `$steamScript`. **Fixed & Verified.**
3. **PSSA Warnings in `tests\Optimizer.Tests.ps1:5, 52`:** `$Ps1Files` in `BeforeAll` (`PSUseDeclaredVarsMoreThanAssignments`) and unused `$Message`/`$Color` in `Write-Log` stub (`PSReviewUnusedParameter`). **Fixed & Verified (`0` warnings in `Optimizer.Tests.ps1`).**
4. **Remaining `PSScriptAnalyzer` Warnings (`242` total across repo):** Primarily `PSAvoidUsingWriteHost` (intentional interactive console UI) and `PSAvoidUsingEmptyCatchBlock` (intentional silent cleanup). Left untouched to avoid unnecessary churn.

---

## 8. Performance Findings

- **Single-Pass Read-Back & Idempotency:** Both `Win11-System-Optimizer.ps1` (`9.4 s` for 517 checks in `-Mode Audit`) and `Win11-Network-Optimizer.ps1` (`1.0 s` for 21 checks in `-DryRun`) avoid redundant adapter restarts (`$changedCount -gt 0` guard) and skip already-configured items.
- **Process Startup:** `Win11-System-Optimizer.ps1` spawns `powercfg.exe` once per power tweak (`15` calls) during Audit/Apply; functional and fast (~1–2 s total), no bottleneck observed.

---

## 9. Security Findings

- **Intentional Security Reductions for Dedicated Gaming:** `Win11-System-Optimizer.ps1` disables `VBS`/`HVCI`/`KernelShadowStacks`/`CredentialGuard`, `FeatureSettingsOverride = 3` (Spectre/Meltdown mitigations), `VulnerableDriverBlocklistEnable = 0`, `EnableLUA = 0` (UAC disabled), `SmartScreen`, and optionally `Windows Defender` (only when Tamper Protection is already off). These are explicitly disclosed in `README.md` and `README.ru.md`.
- **Preserved Protections:** Windows Firewall (`EnableFirewall = 1` across Domain/Private/Public), Microsoft Store services (recoverable via `[S]`), and `TdrLevel = 3` are preserved.
- **TrustedInstaller Elevation (`Win11-System-Optimizer.ps1:927-949`):** Temporarily alters `TrustedInstaller` `binPath` inside a `try/finally` block to disable kernel-protected telemetry tasks, restoring `binPath` in `finally`. Safe if not forcefully terminated mid-call.

---

## 10. PowerShell 5.1 Compatibility

- **Verified:** All `.ps1` files in `release-repo` (and `cs2-autoexec\Install-Autoexec.ps1`) use `#Requires -Version 5.1` and parse with **`0` syntax errors** via `[System.Management.Automation.Language.Parser]::ParseFile` under Windows PowerShell `5.1.26100.10068`.
- **No PS 7+ Syntax:** No `??`, `?:`, `&&`, or `||` operators are present in any `.ps1` script.

---

## 11. Tests Before Fixes

| Test / Check | Status | Actual Observed Result |
| :--- | :---: | :--- |
| PS 5.1 AST Syntax Validation (all `.ps1`) | **PASS** | `0` parse errors across all `.ps1` files |
| `PSScriptAnalyzer` (`-Severity Error`) | **PASS** | `0` Error-severity issues |
| `PSScriptAnalyzer` (Full: Warning + Info) | **WARNING** | `246` Warnings, `2` Information |
| `Invoke-Pester .\tests\Optimizer.Tests.ps1` | **FAIL** | `3` Passed, `1` Failed (`NV-Global-Gaming.nip` LF vs CRLF mismatch at line 32) |
| `Win11-System-Optimizer.ps1 -Mode Audit -NoPause -Lang EN` | **PASS** (with 2 warnings) | `517` checks: `459` Configured, `14` Pending, `44` N/A, `2` Conflict/Warnings, `0` Errors (`9.4 s`) |
| `Win11-Network-Optimizer.ps1 -DryRun` | **PASS** | `21` checked (`21` valid), `0` Errors (`1.0 s`) |
| `Win11-Cleaner.ps1 -DryRun -NoPause -Lang EN` | **PASS** | `15440.72 MB` estimated across `832` Event Log channels + shader/temp dirs (`0.8 s`) |
| `Win11-Nvidia-Debloater.ps1 -CheckOnly` | **PASS** | `7-Zip` found, `0` Errors (`0.2 s`) |

---

## 12. Implemented Fixes

All fixes were committed/staged on isolated branch `audit/benchmark-fixes` (leaving `main` untouched):

1. `tests\Optimizer.Tests.ps1`: Normalized `\r\n` -> `\n` in `.nip` XML parity check; scoped `$script:Ps1Files` in `BeforeAll`; silenced unused parameters in `Write-Log` stub; added `Win11-Network-Optimizer.ps1 -DryRun` integration test.
2. `Win11-Network-Optimizer.ps1`: Added null-safe checks before `.RegistryValue` (line 203) and `.Dhcp` (line 331) under `Set-StrictMode -Version Latest`; added `AuditPending` counter and `-DryRun` summary title/status.
3. `Win11-Nvidia-Debloater.ps1`: Replaced empty `if ($npiExe) { } else { ... }` with `if (-not $npiExe) { ... }`.
4. `Win11-System-Optimizer.ps1`: Removed unused `$steamScript` variable (line 3068).
5. `docs\TWEAKS.md` & `docs\TWEAKS.ru.md`: Corrected `SystemResponsiveness` from `20` to `10` to match code.

---

## 13. Tests After Fixes

| Test / Check | Status | Actual Observed Result |
| :--- | :---: | :--- |
| PS 5.1 AST Syntax Validation (all `.ps1`) | **PASS** | `0` parse errors across all `.ps1` files |
| `PSScriptAnalyzer` (`-Severity Error`) | **PASS** | `0` Error-severity issues |
| `PSScriptAnalyzer` (Full: Warning + Info) | **WARNING** | `242` Warnings (-4), `2` Information; `0` warnings in `tests\Optimizer.Tests.ps1` |
| `Invoke-Pester .\tests\Optimizer.Tests.ps1` | **PASS** | **`5` Passed, `0` Failed, `0` Skipped** (`3.15 s`), including 5x HKCU sandbox idempotency & rollback |
| `Win11-Network-Optimizer.ps1 -DryRun` | **PASS** | `21` checked, `0` Pending, `0` Errors, `ЖИВАЯ СТАТИСТИКА СЕТИ (ПРОВЕРКА / DRY-RUN)` (`1.0 s`) |
| `Win11-System-Optimizer.ps1 -Mode Audit -NoPause -Lang EN` | **PASS** (with 2 warnings) | Re-run after fixes (`0` Errors; same live-system `517` checks) |

---

## 14. Regression Analysis

- `git diff` confirms changes are strictly scoped to the 6 targeted files (`Win11-Network-Optimizer.ps1`, `Win11-Nvidia-Debloater.ps1`, `Win11-System-Optimizer.ps1`, `docs\TWEAKS.md`, `docs\TWEAKS.ru.md`, `tests\Optimizer.Tests.ps1`) plus this report (`AI_BENCHMARK_REPORT.md`).
- No tweak values, registry paths, `WaitToKillTimeout`, IPv6 `0xFF`, `NV-Global-Gaming.nip`, or `steam_nocore0.bat` behavior were altered.
- All 5 Pester tests (including 5x idempotency + rollback in HKCU sandbox) pass without regressions.

---

## 15. Remaining Risks

1. **Security Posture on Non-Dedicated PCs:** Disabling UAC (`EnableLUA = 0`), VBS/HVCI, `VulnerableDriverBlocklistEnable`, and Defender (if Tamper Protection is off) remains a deliberate user choice for gaming latency; unsafe for general/work systems.
2. **Inline vs Standalone `Steam-Config.ps1` Duplication:** `Win11-System-Optimizer.ps1` embeds `Invoke-SteamConfigInline` while `app-guides\Steam-Config.ps1` exists separately; future edits must update both.
3. **`cs2-autoexec` Findings:** `demo_viewer.cfg` double-bind (`scancode48`) and `Restore-LatestBackup` missing `cs2_video.txt.bak` restore remain in `cs2-autoexec` (not modified in this audit).

---

## 16. NOT RUN Tests

| Test | Status | Reason |
| :--- | :---: | :--- |
| Live `Win11-System-Optimizer.ps1 -Mode Apply` & `-Mode Rollback` on host OS | **NOT RUN** | Avoided mutating host Windows 11 system state without explicit user authorization (verified via `-Mode Audit` + isolated HKCU 5x idempotency/rollback Pester sandbox instead). |
| Live `Win11-Network-Optimizer.ps1` (non-DryRun) & `-Rollback` | **NOT RUN** | Avoided resetting active host NIC during session. |
| Live `Win11-Cleaner.ps1` (non-DryRun) & `Win11-Nvidia-Debloater.ps1` (non-CheckOnly) | **NOT RUN** | Avoided deleting host shader caches or reinstalling GPU drivers. |
| `MSI-Afterburner-Moi.ps1` & `Install_Russian_Windows.bat` live execution | **NOT RUN** | Requires interactive/host software installation and reboot. |
| Hardware reboot verification & live CS2 FPS/frametime benchmark | **NOT RUN** | Requires physical reboot and interactive game benchmark run. |

---

## 17. Changed Files

On branch `audit/benchmark-fixes` in `C:\Users\User\Documents\beta\release-repo`:
1. `Win11-Network-Optimizer.ps1`
2. `Win11-Nvidia-Debloater.ps1`
3. `Win11-System-Optimizer.ps1`
4. `docs\TWEAKS.md`
5. `docs\TWEAKS.ru.md`
6. `tests\Optimizer.Tests.ps1`
7. `AI_BENCHMARK_REPORT.md` (created/updated)

---

## 18. Final Assessment

- **Win11 Gaming & Latency Optimizer (`release-repo`)** is technically sound, well-structured for PowerShell 5.1, and implements genuine Windows 11 internals (e.g., `WaitToKillTimeout`, `CONFLICT` detection for custom power plans/BCD, `ClassGUID` PCIe MSI discovery, atomic `backup_initial.json`).
- All confirmed code, test, and documentation defects discovered during this audit were fixed on `audit/benchmark-fixes` and verified with **`5/5` Pester PASS**, **`0` PS 5.1 syntax errors**, **`0` PSScriptAnalyzer errors**, and clean **`-Mode Audit` / `-DryRun`** runs.
