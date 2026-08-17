<#
.SYNOPSIS
    Prepares a Power BI Desktop-compatible Python environment for Python visuals.

.DESCRIPTION
    Power BI Desktop is extremely fussy about which Python interpreter it will launch.
    When it does not like one, the visual fails with the generic and undiagnosable
    message:

        "The Python process ended unexpectedly, so the visual can't be displayed."

    There is no traceback behind "See details", because the interpreter dies at
    startup before any script runs. The two causes this script exists to prevent:

      1. Python 3.12 or newer. Desktop tops out at 3.11.
      2. Microsoft Store Python. Its python.exe under WindowsApps is an app-execution
         alias Desktop cannot launch. A venv built from Store Python fails too, because
         it still loads pythonXX.dll out of the ACL-restricted WindowsApps package,
         which kills the child process Desktop spawns.

    This script finds an interpreter Desktop can actually use, or installs one. The
    installer path is the python.org EMBEDDABLE ZIP, deliberately chosen because it
    needs no administrator rights, no UAC prompt, no MSI and no Microsoft Store.

    Library versions are pinned to the exact stack the Power BI Service ships, so a
    report behaves identically in Desktop and in the Service via a gateway. Do not
    let pip resolve these freely: it pulls numpy 2.x, which is binary-incompatible
    with statsmodels 0.14.2.

    The script is idempotent and safe to re-run. If a suitable environment already
    exists it verifies it and exits without downloading anything.

.PARAMETER InstallDir
    Where to place the embeddable interpreter if one must be installed.

.PARAMETER Force
    Reinstall even if a suitable interpreter is already present.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File setup-python.ps1
#>

[CmdletBinding()]
param(
    [string] $InstallDir = "$env:USERPROFILE\pbi-python311",
    [switch] $Force
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0

# Pinned to the Power BI Service stack. Keep these in lockstep.
$PyVersion = '3.11.9'
$Packages  = @(
    'numpy==1.26.4'
    'scipy==1.13.1'
    'pandas==2.2.2'
    'matplotlib==3.8.4'
    'statsmodels==0.14.2'
)
$ImportNames = @('numpy', 'scipy', 'pandas', 'matplotlib', 'statsmodels')

function Write-Step { param([string]$Message) Write-Host "`n==> $Message" -ForegroundColor Cyan }
function Write-Ok   { param([string]$Message) Write-Host "    OK  $Message" -ForegroundColor Green }
function Write-Warn { param([string]$Message) Write-Host "    --  $Message" -ForegroundColor Yellow }

# Returns $null when the interpreter is unusable, otherwise a result object.
function Test-Interpreter {
    param([string] $Exe)

    if ([string]::IsNullOrWhiteSpace($Exe) -or -not (Test-Path -LiteralPath $Exe)) { return $null }

    $resolved = (Resolve-Path -LiteralPath $Exe).Path

    # Store Python and its app-execution aliases are fatal, so reject them up front.
    if ($resolved -match '(?i)\\WindowsApps\\') {
        Write-Warn "$resolved is Microsoft Store Python (WindowsApps) - Desktop cannot launch it."
        return $null
    }

    # A venv inherits the fatal WindowsApps dependency from its base interpreter,
    # so follow pyvenv.cfg back to the base and reject it too.
    $cfg = Join-Path (Split-Path -Parent $resolved) 'pyvenv.cfg'
    if (-not (Test-Path -LiteralPath $cfg)) {
        $cfg = Join-Path (Split-Path -Parent (Split-Path -Parent $resolved)) 'pyvenv.cfg'
    }
    if (Test-Path -LiteralPath $cfg) {
        if ((Get-Content -LiteralPath $cfg -Raw) -match '(?i)WindowsApps') {
            Write-Warn "$resolved is a venv based on Microsoft Store Python - Desktop cannot launch it."
            return $null
        }
    }

    # Ask the interpreter itself; never infer the version from the path.
    # No quotes in this probe: PowerShell strips embedded double quotes when it
    # passes arguments to a native executable, which would corrupt the script.
    $probe = 'import sys;print(sys.version_info[0]);print(sys.version_info[1]);print(sys.version_info[2]);print(sys.maxsize>2**32)'
    $out = & $resolved -c $probe 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Warn "$resolved did not run: $out"
        return $null
    }

    $ver = [version]("{0}.{1}.{2}" -f $out[0], $out[1], $out[2])
    $is64 = ([string]$out[3]).Trim() -eq 'True'

    if (-not $is64) {
        Write-Warn "$resolved is 32-bit; 64-bit Desktop needs a 64-bit interpreter."
        return $null
    }
    if ($ver -ge [version]'3.12') {
        Write-Warn "$resolved is Python $ver - Desktop does not support 3.12 or newer."
        return $null
    }
    if ($ver -lt [version]'3.8') {
        Write-Warn "$resolved is Python $ver - too old for the pinned library stack."
        return $null
    }

    $missing = @()
    foreach ($mod in $ImportNames) {
        & $resolved -c "import $mod" 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { $missing += $mod }
    }

    return [pscustomobject]@{
        Exe     = $resolved
        Home    = Split-Path -Parent $resolved
        Version = $ver
        Missing = $missing
    }
}

