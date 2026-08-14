# Git Push & Pull Assistant

A workflow skill for anyone who finds git confusing. You answer a few plain-language
questions — which repo, which branch, what you want to publish — and the agent runs
every git command for you, explains what it is doing, and refuses anything
destructive. Works with **any** repository, not just this one.

## What it does

The agent walks you through pulling other people's work and publishing your own,
choosing the right commands based on your answers rather than expecting you to know
them.

- Asks for the repo folder, URL and branch, then verifies each one against the actual repository before running anything.
- Reports your position in plain words — "the remote has 2 commits you don't have; you have 0 they don't."
- Always pulls before pushing, which is what prevents the `Updates were rejected` error.
- Stashes your work only when the incoming changes genuinely collide with it, and restores it afterwards.
- Shows you exactly what is staged and asks for confirmation **before** committing.
- Warns about staged deletions and files that look like credentials.
- Explains any git error it hits and tells you the exact recovery command.

Two publishing routes, chosen in the setup questions:

| Route | What gets published |
|---|---|
| **Scoped push** | Only the folder or file you name. Every other local edit stays uncommitted on your machine. |
| **Full sync** | Pull the latest, then publish everything you changed. |

## When to use it

- You want to share a new skill or file but are not sure of the git commands.
- Your push was rejected and you do not know how to recover.
- You need the latest changes from colleagues before starting work.
- You want to publish one folder without accidentally committing unrelated work in progress.
- You cloned a repo that has since been renamed or restructured.

## Prerequisites

- `git` installed and on `PATH`.
- The target folder is a git repository, or you want to clone one fresh.
- Permission to push to the remote. Read-only access still supports the pull half.
- For the pull-request route: GitHub CLI (`gh`) installed and authenticated, or willingness to open the PR in a browser.
- Windows + PowerShell 5+.

## What it creates

This skill does not modify your project content. It only performs git operations.

| Artifact | Type | Purpose |
|---|---|---|
| Commit on `<BRANCH>` or `<NEW_BRANCH>` | Git commit | Contains exactly the scope you confirmed. |
| Updated remote branch | Git ref | Your work published to `<REPO_URL>`. |
| `git-sync.ps1` | PowerShell script (optional) | Copied into your repo only if you ask for a reusable script. |

## Setup questions

1. What do you want to do — publish (push), get the latest (pull), or both?
2. Which folder is the repository in?
3. What is the repository URL? (skipped and simply confirmed if a remote already exists)
4. Which branch?
5. How much do you want to publish — one folder/file, or everything you changed?
6. What should the commit say?
7. Push straight to the branch, or open a pull request?

The agent asks these one at a time via `ask_user`, presents your real files and
branches as choices, and never assumes an answer.

## How to use

```text
Help me push my new skill to GitHub
I need to pull the latest changes from the repo
My push was rejected, can you fix it
Publish only the BI India - PBI Skills/my-skill folder
```

The agent asks the setup questions, shows you what will be published, waits for your
confirmation, then runs the commands and verifies the result on the remote.

## Optional: the script

`templates\git-sync.ps1` does the same sequence non-interactively. Copy it into any
repo and run it directly:

```powershell
# Publish only one folder
.\git-sync.ps1 -Mode Sync -Paths "BI India - PBI Skills/my-skill" -Message "Add my-skill skill"

# Publish everything you changed
.\git-sync.ps1 -Mode Sync -Paths -A -Message "Update several skills"

# Just get the latest
.\git-sync.ps1 -Mode Pull

# Feature branch for a pull request
.\git-sync.ps1 -Mode Sync -Paths -A -Message "Add my-skill" -NewBranch add-my-skill
```

Parameters: `-RepoPath`, `-RepoUrl`, `-Remote`, `-Branch`, `-Mode` (Pull/Push/Sync),
`-Paths`, `-Message`, `-NewBranch`, `-Force`. Run `Get-Help .\git-sync.ps1 -Full` for
details.

## Files in this folder

| File | Purpose |
|---|---|
| `SKILL.md` | Skill instructions: setup questions, tokens, command reference, procedure, validation and safety rules. |
| `templates\git-sync.ps1` | Reusable, fully parameterised pull/commit/push script. Not tokenised — it takes values as parameters so it stays generic. |

## Notes and limitations

- **Never force-pushes, resets or cleans.** Nothing this skill runs can discard uncommitted work.
- Merge conflicts are surfaced, not resolved. The agent shows you the conflicted files and the recovery commands; you decide the content.
- Credential screening is a filename heuristic (`.env`, `*.pem`, `id_rsa`, `secrets.*`). It is a safety net, not a guarantee — do not rely on it alone.
- `git push` writes to stderr, so PowerShell may show red text even on success. Check for the `<old>..<new>  <branch> -> <branch>` line.
- If `git config user.email` is unset the commit fails; the skill checks this before staging anything.
- Files matched by `.gitignore` are skipped silently even in full-sync mode.
- Unlike the visual skills in this library, this one has no `chart.png` design target — it produces no visual.
