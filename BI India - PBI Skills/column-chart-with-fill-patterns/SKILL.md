# column-chart-with-fill-patterns

Goal: add a "column chart" built from a Power BI **matrix (pivotTable) visual whose single value is an SVG ImageUrl measure** — each matrix column renders as one vertical bar whose interior fill is switchable between five patterns (solid fill, no fill, hatch left-to-right, vertical lines, hatch right-to-left). Pattern switching is driven by a disconnected calculated table (`ct_fill_patterns`) exposed as a single-select button slicer, so end users flip the fill style of the whole chart with one click. Works with any dimension (one or two hierarchy levels) and any base measure; bars are normalized against the max value at the active hierarchy level, carry a bold value label on top, a tinted background track, and an optional custom report-page tooltip showing percent-of-group / percent-of-total. The value for the user: a print-friendly, colorblind-friendly, presentation-grade column chart look that a native column chart cannot produce.

### Design Target
![Design target — reproduce this exact look](chart.png)
The output MUST visually match `chart.png` (layout, colors, fonts, spacing,
slicer arrangement, toggle styling). View this image with the view tool BEFORE building.

## Prerequisites (confirm each with the user before applying)

- Project is saved in **PBIP format with TMDL semantic model** (definition folder, tables as `.tmdl` files) and **PBIR report** (pages/visuals as `.json` files).
- A **dimension table** exists with the categorical column(s) to plot — one level, or two levels (outer + inner, e.g. Category → Sub Category). Naming convention `Dim_<Name>`.
- A **base measure** exists that returns the numeric value per dimension member (e.g. a `SUM` over the fact table). If it does not exist, create it first as a plain measure in the measures table; this skill does not template the base measure.
- A **measures home table** exists (e.g. `_Calculations`). If it must be created, it also needs an entry in the model's `PBI_QueryOrder` annotation and a `ref table` line in `model.tmdl` — reserved name `Measures` is forbidden, use `_Measures`/`_Calculations`.
- (Optional, for per-member bar colors) the dimension table has a **hex color column** (e.g. `Color Category` holding values like `#58508D`). Without it, a single fixed hex color is used for all bars.
- A **target report page** exists with enough room for the matrix (the reference layout uses roughly 1146×597 px on a 1280×720 page) and, if interactive switching is wanted, a slim vertical strip (~35×177 px) for the pattern slicer.
- Power BI Desktop recent enough to support the **button slicer** (`advancedSlicerVisual`) and **Card (new)** (`cardVisual`) — any 2024+ release.

## Setup questions — ask the user first (Step 0)

Ask one at a time (ask_user). Scan the model first and present real candidates — never assume.

1. **Which dimension do you want to show?** List the model's dimension tables and their categorical columns. Then ask: *one level or two levels?* If two, which column is the outer level (`<LEVEL1_COLUMN>`) and which the inner (`<LEVEL2_COLUMN>`)? One level → use the single-level measure templates and drop the second Columns projection from the matrix (see File map). Two levels → use the two-level templates.
2. **Which measure/calculation do you want to view?** List existing measures; the pick becomes `<BASE_MEASURE>`. Also ask which table hosts new measures (`<MEASURES_TABLE>`) and what number format the bar label should use (`<VALUE_FORMAT>`, offer `#,0`, `#,0.0`, `0.0%`, `$#,0`).
3. **Which fill pattern do you need — fixed, or switchable on the report?**
   - Offer the five patterns: `0` Fill (■), `1` No fill (▢), `2` Hatch left-to-right (▨), `3` Vertical lines (▥), `4` Hatch right-to-left (▧).
   - **Switchable (as in the reference report):** build the `ct_fill_patterns` table AND the button slicer; ask which pattern should be pre-selected (`<DEFAULT_PATTERN_ID>` + matching `<DEFAULT_PATTERN_ICON>`).
   - **Fixed:** build the `ct_fill_patterns` table but SKIP the slicer visual; the chosen pattern id becomes `<DEFAULT_PATTERN_ID>` (the measure falls back to it when nothing is selected).
