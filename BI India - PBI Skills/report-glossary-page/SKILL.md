# report-glossary-page

## Goal

Adds a self-maintaining **data dictionary page** to a report. A calculated table
reads the model's *own* metadata through the DAX `INFO.VIEW.*` functions, so every
measure, column and table description written in TMDL surfaces in the report
automatically. Ships four coverage stat cards, a searchable glossary table and
three filter slicers.

The point is that it **replaces a hand-maintained dictionary**. Most reports carry
a spreadsheet or an imported "Data Dictionary" table that drifts out of date the
moment someone renames a measure. This page cannot drift in that way — the
descriptions it shows are the descriptions in the model. It also makes gaps
visible: undocumented objects are listed and flagged rather than hidden, and a
coverage % card turns "we should document things" into a number that can be
tracked.

Pairs naturally with **measure-description-generator**, which writes the `///`
descriptions this page reads.

### Design Target
![Design target — reproduce this exact look](chart.png)
The output MUST visually match `chart.png` (layout, colors, fonts, spacing,
slicer arrangement, toggle styling). View this image with the view tool BEFORE building.

## Prerequisites (confirm each with the user before applying)

- **PBIP / TMDL format** project (not a `.pbix`).
- **Power BI Desktop new enough to have `INFO.VIEW.*`.** The `INFO.*` family shipped
  Dec 2023 and `INFO.VIEW.*` later (community reports Oct 2024, **not confirmed on a
  Microsoft page — do not hard-code a version floor**). Verified working on
  **2.156.951.0** with model **compatibilityLevel 1606**. If `INFO.VIEW.MEASURES()`
  fails to resolve, the build cannot proceed — use the fallback in *Limitations*.
- **A measures home table** (`_Measures` by convention) to receive the four coverage measures.
- **A target report page.** Either an existing empty page, or a new one. If the report
  uses a nav rail, the page must already carry it — this skill adds **no** navigation
  (see *Composition notes*).
- **Descriptions worth showing.** The page is only useful if the model has `///`
  descriptions. On a model with none it renders correctly but reads 0% coverage.
  Run **measure-description-generator** first if needed.
- The model must be refreshable — the glossary is a calculated table and only
  populates on recalc.

## Setup questions — ask the user first (Step 0)

Ask one at a time with `ask_user`, and scan the model first so the choices are real.

1. **Which objects should the glossary list?**
   `Measures + columns + tables (recommended)` / `Measures only` /
   `Measures + columns`. Drives which `VAR` branches of the UNION survive.
2. **Show objects that have no description?**
   `Include them, flagged "Not documented", and show a coverage % card (recommended)` /
   `Hide them — only list documented objects`. Including them is what makes the page a
   documentation *backlog* rather than a brochure.
3. **Which page?** Scan `definition/pages/` and offer the real page list, plus
   `Create a new page`. Prefer an existing empty page named Glossary/Dictionary if present.
4. **Which filters on the right rail?** Multi-select:
   `Search box on object name (recommended)`, `Object type`, `Folder/category`, `Status`.
5. **Show each measure's DAX expression?**
   `No — leave it out (recommended)` / `Yes`.
   **If the user says yes, warn them first** and re-confirm: see the security note in
   *How the mechanism works*. The default must stay No.
6. **Name for the glossary table?** Default `Glossary`. Must not collide with an
   existing table.

## Tokens

