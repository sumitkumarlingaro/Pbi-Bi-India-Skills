# SKILLCREATION.md — mandatory blueprint for every skill in "BI India - PBI Skills"

Read this file BEFORE creating or updating any skill in this folder. Every SKILL.md must contain ALL sections below, in this order. A skill missing any section is incomplete — do not mark its todo done.

## Folder layout (required)

```
<skill-name>/
├── SKILL.md              # follows the section order below
├── chart.png      # THE DESIGN TARGET — screenshot of the finished visual (user provides after verification)
└── templates/            # fully tokenized artifacts — ZERO project-specific names
    ├── *.json            # PBIR visual/page/bookmark templates
    └── *.tmdl            # TMDL measure/table/column templates
```

Skill names: lowercase kebab-case describing the capability (e.g. `pareto-abc-chart`, `slicer-pane-collapse`).

## SKILL.md section order (all mandatory)

### 1. `# <skill-name>` + Goal
One-paragraph summary: what the skill adds, which visual type(s), the end-user value. Then a mandatory `### Design Target` subsection that embeds the example image and names it explicitly:

```markdown
### Design Target
![Design target — reproduce this exact look](chart.png)
The output MUST visually match `chart.png` (layout, colors, fonts, spacing,
slicer arrangement, toggle styling). View this image with the view tool BEFORE building.
```

Every skill folder ships one example PNG named exactly `chart.png` (secondary examples: `chart-2.png`). A SKILL.md without a Design Target subsection referencing `chart.png` is incomplete.

**`chart.png` is the source of truth for the visual's appearance.** Before building, VIEW the image (use the view tool on the PNG) and match it: layout, colors, labels, fonts, spacing, legend/axis treatment. If the applied visual doesn't look like the sample, the skill was applied wrong — fix the output, not the sample.

### 2. `## Prerequisites (confirm each with the user before applying)`
Bullet list of everything that must already exist: PBIP/TMDL format, calendar table + required columns, base measures, measures home table, target page, minimum Desktop capability. If a prerequisite can be auto-created (e.g. a dim table, a sort column), say so and link the template that creates it.

### 3. `## Setup questions — ask the user first (Step 0)`
Numbered questions with the exact choices to offer (use ask_user, one question at a time). Each answer must map to specific tokens or template variants. Never assume — scan the model, present real candidates (measures, columns, pages), let the user pick. Multi-select where it makes sense (e.g. multiple KPIs).

### 4. `## Tokens`
One table covering EVERY placeholder in every template:

| Token | Meaning | Example value |
|---|---|---|

Conventions: `<UPPER_SNAKE>` in angle brackets; `<LT_nn>` for lineageTags (generate a fresh GUID per tag); `<VISUAL_ID>` for visual names (fresh 20-char lowercase hex); position/size/z-order tokens for each visual. Templates must be FULLY tokenized — after resyncing a template from a working project, always re-tokenize (no `Total Demand`, `Dataset`, `Calendar_Lookup` etc. may remain).

**Anything whose correct text depends on a Step-0 answer MUST be its own token — including things that look like harmless English:**
- Visual `displayName` / column headers (e.g. a matrix column labelled `Rank LY` is wrong the moment the user picks a quarter comparison — tokenize it so the builder writes `Rank PQ`).
- Measure names carrying a period suffix (`… LY` vs `… PQ` vs `… PM`).
- Titles, subtitles and slicer headers.
- **Typed DAX literals.** Never bake a type suffix into a template (`"<VALUE>L"` only works for whole numbers). Tokenize the complete literal and document the typing rule in the token table: integer -> `2019L`, text -> `'Q4 2019'`, date -> `datetime'2019-12-31T00:00:00'`. A mistyped literal throws no error — the feature just silently does nothing.

**Templates captured from a live project carry Desktop-generated cruft.** Before shipping, strip or document every block Desktop added that is only valid for the exact configuration you captured — `expansionStates`, `columnWidths`, cached sort state. The File map must say which blocks to prune for each optional configuration.

### 5. `## How the mechanism works (do not simplify)`
Explain WHY the design works (disconnected table trick, min-max normalization, bookmark pairs, field parameter switching...). Call out which parts look redundant but are load-bearing, so a future builder doesn't "optimize" them away.

### 6. `## Schema reference (verified)`
Serialization rules verified against Desktop-generated projects in `Refrence Pbi project\` — name the reference project used. Never hand-derive PBIR/TMDL schema. Include the known global rules that apply:
- `visualContainerObjects` lives INSIDE the `visual` object, never at file root.
- Measure-driven fill (dataPoint): selector `{"data":[{"dataViewWildcard":{"matchingOption":1}}]}` with NO `metadata` key; matrix/table cell colors DO keep `metadata` = values queryRef.
- `labelDisplayUnits: 1D` = none; Card (new) reference-label `field-<guid>` ids are shared across entries — clone objects wholesale + string-remap, never regenerate ids.
- Calc table from `DISTINCT('T'[Col])`: `isNameInferred` + `sourceColumn: T[Col]` (unquoted), no `dataType`.
- `dropShadow` keys are `show, position ('Outer'/'Inner'), preset ('BottomRight'/'Center'/'BottomCenter'), color, transparency, shadowBlur, shadowDistance, shadowSpread, angle`. There is **no `blur`** key — it is `shadowBlur`. `position` and `preset` do not mean what their names suggest, so copy an existing block rather than reasoning about them.

> **Never hand-invent a formatting property name.** JSON validity does not imply schema validity — `json.load` accepts any key and Desktop only rejects it at open time ("An additional property 'x' was included in ..."). Grep the project for a visual that already uses the block and clone its exact key set; if none exists, build it once in Desktop by hand, save, and read the JSON back.

### 7. `## File map (apply in this order)`
Numbered list linking each `templates/` file to its destination path, stating whether to CREATE a new file or APPEND into an existing one (and where: before `partition`, as sibling measures, etc.), plus mode-dependent omissions.

