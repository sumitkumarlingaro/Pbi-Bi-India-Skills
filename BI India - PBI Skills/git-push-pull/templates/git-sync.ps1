<#
.SYNOPSIS
    Pull and/or push a git repository safely, from parameters. Works with any repo.

.DESCRIPTION
    Wraps the pull/stage/commit/push sequence with the checks a beginner usually
    misses: fetch before reporting state, pull before push, stash only when the
    incoming commits actually collide with local edits, and an explicit review of
    the staged list before committing.

    Never force-pushes, never resets, never cleans. Nothing here can discard
    uncommitted work.

.PARAMETER RepoPath
    Absolute path to the local clone. Defaults to the current directory.

.PARAMETER RepoUrl
    HTTPS remote URL. If supplied and the remote differs, you are asked whether to
    update it. Omit to use whatever the remote already points at.

.PARAMETER Remote
    Remote name. Defaults to origin.

.PARAMETER Branch
    Branch to pull from and push to. Defaults to the current branch.

.PARAMETER Mode
    Pull, Push or Sync (pull then push). Defaults to Sync.

.PARAMETER Paths
    What to stage. Pass one or more paths to publish only those, or -A for
    everything you have changed. Defaults to -A.

.PARAMETER Message
    Commit subject. Required for Push and Sync unless there is nothing to commit.

.PARAMETER NewBranch
    Create this branch and push it instead of pushing to Branch. Use for a
    pull-request workflow.

.PARAMETER Force
    Skip the interactive confirmation before committing. Intended for reruns of a
    sequence you have already reviewed.

.EXAMPLE
    # Publish only one folder
    .\git-sync.ps1 -Mode Sync -Paths "BI India - PBI Skills/my-skill" -Message "Add my-skill skill"

.EXAMPLE
    # Publish everything you changed
    .\git-sync.ps1 -Mode Sync -Paths -A -Message "Update several skills"

.EXAMPLE
    # Just get the latest
    .\git-sync.ps1 -Mode Pull

.EXAMPLE
    # Feature branch for a pull request
    .\git-sync.ps1 -Mode Sync -Paths "BI India - PBI Skills/my-skill" -Message "Add my-skill skill" -NewBranch add-my-skill
#>

[CmdletBinding()]
param(
    [string]   $RepoPath = (Get-Location).Path,
    [string]   $RepoUrl,
    [string]   $Remote   = 'origin',
    [string]   $Branch,
    [ValidateSet('Pull', 'Push', 'Sync')]
    [string]   $Mode     = 'Sync',
    [string[]] $Paths    = @('-A'),
    [string]   $Message,
    [string]   $NewBranch,
    [switch]   $Force
)

$ErrorActionPreference = 'Stop'

function Write-Step { param([string] $Text) Write-Host "`n== $Text" -ForegroundColor Cyan }
function Write-Info { param([string] $Text) Write-Host "   $Text" }
function Write-Warn { param([string] $Text) Write-Host "   $Text" -ForegroundColor Yellow }
function Fail       { param([string] $Text) Write-Host "`n$Text" -ForegroundColor Red; exit 1 }

function Confirm-YesNo {
    # Returns $true only on an explicit "y". In a non-interactive shell Read-Host throws,
    # and the safe answer is "no" - never publish something the user could not review.
    param([string] $Prompt)
    try {
        $answer = Read-Host $Prompt
    } catch {
        Write-Warn 'No interactive prompt available, so the safe answer (no) was assumed.'
        Write-Warn 'Re-run this in an interactive PowerShell window to confirm.'
        return $false
    }
    return ($answer -eq 'y' -or $answer -eq 'Y')
}

function Invoke-Git {
    # Runs git and returns its combined output as a string array.
    # git writes progress to stderr, so 2>&1 is required or PowerShell treats it as an error.
    # ErrorActionPreference is relaxed for the call because with 'Stop' PowerShell turns
    # any native stderr line - including git's normal push progress - into a terminating error.
    # The leading comma keeps a single-line result an array, so [0] returns that line
    # rather than its first character.
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try   { $out = & git @args 2>&1 }
    finally { $ErrorActionPreference = $prev }
    return ,@($out | ForEach-Object { $_.ToString() })
}

# ---------------------------------------------------------------- preflight