4. **Bar color** — does the dimension have a hex color column to color bars per member? If yes, `<BAR_COLOR_EXPR>` = `SELECTEDVALUE('<DIM_TABLE>'[<COLOR_COLUMN>])`; if no, ask for one hex and set `<BAR_COLOR_EXPR>` to that quoted literal. Also ask for the report accent color `<ACCENT_COLOR>` used by column headers, title and slicer chrome (default `#58508D`).
5. **Custom tooltip?** If yes, create the tooltip measure, tooltip page and tooltip card, and bind the page to the matrix. If no, omit those three artifacts and the matrix's `visualTooltip` block (see File map).
6. **Target page and placement** — which existing page hosts the matrix (and slicer), and where (position/size tokens). Present the page's free canvas area.

## Tokens

| Token | Meaning | Example value |
|---|---|---|
| `<MEASURES_TABLE>` | Measures home table hosting the new measures | `_Calculations` |
| `<BASE_MEASURE>` | Existing base measure name, no brackets | `#purchases` |
| `<SVG_MEASURE>` | Name of the SVG bar measure the skill creates (ASCII only) | `#svg_bar` |
| `<TOOLTIP_MEASURE>` | Name of the tooltip text measure (tooltip mode only) | `#tooltip` |
| `<DIM_TABLE>` | Dimension table name | `Dim_Category` |
| `<LEVEL1_COLUMN>` | Outer (or only) categorical column | `Category` |
| `<LEVEL2_COLUMN>` | Inner categorical column (two-level mode only) | `Sub Category` |
| `<BAR_COLOR_EXPR>` | Complete DAX expression returning a hex color string for the bar | `SELECTEDVALUE('Dim_Category'[Color Category])` or `"#58508D"` |
| `<DEFAULT_PATTERN_ID>` | Pattern id (0–4) used when no slicer selection exists; written as an untyped integer inside `SELECTEDVALUE`'s alternate | `0` |
| `<DEFAULT_PATTERN_ICON>` | Icon glyph of the pre-selected pattern in the slicer filter; DAX text literal, single-quoted in the Literal value | `■` (so the Literal value is `'■'`) |
| `<VALUE_FORMAT>` | FORMAT string for the value label on top of each bar | `#,0` |
| `<ACCENT_COLOR>` | Hex accent for matrix column headers, title, slicer font/selected fill | `#58508D` |
| `<SUBTITLE_COLOR>` | Hex for the matrix subtitle text | `#1a1a1a` |
| `<SVG_H>` | SVG viewport height in px; MUST equal the matrix `grid.imageHeight` | `440` |
| `<SVG_W>` | SVG viewport width in px; MUST equal the matrix `grid.imageWidth` | `100` |
| `<MATRIX_TITLE>` | Matrix title text (depends on Step-0 picks — name the measure and dimension) | `Purchases per Category and Sub category` |
| `<MATRIX_SUBTITLE>` | Matrix subtitle text; in fixed-pattern mode do NOT mention switching | `Feel free to switch between the different fill patterns` |
| `<TOOLTIP_PAGE_ID>` | Tooltip page name — fresh 20-char lowercase hex | `23fc0883b2774660335c` |
| `<MATRIX_VISUAL_ID>` | Matrix visual name — fresh 20-char lowercase hex | `bb7937241e702860168d` |
| `<SLICER_VISUAL_ID>` | Slicer visual name — fresh 20-char lowercase hex | `b4924d9006230d9b8036` |
| `<TOOLTIP_CARD_ID>` | Tooltip card visual name — fresh 20-char lowercase hex | `ada8cb98654c60d0c8bb` |
| `<SLICER_FILTER_ID>` | filterConfig filter name in the slicer — fresh 20-char hex | `ecf7266325733bb94d3d` |
| `<LT_01>`…`<LT_08>` | lineageTags — fresh GUID each | `884875ed-f781-4ac6-8f4b-fd535a9ed538` |
| `<MATRIX_X>` `<MATRIX_Y>` `<MATRIX_W>` `<MATRIX_H>` `<MATRIX_Z>` `<MATRIX_TAB>` | Matrix position / size / z-order / tabOrder | `67`, `107`, `1146`, `597`, `1000`, `1000` |
| `<SLICER_X>` `<SLICER_Y>` `<SLICER_W>` `<SLICER_H>` `<SLICER_Z>` `<SLICER_TAB>` | Slicer position / size / z-order / tabOrder | `32`, `308`, `35`, `177`, `0`, `0` |
| `<PBIR_VISUAL_SCHEMA>` | visualContainer schema version already used by the host report — copy from an existing visual.json | `https://developer.microsoft.com/json-schemas/fabric/item/report/definition/visualContainer/2.11.0/schema.json` |
| `<PBIR_PAGE_SCHEMA>` | page schema version already used by the host report | `https://developer.microsoft.com/json-schemas/fabric/item/report/definition/page/2.1.0/schema.json` |

