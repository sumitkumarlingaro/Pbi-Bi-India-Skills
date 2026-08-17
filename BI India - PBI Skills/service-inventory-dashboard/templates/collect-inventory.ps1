<#
.SYNOPSIS
    Collects a Power BI Service inventory for the signed-in user into inventory.json.

.DESCRIPTION
    Reads everything a NON-ADMIN user can see: workspaces, reports, semantic
    models, dashboards, dataflows and installed apps. Optionally measures
    semantic model size over XMLA, which only works on capacity-backed
    (Premium / PPU / Fabric) workspaces - everywhere else the size is reported
    as unavailable with the reason, never estimated.

    Requires no Azure AD app registration and no admin rights. Authentication
    uses the MicrosoftPowerBIMgmt module (a Microsoft first-party app) and
    falls back to an Azure CLI token.

.EXAMPLE
    .\collect-inventory.ps1 -OutFile inventory.json

.EXAMPLE
    .\collect-inventory.ps1 -OutFile inventory.json -IncludeSize -IncludeMyWorkspace
#>
[CmdletBinding()]
param(
    [string]$OutFile = "inventory.json",
    [switch]$IncludeSize,
    [switch]$IncludeMyWorkspace,
    [int]$MaxWorkspaces = 0,
    [string[]]$WorkspaceFilter = @(),
    [switch]$DeviceCode
)

$ErrorActionPreference = "Stop"
$script:Errors = @()

function Write-Step($msg) { Write-Host "  $msg" -ForegroundColor Cyan }
function Write-Warn($msg) {
    Write-Host "  ! $msg" -ForegroundColor Yellow
    $script:Errors += $msg
}

# ---------------------------------------------------------------- auth

function Get-AzToken {
    param([switch]$Interactive)
    $az = Get-Command az -ErrorAction SilentlyContinue
    if (-not $az) { return $null }
    if ($Interactive) {
        Write-Step "Starting device-code sign-in - follow the instructions printed below."
        az login --use-device-code --allow-no-subscriptions --only-show-errors | Out-Null
    }
    $raw = az account get-access-token --resource https://analysis.windows.net/powerbi/api -o json 2>$null
    if (-not $raw) { return $null }
    try { return ($raw | ConvertFrom-Json).accessToken } catch { return $null }
}

function Connect-Pbi {
    <# Returns an access token for https://analysis.windows.net/powerbi/api.
       The same audience serves both the REST API and the XMLA endpoint.

       Four routes, cheapest first. Interactive browser sign-in is tried before
       device code, but it CANNOT work from a non-interactive host (scheduled
       task, CI, an agent shell), which is exactly when device code saves the
       run - so the fall-through matters. #>

    # 1. an existing Power BI session
    if (Get-Module -ListAvailable -Name MicrosoftPowerBIMgmt.Profile) {
        Import-Module MicrosoftPowerBIMgmt.Profile -ErrorAction SilentlyContinue
        try {
            $t = Get-PowerBIAccessToken -ErrorAction Stop
            Write-Step "Reusing existing Power BI session."
            $script:TokenSource = "module"
            return ($t["Authorization"] -replace '^Bearer\s+', '')
        } catch { }
    }

    # 2. an existing Azure CLI session.
    #    Skipped when -IncludeSize is set: the Azure CLI application is not an
    #    authorised client of the XMLA endpoint, so its token opens the REST API
    #    but is rejected 401 by XMLA. Verified in-tenant.
    if (-not $DeviceCode -and -not $IncludeSize) {
        $t = Get-AzToken
        if ($t) {
            Write-Step "Using the existing Azure CLI session."
            $script:TokenSource = "az"
            return $t
        }
    }

    # 3. interactive browser sign-in through the module (first-party app, no
    #    app registration required) - only possible with a real desktop session.
    #    This is the ONLY route that yields an XMLA-capable token.
    if (-not $DeviceCode -and (Get-Module -ListAvailable -Name MicrosoftPowerBIMgmt.Profile)) {
        try {
            Write-Step "Signing in to Power BI (a browser window will open)..."
            Connect-PowerBIServiceAccount -ErrorAction Stop -WarningAction SilentlyContinue 3>$null 4>$null | Out-Null
            $t = Get-PowerBIAccessToken -ErrorAction Stop
            $script:TokenSource = "module"
            return ($t["Authorization"] -replace '^Bearer\s+', '')
        } catch {
            Write-Step "Browser sign-in unavailable here - switching to device code."
        }
    }

    # 3b. device code through the module - still an XMLA-capable token, and it
    #     works from a headless shell.
    if (Get-Module -ListAvailable -Name MicrosoftPowerBIMgmt.Profile) {
        try {
            Write-Step "Starting Power BI device-code sign-in - follow the instructions below."
            Connect-PowerBIServiceAccount -DeviceCode -ErrorAction Stop -WarningAction SilentlyContinue 4>$null | Out-Null
            $t = Get-PowerBIAccessToken -ErrorAction Stop
            $script:TokenSource = "module"
            return ($t["Authorization"] -replace '^Bearer\s+', '')
        } catch {
            Write-Step "Power BI device-code sign-in failed - falling back to the Azure CLI."
        }
    }

    # 4. Azure CLI device code. REST only - XMLA sizes will report as
    #    unavailable, because this application is not authorised for XMLA.
    $t = Get-AzToken -Interactive
    if ($t) { $script:TokenSource = "az"; return $t }

    throw @"
Could not obtain a Power BI token. Try one of:
  Install-Module MicrosoftPowerBIMgmt -Scope CurrentUser   (no admin needed), then re-run
  az login --use-device-code                                then re-run
If your tenant blocks the Azure CLI application from requesting Power BI tokens,
use the MicrosoftPowerBIMgmt route - it uses a Microsoft first-party app.
"@
}

