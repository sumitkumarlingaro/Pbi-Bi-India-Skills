# Installs the BI India Power BI skills for GitHub Copilot CLI.
#
# Usage:
#   .\install.ps1                                  # install every skill
#   .\install.ps1 -Skill pbi-semantic-model-doc-generator
#   .\install.ps1 -Skill pbi-report-theme, kpi-sparkline-card
#   .\install.ps1 -List                            # just show what is available

[CmdletBinding()]
param(
    [string[]] $Skill,
    [switch]   $List
)

$ErrorActionPreference = 'Stop'

$here       = Split-Path -Parent $MyInvocation.MyCommand.Path
$sourceRoot = Join-Path $here 'BI India - PBI Skills'
$targetRoot = Join-Path $env:USERPROFILE '.copilot\skills'

if (-not (Test-Path $sourceRoot)) {
    throw "Skill source folder not found: $sourceRoot"
}

# A skill is any sub-folder that contains a SKILL.md
$available = Get-ChildItem -LiteralPath $sourceRoot -Directory |
    Where-Object { Test-Path (Join-Path $_.FullName 'SKILL.md') }

if (-not $available) { throw "No skills (folders containing SKILL.md) found in: $sourceRoot" }

if ($List) {
    Write-Host "Available skills ($($available.Count)):`n"
    $available | ForEach-Object { Write-Host "  - $($_.Name)" }
    return
}

$selected = if ($Skill) {
    $matched = $available | Where-Object { $Skill -contains $_.Name }
    $missing = $Skill | Where-Object { $available.Name -notcontains $_ }
    foreach ($m in $missing) { Write-Warning "Unknown skill '$m' - skipped" }
    $matched
} else {
    $available
}

if (-not $selected) { Write-Warning 'Nothing to install.'; return }

New-Item -ItemType Directory -Path $targetRoot -Force | Out-Null

$installed = 0
foreach ($s in $selected) {
    $dst = Join-Path $targetRoot $s.Name
    New-Item -ItemType Directory -Path $dst -Force | Out-Null
    # -Path, not -LiteralPath: the trailing wildcard must expand to the folder contents.
    Get-ChildItem -LiteralPath $s.FullName -Force | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination $dst -Recurse -Force
    }
    $copied = @(Get-ChildItem -LiteralPath $dst -Recurse -File -Force).Count
    if ($copied -eq 0) { throw "Copied 0 files for skill '$($s.Name)' - check $($s.FullName)" }
    Write-Host "Installed $($s.Name) -> $dst ($copied file(s))"
    $installed++
}

Write-Host "`n$installed skill(s) installed to $targetRoot"
Write-Host 'Restart your Copilot CLI session to pick them up.'
