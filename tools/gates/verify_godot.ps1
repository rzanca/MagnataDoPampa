param(
    [string[]]$ChangedFiles = @(),
    [string]$TestScript = "res://tests/test_puzzle_mode.gd",
    [int]$TimeoutSeconds = 120,
    [switch]$SkipImport,
    [switch]$ForceImport,
    [switch]$AllowWarningIgnore
)

$ErrorActionPreference = "Stop"

$script:ScriptErrors = 0
$script:GuardViolations = 0
$script:RootFailures = New-Object System.Collections.Generic.List[object]
$script:SeenFailureKeys = New-Object 'System.Collections.Generic.HashSet[string]'
$script:TempFiles = @()
$script:PushedLocation = $false
$script:GateCompleted = $false

function Add-RootFailure {
    param(
        [string]$File,
        [int]$Line = 0,
        [string]$Type,
        [string]$Message
    )
    $cleanFile = if ([string]::IsNullOrWhiteSpace($File)) { "UNKNOWN" } else { $File.Trim() }
    $cleanMsg = (($Message -replace '[\r\n]+', ' ') -replace '\s+', ' ').Trim()
    if ([string]::IsNullOrWhiteSpace($cleanMsg)) {
        $cleanMsg = "Falha sem detalhe adicional."
    }
    $dedupeKey = "$cleanFile`:$Line|$Type|$cleanMsg"
    if ($script:SeenFailureKeys.Add($dedupeKey)) {
        $script:RootFailures.Add([PSCustomObject]@{
            File    = $cleanFile
            Line    = [Math]::Max(0, $Line)
            Type    = $Type
            Message = $cleanMsg
        })
    }
}

function Format-GateSummaryJson {
    param(
        [bool]$Ok,
        [int]$ExitCode,
        [int]$ScriptErrorCount,
        [int]$GuardViolationCount,
        [string]$TestScriptVal
    )
    $okLiteral = if ($Ok) { "true" } else { "false" }
    $safeTest = (($TestScriptVal -replace '\\', '\\') -replace '"', '\"')
    return "{`"ok`": $okLiteral, `"exit_code`": $ExitCode, `"script_errors`": $ScriptErrorCount, `"guard_violations`": $GuardViolationCount, `"test_script`": `"$safeTest`"}"
}

function Cleanup-GateResources {
    foreach ($tmp in $script:TempFiles) {
        if ($tmp -and (Test-Path -LiteralPath $tmp)) {
            Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
        }
    }
    $script:TempFiles = @()
    if ($script:PushedLocation) {
        Pop-Location
        $script:PushedLocation = $false
    }
}

function Complete-Gate {
    param(
        [bool]$Ok,
        [int]$ExitCode = 0,
        [string]$Reason = "",
        [int]$VerifiedFileCount = 0
    )
    $script:GateCompleted = $true

    if ($Ok) {
        Write-Host "GATE_OK: $VerifiedFileCount ficheiro(s) .gd verificado(s)." -ForegroundColor Green
        Cleanup-GateResources
        $jsonLine = Format-GateSummaryJson -Ok $true -ExitCode 0 -ScriptErrorCount 0 -GuardViolationCount 0 -TestScriptVal $TestScript
        Write-Output $jsonLine
        exit 0
    } else {
        if (-not [string]::IsNullOrWhiteSpace($Reason)) {
            Write-Host "GATE_FAIL: $Reason" -ForegroundColor Red
        }
        $topFailures = @($script:RootFailures | Select-Object -First 5)
        foreach ($rf in $topFailures) {
            Write-Host "[FALHA RAIZ] $($rf.File):$($rf.Line) | $($rf.Type) | $($rf.Message)" -ForegroundColor Red
        }
        $reportedExit = if ($ExitCode -ne 0) { $ExitCode } else { 1 }
        Cleanup-GateResources
        $jsonLine = Format-GateSummaryJson -Ok $false -ExitCode $reportedExit -ScriptErrorCount $script:ScriptErrors -GuardViolationCount $script:GuardViolations -TestScriptVal $TestScript
        Write-Output $jsonLine
        exit 1
    }
}

