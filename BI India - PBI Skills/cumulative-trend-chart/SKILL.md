# cumulative-trend-chart

Goal: build cumulative (running-total) trend visuals from the SQLBI **Cumulative total DAX pattern** — a date-based running-total measure shown as a line chart (never-resetting, or resetting at a chosen period boundary like Year), and/or a sortable-column running total shown as a matrix (SQLBI Figure 4 style). Pure model DAX, no visual calculations. The date measure works at EVERY level of a date hierarchy (Year/Quarter/Month/Week/Day) without change, because MAX(date) returns the last date of whatever grain is in context.

### Design Target
![Design target — reproduce this exact look](chart.png)
The output MUST visually match `chart.png` (white cards, navy title/grey subtitle, navy RT line + amber year-reset line, warehouse matrix with Total row). View this image with the view tool BEFORE building.

## Prerequisites (confirm each with the user before applying)

1. PBIP project with PBIR format (report JSON schema 2.11.0) and TMDL model.
2. A base measure to accumulate (e.g. `Total Demand`) in the measures table (`_Measures`).
3. A date table, ideally marked as date table (`dataCategory: Time`). The template includes `REMOVEFILTERS('<DATE_TABLE>')` so it works either way.
4. A fact table with a date column (used for the last-date-with-data guard that blanks future dates).
5. For the sortable-column variant: a dimension column whose sort order is meaningful (the pattern relies on `<=`). If the column uses a Sort-By column, the ALLSELECTED must list BOTH columns (see mechanism section).
6. Power BI Desktop closed, or user saves first — Desktop re-saves the whole PBIP from memory and overwrites file edits.
7. SQLBI reference pbix in `reference\` (read-only): `07 01 - Cumulative total.pbix` (date RT), `07 02 - Cumulative total on customer class.pbix` (sortable column).

## Setup questions — ask the user first (Step 0)

Ask via ask_user, ONE at a time, with real candidates from a model scan. NEVER assume — even on re-runs.

1. **Which base measure should the running total accumulate?** Scan the measures table, offer real names. Explain the BA framing: cumulative demand = YTD pace vs plan; cumulative value = revenue pacing; true stock-on-hand needs in/out movement data.
2. **Which variant(s)?** Date-based RT (most common) / sortable-column RT / both. Skip the artifacts for any variant the user does not select.
3. **Reset behavior for the date RT?** No reset (classic — accumulates from the first date ever) / reset at Year / Quarter / Month. Reset = add `VALUES('<DATE_TABLE>'[<RESET_COLUMN>])` after REMOVEFILTERS (that is the whole difference — token `<RESET_FILTER>`). Offer building BOTH a no-reset and a reset measure for comparison (that is what chart.png shows).
4. **Format string?** Dynamic K/M/bn `formatStringDefinition` (offer if other measures in the model already use it — scan!) or a static `formatString: #,0`. Applies to every measure created.
5. **For the sortable-column variant: which column?** Offer real dim columns; warn that accumulation follows the column's sort order (alphabetical unless a Sort-By column exists).
6. **Which page and position/size?** Scan pages, offer real names. Default layout: line chart left, matrix right, on one row.
7. **Titles/subtitles?** Defaults: `Cumulative Demand Over Time` / `Running total of demand from the first date to the last visible date`; matrix `Running Total by Warehouse`.

## Tokens