### 8. `## Composition notes`
Layout and interplay: canvas grid (1920×1080, nav rail 72px, header 68px, content from x=96 y=90), positions/sizes, z-order, visual groups + `parentGroupName` (group-relative coords), interactions with slicers/bookmarks/other skills, theme colors (pos `#0E9594` / neg `#C0392B`, bg `#DCF2EF`/`#F9E4E1`, navy `#1F3A5F`, amber `#E9A13B`).

### 9. `## Validation`
Checklist the builder runs after applying: `json.load` every touched file; **byte-check every touched file for a UTF-8 BOM and strip it** (PBIP requires UTF-8 without BOM — Desktop refuses to open the project otherwise, and `json.load`/`ConvertFrom-Json` will NOT catch it); **run the formatting-property sweep** (below); PBIP opens in Desktop with no errors; then visual-specific behaviour checks (sort order, colors, slicer behaviour, edge cases like earliest period / blank data). End with: user verifies in Desktop and screenshots the result as `chart.png`.

> **Formatting-property sweep.** After a build, for every `objects` / `visualContainerObjects` block it wrote, check whether the build introduced any property key that appears **nowhere else in the report**. Legitimate properties are almost always already used by some Desktop-authored visual; a key unique to the visuals you just wrote is almost always invented and will be rejected at open time. Do NOT flag on "unique key set" — different visual types legitimately use different subsets, which produces dozens of false positives. Compare individual **keys**, scoped to the visuals the build touched. This catches the whole class of error that JSON and BOM validation cannot.

> **Navigation sweep.** If the build cloned a nav button onto "every page", verify each target page actually has the nav rail (a shape at `0,0,72,1080`). Landing/tile pages have a different navigation idiom and must not receive rail buttons.

> Never write PBIP files with PowerShell `Set-Content`/`Out-File`/`>` — on PowerShell 5.1 they all emit a BOM. Use the `edit`/`create` tools, Python `open(..., encoding="utf-8")`, or `[System.IO.File]::WriteAllText($p, $t, (New-Object System.Text.UTF8Encoding($false)))`.

### 10. `## Universal model conventions (apply in EVERY skill)`
Copy this block verbatim into every SKILL.md:

- **DAX table names ALWAYS in single quotes**: `'Dataset'[Product]`, `DISTINCT('Dataset'[Product])` — never unquoted, even for single-word names.
- **Table naming**: dimension tables = `Dim_<Name>` (e.g. `Dim_Product`), fact tables = `Fact_<Name>`. Never `<Name>_Dim` or unprefixed.
- TMDL calc tables from `DISTINCT('T'[Col])`: column def needs `isNameInferred` + `sourceColumn: T[Col]` (qualified, unquoted in sourceColumn metadata only), no `dataType` line — else "invalid column ID" on load.
- Measure names ASCII-only (use `UNICHAR()` for arrows); color measures return hex literals only; `Measures` is reserved — use `_Measures`.
- **Every measure the skill creates MUST carry a TMDL description** (`/// text` line directly above the `measure` declaration): one or two plain-English sentences covering what it returns, key behavior (e.g. reset/filter semantics), and the pattern source. Users may never run the measure-description skill, so descriptions must ship with the skill itself.
- Period-over-period logic uses continuous Index columns (Month Index = Y*12+M, Quarter Index = Y*4+Q, Week Index = QUOTIENT(INT(date)-INT(DATE(2000,1,3)),7)) — never `Sort - 1` arithmetic (breaks at period boundaries).

## Build workflow for every new skill

1. Read this file + the reference skill `pbi-trend-period-comparison` for tone/depth.
2. VIEW the skill's `chart.png` — it is the design target the output must visually match.
3. Study the matching Desktop-generated project in `Refrence Pbi project\` for schema.
4. Ask the Step 0 setup questions via ask_user.
5. Build the artifacts in the End project (testbed) to match the sample image, validate JSON, ask the user to test in Desktop.
6. After user confirms: resync templates from the working files, **re-tokenize completely**, write SKILL.md per this blueprint, ask the user for a `chart.png` screenshot if not already provided.
7. Keep skills ONLY in `BI India - PBI Skills` — there is no `.copilot`/`.claude` copy in the repo. Distribution happens through `install.ps1`, which copies each skill folder into `%USERPROFILE%\.copilot\skills\`.
8. Add a `README.md` to the skill folder (summary, what it does, prerequisites, artifacts created, setup questions, file map, limitations), add the skill's row to the **root `README.md` skills table**, then commit and push following `GIT-WORKFLOW.md`.