function Strip-GdCommentsAndStrings {
    param(
        [string]$Line,
        [ref]$InTripleDouble,
        [ref]$InTripleSingle
    )
    if ([string]::IsNullOrEmpty($Line)) { return "" }

    $work = $Line
    if ($InTripleDouble.Value) {
        $endIdx = $work.IndexOf('"""')
        if ($endIdx -lt 0) { return "" }
        $InTripleDouble.Value = $false
        $work = $work.Substring($endIdx + 3)
    } elseif ($InTripleSingle.Value) {
        $endIdx = $work.IndexOf("'''")
        if ($endIdx -lt 0) { return "" }
        $InTripleSingle.Value = $false
        $work = $work.Substring($endIdx + 3)
    }

    $sb = New-Object System.Text.StringBuilder
    $len = $work.Length
    $k = 0
    while ($k -lt $len) {
        if (($k + 2 -lt $len) -and ($work.Substring($k, 3) -eq '"""')) {
            $closeIdx = $work.IndexOf('"""', $k + 3)
            [void]$sb.Append('""')
            if ($closeIdx -lt 0) {
                $InTripleDouble.Value = $true
                break
            }
            $k = $closeIdx + 3
            continue
        }
        if (($k + 2 -lt $len) -and ($work.Substring($k, 3) -eq "'''")) {
            $closeIdx = $work.IndexOf("'''", $k + 3)
            [void]$sb.Append('""')
            if ($closeIdx -lt 0) {
                $InTripleSingle.Value = $true
                break
            }
            $k = $closeIdx + 3
            continue
        }
        $ch = $work[$k]
        if ($ch -eq '#') {
            break
        }
        if ($ch -eq '"' -or $ch -eq "'") {
            $quote = $ch
            [void]$sb.Append('""')
            $k++
            while ($k -lt $len) {
                if ($work[$k] -eq '\') {
                    $k += 2
                    continue
                }
                if ($work[$k] -eq $quote) {
                    $k++
                    break
                }
                $k++
            }
            continue
        }
        [void]$sb.Append($ch)
        $k++
    }
    return $sb.ToString()
}

function Assert-SingleGodotInstance {
    $activeProcs = @(Get-Process -Name "godot*","Godot*" -ErrorAction SilentlyContinue | Sort-Object Id -Unique)
    if ($activeProcs.Count -gt 0) {
        $desc = ($activeProcs | ForEach-Object { "$($_.ProcessName) (PID $($_.Id))" }) -join ", "
        Add-RootFailure -File "HARDWARE" -Line 0 -Type "CONCURRENT_GODOT_INSTANCE" -Message "Instancia ativa detectada: $desc. Feche o editor Godot ou encerre processos orfaos antes de executar verify_godot.ps1."
        Complete-Gate -Ok $false -ExitCode 1 -Reason "Execucao bloqueada pela Guarda de Hardware (1 instancia Godot por vez): $desc"
    }
}

function Parse-ToolFailures {
    param(
        [string[]]$Lines,
        [string]$DefaultFile,
        [string]$ToolType,
        [bool]$CountAsScriptError = $true
    )
    foreach ($ln in $Lines) {
        if ([string]::IsNullOrWhiteSpace($ln)) { continue }
        $trimmed = $ln.Trim()
        if ($trimmed -match '^([A-Za-z0-9_./\\-]+):(\d+)(?::\d+)?:\s*(.+)$') {
            if ($CountAsScriptError) { $script:ScriptErrors++ }
            Add-RootFailure -File ($Matches[1] -replace '\\', '/') -Line ([int]$Matches[2]) -Type $ToolType -Message $Matches[3]
        } elseif ($trimmed -notmatch '^(Summary:|files?\s+checked|unchanged|would reformat\s+0)') {
            if ($CountAsScriptError) { $script:ScriptErrors++ }
            Add-RootFailure -File $DefaultFile -Line 0 -Type $ToolType -Message $trimmed
        }
    }
}