| Token | Meaning | Example value |
|---|---|---|
| `<LINE_VISUAL_ID>` / `<MATRIX_VISUAL_ID>` | fresh 20-hex ids (`secrets.token_hex(10)`) | `ad3f92c1b5e647d8a0c2` |
| `<MEASURES_TABLE>` | measures home table | `_Measures` |
| `<BASE_MEASURE>` | measure being accumulated | `Total Demand` |
| `<DATE_TABLE>` / `<DATE_COLUMN>` | date table + its date column | `Calendar_Lookup` / `Date` |
| `<FACT_TABLE>` / `<FACT_DATE_COLUMN>` | fact table + date column for the future-date guard | `Dataset` / `Date` |
| `<RT_MEASURE_NAME>` | date RT measure name | `Demand RT` / `Demand RT (Year Reset)` |
| `<RESET_FILTER>` | empty string (no reset) OR `,\n            VALUES ( '<DATE_TABLE>'[<RESET_COLUMN>] )` | see reset question |
| `<RESET_COLUMN>` | period column the RT restarts at | `Year` |
| `<SORT_TABLE>` / `<SORT_COLUMN>` | sortable-column variant target | `Dim_Warehouse` / `Warehouse` |
| `<SORT_RT_MEASURE_NAME>` | sortable RT measure name | `Demand RT by Warehouse` |
| `<RT_DESCRIPTION>` / `<SORT_RT_DESCRIPTION>` | TMDL `///` description text (mandatory) | see built examples |
| `<FORMAT_BLOCK>` | `formatString: #,0` OR the dynamic block from `dynamic-format-block.tmdl-snippet` | — |
| `<DISPLAY_FOLDER>` | measure display folder | `KPI\Cumulative` |
| `<RT_SERIES_LABEL>` | line series display name | `Cumulative Demand` |
| `<LINE_HEX>` | line color | `#1F3A5F` (2nd comparison line `#E8A33D`) |
| `<TITLE_HEX>` / `<SUBTITLE_HEX>` | card text colors | `#1F3A5F` / `#5C7185` |
| `<LINE_POS_X/Y/WIDTH/HEIGHT>` | line chart geometry | `96` `250` `920` `360` |
| `<MATRIX_POS_X/Y/WIDTH/HEIGHT>` | matrix geometry | `1036` `250` `544` `360` |
| `<LINE_TITLE>` / `<LINE_SUBTITLE>` / `<MATRIX_TITLE>` / `<MATRIX_SUBTITLE>` | card texts | see Step 0 Q7 |
| `<LT>` | lineageTag — fresh GUID each occurrence | `1c8f2a44-...` |

## How the mechanism works (do not simplify)

