# Skill: Git Push & Pull Assistant (any repository)

## Goal

Let a user who is not comfortable with git publish or retrieve work safely, in any
repository, by answering a few plain-language questions. The user supplies the repo
URL, the branch and what they want to do; the agent runs every git command, explains
each step, refuses destructive operations, and recovers from the usual failures
(behind remote, dirty tree, merge conflicts, expired credentials).

This is a **workflow skill**, not a Power BI visual skill: it has no `chart.png`
design target because it produces no visual. Everything else follows
`SKILLCREATION.md`.

Two publishing routes are supported, and the user picks one in Step 0:

- **Scoped push** — stage and publish only a named folder or file; every other local
  edit stays uncommitted on the user's machine.
- **Full sync** — pull the latest from the remote, then stage and publish everything
  the user has changed.

## Prerequisites (confirm each with the user before applying)

- `git` is installed and on `PATH` (`git --version`).
- The target folder is a git repository (contains `.git`), **or** the user wants to
  clone it fresh — ask which.
- The user can authenticate to the remote over HTTPS. If GitHub CLI is present
  (`gh --version`), `gh auth status` is the fastest way to check.
- The user has push permission on `<REPO_URL>`. Read-only access supports the pull
  half of this skill only.
- For the pull-request route: GitHub CLI installed and authenticated, or the user is
  willing to open the PR in a browser.
- Windows + PowerShell 5+. Chain commands with `;` and gate with `if ($?) { ... }` —
  `&&`, `||` and `?.` are not available.

## Setup questions — ask the user first (Step 0)

Ask with `ask_user`, **one question at a time**, and never assume an answer. Offer the
recommended choice first. Skip a question only when the answer is already unambiguous
from the working directory, and say so out loud when you skip it.

1. **What do you want to do?**
   - `Publish my changes (push)` · `Get the latest changes (pull)` · `Both — pull first, then push`
   - Sets `<MODE>` to `Push`, `Pull` or `Sync`. Recommend `Sync`.
2. **Which folder is the repository in?**
   - Offer the current working directory if it contains `.git`. Sets `<REPO_PATH>`.
   - If it is not a repo, ask whether to clone `<REPO_URL>` into a new folder instead.
3. **What is the repository URL?**
   - Skip if `git remote get-url <REMOTE_NAME>` already returns one; show it and ask
     the user to confirm. Sets `<REPO_URL>`.
4. **Which branch?**
   - Offer the current branch first, then the remote default. Sets `<BRANCH>`.
5. **How much do you want to publish?** *(only when `<MODE>` is `Push` or `Sync`)*
   - `Only one folder or file` → ask which; sets `<SCOPE_PATHS>` to that quoted path.
   - `Everything I have changed` → sets `<SCOPE_PATHS>` to `-A`.
   - Present the actual `git status --short` list so the user chooses from real paths.
6. **What should the commit say?** *(only when `<MODE>` is `Push` or `Sync`)*
   - Offer a generated subject line based on what changed. Sets `<COMMIT_MESSAGE>`.
7. **Push straight to `<BRANCH>`, or open a pull request?**
   - `Straight to <BRANCH>` (simplest, recommended for a personal or small repo) ·
     `New branch + pull request` (safer when several people share the repo).
   - The second sets `<NEW_BRANCH>`; ask for a name, defaulting to a kebab-case
     summary of the change.

## Tokens

| Token | Meaning | Example value |
|---|---|---|
| `<REPO_PATH>` | Absolute path to the local clone | `C:\Users\you\Pbi-Bi-India-Skills` |
| `<REPO_URL>` | HTTPS remote URL | `https://github.com/sumitkumarlingaro/Pbi-Bi-India-Skills.git` |
| `<REMOTE_NAME>` | Remote name | `origin` |
| `<BRANCH>` | Branch to pull from and push to | `main` |
| `<MODE>` | `Pull`, `Push` or `Sync` | `Sync` |
| `<SCOPE_PATHS>` | Quoted path(s) to stage, or `-A` for everything | `"BI India - PBI Skills/my-skill"` |
| `<COMMIT_MESSAGE>` | Commit subject line | `Add my-skill skill` |
| `<NEW_BRANCH>` | Feature branch name; empty when pushing straight to `<BRANCH>` | `add-my-skill` |
| `<CLONE_PARENT>` | Folder to clone into, when the user has no clone yet | `C:\Users\you` |

Conventions: `<UPPER_SNAKE>` in angle brackets. Every token must be resolved from a
Step 0 answer or a verified git command before any command runs — never guess a URL,
a branch or a path.

## How the mechanism works (do not simplify)

- **Pull before push, always.** A push is rejected whenever the remote has commits the
  user does not have. Running `git pull` first is what prevents the
  `Updates were rejected` error, and it is why `Sync` is the recommended mode.
- **Fast-forward vs merge.** If the user has no local commits, the pull is a
  fast-forward and cannot conflict. Check with
  `git rev-list --left-right --count <REMOTE_NAME>/<BRANCH>...HEAD` — the two numbers
  are *behind* and *ahead*. Report them to the user in plain words.
- **A dirty tree blocks a pull only when the incoming commits touch the same files.**
  Compare `git diff --name-only HEAD <REMOTE_NAME>/<BRANCH>` against
  `git ls-files --modified`. If they do not intersect, the pull is safe and no stash is
  needed. This check is what avoids stashing unnecessarily.
- **Scoped staging is the safety mechanism** behind the scoped-push route. `git add`
  with an explicit path stages only that subtree, so unrelated work-in-progress stays
  uncommitted and unpublished.
- **`git add -A` also stages deletions.** A file the user deleted locally by accident
  becomes a deletion commit. This is why the staged list must be shown and confirmed
  before committing in full-sync mode.