| Token | Meaning | Example value |
|---|---|---|
| `<GLOSSARY_TABLE>` | Name of the calculated table this skill creates | `Glossary` |
| `<MEASURES_TABLE>` | Existing measures home table | `_Measures` |
| `<MEASURE_FOLDER>` | Display folder for the four coverage measures | `Glossary` |
| `<PBI_ID_TABLE>` | Fresh 32-char lowercase hex for the table's `PBI_Id` annotation | `4f284cfda4744c2693d2…` |
| `<LT_01>`…`<LT_11>` | Fresh GUID per lineageTag in `glossary-table.tmdl` (table + 10 columns) | `85340250-51ab-4314-…` |
| `<LT_20>`…`<LT_23>` | Fresh GUID per lineageTag, one per coverage measure | `470f4da7-5f60-4f48-…` |
| `<VISUAL_ID_SUBTITLE>` `<VISUAL_ID_CARD>` `<VISUAL_ID_TABLE>` `<VISUAL_ID_SLICER>` | Fresh 20-char lowercase hex per visual (`secrets.token_hex(10)`); the card and slicer templates are applied **once per instance**, each needing its own id | `80b4485f1ea24393b687` |
| `<SUBTITLE_TEXT>` | One-line explainer under the page title | `Every definition below is read live from the model's own metadata…` |
| `<SUBTITLE_X>` `<SUBTITLE_Y>` `<SUBTITLE_W>` | Subtitle position/size (bare numbers, unquoted) | `96` / `84` / `1100` |
| `<CARD_MEASURE>` | Measure bound to this stat card | `Glossary Coverage %` |
| `<CARD_LABEL>` | Card caption, **uppercase**; wrapped in single quotes in the template | `COVERAGE` |
| `<CARD_X>` `<CARD_Y>` `<CARD_W>` | Card position/size (bare numbers) | `856` / `124` / `356` |
| `<TABLE_X>` `<TABLE_Y>` `<TABLE_W>` `<TABLE_H>` | Glossary table position/size (bare numbers) | `96` / `252` / `1496` / `770` |
| `<SLICER_COLUMN>` | Glossary column this slicer filters | `Object Type` |
| `<SLICER_HEADER>` | Slicer caption; wrapped in single quotes in the template | `Search for an object` |
| `<SLICER_X>` `<SLICER_Y>` `<SLICER_W>` `<SLICER_H>` | Slicer position/size (bare numbers) | `1624` / `124` / `252` / `420` |

**Typed-literal note.** Position/size tokens sit in *numeric* JSON slots and are written
**unquoted** (`"x": 96`). Text tokens sit inside existing quotes. `<CARD_LABEL>` and
`<SLICER_HEADER>` additionally live inside a DAX-style `'…'` literal — write the bare
text, the quotes are already in the template.

**Column widths are deliberately hardcoded**, not tokenized: they are tuned to the
fixed 6-column layout. If the user changes the column set, recompute them (see
*Composition notes*).

## How the mechanism works (do not simplify)

**The table is a UNION of three metadata queries.** `INFO.VIEW.MEASURES()`,
`INFO.VIEW.COLUMNS()` and `INFO.VIEW.TABLES()` each return a different shape, so each
is passed through `SELECTCOLUMNS` to a **common six-column shape** before `UNION`.
`UNION` matches **by position, not by name**, and needs compatible types — which is why
the tables branch supplies `""` (empty string) rather than `BLANK()` for Folder and
Type / Format. Changing the column order in one branch and not the others silently
produces scrambled data, not an error.

**`Raw Description` is intentionally carried through and then dropped.** `Status` and
`Definition` are both derived from it in the `ADDCOLUMNS` step — `Status` from whether
it is empty, `Definition` from the text or a placeholder — and only then is the raw
column projected away. Computing `Status` from the *displayed* `Definition` would
classify every placeholder as documented.

**`Type Order` exists only to sort `Object Type`.** Alphabetically the types sort
Column, Measure, Table; the hidden `Type Order` column (1/2/3) is wired via
`sortByColumn` so they read Measure, Column, Table. It looks redundant. It is not.

**`Refreshed At` is a `NOW()` freshness stamp and it is load-bearing honesty.** A
calculated table only re-evaluates on refresh. Microsoft does not document whether a
metadata-only change (a new measure, an edited description) re-triggers it; in practice
Desktop tends to recalculate while the Service will leave the table stale until the next
data refresh. Rather than claim the page is "always live", the page shows when the
metadata was last read. Do not remove this card.

> ### ⚠ SECURITY — never materialise `[Expression]`
> `INFO.VIEW.MEASURES()` exposes `[Expression]`, `[DetailRowsDefinition]` and
> `[FormatStringDefinition]`. Microsoft gates these behind *write* permission — but the
> gate applies at **query** time. Once the values are materialised into a calculated
> table they are **ordinary data**, evaluated under the identity that refreshed the
> model, and therefore visible to **every** consumer of the report. A viewer who could
> never open the model in Desktop would be able to read all of its DAX.
> Perspectives are verified **not** respected by `INFO.VIEW.*`; OLS/RLS interaction is
> undocumented and unverified. This is why Step-0 question 5 defaults to **No**.