SQLBI Cumulative total pattern (daxpatterns.com/cumulative-total, `reference\` pbix):

- **Date RT core**: `CALCULATE([<BASE_MEASURE>], '<DATE_TABLE>'[<DATE_COLUMN>] <= MAX('<DATE_TABLE>'[<DATE_COLUMN>]), REMOVEFILTERS('<DATE_TABLE>'))`. The `<=` filter on the date column replaces the current period filter with "everything up to the last visible date". `REMOVEFILTERS('<DATE_TABLE>')` is kept explicitly so the measure works even when the table is NOT marked as date table (when marked, the column filter auto-removes other date filters anyway — harmless duplication).
- **Future-date guard** (load-bearing): `IF(MIN(visible date) <= CALCULATE(MAX('<FACT_TABLE>'[<FACT_DATE_COLUMN>]), REMOVEFILTERS()))` blanks periods entirely after the last transaction — without it the line runs flat to the calendar end.
- **Works at any hierarchy level**: MAX/MIN of the date column evaluate inside the visual's filter context, so Year rows give Dec-31 running totals, Month rows month-end, etc. One measure serves table, matrix and chart at every drill level.
- **Reset semantics**: REMOVEFILTERS wipes ALL date-table filters, including Year — so the classic measure NEVER resets. To reset at a boundary, restore that one column with `VALUES('<DATE_TABLE>'[<RESET_COLUMN>])` as an extra CALCULATE modifier (`<RESET_FILTER>` token). Reset at Year = YTD pace line (sawtooth). Same trick preserves any filter the user wants kept (SQLBI's RT-Weekdays example uses `VALUES('Date'[Day of Week])`).
- **Sortable-column RT**: `FILTER(ALLSELECTED('<SORT_TABLE>'[<SORT_COLUMN>]), col <= MAX(col))` — ALLSELECTED keeps the visual's outer selection while iterating all visible members "before" the current one. Works on ANY sortable column; `<=` is why sort order matters.
- **Sort-By column caveat**: if `<SORT_COLUMN>` is sorted by another column (e.g. Class sorted by Class Number), ALLSELECTED must include BOTH columns and the `<=` must compare the sort column: `FILTER(ALLSELECTED('T'[Class],'T'[ClassNumber]), 'T'[ClassNumber] <= MAX('T'[ClassNumber]))` — SQLBI Figure 4. Single-column ALLSELECTED silently mis-accumulates.
- **Validation identity**: the running total on the LAST row/date must equal the grand total of `<BASE_MEASURE>` under the same filters.

## Schema reference (verified)

Desktop-saved Nova Retail Aug 2026 challenge (End project) — line chart, matrix and measures round-tripped through Desktop. Global rules that apply:

- `visualContainerObjects` lives INSIDE the `visual` object; title/subTitle need `show:true` + non-empty `text`, use `fontSize` never `textSize`.
- lineChart buckets: `Category` (date column, `"active": true`) + `Y` (measures). Per-series color: `objects.dataPoint` with `selector.metadata` = the series queryRef.
- Measure descriptions: `/// text` line(s) directly above the `measure` declaration in TMDL.
- Dynamic format string: `formatStringDefinition =` indented block referencing the measure itself; coexists with displayFolder/lineageTag (no `formatString:` line then).
- pivotTable Total row appears by default; `columnSubtotals:false` hides the column-subtotal band only.
- Visual-level rename via projection `"displayName"` (used to show `Running Total` instead of the long measure name).

## File map (apply in this order)

| # | Template | Target | Notes |
|---|---|---|---|
| 1 | `templates\rt-date-measure.tmdl` | APPEND into `<MEASURES_TABLE>.tmdl` before `column Value` | Once per date-RT measure the user chose (no-reset and/or reset). Fill `<RESET_FILTER>` + `<FORMAT_BLOCK>`. Skip if variant not selected. |
| 2 | `templates\rt-sortable-measure.tmdl` | APPEND same place | Only if sortable variant selected. |
| 3 | `templates\dynamic-format-block.tmdl-snippet` | replaces `<FORMAT_BLOCK>` | Only if user chose dynamic format; else `formatString: #,0`. |
| 4 | `templates\rt-line-chart.json` | `pages\<page>\visuals\<LINE_VISUAL_ID>\visual.json` | Date variant only. For a comparison second series (no-reset vs reset), duplicate the Y projection + a second dataPoint selector (amber `#E8A33D`). |
| 5 | `templates\rt-matrix.json` | `pages\<page>\visuals\<MATRIX_VISUAL_ID>\visual.json` | Sortable variant only. |

## Composition notes

- Canvas 1920×1080, content origin x=96 (nav rail 72 + gutter), first content row below the slicer band (~y=250 on pages with slicer row at y=86). Right filter rail starts x=1600 — keep content ≤1580.
- White card style: bg `#FFFFFF`; titles navy `#1F3A5F` Segoe UI Semibold 16; subtitles `#5C7185` Segoe UI 11.
- Reposition/shrink existing visuals on the page rather than overlapping them (the End build moved the seasonality heatmap down to make the top row).
- Date axis: project the raw date column — with a marked date table there is no auto-hierarchy surprise, and Desktop renders a continuous axis with Year/Quarter grouping labels.
- Composes with pbi-report-theme and slicers already on the page: the date RT deliberately IGNORES date-range slicers before the visible window (that is the point of a running total); non-date slicers (warehouse, product) filter it normally through `[<BASE_MEASURE>]`.
- Performance: trivial — one CALCULATE per cell, no iterators over the fact table beyond the base measure.

## Validation

1. All touched JSON parses (`json.load`); TMDL re-reads clean; no leftover `<TOKENS>`; no duplicate lineageTags.
2. Every created measure has a `///` description line.
3. Open in Desktop: RT line rises monotonically (no-reset) and the reset variant drops back at each boundary (sawtooth); no values after the last transaction date.
4. Drill the date hierarchy (Year → Quarter → Month) in a matrix: the same measure keeps accumulating correctly at every level; each period's RT equals the previous RT + that period's base value.
5. Matrix check: Running Total on the last row == grand Total of the base measure (chart.png: 1.7bn == 1.7bn).
6. Cross-filter with another visual/slicer: sortable RT re-accumulates within the selection (ALLSELECTED); date RT keeps pre-window history.
7. User verifies in Desktop and screenshots the result as `chart.png`.

## Universal model conventions (apply in EVERY skill)

- **DAX table names ALWAYS in single quotes**: `'Dataset'[Product]`, `DISTINCT('Dataset'[Product])` — never unquoted, even for single-word names.
- **Table naming**: dimension tables = `Dim_<Name>` (e.g. `Dim_Product`), fact tables = `Fact_<Name>`. Never `<Name>_Dim` or unprefixed.
- TMDL calc tables from `DISTINCT('T'[Col])`: column def needs `isNameInferred` + `sourceColumn: T[Col]` (qualified, unquoted in sourceColumn metadata only), no `dataType` line — else "invalid column ID" on load.
- Measure names ASCII-only (use `UNICHAR()` for arrows); color measures return hex literals only; `Measures` is reserved — use `_Measures`.
- **Every measure the skill creates MUST carry a TMDL description** (`/// text` line directly above the `measure` declaration): one or two plain-English sentences covering what it returns, key behavior (e.g. reset/filter semantics), and the pattern source. Users may never run the measure-description skill, so descriptions must ship with the skill itself.
- Period-over-period logic uses continuous Index columns (Month Index = Y*12+M, Quarter Index = Y*4+Q, Week Index = QUOTIENT(INT(date)-INT(DATE(2000,1,3)),7)) — never `Sort - 1` arithmetic (breaks at period boundaries).
