<div align="center">

# 🔄 Архитектура единого бэкапа и отката

[![Русский](https://img.shields.io/badge/Язык-Русский-00F0FF?style=for-the-badge&labelColor=0A0F1A)](ROLLBACK.ru.md)
[![English](https://img.shields.io/badge/Language-English-8B5CF6?style=for-the-badge&labelColor=0A0F1A)](ROLLBACK.md)
[![Back](https://img.shields.io/badge/Назад-README-10B981?style=for-the-badge&labelColor=0A0F1A)](../README.ru.md)

<br/>

<img src="../assets/rollback_nvme_v2.gif" width="100%" alt="Синхронизация снимка на NVMe — 3D визуализация"/>

<br/>

<img src="../assets/architecture.ru.svg" width="100%" alt="Архитектура: Аудит, Снимок, Применение, Проверка, Откат"/>

</div>

## Как работает `backup_initial.json`

1. При первом запуске `Win11-System-Optimizer.ps1 -Mode Apply` перед любыми изменениями фиксируется исходное состояние каждого затрагиваемого элемента.
2. Снимок записывается атомарно через временный файл `backup_initial.json.tmp` → `backups\backup_initial.json`.
3. При повторных запусках `-Mode Apply` **исходные значения не перезаписываются** — в снимок дописываются только впервые встреченные элементы.

## Поддерживаемые типы снимка и отката

| Тип элемента | Сохраняемые поля | Действие при откате |
| :--- | :--- | :--- |
| **`Registry`** | `Path`, `Name`, `KeyExists`, `ValueExists`, `Kind`, `Value` | Восстанавливает исходное значение и тип (`DWord`/`QWord`/`Binary`/`String`) или удаляет созданные ключи |
| **`Service`** | `ServiceName`, `StartType`, `Status` | Возвращает прежний тип запуска (`Automatic`/`Manual`/`Disabled`) и запускает службу при необходимости |
| **`ScheduledTask`** | `TaskPath`, `TaskName`, `State` | Включает обратно задачи планировщика, которые были активны до оптимизации |
| **`NetAdapter`** | `AdapterName`, `Keyword`, `Value` | Возвращает расширенные свойства сетевого адаптера и перезапускает NIC один раз |
| **`PowerSchemeGuid`** | Активный `GUID` схемы питания | Переключает схему питания обратно через `powercfg /setactive` |
| **`MemoryCompression`** | Логическое состояние (`True`/`False`) | Включает сжатие памяти через `Enable-MMAgent -MemoryCompression`, если оно было включено |
| **`Hibernation`** | Логическое состояние (`True`/`False`) | Включает гибернацию обратно через `powercfg /h on`, если она была включена |
| **`SteamFile`** | `Path`, `Existed`, `BackupCopy` | Восстанавливает исходные файлы из `.bak` или удаляет добавленные файлы |

## Как выполнить откат

Откройте PowerShell от имени Администратора и выполните:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Rollback
```

- Каждый элемент восстанавливается в изолированном `try/catch` блоке — один защищённый системой ключ не прерывает откат остальных.
- При завершении отката с `0` ошибок файл `backup_initial.json` переносится в архив `backups\backup_restored_<timestamp>.json`.