if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Fail 'git is not installed or not on PATH.' }
if (-not (Test-Path -LiteralPath $RepoPath))              { Fail "Folder not found: $RepoPath" }

Set-Location -LiteralPath $RepoPath

$null = Invoke-Git rev-parse --is-inside-work-tree
if ($LASTEXITCODE -ne 0) { Fail "$RepoPath is not a git repository. Clone it first, or pass -RepoPath." }

Write-Step "Repository: $RepoPath"

# Remote
$currentUrl = (Invoke-Git remote get-url $Remote)[0]
if ($LASTEXITCODE -ne 0) { Fail "Remote '$Remote' is not configured in this repository." }

if ($RepoUrl -and $RepoUrl -ne $currentUrl) {
    Write-Warn "Remote '$Remote' currently points at: $currentUrl"
    Write-Warn "You asked for:                        $RepoUrl"
    if (Confirm-YesNo '   Update the remote to your URL? (y/N)') {
        Invoke-Git remote set-url $Remote $RepoUrl | Out-Null
        $currentUrl = $RepoUrl
        Write-Info 'Remote updated.'
    } else {
        Write-Info 'Keeping the existing remote.'
    }
}
Write-Info "Remote '$Remote' -> $currentUrl"

# Branch
if (-not $Branch) { $Branch = (Invoke-Git rev-parse --abbrev-ref HEAD)[0] }
if ($Branch -eq 'HEAD') { Fail 'You are in detached HEAD state. Check out a branch first.' }
Write-Info "Branch: $Branch"

# Identity - a missing one only breaks at commit time, so check early
if ($Mode -ne 'Pull') {
    $email = (Invoke-Git config user.email)[0]
    if (-not $email) { Fail 'git user.email is not set. Run: git config --global user.email "you@example.com"' }
    $who = (Invoke-Git config user.name)[0]
    Write-Info "Committing as: $who <$email>"
}

# ---------------------------------------------------------------- state

Write-Step 'Checking state'
Invoke-Git fetch $Remote --quiet | Out-Null

$counts = (Invoke-Git rev-list --left-right --count "$Remote/$Branch...HEAD")[0]
if ($LASTEXITCODE -eq 0 -and $counts) {
    $parts   = $counts -split '\s+'
    $behind  = [int]$parts[0]
    $ahead   = [int]$parts[1]
    Write-Info "The remote has $behind commit(s) you don't have."
    Write-Info "You have $ahead commit(s) the remote doesn't have."
} else {
    $behind = 0; $ahead = 0
    Write-Warn "Branch '$Branch' does not exist on '$Remote' yet - it will be created on push."
}

$dirty = Invoke-Git status --short
if ($dirty) {
    Write-Info 'Your uncommitted changes:'
    $dirty | ForEach-Object { Write-Host "     $_" }
} else {
    Write-Info 'No uncommitted changes.'
}

# ---------------------------------------------------------------- pull

if ($Mode -eq 'Pull' -or $Mode -eq 'Sync') {
    Write-Step 'Pulling'
    if ($behind -eq 0) {
        Write-Info 'Already up to date.'
    } else {
        # Stash only if the incoming commits touch files we have edited.
        $incoming = Invoke-Git diff --name-only HEAD "$Remote/$Branch"
        $modified = Invoke-Git ls-files --modified
        $collide  = @($incoming | Where-Object { $modified -contains $_ })

        $stashed = $false
        if ($collide.Count -gt 0) {
            Write-Warn "These files changed both locally and on the remote: $($collide -join ', ')"
            Write-Info 'Parking your changes with git stash -u ...'
            Invoke-Git stash -u | Out-Null
            $stashed = $true
        }

        $pull = Invoke-Git pull $Remote $Branch
        $pull | ForEach-Object { Write-Host "     $_" }
        $pullFailed = ($LASTEXITCODE -ne 0)

        if ($stashed) {
            Write-Info 'Restoring your parked changes ...'
            $pop = Invoke-Git stash pop
            $pop | ForEach-Object { Write-Host "     $_" }
            if ($LASTEXITCODE -ne 0) {
                Fail 'Your changes conflict with the incoming ones. Resolve the marked files, then: git add <file>; git stash drop'
            }
        }

        if ($pullFailed) { Fail 'Pull failed. Resolve the problem above, then run this script again.' }
    }
}