function Invoke-Pbi {
    <# GET a relative Power BI REST path, with 429 back-off. Returns $null on
       an expected permission failure rather than throwing, so one inaccessible
       workspace never aborts the whole run. #>
    param([string]$Path, [switch]$Quiet)

    $url = "https://api.powerbi.com/v1.0/myorg/$Path"
    for ($attempt = 1; $attempt -le 5; $attempt++) {
        try {
            $r = Invoke-WebRequest -Uri $url -Headers @{ Authorization = "Bearer $script:Token" } `
                                   -UseBasicParsing -TimeoutSec 100
            return ($r.Content | ConvertFrom-Json)
        } catch {
            $code = $null
            if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode }
            if ($code -eq 429) {
                $wait = 10 * $attempt
                Write-Step "Throttled (429) - waiting $wait s..."
                Start-Sleep -Seconds $wait
                continue
            }
            if ($code -eq 401) { throw "Token rejected (401). Re-run to sign in again." }
            if (-not $Quiet) { Write-Warn "$Path -> HTTP $code" }
            return $null
        }
    }
    Write-Warn "$Path -> still throttled after 5 attempts"
    return $null
}

# ---------------------------------------------------------------- xmla size

function Initialize-Adomd {
    $script:AdomdLoaded = $false
    $roots = @("C:\Program Files\Microsoft.NET\ADOMD.NET",
               "C:\Program Files (x86)\Microsoft.NET\ADOMD.NET")
    foreach ($r in $roots) {
        if (-not (Test-Path $r)) { continue }
        $dll = Get-ChildItem $r -Recurse -Filter "Microsoft.AnalysisServices.AdomdClient.dll" -ErrorAction SilentlyContinue |
               Sort-Object FullName -Descending | Select-Object -First 1
        if ($dll) {
            try {
                Add-Type -Path $dll.FullName -ErrorAction Stop
                $script:AdomdLoaded = $true
                Write-Step "ADOMD client loaded: $($dll.FullName)"
                return
            } catch { }
        }
    }
    Write-Warn "ADOMD client library not found - model sizes will be reported as unavailable. It ships with SSMS, Excel or the standalone client libraries."
}

function Get-ModelSize {
    <# Sums the VertiPaq footprint of a model over XMLA:
         DISCOVER_STORAGE_TABLE_COLUMN_SEGMENTS.USED_SIZE   data segments,
                                                            plus hierarchy (H$)
                                                            and relationship (R$)
                                                            structures
         DISCOVER_STORAGE_TABLE_COLUMNS.DICTIONARY_SIZE     value dictionaries
         DISCOVER_STORAGE_TABLE_COLUMNS.STRING_INDEX_SIZE   string indexes
       This is the VertiPaq Analyzer definition of model size.

       Capacity-backed workspaces only - shared (Pro) capacity has no XMLA
       endpoint. Requires a token from the Power BI first-party application;
       an Azure CLI token is rejected with 401. #>
    param([string]$WorkspaceName, [string]$DatasetName)

    if (-not $script:AdomdLoaded) { return @{ bytes = $null; note = "ADOMD client library not installed" } }
    if ($script:TokenSource -ne "module") {
        return @{ bytes = $null; note = "Signed in with the Azure CLI, whose token the XMLA endpoint rejects. Install MicrosoftPowerBIMgmt and re-run for sizes." }
    }

    $ws = [System.Uri]::EscapeDataString($WorkspaceName)
    $cs = "Provider=MSOLAP;Data Source=powerbi://api.powerbi.com/v1.0/myorg/$ws;" +
          "Initial Catalog=$DatasetName;Password=$script:Token;"
    $conn = New-Object Microsoft.AnalysisServices.AdomdClient.AdomdConnection $cs
    try {
        $conn.Open()

        [long]$total = 0
        $perTable = @{}

        $cmd = $conn.CreateCommand()
        $cmd.CommandTimeout = 120
        $cmd.CommandText = 'SELECT DIMENSION_NAME, USED_SIZE FROM $SYSTEM.DISCOVER_STORAGE_TABLE_COLUMN_SEGMENTS'
        $rdr = $cmd.ExecuteReader()
        while ($rdr.Read()) {
            $t = [string]$rdr[0]
            $u = 0
            if ($rdr[1] -ne [DBNull]::Value) { $u = [long]$rdr[1] }
            $total += $u
            if ($perTable.ContainsKey($t)) { $perTable[$t] = $perTable[$t] + $u } else { $perTable[$t] = $u }
        }
        $rdr.Close()

        $cmd2 = $conn.CreateCommand()
        $cmd2.CommandTimeout = 120
        $cmd2.CommandText = 'SELECT DIMENSION_NAME, DICTIONARY_SIZE, STRING_INDEX_SIZE FROM $SYSTEM.DISCOVER_STORAGE_TABLE_COLUMNS'
        $rdr2 = $cmd2.ExecuteReader()
        while ($rdr2.Read()) {
            $t = [string]$rdr2[0]
            $u = 0
            if ($rdr2[1] -ne [DBNull]::Value) { $u += [long]$rdr2[1] }
            if ($rdr2[2] -ne [DBNull]::Value) { $u += [long]$rdr2[2] }
            $total += $u
            if ($perTable.ContainsKey($t)) { $perTable[$t] = $perTable[$t] + $u } else { $perTable[$t] = $u }
        }
        $rdr2.Close()

        $top = @($perTable.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5 |
                 ForEach-Object { [ordered]@{ table = $_.Key; bytes = $_.Value } })
        return @{ bytes = $total; note = $null; topTables = $top }
    } catch {
        $m = $_.Exception.Message
        $inner = $_.Exception
        while ($inner.InnerException) { $inner = $inner.InnerException; $m = $inner.Message }
        if ($m -match "401|Unauthorized")            { $m = "XMLA rejected the token (401). Sign in with MicrosoftPowerBIMgmt rather than the Azure CLI." }
        elseif ($m -match "Build permission|403")    { $m = "No Build permission on this model" }
        elseif ($m -match "does not exist, or you do not have permissions") { $m = "Not exposed over XMLA (system or usage-metrics model), or no Build permission" }
        elseif ($m -match "not supported|no XMLA|XMLA") { $m = "XMLA endpoint unavailable for this model" }
        elseif ($m -match "was not found|cannot be found") { $m = "Model not reachable over XMLA (renamed or not yet loaded)" }
        $m = ($m -replace '</?oii>', '')
        $m = ($m -split "`n")[0].Trim()
        if ($m.Length -gt 160) { $m = $m.Substring(0, 160) }
        return @{ bytes = $null; note = $m }
    } finally {
        if ($conn -and $conn.State -eq "Open") { $conn.Close() }
    }
}

# ---------------------------------------------------------------- collect

Write-Host "Power BI inventory" -ForegroundColor Green
$script:Token = Connect-Pbi

$whoami = ""
$tenantId = ""
try {
    $payload = ($script:Token -split '\.')[1]
    switch ($payload.Length % 4) { 2 { $payload = $payload + "==" } 3 { $payload = $payload + "=" } }
    $claims = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($payload.Replace('-', '+').Replace('_', '/'))) | ConvertFrom-Json
    $whoami = $claims.upn
    if (-not $whoami) { $whoami = $claims.unique_name }
    $tenantId = $claims.tid
} catch { }
Write-Step "Signed in as $whoami"