- **`git stash -u` includes untracked files;** plain `git stash` silently leaves them
  behind, which looks like data loss to a beginner. Always use `-u`.
- **Renames are detected, not recorded.** Moving a folder and committing in one step
  lets git report `R100` and preserve history. Do not delete-then-add in separate
  commits.

## Command reference (verified)

Run these from `<REPO_PATH>`. Chain with `;`, gate with `if ($?) { ... }`.

| Purpose | Command |
|---|---|
| Confirm it is a repo | `git rev-parse --is-inside-work-tree` |
| Show remote | `git remote get-url <REMOTE_NAME>` |
| Point at a different repo | `git remote set-url <REMOTE_NAME> <REPO_URL>` |
| Current branch | `git rev-parse --abbrev-ref HEAD` |
| Refresh remote state | `git fetch <REMOTE_NAME> --quiet` |
| Behind / ahead counts | `git rev-list --left-right --count <REMOTE_NAME>/<BRANCH>...HEAD` |
| What changed locally | `git status --short` |
| Incoming file list | `git diff --name-only HEAD <REMOTE_NAME>/<BRANCH>` |
| Pull | `git pull <REMOTE_NAME> <BRANCH>` |
| Park local edits | `git stash -u` / `git stash pop` |
| Stage a scope | `git add <SCOPE_PATHS>` |
| Review what is staged | `git status --short` and `git diff --cached --name-status` |
| Commit | `git commit -F <message-file>` |
| Push | `git push <REMOTE_NAME> <BRANCH>` |
| Push a new branch | `git push -u <REMOTE_NAME> <NEW_BRANCH>` |
| Open a PR | `gh pr create --fill --base <BRANCH>` |

Write commit messages to a temp file and use `git commit -F`, not `-m`, so multi-line
messages and quotes survive PowerShell. Write the file without a BOM:

```powershell
[System.IO.File]::WriteAllText("$env:TEMP\commitmsg.txt", $msg, (New-Object System.Text.UTF8Encoding($false)))
```

A BOM ends up as a stray character at the start of the commit subject on GitHub.

## File map (apply in this order)

1. `templates/git-sync.ps1` → CREATE at `<REPO_PATH>\git-sync.ps1`, **only if the user
   asks for a reusable script**. Substitute nothing: the script takes its values as
   parameters, so it stays generic. Default behaviour of this skill is to run the git
   commands directly and not add files to the user's repo.
2. No other files are ever written. This skill never edits the user's content.

## Procedure

1. Resolve `<REPO_PATH>`; confirm it is a repo. If not, offer to clone `<REPO_URL>`
   into `<CLONE_PARENT>`.
2. Confirm `<REMOTE_NAME>` and `<REPO_URL>` match what the user expects. If the remote
   still points at an old repository name, offer `git remote set-url`.
3. `git fetch`, then report behind/ahead counts in plain words, e.g. *"the remote has 2
   commits you don't have; you have 0 they don't."*
4. Show `git status --short` and state exactly what will and will not be published.
5. **Pull** when `<MODE>` is `Pull` or `Sync`. If the tree is dirty and the incoming
   commits touch the same files, stash with `-u`, pull, then pop.
6. **Stage** `<SCOPE_PATHS>` when `<MODE>` is `Push` or `Sync`. For the PR route,
   `git checkout -b <NEW_BRANCH>` first.
7. Show the staged list and **get explicit confirmation before committing.** Call out
   any staged deletions by name.
8. Commit, then push. Verify with `git status -sb` (expect no ahead/behind) and
   `git log --oneline -1` on the remote-tracking branch.
9. Tell the user what landed and give them the repository or PR URL.

## Notes

- The `git push` output arrives on stderr. PowerShell surfaces that as a red
  `NativeCommandError` even when the push succeeded — check for the
  `<old>..<new>  <branch> -> <branch>` line and the resulting `git status -sb` before
  reporting failure.
- If `git config user.email` is unset, the commit fails. Set it first and tell the
  user which identity you used.
- If the repository has a `.gitignore`, ignored files are skipped silently even in
  full-sync mode. Mention this so the user does not think a file was missed:
  `git status --ignored -s` lists them.

## Validation

1. `git rev-parse --is-inside-work-tree` returns `true` before anything else runs.
2. Every token is bound to a real value; no `<TOKEN>` text reaches a command.
3. The user confirmed the staged list before the commit was created.
4. After push, `git status -sb` shows the branch level with its upstream — no `ahead`
   or `behind`.
5. `git ls-tree --name-only <REMOTE_NAME>/<BRANCH>` (after `git fetch`) contains the
   files the user intended to publish.
6. In scoped mode, `git status --short` still lists the user's other local edits as
   uncommitted — proof that nothing extra was published.
7. No `git push --force`, `git reset --hard`, `git clean -fd` or branch deletion was
   run at any point.

## Safety rules (never break these)

- **Never** `git push --force` or `--force-with-lease` on a shared branch. It deletes
  other people's commits.
- **Never** `git reset --hard`, `git checkout -- .` or `git clean -fd` to "fix" a dirty
  tree — that discards the user's work. Stash instead.
- **Never** commit credentials. Before committing, scan the staged diff for tokens,
  passwords, connection strings and `.env` files, and stop if any appear.
- **Never** commit on the user's behalf without showing the staged list first.
- If a merge conflict appears, stop and walk the user through the conflicted files —
  do not resolve business content unilaterally. Abort with `git merge --abort` if the
  user prefers to back out.
- If authentication fails (`HTTP 401`), re-authenticate with `gh auth login` then
  `gh auth setup-git`. Note that `gh auth setup-git` writes to global git config and
  tell the user.