Notes on tokenized literals: `<DEFAULT_PATTERN_ID>` is a whole number — it is used bare in DAX (no `L` suffix inside DAX source). `<DEFAULT_PATTERN_ICON>` lands inside a PBIR `Literal` as a single-quoted text literal. `<SVG_H>`/`<SVG_W>` appear bare in DAX but with a `D` suffix in the matrix grid properties (`440D`) — the templates already carry the suffixes; only substitute the number.

## How the mechanism works (do not simplify)

- **The "column chart" is a matrix, not a chart.** The dimension level(s) go on the matrix **Columns** bucket; the only Values field is the SVG measure. Each matrix cell therefore renders one image = one column of the chart, and the matrix column headers double as the category axis labels. `subTotals` are disabled on both axes so no extra total bar appears.
- **The SVG measure** (`dataCategory: ImageUrl` — load-bearing; without it the matrix shows the raw string) draws a fixed viewport of `<SVG_W>`×`<SVG_H>` px containing: a 10 %-opacity full-height background rect (the "track"), the bar rect anchored to the bottom, a bold value label at the top, and a 2 px baseline. Bar height = `<SVG_H>` × value ÷ max-value, so **all bars share one scale**.
- **Max-value normalization is level-aware** (two-level mode): `ISINSCOPE('<DIM_TABLE>'[<LEVEL2_COLUMN>])` detects whether the cell is a leaf; the max is computed with `MAXX(DISTINCT(level column), [base measure])` under `REMOVEFILTERS('<DIM_TABLE>')` so every bar is compared against the global max at its own level. This looks redundant ("why not just MAXX(ALL...)") but the `REMOVEFILTERS` + `DISTINCT` pair is what keeps the scale stable when report filters or the matrix column context are active — do not "optimize" it away.
- **Pattern switching is the disconnected-table trick.** `ct_fill_patterns` (`id`, `name`, `icon`) has NO relationships. The button slicer sets a filter on it; the measure reads `SELECTEDVALUE('ct_fill_patterns'[id], <DEFAULT_PATTERN_ID>)` and a `SWITCH` maps the id to the `fill` attribute: solid color, `none`, or `url(#pat2|#pat3|#pat4)` referencing three `<pattern>` defs (diagonal ↗ hatch, vertical bars, diagonal ↘ hatch) declared in `<defs>`. All three pattern defs are emitted in every SVG even though at most one is referenced — that is intentional (keeps the string static except for the fill attribute); keep them.
- The **`SELECTEDVALUE` alternate result** is what makes fixed-pattern mode work with the identical measure: no slicer → no filter → alternate id used. The slicer itself uses `strictSingleSelect` plus a default-selection filter on `icon` so exactly one pattern is always active in switchable mode.
- **Matrix `grid.imageHeight`/`imageWidth` must equal the SVG viewport** (`<SVG_H>`/`<SVG_W>`). If they diverge the browser scales the image and the 16 px label font and 2 px strokes go blurry.
- **Tooltip (optional):** a tiny hidden `Tooltip`-type page (290×30, `HiddenInViewMode`) carries one Card (new) visual bound to `<TOOLTIP_MEASURE>`, which builds a "Percent of <group>: x % | Percent of total: y %" string via `REMOVEFILTERS` at the two scopes. The matrix binds it through `visualContainerObjects.visualTooltip.section` = the tooltip page name.

## Schema reference (verified)

Verified against the Desktop-generated reference project `End\Column chart with fill patterns.Report` / `.SemanticModel` in this workspace (PBIR visualContainer schema 2.11.0, page schema 2.1.0, TMDL).

