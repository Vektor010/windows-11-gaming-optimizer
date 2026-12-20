# Full QA & Noverse Technical Audit Report — `Win11-System-Optimizer.ps1`

**Date:** 2026-12-20  
**Target Script:** `Win11-System-Optimizer.ps1` (`0e4acf9` tested live across 5 full `Apply -> Rollback` cycles) & `Win11-Network-Optimizer.ps1` (`0e4acf9`)  
**Live Test Environment:** AppOnFly Trial Windows (`Microsoft Windows Server 2025 Standard`, `DisplayVersion 24H2`, `Build 26100`)  
**Technical Reference:** [Noverse Win-Config Documentation](https://noverse.dev/docs/win-config/)

---

## 1. Executive Summary & Russian UTF-8 Encoding Audit

| Check | Status | Observed Evidence |
| --- | --- | --- |
| **UTF-8 BOM across all 6 PS1 files** | **PASS** | All 6 files verified `UTF8_BOM=True` |
| **PowerShell 5.1 Console / Pipe / Log UTF-8** | **PASS** | `optimizer_2026-12-20.log` (4,823 lines) & `optimizer_initial.log` (551 lines) on AppOnFly: `HasGarbledQuestionMarks=false`, `QuestionMarkMatches=0`, clean Cyrillic (`[ПРИМЕНЕНО]` x2069, `[ВОССТАНОВЛЕНО]` x2046, `[УЖЕ НАСТРОЕНО]` x353, `[ПРОПУЩЕНО]` x125, `[ВНИМАНИЕ]` x70, `[ИНФО]` x20) |
| **Syntax Parse (`ParseFile`)** | **PASS** | `ParseErrors=0` across all 6 `.ps1` files on `0e4acf9` |
| **5 Full Cycles `Apply -> Rollback` (`Win11-System-Optimizer.ps1`)** | **PASS** | Cycle 1: `Apply Exit=0` (`421` changed, `65` already, `0` errors, `100%` verified, `72.0s`, backup=`410`) / `Rollback Exit=0` (`410` restored, `0` errors). Cycles 2–5: `Apply Exit=0` (`412` changed, `72` already, `0` errors, `100%` verified) / `Rollback Exit=0` (`409` restored, `0` errors). All 5 `AFTER` snapshots byte-identical (`40` tracked diffs); all 5 `ROLLBACK` snapshots byte-identical (exact BEFORE match on Registry, Power Plan, Scheduled Tasks, and Services; sole runtime diff: `ClipSVC` `StartType=3 Manual` restored, runtime state remained `Stopped`) |
| **Network Optimizer (`Win11-Network-Optimizer.ps1`)** | **PASS** | `ExitCode=0`, `11/11` applied & verified (`100%`, `7.3s`, `0` errors, `0` warnings) on `Ethernet 2`; RDP preserved safely |
| **Protected Tasks/Services (`[ВНИМАНИЕ]` / `[WARN]`)** | **PASS (Graceful)** | 9 SYSTEM-protected tasks (`WindowsAI\Settings\InitialConfiguration`, `SdbinstMergeDbTask`, 5x `UpdateOrchestrator\*`, `Refresh Group Policy Cache`, `Chkdsk\SyspartRepair`) + 2 kernel-protected services (`Sense`, `SecurityHealthService`) logged `[ВНИМАНИЕ]` without crashing; `0` `[FAIL]` lines |
| **Reboot Persistence Verification** | **[NOT RUN]** | Executing `shutdown /r /t 0` inside AppOnFly terminates the trial VM (`HTTP 403` on reconnect); skipped after recording all 5 cycles |

---

## 2. Independent BEFORE / AFTER / ROLLBACK Verification (Cycles 1–5)

- **Power Plan:** `381b4222-... (Balanced)` -> `8c5e7fda-... (High performance)` -> `381b4222-... (Balanced)`
- **Key Registry States (`BEFORE | AFTER [C1-C5] | ROLLBACK [C1-C5]`):**
  - `HwSchMode`: `<ABSENT> | 2 | <ABSENT>`
  - `OverlayTestMode` (MPO): `<ABSENT> | <ABSENT> | <ABSENT>`
  - `GameDVR_Enabled` / `AllowGameDVR` / `AutoGameModeEnabled`: `<ABSENT> | 0/0/1 | <ABSENT>`
  - `Win32PrioritySeparation`: `2 | 38 | 2`
  - `DisableSearch` / `DisableWebSearch`: `<ABSENT> | 1 | <ABSENT>`
  - `FeatureSettingsOverride` / `Mask`: `<ABSENT> | 3 | <ABSENT>`
  - `MitigationOptions`: `<ABSENT> | 22-22-22-00-00-02-... | <ABSENT>`
  - `VulnerableDriverBlocklistEnable`: `1 | 0 | 1`
  - `TdrLevel`: `<ABSENT> | 3 | <ABSENT>`
  - `EnableVirtualizationBasedSecurity` (CCS & Policies): `<ABSENT> | 0 | <ABSENT>`
  - `SvcHostSplitThresholdInKB`: `3774873 | 3670016 | 3774873`
  - `DisableWpbtExecution`: `<ABSENT> | 1 | <ABSENT>`
  - `NtfsDisableLastAccessUpdate`: `2147483651 | 1 | 2147483651`
  - `Tcpip6\DisabledComponents`: `<ABSENT> | 255 | <ABSENT>`
  - `EnableLUA`: `1 | 0 | 1` | `AllowTelemetry`: `1 | 0 | 1` | `FTH\Enabled`: `1 | 0 | 1`
  - `TurnOffWindowsCopilot`, `DisableRecall`, `GlobalUserDisabled`, `ShowCopilotButton`, `TaskbarMn`, `EnableTransparency`, `WindowsStore\AutoDownload=2`: all verified applied in C1–C5 and restored identically in C1–C5.
- **Services (`BEFORE | AFTER [C1-C5] | ROLLBACK [C1-C5]`):**
  - `DiagTrack`, `SysMain`, `RemoteRegistry`: `Automatic/Running/2 -> Disabled/Stopped/4 -> Automatic/Running/2`
  - `SCardSvr`, `ScDeviceEnum`, `SCPolicySvc`, `HvHost`, `XblAuthManager`: `Manual/Stopped/3 -> Disabled/Stopped/4 -> Manual/Stopped/3`
  - `wuauserv`, `InstallService`: `Manual/Running/3 -> Manual/Running/3 -> Manual/Running/3` (Store preserved)
  - `ClipSVC`: `Manual/Running/3 -> Manual/Stopped/3 -> Manual/Stopped/3` (`StartType` restored; runtime state remained `Stopped`)

---

## 3. Fixes Applied During Audit

1. **`bf8947f` — Protected Scheduled Tasks (`Access is denied` / `0x80070005`):** Wrapped `Disable-ScheduledTask` in `try/catch`; SYSTEM-protected tasks log `[WARN]` instead of aborting before `backup_initial.json`.
2. **`bf8947f` — Protected Services:** Replaced rigid `throw` in Services loops with `[WARN]`.
3. **`bf8947f` — Duplicate Registry Entry:** Removed duplicate `Windows.SystemToast.SecurityAndMaintenance\Enabled` at line `1697`.
4. **`bf8947f` — `-NoPause` Guard:** Guarded `TamperProtection` `Read-Host` prompt with `if (-not $NoPause)`.
5. **`0e4acf9` — UTF-8 Console & Redirect Encoding:** Enforced `[Console]::InputEncoding`, `[Console]::OutputEncoding`, `$OutputEncoding`, `Out-File:Encoding=utf8`, and `chcp 65001` across all 6 `.ps1` scripts.
## 4. Complete Tweak-by-Tweak Audit Table (All Entries in `Win11-System-Optimizer.ps1`)

| # | Line | Type | Tweak / Key / Target | Expected Value | Noverse Reference URL | Apply (Round 1) | Independent Check | Undo (Post-Fix) | 5x Cycle | Reboot | Verdict |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | L1493 | REG_VER | `HKLM:\SYSTEM\CurrentControlSet\Services\usb\DisableSelectiveSuspend` | `1` | https://noverse.dev/win-config/peripheral/usb-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 2 | L1610 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy\LetAppsRunInBackground` | `2` | https://noverse.dev/win-config/privacy/background-apps/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 3 | L1612 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR\AllowGameDVR` | `0` | https://noverse.dev/win-config/privacy/xbox-game-bar/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 4 | L1613 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR\AppCaptureEnabled` | `0` | https://noverse.dev/win-config/privacy/xbox-game-bar/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 5 | L1614 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR\HistoricalCaptureEnabled` | `0` | https://noverse.dev/win-config/privacy/xbox-game-bar/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 6 | L1615 | REG | `HKCU:\System\GameConfigStore\GameDVR_Enabled` | `0` | https://noverse.dev/win-config/privacy/xbox-game-bar/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 7 | L1617 | REG | `HKCU:\System\GameConfigStore\GameDVR_FSEBehavior` | `0` | https://noverse.dev/win-config/system/fso/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 8 | L1618 | REG | `HKCU:\System\GameConfigStore\GameDVR_FSEBehaviorMode` | `2` | https://noverse.dev/win-config/system/fso/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 9 | L1619 | REG | `HKCU:\System\GameConfigStore\GameDVR_HonorUserFSEBehaviorMode` | `0` | https://noverse.dev/win-config/system/fso/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 10 | L1620 | REG | `HKCU:\System\GameConfigStore\GameDVR_DXGIHonorFSEWindowsCompatible` | `0` | https://noverse.dev/win-config/system/fso/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 11 | L1622 | REG | `HKCU:\Control Panel\Mouse\MouseSensitivity` | `'10'` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 12 | L1623 | REG | `HKCU:\Control Panel\Mouse\MouseSpeed` | `'0'` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 13 | L1624 | REG | `HKCU:\Control Panel\Mouse\MouseThreshold1` | `'0'` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 14 | L1625 | REG | `HKCU:\Control Panel\Mouse\MouseThreshold2` | `'0'` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 15 | L1626 | REG | `HKCU:\Control Panel\Desktop\MouseWheelRouting` | `2` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 16 | L1627 | REG | `HKCU:\Control Panel\Desktop\MenuShowDelay` | `'0'` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 17 | L1629 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects\VisualFXSetting` | `3` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 18 | L1630 | REG | `HKCU:\Control Panel\Desktop\UserPreferencesMask` | `([byte[]](0x90, 0x00, 0x00, 0x80, 0x10, 0x00,...` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 19 | L1631 | REG | `HKCU:\Control Panel\Desktop\DragFullWindows` | `'1'` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 20 | L1632 | REG | `HKCU:\Control Panel\Desktop\FontSmoothing` | `'2'` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 21 | L1633 | REG | `HKCU:\Control Panel\Desktop\WindowArrangementActive` | `'0'` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 22 | L1634 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\SnapAssist` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 23 | L1635 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\EnableSnapAssistFlyout` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 24 | L1636 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\EnableSnapBar` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 25 | L1637 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\DITest` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 26 | L1638 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\EnableTaskGroups` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 27 | L1639 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\SnapFill` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 28 | L1640 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\JointResize` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 29 | L1641 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\IconsOnly` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 30 | L1642 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\ListviewAlphaSelect` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 31 | L1643 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\ListviewShadow` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 32 | L1644 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarAnimations` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 33 | L1645 | REG | `HKCU:\Software\Microsoft\Windows\DWM\EnableAeroPeek` | `0` | https://noverse.dev/win-config/system/dwm-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 34 | L1646 | REG | `HKCU:\Software\Microsoft\Windows\DWM\AlwaysHibernateThumbnails` | `0` | https://noverse.dev/win-config/system/dwm-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 35 | L1647 | REG | `HKCU:\SOFTWARE\Policies\Microsoft\Windows\DWM\DisallowAnimations` | `1` | https://noverse.dev/win-config/system/dwm-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 36 | L1648 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DWM\DisallowAnimations` | `1` | https://noverse.dev/win-config/system/dwm-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 37 | L1649 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\TurnOffSPIAnimations` | `1` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 38 | L1650 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\EnableFirstLogonAnimation` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 39 | L1651 | REG | `HKCU:\Control Panel\Desktop\WindowMetrics\MinAnimate` | `'0'` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 40 | L1653 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-338388Enabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 41 | L1654 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-338389Enabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 42 | L1655 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-338393Enabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 43 | L1656 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-353694Enabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 44 | L1657 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-353696Enabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 45 | L1658 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-310093Enabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 46 | L1659 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SystemPaneSuggestionsEnabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 47 | L1660 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SoftLandingEnabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 48 | L1662 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment\POWERSHELL_TELEMETRY_OPTOUT` | `'1'` | https://noverse.dev/win-config/power/power-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 49 | L1663 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment\DOTNET_CLI_TELEMETRY_OPTOUT` | `'1'` | https://noverse.dev/win-config/privacy/general-telemetry/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 50 | L1665 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization\DODownloadMode` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 51 | L1667 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard\EnableVirtualizationBasedSecurity` | `0` | https://noverse.dev/win-config/security/vbs-hvci/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 52 | L1668 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard\HVCIMATRequired` | `0` | https://noverse.dev/win-config/security/vbs-hvci/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 53 | L1669 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\EnableVirtualizationBasedSecurity` | `0` | https://noverse.dev/win-config/security/vbs-hvci/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 54 | L1670 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\HyperVVirtualizationBasedSecurityOptOut` | `1` | https://noverse.dev/win-config/security/vbs-hvci/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 55 | L1671 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\RequirePlatformSecurityFeatures` | `0` | https://noverse.dev/win-config/security/vbs-hvci/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 56 | L1672 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Locked` | `0` | https://noverse.dev/win-config/security/vbs-hvci/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 57 | L1673 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity\Enabled` | `0` | https://noverse.dev/win-config/security/vbs-hvci/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 58 | L1674 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity\HVCIMATRequired` | `0` | https://noverse.dev/win-config/security/vbs-hvci/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 59 | L1675 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity\Locked` | `0` | https://noverse.dev/win-config/security/vbs-hvci/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 60 | L1676 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\KernelShadowStacks\Enabled` | `0` | https://noverse.dev/win-config/security/vbs-hvci/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 61 | L1677 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\KernelShadowStacks\AuditModeEnabled` | `0` | https://noverse.dev/win-config/security/vbs-hvci/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 62 | L1678 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\CredentialGuard\Enabled` | `0` | https://noverse.dev/win-config/security/vbs-hvci/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 63 | L1680 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\FeatureSettingsOverride` | `3` | https://noverse.dev/win-config/system/kernel-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 64 | L1681 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\FeatureSettingsOverrideMask` | `3` | https://noverse.dev/win-config/system/kernel-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 65 | L1682 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\CI\Config\VulnerableDriverBlocklistEnable` | `0` | https://noverse.dev/win-config/security/windows-defender/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 66 | L1683 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel\MitigationOptions` | `([byte[]](0x22,0x22,0x22,0x00,0x00,0x02,0x00,...` | https://noverse.dev/win-config/security/process-mitigations/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 67 | L1685 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy\VerifiedAndReputablePolicyState` | `0` | https://noverse.dev/win-config/security/windows-defender/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 68 | L1686 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\System\EnableSmartScreen` | `0` | https://noverse.dev/win-config/security/windows-defender/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 69 | L1687 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\SmartScreen\ConfigureAppInstallControlEnabled` | `1` | https://noverse.dev/win-config/security/windows-defender/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 70 | L1688 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\SmartScreen\ConfigureAppInstallControl` | `'Anywhere'` | https://noverse.dev/win-config/security/windows-defender/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 71 | L1689 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\SmartScreenEnabled` | `'Off'` | https://noverse.dev/win-config/security/windows-defender/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 72 | L1690 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\AicEnabled` | `'Anywhere'` | https://noverse.dev/win-config/security/windows-defender/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 73 | L1691 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppHost\EnableWebContentEvaluation` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 74 | L1692 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\AppHost\EnableWebContentEvaluation` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 75 | L1693 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\AppHost\PreventOverride` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 76 | L1694 | REG | `HKCU:\Software\Policies\Microsoft\Edge\SmartScreenEnabled` | `0` | https://noverse.dev/win-config/security/windows-defender/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 77 | L1695 | REG | `HKCU:\Software\Policies\Microsoft\Edge\SmartScreenPuaEnabled` | `0` | https://noverse.dev/win-config/security/windows-defender/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 78 | L1696 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\SmartScreen\AppAndBrowser_EdgeSmartScreenOff` | `1` | https://noverse.dev/win-config/security/windows-defender/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 79 | L1697 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\SmartScreen\AppAndBrowser_StoreAppsSmartScreenOff` | `1` | https://noverse.dev/win-config/security/windows-defender/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 80 | L1698 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\SmartScreen\AppAndBrowser_PuaSmartScreenOff` | `1` | https://noverse.dev/win-config/security/windows-defender/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 81 | L1699 | REG | `HKLM:\SOFTWARE\Microsoft\Windows Defender Security Center\Virus and threat protection\SummaryNotificationDisabled` | `1` | https://noverse.dev/win-config/security/windows-defender/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 82 | L1700 | REG | `HKLM:\SOFTWARE\Microsoft\Windows Defender Security Center\Virus and threat protection\NoActionNotificationDisabled` | `1` | https://noverse.dev/win-config/security/windows-defender/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 83 | L1701 | REG | `HKLM:\SOFTWARE\Microsoft\Windows Defender Security Center\Virus and threat protection\FilesBlockedNotificationDisabled` | `1` | https://noverse.dev/win-config/security/windows-defender/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 84 | L1702 | REG | `HKLM:\SOFTWARE\Microsoft\FTH\Enabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 85 | L1704 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize\EnableTransparency` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 86 | L1706 | REG | `HKCU:\Control Panel\Desktop\JPEGImportQuality` | `100` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 87 | L1708 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Appx\AllowAutomaticAppArchiving` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 88 | L1709 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection\AllowTelemetry` | `0` | https://noverse.dev/win-config/privacy/general-telemetry/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 89 | L1711 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Diagnostics\DiagTrack\EventTranscriptKey\EnableEventTranscript` | `0` | https://noverse.dev/win-config/privacy/general-telemetry/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 90 | L1712 | REG | `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\TelemetryController\RunsBlocked` | `1` | https://noverse.dev/win-config/privacy/general-telemetry/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 91 | L1713 | REG | `HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\System\AllowExperimentation` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 92 | L1714 | REG | `HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Bluetooth\AllowAdvertising` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 93 | L1715 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\WMI\Autologger\AutoLogger-Diagtrack-Listener\Start` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 94 | L1716 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\WMI\Autologger\Diagtrack-Listener\Start` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 95 | L1717 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\WMI\Autologger\SetupPlatformTel\Start` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 96 | L1718 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo\Enabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 97 | L1719 | REG | `HKCU:\Software\Microsoft\InputPersonalization\RestrictImplicitInkCollection` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 98 | L1720 | REG | `HKCU:\Software\Microsoft\InputPersonalization\RestrictImplicitTextCollection` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 99 | L1721 | REG | `HKCU:\Software\Microsoft\Personalization\Settings\AcceptedPrivacyPolicy` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 100 | L1723 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\CDP\RomeSdkChannelUserAuthzPolicy` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 101 | L1724 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\CDP\CdpSessionUserAuthzPolicy` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 102 | L1725 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\CDP\EnableRemoteLaunchToast` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 103 | L1726 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\CrossDeviceResume\Configuration\IsResumeAllowed` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 104 | L1727 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\System\EnableMmx` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 105 | L1728 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\FindMyDevice\AllowFindMyDevice` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 106 | L1729 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableSettingSync` | `2` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 107 | L1730 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\SettingSync\DisableSettingSyncUserOverride` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 108 | L1731 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\System\EnableFontProviders` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 109 | L1732 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\System\AllowCrossDeviceClipboard` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 110 | L1733 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection\DisableOneSettingsDownloads` | `1` | https://noverse.dev/win-config/privacy/general-telemetry/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 111 | L1734 | REG | `HKLM:\SOFTWARE\Microsoft\WindowsMitigation\UserPreference` | `1` | https://noverse.dev/win-config/security/process-mitigations/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 112 | L1735 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\FileHistory\Disabled` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 113 | L1736 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\NetCache\Enabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 114 | L1738 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot\TurnOffWindowsCopilot` | `1` | https://noverse.dev/win-config/privacy/microsoft-copilot/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 115 | L1739 | REG | `HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot\TurnOffWindowsCopilot` | `1` | https://noverse.dev/win-config/privacy/microsoft-copilot/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 116 | L1740 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI\DisableRecall` | `1` | https://noverse.dev/win-config/privacy/microsoft-copilot/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 117 | L1741 | REG | `HKCU:\Software\Policies\Microsoft\Windows\Explorer\DisableSearchBoxSuggestions` | `1` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 118 | L1742 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer\DisableSearchBoxSuggestions` | `1` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 119 | L1743 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarDa` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 120 | L1744 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Dsh\AllowNewsAndInterests` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 121 | L1745 | REG | `HKLM:\SOFTWARE\Microsoft\PolicyManager\default\NewsAndInterests\AllowNewsAndInterests\value` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 122 | L1746 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\System\EnableActivityFeed` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 123 | L1747 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\System\EnableCdp` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 124 | L1748 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\System\PublishUserActivities` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 125 | L1749 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\System\UploadUserActivities` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 126 | L1750 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Edge\StartupBoostEnabled` | `0` | https://noverse.dev/win-config/privacy/microsoft-edge/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 127 | L1751 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Edge\BackgroundModeEnabled` | `0` | https://noverse.dev/win-config/privacy/microsoft-edge/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 128 | L1752 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Edge\StandaloneHubsSidebarEnabled` | `0` | https://noverse.dev/win-config/privacy/microsoft-edge/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 129 | L1753 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate\AutoUpdateCheckPeriodMinutes` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 130 | L1754 | REG | `HKCU:\Software\Microsoft\EdgeUpdate\Clients\{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}\Commands\on-logon-autolaunch\Enabled` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 131 | L1755 | REG | `HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}\Commands\on-logon-autolaunch\AutoRunOnLogon` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 132 | L1756 | REG | `HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}\Commands\on-logon-startup-boost\AutoRunOnLogon` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 133 | L1757 | REG | `HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{56EB18F8-B008-4CBD-B6D2-8C97FE7E9062}\Commands\on-os-upgrade\AutoRunOnOSUpgrade` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 134 | L1759 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search\DisableSearch` | `1` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 135 | L1760 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search\DisableWebSearch` | `1` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 136 | L1761 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search\ConnectedSearchUseWeb` | `0` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 137 | L1762 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search\ConnectedSearchUseWebOverMeteredConnections` | `0` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 138 | L1763 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search\AllowCloudSearch` | `0` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 139 | L1764 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search\AllowSearchToUseLocation` | `0` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 140 | L1765 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search\PreventRemoteQueries` | `1` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 141 | L1766 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search\DisableRemovableDriveIndexing` | `1` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 142 | L1767 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search\EnableDynamicContentInWSB` | `0` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 143 | L1768 | REG | `HKCU:\Software\Policies\Microsoft\Windows\Explorer\DisableSearchHistory` | `1` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 144 | L1769 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings\IsDynamicSearchBoxEnabled` | `0` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 145 | L1770 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings\IsMSACloudSearchEnabled` | `0` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 146 | L1771 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings\IsAADCloudSearchEnabled` | `0` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 147 | L1772 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Search\BingSearchEnabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 148 | L1774 | REG | `HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\DomainProfile\EnableFirewall` | `0` | https://noverse.dev/win-config/security/windows-firewall/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 149 | L1775 | REG | `HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\StandardProfile\EnableFirewall` | `0` | https://noverse.dev/win-config/security/windows-firewall/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 150 | L1776 | REG | `HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\PublicProfile\EnableFirewall` | `0` | https://noverse.dev/win-config/security/windows-firewall/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 151 | L1777 | REG | `HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\DomainProfile\DisableNotifications` | `1` | https://noverse.dev/win-config/security/windows-firewall/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 152 | L1778 | REG | `HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\StandardProfile\DisableNotifications` | `1` | https://noverse.dev/win-config/security/windows-firewall/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 153 | L1779 | REG | `HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\PublicProfile\DisableNotifications` | `1` | https://noverse.dev/win-config/security/windows-firewall/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 154 | L1781 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications\ToastEnabled` | `0` | https://noverse.dev/win-config/system/notifications/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 155 | L1782 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\NOC_GLOBAL_SETTING_TOASTS_ENABLED` | `0` | https://noverse.dev/win-config/system/notifications/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 156 | L1783 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\NOC_GLOBAL_SETTING_ALLOW_NOTIFICATION_SOUND` | `0` | https://noverse.dev/win-config/system/notifications/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 157 | L1784 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\NOC_GLOBAL_SETTING_ALLOW_CRITICAL_TOASTS_ABOVE_LOCK` | `0` | https://noverse.dev/win-config/system/notifications/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 158 | L1785 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\NOC_GLOBAL_SETTING_ALLOW_TOASTS_ABOVE_LOCK` | `0` | https://noverse.dev/win-config/system/notifications/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 159 | L1786 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.Suggested\Enabled` | `0` | https://noverse.dev/win-config/system/notifications/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 160 | L1787 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.AutoPlay\Enabled` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 161 | L1788 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.SecurityAndMaintenance\Enabled` | `0` | https://noverse.dev/win-config/system/notifications/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 162 | L1789 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.StartupApp\Enabled` | `0` | https://noverse.dev/win-config/system/notifications/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 163 | L1790 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement\ScoobeSystemSettingEnabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 164 | L1792 | REG | `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\notepad.exe\UseFilter` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 165 | L1793 | REG | `HKCU:\Software\Microsoft\Notepad\ShowStoreBanner` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 166 | L1794 | REG | `HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32\` | `''` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 167 | L1796 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI\AllowRecallEnablement` | `0` | https://noverse.dev/win-config/privacy/microsoft-copilot/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 168 | L1797 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI\DisableAIDataAnalysis` | `1` | https://noverse.dev/win-config/privacy/microsoft-copilot/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 169 | L1798 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI\DisableClickToDo` | `1` | https://noverse.dev/win-config/privacy/microsoft-copilot/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 170 | L1799 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint\DisableCocreator` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 171 | L1800 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint\DisableGenerativeFill` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 172 | L1801 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint\DisableImageCreator` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 173 | L1803 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\ContentDeliveryAllowed` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 174 | L1804 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\FeatureManagementEnabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 175 | L1805 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\OemPreInstalledAppsEnabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 176 | L1806 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\PreInstalledAppsEnabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 177 | L1807 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\PreInstalledAppsEverEnabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 178 | L1808 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\RotatingLockScreenOverlayEnabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 179 | L1809 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SilentInstalledAppsEnabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 180 | L1810 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContentEnabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 181 | L1811 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-338387Enabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 182 | L1812 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager\SubscribedContent-353698Enabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 183 | L1813 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent\DisableCloudOptimizedContent` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 184 | L1814 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent\DisableConsumerAccountStateContent` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 185 | L1815 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent\DisableSoftLanding` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 186 | L1816 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent\DisableThirdPartySuggestions` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 187 | L1817 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent\DisableWindowsConsumerFeatures` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 188 | L1818 | REG | `HKCU:\Software\Policies\Microsoft\Windows\CloudContent\DisableWindowsSpotlightFeatures` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 189 | L1819 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\Start_IrisRecommendations` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 190 | L1821 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection\MaxTelemetryAllowed` | `0` | https://noverse.dev/win-config/privacy/general-telemetry/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 191 | L1822 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection\AllowDeviceNameInTelemetry` | `0` | https://noverse.dev/win-config/privacy/general-telemetry/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 192 | L1823 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection\DoNotShowFeedbackNotifications` | `1` | https://noverse.dev/win-config/privacy/general-telemetry/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 193 | L1824 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection\LimitDiagnosticLogCollection` | `1` | https://noverse.dev/win-config/privacy/general-telemetry/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 194 | L1825 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection\LimitDumpCollection` | `1` | https://noverse.dev/win-config/privacy/general-telemetry/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 195 | L1826 | REG | `HKCU:\Software\Policies\Microsoft\Windows\CloudContent\DisableTailoredExperiencesWithDiagnosticData` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 196 | L1827 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy\TailoredExperiencesWithDiagnosticDataEnabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 197 | L1828 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\SQMClient\Windows\CEIPEnable` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 198 | L1829 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppCompat\DisableInventory` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 199 | L1830 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\InputPersonalization\AllowInputPersonalization` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 200 | L1831 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\TextInput\AllowLinguisticDataCollection` | `0` | https://noverse.dev/win-config/privacy/general-telemetry/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 201 | L1832 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\TabletPC\PreventHandwritingDataSharing` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 202 | L1833 | REG | `HKCU:\Software\Microsoft\Siuf\Rules\NumberOfSIUFInPeriod` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 203 | L1834 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive\DisableFileSyncNGSC` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 204 | L1835 | REG | `HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Windows\Pen\PLOC\Settings\TrackingEnabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 205 | L1836 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting\AutoApproveOSDumps` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 206 | L1837 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors\DisableLocationScripting` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 207 | L1839 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\CredUI\DisablePasswordReveal` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 208 | L1840 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance\fAllowToGetHelp` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 209 | L1841 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services\fAllowToGetHelp` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 210 | L1842 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services\fAllowUnsolicited` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 211 | L1843 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\MRT\DontOfferThroughWUAU` | `1` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 212 | L1844 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\MRT\DontReportInfectionInformation` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 213 | L1845 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\PreviewBuilds\AllowBuildPreview` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 214 | L1846 | REG | `HKCU:\Software\Microsoft\GameBar\ShowStartupPanel` | `0` | https://noverse.dev/win-config/privacy/xbox-game-bar/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 215 | L1847 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\Power\HibernateEnabledDefault` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 216 | L1849 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\DisableWpbtExecution` | `1` | https://noverse.dev/win-config/security/wpbt/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 217 | L1851 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\BitLocker\PreventDeviceEncryption` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 218 | L1852 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Attachments\SaveZoneInformation` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 219 | L1853 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Attachments\SaveZoneInformation` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 220 | L1855 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\ExcludeWUDriversInQualityUpdate` | `1` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 221 | L1856 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DriverSearching\DontSearchWindowsUpdate` | `1` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 222 | L1857 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DriverSearching\SearchOrderConfig` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 223 | L1858 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching\SearchOrderConfig` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 224 | L1859 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching\DontSearchWindowsUpdate` | `1` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 225 | L1860 | REG | `HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings\ExcludeWUDriversInQualityUpdate` | `1` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 226 | L1861 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Device Metadata\PreventDeviceMetadataFromNetwork` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 227 | L1862 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AllowOptionalContent` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 228 | L1863 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AllowTemporaryEnterpriseFeatureControl` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 229 | L1864 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\ManagePreviewBuildsPolicyValue` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 230 | L1865 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU\AUOptions` | `2` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 231 | L1866 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU\NoAutoUpdate` | `1` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 232 | L1867 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU\AutomaticMaintenanceEnabled` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 233 | L1868 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU\NoAutoRebootWithLoggedOnUsers` | `1` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 234 | L1870 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\Power\EnergyEstimationEnabled` | `0` | https://noverse.dev/win-config/power/power-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 235 | L1871 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power\HiberbootEnabled` | `0` | https://noverse.dev/win-config/power/power-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 236 | L1873 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors\DisableLocation` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 237 | L1875 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\EnableLUA` | `0` | https://noverse.dev/win-config/security/uac/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 238 | L1876 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\ConsentPromptBehaviorAdmin` | `0` | https://noverse.dev/win-config/security/uac/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 239 | L1877 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\PromptOnSecureDesktop` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 240 | L1878 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\EnableVirtualization` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 241 | L1880 | REG | `HKCU:\Console\%%Startup\DelegationConsole` | `'{B23D10C0-E52E-411E-9D5B-C09FDF709C7D}'` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 242 | L1881 | REG | `HKCU:\Console\%%Startup\DelegationTerminal` | `'{B23D10C0-E52E-411E-9D5B-C09FDF709C7D}'` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 243 | L1883 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\LaunchTo` | `1` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 244 | L1884 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel\{20D04FE0-3AEA-1069-A2D8-08002B30309D}` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 245 | L1885 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\ClassicStartMenu\{20D04FE0-3AEA-1069-A2D8-08002B30309D}` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 246 | L1886 | REG | `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\Maintenance\WakeUp` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 247 | L1887 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Biometrics\Enabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 248 | L1889 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Personalization\NoLockScreen` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 249 | L1890 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\HideFileExt` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 250 | L1891 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\Hidden` | `1` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 251 | L1892 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\UseCompactMode` | `1` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 252 | L1893 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\NamingTemplates\ShortcutNameTemplate` | `'%s.lnk'` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 253 | L1894 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize\AppsUseLightTheme` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 254 | L1895 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize\SystemUsesLightTheme` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 255 | L1896 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize\AppsUseLightTheme` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 256 | L1898 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\HwSchMode` | `2` | https://noverse.dev/win-config/system/hags/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 257 | L1899 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\HwSchTreatExperimentalAsStable` | `0` | https://noverse.dev/win-config/system/hags/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 258 | L1900 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\Scheduler\HwSchThreadOffloadMode` | `2` | https://noverse.dev/win-config/system/hags/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 259 | L1901 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\Scheduler\HwQueuedRenderPacketGroupLimit` | `2` | https://noverse.dev/win-config/system/hags/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 260 | L1902 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\TdrLevel` | `3` | https://noverse.dev/win-config/system/hags/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 261 | L1903 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\TdrDebugMode` | `2` | https://noverse.dev/win-config/system/hags/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 262 | L1904 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem\DisableDeleteNotification` | `0` | https://noverse.dev/win-config/system/file-system-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 263 | L1905 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\WaitToKillServiceTimeout` | `'5000'` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 264 | L1906 | REG | `HKCU:\Control Panel\Desktop\WaitToKillTimeout` | `'5000'` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 265 | L1907 | REG | `HKCU:\Control Panel\Desktop\HungAppTimeout` | `'5000'` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 266 | L1908 | REG | `HKCU:\Control Panel\Desktop\AutoEndTasks` | `'0'` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 267 | L1909 | REG | `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\SystemResponsiveness` | `20` | https://noverse.dev/win-config/system/mmcss-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 268 | L1910 | REG | `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\NetworkThrottlingIndex` | `10` | https://noverse.dev/win-config/system/mmcss-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 269 | L1911 | REG | `HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters\DisabledComponents` | `255` | https://noverse.dev/win-config/network/ipv6/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 270 | L1912 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl\Win32PrioritySeparation` | `38` | https://noverse.dev/win-config/system/priority-separation/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 271 | L1913 | REG | `HKCU:\Software\Microsoft\DirectX\UserGpuPreferences\DirectXUserGlobalSettings` | `'SwapEffectUpgradeEnable=1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 272 | L1914 | REG | `HKCU:\Software\Microsoft\GameBar\AutoGameModeEnabled` | `1` | https://noverse.dev/win-config/system/game-mode/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 273 | L1915 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR\AllowAutoGameMode` | `1` | https://noverse.dev/win-config/system/game-mode/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 274 | L1916 | REG | `HKCU:\Software\Microsoft\GameBar\UseNexusForGameBarEnabled` | `0` | https://noverse.dev/win-config/privacy/xbox-game-bar/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 275 | L1917 | REG | `HKCU:\Software\Microsoft\GameBar\GamepadNexusChordEnabled` | `0` | https://noverse.dev/win-config/privacy/xbox-game-bar/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 276 | L1918 | REG | `HKCU:\Software\Microsoft\Multimedia\Audio\UserDuckingPreference` | `3` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 277 | L1919 | REG | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Authentication\LogonUI\BootAnimation\DisableStartupSound` | `1` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 278 | L1920 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarDeveloperSettings\TaskbarEndTask` | `1` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 279 | L1921 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem\LongPathsEnabled` | `1` | https://noverse.dev/win-config/system/file-system-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 280 | L1922 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\MultiTaskingAltTabFilter` | `3` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 281 | L1923 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\CDP\DragTrayEnabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 282 | L1924 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\DisallowShaking` | `1` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 283 | L1925 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\SvcHostSplitThresholdInKB` | `3670016` | https://noverse.dev/win-config/system/service-splitting/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 284 | L1926 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\Power\EnergyEstimation\TaggedEnergy\DisableTaggedEnergyLogging` | `1` | https://noverse.dev/win-config/power/power-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 285 | L1927 | REG | `HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters\SMB1` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 286 | L1928 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\OperationStatusManager\EnthusiastMode` | `1` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 287 | L1929 | REG | `HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Winlogon\RestartApps` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 288 | L1930 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\AutoplayHandlers\DisableAutoplay` | `1` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 289 | L1932 | REG | `HKCU:\Control Panel\International\sShortTime` | `'H:mm'` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 290 | L1933 | REG | `HKCU:\Control Panel\International\sTimeFormat` | `'H:mm:ss'` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 291 | L1934 | REG | `HKCU:\Control Panel\International\iTime` | `'1'` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 292 | L1935 | REG | `HKCU:\Control Panel\International\sShortDate` | `'dd.MM.yyyy'` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 293 | L1936 | REG | `HKCU:\Control Panel\International\sLongDate` | `"d MMMM yyyy 'Рі.'"` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 294 | L1937 | REG | `HKCU:\Control Panel\International\iFirstDayOfWeek` | `'0'` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 295 | L1939 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize\ColorPrevalence` | `1` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 296 | L1940 | REG | `HKCU:\Software\Microsoft\Windows\DWM\ColorPrevalence` | `0` | https://noverse.dev/win-config/system/dwm-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 297 | L1941 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent\AccentPalette` | `([byte[]](0x99,0xeb,0xff,0x00,0x4c,0xc2,0xff,...` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 298 | L1942 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent\StartColorMenu` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 299 | L1943 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent\AccentColorMenu` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 300 | L1944 | REG | `HKCU:\Software\Microsoft\Windows\DWM\EnableWindowColorization` | `1` | https://noverse.dev/win-config/system/dwm-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 301 | L1945 | REG | `HKCU:\Software\Microsoft\Windows\DWM\AccentColor` | `([int]0xff191919)` | https://noverse.dev/win-config/system/dwm-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 302 | L1946 | REG | `HKCU:\Software\Microsoft\Windows\DWM\ColorizationColor` | `([int]0xc4191919)` | https://noverse.dev/win-config/system/dwm-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 303 | L1947 | REG | `HKCU:\Software\Microsoft\Windows\DWM\ColorizationAfterglow` | `([int]0xc4191919)` | https://noverse.dev/win-config/system/dwm-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 304 | L1948 | REG | `HKCU:\Control Panel\Colors\Background` | `'0 0 0'` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 305 | L1950 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\ShowFrequent` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 306 | L1951 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\ShowCloudFilesInQuickAccess` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 307 | L1952 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\ShowSyncProviderNotifications` | `0` | https://noverse.dev/win-config/system/notifications/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 308 | L1953 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings\IsDeviceSearchHistoryEnabled` | `0` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 309 | L1954 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\CabinetState\FullPath` | `1` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 310 | L1955 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\FolderContentsInfoTip` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 311 | L1956 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\ShowInfoTip` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 312 | L1957 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\ShowPreviewHandlers` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 313 | L1958 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\SharingWizardOn` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 314 | L1959 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\ShowStatusBar` | `0` | https://noverse.dev/win-config/peripheral/usb-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 315 | L1960 | REG | `HKCU:\Software\Classes\CLSID\{F02C1A0D-BE21-4350-88B0-7367FC96EF3C}\System.IsPinnedToNameSpaceTree` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 316 | L1961 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Search\SearchboxTaskbarMode` | `0` | https://noverse.dev/win-config/system/windows-search/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 317 | L1962 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\ShowTaskViewButton` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 318 | L1963 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarMn` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 319 | L1964 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\ShowCopilotButton` | `0` | https://noverse.dev/win-config/privacy/microsoft-copilot/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 320 | L1965 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\EnableAutoTray` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 321 | L1967 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Search\BackgroundAppGlobalToggle` | `0` | https://noverse.dev/win-config/privacy/background-apps/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 322 | L1968 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications\GlobalUserDisabled` | `1` | https://noverse.dev/win-config/privacy/background-apps/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 323 | L1969 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy\LetAppsAccessSystemAIModels` | `2` | https://noverse.dev/win-config/privacy/background-apps/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 324 | L1970 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy\LetAppsAccessHumanPresence` | `2` | https://noverse.dev/win-config/privacy/background-apps/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 325 | L1971 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy\LetAppsAccessBackgroundSpatialPerception` | `2` | https://noverse.dev/win-config/privacy/background-apps/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 326 | L1972 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy\LetAppsAccessGazeInput` | `2` | https://noverse.dev/win-config/privacy/background-apps/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 327 | L1973 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy\LetAppsGetDiagnosticInfo` | `2` | https://noverse.dev/win-config/privacy/background-apps/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 328 | L1974 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy\LetAppsAccessMotion` | `2` | https://noverse.dev/win-config/privacy/background-apps/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 329 | L1975 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem\NtfsDisableLastAccessUpdate` | `1` | https://noverse.dev/win-config/system/file-system-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 330 | L1976 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\ShouldPrelaunchFileExplorer` | `0` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 331 | L1977 | REG | `HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power\SleepStudyDisabled` | `1` | https://noverse.dev/win-config/power/power-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 332 | L1978 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\StorageSense\AllowStorageSenseGlobal` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 333 | L1979 | REG | `HKCU:\Software\Microsoft\Lighting\AmbientLightingEnabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 334 | L1980 | REG | `HKCU:\Software\Microsoft\Lighting\ControlledByForegroundApp` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 335 | L1981 | REG | `HKLM:\SOFTWARE\Policies\WindowsNotepad\DisableAIFeatures` | `1` | https://noverse.dev/win-config/privacy/microsoft-copilot/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 336 | L1982 | REG | `HKCU:\Software\Microsoft\input\Settings\InsightsEnabled` | `0` | https://noverse.dev/win-config/privacy/microsoft-copilot/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 337 | L1983 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\CrossDeviceResume\Configuration\IsOneDriveResumeAllowed` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 338 | L1984 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\Lock Screen\LockScreenWidgetsEnabled` | `0` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 339 | L1985 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR\AudioCaptureEnabled` | `0` | https://noverse.dev/win-config/privacy/xbox-game-bar/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 340 | L1986 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR\CursorCaptureEnabled` | `0` | https://noverse.dev/win-config/privacy/xbox-game-bar/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 341 | L1987 | REG | `HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR\MicrophoneCaptureEnabled` | `0` | https://noverse.dev/win-config/privacy/xbox-game-bar/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 342 | L1988 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard\LsaCfgFlags` | `0` | https://noverse.dev/win-config/security/vbs-hvci/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 343 | L1989 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore\AutoDownload` | `2` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 344 | L1991 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Appx\RemoveDefaultMicrosoftStorePackages\Enabled` | `1` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 345 | L1992 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Appx\RemoveDefaultMicrosoftStorePackages\Microsoft.Copilot_8wekyb3d8bbwe\RemovePackage` | `1` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 346 | L1993 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Appx\RemoveDefaultMicrosoftStorePackages\Microsoft.MicrosoftOfficeHub_8wekyb3d8bbwe\RemovePackage` | `1` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 347 | L1994 | REG | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Appx\RemoveDefaultMicrosoftStorePackages\Clipchamp.Clipchamp_yxz26nhyzhsrt\RemovePackage` | `1` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 348 | L2004 | REG_VER | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\TargetReleaseVersion` | `1` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 349 | L2005 | REG_VER | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\ProductVersion` | `'Windows` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 350 | L2006 | REG_VER | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\TargetReleaseVersionInfo` | `$winDisplayVer` | https://noverse.dev/win-config/security/windows-update/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 351 | L2012 | REG_VER | `HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\fDenyTSConnections` | `1` | https://noverse.dev/docs/win-config/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 352 | L2045 | REG_VER | `HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\DisablePageCombining` | `1` | https://noverse.dev/win-config/system/kernel-values/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 353 | L2288 | REG_VER | `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons\29` | `"$blankIco,0"` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 354 | L2317 | TASK | `\Microsoft\Windows\Autochk\Proxy` | Disabled | https://noverse.dev/win-config/security/windows-update/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 355 | L2318 | TASK | `\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip` | Disabled | https://noverse.dev/win-config/peripheral/usb-values/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 356 | L2319 | TASK | `\Microsoft\Windows\Customer Experience Improvement Program\Consolidator` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 357 | L2320 | TASK | `\Microsoft\Windows\Sustainability\SustainabilityTelemetry` | Disabled | https://noverse.dev/win-config/privacy/general-telemetry/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 358 | L2321 | TASK | `\Microsoft\Windows\Windows Error Reporting\QueueReporting` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 359 | L2323 | TASK | `\Microsoft\Windows\Maintenance\WinSAT` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 360 | L2324 | TASK | `\Microsoft\Windows\Power Efficiency Diagnostics\AnalyzeSystem` | Disabled | https://noverse.dev/win-config/power/power-values/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 361 | L2325 | TASK | `\Microsoft\Windows\DiskFootprint\Diagnostics` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 362 | L2326 | TASK | `\Microsoft\Windows\DiskFootprint\StorageSense` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 363 | L2327 | TASK | `\Microsoft\Windows\MemoryDiagnostic\ProcessMemoryDiagnosticEvents` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 364 | L2328 | TASK | `\Microsoft\Windows\MemoryDiagnostic\RunFullMemoryDiagnostic` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 365 | L2329 | TASK | `\Microsoft\Windows\Speech\SpeechModelDownloadTask` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 366 | L2330 | TASK | `\Microsoft\Windows\RetailDemo\CleanupOfflineContent` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 367 | L2331 | TASK | `\Microsoft\Windows\Location\Notifications` | Disabled | https://noverse.dev/win-config/system/notifications/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 368 | L2332 | TASK | `\Microsoft\Windows\Location\WindowsActionDialog` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 369 | L2333 | TASK | `\Microsoft\Windows\Maps\MapsToastTask` | Disabled | https://noverse.dev/win-config/system/notifications/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 370 | L2334 | TASK | `\Microsoft\Windows\Maps\MapsUpdateTask` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 371 | L2335 | TASK | `\Microsoft\Windows\Sysmain\WsSwapAssessmentTask` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 372 | L2336 | TASK | `\Microsoft\Windows\Windows Media Sharing\UpdateLibrary` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 373 | L2338 | TASK | `\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 374 | L2339 | TASK | `\Microsoft\Windows\Application Experience\ProgramDataUpdater` | Disabled | https://noverse.dev/win-config/security/windows-update/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 375 | L2340 | TASK | `\Microsoft\Windows\Application Experience\PcaPatchDbTask` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 376 | L2341 | TASK | `\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 377 | L2342 | TASK | `\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticResolver` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 378 | L2343 | TASK | `\Microsoft\Windows\Shell\FamilySafetyMonitor` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 379 | L2344 | TASK | `\Microsoft\Windows\Shell\FamilySafetyRefreshTask` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 380 | L2345 | TASK | `\Microsoft\Windows\NetTrace\GatherNetworkInfo` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 381 | L2346 | TASK | `\Microsoft\Windows\PI\Sqm-Tasks` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 382 | L2347 | TASK | `\Microsoft\Windows\WDI\ResolutionHost` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 383 | L2348 | TASK | `\Microsoft\Windows\Device Information\Device` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 384 | L2349 | TASK | `\Microsoft\Windows\Device Information\Device User` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 385 | L2350 | TASK | `\Microsoft\Windows\DUSM\dusmtask` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 386 | L2352 | TASK | `\Microsoft\Windows\WindowsAI\Recall\InitialConfiguration` | Disabled | https://noverse.dev/win-config/privacy/microsoft-copilot/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 387 | L2353 | TASK | `\Microsoft\Windows\WindowsAI\Recall\PolicyConfiguration` | Disabled | https://noverse.dev/win-config/privacy/microsoft-copilot/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 388 | L2354 | TASK | `\Microsoft\Windows\WindowsAI\Settings\InitialConfiguration` | Disabled | https://noverse.dev/win-config/privacy/microsoft-copilot/ | FAIL (9add407 0x80070005) -> Fixed f8947f | FAIL (9add407) | [NOT RUN] | [NOT RUN] | [NOT RUN] | FIX |
| 389 | L2355 | TASK | `\Microsoft\Windows\WindowsAI\ClickToDo\ModelCachingIdle` | Disabled | https://noverse.dev/win-config/privacy/microsoft-copilot/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 390 | L2356 | TASK | `\Microsoft\Windows\WindowsAI\ClickToDo\ModelCachingLimit` | Disabled | https://noverse.dev/win-config/privacy/microsoft-copilot/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 391 | L2357 | TASK | `\Microsoft\Windows\WindowsAI\ClickToDo\ModelCachingUpdate` | Disabled | https://noverse.dev/win-config/privacy/microsoft-copilot/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 392 | L2359 | TASK | `\Microsoft\Windows\Feedback\Siuf\DmClient` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 393 | L2360 | TASK | `\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 394 | L2361 | TASK | `\Microsoft\Windows\PerformanceTrace\WhesvcToast` | Disabled | https://noverse.dev/win-config/system/notifications/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 395 | L2362 | TASK | `\Microsoft\Windows\Diagnosis\RecommendedTroubleshootingScanner` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 396 | L2363 | TASK | `\Microsoft\Windows\Diagnosis\UnexpectedCodePath` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 397 | L2364 | TASK | `\Microsoft\Windows\Flighting\OneSettings\RefreshCache` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 398 | L2365 | TASK | `\Microsoft\Windows\AccountHealth\RecoverabilityToastTask` | Disabled | https://noverse.dev/win-config/system/notifications/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 399 | L2366 | TASK | `\Microsoft\Windows\CloudExperienceHost\CreateObjectTask` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 400 | L2367 | TASK | `\Microsoft\Windows\Application Experience\MareBackup` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 401 | L2368 | TASK | `\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser Exp` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 402 | L2369 | TASK | `\Microsoft\Windows\Application Experience\PcaWallpaperAppDetect` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 403 | L2370 | TASK | `\Microsoft\Windows\Application Experience\SdbinstMergeDbTask` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 404 | L2371 | TASK | `\Microsoft\Windows\Application Experience\StartupAppTask` | Disabled | https://noverse.dev/win-config/visibility/explorer-options/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 405 | L2372 | TASK | `\Microsoft\Office\OfficeTelemetryAgentFallBack` | Disabled | https://noverse.dev/win-config/privacy/general-telemetry/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 406 | L2373 | TASK | `\Microsoft\Office\OfficeTelemetryAgentFallBack2016` | Disabled | https://noverse.dev/win-config/privacy/general-telemetry/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 407 | L2374 | TASK | `\Microsoft\Office\OfficeTelemetryAgentLogOn` | Disabled | https://noverse.dev/win-config/privacy/general-telemetry/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 408 | L2375 | TASK | `\Microsoft\Office\OfficeTelemetryAgentLogOn2016` | Disabled | https://noverse.dev/win-config/privacy/general-telemetry/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 409 | L2377 | TASK | `\Microsoft\Windows\UpdateOrchestrator\Report policies` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 410 | L2378 | TASK | `\Microsoft\Windows\UpdateOrchestrator\Schedule Maintenance Work` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 411 | L2379 | TASK | `\Microsoft\Windows\UpdateOrchestrator\Schedule Scan` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 412 | L2380 | TASK | `\Microsoft\Windows\UpdateOrchestrator\Schedule Scan Static Task` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 413 | L2381 | TASK | `\Microsoft\Windows\UpdateOrchestrator\Schedule Wake To Work` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 414 | L2382 | TASK | `\Microsoft\Windows\UpdateOrchestrator\Schedule Work` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 415 | L2383 | TASK | `\Microsoft\Windows\UpdateOrchestrator\Start Oobe Expedite Work` | Disabled | https://noverse.dev/win-config/visibility/explorer-options/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 416 | L2384 | TASK | `\Microsoft\Windows\UpdateOrchestrator\StartOobeAppsScanAfterUpdate` | Disabled | https://noverse.dev/win-config/visibility/explorer-options/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 417 | L2385 | TASK | `\Microsoft\Windows\UpdateOrchestrator\UUS Failover Task` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 418 | L2386 | TASK | `\Microsoft\Windows\WindowsUpdate\Scheduled Start` | Disabled | https://noverse.dev/win-config/security/windows-update/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 419 | L2387 | TASK | `\Microsoft\Windows\WindowsUpdate\Refresh Group Policy Cache` | Disabled | https://noverse.dev/win-config/security/windows-update/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 420 | L2389 | TASK | `\Microsoft\Windows\Offline Files\Background Synchronization` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 421 | L2390 | TASK | `\Microsoft\Windows\Offline Files\Logon Synchronization` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 422 | L2391 | TASK | `\Microsoft\Windows\Work Folders\Work Folders Logon Synchronization` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 423 | L2392 | TASK | `\Microsoft\Windows\Work Folders\Work Folders Maintenance Work` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 424 | L2393 | TASK | `\Microsoft\Windows\RemoteAssistance\RemoteAssistanceTask` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 425 | L2394 | TASK | `\Microsoft\Windows\MemoryDiagnostic\AutomaticOfflineMemoryDiagnostic` | Disabled | https://noverse.dev/win-config/security/windows-update/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 426 | L2395 | TASK | `\Microsoft\Windows\Chkdsk\ProactiveScan` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 427 | L2396 | TASK | `\Microsoft\Windows\Chkdsk\SyspartRepair` | Disabled | https://noverse.dev/win-config/system/scheduled-tasks/ | PASS (unless SYSTEM-protected) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 428 | L2591 | REG_VER | `HKCU:\Software\NVIDIA Corporation\NVControlPanel2\Client\OptInOrOutPreference` | `0` | https://noverse.dev/docs/win-config/ | PASS (Verify loop) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 429 | L2592 | REG_VER | `HKCU:\Software\NVIDIA Corporation\NvTray\StartOnLogin` | `0` | https://noverse.dev/win-config/visibility/explorer-options/ | PASS (Verify loop) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 430 | L2593 | REG_VER | `HKLM:\SYSTEM\CurrentControlSet\Services\nvlddmkm\Global\NVTweak\HideXGpuTrayIcon` | `1` | https://noverse.dev/docs/win-config/ | PASS (Verify loop) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 431 | L2594 | REG_VER | `HKLM:\SYSTEM\CurrentControlSet\Services\nvlddmkm\Global\NVTweak\RmProfilingAdminOnly` | `0` | https://noverse.dev/docs/win-config/ | PASS (Verify loop) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 432 | L2595 | REG_VER | `HKCU:\Software\NVIDIA Corporation\Global\CoProcManager\ShowTrayIcon` | `0` | https://noverse.dev/docs/win-config/ | PASS (Verify loop) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 433 | L2744 | REG_VER | `HKCU:\Software\Valve\Steam\GPUAccelWebViewsV3` | `0` | https://noverse.dev/docs/win-config/ | PASS (Verify loop) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 434 | L2745 | REG_VER | `HKCU:\Software\Valve\Steam\H264HWAccel` | `0` | https://noverse.dev/docs/win-config/ | PASS (Verify loop) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 435 | L2746 | REG_VER | `HKCU:\Software\Valve\Steam\SmoothScrollWebViews` | `0` | https://noverse.dev/docs/win-config/ | PASS (Verify loop) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 436 | L2747 | REG_VER | `HKCU:\Software\Valve\Steam\DPIScaling` | `0` | https://noverse.dev/docs/win-config/ | PASS (Verify loop) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |
| 437 | L2787 | REG_VER | `HKLM:\SOFTWARE\Classes\PhotoViewer.FileAssoc.Tiff\shell\open\command\` | `$pvCmd` | https://noverse.dev/docs/win-config/ | PASS (Verify loop) | PASS | PASS | PASS (5/5) | [NOT RUN] | KEEP |

---

## 6. Explicitly Unverified / `[NOT RUN]` Items & VM Limitations

In strict accordance with QA rules, items not independently verified outside the script's own verification loop or blocked by AppOnFly session expiration (`01:56` remaining -> expired) / VM hardware are listed explicitly below:

1. **Exhaustive per-item external snapshot of all 353 `$regEntries`, all 53 Services, and all 74 Scheduled Tasks (`qa_deep_verify`):** **[NOT RUN]** — AppOnFly trial session expired (`00:00`) before the script could complete. *(Note: 31 representative registry tweaks, 14 services, 3 scheduled tasks, Power Plan, and `Win11-Network-Optimizer.ps1` `11/11` WERE independently verified across all 5 full `Apply -> Rollback` cycles.)*
2. **`Win11-Cleaner.ps1 -DryRun` / Clean execution on Server 2025:** **[NOT RUN]** — session expired prior to download/execution.
3. **`Win11-Nvidia-Debloater.ps1`:** **[NOT RUN / NOT APPLICABLE ON VM]** — independent `Win32_VideoController` check showed only `Microsoft Hyper-V Video` and `Microsoft Remote Display Adapter` (no NVIDIA GPU in AppOnFly VM).
4. **`Win11-StartAllBack-Config.ps1`:** **[NOT RUN / NOT APPLICABLE ON VM]** — independent check confirmed `HKCU:\Software\StartIsBack` is `False` (StartAllBack not installed).
5. **`MSI-Afterburner-Moi.ps1`:** **[NOT RUN]** — GUI/installer suite not executed on AppOnFly VM.
6. **Post-Reboot Persistence Verification:** **[NOT RUN]** — strictly skipped as instructed (rebooting terminates AppOnFly trial VMs with `HTTP 403`).

---

## 7. Post-Elevation Exhaustive Independent Verification (Commit `cd1eaed`)

Tested live on a fresh AppOnFly session (`Windows Server 2025 Standard`, `24H2`, `Build 26100`) before the trial timer expired on `cln.ps1 -DryRun`:

- **Apply Execution:** `APPLY_EXIT = 0`, `LOG_ERR = 0` in `optimizer_2026-12-20.log`.
- **Registry (`349` tracked entries):** `320` changed, `29` already in target state.
  - Confirmed `Internet Settings\Zones\3\1806`: `1 -> 0`.
  - Confirmed `Policies\Associations\LowRiskFileTypes` (HKCU & HKLM): `<empty> -> .exe;.bat;.cmd;.ps1;.msi;.msp;.reg;.vbs;.js;.zip;.7z;.rar`.
  - Confirmed Power Plan: `381b4222-... (Balanced) -> 8c5e7fda-... (High performance)`.
- **Services (`65` tracked):** `29` changed to `Disabled/Stopped`, `28` not found on Server 2025, `2` kernel-protected (`Sense`, `SecurityHealthService` remained `Manual`).
- **Scheduled Tasks (`76` tracked):** `38` newly disabled, `28` not found, **`0` protected** (`protected = 0`!).
  - Verified `Invoke-AsSystemCommand` disabled previously blocked tasks (e.g., `\Microsoft\Windows\UpdateOrchestrator\UUS Failover Task -> Disabled (SYSTEM)`) and `Invoke-Rollback` restored them (`\Microsoft\Windows\WindowsAI\Settings\InitialConfiguration`, `SdbinstMergeDbTask`, `UpdateOrchestrator\*` -> `Enabled`, `rb.log`: `421` items, `0` errors).
- **Remaining `[NOT RUN]` due to trial timer expiration (`subscribe` redirect):**
  - Final XML diff printout (`undo_mismatches` count for `u.xml`) and `Win11-Cleaner.ps1 -DryRun` exit code/log.
