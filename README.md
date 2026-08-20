# BI India — Power BI Skills

A library of reusable **GitHub Copilot CLI agent skills** for Power BI work — report
visuals and layout patterns built against PBIP/PBIR projects, plus an end-to-end
semantic model documentation generator.
All skills live in a single folder: **`BI India - PBI Skills/`** — one sub-folder per
skill, each containing a `SKILL.md` (the instructions the agent follows) and, where
needed, a `templates/` folder with TMDL / PBIR JSON / theme assets.

---

## Skills

| Skill | What it does |
|---|---|
| **pbi-semantic-model-doc-generator** | Generates professional HTML + PDF documentation for a Power BI semantic model (Desktop local or Fabric workspace) at three depths, including ER diagram, measure catalog with DAX, Power Query lineage, per-column storage sizes and an 8-dimension health audit |
| **pbi-report-theme** | Applies the shared design system (colors, fonts, card styling) as a Power BI report theme |
| **page-layout-navigation** | Builds the standard page shell — left nav rail, top band, content grid |
| **slicer-pane-collapse** | Adds a collapsible slicer/filter pane with bookmark-driven show/hide |
| **kpi-sparkline-card** | KPI cards with inline sparkline trend |
| **comparison-line-chart** | Year-over-year comparison line chart with previous-year markers and error-bar connectors |
| **TrendnMonths** | Dynamic trailing-N-months trend line chart — user picks a reference month-year and a lookback length |
| **pbi-trend-period-comparison** | Trend visual with period-over-period comparison |
| **pareto-abc-chart** | Pareto / ABC classification chart (SQLBI dynamic DAX pattern) — threshold-scheme slicer + classify-by field parameter, classes recompute with selection |
| **seasonality-heatmap-matrix** | Month × year seasonality heatmap matrix |
| **new-returning-lost-customers** | Customer lifecycle classification — in whatever period the report is sliced to, every customer is classified as **New**, **Returning**, **Lost**, **Temporarily lost** or **Recovered**, via two calculated columns and four calculated tables plus a full set of counting/sales measures. Table-naming agnostic: it scans the model for the customer key, order date, customer dimension and calendar table and asks you to confirm rather than assuming a `Fact_`/`Sales` naming convention |
| **comparison-bar-chart** | Horizontal comparison bar chart that renders the delta between an actual and a comparison value as green (gain) / red (loss) error bars anchored on two invisible helper bars. Four comparison modes — vs previous year/period, selected category vs others, selected country/region vs others, or an average/median/min/max aggregate of all — driven by a dropdown slicer. Generates the tables, calculated columns, measures, relationships and visual JSON |
| **column-chart-with-fill-patterns** | A column chart built from a matrix whose single value is an SVG `ImageUrl` measure, so each column becomes a bar whose interior fill switches between five patterns (solid, none, hatch L→R, vertical lines, hatch R→L) from a one-click button slicer. Bars normalize against the max at the active hierarchy level and carry value labels, a tinted background track and an optional custom tooltip page. Delivers a print-friendly, colorblind-friendly look a native column chart cannot produce |
| **svg-lollipop-button-slicer** | A button slicer whose buttons are each an SVG lollipop (stem, circle, value and category labels) driven by a measure, with SVG checkbox icons for selected/unselected state. Lollipop height scales against the max across the currently selected members, so the slicer doubles as a mini chart. Needs roughly 200 px of visual height before the lollipops render legibly |
| **paginated-visual** | Pagination for any table, matrix or bar chart — an "Items Per Page" numeric-input slicer plus a row of numbered page-button pills, backed by `ItemsPerPage`/`Pages` parameter tables and rank-window `Item Filter` / `Page Filter` measures. Page numbers past the last needed page hide themselves, and all three visuals inherit the report's base theme so they blend with existing styling |
| **field-parameter-switcher** | Field parameter table for dynamic metric/dimension switching |
| **parent-child-hierarchies** | Drillable ragged org-chart hierarchy from any self-referencing table (SQLBI PATH pattern) — level columns, rollup KPI measures that hide blank drill rows, stepped matrix |
| **cumulative-trend-chart** | Running-total trend visuals (SQLBI Cumulative total pattern) — date-based RT line with optional Year/Quarter/Month reset (YTD pace), plus sortable-column RT matrix; works at every date-hierarchy level |
| **rank-change-chart** | Rank movement analysis — matrix with current rank, prior-period rank and colour-coded ▲▼ movement badge, plus an inverted-axis bump chart; one level-aware rank measure works at every matrix level, with a dynamic Top N slider and optional runtime-switchable hierarchy |
| **fiscal-calendar-time-intelligence** | Full time intelligence layer for any fiscal year start (Apr–Mar, Jul–Jun, …) — 15 fiscal index columns plus up to 42 measures (YTD/QTD/MTD, prior period, growth, to-date growth, to-date vs full prior, moving annual totals, moving averages) built without `DATESQTD`, which always assumes calendar quarters; blanks future periods, keeps working-day slicers correct and never compares a part period to a whole one |
| **python-forecast-visual** | Holt-Winters / ETS time-series forecast rendered by Python visuals — forecast line with a 95% confidence band, per-period detail table and a backtested MAPE/RMSE in the subtitle, with a what-if slider for the horizon and seasonality auto-selected by AIC; ships a no-admin `setup-python.ps1` that installs a Power BI-compatible Python and pins the library versions the Service uses |
| **measure-description-generator** | Documents every measure in the model — scans the TMDL, classifies each measure as missing / stale / described, proposes business-readable `///` descriptions from the DAX using a per-archetype style guide, renders a review file for approval, then writes them back and verifies; stamps a hash of each measure's DAX so a later edit flags the description as **stale** instead of letting it rot silently. Descriptions drive the field-list tooltip, the Service data hub, and what Copilot and Q&A ground on |
| **service-inventory-dashboard** | Signs in to the **Power BI Service** and renders a single self-contained HTML page inventorying everything the user can see — workspaces, reports, semantic models, dashboards, dataflows and installed apps with direct open-links, plus VertiPaq model sizes read over XMLA where the platform permits. No app registration, no admin rights, no CDN; the page opens offline and emails as one file. Reports the three real platform walls (no REST size field, no workspace-storage API, installed-apps-only) honestly as `n/a` with the reason in the tooltip rather than estimating |
| **report-glossary-page** | A self-maintaining data dictionary page — a calculated table reads the model's own metadata via DAX `INFO.VIEW.*`, so every measure, column and table description written in TMDL surfaces in the report automatically and can never drift the way a hand-maintained spreadsheet does. Ships a searchable glossary table, name/type/folder slicers, and coverage cards that list undocumented objects **flagged** rather than hidden, turning the page into a documentation backlog with a coverage %. Excludes measure DAX by default — the write-permission gate on `[Expression]` applies at query time only, so materialising it would expose every measure's DAX to all report consumers |
| **git-push-pull** | Guides anyone through pulling and pushing changes in any repository — asks which repo, branch and scope, then runs every git command safely |