- `visualContainerObjects` lives INSIDE the `visual` object, never at file root.
- The matrix is `visualType: "pivotTable"`; buckets are `Columns` and `Values` under `query.queryState`; `nativeQueryRef` is the bare field name, `queryRef` is `Table.Field`.
- The button slicer is `visualType: "advancedSlicerVisual"`; its default selection is BOTH an `objects.general.filter` (Version 2 `In` condition on `ct_fill_patterns[icon]`) AND a `filterConfig.filters` entry of type `Categorical` — keep the pair.
- Slicer selected-state styling uses selector `{"id": "selection:selected"}`, hover uses `{"id": "interaction:hover"}`, base uses `{"id": "default"}`.
- `layout.orientation: 1D` = vertical; `maxTiles: 5L` shows all five patterns as one column of cards.
- Matrix image sizing lives in `objects.grid` → `imageHeight`/`imageWidth` with `D`-suffixed literals.
- Tooltip page: `"type": "Tooltip"`, `"visibility": "HiddenInViewMode"`, `displayOption: "ActualSize"`; matrix side is `visualContainerObjects.visualTooltip` with `show: true` and `section: '<TOOLTIP_PAGE_ID>'` (single-quoted literal).
- Card (new) is `visualType: "cardVisual"` with the measure under the `Data` bucket and `objects.label.show=false` per `{"id":"default"}` selector.
- `dropShadow` keys are `show, position, preset, color, transparency, shadowBlur, shadowDistance, shadowSpread, angle` — there is no `blur` key; copy existing blocks, never reason about the names.
- TMDL calculated table from `DATATABLE(...)`: partition `mode: import`, `source =` with the DAX indented one extra tab; columns carry `isNameInferred` + `sourceColumn: [col]` (bracketed, table-less for DATATABLE outputs) and NO `dataType` line.
- Never hand-invent a formatting property name. JSON validity does not imply schema validity — grep the host project for a visual already using the block and clone its exact key set; if none exists, build it once in Desktop, save, and read the JSON back.
- Desktop cruft stripped from the captured matrix and NOT shipped in the template: the whole `objects.columnWidth` array (cached per-column widths referencing a stale `Dim_Category 2` entity) and the page-background image reference. Do not re-add them.

## File map (apply in this order)

1. `templates/ct_fill_patterns.tmdl` → CREATE `<project>.SemanticModel\definition\tables\ct_fill_patterns.tmdl`. Also APPEND `ref table ct_fill_patterns` to `model.tmdl`'s ref list (calculated table — do NOT add it to `PBI_QueryOrder`). Apply in both switchable and fixed modes.
2. `templates/measure_svg_bar_two_level.tmdl` → APPEND into `<project>.SemanticModel\definition\tables\<MEASURES_TABLE>.tmdl` as a sibling measure BEFORE the `partition` block. **Two-level mode only.**
3. `templates/measure_svg_bar_single_level.tmdl` → same destination and placement. **Single-level mode only** (mutually exclusive with 2).
4. `templates/measure_tooltip_two_level.tmdl` → same destination and placement. **Tooltip + two-level mode only.**
5. `templates/measure_tooltip_single_level.tmdl` → same destination and placement. **Tooltip + single-level mode only.**
6. `templates/page_tooltip.json` → CREATE `<project>.Report\definition\pages\<TOOLTIP_PAGE_ID>\page.json`. Also APPEND `<TOOLTIP_PAGE_ID>` to `pageOrder` in `pages.json` (never make it `activePageName`). **Tooltip mode only.**
7. `templates/visual_tooltip_card.json` → CREATE `<project>.Report\definition\pages\<TOOLTIP_PAGE_ID>\visuals\<TOOLTIP_CARD_ID>\visual.json`. **Tooltip mode only.**
8. `templates/visual_matrix_svg_columns.json` → CREATE `<project>.Report\definition\pages\<TARGET_PAGE_ID>\visuals\<MATRIX_VISUAL_ID>\visual.json`. Mode-dependent omissions: **single-level mode** — delete the second projection object (the `<LEVEL2_COLUMN>` one) from `queryState.Columns.projections`; **no-tooltip mode** — delete the whole `visualTooltip` array from `visualContainerObjects`.
9. `templates/visual_pattern_slicer.json` → CREATE `<project>.Report\definition\pages\<TARGET_PAGE_ID>\visuals\<SLICER_VISUAL_ID>\visual.json`. **Switchable mode only** — skip entirely in fixed-pattern mode.

## Composition notes

