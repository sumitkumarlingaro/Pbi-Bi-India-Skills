# rank-change-chart

## Goal

Adds a **rank movement analysis** to a report page: a matrix that ranks a business entity by a base measure, shows the rank it held in a comparison period, and flags the positions gained or lost with a colour-coded arrow badge — paired with an inverted-axis **bump chart** that plots how those ranks crossed over time. A dynamic **Top N** what-if slider limits both visuals to the leaders, and (when the user picks more than one level) a **Rank Level field parameter** lets report consumers swap, add or remove the matrix hierarchy levels at runtime without touching DAX. The result answers "who is winning, who is slipping, and by how much" in one glance.

### Design Target
![Design target — reproduce this exact look](chart.png)
The output MUST visually match `chart.png` (layout, colors, fonts, spacing,
slicer arrangement, toggle styling). View this image with the view tool BEFORE building.

## Prerequisites (confirm each with the user before applying)

- Report is in **PBIP / TMDL + PBIR** format (`definition/tables/*.tmdl`, `definition/pages/<id>/visuals/<id>/visual.json`).
- A **marked date table** (`dataCategory: Time`) with a `Date` column and a period column to slice on (`Year`, or `Month`/`Quarter` for a shorter comparison). Needed for `SAMEPERIODLASTYEAR`/`DATEADD`.
- The fact table holds **at least two periods of data** — with one period the comparison rank is always blank.
- A **base measure** to rank by (e.g. a total demand/sales/value measure). Auto-created only if the user names a column to sum.
- A **measures home table** (convention: `_Measures`).
- **Dimension tables** for the ranking levels. A level may live on the fact table, but a level that gets its own `Dim_` table (via `DISTINCT('Fact'[Col])`) ranks more predictably — the skill can create one.
- A **target page** with free canvas space for a matrix + a chart (roughly 1480×420) and a right-hand slicer rail.
- Desktop version that supports **field parameters** (Aug 2021+) and **numeric range what-if parameters**.

## Setup questions — ask the user first (Step 0)

Scan the model first and offer REAL candidates. Ask one at a time with `ask_user`.

