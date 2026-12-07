$ErrorActionPreference = "Stop"

$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Push-Location $ProjectRoot

try {
    if (-not (Test-Path ".\project.godot")) {
        Write-Error "project.godot nao encontrado em $ProjectRoot."
        exit 1
    }

    $cardsDir = Join-Path $ProjectRoot "docs\cards"
    if (-not (Test-Path -LiteralPath $cardsDir)) {
        New-Item -ItemType Directory -Path $cardsDir -Force | Out-Null
    }
    $outPath = Join-Path $cardsDir "SYMBOL_MAP.md"
    $slicesPath = Join-Path $cardsDir "MONOLITH_SLICES.md"

    $scanSpecs = @(
        @{
            Label = "Core Services (res://core/services/)"
            Dir = "core\services"
            FallbackDir = "core"
            FallbackLabel = "Core Modules (res://core/ — pre-extracao)"
            IncludeFiles = @()
        },
        @{
            Label = "UI Modals (res://ui/modals/)"
            Dir = "ui\modals"
            FallbackDir = "ui\shared"
            FallbackLabel = "UI Shared Helpers (res://ui/shared/ — pre-extracao)"
            IncludeFiles = @()
        },
        @{
            Label = "Contratos Chave (PuzzleResource & UI Shared)"
            Dir = ""
            FallbackDir = ""
            FallbackLabel = ""
            IncludeFiles = @(
                "core\PuzzleScenarioResource.gd",
                "ui\shared\PlatformProfileAdapter.gd",
                "ui\shared\TradeAndAuctionHelper.gd",
                "ui\shared\ConstructionCartHelper.gd",
                "ui\shared\FloatingTextSpawner.gd",
                "ui\shared\NetWorthGraph.gd",
                "ui\shared\RulesHelpData.gd"
            )
        }
    )

    function Remove-GdInlineComment {
        param([string]$Text)
        if ([string]::IsNullOrEmpty($Text)) { return "" }
        return ([regex]::Replace($Text, '"(?:\\.|[^"\\])*"|''(?:\\.|[^''\\])*''|#.*$', {
            param($m)
            if ($m.Value.StartsWith("#")) { return "" }
            return $m.Value
        })).TrimEnd()
    }

    function Get-DelimiterDelta {
        param(
            [string]$Text,
            [char]$OpenChar,
            [char]$CloseChar
        )
        if ([string]::IsNullOrEmpty($Text)) { return 0 }
        $stripped = [regex]::Replace($Text, '"(?:\\.|[^"\\])*"|''(?:\\.|[^''\\])*''', '""')
        $delta = 0
        foreach ($ch in $stripped.ToCharArray()) {
            if ($ch -eq $OpenChar) { $delta++ }
            elseif ($ch -eq $CloseChar) { $delta-- }
        }
        return $delta
    }

    function Normalize-SignatureWhitespace {
        param([string]$Sig)
        return (($Sig -replace '\s+', ' ') -replace '\(\s+', '(' -replace '\s+\)', ')' -replace '\s+,', ',').Trim()
    }

    function Extract-PublicSymbols {
        param([string]$FilePath)

        $lines = @(Get-Content -LiteralPath $FilePath -Encoding UTF8)
        $symbols = @()

        for ($i = 0; $i -lt $lines.Count; $i++) {
            $rawLine = $lines[$i]

            if ($rawLine -match '^signal\s+[A-Za-z0-9_]+') {
                $acc = (Remove-GdInlineComment $rawLine).Trim()
                $pDepth = Get-DelimiterDelta -Text $acc -OpenChar '(' -CloseChar ')'
                $j = $i
                while ($pDepth -gt 0 -and ($j + 1 -lt $lines.Count) -and (($j - $i) -lt 30)) {
                    $j++
                    $part = (Remove-GdInlineComment $lines[$j]).Trim()
                    if ($part -ne "") {
                        $acc = "$acc $part"
                        $pDepth += Get-DelimiterDelta -Text $part -OpenChar '(' -CloseChar ')'
                    }
                }
                $i = $j
                $symbols += (Normalize-SignatureWhitespace $acc)
            } elseif ($rawLine -match '^enum\s+[A-Za-z0-9_]*') {
                $acc = (Remove-GdInlineComment $rawLine).Trim()
                $bDepth = Get-DelimiterDelta -Text $acc -OpenChar '{' -CloseChar '}'
                $j = $i
                while ($bDepth -gt 0 -and ($j + 1 -lt $lines.Count) -and (($j - $i) -lt 60)) {
                    $j++
                    $part = (Remove-GdInlineComment $lines[$j]).Trim()
                    if ($part -ne "") {
                        $acc = "$acc $part"
                        $bDepth += Get-DelimiterDelta -Text $part -OpenChar '{' -CloseChar '}'
                    }
                }
                $i = $j
                $symbols += (Normalize-SignatureWhitespace $acc)
            } elseif ($rawLine -match '^const\s+[A-Za-z0-9_]+') {
                $clean = (Remove-GdInlineComment $rawLine).Trim()
                if ($clean -match '^const\s+[A-Za-z0-9_]+(\s*:\s*[^=]+)?\s*=\s*preload\(') {
                    continue
                }
                $symbols += (Normalize-SignatureWhitespace $clean)
            } elseif ($rawLine -match '^(static\s+)?func\s+([A-Za-z0-9_]+)\s*\(') {
                $fnName = $Matches[2]
                if ($fnName.StartsWith("_")) { continue }

                $sig = (Remove-GdInlineComment $rawLine).Trim()
                $pDepth = Get-DelimiterDelta -Text $sig -OpenChar '(' -CloseChar ')'
                $j = $i
                while ((($pDepth -gt 0) -or ($sig -notmatch '\)\s*(->\s*[^:]+)?\s*:$')) -and ($j + 1 -lt $lines.Count) -and (($j - $i) -lt 40)) {
                    $j++
                    $part = (Remove-GdInlineComment $lines[$j]).Trim()
                    if ($part -ne "") {
                        $sig = "$sig $part"
                        $pDepth += Get-DelimiterDelta -Text $part -OpenChar '(' -CloseChar ')'
                    }
                }
                $i = $j
                $sig = (Normalize-SignatureWhitespace $sig) -replace '\s*:\s*$', ''
                $symbols += $sig
            }
        }

        return $symbols
    }

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine("# Symbol Map — Assinaturas Publicas")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("> Gerado automaticamente por ``tools/gates/extract_symbols.ps1``. Contem apenas declaracoes publicas (``signal``, ``enum``, ``const``, ``func``, ``static func``) com assinaturas 100% integras.")
    [void]$sb.AppendLine("")

    foreach ($spec in $scanSpecs) {
        $gdFiles = @()
        $sectionTitle = $spec.Label

        if ($spec.IncludeFiles -and $spec.IncludeFiles.Count -gt 0) {
            foreach ($rel in $spec.IncludeFiles) {
                $full = Join-Path $ProjectRoot $rel
                if (Test-Path -LiteralPath $full) {
                    $gdFiles += (Get-Item -LiteralPath $full)
                }
            }
        } else {
            $targetDir = Join-Path $ProjectRoot $spec.Dir
            if (Test-Path -LiteralPath $targetDir) {
                $gdFiles = @(Get-ChildItem -LiteralPath $targetDir -Filter "*.gd" -File -Recurse | Sort-Object FullName)
            }
            if ($gdFiles.Count -eq 0 -and $spec.FallbackDir) {
                $fbDir = Join-Path $ProjectRoot $spec.FallbackDir
                if (Test-Path -LiteralPath $fbDir) {
                    $gdFiles = @(Get-ChildItem -LiteralPath $fbDir -Filter "*.gd" -File | Sort-Object Name)
                    $sectionTitle = $spec.FallbackLabel
                }
            }
        }

        [void]$sb.AppendLine("## $sectionTitle")
        [void]$sb.AppendLine("")

        if ($gdFiles.Count -eq 0) {
            [void]$sb.AppendLine("_Nenhum arquivo .gd encontrado._")
            [void]$sb.AppendLine("")
            continue
        }

        foreach ($file in $gdFiles) {
            $relPath = ($file.FullName.Substring($ProjectRoot.Length + 1)) -replace '\\', '/'
            $symbols = @(Extract-PublicSymbols -FilePath $file.FullName)

            if ($symbols.Count -gt 0) {
                [void]$sb.AppendLine("### ``res://$relPath``")
                [void]$sb.AppendLine('```gdscript')
                foreach ($sym in $symbols) {
                    [void]$sb.AppendLine($sym)
                }
                [void]$sb.AppendLine('```')
                [void]$sb.AppendLine("")
            }
        }
    }

    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($outPath, $sb.ToString(), $utf8NoBom)
    $finalInfo = Get-Item -LiteralPath $outPath
    $kb = [math]::Round($finalInfo.Length / 1KB, 2)
    Write-Host "[OK] Gerado docs/cards/SYMBOL_MAP.md ($kb KB)" -ForegroundColor Green

    # Gera indice separado de fatias de linhas dos monolitos
    $monoliths = @(
        "core/GameManager.gd",
        "ui/GameHUD.gd",
        "ui/SetupScreen.gd",
        "entities/Board3D.gd",
        "core/BotAI.gd",
        "core/NetworkManager.gd"
    )
    $sliceSb = New-Object System.Text.StringBuilder
    [void]$sliceSb.AppendLine("# Monolith Function Line Slices")

    foreach ($monoRel in $monoliths) {
        $monoFull = Join-Path $ProjectRoot ($monoRel -replace '/', '\')
        if (-not (Test-Path -LiteralPath $monoFull)) {
            continue
        }

        $monoLines = @(Get-Content -LiteralPath $monoFull -Encoding UTF8)
        $totalLines = $monoLines.Count
        [void]$sliceSb.AppendLine("## res://$monoRel (Total: $totalLines linhas)")

        $fnList = New-Object System.Collections.Generic.List[object]
        for ($idx = 0; $idx -lt $totalLines; $idx++) {
            if ($monoLines[$idx] -match '^(static\s+)?func\s+([A-Za-z0-9_]+)') {
                $fnList.Add([PSCustomObject]@{
                    Name      = $Matches[2]
                    StartLine = $idx + 1
                })
            }
        }

        for ($k = 0; $k -lt $fnList.Count; $k++) {
            $startLn = $fnList[$k].StartLine
            $endLn = if (($k + 1) -lt $fnList.Count) { $fnList[$k + 1].StartLine - 1 } else { $totalLines }
            [void]$sliceSb.AppendLine("- ``$($fnList[$k].Name)``: [$startLn..$endLn]")
        }
    }

    [System.IO.File]::WriteAllText($slicesPath, $sliceSb.ToString(), $utf8NoBom)
    $sliceInfo = Get-Item -LiteralPath $slicesPath
    $sliceKb = [math]::Round($sliceInfo.Length / 1KB, 2)
    Write-Host "[OK] Gerado docs/cards/MONOLITH_SLICES.md ($sliceKb KB)" -ForegroundColor Green
    exit 0
} finally {
    Pop-Location
}
