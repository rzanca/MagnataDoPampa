param(
    [string[]]$ChangedFiles = @(),
    [string]$TestScript = "res://tests/test_puzzle_mode.gd",
    [int]$TimeoutSeconds = 120,
    [switch]$SkipImport
)

$ErrorActionPreference = "Stop"

function Fail-Gate {
    param(
        [string]$Reason,
        [string[]]$ErrorLines = @()
    )
    Write-Host "GATE_FAIL: $Reason" -ForegroundColor Red
    if ($ErrorLines -and $ErrorLines.Count -gt 0) {
        $filtered = @($ErrorLines | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -First 8)
        foreach ($line in $filtered) {
            Write-Host "  $line" -ForegroundColor Red
        }
    }
    exit 1
}

$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Push-Location $ProjectRoot

$TempFiles = @()

try {
    if (-not (Test-Path ".\project.godot")) {
        Fail-Gate "project.godot nao encontrado em $ProjectRoot."
    }

    # Normaliza lista de arquivos (suporta array ou string separada por virgula)
    $NormalizedFiles = @()
    foreach ($item in $ChangedFiles) {
        if (-not [string]::IsNullOrWhiteSpace($item)) {
            foreach ($part in ($item -split ",")) {
                $trimmed = $part.Trim()
                if (-not [string]::IsNullOrWhiteSpace($trimmed)) {
                    $NormalizedFiles += $trimmed
                }
            }
        }
    }
    $GdFiles = @($NormalizedFiles | Where-Object { $_ -match "\.gd$" })

    # Passo 1: Linter Local (gdformat, gdlint, gdparse)
    if ($GdFiles.Count -gt 0) {
        foreach ($f in $GdFiles) {
            if (-not (Test-Path -LiteralPath $f)) {
                Fail-Gate "Arquivo GDScript nao encontrado: $f"
            }
        }

        foreach ($toolName in @("gdformat", "gdlint", "gdparse")) {
            if (-not (Get-Command $toolName -ErrorAction SilentlyContinue)) {
                Fail-Gate "Ferramenta '$toolName' nao encontrada no PATH (instale gdtoolkit)."
            }
        }

        $prevPref = $ErrorActionPreference
        $ErrorActionPreference = "Continue"

        $fmtOut = @(& gdformat --check @GdFiles 2>&1 | ForEach-Object { $_.ToString() })
        if ($LASTEXITCODE -ne 0) {
            $ErrorActionPreference = $prevPref
            Fail-Gate "Violacao de formatacao (gdformat --check)." $fmtOut
        }

        $lintOut = @(& gdlint @GdFiles 2>&1 | ForEach-Object { $_.ToString() })
        if ($LASTEXITCODE -ne 0) {
            $ErrorActionPreference = $prevPref
            Fail-Gate "Violacao de lint (gdlint)." $lintOut
        }

        $parseOut = @(& gdparse @GdFiles 2>&1 | ForEach-Object { $_.ToString() })
        if ($LASTEXITCODE -ne 0) {
            $ErrorActionPreference = $prevPref
            Fail-Gate "Erro de sintaxe (gdparse)." $parseOut
        }

        $ErrorActionPreference = $prevPref
    }

    # Localiza executavel do Godot 4
    $GodotCmd = Get-Command godot -ErrorAction SilentlyContinue
    $GodotExe = if ($GodotCmd) { $GodotCmd.Source } else { $null }
    if (-not $GodotExe) {
        $GodotExe = Get-ChildItem "C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\" -Filter "*godot*.exe" -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -notlike "*console*" } |
            Select-Object -First 1 -ExpandProperty FullName
    }
    if (-not $GodotExe) {
        Fail-Gate "Executavel do Godot nao encontrado no PATH nem na pasta da Steam."
    }

    function Invoke-GodotHeadless {
        param(
            [string[]]$Arguments,
            [int]$TimeoutSec
        )
        $runId = [System.Guid]::NewGuid().ToString("N")
        $stdoutFile = Join-Path $env:TEMP "godot_gate_out_$runId.log"
        $stderrFile = Join-Path $env:TEMP "godot_gate_err_$runId.log"
        $script:TempFiles += $stdoutFile
        $script:TempFiles += $stderrFile

        $proc = Start-Process -FilePath $GodotExe `
            -ArgumentList $Arguments `
            -WorkingDirectory $ProjectRoot `
            -NoNewWindow `
            -PassThru `
            -RedirectStandardOutput $stdoutFile `
            -RedirectStandardError $stderrFile

        $null = $proc.Handle
        $finished = $proc.WaitForExit($TimeoutSec * 1000)
        if (-not $finished) {
            try {
                $proc.Kill($true)
            } catch {
                try { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue } catch {}
            }
            return @{
                TimedOut = $true
                ExitCode = -1
                Lines    = @()
            }
        }

        $proc.WaitForExit()
        $lines = @()
        if (Test-Path -LiteralPath $stdoutFile) {
            $lines += @(Get-Content -LiteralPath $stdoutFile -Encoding UTF8 -ErrorAction SilentlyContinue)
        }
        if (Test-Path -LiteralPath $stderrFile) {
            $lines += @(Get-Content -LiteralPath $stderrFile -Encoding UTF8 -ErrorAction SilentlyContinue)
        }

        return @{
            TimedOut = $false
            ExitCode = $proc.ExitCode
            Lines    = $lines
        }
    }

    # Passo 2: Import Headless (integridade de UIDs e classes)
    if (-not $SkipImport) {
        $importLog = Join-Path $env:TEMP ("godot_gate_import_" + [System.Guid]::NewGuid().ToString("N") + ".log")
        $TempFiles += $importLog
        $importRes = Invoke-GodotHeadless -Arguments @("--headless", "--path", ".", "--log-file", $importLog, "--import", "--quit") -TimeoutSec $TimeoutSeconds
        if ($importRes.TimedOut) {
            Fail-Gate "Timeout de ${TimeoutSeconds}s durante --import --quit."
        }
        if ($importRes.ExitCode -ne 0) {
            $errLines = @($importRes.Lines | Where-Object { $_ -match "SCRIPT ERROR|^ERROR:|Parse Error" })
            if ($errLines.Count -eq 0) { $errLines = @($importRes.Lines | Select-Object -Last 8) }
            Fail-Gate "Falha no import headless (ExitCode $($importRes.ExitCode))." $errLines
        }
    }

    # Passo 3: Execucao Headless & Guarda Anti-Travamento (timeout 120s)
    $runLog = Join-Path $env:TEMP ("godot_gate_run_" + [System.Guid]::NewGuid().ToString("N") + ".log")
    $TempFiles += $runLog

    $isSmokeMode = ($TestScript -eq "smoke" -or $TestScript -eq "--quit-after 120" -or [string]::IsNullOrWhiteSpace($TestScript))
    $runArgs = if ($isSmokeMode) {
        @("--headless", "--path", ".", "--log-file", $runLog, "--quit-after", "120")
    } else {
        @("--headless", "--path", ".", "--log-file", $runLog, "-s", $TestScript)
    }

    $runRes = Invoke-GodotHeadless -Arguments $runArgs -TimeoutSec $TimeoutSeconds
    if ($runRes.TimedOut) {
        Fail-Gate "Timeout de ${TimeoutSeconds}s excedido na execucao headless do Godot."
    }

    # Passo 4: Regra dos Tres Pontos
    $allLines = @($runRes.Lines)
    $errorPattern = "SCRIPT ERROR|^ERROR:|Parse Error"
    $matchedErrors = @($allLines | Where-Object { $_ -match $errorPattern })

    # c) ZERO ocorrencias de SCRIPT ERROR | ^ERROR: | Parse Error
    if ($matchedErrors.Count -gt 0) {
        Fail-Gate "Erros detectados no log do Godot (Regra dos Tres Pontos)." $matchedErrors
    }

    # a) ExitCode do processo == 0
    if ($runRes.ExitCode -ne 0) {
        $tail = @($allLines | Select-Object -Last 8)
        Fail-Gate "Godot encerrou com ExitCode $($runRes.ExitCode)." $tail
    }

    # b) Presenca explicita de GATE_RUNNER_DONE (ou termino limpo da suite de teste)
    if (-not $isSmokeMode) {
        $hasDoneMarker = ($allLines | Where-Object { $_ -match "GATE_RUNNER_DONE|TESTS PASSED" }).Count -gt 0
        if (-not $hasDoneMarker) {
            $tail = @($allLines | Select-Object -Last 8)
            Fail-Gate "Marcador de conclusao 'GATE_RUNNER_DONE' (ou 'TESTS PASSED') ausente no log." $tail
        }
    }

    Write-Host "GATE_OK: $($GdFiles.Count) ficheiro(s) verificado(s)." -ForegroundColor Green
    exit 0
} finally {
    foreach ($tmp in $TempFiles) {
        if (Test-Path -LiteralPath $tmp) {
            Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
        }
    }
    Pop-Location
}