- Reference layout (1280×720 page, FitToPage): matrix at x≈67 y≈107, 1146×597, z 1000; pattern slicer hugging its left edge at x≈32 y≈308, 35×177, z 0 — a slim vertical strip of five icon cards vertically centered against the matrix. On a 1920×1080 canvas with the standard grid (nav rail 72 px, header 68 px, content from x=96 y=90) scale positions proportionally and keep the slicer-left-of-matrix pairing.
- The slicer is chromeless: no title, no background, no border, no visual header, zero container padding — it should read as part of the chart, not as a separate widget.
- The matrix carries the composition's title and subtitle (`<MATRIX_TITLE>` / `<MATRIX_SUBTITLE>`), left-aligned, title 17 pt in `<ACCENT_COLOR>`, subtitle 13 pt in `<SUBTITLE_COLOR>`; matrix background transparency 50 %.
- Column headers are centered, Segoe UI Semibold 11 pt in `<ACCENT_COLOR>` — they are the chart's category axis, so keep `wordWrap` off and `autoSizeColumnWidth` on.
- Interactions: the slicer must keep filtering the matrix (default interaction — do not edit interactions to "none"). The matrix's own cross-highlight to other visuals is unaffected.
- Bars are colored per dimension member when a color column exists (`<BAR_COLOR_EXPR>`); the slicer chrome and headers stay on `<ACCENT_COLOR>`. Reference palette: accent `#58508D`, subtitle `#1a1a1a`, tooltip card background `#1A1A1A` with `#F5F5F5` text.
- The reference report's decorative page background image and the big textbox heading are project-specific and are NOT part of this skill.

## Validation

- `json.load` every touched `.json` file; parse-check every touched `.tmdl` (at minimum re-read and eyeball indentation — one tab per nesting level, DAX source indented one extra tab under `source =` / the measure `=`).
- Byte-check every touched file for a UTF-8 BOM and strip it (PBIP requires UTF-8 without BOM — Desktop refuses to open the project otherwise, and `json.load`/`ConvertFrom-Json` will NOT catch it). Never write PBIP files with PowerShell `Set-Content`/`Out-File`/`>` — on PowerShell 5.1 they all emit a BOM. Use the edit/create tools, Python `open(..., encoding="utf-8")`, or `[System.IO.File]::WriteAllText($p, $t, (New-Object System.Text.UTF8Encoding($false)))`.
- Run the formatting-property sweep: for every `objects` / `visualContainerObjects` block written, check whether the build introduced any property key that appears nowhere else in the report. Compare individual keys, scoped to the visuals the build touched — a key unique to the new visuals is almost always invented and will be rejected at open time.
- No leftover tokens: grep the written files for `<` + upper-snake; also grep for reference-project names (`Purchase`, `Dim_Category`, `#purchases`, `58508D` unless chosen) that must not survive tokenization.
- PBIP opens in Desktop with no errors; the model refreshes.
- Behaviour checks: every bar scales to the same max within its level (the tallest bar at each level touches the top of the track); the value label matches `<VALUE_FORMAT>`; switching each of the five slicer cards changes ONLY the bar interior (solid → empty → ↗ hatch → vertical → ↘ hatch) while outline, label and track stay put; in fixed mode the default pattern renders with no slicer present; two-level mode: drilling/expanding keeps bars normalized per level; blank/zero values render an empty track with a `0` label, not a broken image; tooltip (if built) shows the percent string on hover and the tooltip page stays hidden in view mode.
- User verifies in Desktop and screenshots the result as `chart.png` into this skill folder.

## Universal model conventions (apply in EVERY skill)

- **DAX table names ALWAYS in single quotes**: `'Dataset'[Product]`, `DISTINCT('Dataset'[Product])` — never unquoted, even for single-word names.
- **Table naming**: dimension tables = `Dim_<Name>` (e.g. `Dim_Product`), fact tables = `Fact_<Name>`. Never `<Name>_Dim` or unprefixed.
- TMDL calc tables from `DISTINCT('T'[Col])`: column def needs `isNameInferred` + `sourceColumn: T[Col]` (qualified, unquoted in sourceColumn metadata only), no `dataType` line — else "invalid column ID" on load.
- Measure names ASCII-only (use `UNICHAR()` for arrows); color measures return hex literals only; `Measures` is reserved — use `_Measures`.
- **Every measure the skill creates MUST carry a TMDL description** (`/// text` line directly above the `measure` declaration): one or two plain-English sentences covering what it returns, key behavior (e.g. reset/filter semantics), and the pattern source. Users may never run the measure-description skill, so descriptions must ship with the skill itself.
- Period-over-period logic uses continuous Index columns (Month Index = Y*12+M, Quarter Index = Y*4+Q, Week Index = QUOTIENT(INT(date)-INT(DATE(2000,1,3)),7)) — never `Sort - 1` arithmetic (breaks at period boundaries).
