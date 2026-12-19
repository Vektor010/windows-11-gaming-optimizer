# Устранение неполадок (Troubleshooting)

> Решения частых вопросов и ошибок при запуске PowerShell-скриптов в Windows 11.  
> [🇬🇧 English Version](TROUBLESHOOTING.md) · [← Назад в README](../README.ru.md)

---

## 1. Ошибка «Выполнение сценариев отключено в этой системе» (ExecutionPolicy)

**Причина:** Windows по умолчанию запрещает прямой запуск `.ps1` файлов.  
**Решение:** Запускайте скрипт с флагом `-ExecutionPolicy Bypass` (это не меняет глобальную политику системы):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-System-Optimizer.ps1 -Mode Audit
```

## 2. Ошибка «Отказано в доступе» при записи в реестр или изменении служб

**Причина:** PowerShell запущен без прав администратора.  
**Решение:** Нажмите ПКМ по кнопке «Пуск» → **Терминал (Администратор)** или найдите **PowerShell** → **Запуск от имени администратора**, перейдите в папку скриптов (`cd ...`) и повторите команду.

## 3. Перестали работать фоновый поиск Windows или службы Xbox

**Причина:** `Win11-System-Optimizer.ps1` отключает фоновую индексацию `WSearch` и службы Xbox (`XblAuthManager`, `XblGameSave`, `XboxNetApiSvc`, `XboxGipSvc`), чтобы убрать фоновую нагрузку на диск и ОЗУ.  
**Решение:**
- Если вам нужен вход в Xbox Live / Game Bar или мгновенная индексация файлов, выполните `-Mode Rollback` либо включите нужную службу обратно через `services.msc`.

## 4. Кратковременные фризы при первом запуске игры после `Win11-Cleaner.ps1`

**Причина:** Очистка кэшей шейдеров DirectX / NVIDIA / AMD заставляет игру один раз перекомпилировать шейдеры заново.  
**Решение:** Это нормальное поведение, которое пропадает после прогрева кэша. Чтобы в будущем не очищать шейдеры, используйте флаг `-KeepShaders`:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Cleaner.ps1 -KeepShaders
```

## 5. `Win11-Nvidia-Debloater.ps1` сообщает об отсутствии 7-Zip или установщика

**Причина:** Для распаковки драйвера NVIDIA без телеметрии требуется установленный **7-Zip** и скачанный `.exe` драйвера NVIDIA.  
**Решение:** Сначала проверьте готовность системы без изменений:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Nvidia-Debloater.ps1 -CheckOnly
```

Либо укажите путь к установщику вручную:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Win11-Nvidia-Debloater.ps1 -DriverPath "C:\Users\You\Downloads\nvidia-driver.exe"
```