function Get-CandidateInterpreters {
    $candidates = New-Object System.Collections.Generic.List[string]
    $candidates.Add((Join-Path $InstallDir 'python.exe'))

    # A previously installed embeddable build, wherever the user put it.
    Get-ChildItem -Path $env:USERPROFILE -Filter 'python.exe' -Depth 2 -ErrorAction SilentlyContinue |
        ForEach-Object { $candidates.Add($_.FullName) }

    # Anything already on PATH.
    Get-Command python.exe -All -ErrorAction SilentlyContinue |
        ForEach-Object { $candidates.Add($_.Source) }

    # Standard python.org install locations.
    foreach ($root in @($env:LOCALAPPDATA, $env:ProgramFiles, ${env:ProgramFiles(x86)})) {
        if ([string]::IsNullOrWhiteSpace($root)) { continue }
        foreach ($sub in @('Programs\Python', 'Python')) {
            $base = Join-Path $root $sub
            if (Test-Path -LiteralPath $base) {
                Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue |
                    ForEach-Object { $candidates.Add((Join-Path $_.FullName 'python.exe')) }
            }
        }
    }

    $candidates | Where-Object { $_ } | Select-Object -Unique
}

function Install-EmbeddablePython {
    Write-Step "Installing Python $PyVersion (embeddable) to $InstallDir"
    Write-Host "    No administrator rights required - this is a plain zip, not an installer."

    $zipUrl = "https://www.python.org/ftp/python/$PyVersion/python-$PyVersion-embed-amd64.zip"
    $zip    = Join-Path $env:TEMP "python-$PyVersion-embed-amd64.zip"

    try {
        if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
        # curl.exe ships with Windows 10+ and copes with corporate proxies better
        # than Invoke-WebRequest's defaults; fall back if it is unavailable.
        if (Get-Command curl.exe -ErrorAction SilentlyContinue) {
            & curl.exe -sSL --fail -o $zip $zipUrl
            if ($LASTEXITCODE -ne 0) { throw "curl.exe exited with $LASTEXITCODE" }
        }
        else {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            Invoke-WebRequest -Uri $zipUrl -OutFile $zip -UseBasicParsing
        }
    }
    catch {
        throw @"
Could not download Python from python.org. $($_.Exception.Message)

If this machine is behind a proxy or has no internet access, install manually:
  1. On any machine with internet, download $zipUrl
  2. Copy the zip to this machine and extract it to $InstallDir
  3. Re-run this script - it will detect the interpreter and only install packages.
"@
    }

    if (Test-Path -LiteralPath $InstallDir) { Remove-Item -LiteralPath $InstallDir -Recurse -Force }
    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null

    # Expand-Archive exists on PowerShell 5+; fall back to the shell COM object.
    if (Get-Command Expand-Archive -ErrorAction SilentlyContinue) {
        Expand-Archive -LiteralPath $zip -DestinationPath $InstallDir -Force
    }
    else {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, $InstallDir)
    }
    Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue
    Write-Ok "Extracted to $InstallDir"

    # The embeddable build ships with site-packages disabled, so pip installs would
    # be invisible. Uncommenting "import site" in pythonXX._pth turns it back on.
    $pth = Get-ChildItem -LiteralPath $InstallDir -Filter 'python*._pth' | Select-Object -First 1
    if (-not $pth) { throw "python*._pth not found in $InstallDir - the zip layout was unexpected." }

    $text = Get-Content -LiteralPath $pth.FullName -Raw
    $text = $text -replace '(?m)^\s*#\s*import\s+site\s*$', 'import site'
    if ($text -notmatch '(?m)^\s*import\s+site\s*$') { $text = $text.TrimEnd() + "`r`nimport site`r`n" }
    [IO.File]::WriteAllText($pth.FullName, $text, (New-Object Text.UTF8Encoding($false)))
    Write-Ok "Enabled site-packages in $($pth.Name)"

    $exe = Join-Path $InstallDir 'python.exe'

    Write-Step 'Bootstrapping pip'
    $getPip = Join-Path $env:TEMP 'get-pip.py'
    if (Get-Command curl.exe -ErrorAction SilentlyContinue) {
        & curl.exe -sSL --fail -o $getPip 'https://bootstrap.pypa.io/pip/get-pip.py'
        if ($LASTEXITCODE -ne 0) { throw 'Could not download get-pip.py.' }
    }
    else {
        Invoke-WebRequest -Uri 'https://bootstrap.pypa.io/pip/get-pip.py' -OutFile $getPip -UseBasicParsing
    }
    & $exe $getPip --no-warn-script-location --quiet
    if ($LASTEXITCODE -ne 0) { throw 'pip bootstrap failed.' }
    Remove-Item -LiteralPath $getPip -Force -ErrorAction SilentlyContinue
    Write-Ok 'pip installed'

    return $exe
}

