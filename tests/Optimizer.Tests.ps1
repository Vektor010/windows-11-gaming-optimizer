#Requires -Version 5.1
Describe 'Win11 Gaming Optimizer - Static & Sandbox Verification' {
    BeforeAll {
        $RepoRoot = Split-Path -Parent $PSScriptRoot
        $script:Ps1Files = Get-ChildItem -LiteralPath $RepoRoot -Recurse -Filter '*.ps1' | Where-Object {
            $_.FullName -notmatch '\\tests(\\|$)'
        }
    }

    It 'All PowerShell scripts parse with 0 syntax errors under PS 5.1 Parser' {
        foreach ($f in $script:Ps1Files) {
            $tokens = $null
            $errors = $null
            $null = [System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$errors)
            $errors.Count | Should -Be 0 -Because "File $($f.Name) must have 0 PS 5.1 parse errors"
        }
    }

    It 'PSScriptAnalyzer reports 0 Error-severity issues across all scripts' {
        Import-Module PSScriptAnalyzer -ErrorAction Stop
        $issues = Invoke-ScriptAnalyzer -Path $RepoRoot -Recurse -Severity Error
        @($issues).Count | Should -Be 0
    }

    It 'NV-Global-Gaming.nip XML matches embedded profiles in all 3 scripts' {
        $nipPath = Join-Path $RepoRoot 'nvidia-profiles\NV-Global-Gaming.nip'
        Test-Path -LiteralPath $nipPath -PathType Leaf | Should -BeTrue
        $fileNip = (([System.IO.File]::ReadAllText($nipPath, [System.Text.Encoding]::Unicode)) -replace "`r`n", "`n").Trim()
        foreach ($name in @('Win11-System-Optimizer.ps1', 'Win11-Nvidia-Debloater.ps1', 'MSI-Afterburner-Moi.ps1')) {
            $raw = [System.IO.File]::ReadAllText((Join-Path $RepoRoot $name), [System.Text.Encoding]::UTF8)
            $raw -match '(?s)(<\?xml version="1\.0" encoding="utf-16"\?>.*?</ArrayOfProfile>)' | Should -BeTrue
            (($Matches[1] -replace "`r`n", "`n").Trim()) | Should -Be $fileNip
        }
    }

    It 'Registry Set-RegVerified + 5x Idempotency + Rollback works in isolated HKCU sandbox' {
        $sandboxKey = "HKCU:\Software\Win11Opt_Test_$([guid]::NewGuid().ToString('N').Substring(0,8))"
        $backupList = [System.Collections.Generic.List[object]]::new()
        try {
            New-Item -Path $sandboxKey -Force | Out-Null
            Set-ItemProperty -LiteralPath $sandboxKey -Name 'ExistingDword' -Value 1 -Type DWord -Force

            # Extract Get-RegState and Set-RegVerified from Win11-System-Optimizer.ps1 AST
            $tokens = $null; $errs = $null
            $ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $RepoRoot 'Win11-System-Optimizer.ps1'), [ref]$tokens, [ref]$errs)
            $fnGet = $ast.Find({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Get-RegState' }, $false)
            $fnSet = $ast.Find({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Set-RegVerified' }, $false)
            $fnGet | Should -Not -BeNullOrEmpty
            $fnSet | Should -Not -BeNullOrEmpty
            . ([scriptblock]::Create($fnGet.Extent.Text))
            . ([scriptblock]::Create($fnSet.Extent.Text))
            function Write-Log {
                param([string]$Message, [ConsoleColor]$Color = 'White')
                $null = $Message; $null = $Color
            }

            # Run 5 times (1st applies, 2nd-5th must be idempotent with 0 new backup entries)
            for ($run = 1; $run -le 5; $run++) {
                Set-RegVerified -Path $sandboxKey -Name 'ExistingDword' -Value 0 -Kind DWord -BackupList $backupList
                Set-RegVerified -Path $sandboxKey -Name 'NewNegDword' -Value -1 -Kind DWord -BackupList $backupList
                Set-RegVerified -Path $sandboxKey -Name 'NewUint32Dword' -Value ([int]0xFF191919) -Kind DWord -BackupList $backupList
                Set-RegVerified -Path $sandboxKey -Name 'NewStr' -Value 'TestVal' -Kind String -BackupList $backupList
                Set-RegVerified -Path $sandboxKey -Name 'NewBin' -Value ([byte[]](1,2,3,4)) -Kind Binary -BackupList $backupList
                if ($run -eq 1) {
                    $backupList.Count | Should -Be 5
                } else {
                    $backupList.Count | Should -Be 5 -Because "Run $run must be idempotent"
                }
            }

            # Verify applied values
            (Get-RegState -Path $sandboxKey -Name 'ExistingDword').Value | Should -Be 0
            (Get-RegState -Path $sandboxKey -Name 'NewNegDword').Value | Should -Be -1
            (Get-RegState -Path $sandboxKey -Name 'NewStr').Value | Should -Be 'TestVal'

            # Simulate Rollback
            foreach ($item in $backupList) {
                $psName = if ([string]::IsNullOrEmpty($item.Name)) { '(default)' } else { $item.Name }
                if (-not $item.ValueExists) {
                    Remove-ItemProperty -LiteralPath $item.Path -Name $psName -ErrorAction SilentlyContinue
                } else {
                    $kind = [Microsoft.Win32.RegistryValueKind]::Parse([Microsoft.Win32.RegistryValueKind], $item.Kind)
                    Set-ItemProperty -LiteralPath $item.Path -Name $psName -Value $item.Value -Type $kind -Force
                }
            }

            (Get-RegState -Path $sandboxKey -Name 'ExistingDword').Value | Should -Be 1
            (Get-RegState -Path $sandboxKey -Name 'NewNegDword').ValueExists | Should -BeFalse
            (Get-RegState -Path $sandboxKey -Name 'NewUint32Dword').ValueExists | Should -BeFalse
            (Get-RegState -Path $sandboxKey -Name 'NewStr').ValueExists | Should -BeFalse
            (Get-RegState -Path $sandboxKey -Name 'NewBin').ValueExists | Should -BeFalse
        } finally {
            if (Test-Path -LiteralPath $sandboxKey) {
                Remove-Item -LiteralPath $sandboxKey -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }

    It 'Win11-Network-Optimizer.ps1 -DryRun executes cleanly with 0 errors' {
        $netScript = Join-Path $RepoRoot 'Win11-Network-Optimizer.ps1'
        $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $netScript -DryRun 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($out | Out-String)
    }

    It 'Win11-Cleaner.ps1 -DryRun -NoPause -Lang EN executes cleanly with EN units' {
        $clScript = Join-Path $RepoRoot 'Win11-Cleaner.ps1'
        $out = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $clScript -DryRun -NoPause -Lang EN 2>&1) | Out-String
        $LASTEXITCODE | Should -Be 0 -Because $out
        $out | Should -Match 'MB'
    }

    It 'Win11-Nvidia-Debloater.ps1 -CheckOnly and Win11-StartAllBack-Config.ps1 -Mode Audit execute cleanly' {
        $nvOut = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $RepoRoot 'Win11-Nvidia-Debloater.ps1') -CheckOnly 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($nvOut | Out-String)
        $sabOut = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $RepoRoot 'Win11-StartAllBack-Config.ps1') -Mode Audit 2>&1
        $LASTEXITCODE | Should -Be 0 -Because ($sabOut | Out-String)
    }
}