Run `.\install.ps1 -List` for the authoritative list in your working copy.
Each skill folder has its own `README.md` with full detail — what it creates, prerequisites, setup questions and templates.

---

## Install

```powershell
git clone https://github.com/sumitkumarlingaro/Pbi-Bi-India-Skills.git
cd Pbi-Bi-India-Skills
.\install.ps1
```

`install.ps1` copies each skill folder to `%USERPROFILE%\.copilot\skills\<skill-name>\`,
where Copilot CLI discovers user-scoped skills. Restart your Copilot CLI session
afterwards — skills are loaded at session start.

Install a subset:

```powershell
.\install.ps1 -Skill pbi-semantic-model-doc-generator
.\install.ps1 -Skill pbi-report-theme, kpi-sparkline-card
```

### Repo-local alternative

Copilot CLI also discovers skills from a project's own `.copilot/skills/` folder. To
scope skills to one project, copy the folders you want from `BI India - PBI Skills/`
into `<your-project>\.copilot\skills\` — no install needed.

---

## Prerequisites

| Requirement | Needed for | Notes |
|---|---|---|
| **GitHub Copilot CLI** | All skills | Any recent version with skills support |
| **Power BI Desktop** | All skills | PBIP projects must open in Desktop; for documentation the `.pbix`/PBIP must be OPEN while documenting |
| **PBIP + PBIR format** | Report visual skills | Report definition must use the enhanced PBIR format (`definition/pages/` folder per page and visual) |
| **Power BI Modeling MCP server** | `pbi-semantic-model-doc-generator` | Read-only connection to the semantic model; configure in your agent's MCP settings |
| **Fabric capacity (F / P SKU or PPU)** | Documenting Fabric models | XMLA endpoint is unavailable on Pro-only workspaces |
| **Python 3.x** on PATH | Model doc generation, template scripting | Standard library only |
| **Microsoft Edge** | HTML → PDF conversion (headless) | Pre-installed on Windows |
| **Windows + PowerShell 5+** | Paths and commands throughout | |

---

## Usage

Start Copilot CLI and describe what you want; the matching skill is triggered by its
description. Examples:

```
Document my Power BI semantic model
Apply the report theme to this PBIP project
Add a year-over-year comparison line chart
```

For the documentation skill, `resume` continues an interrupted run.

---

## Rules

1. **Read-only for models** — the documentation skill never modifies a semantic model; if an operation would write, it stops.
2. **Open the project first** — skills operate on an existing PBIP/PBIX; they never open or create the file for you.
3. **Answer the setup questions** — each skill starts with an intake that drives naming, output paths and content. Never assume answers.
4. **Match the design target** — visual skills ship a `chart.png` design target; view it before building and match layout, colors and spacing.
5. **No client branding** — generated documents exclude the documented model's client brand names, palettes and logos. Model metadata (table/column names) is kept verbatim.
6. **Don't hand-edit generated output** — re-run the skill instead, so results stay consistent.

---

## Repository layout

```
BI India - PBI Skills/
    <skill-name>/
        README.md           what the skill does, prerequisites, setup questions
        SKILL.md            skill instructions the agent follows
        templates/          TMDL / PBIR JSON / theme assets (visual skills)
        chart.png           design target image (visual skills)
    pbi-semantic-model-doc-generator/
        README.md
        SKILL.md            skill manifest: name, description, triggers
        workflow.md         master workflow: intake, pipeline, audit rubric, output spec
install.ps1                 installer (all skills, or -Skill <names>)
README.md
SKILLCREATION.md            blueprint every new skill must follow
GIT-WORKFLOW.md             how to pull the latest skills and push your own
```

## Contributing a new skill

Each skill folder holds a `SKILL.md` plus any `templates/` and `chart.png` design target
it needs. Add a new folder under `BI India - PBI Skills/` and it is picked up
automatically by `install.ps1`.

- **`SKILLCREATION.md`** — the mandatory blueprint: required `SKILL.md` sections, the
  `<TOKEN>` convention, schema rules and the build workflow.
- **`GIT-WORKFLOW.md`** — how to pull the latest skills and push your own, including
  what to do if you cloned the repo under its old name.