function Extract-GodotLogErrors {
    param(
        [string[]]$Lines,
        [string]$FallbackFile
    )
    $fatalWarnRegex = '\b(untyped_declaration|integer_division|unused_variable|unused_parameter|unsafe_method_access)\b'
    $errHeaderRegex = '^(?:USER\s+)?(SCRIPT ERROR|Parse Error|ERROR):\s*(.+)$'

    for ($idx = 0; $idx -lt $Lines.Count; $idx++) {
        $line = $Lines[$idx]
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $trimmed = $line.Trim()

        $isHeaderErr = ($trimmed -match $errHeaderRegex) -or ($trimmed -match 'SCRIPT ERROR:|Parse Error:|^ERROR:')
        $hasFatalWarn = ($trimmed -match $fatalWarnRegex)

        if (-not $isHeaderErr -and -not $hasFatalWarn) {
            continue
        }

        $script:ScriptErrors++
        $errType = "ENGINE_ERROR"
        if ($trimmed -match $fatalWarnRegex) {
            $errType = "FATAL_CHECK_" + $Matches[1].ToUpperInvariant()
        } elseif ($trimmed -match 'Parse Error:') {
            $errType = "PARSE_ERROR"
        } elseif ($trimmed -match 'SCRIPT ERROR:') {
            $errType = "SCRIPT_ERROR"
        }

        $msg = $trimmed -replace '^(?:USER\s+)?(?:SCRIPT ERROR:\s*|ERROR:\s*)', ''
        $foundFile = $FallbackFile
        $foundLine = 0

        if ($trimmed -match '(res://[^:)\s"'']+):(\d+)') {
            $foundFile = $Matches[1]
            $foundLine = [int]$Matches[2]
        } else {
            for ($look = 1; ($look -le 2) -and (($idx + $look) -lt $Lines.Count); $look++) {
                $nextLn = $Lines[$idx + $look].Trim()
                if ($nextLn -match '^at:\s+.*\((res://[^:)\s]+):(\d+)\)') {
                    $foundFile = $Matches[1]
                    $foundLine = [int]$Matches[2]
                    break
                } elseif ($nextLn -match '(res://[^:)\s"'']+):(\d+)') {
                    $foundFile = $Matches[1]
                    $foundLine = [int]$Matches[2]
                    break
                }
            }
        }

        Add-RootFailure -File $foundFile -Line $foundLine -Type $errType -Message $msg
    }
}

$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Push-Location $ProjectRoot
$script:PushedLocation = $true

