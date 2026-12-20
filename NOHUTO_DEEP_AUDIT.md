# Nohuto (`noverse.dev/docs/win-config/`) Deep Technical Audit vs. Win11 Gaming Optimizer

**Date:** 2026-12-20  
**Reference Standard:** `https://noverse.dev/docs/win-config/` (`nohuto/win-config`, 194 documented pages)  
**Target Codebase:** `c:\Users\User\Documents\beta\release-repo` (`Win11-System-Optimizer.ps1`, `Win11-Network-Optimizer.ps1`, `Win11-Nvidia-Debloater.ps1`)  
**Scope:** Static + kernel-mechanism comparison only. **No system modifications were applied automatically.**

---

## 1. Executive Summary & Core Methodology

Nohuto's `win-config` documentation is built on kernel/driver reverse engineering (`ntoskrnl.exe`, `dxgkrnl.sys`, `mmcss.sys`, `usbxhci.sys`, `storport.sys`, `dwmcore.dll`, `PsmServiceExtHost.dll`) across Windows 11 23H2, 24H2, and 25H2. Its central thesis aligns with modern Windows latency engineering:

1. **System responsiveness, input lag, and frametime stability != raw average FPS.**  
   Most valid latency optimizations reduce **scheduling jitter**, **DPC/ISR execution time**, **DWM composition copies**, **USB/NVMe wake transitions**, and **CPU-side virtualization/mitigation overhead** (improving 1% / 0.1% lows and frame-to-frame consistency), rather than raising peak FPS.
2. **Modern Windows 11 (24H2/25H2) fixed or deprecated several legacy "latency tweaks."**  
   Forcing HPET (`useplatformclock`), forcing `useplatformtick`, disabling dynamic tick (`disabledynamictick`), changing `tscsyncpolicy` (unused on Win11), or setting `SystemResponsiveness = 0` (clamped back to `20` by `mmcss.sys`) are either **no-ops** or **actively degrade latency**.
3. **Our current optimizer already gets ~80% of the core architecture right** (preserving TSC, keeping MPO enabled, enabling HAGS + Game Mode + Flip Model, disabling VBS/HVCI/Hyper-V/MemoryCompression/PageCombining >=32 GB, and disabling NIC Interrupt Moderation).  
   However, **several high-impact gaps remain**, most notably **PCIe MSI Mode (`MSISupported = 1`)**, **per-device USB power management (`EnhancedPowerManagementEnabled = 0`, `DisableHCS0Idle = 1`)**, **`NetworkThrottlingIndex = 0xFFFFFFFF`**, **`SystemResponsiveness = 10`**, **`EnergyEstimationEnabled = 0`**, and **`PowerThrottlingOff = 1`**.

---

## 2. Deep-Dive Technical Analysis by Subsystem

