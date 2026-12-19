# Архитектура единого бэкапа и отката

[English](ROLLBACK.md) · **Русский** · [Назад к README.ru.md](../README.ru.md)

## Как работает `backup_initial.json`

1. При первом запуске `Win11-System-Optimizer.ps1 -Mode Apply` перед любыми изменениями фиксируется исходное состояние каждого затрагиваемого элемента:
   - Ключи и параметры реестра (`KeyExists`, `ValueExists`, `Kind`, `Value`)
   - Службы Windows (`StartType`, `Status`)
   - Задачи планировщика (`State`)
   - Параметры сетевых адаптеров
   - Активная схема питания (`PowerSchemeGuid`), гибернация и сжатие памяти
   - Резервные копии файлов (`umpdc.dll`, ярлыки, конфиги)
2. Снимок записывается атомарно через временный файл `backup_initial.json.tmp` → `backups\backup_initial.json`.
3. При повторных запусках `-Mode Apply` **исходные значения не перезаписываются** — в снимок дописываются только впервые встреченные элементы.

## Как выполнить откат

Откройте PowerShell от имени Администратора и выполните:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Rollback
```

- Каждый элемент восстанавливается в изолированном `try/catch` блоке с корректной обработкой 32-битных и 64-битных типов реестра.
- Пустые ключи реестра, созданные оптимизатором с нуля, аккуратно удаляются.
- При завершении отката без ошибок файл `backup_initial.json` переносится в архив `backups\backup_restored_<timestamp>.json`.