try {
    if (-not (Test-Path ".\project.godot")) {
        Add-RootFailure -File "project.godot" -Line 0 -Type "MISSING_PROJECT" -Message "project.godot nao encontrado em $ProjectRoot."
        Complete-Gate -Ok $false -ExitCode 1 -Reason "project.godot nao encontrado em $ProjectRoot."
    }

    # Passo 0: Guarda de Hardware (1 instancia Godot por vez)
    Assert-SingleGodotInstance

    # Normaliza e filtra -ChangedFiles apenas para arquivos .gd existentes
    $GdFiles = @()
    $seenFiles = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($item in $ChangedFiles) {
        if ([string]::IsNullOrWhiteSpace($item)) { continue }
        foreach ($part in ($item -split ",")) {
            $candidate = $part.Trim()
            if ([string]::IsNullOrWhiteSpace($candidate)) { continue }
            $candidate = $candidate -replace '^res://', '' -replace '^\.[\\/]', ''
            if ($candidate -notmatch '\.gd$') { continue }
            if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                $resolvedRel = ((Resolve-Path -LiteralPath $candidate).Path.Substring($ProjectRoot.Length + 1)) -replace '\\', '/'
                if ($seenFiles.Add($resolvedRel)) {
                    $GdFiles += $resolvedRel
                }
            }
        }
    }

    # Passo 1: Guarda Estatica Pre-Execucao (0 Tokens Godot) + Linter Local
    if ($GdFiles.Count -gt 0) {
        foreach ($relFile in $GdFiles) {
            $localPath = $relFile -replace '/', '\'
            $rawLines = @(Get-Content -LiteralPath $localPath -Encoding UTF8)
            $inTD = $false
            $inTS = $false

            $isCoreService = ($relFile -match '^core/services/[^/]+\.gd$')
            $isUiScript = ($relFile -match '^ui/(.+/)?[^/]+\.gd$') -and ($relFile -ne 'ui/shared/PlatformProfileAdapter.gd')

            for ($lnIdx = 0; $lnIdx -lt $rawLines.Count; $lnIdx++) {
                $codeOnly = Strip-GdCommentsAndStrings -Line $rawLines[$lnIdx] -InTripleDouble ([ref]$inTD) -InTripleSingle ([ref]$inTS)
                if ([string]::IsNullOrWhiteSpace($codeOnly)) { continue }
                $lnNum = $lnIdx + 1

                if ($isCoreService) {
                    $serviceChecks = @(
                        @{ Pattern = '\bNode\b'; Label = 'uso proibido de Node em core/services/' },
                        @{ Pattern = '\bSceneTree\b'; Label = 'uso proibido de SceneTree em core/services/' },
                        @{ Pattern = '\bget_tree\s*\('; Label = 'chamada proibida a get_tree() em core/services/' },
                        @{ Pattern = '@onready\b'; Label = 'uso proibido de @onready em core/services/' },
                        @{ Pattern = '\bget_node\s*\('; Label = 'chamada proibida a get_node() em core/services/' },
                        @{ Pattern = '\b(PlatformConfig|SoundManager|NetworkManager)\b'; Label = 'acesso direto a Autoload global em core/services/' },
                        @{ Pattern = '\.host\s*=\s*self\b'; Label = 'atribuicao reversa .host = self em core/services/' }
                    )
                    foreach ($chk in $serviceChecks) {
                        if ($codeOnly -match $chk.Pattern) {
                            $script:GuardViolations++
                            Add-RootFailure -File $relFile -Line $lnNum -Type "GUARD_CORE_SERVICES" -Message $chk.Label
                        }
                    }
                }

                if ($isUiScript) {
                    if ($codeOnly -match '\bPlatformConfig\b') {
                        $script:GuardViolations++
                        Add-RootFailure -File $relFile -Line $lnNum -Type "GUARD_UI_PLATFORM" -Message "Referencia direta a PlatformConfig proibida em ui/ (use PlatformProfileAdapter.resolve_is_mobile(get_tree()))."
                    }
                }
            }

            if (-not $AllowWarningIgnore) {
                $prevEap = $ErrorActionPreference
                $ErrorActionPreference = "Continue"
                $null = & git ls-files --error-unmatch -- $relFile 2>$null
                $isTracked = ($LASTEXITCODE -eq 0)

                if ($isTracked) {
                    $diffLines = @(& git diff -U0 -- $relFile 2>$null)
                    $diffNewLine = 0
                    foreach ($dl in $diffLines) {
                        if ($dl -match '^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@') {
                            $diffNewLine = [int]$Matches[1]
                            continue
                        }
                        if ($dl.StartsWith("+++") -or $dl.StartsWith("---")) { continue }
                        if ($dl.StartsWith("+")) {
                            $addedCode = $dl.Substring(1)
                            $tmpTD = $false
                            $tmpTS = $false
                            $sanitizedAdded = Strip-GdCommentsAndStrings -Line $addedCode -InTripleDouble ([ref]$tmpTD) -InTripleSingle ([ref]$tmpTS)
                            if ($sanitizedAdded -match '@warning_ignore\b') {
                                $script:GuardViolations++
                                Add-RootFailure -File $relFile -Line $diffNewLine -Type "GUARD_WARNING_IGNORE" -Message "Nova linha adicionada introduz @warning_ignore sem -AllowWarningIgnore."
                            }
                            $diffNewLine++
                        }
                    }
                } else {
                    $uTD = $false
                    $uTS = $false
                    for ($uIdx = 0; $uIdx -lt $rawLines.Count; $uIdx++) {
                        $uCode = Strip-GdCommentsAndStrings -Line $rawLines[$uIdx] -InTripleDouble ([ref]$uTD) -InTripleSingle ([ref]$uTS)
                        if ($uCode -match '@warning_ignore\b') {
                            $script:GuardViolations++
                            Add-RootFailure -File $relFile -Line ($uIdx + 1) -Type "GUARD_WARNING_IGNORE" -Message "Novo arquivo contem @warning_ignore sem -AllowWarningIgnore."
                        }
                    }
                }
                $ErrorActionPreference = $prevEap
            }
        }

        if ($script:GuardViolations -gt 0) {
            Complete-Gate -Ok $false -ExitCode 1 -Reason "Guarda estatica bloqueou $($script:GuardViolations) violacao(oes) arquitetural(is)."
        }

        foreach ($toolName in @("gdformat", "gdlint", "gdparse")) {
            if (-not (Get-Command $toolName -ErrorAction SilentlyContinue)) {
                Add-RootFailure -File $toolName -Line 0 -Type "MISSING_TOOL" -Message "Ferramenta '$toolName' nao encontrada no PATH (instale gdtoolkit)."
                Complete-Gate -Ok $false -ExitCode 1 -Reason "Ferramenta '$toolName' ausente no PATH."
            }
        }

        $modularFiles = @()
        $monolithFiles = @()
        foreach ($relFile in $GdFiles) {
            $lc = @(Get-Content -LiteralPath ($relFile -replace '/', '\') -Encoding UTF8).Count
            if ($lc -le 1000) {
                $modularFiles += $relFile
            } else {
                $monolithFiles += $relFile
            }
        }

        $prevPref = $ErrorActionPreference
        $ErrorActionPreference = "Continue"

        if ($modularFiles.Count -gt 0) {
            $fmtOut = @(& gdformat --check @modularFiles 2>&1 | ForEach-Object { $_.ToString() })
            if ($LASTEXITCODE -ne 0) {
                $ErrorActionPreference = $prevPref
                foreach ($fl in $fmtOut) {
                    if ($fl -match 'would reformat\s+(.+)$') {
                        Add-RootFailure -File ($Matches[1].Trim() -replace '\\', '/') -Line 0 -Type "GDFORMAT" -Message "Arquivo fora do padrao gdformat --check (<= 1000 linhas)."
                    }
                }
                if ($script:RootFailures.Count -eq 0) {
                    Parse-ToolFailures -Lines $fmtOut -DefaultFile $modularFiles[0] -ToolType "GDFORMAT" -CountAsScriptError $false
                }
                Complete-Gate -Ok $false -ExitCode 1 -Reason "Violacao de formatacao (gdformat --check)."
            }
        }

        if ($monolithFiles.Count -gt 0) {
            $null = @(& gdformat --check @monolithFiles 2>&1)
            if ($LASTEXITCODE -ne 0) {
                Write-Host "[AVISO] gdformat --check nao bloqueante para monolito(s) legado(s) (>1000 linhas): $($monolithFiles -join ', ')" -ForegroundColor Yellow
            }
        }

        if ($modularFiles.Count -gt 0) {
            $lintOut = @(& gdlint @modularFiles 2>&1 | ForEach-Object { $_.ToString() })
            if ($LASTEXITCODE -ne 0) {
                $ErrorActionPreference = $prevPref
                Parse-ToolFailures -Lines $lintOut -DefaultFile $modularFiles[0] -ToolType "GDLINT" -CountAsScriptError $true
                Complete-Gate -Ok $false -ExitCode 1 -Reason "Violacao de lint (gdlint)."
            }
        }

        if ($monolithFiles.Count -gt 0) {
            $null = @(& gdlint @monolithFiles 2>&1)
            if ($LASTEXITCODE -ne 0) {
                Write-Host "[AVISO] gdlint nao bloqueante para monolito(s) legado(s) (>1000 linhas): $($monolithFiles -join ', ')" -ForegroundColor Yellow
            }
        }

        $parseOut = @(& gdparse @GdFiles 2>&1 | ForEach-Object { $_.ToString() })
        if ($LASTEXITCODE -ne 0) {
            $ErrorActionPreference = $prevPref
            Parse-ToolFailures -Lines $parseOut -DefaultFile $GdFiles[0] -ToolType "GDPARSE" -CountAsScriptError $true
            Complete-Gate -Ok $false -ExitCode 1 -Reason "Erro de sintaxe (gdparse)."
        }

        $ErrorActionPreference = $prevPref
    }

    # Localiza executavel do Godot 4.7
    $GodotCmd = Get-Command godot -ErrorAction SilentlyContinue
    $GodotExe = if ($GodotCmd) { $GodotCmd.Source } else { $null }
    if (-not $GodotExe) {
        $GodotExe = Get-ChildItem "C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\" -Filter "*godot*.exe" -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -notlike "*console*" } |
            Select-Object -First 1 -ExpandProperty FullName
    }
    if (-not $GodotExe) {
        Add-RootFailure -File "godot.exe" -Line 0 -Type "GODOT_NOT_FOUND" -Message "Executavel do Godot nao encontrado no PATH nem na pasta da Steam."
        Complete-Gate -Ok $false -ExitCode 1 -Reason "Executavel do Godot nao encontrado."
    }

    function Invoke-GodotHeadless {
        param(
            [string[]]$Arguments,
            [int]$TimeoutSec,
            [string]$LogFilePath = ""
        )
        Assert-SingleGodotInstance

        $runId = [System.Guid]::NewGuid().ToString("N")
        $tmpOut = Join-Path $env:TEMP "godot_gate_out_$runId.log"
        $tmpErr = Join-Path $env:TEMP "godot_gate_err_$runId.log"
        $script:TempFiles += $tmpOut
        $script:TempFiles += $tmpErr

        $proc = $null
        try {
            $proc = Start-Process -FilePath $GodotExe `
                -ArgumentList $Arguments `
                -WorkingDirectory $ProjectRoot `
                -NoNewWindow `
                -PassThru `
                -RedirectStandardOutput $tmpOut `
                -RedirectStandardError $tmpErr

            $null = $proc.Handle
            $timeoutMs = $TimeoutSec * 1000
            $finished = $proc.WaitForExit($timeoutMs)
            if (-not $finished) {
                try {
                    & taskkill /PID $proc.Id /T /F 2>$null | Out-Null
                } catch {}
                return @{
                    TimedOut     = $true
                    ExitCode     = -1
                    StdoutLines  = @()
                    StderrLines  = @()
                    LogFileLines = @()
                }
            }

            $proc.WaitForExit()
            $exitCode = $proc.ExitCode
            $outLines = @()
            $errLines = @()
            $fileLines = @()
            if (Test-Path -LiteralPath $tmpOut) {
                $outLines = @(Get-Content -LiteralPath $tmpOut -Encoding UTF8 -ErrorAction SilentlyContinue)
            }
            if (Test-Path -LiteralPath $tmpErr) {
                $errLines = @(Get-Content -LiteralPath $tmpErr -Encoding UTF8 -ErrorAction SilentlyContinue)
            }
            if ($LogFilePath -and (Test-Path -LiteralPath $LogFilePath)) {
                $fileLines = @(Get-Content -LiteralPath $LogFilePath -Encoding UTF8 -ErrorAction SilentlyContinue)
            }

            return @{
                TimedOut     = $false
                ExitCode     = $exitCode
                StdoutLines  = $outLines
                StderrLines  = $errLines
                LogFileLines = $fileLines
            }
        } finally {
            if ($null -ne $proc) {
                try { $proc.Dispose() } catch {}
            }
            foreach ($tmp in @($tmpOut, $tmpErr)) {
                if ($tmp -and (Test-Path -LiteralPath $tmp)) {
                    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
                }
            }
        }
    }

    # Passo 2: Warmup --import sob demanda (45s timeout)
    $classCacheFile = Join-Path $ProjectRoot ".godot\global_script_class_cache.cfg"
    $shouldImport = (-not $SkipImport) -and ($ForceImport -or (-not (Test-Path -LiteralPath $classCacheFile)))
    if ($shouldImport) {
        $importLog = Join-Path $env:TEMP ("godot_gate_import_" + [System.Guid]::NewGuid().ToString("N") + ".log")
        $script:TempFiles += $importLog
        $importRes = Invoke-GodotHeadless -Arguments @("--headless", "--path", ".", "--log-file", $importLog, "--import", "--quit") -TimeoutSec 45 -LogFilePath $importLog
        if ($importRes.TimedOut) {
            Add-RootFailure -File "project.godot" -Line 0 -Type "IMPORT_TIMEOUT" -Message "Timeout de 45s excedido durante godot --headless --path . --import --quit."
            Complete-Gate -Ok $false -ExitCode -1 -Reason "Timeout de 45s durante --import --quit."
        }
        $importStreams = @($importRes.StdoutLines) + @($importRes.StderrLines)
        if ($importStreams.Count -eq 0) { $importStreams = @($importRes.LogFileLines) }
        Extract-GodotLogErrors -Lines $importStreams -FallbackFile "project.godot"
        if (($importRes.ExitCode -ne 0) -or ($script:ScriptErrors -gt 0)) {
            if ($script:RootFailures.Count -eq 0) {
                Add-RootFailure -File "project.godot" -Line 0 -Type "IMPORT_FAILED" -Message "Falha no warmup --import (ExitCode $($importRes.ExitCode))."
            }
            Complete-Gate -Ok $false -ExitCode $importRes.ExitCode -Reason "Falha no warmup --import headless (ExitCode $($importRes.ExitCode))."
        }
    }

    # Passo 3: Execucao Headless & Guarda Anti-Travamento (timeout 120s padrao)
    $runLog = Join-Path $env:TEMP ("godot_gate_run_" + [System.Guid]::NewGuid().ToString("N") + ".log")
    $script:TempFiles += $runLog

    $isSmokeMode = ($TestScript -eq "smoke" -or $TestScript -eq "--quit-after 120" -or [string]::IsNullOrWhiteSpace($TestScript))
    $runArgs = if ($isSmokeMode) {
        @("--headless", "--path", ".", "--log-file", $runLog, "--quit-after", "120")
    } else {
        @("--headless", "--path", ".", "--log-file", $runLog, "-s", $TestScript)
    }

    $runRes = Invoke-GodotHeadless -Arguments $runArgs -TimeoutSec $TimeoutSeconds -LogFilePath $runLog
    if ($runRes.TimedOut) {
        Add-RootFailure -File $TestScript -Line 0 -Type "EXECUTION_TIMEOUT" -Message "Timeout de ${TimeoutSeconds}s excedido na execucao headless; processo encerrado forcadamente."
        Complete-Gate -Ok $false -ExitCode -1 -Reason "Timeout de ${TimeoutSeconds}s excedido na execucao headless do Godot."
    }

    # Passo 4: Validacao Multi-Sinal (sem confiar cegamente em exit 0)
    $stdoutClean = @($runRes.StdoutLines | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    $combinedLines = @($runRes.StdoutLines) + @($runRes.StderrLines)
    if ($combinedLines.Count -eq 0 -and $runRes.LogFileLines.Count -gt 0) {
        $combinedLines = @($runRes.LogFileLines)
    }

    # 4.1 Erros de script/parse/engine e 5 checks fatais (=2)
    $errorsBeforeLog = $script:ScriptErrors
    Extract-GodotLogErrors -Lines $combinedLines -FallbackFile $TestScript
    if (($script:ScriptErrors -eq $errorsBeforeLog) -and ($runRes.LogFileLines.Count -gt 0)) {
        Extract-GodotLogErrors -Lines $runRes.LogFileLines -FallbackFile $TestScript
    }

    # 4.2 Stdout vazio ou "Nothing was run"
    $effectiveStdout = if ($stdoutClean.Count -gt 0) { $stdoutClean } else { @($runRes.LogFileLines | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }) }
    if ((-not $isSmokeMode) -and ($stdoutClean.Count -eq 0)) {
        Add-RootFailure -File $TestScript -Line 0 -Type "EMPTY_STDOUT" -Message "Stdout vazio durante a execucao de $TestScript."
    }
    if ((@($combinedLines | Where-Object { $_ -match "Nothing was run" }).Count -gt 0) -or (@($runRes.LogFileLines | Where-Object { $_ -match "Nothing was run" }).Count -gt 0)) {
        Add-RootFailure -File $TestScript -Line 0 -Type "NOTHING_WAS_RUN" -Message "Execucao invalida: 'Nothing was run' detectado na saida."
    }

    # 4.3 Falhas explicitas de assercao nos logs do teste (case-sensitive para nao colidir com titulos como 'QA Fail Turns')
    $testFailLines = @($effectiveStdout | Where-Object { $_ -cmatch '(?:^|\s)QA FAIL:|\bTESTS?\s+FAILED\b|\bASSERTION\s+FAILED\b|^FAIL:' })
    foreach ($tfl in $testFailLines) {
        Add-RootFailure -File $TestScript -Line 0 -Type "TEST_ASSERT_FAIL" -Message $tfl
    }

    # 4.4 Contadores opcionais asserts_passed / asserts_expected
    $hasPassedCounter = $false
    $hasExpectedCounter = $false
    $assertsPassed = 0
    $assertsExpected = 0
    foreach ($cl in $combinedLines) {
        if ($cl -match '"asserts_passed"\s*:\s*(-?\d+)' -or $cl -match '\basserts_passed\s*[=:]\s*(-?\d+)') {
            $hasPassedCounter = $true
            $assertsPassed = [int]$Matches[1]
        }
        if ($cl -match '"asserts_expected"\s*:\s*(-?\d+)' -or $cl -match '\basserts_expected\s*[=:]\s*(-?\d+)') {
            $hasExpectedCounter = $true
            $assertsExpected = [int]$Matches[1]
        }
    }
    if ($hasPassedCounter -or $hasExpectedCounter) {
        if ((-not $hasPassedCounter) -or (-not $hasExpectedCounter) -or ($assertsExpected -le 0) -or ($assertsPassed -ne $assertsExpected)) {
            Add-RootFailure -File $TestScript -Line 0 -Type "ASSERT_COUNTER_MISMATCH" -Message "Contadores invalidos: asserts_passed=$assertsPassed, asserts_expected=$assertsExpected (exigido > 0 e iguais)."
        }
    }

    # 4.5 Regra dos Tres Pontos (marcador de PASS obrigatorio em modo de teste)
    if (-not $isSmokeMode) {
        $hasPassMarker = (@($combinedLines | Where-Object { $_ -match 'GATE_RUNNER_DONE|TESTS?\s+PASSED|\bPASSED\b' }).Count -gt 0)
        if (-not $hasPassMarker) {
            Add-RootFailure -File $TestScript -Line 0 -Type "MISSING_PASS_MARKER" -Message "Marcador de conclusao/PASS ausente no log do teste (Regra dos Tres Pontos)."
        }
    }

    # 4.6 ExitCode != 0
    if ($runRes.ExitCode -ne 0) {
        if ($script:RootFailures.Count -eq 0) {
            $tailMsg = ($combinedLines | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Last 1)
            if ([string]::IsNullOrWhiteSpace($tailMsg)) { $tailMsg = "Godot encerrou com ExitCode $($runRes.ExitCode)." }
            Add-RootFailure -File $TestScript -Line 0 -Type "NON_ZERO_EXIT" -Message $tailMsg
        }
        Complete-Gate -Ok $false -ExitCode $runRes.ExitCode -Reason "Godot encerrou com ExitCode $($runRes.ExitCode)."
    }

    if (($script:ScriptErrors -gt 0) -or ($script:RootFailures.Count -gt 0)) {
        Complete-Gate -Ok $false -ExitCode 1 -Reason "Falha na validacao multi-sinal do Parse-Gate."
    }

    Complete-Gate -Ok $true -ExitCode 0 -VerifiedFileCount $GdFiles.Count
} catch {
    if (-not $script:GateCompleted) {
        Add-RootFailure -File "verify_godot.ps1" -Line 0 -Type "UNHANDLED_POWERSHELL_ERROR" -Message $_.Exception.Message
        Complete-Gate -Ok $false -ExitCode 1 -Reason "Erro inesperado em verify_godot.ps1: $($_.Exception.Message)"
    }
} finally {
    Cleanup-GateResources
}
