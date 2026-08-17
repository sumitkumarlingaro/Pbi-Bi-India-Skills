<#
.SYNOPSIS
    Renders inventory.json into a single self-contained HTML dashboard.

.DESCRIPTION
    Injects the inventory JSON into dashboard-template.html. The output has no
    external CSS, JS or fonts, so it opens offline, from a file share, or from
    a locked-down browser, and can be emailed as one file.

.EXAMPLE
    .\build-dashboard.ps1 -InFile inventory.json -OutFile pbi-inventory.html -Open
#>
[CmdletBinding()]
param(
    [string]$InFile   = "inventory.json",
    [string]$OutFile  = "pbi-inventory.html",
    [string]$Template = "",
    [string]$Title    = "Power BI Service inventory",
    [string]$Accent      = "#0E9594",
    [string]$AccentDark  = "#1F3A5F",
    [switch]$Open
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Web

if (-not $Template) { $Template = Join-Path $PSScriptRoot "dashboard-template.html" }
if (-not (Test-Path $Template)) { throw "Template not found: $Template" }
if (-not (Test-Path $InFile))   { throw "Inventory not found: $InFile - run collect-inventory.ps1 first." }

$json = [System.IO.File]::ReadAllText((Resolve-Path $InFile))
try { $inv = $json | ConvertFrom-Json } catch { throw "$InFile is not valid JSON." }

# </script> inside the payload would close the host script tag early. Nothing
# else needs escaping because the JSON lives in a type="application/json" block.
$safe = $json -replace '</script>', '<\/script>'

$html = [System.IO.File]::ReadAllText((Resolve-Path $Template))
$html = $html.Replace('<DASHBOARD_TITLE>', [System.Web.HttpUtility]::HtmlEncode($Title))
$html = $html.Replace('<USER_NAME>',   [System.Web.HttpUtility]::HtmlEncode([string]$inv.user))
$html = $html.Replace('<GENERATED_AT>',[System.Web.HttpUtility]::HtmlEncode([string]$inv.generatedAt))
$html = $html.Replace('<ACCENT_DARK>', $AccentDark)
$html = $html.Replace('<ACCENT>',      $Accent)
$html = $html.Replace('<INVENTORY_JSON>', $safe)

$full = $OutFile
if (-not [System.IO.Path]::IsPathRooted($full)) { $full = Join-Path (Get-Location).Path $OutFile }
[System.IO.File]::WriteAllText($full, $html, (New-Object System.Text.UTF8Encoding($false)))

$ws = @($inv.workspaces).Count
$rp = (@($inv.workspaces) | ForEach-Object { @($_.reports).Count }  | Measure-Object -Sum).Sum
$md = (@($inv.workspaces) | ForEach-Object { @($_.datasets).Count } | Measure-Object -Sum).Sum
Write-Host "Wrote $full" -ForegroundColor Green
Write-Host "  $ws workspace(s), $rp report(s), $md model(s), $(@($inv.apps).Count) app(s)"
if ($Open) { Start-Process $full }