**Backslash / forward-slash defence.** `[DisplayFolder]` is documented on Learn as using
`/` for nesting, but the engine **actually returns backslashes** (`KPI\Time
Intelligence\Period-over-period` — confirmed empirically on 2.156.951.0). The template
runs `SUBSTITUTE([DisplayFolder], "\", "/")` and then splits on `/`, so it produces the
right `Category` either way. Do not "simplify" this away.

**Engine-internal rows are filtered on two different columns.** The `RowNumber` pseudo-
column can present in `[DataCategory]` *or* `[Type]` depending on the object, so the
columns branch filters both. The glossary table also filters **itself** out by name —
not for stability (see below) but so the page does not document its own scaffolding.

**The formatting is deliberately thin.** The table visual sets only `grid`,
`columnHeaders` and `columnWidth`. It does **not** set `values` styling, because the
report theme already defines `tableEx.values` (font, size, and the primary/secondary row
banding). Overriding `fontColorPrimary` on the visual colours only the primary rows and
leaves the banded rows falling back to a default — which renders as ugly alternating
navy/blue text that looks like a bug. Letting the theme win also makes the skill
portable: it adopts the palette of whatever report it lands in.

## Schema reference (verified)

Schema verified against Desktop-generated projects under `Refrence Pbi project\` and
the wider `Power Bi Upskill` corpus — **2,777 `visual.json` files**, of which 34 are
`tableEx`, 606 `slicer` and 26 `cardVisual`. Every property below was confirmed present
in Desktop-authored output; none was hand-derived.

- `visualContainerObjects` lives INSIDE the `visual` object, never at file root.
- **`tableEx` verified object → property map:**
  - `grid` — textSize, rowPadding, gridHorizontal, gridVertical, gridHorizontalColor,
    gridVerticalColor, gridHorizontalWeight, gridVerticalWeight, outlineColor,
    outlineStyle, outlineWeight, imageHeight, imageWidth
  - `columnHeaders` — fontColor, fontSize, bold, backColor, autoSizeColumnWidth,
    wordWrap, alignment, outlineStyle, outlineColor, outlineWeight
  - `values` — fontColorPrimary, backColorPrimary, backColorSecondary, fontSize,
    fontFamily, bold, icon, backColor, urlIcon, outlineStyle, outlineWeight.
    **There is no `values.fontColor` and no `values.fontColorSecondary`** (0 occurrences
    in 34 real visuals). Row-banding font colour is not independently settable.
  - `columnWidth` — `value` + `selector.metadata` = `<table>.<column>`; ignored unless
    `columnHeaders.autoSizeColumnWidth` is `false`
  - `columnFormatting`, `total`, `sparklines` also exist
- **Slicer search box = `objects.general[0].properties.selfFilterEnabled: true`**
  (present in 451 of 2,777 visuals). It is **not** `searchEnabled` and not a `search` object.
- Slicer `header`/`items` use **`textSize`**; `visualContainerObjects.title/subTitle` use
  **`fontSize`**. Mixing them is a schema error.
- `cardVisual` query bucket is **`Data`**, not `Values`. `labelDisplayUnits: "1D"` = none.
  The `field-<guid>` shared ids appear only in the three `referenceLabel*` objects — this
  skill **strips those objects entirely**, which sidesteps the id-remapping hazard.
- Canonical white-card chrome (copy verbatim; `dropShadow` has **no `blur`** key — it is
  `shadowBlur`, and `position`/`preset` do not mean what their names suggest):
  `border {show:true, color:#E0E5EC, radius:15D}`,
  `dropShadow {show:true, position:'Outer', preset:'BottomRight', color:#1F3A5F, transparency:85D, shadowBlur:12D, shadowDistance:3D}`.
- TMDL calculated-table columns: `isNameInferred` + bracketed `sourceColumn: [Name]`,
  **no `dataType` line** — a `dataType` line causes "invalid column ID" on load.

> **Never hand-invent a formatting property name.** JSON validity does not imply schema
> validity — `json.load` accepts any key and Desktop only rejects it at open time
> ("An additional property 'x' was included in ..."). This skill's own build hit exactly
> that: `values.fontColor` was written from memory and does not exist. Grep the corpus
> for a visual that already uses the block and clone its exact key set.

## File map (apply in this order)

1. `templates/glossary-table.tmdl` → **CREATE**
   `<Model>.SemanticModel/definition/tables/<GLOSSARY_TABLE>.tmdl`.
   Drop the `MeasureRows` / `ColumnRows` / `TableRows` `VAR` branches the user excluded in
   Step-0 Q1, and remove them from the `UNION` accordingly. If Q2 = hide undocumented,
   wrap the final `SELECTCOLUMNS` in `FILTER(…, [Status] = "Documented")`.
2. **APPEND** `ref table <GLOSSARY_TABLE>` to
   `<Model>.SemanticModel/definition/model.tmdl` — **with the other table refs, BEFORE
   `ref cultureInfo`**, not at end of file.
3. `templates/glossary-measures.tmdl` → **APPEND** into
   `definition/tables/<MEASURES_TABLE>.tmdl` as sibling measures, **before** the hidden
   `column Value` / `partition` block. Keep tab indentation.
4. `templates/visual-subtitle.json` → **CREATE**
   `<Report>.Report/definition/pages/<PAGE_ID>/visuals/<VISUAL_ID_SUBTITLE>/visual.json`.
5. `templates/visual-stat-card.json` → **CREATE once per card** (4 by default:
   Objects listed / Documented / Coverage / Metadata read). Fresh `<VISUAL_ID_CARD>` each.
   If Q2 = hide undocumented, drop the Documented and Coverage cards — they are meaningless
   when the denominator is filtered.
6. `templates/visual-glossary-table.json` → **CREATE**. Column set and widths must match
   Step-0 Q1.
7. `templates/visual-slicer.json` → **CREATE once per filter** chosen in Q4, fresh
   `<VISUAL_ID_SLICER>` each. Add `objects.general[0].properties.selfFilterEnabled: true`
   only on the search-enabled ones (name, folder); omit the whole `general` object otherwise.

**Nothing is written to `page.json`** — PBIR discovers visuals from the folder structure.

## Composition notes

- Canvas 1920×1080; nav rail 72px, top band 68px; content starts x=96.
- Subtitle at `96, 84`, w1100 h28.
- **Four stat cards** at y=124, h104, w356, x = `96 / 476 / 856 / 1236` (20px gutters).
- **Glossary table** at `96, 252`, w1496 h770.
- **Right rail slicers** at x=1624 w252: search y=124 h420, object type y=568 h160,
  folder y=752 h270.
- Column widths inside the table, tuned to real content, total **1451 of 1496** — the
  ~45px slack is the vertical scrollbar:
  `Object Type 105 · Object 250 · Home Table 160 · Category 150 · Definition 636 · Status 150`.
  **Size for the longest VALUE, not the header** — a 120px Status column fits the word
  "Status" but truncates "Not documented" to "Not documente…".
- Theme colors: navy `#1F3A5F` (headings), slate `#5C7185` (body), line `#E0E5EC`,
  card fill `#FFFFFF`. Body text and row banding come from the **theme**, not the visual.
- **This skill adds no navigation.** It fills a page that is expected to already carry
  the report's nav idiom. If the target page is newly created, apply
  `page-layout-navigation` first, and never drop rail buttons onto a tile/landing page.
- Slicers cross-filter the table and the cards, so `Glossary Coverage %` reports coverage
  of the **current selection**, not of the whole model. That is intended — it lets a user
  ask "how well documented is the KPI folder?".

## Validation

1. `json.load` every touched `visual.json`.
2. **Byte-check every touched file for a UTF-8 BOM** and strip it. `json.load` and
   `ConvertFrom-Json` will NOT catch a BOM; Desktop refuses to open the project.
3. Zero leftover `<TOKEN>` strings anywhere under the page folder or the two TMDL files.
4. **Formatting-property sweep** — for every `objects` / `visualContainerObjects` block
   written, confirm each property key appears elsewhere in the report or corpus. A key
   unique to the new visuals is almost certainly invented. Compare individual **keys**
   scoped to the touched visuals, never whole key sets.
5. Layout check on the new visuals only: no overlaps, nothing under the rail (x≥72) or
   the top band (y≥68), nothing past 1920×1080.
6. Every `queryRef` resolves to a real object: `Glossary.<col>` exists in the table TMDL,
   `<MEASURES_TABLE>.<measure>` exists in the measures TMDL.
7. `ref table <GLOSSARY_TABLE>` present in `model.tmdl`.
8. **Open in Desktop and confirm the table actually populates.** A calculated table that
   fails to recalc shows as *empty*, not as an error — `COUNTROWS` returns blank and the
   DMV reports `State = 4` (CalculationNeeded). See *Limitations* for the crash that
   causes this.
9. Confirm the `Category` slicer shows real folder names (e.g. `KPI`) — this is the live
   check that the backslash/forward-slash handling worked.
10. Confirm the Status column is not truncated and row banding looks clean.
11. User verifies in Desktop and screenshots the result as `chart.png`.

## Limitations (state these to the user — they are not bugs to fix)

- **`INFO.VIEW.MEASURES()[DataType]` crashes the engine in a calculated table.** Recalc
  dies with a bare *"An unexpected exception occurred."*; in Desktop it surfaces as a TOM
  `SaveChangesImpl` / `PFE_CRASH` frown dialog **on save**, which looks like file
  corruption rather than a DAX fault. This is undocumented. `[DataType]` on
  `INFO.VIEW.COLUMNS()` is fine — the fault is specific to measures, whose type is only
  resolved once they are evaluated. `[DataType] & ""` still crashes, so casting does not
  help. **This skill therefore uses `[FormatString]` for the measures branch** and names
  the shared column `Type / Format`. Do not "restore" `[DataType]` there.
  *Self-reference is NOT the cause* — a glossary table reading `INFO.VIEW.TABLES()`
  (which includes itself) was tested and works fine. Do not investigate that path.
- **Staleness.** The page reflects metadata as of the last refresh, not as of now. The
  `METADATA READ` card exists to make that visible. In the Service, a description edited
  after the last refresh will not appear until the next one.
- **Calculation items are not listed.** `INFO.CALCULATIONITEMS()` is DAX-query-only and
  cannot be used in a calculated table, so calculation groups' items are silently absent.
- **Perspectives are not respected**; the glossary lists objects regardless of perspective.
- **Hidden objects are excluded** by `NOT [IsHidden]`. Hidden helper measures that are
  nonetheless worth documenting will not appear.
- **DirectQuery / Direct Lake:** calculated tables are not refreshed by default and will
  only reflect model changes after an explicit refresh.
- **Fallback if `INFO.VIEW.*` is unavailable** (older Desktop): the most robust option for
  a PBIP skill is to **parse the TMDL `///` lines at build time** and emit a static table —
  offline, no permissions, no version floor, at the cost of being a snapshot.
  `INFO.MEASURES()` in DAX query view also works but cannot go in a calculated table.

## Universal model conventions (apply in EVERY skill)

- **DAX table names ALWAYS in single quotes**: `'Dataset'[Product]`, `DISTINCT('Dataset'[Product])` — never unquoted, even for single-word names.
- **Table naming**: dimension tables = `Dim_<Name>` (e.g. `Dim_Product`), fact tables = `Fact_<Name>`. Never `<Name>_Dim` or unprefixed.
- TMDL calc tables from `DISTINCT('T'[Col])`: column def needs `isNameInferred` + `sourceColumn: T[Col]` (qualified, unquoted in sourceColumn metadata only), no `dataType` line — else "invalid column ID" on load.
- Measure names ASCII-only (use `UNICHAR()` for arrows); color measures return hex literals only; `Measures` is reserved — use `_Measures`.
- **Every measure the skill creates MUST carry a TMDL description** (`/// text` line directly above the `measure` declaration): one or two plain-English sentences covering what it returns, key behavior (e.g. reset/filter semantics), and the pattern source. Users may never run the measure-description skill, so descriptions must ship with the skill itself.
- Period-over-period logic uses continuous Index columns (Month Index = Y*12+M, Quarter Index = Y*4+Q, Week Index = QUOTIENT(INT(date)-INT(DATE(2000,1,3)),7)) — never `Sort - 1` arithmetic (breaks at period boundaries).