### 2.1 Timers, QPC, HPET, Dynamic Tick & System Timers
- **References:** [`bcd-edits`](https://noverse.dev/docs/win-config/system/bcd-edits/), [`timer-expiration`](https://noverse.dev/docs/win-config/system/timer-expiration/), [`timer-coalescing`](https://noverse.dev/docs/win-config/power/timer-coalescing/)
- **Mechanism:**
  - `useplatformclock = yes` forces `HalpTimerFindIdealPerformanceCounterSource` to route `QueryPerformanceCounter()` through HPET/ACPI PM via kernel transitions instead of invariant hardware `TSC` / Hyper-V ref counter -> **adds significant QPC call overhead and hurts frametime pacing**.
  - `useplatformtick = yes` forces HAL to skip per-CPU `LAPIC` / Hyper-V synthetic timers and fall back to HPET -> **worse timer precision/latency on modern CPUs**.
  - `tscsyncpolicy`: Nohuto confirms this BCD flag is **Windows 10 only** and ignored on Windows 11.
  - `disabledynamictick = yes`: On 23H2 with per-CPU clock tick scheduling (`KiClockTimerPerCpuTickScheduling`), `KeResumeClockTimerFromIdle` can return early when `KiDynamicTickDisableReason = 1`, preventing clock interrupts from firing `KiUpdateRunTime` for quantum expiration (`ClockTickIdleEstimateFix` in 24H2+/25H2 addresses this via waking deadlines). Forcing `disabledynamictick` without measurement risks broken idle/quantum behavior and unnecessary power/heat.
  - **Timer Coalescing:** `PopCoalescingTimerInterval` and `powercfg` Idle Resiliency (`PROCIR` / `COALTIME`) allow Windows to group background timer expirations. While good for battery, aggressive coalescing during active gaming can delay background/audio wakeups if misconfigured.
- **Verdict on Current Optimizer:** Correct — our script intentionally leaves BCD timer flags untouched (keeping hardware `TSC` + `LAPIC`).

### 2.2 CPU Scheduling, Thread Scheduling, Core Parking, SMT & Priorities
- **References:** [`priority-separation`](https://noverse.dev/docs/win-config/system/priority-separation/), [`mmcss-values`](https://noverse.dev/docs/win-config/system/mmcss-values/), [`kernel-values`](https://noverse.dev/docs/win-config/system/kernel-values/)
- **Mechanism:**
  - **`Win32PrioritySeparation`:** Currently set to `38` (`0x26` = Short quantum, Variable, High foreground boost). This favors interactive UI responsiveness and foreground game threads. (Valid alternatives like `0x24` / `36` or `0x28` / `40` trade longer fixed quanta vs. shorter foreground-boosted quanta depending on CPU topology).
  - **`MMCSS` (`mmcss.sys`):** Reverse engineering by Nohuto proves two critical facts:
    1. `SystemResponsiveness`: Values `< 10` (like `0`) or `> 100` are silently clamped back to **`20`**; `100` **disables MMCSS completely** (`STATUS_SERVER_DISABLED`), which strips priority guarantees (`Priority 27` scheduler thread) from Pro Audio / game audio-render threads. Setting **`10`** is the lowest valid active value (reserving only 10% for non-MMCSS threads instead of 20%).
    2. `NetworkThrottlingIndex`: Default `10` caps how many `NET_BUFFER_LIST` structures (NBLs) NDIS can indicate in a single receive DPC while multimedia/MMCSS is active. Setting **`0xFFFFFFFF` (4294967295)** disables MMCSS's NDIS cap (`NDIS_INDICATE_ALL_NBLS`), eliminating artificial network packet batching delays in online games.
  - **Core Parking & Hybrid Scheduling:** Currently `Core Parking Min Cores (AC) = 100` keeps all cores unparked on AC. However, `PowerThrottlingOff = 1` is missing to prevent QoS/EcoQoS throttling on background/helper threads, and `EnergyEstimationEnabled` is still `1` (only `DisableTaggedEnergyLogging = 1` is set).

### 2.3 Memory Manager, Standby List, RAM & Page File
- **References:** [`memory-compression`](https://noverse.dev/docs/win-config/system/memory-compression/), [`page-combining`](https://noverse.dev/docs/win-config/system/page-combining/), [`page-file`](https://noverse.dev/docs/win-config/system/page-file/), [`heap-type`](https://noverse.dev/docs/win-config/system/heap-type/), [`service-splitting`](https://noverse.dev/docs/win-config/system/service-splitting/)
- **Mechanism:**
  - **`MemoryCompression`:** Disabling via `Disable-MMAgent -MemoryCompression` avoids `MemCompression` Store Manager CPU overhead when RAM capacity is sufficient. **Already implemented.**
  - **`DisablePageCombining`:** Nohuto proves `Disable-MMAgent -PageCombining` alone does not block `MiCombineIdenticalPages`; setting `HKLM\...\Memory Management\DisablePageCombining = 1` makes `MiCombineIdenticalPages` return `STATUS_NOT_SUPPORTED`, avoiding periodic 4KB copy-on-write page scans. **Already implemented (guarded for >= 32 GB RAM).**
  - **`SvcHostSplitThresholdInKB`:** Kept at client default `3670016` (~3.5 GB) per Nohuto's recommendation to preserve service isolation without unnecessary instability. **Already implemented.**
  - **`Segment Heap` & `Page File`:** Nohuto warns **against** enabling Segment Heap globally (breaks compatibility with traditional Win32 apps/games and yields zero FPS gain), and **against** disabling the pagefile or enabling `ClearPageFileAtShutdown`. **Already avoided correctly.**

### 2.4 Interrupts, DPC/ISR, MSI Mode, USB & NVMe Drivers
- **References:** [`interrupt-handling-affinities`](https://noverse.dev/docs/win-config/affinities/interrupt-handling-affinities/), [`pnp-device-values`](https://noverse.dev/docs/win-config/power/pnp-device-values/), [`xhci-imod`](https://noverse.dev/docs/win-config/power/xhci-imod/), [`usb-values`](https://noverse.dev/docs/win-config/peripheral/usb-values/), [`usbflags-values`](https://noverse.dev/docs/win-config/peripheral/usbflags-values/), [`stornvme-values`](https://noverse.dev/docs/win-config/peripheral/stornvme-values/), [`storport-values`](https://noverse.dev/docs/win-config/peripheral/storport-values/)
- **Mechanism:**
  - **MSI Mode (`MSISupported = 1`):** Legacy line-based IRQ sharing introduces ISR/DPC contention. Enabling `MSISupported = 1` under `PCI\...\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties` for GPU, xHCI USB host controllers, NVMe controllers, and NICs switches them to direct APIC message-signaled vectors. **Currently MISSING.**
  - **Interrupt Affinities (`AssignmentSetOverride`):** Nohuto explicitly notes that core pinning should only be applied after measuring actual driver ISR/DPC load with `wpr -start CPU.light -start GPU.light` + **MXA/WPA** (`nvlddmkm.sys`, `USBXHCI.SYS`, `stornvme.sys`), as blind affinity pinning can bottleneck multi-message MSI-X devices onto one core.
  - **Per-Device USB Power Management:** While global `DisableSelectiveSuspend = 1` is set in `Services\usb`, individual PnP devnodes under `Enum\USB\...\Device Parameters` (`EnhancedPowerManagementEnabled`, `AllowIdleIrpInD3`, `DeviceIdleEnabled`) and `Control\usbflags\DisableHCS0Idle` (prevents `USBXHCI` controller D3 idle in S0) are **currently MISSING**. Disabling them prevents USB wake latency spikes on 1000–8000 Hz mice and keyboards.
  - **xHCI Interrupt Moderation (`IMODI`):** Default `200` (50 us) throttles rapid USB TRB interrupts. Important hardware note from Nohuto, though modifying raw BAR registers requires caution and increases ISR frequency on high-polling mice.
  - **StorPort Telemetry (`Control\StorPort`):** `TelemetryCriticalEventEnabled`, `TelemetryPerformanceEnabled`, `TelemetryDeviceHealthEnabled` are **not disabled**. Setting `TelemetryCriticalEventEnabled = 0` and `TelemetryPerformanceEnabled = 0` avoids periodic storage telemetry overhead.

### 2.5 MPO, FSO, HAGS, Game Mode & Graphics Stack
- **References:** [`dwm-values`](https://noverse.dev/docs/win-config/system/dwm-values/), [`dxg-kernel-values`](https://noverse.dev/docs/win-config/system/dxg-kernel-values/), [`fso`](https://noverse.dev/docs/win-config/system/fso/), [`hags`](https://noverse.dev/docs/win-config/system/hags/), [`game-mode`](https://noverse.dev/docs/win-config/system/game-mode/), [`increase-tdr`](https://noverse.dev/docs/win-config/security/increase-tdr/), [`vbs-hvci`](https://noverse.dev/docs/win-config/security/vbs-hvci/), [`process-mitigations`](https://noverse.dev/docs/win-config/security/process-mitigations/)
- **Mechanism:**
  - **MPO (`Multiplane Overlay`):** Our optimizer **keeps MPO enabled** (`DisableOverlays` is NOT set). Nohuto confirms with `PresentMon` / `dwmcore.dll` analysis that MPO enables **`Hardware Composed: Independent Flip`**, bypassing DWM desktop composition and saving >=1 frame of presentation latency in borderless/windowed games. Only disable per-system if hardware MPO flickering occurs.
  - **HAGS (`HwSchMode`):** Set to `2` (`HwSchThreadOffloadMode = 2`, `HwQueuedRenderPacketGroupLimit = 2`). Offloads high-frequency GPU scheduling from CPU to GPU hardware scheduler. `HwSchOverrideBlockList` is properly omitted (ignored on Win11).
  - **FSO + Flip Model:** `GameDVR_FSEBehavior = 0`, `GameDVR_FSEBehaviorMode = 2` + `DirectXUserGlobalSettings` (`SwapEffectUpgradeEnable=1`) preserves low-latency `DirectFlip` / `Independent Flip` presentation.
  - **Game Mode:** Enabled (`AutoGameModeEnabled = 1`, `AllowAutoGameMode = 1`) — `PsmServiceExtHost.dll` boosts registered foreground game GPU/priority budgets and suppresses background maintenance.
  - **TDR:** `TdrLevel = 3`, `TdrDebugMode = 2` preserves safe GPU recovery (never set `TdrLevel = 0`, which turns driver hangs into full system freezes).
  - **VBS / HVCI / Hyper-V / Mitigations:** Already disabled (`hypervisorlaunchtype off`, VBS/HVCI/CredentialGuard off, `FeatureSettingsOverride = 3`, `MitigationOptions` tuned without strict CFG).

### 2.6 Power Management, P-States, C-States & Power Plans
- **References:** [`power-plan`](https://noverse.dev/docs/win-config/power/power-plan/), [`power-values`](https://noverse.dev/docs/win-config/power/power-values/), [`energy-estimation`](https://noverse.dev/docs/win-config/power/energy-estimation/)
- **Mechanism:**
  - **C-States (`IDLEDISABLE`):** Nohuto highlights that forcing `Processor idle disable = 1` (`IDLEDISABLE`) prevents cores from entering C-states, which **breaks Turbo Boost / Precision Boost** thermal/current headroom on modern Intel and AMD CPUs. Our optimizer correctly **leaves C-states enabled** while setting `Core Parking Min Cores = 100`.
  - **Missing Power Settings:**
    - `Primary/Secondary NVMe Power State Transition Latency Tolerance` (`fc95af4d...`, `dbc9e238...` = `0`) alongside existing Idle Timeout `0`.
    - `PowerThrottlingOff = 1` (`Control\Power\PowerThrottling`).
    - `EnergyEstimationEnabled = 0` (`Control\Power`).
    - `Latency sensitivity hint min unparked cores` (`LATENCYHINTUNPARK = 100`) & `Latency sensitivity hint processor performance` (`LATENCYHINTPERF = 100`) for balanced/responsive wakeup transitions.

### 2.7 Latency, Input Lag, Frametime, Microstuttering & UI Responsiveness
- **References:** [`mouse-values`](https://noverse.dev/docs/win-config/peripheral/mouse-values/), [`keyboard-values`](https://noverse.dev/docs/win-config/peripheral/keyboard-values/), [`network/`](https://noverse.dev/docs/win-config/network/)
- **Mechanism:**
  - **Mouse/Keyboard:** Ensure pointer precision (`MouseSpeed = "0"`, flat curve) if gaming mouse accuracy is desired (currently not forced, respecting user sensitivity, though `MouseSpeed = "0"` is standard for raw 1:1 aim). `RawMouseThrottleEnabled` only throttles *background* `WM_INPUT` listeners, not the foreground game window.
  - **Network DPC Latency:** `Win11-Network-Optimizer.ps1` already disables `*InterruptModeration`, `*FlowControl`, `*EEE`, `PowerSavingMode`, and `PnPCapabilities = 24`. Combined with `NetworkThrottlingIndex = 0xFFFFFFFF`, NDIS receive DPCs run unthrottled without artificial multimedia pauses.

---

## 3. Master Comparison Table

| Current Setting | Nohuto Recommendation | Missing / Incorrect | Expected Benefit | Risk | Verification |
|---|---|---|---|---|---|
| BCD Timers untouched (`useplatformclock`, `useplatformtick`, `disabledynamictick`, `tscsyncpolicy` not set) | Keep default `TSC` + `LAPIC`; `tscsyncpolicy` unused on W11; `disabledynamictick` risky on 23H2 | **Correct** (none missing) | Avoids QPC/HPET kernel overhead & quantum expiration bugs | None | `bcdedit /enum "{current}"` |
| `Win32PrioritySeparation = 38` (`0x26`) | `0x26` (38) or `0x24` / `0x28` depending on workload | **Correct** | Prioritizes foreground app/game scheduling responsiveness | None | `Get-ItemProperty HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl` |
| `SystemResponsiveness = 20` | `10` (minimum active MMCSS; `<10` resets to `20`, `100` disables MMCSS) | **Suboptimal** (`20` instead of `10`) | Slightly higher CPU share (90% vs 80%) for MMCSS game audio/render threads | Very Low | `Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'` |
| `NetworkThrottlingIndex = 10` | `0xFFFFFFFF` (`4294967295`) disables NDIS NBL throttling (`NDIS_INDICATE_ALL_NBLS`) | **Missing / Suboptimal** | Lower network receive DPC latency spikes during concurrent voice/audio | Very Low | Same key (`NetworkThrottlingIndex -eq 0xFFFFFFFF`) |
| `Core Parking Min Cores = 100` (`High Performance`), `IDLEDISABLE` untouched | Unpark cores on AC; keep C-states enabled so Turbo Boost works | **Correct** (core parking + C-states preserved) | Eliminates core-unpark microstutters while keeping peak boost clocks | None | `powercfg /qh SCHEME_CURRENT 54533251-82be-4824-96c1-47b60b740d00 0cc5b647-c1df-4637-891a-dec35c318583` |
| `PowerThrottlingOff` not set | `PowerThrottlingOff = 1` under `Control\Power\PowerThrottling` | **Missing** | Prevents EcoQoS / frequency throttling on background/helper threads | Very Low | `Get-ItemProperty HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling` |
| `DisableTaggedEnergyLogging = 1` only | Also set `EnergyEstimationEnabled = 0` under `Control\Power` | **Incomplete** | Stops kernel modeled energy accounting (`PopEnergyEstimationEnabled`) | Very Low | `Get-ItemProperty HKLM:\SYSTEM\CurrentControlSet\Control\Power` |
| `MemoryCompression = False`, `DisablePageCombining = 1` (>=32 GB) | Disable both when RAM >= 32 GB (`DisablePageCombining = 1` blocks `MiCombineIdenticalPages`) | **Correct** | Eliminates compression/page-combine CPU cycles & CoW faults | Low (guarded >=32 GB) | `Get-MMAgent` + `Memory Management\DisablePageCombining` |
| `Segment Heap` untouched; Pagefile default | Do NOT enable Segment Heap globally; keep Pagefile enabled | **Correct** | Prevents app compatibility issues and out-of-commit crashes | None | Registry check (`Segment Heap` absent) |
| PCIe **MSI Mode** (`MSISupported`) not configured | Enable `MSISupported = 1` for GPU, USB xHCI, NVMe, NIC | **Missing (High Impact)** | Replaces shared line IRQs with direct vector interrupts -> lower DPC/ISR jitter | Low (driver-supported devices only) | Check `Enum\PCI\...\Interrupt Management\MessageSignaledInterruptProperties` |
| `AssignmentSetOverride` (IRQ Affinity) untouched | Only set after `WPR`/`MXA` DPC profiling per hardware topology | **Correct** (avoid blind pinning) | Avoids single-core saturation on multi-message MSI-X devices | None | `wpr -start CPU.light -start GPU.light` + MXA |
| `Services\usb\DisableSelectiveSuspend = 1` + Power Plan USB Suspend = 0 | Also set `DisableHCS0Idle = 1` (`Control\usbflags`) & `EnhancedPowerManagementEnabled = 0` / `AllowIdleIrpInD3 = 0` on HID/USB devices | **Incomplete** | Eliminates USB 3.0 xHCI D3 idle wake latency on mouse/keyboard | Low (slightly higher idle power) | Check `Control\usbflags` and `Enum\USB\...\Device Parameters` |
| `NVMe Idle Timeout = 0` in `powercfg` | Also set NVMe Power State Transition Latency Tolerance = `0` + `StorPort` telemetry `= 0` | **Incomplete** | Prevents NVMe APST micro-stalls & StorPort telemetry events | Very Low | `powercfg /qh` + `Control\StorPort` |
| **MPO** enabled (`DisableOverlays` not set) | Keep MPO enabled (`Hardware Composed: Independent Flip`) | **Correct** | Bypasses DWM desktop composition (-1 frame latency in windowed/borderless) | None (disable only if artifacts occur) | Verify `Hardware Composed: Independent Flip` in `PresentMon` |
| **HAGS** (`HwSchMode = 2`, `HwSchThreadOffloadMode = 2`) | Enabled on W11; `HwSchOverrideBlockList` unused on W11 | **Correct** | Offloads GPU scheduling/context switches to GPU hardware scheduler | None | `dxdiag` / `Control\GraphicsDrivers` |
| **FSO** + `SwapEffectUpgradeEnable=1` + **Game Mode** ON + `TdrLevel = 3` | Keep Flip Model + Game Mode + TDR enabled (`TdrLevel = 3`) | **Correct** | Instant Alt-Tab, low flip latency, priority protection, safe GPU recovery | None | `GameConfigStore` + `GameBar` + `GraphicsDrivers` |
| **VBS / HVCI / Hyper-V** off + `FeatureSettingsOverride = 3` + `MitigationOptions` | Off for max gaming latency (note security tradeoff) | **Correct** (already applied) | Removes hypervisor/HVCI VM-exit and mitigation overhead | Reduced OS isolation (documented) | `msinfo32` / `bcdedit` |

---

## 4. Prioritized Action Plan (Recommendations)

### High Priority (Measurable Latency / Jitter Improvements, Safe & Fully Reversible)
1. **Enable MSI Mode (`MSISupported = 1`) for PCIe GPU, USB xHCI, NVMe, and NIC**
   - **What it does:** Switches supported PCIe devices from legacy line-based IRQs to Message Signaled Interrupts (`MSISupported = 1`).
   - **Problem solved:** Eliminates shared IRQ contention and reduces ISR/DPC latency spikes.
   - **Expected effect:** Lower DPC latency ceiling and smoother 0.1% / 1% low frametimes (minimal change to average FPS).
   - **Risk:** Low when restricted to PCIe devices that advertise MSI/MSI-X capability (`MessageNumberLimit` / `Device Parameters\Interrupt Management`).
   - **Verification & Rollback:** Compare `LatencyMon` / `WPR + MXA` DPC/ISR durations; full rollback by restoring original `MSISupported` values in backup JSON.
2. **Disable MMCSS Network Throttling (`NetworkThrottlingIndex = 0xFFFFFFFF`) & Set `SystemResponsiveness = 10`**
   - **What it does:** Removes the artificial 10-packet/ms NDIS cap during multimedia playback and gives MMCSS game/audio threads a 90% share.
   - **Problem solved:** Eliminates packet-indication jitter in online games while running Discord/audio.
   - **Expected effect:** More consistent network frame delivery and lower input/network jitter.
   - **Risk:** Very Low (standard documented MMCSS tuning).
   - **Verification & Rollback:** Query `Multimedia\SystemProfile`; revert to `10` and `20`.
3. **Complete USB Power-Saving Suppression (`DisableHCS0Idle = 1` + HID `EnhancedPowerManagementEnabled = 0`, `AllowIdleIrpInD3 = 0`)**
   - **What it does:** Prevents the USB 3.0 xHCI host controller (`USBXHCI`) and mouse/keyboard HID devnodes from entering D3/idle states in S0.
   - **Problem solved:** Removes micro-stutters and wakeup lag on high-polling-rate mice/keyboards.
   - **Expected effect:** Immediate, consistent mouse/keyboard polling response.
   - **Risk:** Low (negligible desktop power draw increase; omit on battery laptops).
   - **Verification & Rollback:** Inspect `Control\usbflags` and `Enum\USB\...\Device Parameters`; restore saved DWORDs.

### Medium Priority (Cleanliness & Auxiliary Latency Hygiene)
4. **Disable Kernel Energy Estimation (`EnergyEstimationEnabled = 0`) & Set `PowerThrottlingOff = 1`**
   - **What it does:** Stops kernel modeled energy tracking and disables EcoQoS power throttling for threads.
   - **Verification & Rollback:** Query `Control\Power` and `Control\Power\PowerThrottling`; restore original DWORDs.
5. **Add NVMe Latency Tolerance (`0`) in `powercfg` & Disable `StorPort` Telemetry (`TelemetryPerformanceEnabled = 0`, `TelemetryCriticalEventEnabled = 0`)**
   - **What it does:** Keeps NVMe out of deep APST power-state transitions during asset streaming and stops periodic storage telemetry logging.
   - **Verification & Rollback:** `powercfg /qh` + `Control\StorPort`; restore saved values.
6. **Optional Raw Mouse Aim Consistency (`MouseSpeed = "0"` in `HKCU\Control Panel\Mouse`)**
   - **What it does:** Disables "Enhance pointer precision" acceleration curve if still enabled.

---

## 5. Categorized Summary of Settings

### Already Implemented Correctly
- Default `TSC` + `LAPIC` timers (no `useplatformclock` / `useplatformtick` / `disabledynamictick`).
- `Win32PrioritySeparation = 38`, `Core Parking Min Cores = 100`, C-states preserved (`IDLEDISABLE` untouched).
- `MemoryCompression` off, `DisablePageCombining = 1` (>= 32 GB RAM), `SvcHostSplitThresholdInKB = 3670016`.
- `MPO` kept enabled, `HAGS` (`HwSchMode = 2`, `HwSchThreadOffloadMode = 2`), `FSO` + `SwapEffectUpgradeEnable=1`, `Game Mode` on, `TdrLevel = 3`.
- `VBS/HVCI/Hyper-V` off, `FeatureSettingsOverride = 3`, `MitigationOptions` tuned.
- `Win11-Network-Optimizer.ps1`: `*InterruptModeration = 0`, `*FlowControl = 0`, `*EEE = 0`, `PowerSavingMode = 0`, `PnPCapabilities = 24`.

### Not Needed / Outdated / Myths (Do Not Add)
- `bcdedit /set useplatformclock yes` or `useplatformtick yes` (forces HPET, increases QPC/timer latency).
- `bcdedit /set tscsyncpolicy ...` (dead/ignored on Windows 11).
- `bcdedit /set disabledynamictick yes` (23H2 quantum expiration bug, unnecessary on 24H2/25H2).
- `SystemResponsiveness = 0` (clamped to `20` by `mmcss.sys`).
- `SystemResponsiveness = 100` (disables MMCSS priority protection for game audio).
- Global `Segment Heap` (`Control\Session Manager\Segment Heap\Enabled = 1`) — breaks legacy apps, 0 FPS gain.

### Potentially Harmful / Degrades Performance (Avoid)
- `IDLEDISABLE = 1` (disabling C-states in `powercfg`) — breaks CPU Turbo Boost / Precision Boost headroom.
- `TdrLevel = 0` — turns recoverable GPU driver timeouts into hard system freezes.
- Disabling the Page File or setting `ClearPageFileAtShutdown = 1` — causes out-of-commit crashes and slow shutdowns.
- Blind `AssignmentSetOverride` IRQ core pinning without `WPR`/`MXA` profiling.