if ($IncludeSize) { Initialize-Adomd }

Write-Step "Reading workspaces..."
$groups = @()
$g = Invoke-Pbi "groups?`$top=5000"
if ($g) { $groups = @($g.value) }
Write-Step "$($groups.Count) workspace(s) accessible."

if ($WorkspaceFilter.Count -gt 0) {
    $groups = @($groups | Where-Object { $n = $_.name; @($WorkspaceFilter | Where-Object { $n -like $_ }).Count -gt 0 })
    Write-Step "$($groups.Count) after name filter."
}
if ($MaxWorkspaces -gt 0 -and $groups.Count -gt $MaxWorkspaces) {
    $groups = @($groups | Select-Object -First $MaxWorkspaces)
    Write-Step "Limited to first $MaxWorkspaces."
}

$workspaces = New-Object System.Collections.ArrayList
$i = 0
foreach ($grp in $groups) {
    $i++
    Write-Progress -Activity "Inventorying workspaces" -Status "$($grp.name) ($i of $($groups.Count))" `
                   -PercentComplete ([int](100 * $i / [Math]::Max($groups.Count, 1)))

    $gid = $grp.id
    $reports = @(); $datasets = @(); $dashboards = @(); $dataflows = @()
    $r = Invoke-Pbi "groups/$gid/reports";           if ($r) { $reports    = @($r.value) }
    $d = Invoke-Pbi "groups/$gid/datasets";          if ($d) { $datasets   = @($d.value) }
    $b = Invoke-Pbi "groups/$gid/dashboards" -Quiet; if ($b) { $dashboards = @($b.value) }
    $f = Invoke-Pbi "groups/$gid/dataflows"  -Quiet; if ($f) { $dataflows  = @($f.value) }

    $dsOut = New-Object System.Collections.ArrayList
    foreach ($ds in $datasets) {
        $size = $null
        $note = "Not measured"
        if ($IncludeSize) {
            if ($grp.isOnDedicatedCapacity -eq $true) {
                $res = Get-ModelSize -WorkspaceName $grp.name -DatasetName $ds.name
                $size = $res.bytes
                $note = $res.note
            } else {
                # The honest branch: shared capacity has no XMLA endpoint and no
                # REST endpoint returns a size. Say so, never estimate.
                $note = "Shared (Pro) capacity - no XMLA endpoint, size not obtainable"
            }
        }
        [void]$dsOut.Add([ordered]@{
            id                = $ds.id
            name              = $ds.name
            configuredBy      = $ds.configuredBy
            isRefreshable     = $ds.isRefreshable
            targetStorageMode = $ds.targetStorageMode
            webUrl            = $ds.webUrl
            sizeBytes         = $size
            sizeNote          = $note
            reportCount       = @($reports | Where-Object { $_.datasetId -eq $ds.id }).Count
        })
    }

    [void]$workspaces.Add([ordered]@{
        id                    = $gid
        name                  = $grp.name
        type                  = $grp.type
        isReadOnly            = $grp.isReadOnly
        isOnDedicatedCapacity = $grp.isOnDedicatedCapacity
        capacityId            = $grp.capacityId
        url                   = "https://app.powerbi.com/groups/$gid"
        reports = @($reports | ForEach-Object {
            [ordered]@{ id = $_.id; name = $_.name; reportType = $_.reportType
                        datasetId = $_.datasetId; webUrl = $_.webUrl } })
        datasets = @($dsOut)
        dashboards = @($dashboards | ForEach-Object {
            [ordered]@{ id = $_.id; name = $_.displayName; webUrl = $_.webUrl } })
        dataflows = @($dataflows | ForEach-Object {
            [ordered]@{ id = $_.objectId; name = $_.name
                        webUrl = "https://app.powerbi.com/groups/$gid/dataflows/$($_.objectId)" } })
    })
}
Write-Progress -Activity "Inventorying workspaces" -Completed

# ---- apps. The API returns ONLY installed apps and carries no workspaceId, so
#      the owning workspace is derived by joining originalReportId back to the
#      report ids collected above.
Write-Step "Reading apps..."
$appsOut = New-Object System.Collections.ArrayList
$a = Invoke-Pbi "apps"
if ($a) {
    $reportIndex = @{}
    foreach ($w in $workspaces) {
        foreach ($rep in $w.reports) { $reportIndex[$rep.id] = @{ id = $w.id; name = $w.name } }
    }
    foreach ($app in $a.value) {
        $wsId = $null; $wsName = $null; $rc = 0
        $ar = Invoke-Pbi "apps/$($app.id)/reports" -Quiet
        if ($ar) {
            $rc = @($ar.value).Count
            foreach ($rep in $ar.value) {
                if ($rep.originalReportId -and $reportIndex.ContainsKey($rep.originalReportId)) {
                    $wsId = $reportIndex[$rep.originalReportId].id
                    $wsName = $reportIndex[$rep.originalReportId].name
                    break
                }
            }
        }
        [void]$appsOut.Add([ordered]@{
            id            = $app.id
            name          = $app.name
            description   = $app.description
            publishedBy   = $app.publishedBy
            lastUpdate    = $app.lastUpdate
            reportCount   = $rc
            workspaceId   = $wsId
            workspaceName = $wsName
            url           = "https://app.powerbi.com/Redirect?action=OpenApp&appId=$($app.id)"
        })
    }
}
Write-Step "$($appsOut.Count) installed app(s)."

if ($IncludeMyWorkspace) {
    Write-Step "Reading My workspace..."
    $mr = Invoke-Pbi "reports" -Quiet
    $md = Invoke-Pbi "datasets" -Quiet
    if ($mr -or $md) {
        $myReports = @()
        if ($mr) {
            $myReports = @($mr.value | ForEach-Object {
                [ordered]@{ id = $_.id; name = $_.name; reportType = $_.reportType
                            datasetId = $_.datasetId; webUrl = $_.webUrl } })
        }
        $myDatasets = @()
        if ($md) {
            $myDatasets = @($md.value | ForEach-Object {
                [ordered]@{ id = $_.id; name = $_.name; configuredBy = $_.configuredBy
                            isRefreshable = $_.isRefreshable; targetStorageMode = $_.targetStorageMode
                            webUrl = $_.webUrl; sizeBytes = $null
                            sizeNote = "Personal workspace - size not obtainable"; reportCount = 0 } })
        }
        [void]$workspaces.Add([ordered]@{
            id = "me"; name = "My workspace"; type = "PersonalGroup"
            isReadOnly = $false; isOnDedicatedCapacity = $false; capacityId = $null
            url = "https://app.powerbi.com/groups/me"
            reports = $myReports; datasets = $myDatasets
            dashboards = @(); dataflows = @()
        })
    }
}

$inventory = [ordered]@{
    generatedAt   = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    user          = $whoami
    tenantId      = $tenantId
    sizeCollected = [bool]$IncludeSize
    workspaces    = @($workspaces)
    apps          = @($appsOut)
    errors        = @($script:Errors)
}

$json = $inventory | ConvertTo-Json -Depth 12
$full = $OutFile
if (-not [System.IO.Path]::IsPathRooted($full)) { $full = Join-Path (Get-Location).Path $OutFile }
[System.IO.File]::WriteAllText($full, $json, (New-Object System.Text.UTF8Encoding($false)))

$nr = (@($workspaces) | ForEach-Object { @($_.reports).Count }  | Measure-Object -Sum).Sum
$nd = (@($workspaces) | ForEach-Object { @($_.datasets).Count } | Measure-Object -Sum).Sum
Write-Host ""
Write-Host "Wrote $full" -ForegroundColor Green
Write-Host "  workspaces $($workspaces.Count)   reports $nr   models $nd   apps $($appsOut.Count)"
if ($script:Errors.Count) { Write-Host "  $($script:Errors.Count) warning(s)" -ForegroundColor Yellow }