function Install-Packages {
    param([string] $Exe)

    Write-Step 'Installing pinned libraries (matches the Power BI Service stack)'
    foreach ($p in $Packages) { Write-Host "      $p" }

    & $Exe -m pip install --no-warn-script-location --quiet @Packages
    if ($LASTEXITCODE -ne 0) {
        throw @"
pip install failed.

Behind a corporate proxy, set these and re-run:
  `$env:HTTP_PROXY  = 'http://user:pass@proxy:port'
  `$env:HTTPS_PROXY = `$env:HTTP_PROXY

Or point pip at an internal index:
  & "$Exe" -m pip install --index-url https://your.internal/simple $($Packages -join ' ')
"@
    }
    Write-Ok 'Libraries installed'
}

# Reproduces what Desktop actually does to a Python visual: forces the Agg backend,
# hands the script a DataFrame, and redirects plt.show() to savefig. If this passes,
# the visual will render.
function Test-Rendering {
    param([string] $Exe)

    Write-Step 'Smoke test (emulating how Desktop runs a Python visual)'

    $py = @'
import sys, os, tempfile, traceback
try:
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    import pandas as pd, numpy as np
    from statsmodels.tsa.exponential_smoothing.ets import ETSModel

    idx = pd.date_range("2018-01-01", periods=24, freq="MS")
    dataset = pd.DataFrame({
        "Month": [d.strftime("%b %Y") for d in idx],
        "Value": 1000 + np.arange(24) * 20 + 200 * np.sin(np.arange(24) / 12 * 2 * np.pi),
    })
    s = dataset.copy()
    s["_d"] = pd.to_datetime(s["Month"], format="%b %Y")
    s = s.sort_values("_d").set_index("_d")["Value"].astype(float)
    s.index = pd.DatetimeIndex(s.index).to_period("M").to_timestamp()
    s.index.freq = "MS"

    fit = ETSModel(s, error="add", trend="add", damped_trend=True,
                   seasonal="add", seasonal_periods=12).fit(disp=False)
    pred = fit.get_prediction(start=len(s), end=len(s) + 5).summary_frame(alpha=0.05)
    assert {"mean", "pi_lower", "pi_upper"} <= set(pred.columns), "prediction intervals missing"

    out = os.path.join(tempfile.gettempdir(), "pbi_python_smoketest.png")
    plt.show = lambda *a, **k: plt.savefig(out, dpi=72)
    fig, ax = plt.subplots(figsize=(6, 2))
    ax.plot(s.index, s.values)
    ax.plot(pred.index, pred["mean"].values, linestyle="--")
    plt.show()

    assert os.path.getsize(out) > 1000, "figure did not render"
    os.remove(out)
    print("SMOKETEST_PASS")
except Exception:
    traceback.print_exc()
    print("SMOKETEST_FAIL")
    sys.exit(1)
'@

    $tmp = Join-Path $env:TEMP 'pbi_python_smoketest.py'
    [IO.File]::WriteAllText($tmp, $py, (New-Object Text.UTF8Encoding($false)))
    try {
        $out = & $Exe $tmp 2>&1
        $code = $LASTEXITCODE
    }
    finally {
        Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    }

    if ($code -ne 0 -or ($out -join "`n") -notmatch 'SMOKETEST_PASS') {
        Write-Host ($out -join "`n") -ForegroundColor Red
        throw 'Smoke test failed - the Python visual would not render. See the error above.'
    }
    Write-Ok 'Forecast pipeline renders correctly'
}

