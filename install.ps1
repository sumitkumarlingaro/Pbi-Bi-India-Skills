# Installs the pbi-semantic-model-doc-generator skill for GitHub Copilot CLI and Claude Code.
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$name = 'pbi-semantic-model-doc-generator'

foreach ($agent in '.copilot', '.claude') {
    $src = Join-Path $here "$agent\skills\$name"
    $dst = Join-Path $env:USERPROFILE "$agent\skills\$name"
    if (-not (Test-Path $src)) { Write-Warning "Missing $src — skipped"; continue }
    New-Item -ItemType Directory -Path $dst -Force | Out-Null
    Copy-Item "$src\*" $dst -Recurse -Force
    Write-Host "Installed -> $dst"
}
Write-Host "`nDone. Restart your Copilot CLI / Claude Code session to pick up the skill."
