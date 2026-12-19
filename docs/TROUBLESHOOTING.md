# Troubleshooting Guide

> Solutions for common errors when running PowerShell scripts on Windows 11.  
> [🇷🇺 Русская версия](TROUBLESHOOTING.ru.md) · [← Back to README](../README.md)

---

## 1. "Running scripts is disabled on this system" (ExecutionPolicy)

**Cause:** Windows blocks `.ps1` execution by default.  
**Fix:** Always launch with `-ExecutionPolicy Bypass` (no permanent policy change needed):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit
```

## 2. "Access Denied" or Registry/Service Errors

**Cause:** PowerShell was opened as a standard user instead of Administrator.  
**Fix:** Right-click the Start button → **Terminal (Admin)** or search **PowerShell** → **Run as administrator**, then `cd` into the extracted folder.

## 3. Windows Search or Xbox App Behavior Changed

**Cause:** `Win11-System-Optimizer.ps1` disables background `WSearch` indexing and Xbox background services (`XblAuthManager`, `XblGameSave`, `XboxNetApiSvc`, `XboxGipSvc`) to reduce background disk/RAM usage.  
**Fix:**
- If you rely on Xbox Live sign-in or instant Start Menu file indexing, run `-Mode Rollback` or re-enable `WSearch` / `Xbl*` services in `services.msc`.

## 4. First Game Launch Stutters After Running `Win11-Cleaner.ps1`

**Cause:** Clearing DirectX / NVIDIA / AMD shader caches forces games to recompile shaders on the first launch.  
**Fix:** This is normal and disappears once shaders rebuild. To avoid clearing shader caches next time, pass `-KeepShaders`:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -KeepShaders
```

## 5. `Win11-Nvidia-Debloater.ps1` Says 7-Zip or Driver Installer Is Missing

**Cause:** Unpacking the NVIDIA `.exe` installer without telemetry requires **7-Zip** and a downloaded NVIDIA driver package.  
**Fix:** Run the pre-flight check first:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Nvidia-Debloater.ps1 -CheckOnly
```

Or pass an explicit installer path:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Nvidia-Debloater.ps1 -DriverPath "C:\Users\You\Downloads\nvidia-driver.exe"
```