# ---------------------------------------------------------------- main

Write-Host ''
Write-Host '  Power BI Python visual - environment setup' -ForegroundColor White
Write-Host '  ------------------------------------------' -ForegroundColor DarkGray

$chosen = $null

if (-not $Force) {
    Write-Step 'Looking for an interpreter Power BI Desktop can use'
    foreach ($cand in Get-CandidateInterpreters) {
        $result = Test-Interpreter -Exe $cand
        if ($result) {
            Write-Ok "Python $($result.Version) at $($result.Exe)"
            $chosen = $result
            break
        }
    }
}

if (-not $chosen) {
    Write-Warn 'No suitable interpreter found - installing one.'
    $exe = Install-EmbeddablePython
    Install-Packages -Exe $exe
    $chosen = Test-Interpreter -Exe $exe
    if (-not $chosen) { throw "Installation completed but $exe still is not usable." }
}
elseif ($chosen.Missing.Count -gt 0) {
    Write-Warn "Missing libraries: $($chosen.Missing -join ', ')"
    Install-Packages -Exe $chosen.Exe
    $chosen = Test-Interpreter -Exe $chosen.Exe
}

if ($chosen.Missing.Count -gt 0) {
    throw "Libraries still missing after install: $($chosen.Missing -join ', ')"
}

Test-Rendering -Exe $chosen.Exe

Write-Host ''
Write-Host '  ===================================================================' -ForegroundColor Green
Write-Host '   Environment ready.' -ForegroundColor Green
Write-Host '  ===================================================================' -ForegroundColor Green
Write-Host ''
Write-Host '   In Power BI Desktop set:' -ForegroundColor White
Write-Host '     File > Options and settings > Options > Python scripting' -ForegroundColor Gray
Write-Host ''
Write-Host '     Detected Python home directories:' -ForegroundColor Gray
Write-Host "     $($chosen.Home)" -ForegroundColor Yellow
Write-Host ''
Write-Host '   Paste that path exactly. It is the folder CONTAINING python.exe,' -ForegroundColor Gray
Write-Host '   not python.exe itself.' -ForegroundColor Gray
Write-Host ''
Write-Host '   Then restart Power BI Desktop before opening the report.' -ForegroundColor Gray
Write-Host ''
