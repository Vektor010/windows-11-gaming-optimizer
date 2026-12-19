# ⚡ Win11 Gaming & Latency Optimizer (2026)

[English](README.md) | [Русский](README.ru.md)

[![Release: v1.0.0](https://img.shields.io/badge/Release-v1.0.0-2563eb.svg)](https://github.com/Vektor010/windows-11-gaming-optimizer/releases/latest)
[![Telegram: NexCore PC](https://img.shields.io/badge/Telegram-t.me%2Fnexcorepc-26A5E4?logo=telegram&logoColor=white)](https://t.me/nexcorepc)
[![PowerShell: 5.1+](https://img.shields.io/badge/PowerShell-5.1%20%7C%20.NET%204.8-3b82f6.svg)](#-быстрый-старт)
[![Platform: Windows 11](https://img.shields.io/badge/Platform-Windows%2011%2024H2%2F25H2-0ea5e9.svg)](#-почему-этот-оптимизатор)
[![Rollback: Единый снимок](https://img.shields.io/badge/Rollback-Single%20Snapshot-22c55e.svg)](docs/ROLLBACK.md)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

> **Win11 Gaming & Latency Optimizer** — модульный набор скриптов на чистом **PowerShell 5.1** для оптимизации **Windows 11**: снижение input lag и задержек ядра, деблоат NVIDIA, настройка сети, очистка кэшей и полный откат из единого снимка.

<p align="center">
  <img src="assets/banner.gif" alt="Win11 Gaming Optimizer Banner" width="100%" />
</p>

---

## 🏆 Почему этот оптимизатор

Большинство «твикеров» в интернете вслепую ломают реестр, отключают Microsoft Store, ломают VPN или вообще не проверяют, применились ли изменения. Здесь всё работает предсказуемо и прозрачно:

- **Идемпотентность и работа на любых сборках Windows 11:** если вы ставите разные кастомные сборки, скрипт проверяет **фактические значения** (335+ проверок) и приводит систему к эталонному состоянию.
- **Безопасность интернета и античитов:** DNS, служба фильтрации (`BFE`), Брандмауэр, MPO и системные таймеры ядра не ломаются — VPN, обходы блокировок, Steam, FACEIT и игры работают стабильно.
- **Microsoft Store остаётся рабочим:** магазин приложений и системные зависимости сохраняются, а фоновые Xbox / Game Bar / Gaming Services удаляются для снижения нагрузки.
- **Живая проверка повторным чтением:** каждый параметр после записи перечитывается из реестра/системы, а в конце выводится точная статистика.
- **Единый первоначальный бэкап:** создаётся один базовый снимок `backups\backup_initial.json` (при повторных запусках старые значения не затираются).

---

## 📦 Состав проекта (5 модулей)

| Скрипт | Что делает | Зачем это нужно |
| :--- | :--- | :--- |
| **[Win11-System-Optimizer.ps1](Win11-System-Optimizer.ps1)** | Ядро и планировщик (HAGS, MPO, FSO, TDR, Win32PrioritySeparation, Memory Compression), план питания, службы, приватность и телеметрия, UWP-деблоат, классический Блокнот и PhotoViewer, NoSteamWebHelper, SNTP-время | Убирает фоновые микрофризы, выравнивает настройки после любых кастомных сборок, ускоряет отклик системы |
| **[Win11-Network-Optimizer.ps1](Win11-Network-Optimizer.ps1)** | Оптимизирует TCP/IP стек и параметры физического сетевого адаптера без смены DNS и отключения BFE/Firewall | Снижает сетевые задержки и джиттер без поломки VPN и инструментов обхода блокировок |
| **[Win11-Nvidia-Debloater.ps1](Win11-Nvidia-Debloater.ps1)** | Чистая установка драйвера NVIDIA без телеметрии + импорт игрового `.nip` профиля | Убирает лишние фоновые службы NVIDIA и телеметрические задачи |
| **[Win11-Cleaner.ps1](Win11-Cleaner.ps1)** | Удаляет кэши шейдеров DirectX/NVIDIA/AMD, `%TEMP%`, CrashDumps, WER, кэш Windows Update, кэши Steam/Edge/Discord и Event Logs (`-DryRun`, `-KeepShaders`) | Освобождает гигабайты на SSD без удаления паролей, закладок, сессий браузера и настроек папок |
| **[Win11-StartAllBack-Config.ps1](Win11-StartAllBack-Config.ps1)** | Настраивает StartAllBack (панель задач, Пуск, Проводник) с автоматическим `.reg` бэкапом | Быстрый и чистый классический интерфейс Windows |

> Подробное описание всех твиков: **[docs/TWEAKS.md](docs/TWEAKS.md)** · Как работает откат: **[docs/ROLLBACK.md](docs/ROLLBACK.md)**

---

## 🚀 Быстрый старт (для новичков)

1. Скачайте ZIP или клонируйте репозиторий:
   ```powershell
   git clone https://github.com/Vektor010/windows-11-gaming-optimizer.git
   cd windows-11-gaming-optimizer
   ```
2. Откройте **PowerShell** (`powershell.exe`) **от имени Администратора**.
3. Сначала проверьте систему без внесения изменений (**режим аудита**):
   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit
   ```
4. Примените оптимизацию (при первом запуске автоматически создастся `backups\backup_initial.json`):
   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Apply
   ```
5. Дополнительные скрипты (по необходимости):
   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Network-Optimizer.ps1
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -DryRun   # сначала оценка объёма
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1           # запуск очистки
   ```

---

## 🔄 Полный откат

Чтобы вернуть систему к исходному состоянию из единого базового бэкапа `backups\backup_initial.json`:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Rollback
```

---

## 💬 Сообщество

- Telegram-канал: **[NexCore PC](https://t.me/nexcorepc)**
- Автор: **[Vektor010](https://github.com/Vektor010)**
