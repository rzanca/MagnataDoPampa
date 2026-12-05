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

    # Pastas alvo principais (v1.3.0 modular) + fallback enquanto a extracao modular progride
    $scanSpecs = @(
        @{ Label = "Core Services (res://core/services/)"; Dir = "core\services"; FallbackDir = "core"; FallbackLabel = "Core Modules (res://core/ — pre-extracao)" },
        @{ Label = "UI Modals (res://ui/modals/)"; Dir = "ui\modals"; FallbackDir = "ui\shared"; FallbackLabel = "UI Shared Helpers (res://ui/shared/ — pre-extracao)" }
    )

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine("# Symbol Map — Assinaturas Publicas")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("> Gerado automaticamente por ``tools/gates/extract_symbols.ps1``. Contem apenas declaracoes publicas (``signal``, ``enum``, ``const``, ``func``).")
    [void]$sb.AppendLine("")

    foreach ($spec in $scanSpecs) {
        $targetDir = Join-Path $ProjectRoot $spec.Dir
        $gdFiles = @()
        $sectionTitle = $spec.Label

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

        [void]$sb.AppendLine("## $sectionTitle")
        [void]$sb.AppendLine("")

        if ($gdFiles.Count -eq 0) {
            [void]$sb.AppendLine("_Nenhum arquivo .gd encontrado._")
            [void]$sb.AppendLine("")
            continue
        }

        foreach ($file in $gdFiles) {
            $relPath = ($file.FullName.Substring($ProjectRoot.Length + 1)) -replace '\\', '/'
            $lines = Get-Content -LiteralPath $file.FullName -Encoding UTF8
            $symbols = @()

            foreach ($line in $lines) {
                if ($line -match '^(signal|const|enum)\s+(.+)$') {
                    $clean = $line.Trim()
                    if ($clean.Length -gt 120) { $clean = $clean.Substring(0, 117) + "..." }
                    $symbols += $clean
                } elseif ($line -match '^(static\s+)?func\s+([A-Za-z][A-Za-z0-9_]*)\s*\((.*)$') {
                    $fnName = $Matches[2]
                    if ($fnName.StartsWith("_")) { continue }
                    $sig = $line.Trim() -replace ':\s*$', ''
                    $symbols += $sig
                }
            }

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
    $content = $sb.ToString()
    $bytes = $utf8NoBom.GetBytes($content)
    $maxBytes = 15 * 1024

    if ($bytes.Length -ge $maxBytes) {
        # Garante limite estrito < 15 KB truncando no ultimo fim de linha seguro
        $cutLen = $maxBytes - 128
        $partial = $utf8NoBom.GetString($bytes, 0, $cutLen)
        $lastNl = $partial.LastIndexOf("`n")
        if ($lastNl -gt 0) { $partial = $partial.Substring(0, $lastNl) }
        $content = $partial + "`n``````n`n> _Truncado automaticamente para manter SYMBOL_MAP.md < 15 KB._`n"
    }

    [System.IO.File]::WriteAllText($outPath, $content, $utf8NoBom)
    $finalInfo = Get-Item -LiteralPath $outPath
    $kb = [math]::Round($finalInfo.Length / 1KB, 2)
    Write-Host "[OK] Gerado docs/cards/SYMBOL_MAP.md ($kb KB)" -ForegroundColor Green
    exit 0
} finally {
    Pop-Location
}