if ($Mode -eq 'Pull') { Write-Step 'Done - pull only, nothing was published.'; exit 0 }

# ---------------------------------------------------------------- branch

if ($NewBranch) {
    Write-Step "Creating branch $NewBranch"
    Invoke-Git checkout -b $NewBranch | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "Could not create branch '$NewBranch'. It may already exist - use: git checkout $NewBranch" }
    $pushTarget = $NewBranch
} else {
    $pushTarget = $Branch
}

# ---------------------------------------------------------------- stage

Write-Step 'Staging'
Write-Info ("Scope: " + ($Paths -join ', '))
Invoke-Git add @Paths | Out-Null
if ($LASTEXITCODE -ne 0) { Fail 'Staging failed. Check the paths you passed with -Paths.' }

$staged = Invoke-Git diff --cached --name-status
if (-not $staged) {
    Write-Info 'Nothing to commit.'
    if ($ahead -gt 0) {
        Write-Info "But you have $ahead unpushed commit(s) - pushing those."
    } else {
        Write-Step 'Done - nothing to publish.'
        exit 0
    }
} else {
    Write-Info 'Staged for commit:'
    $staged | ForEach-Object { Write-Host "     $_" }

    $deletions = @($staged | Where-Object { $_ -match '^D' })
    if ($deletions.Count -gt 0) {
        Write-Warn "This commit DELETES $($deletions.Count) file(s):"
        $deletions | ForEach-Object { Write-Host "     $_" -ForegroundColor Yellow }
    }

    # Cheap secret screen - stop rather than publish a credential
    $suspect = @($staged | Where-Object { $_ -match '\.env$|secrets?\.|credentials?\.|\.pem$|\.pfx$|id_rsa' })
    if ($suspect.Count -gt 0) {
        Write-Warn 'These staged files look like they may hold credentials:'
        $suspect | ForEach-Object { Write-Host "     $_" -ForegroundColor Yellow }
        if (-not (Confirm-YesNo '   Publish them anyway? (y/N)')) { Fail 'Stopped. Unstage them with: git reset <file>' }
    }

    if (-not $Message) { Fail 'There is something to commit but no -Message was supplied.' }

    if (-not $Force) {
        if (-not (Confirm-YesNo "`n   Commit and push the above to '$pushTarget'? (y/N)")) {
            Fail 'Stopped. Your changes are still staged; unstage with: git reset'
        }
    }

    Write-Step 'Committing'
    $msgFile = Join-Path $env:TEMP 'git-sync-commit-msg.txt'
    # UTF8 without BOM - a BOM shows up as a stray character in the commit subject
    [System.IO.File]::WriteAllText($msgFile, $Message, (New-Object System.Text.UTF8Encoding($false)))
    Invoke-Git commit -F $msgFile | ForEach-Object { Write-Host "     $_" }
    Remove-Item $msgFile -ErrorAction SilentlyContinue
    if ($LASTEXITCODE -ne 0) { Fail 'Commit failed.' }
}

# ---------------------------------------------------------------- push

Write-Step "Pushing to $Remote/$pushTarget"
if ($NewBranch) { $push = Invoke-Git push -u $Remote $pushTarget }
else            { $push = Invoke-Git push $Remote $pushTarget }
$push | ForEach-Object { Write-Host "     $_" }

if ($LASTEXITCODE -ne 0) {
    if ($push -match '401|Authentication failed') {
        Fail 'Authentication failed. Run: gh auth login   then: gh auth setup-git   (this writes to your global git config)'
    }
    if ($push -match 'rejected|non-fast-forward') {
        Fail 'Rejected because the remote moved on. Run this script again with -Mode Sync to pull first.'
    }
    Fail 'Push failed - see the message above.'
}

# ---------------------------------------------------------------- verify

Write-Step 'Verifying'
Invoke-Git fetch $Remote --quiet | Out-Null
$final = (Invoke-Git status -sb)[0]
Write-Info $final
if ($final -match 'ahead|behind') { Write-Warn 'Branch is still not level with the remote - check the message above.' }
else                              { Write-Host "`nDone. Everything published." -ForegroundColor Green }

if ($NewBranch) {
    Write-Info "Open a pull request with:  gh pr create --fill --base $Branch"
}
