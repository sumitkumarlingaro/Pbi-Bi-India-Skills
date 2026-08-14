# GIT-WORKFLOW.md — pulling and pushing skills

How to get other people's skills into your clone, and how to get your new skill into
the shared repo. Two options for pushing: **Option A** pushes only your own skill
folder; **Option B** syncs everything first, then pushes.

Repo: `https://github.com/sumitkumarlingaro/Pbi-Bi-India-Skills.git`

---

## One-time setup

### If you have never cloned it

```powershell
cd C:\Users\<you>
git clone https://github.com/sumitkumarlingaro/Pbi-Bi-India-Skills.git
cd Pbi-Bi-India-Skills
.\install.ps1
```

### If you cloned it under the OLD name

The repo used to be called `pbi-semantic-model-doc-generator-skill`. GitHub redirects
the old URL, but update the remote so nothing breaks later:

```powershell
cd <your-old-clone>
git remote set-url origin https://github.com/sumitkumarlingaro/Pbi-Bi-India-Skills.git
git remote -v          # confirm both lines say Pbi-Bi-India-Skills
```

The repo was also restructured: the `.claude\` and `.copilot\` folders were removed and
every skill now lives in `BI India - PBI Skills\`.

> **Check `git status` BEFORE your first pull.** If you have uncommitted work inside
> `.claude\` or `.copilot\`, the pull deletes those folders and that work is gone.
> Copy it into `BI India - PBI Skills\<skill-name>\` first.

Renaming your local folder to `Pbi-Bi-India-Skills` is optional. If Windows says
"access denied", close VS Code and any server running from that folder first.

---

## Pulling — get the latest skills

Do this before you start any work, and again before you push.

```powershell
cd C:\Users\<you>\Pbi-Bi-India-Skills
git pull
.\install.ps1              # re-install so your agent sees the new/updated skills
```

Restart your Copilot CLI session afterwards — skills are loaded at session start.

`git pull` refuses to run if you have uncommitted changes that it would overwrite.
Either commit them, or park them:

```powershell
git stash -u
git pull
git stash pop
```

---

## Pushing — Option A: push only your new skill folder

Use this when you only want to share your own skill and leave everything else alone.
Your other local edits stay uncommitted on your machine.

```powershell
cd C:\Users\<you>\Pbi-Bi-India-Skills

# 1. Always sync first, or the push will be rejected
git pull

# 2. Stage ONLY your skill folder - nothing else
git add "BI India - PBI Skills/<skill-name>"

# 3. Check that the staged list contains only your files
git status

# 4. Commit and push
git commit -m "Add <skill-name> skill: <one-line description>"
git push
```

Staging a single file instead of the whole folder works the same way:

```powershell
git add "BI India - PBI Skills/<skill-name>/SKILL.md"
```

---

## Pushing — Option B: sync everything, then push all your changes

Use this when you have edits across several skills and want to publish all of them.

```powershell
cd C:\Users\<you>\Pbi-Bi-India-Skills

# 1. See exactly what you are about to publish
git status

# 2. Pull the latest first
git pull

# 3. Stage everything (gitignored files are skipped automatically)
git add -A

# 4. Review the staged list before committing
git status

# 5. Commit and push
git commit -m "<what you changed>"
git push
```

Note that `git add -A` also stages deletions. If you deleted something locally by
accident, this publishes that deletion — always read the output of step 4.

---

## Before you push a new skill

- The folder must contain a `SKILL.md`. `install.ps1` detects skills by that file — no `SKILL.md` means the skill is invisible to the installer.
- Folder name = skill name, lowercase kebab-case (e.g. `pareto-abc-chart`). It becomes the installed folder name.
- Add a `README.md` and a `chart.png` design target, like the existing skills.
- Follow `SKILLCREATION.md` — it is the mandatory blueprint for `SKILL.md` structure and the `<TOKEN>` convention.
- Templates must be fully tokenized: no project-specific table, column or measure names left in them.
- Test it first: `.\install.ps1 -Skill <skill-name>`, restart your agent, run the skill.

---

## Common problems

| Message | Meaning | Fix |
|---|---|---|
| `Updates were rejected because the remote contains work that you do not have` | Someone pushed after your last pull | `git pull` then `git push` |
| `Your local changes would be overwritten by merge` | Uncommitted edits collide with incoming ones | `git stash -u`, `git pull`, `git stash pop` |
| `CONFLICT (content): Merge conflict in ...` | You and someone else edited the same lines | Edit the file, remove the `<<<<<<<` / `=======` / `>>>>>>>` markers, then `git add <file>` and `git commit` |
| `error: RPC failed; HTTP 401` | Git credentials expired | `gh auth login` then `gh auth setup-git` |
| `fatal: not a git repository` | Wrong folder | `cd` into your clone first |

Never use `git push --force` on this repo — it deletes other people's commits.

---

## Optional: branch + pull request

Safer when several people work at once, because `main` stays stable.

```powershell
git pull
git checkout -b add-<skill-name>
# ...create your skill...
git add "BI India - PBI Skills/<skill-name>"
git commit -m "Add <skill-name> skill"
git push -u origin add-<skill-name>
gh pr create --fill          # or open the PR link GitHub prints
```

After the PR is merged:

```powershell
git checkout main
git pull
git branch -d add-<skill-name>
```
