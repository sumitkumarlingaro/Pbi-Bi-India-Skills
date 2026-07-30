# PBI Semantic Model Documentation Generator — Agent Skill

An agent skill for **GitHub Copilot CLI** and **Claude Code** that generates professional,
self-contained **HTML + PDF documentation** for Power BI semantic models — from a live
Power BI Desktop instance or a Fabric workspace — at three depth levels, complete with a
health audit.

---

## What it does

You say something like *"document my semantic model"* — the skill then:

1. **Detects tooling** (Power BI Modeling MCP server preferred) and connects to your model **strictly read-only**.
2. **Runs a guided intake** (10 questions, one at a time): source type, workspace/directory, model(s), depth levels, alias, output path, audit scope, optional metadata (owner/support contacts, URLs), business context, and theme colors.
3. **Extracts everything from the live model** — TMDL export, tables, columns, measures with full DAX, relationships, partitions, Power Query M, parameters, RLS/OLS roles, calc groups, row counts, and per-column VertiPaq storage sizes (ALL columns).
4. **Extracts report bookmarks** from the PBIX/PBIR report definition (read-only zip parse).
5. **Audits model health** across 8 dimensions (DAX quality, model design, performance, storage, naming/docs, security, PQ hygiene, governance) with scored findings and a Top-5 action list.
6. **Generates documentation** at up to three depths, then converts each HTML to PDF via headless Microsoft Edge.

| Depth | Audience | Content |
|---|---|---|
| **High-level** | Executives | Cover, business context, stat tiles, ER diagram, health scorecard, governance highlights (~3–6 pages) |
| **Mid-level** | Analysts / developers | + full column & measure catalogs, lineage, PQ diagrams, bookmarks, full audit |
| **Low-level** | Model owners | + full DAX/M expressions, RLS filter DAX, partition detail, all-column storage detail |

## Key features

- **Read-only guarantee** — never modifies the model; never writes secrets to any artifact.
- **Never fabricates** — everything comes from extracted metadata; anything inferred (e.g., business context when skipped) is clearly labeled `Inferred from model analysis — please verify`.
- **Self-contained HTML** — inline CSS/JS, works fully offline; fixed left navigation menu with its own scrollbar, named section links, go-to-top button, no horizontal scrolling.
- **Rich visuals** — interactive ER diagram (hover-highlight relationships), data lineage SVG, per-query Power Query step flowcharts, syntax-highlighted DAX and M.
- **Consistent output contract** — frozen section order, stable section IDs, and component styling so every generated document looks the same across models and runs.
- **Customizable theme** — intake asks for 3 colors (primary / accent / table-header); defaults: purple `#662E90`, orange `#EE8C14`, blue `#3EA6ED` for links. Severity colors are fixed.
- **Resume support** — a run manifest tracks every step; say `resume` to continue an interrupted run.
- **Batch-safe** — multiple models per run; one model failing never stops the rest.

---

## Prerequisites

| Requirement | Why | Notes |
|---|---|---|
| **GitHub Copilot CLI** and/or **Claude Code** | The agents that execute the skill | Any recent version with skills support |
| **Power BI Modeling MCP server** | Read-only connection to the semantic model | Must be configured in your agent's MCP settings |
| **Power BI Desktop** (local models) | The `.pbix` must be OPEN in Desktop while documenting | The skill never opens/edits files itself |
| **Fabric capacity** (Fabric models) | XMLA endpoint requires **F SKU, P SKU, or PPU** workspace | Pro-only workspaces fail with a "Discover method" permission error |
| **Python 3.x** on PATH | Metadata parsing and HTML generation | Standard library only |
| **Microsoft Edge** | HTML → PDF conversion (headless) | Pre-installed on Windows |
| **Windows** | Paths/commands in the workflow are Windows-oriented | PowerShell 5+ |

## Setup

### Option 1 — Per-user install (recommended)

Clone and copy the skill into your personal skills folders:

```powershell
git clone https://github.com/sumitkumarlingaro/pbi-semantic-model-doc-generator-skill.git
cd pbi-semantic-model-doc-generator-skill
.\install.ps1
```

`install.ps1` copies the skill to:

- `%USERPROFILE%\.copilot\skills\pbi-semantic-model-doc-generator\` (Copilot CLI)
- `%USERPROFILE%\.claude\skills\pbi-semantic-model-doc-generator\` (Claude Code)

Restart your agent session afterwards — skills are discovered at session start.

### Option 2 — Repo-local (project scope)

Both agents also discover skills from a repository's own `.copilot/skills/` and
`.claude/skills/` folders. Simply **start your agent from inside this cloned repo**
(or copy the `.copilot`/`.claude` folders into your own project) and the skill is
available in that workspace — no install needed.

## Rules for using this skill

1. **Open the model first** — for Desktop sources, the `.pbix` must already be open; the skill will not open it for you.
2. **Read-only** — the skill must never modify a model; if an operation would write, it stops.
3. **Answer the intake in order** — the 10 questions drive naming, output paths, and content. Most questions are skippable and fall back to sensible defaults.
4. **No client branding** — documents never include the documented model's client/company brand names, palettes, or logos in prose or styling. Model metadata (e.g., column names) is kept verbatim.
5. **Don't edit generated files by hand** — re-run the workflow instead, so the output contract stays consistent.
6. **Keep both skill copies in sync** — if you change the skill, apply the same change under `.copilot/` and `.claude/`.

## Usage

Start your agent (Copilot CLI or Claude Code) and say:

```
Start a new documentation workflow
```

or simply: *"Document my Power BI semantic model"*. To continue an interrupted run: `resume`.

## Repository layout

```
.copilot/skills/pbi-semantic-model-doc-generator/   ← skill for GitHub Copilot CLI
    SKILL.md        (skill manifest: name, description, triggers)
    workflow.md     (master workflow: intake, pipeline, audit rubric, output spec)
.claude/skills/pbi-semantic-model-doc-generator/    ← identical copy for Claude Code
install.ps1         (per-user installer)
README.md
```
