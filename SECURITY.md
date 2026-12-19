# Security Policy

## Supported Versions

Only the latest release on the `main` branch is actively supported with fixes and verification updates.

| Version | Supported |
| :--- | :---: |
| `v1.0.1` (`main`) | ✅ Yes |
| `< v1.0.1` | ❌ No |

## Design & Transparency Guarantees

- **Plain-Text PowerShell:** All optimization logic resides in readable `.ps1` scripts—there are no obfuscated scripts or closed `.exe` wrappers.
- **Included Binary (`steam/umpdc.dll`):** Used solely as an optional, SHA-256-verified proxy DLL for `NoSteamWebHelper` (`Win11-System-Optimizer.ps1`), backed up before replacement and restorable via `-Mode Rollback`.
- **Single-Snapshot Backup:** Original OS values are captured atomically into `backups\backup_initial.json` before changes are written.

## Reporting a Vulnerability or Unsafe Tweak

If you discover a security issue, unintended privilege/registry side effect, or broken system service caused by a script:

1. **Do not** exploit or publish unpatched destructive steps publicly.
2. Open a private report via GitHub Security Advisories or contact the maintainer via [GitHub (`@Vektor010`)](https://github.com/Vektor010).
3. Include your Windows 11 build (`winver`), the script name, exact parameters used, and relevant `-Mode Audit` output.
