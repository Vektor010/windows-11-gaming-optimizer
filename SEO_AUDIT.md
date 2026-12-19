# GitHub SEO & Repository Discoverability Audit

**Repository:** `https://github.com/Vektor010/windows-11-gaming-optimizer`  
**Audit Date:** 2026-12-20  
**Scope:** Repository name, GitHub About/Description, Topics, bilingual `README.md` / `README.ru.md`, `docs/`, internal cross-linking, social preview, competitor patterns, and search engine indexability.

---

## 1. Initial Audit Findings

| Area | Before State | Finding / Issue |
| :--- | :--- | :--- |
| **Repository Name** | `windows-11-gaming-optimizer` | Strong primary SEO slug covering `windows 11`, `gaming`, and `optimizer`. Kept unchanged. |
| **Description** | 176 characters | Exceeded the ~155–160 char Google/Bing SERP snippet limit, risking mid-word truncation. |
| **GitHub Topics** | 20 topics (max cap) | Contained redundant duplicates (`windows-11` + `windows11` + `win11`, `windows-tweaks` + `gaming-tweaks` + `registry-tweaks`), diluting tag quality. |
| **Documentation & Linking** | English-only `docs/TWEAKS.md` and `docs/ROLLBACK.md` | `README.ru.md` linked to English docs instead of localized Russian guides; `docs/` lacked language cross-links. |
| **SERP FAQ Snippets** | Absent | No structured `H3` FAQ block targeting high-intent queries (`24H2 / 25H2 / 26H2` support, Store/anti-cheat safety, rollback). |
| **Social Preview** | `usesCustomOpenGraphImage: false` | Uses GitHub's default auto-generated card. GitHub REST/CLI API does not allow uploading custom OpenGraph images programmatically (requires Web UI upload). |
| **Search Indexability** | `visibility: PUBLIC`, `isPrivate: false`, `defaultBranch: main` | Publicly crawlable by Google, Bing, and GitHub Search with clean canonical links and zero `noindex` blockers. |

---

## 2. Competitor & Keyword Research

Analyzed top-performing GitHub repositories in this niche (`Win11Debloat`, `NicholasBly/Windows-11-Latency-Optimization`, `Ultimate-Windows-Optimization-Guide`):
- **High-intent search clusters identified:**
  1. `windows 11 optimizer` / `windows 11 gaming optimizer`
  2. `windows 11 latency optimization` / `input lag reduction`
  3. `windows 11 debloat` / `powershell tweaks` / `telemetry blocker`
  4. `nvidia optimization` / `network optimization` / `fps boost`
- **Differentiators surfaced naturally (no keyword stuffing or fake FPS claims):**
  - 390+ live read-back verified checks (`Audit` / `Apply` modes)
  - Windows 11 `24H2` / `25H2` / `26H2` and custom build normalization
  - Single-snapshot rollback (`backup_initial.json` + `-Mode Rollback`)

---

## 3. Changes Implemented

1. **GitHub Description Optimized (155 chars, SERP-safe):**
   - `Open-source Windows 11 optimizer in PowerShell 5.1: input lag & latency reduction, NVIDIA debloat, privacy/telemetry cleanup & single-snapshot rollback.`
2. **GitHub Topics Deduplicated (14 high-signal unique tags):**
   - `windows-11`, `windows-optimizer`, `gaming-optimization`, `input-lag`, `latency-optimization`, `fps-boost`, `powershell`, `windows-debloat`, `nvidia-optimization`, `network-optimization`, `registry-tweaks`, `telemetry-blocker`, `custom-windows`, `rollback`
3. **Full Bilingual Documentation & Internal Cross-Linking:**
   - Added [`docs/TWEAKS.ru.md`](docs/TWEAKS.ru.md) and [`docs/ROLLBACK.ru.md`](docs/ROLLBACK.ru.md).
   - Added top-of-page `English | Русский | Back to README` cross-links across all 4 `docs/*.md` files.
   - Updated [`README.ru.md`](README.ru.md) to link directly to the Russian docs.
4. **Structured FAQ Sections Added:**
   - Added `## ❓ FAQ & Compatibility` to [`README.md`](README.md) and `## ❓ Частые вопросы (FAQ)` to [`README.ru.md`](README.ru.md) covering `24H2 / 25H2 / 26H2`, Microsoft Store/anti-cheat compatibility, and honest latency/frame-pacing goals.

---

## 4. Verification & Constraints Check

- **Zero PowerShell Script Changes:** Verified via `git diff --name-only` that no `.ps1` file was modified.
- **Zero Deleted Files:** All existing scripts, assets, and docs preserved.
- **Live GitHub Metadata Verified:** Updated via Git SSH push and `gh api` / `gh repo edit` and confirmed with `gh repo view`.

---

## 5. Expected Impact & Manual Follow-Up

- **GitHub Search & Topics:** Removing duplicate tags and aligning primary topic names (`windows-11`, `windows-optimizer`, `gaming-optimization`, `windows-debloat`, `input-lag`) improves topic page placement without triggering spam signals.
- **Google & Bing SERP:** A 155-character `Description`, bilingual `README.md` / `README.ru.md` + `docs/*.md`, and structured `H3` FAQ headings improve snippet completeness and long-tail search matching for Windows 11 `24H2`/`25H2`/`26H2` queries.
- **Manual Action Recommended:** Upload `assets/after_optimized.jpg` (or a `1280x640` crop) in GitHub **Settings → General → Social preview** so shared links on Discord, Telegram, and X/Twitter display the Dark Cyber-Obsidian artwork instead of the default GitHub card.