1. **Which entity is the primary thing being ranked?** — list the dimension tables/columns found (e.g. Product, Customer, Store, Warehouse). This becomes the lowest level `<LEVEL_LOW_*>` and the bump-chart legend.
2. **Which measure determines the ranking?** — list the real measures found in the measures table. → `<BASE_MEASURE>`.
3. **Which levels should the matrix be able to rank?** (multi-select from the model's dimension columns.)
   - If the user picks **one** level → bind that column directly, **do NOT create the field-parameter table or the Rank Level slicer**.
   - If the user picks **two or more** → create `<LEVEL_TABLE>` and the Rank Level slicer. Ask which levels should be pre-selected (coarsest + lowest is the sensible default).
4. **What is the comparison period?** — Previous year (`SAMEPERIODLASTYEAR`) / Previous quarter / Previous month (`DATEADD(...,-1,...)`) / user-selected. → `<PRIOR_PERIOD_SHIFT>` and `<PERIOD_COLUMN>`.
5. **How should movement be rendered?** — Matrix only / Bump chart only / **Both** (default). Both is recommended: the matrix quantifies, the chart shows crossovers.
6. **Should a Top N limit apply?** — offer a dynamic what-if slider (recommended) vs a fixed visual-level Top N vs no limit. If dynamic, ask for **min / max / step / default** (e.g. 1–50 step 1, default 10).
7. **Which page, and where?** — list real pages with their ids; then confirm positions.
8. **Titles/subtitles** — offer defaults ("<Entity> Rank Movement vs Last Year", "Rank Trend Over Time") or let the user supply their own.

## Tokens

| Token | Meaning | Example value |
|---|---|---|
| `<MEASURES_TABLE>` | Home table for measures | `_Measures` |
| `<DISPLAY_FOLDER>` | Display folder for the new measures | `KPI\Ranking` |
| `<BASE_MEASURE>` | Measure the ranking is based on | `Total Demand` |
| `<DATE_TABLE>` | Marked date table | `Calendar_Lookup` |
| `<PERIOD_COLUMN>` | Column the period slicer uses | `Year` |
| `<PRIOR_PERIOD_SHIFT>` | Time-shift filter for the comparison rank | `SAMEPERIODLASTYEAR ( 'Calendar_Lookup'[Date] )` |
| `<LATEST_PERIOD_LITERAL>` | Newest period value in the data, written as a **typed** DAX literal for the slicer default. Whole-number column → digits plus an `L` suffix. Text column → the value wrapped in single quotes. Getting this wrong makes Desktop drop the default selection silently. | `2019L` (integer `Year`) / `'Q4 2019'` (text `Quarter`) |
| `<LEVEL_1_TABLE>` / `<LEVEL_1_COLUMN>` / `<LEVEL_1_LABEL>` | Coarsest ranking level | `Dataset` / `Category` / `Category` |
| `<LEVEL_n_TABLE>` / `<LEVEL_n_COLUMN>` / `<LEVEL_n_LABEL>` | Repeat per middle level, `n` = 2..N-1 | `Dim_Warehouse` / `Warehouse` / `Warehouse` |
| `<LEVEL_LOW_TABLE>` / `<LEVEL_LOW_COLUMN>` / `<LEVEL_LOW_LABEL>` | **Lowest (finest) level** — bump-chart legend | `Dim_Product` / `Product` / `Product` |
| `<LEVEL_LOW_ORDER>` | Sort order of the lowest level in the parameter table | `3` |
| `<LEVEL_COUNT>` | Number of levels pre-selected in the matrix | `4` |
| `<LEVEL_TABLE>` | Field-parameter table name (only when >1 level) | `Rank Level` |
| `<LEVEL_DEFAULT_OUTER>` / `<LEVEL_DEFAULT_INNER>` | Pre-selected slicer literals, NAMEOF-style tripled quotes | `'''Dataset''[Category]'` |
| `<RANK_MEASURE>` | Level-aware rank measure | `Demand Rank` |
| `<RANK_PRIOR_MEASURE>` | Rank in the comparison period. Suffix it to match the comparison the user picked — `LY` for last year, `PQ` for previous quarter, `PM` for previous month. | `Demand Rank PQ` |
| `<RANK_CHANGE_MEASURE>` | Signed positions gained/lost | `Demand Rank Change` |
| `<RANK_LABEL_MEASURE>` | Arrow badge text | `Demand Rank Change Label` |
| `<RANK_COLOR_MEASURE>` | Hex colour driving conditional formatting | `Demand Rank Change Color` |
| `<RANK_COL_HEADER>` | Matrix header for the current-period rank column | `Rank CQ` |
| `<RANK_PRIOR_COL_HEADER>` | Matrix header for the comparison-period rank column | `Rank PQ` |
| `<CHANGE_COL_HEADER>` | Matrix header for the movement badge column | `Change` |
| `<RANK_SWITCH_BRANCHES>` | Generated `ISINSCOPE`/`RANKX` pairs, finest → coarsest | see `rank-switch-branch.tmdl-snippet` |
| `<COLOR_UP>` / `<COLOR_DOWN>` / `<COLOR_NEUTRAL>` | Movement colours | `#2E9E5B` / `#D64545` / `#5C7185` |
| `<TOPN_TABLE>` | What-if parameter table | `Top N Products` |
| `<TOPN_VALUE_MEASURE>` | `SELECTEDVALUE` measure on that table | `Top N Products Value` |
| `<TOPN_MIN>` / `<TOPN_MAX>` / `<TOPN_STEP>` / `<TOPN_DEFAULT>` | `GENERATESERIES` bounds + fallback | `1` / `50` / `1` / `10` |
| `<TOPN_FILTER_MEASURE>` | 1/0 visual filter for the matrix | `Top N Rank Filter` |
| `<TOPN_FILTER_TREND_MEASURE>` | 1/0 visual filter for the trend chart | `Top N Rank Filter Overall` |
| `<MATRIX_ID>` / `<BUMP_ID>` / `<TOPN_SLICER_ID>` / `<PERIOD_SLICER_ID>` / `<LEVEL_SLICER_ID>` | Fresh 20-char lowercase hex visual names | `5e9d24b7c1f30a86d452` |
| `<MATRIX_X/Y/W/H>` etc. | Position + size per visual (bare numbers, not strings) | `96` / `630` / `728` / `420` |
| `<MATRIX_TITLE>` / `<MATRIX_SUBTITLE>` / `<BUMP_TITLE>` / `<BUMP_SUBTITLE>` | Visual titles | `Demand Rank Movement vs Last Year` |
| `<TOPN_SLICER_HEADER>` / `<PERIOD_SLICER_HEADER>` / `<LEVEL_SLICER_HEADER>` | Slicer headers | `Top N Products` |
| `<LT_01>` … `<LT_23>` | Fresh GUID per lineageTag | `5a2b7c10-9d31-4e88-a1f0-6c4e02d51001` |
| `<PBI_ID_1>` / `<PBI_ID_2>` | Fresh 32-char hex `annotation PBI_Id` | `3f1c8a2071d44e059b6a2c5e10a4d704` |

## How the mechanism works (do not simplify)

**1. One rank measure, every level.** `<RANK_MEASURE>` is a single `SWITCH(TRUE(), ISINSCOPE(...) , RANKX(ALLSELECTED(...)))` chain. `ISINSCOPE` is what makes it level-aware; a hard-coded `RANKX` on one column goes **blank at every other level** of a matrix, which is the classic bug this design removes.

- The branches **must be ordered finest → coarsest**. `ISINSCOPE` is TRUE for *every* level currently in scope, so `SWITCH` returns the first match. Field-parameter selections are rendered in the parameter table's **sort order**, so listing branches in reverse sort order guarantees the innermost level always wins.
- `ALLSELECTED(<table>[<column>])` removes the filter on **that column only**. Every other filter — including the parent row of a matrix — survives. That is why an expanded product row automatically ranks *within its category* with no extra measure. Do not "simplify" it to `ALL()`; that would silently turn every nested rank into a global rank.
- The `NOT ISBLANK(CurrentValue)` guard stops members with no data from being ranked into the list.

**2. The comparison rank reuses the same measure.** `<RANK_PRIOR_MEASURE>` is `CALCULATE([<RANK_MEASURE>], <PRIOR_PERIOD_SHIFT>)`. Because the inner `ALLSELECTED` only touches the entity column, the shifted date filter survives and the whole ranking is genuinely recomputed for the prior period — it is not the current ranking with old numbers.

**3. Movement is rendered as text, coloured by a measure.** `<RANK_LABEL_MEASURE>` builds the badge with `UNICHAR(9650)` / `UNICHAR(9660)` / `UNICHAR(8211)` so **measure names and DAX stay ASCII**. `<RANK_COLOR_MEASURE>` returns bare hex strings and is bound to the matrix font colour — it is deliberately **not** placed in the visual. PBIR has no gradient/rule serialization for matrix cells; measure-bound colour is the only reliable route.

**4. Top N is a what-if parameter, not a visual filter.** `GENERATESERIES` + `SELECTEDVALUE` gives a slider; `<TOPN_FILTER_MEASURE>` compares the rank to it and returns 1/0, applied as an Advanced visual-level filter `= 1`. Two variants exist and both are load-bearing:
- `<TOPN_FILTER_MEASURE>` for the matrix — evaluated in the row's own context.
- `<TOPN_FILTER_TREND_MEASURE>` wraps it in `ALLSELECTED('<DATE_TABLE>')` for the bump chart. Without it the filter is re-evaluated at **every point on the time axis**, so members drop in and out and the lines visibly break apart.

**5. Field parameters go in `Rows`, never in `Series`.** The matrix binds `<LEVEL_TABLE>` to `queryState.Rows.fieldParameters` with `length: <LEVEL_COUNT>`, so every selected level renders. The bump chart's `Series` bucket is a **fixed real column — always `<LEVEL_LOW_*>`**. A field parameter with `length: 1` resolves to the *first* item in sort order (the coarsest level), so a parameter-bound legend silently plots the wrong grain.

**6. The period slicer must not touch the trend chart.** A single-period selection would collapse the bump chart to one dot. `page.json` `visualInteractions` sets `<PERIOD_SLICER_ID> → <BUMP_ID>` to `NoFilter`, so the matrix reflects the selected period while the chart keeps its full history. The selected period's points on the chart then reconcile exactly with the matrix.

**7. The "latest period" default is static and type-sensitive.** PBIR has no auto-select primitive. The builder reads the newest period value from the data and writes it as a literal into the slicer's `objects.general[0].properties.filter` `In` condition. The literal must match the column's data type: `"2019L"` for a whole-number `Year`, `"'Q4 2019'"` for a text `Quarter`. A mistyped literal is not an error — Desktop just opens with nothing selected. Re-run the skill (or edit the literal) when the data rolls forward.

**8. Inverted value axis.** `objects.valueAxis[0].properties.invertAxis = true` puts rank 1 at the top — without it the chart reads upside-down.

## Schema reference (verified)

Verified against Desktop-generated PBIP output (`Refrence Pbi project\`) and re-serialized by Desktop after user testing.

- `visualContainerObjects` lives **INSIDE** the `visual` object, never at file root.
- Matrix/table cell colours: `objects.values[0]` = `{"properties": {"fontColorPrimary": {"solid": {"color": {"expr": {"Measure": {...}}}}}}, "selector": {"data": [{"dataViewWildcard": {"matchingOption": 1}}], "metadata": "<MEASURES_TABLE>.<RANK_LABEL_MEASURE>"}}`. The `metadata` key **must stay** — it is what scopes the colour to one column. A second `objects.values` entry (no selector) carries the base font/size/banding. Measure-driven `dataPoint` fill on charts is the opposite: keep the wildcard, **drop** `metadata`.
- Advanced measure filter: `filterConfig.filters[]` with `type: "Advanced"`, `filter.From[] = [{Name, Entity, Type: 0}]`, `Where[].Condition.Comparison` (`ComparisonKind: 0` = equals), `Right.Literal.Value = "1L"`.
- Field parameter in a visual: `queryState.<bucket>.fieldParameters = [{parameterExpr: <param column>, index: 0, length: <n>}]`, a **sibling of `projections`**; the projections themselves are the currently-resolved REAL fields, not the parameter column.
- Field-parameter table = 3 columns: visible (`sourceColumn: [Value1]`, `sortByColumn` Order, `relatedColumnDetails/groupByColumn` → Fields column), hidden Fields (`[Value2]`, `extendedProperty ParameterMetadata = {"version":3,"kind":2}`), hidden Order (`[Value3]`); calculated partition of `("Label", NAMEOF('T'[Col]), n)` tuples. **Both** `relatedColumnDetails` and `ParameterMetadata` are required.
- Numeric what-if table: single column with `extendedProperty ParameterMetadata = {"version":3,"kind":0}` + `sourceColumn: [Value]`, calculated partition `GENERATESERIES(min, max, step)`.
- Slicer default selection: `objects.general[0].properties.filter` with an `In` condition. Field-parameter slicers target the **hidden `… Fields` column** with a NAMEOF-style tripled-quote literal, e.g. `'''Dataset''[Category]'`.
- Slicer `header`/`items` use **`textSize`**; `visualContainerObjects.title/subTitle` use **`fontSize`**. Mixing them = Desktop schema error.
- Page interactions: `page.json` → `"visualInteractions": [{"source": "<id>", "target": "<id>", "type": "NoFilter"}]`, sibling of `width`/`height`.
- New tables need `ref table '<name>'` in `model.tmdl`, placed **with** the other table refs (before `ref cultureInfo`).
- Visual ids: 20-char lowercase hex; a fresh `lineageTag` GUID per object.

## File map (apply in this order)

1. `templates/topn-parameter-table.tmdl` → **CREATE** `<Model>.SemanticModel/definition/tables/<TOPN_TABLE>.tmdl`. Omit entirely if the user chose no Top N limit.
2. `templates/rank-level-parameter-table.tmdl` → **CREATE** `.../tables/<LEVEL_TABLE>.tmdl`. **Only when the user picked more than one level** in Q3.
3. `.../definition/model.tmdl` → **APPEND** a `ref table '<name>'` line for each table created above, alongside the existing table refs.
4. `templates/rank-switch-branch.tmdl-snippet` → expand one `ISINSCOPE`/`RANKX` pair per selected level, ordered **finest → coarsest**, into `<RANK_SWITCH_BRANCHES>`.
5. `templates/ranking-measures.tmdl` → **APPEND** as sibling measures inside `<MEASURES_TABLE>.tmdl`, before the hidden `column Value` block. Drop `<TOPN_FILTER_MEASURE>` / `<TOPN_FILTER_TREND_MEASURE>` if there is no Top N limit; drop `<TOPN_FILTER_TREND_MEASURE>` if there is no bump chart.
6. `templates/rank-matrix.json` → **CREATE** `.../pages/<PAGE_ID>/visuals/<MATRIX_ID>/visual.json`. Emit one `Rows` projection per pre-selected level; delete the `fieldParameters` block **and the `expansionStates` block** when only one level was chosen. Name the value columns after the comparison period the user picked in Q4 — `<RANK_COL_HEADER>` / `<RANK_PRIOR_COL_HEADER>` must read `Rank CY` / `Rank LY` for a year comparison, `Rank CQ` / `Rank PQ` for a quarter comparison, `Rank CM` / `Rank PM` for a month comparison. Never leave them at a generic `Rank` / `Rank LY`.
7. `templates/rank-bump-chart.json` → **CREATE** `.../visuals/<BUMP_ID>/visual.json`. Skip if the user chose matrix only.
8. `templates/topn-slicer.json` → **CREATE** `.../visuals/<TOPN_SLICER_ID>/visual.json`. Skip if there is no Top N limit.
9. `templates/period-slicer.json` → **CREATE** `.../visuals/<PERIOD_SLICER_ID>/visual.json`. Write `<LATEST_PERIOD_LITERAL>` from the newest period in the data, typed to match the column (see the token table).
10. `templates/rank-level-slicer.json` → **CREATE** `.../visuals/<LEVEL_SLICER_ID>/visual.json`. **Only when the field-parameter table was created.**
11. `templates/page-visual-interactions.json-snippet` → **APPEND** into `.../pages/<PAGE_ID>/page.json`. Skip if there is no bump chart.
12. Resize/reflow any existing visuals on the page that the new block would overlap.

## Composition notes

- Canvas 1920×1080; nav rail 72px, header 68px, content starts at `x=96`. Right-hand slicer rail sits at `x=1624`, width `252`, inside a panel shape at `1600,90,300,970`.
- Reference layout (from `chart.png`): matrix at `96,630 728×420`; bump chart at `848,630 728×420`; Top N slider at `1624,370 252×90`; period slicer at `1624,470 252×80`; Rank Level slicer at `1624,570 252×190`. Shrink the visual above (e.g. an existing line chart to `h=320`) rather than overlapping.
- Card chrome matches the rest of the report: white background, `#E0E5EC` 15px-radius border, outer drop shadow `#1F3A5F` @85% transparency, blur 12, distance 3.
- Type: titles `Segoe UI Semibold` 16 `#1F3A5F`; subtitles `Segoe UI` 11 `#5C7185`; matrix column headers white on `#1F3A5F`; body `#33475B` 10 with `#F7F9FC` banding; gridlines `#EDF1F6`.
- Movement colours: up `#2E9E5B`, down `#D64545`, neutral/new `#5C7185`. Chart lines inherit the theme palette so each member gets a distinct colour; stroke 3, markers on, legend right.
- Slicers on the rail are chrome-free (background/border/shadow off) so the panel shape reads as one card.
- **Interactions:** period slicer → bump chart = `NoFilter`. Every other slicer filters both visuals. The Rank Level parameter table has no relationship to the fact table, so it never filters data — it only rebinds fields.
- **Composes with:** `pareto-abc-chart` (rank + ABC class in one matrix), `kpi-sparkline-card` (headline + movement), `pbi-report-theme` (colour tokens), `slicer-pane-collapse` (hide the rail).

## Validation

1. `json.load` every touched `.json`; confirm zero leftover `<TOKEN>` strings.
2. **Byte-check every touched file for a UTF-8 BOM and strip it.** PBIP requires UTF-8 *without* BOM — Desktop refuses to open the project otherwise, and `json.load` / `ConvertFrom-Json` will **not** catch it.
3. Confirm no duplicate `lineageTag` values across `definition/tables/*.tmdl`.
4. Confirm every new table has a `ref table` line in `model.tmdl`.
5. Open the PBIP in Desktop — no schema errors.
6. Behaviour checks:
   - Matrix collapsed: the coarsest level is ranked 1..n and the Change column is populated (**not blank**) — this is the level-aware `ISINSCOPE` chain working.
   - Expand a parent row: children are ranked 1..n **within that parent**, and Change is populated there too.
   - Change column is green on up-arrows, red on down-arrows, grey on dash/New; other columns keep the base font colour.
   - Move the Top N slider: both visuals grow/shrink; bump-chart lines stay **continuous** (no members flickering in and out).
   - Period slicer defaults to the newest period; changing it re-ranks the matrix but leaves the bump chart's full history intact.
   - Bump chart: rank 1 sits at the **top**; the legend shows the lowest level, never a coarser one.
   - Rank Level slicer (if created): selecting a single level flattens the matrix and ranking still works; adding a level re-nests it and rank restarts inside each parent.
   - Edge cases: the earliest period shows blank `<RANK_PRIOR_MEASURE>` and a `New` badge; members with no data are excluded, not ranked last.
7. User verifies in Desktop and screenshots the result as `chart.png`.

## Universal model conventions (apply in EVERY skill)

- **DAX table names ALWAYS in single quotes**: `'Dataset'[Product]`, `DISTINCT('Dataset'[Product])` — never unquoted, even for single-word names.
- **Table naming**: dimension tables = `Dim_<Name>` (e.g. `Dim_Product`), fact tables = `Fact_<Name>`. Never `<Name>_Dim` or unprefixed.
- TMDL calc tables from `DISTINCT('T'[Col])`: column def needs `isNameInferred` + `sourceColumn: T[Col]` (qualified, unquoted in sourceColumn metadata only), no `dataType` line — else "invalid column ID" on load.
- Measure names ASCII-only (use `UNICHAR()` for arrows); color measures return hex literals only; `Measures` is reserved — use `_Measures`.
- **Every measure the skill creates MUST carry a TMDL description** (`/// text` line directly above the `measure` declaration): one or two plain-English sentences covering what it returns, key behavior (e.g. reset/filter semantics), and the pattern source. Users may never run the measure-description skill, so descriptions must ship with the skill itself.
- Period-over-period logic uses continuous Index columns (Month Index = Y*12+M, Quarter Index = Y*4+Q, Week Index = QUOTIENT(INT(date)-INT(DATE(2000,1,3)),7)) — never `Sort - 1` arithmetic (breaks at period boundaries).
