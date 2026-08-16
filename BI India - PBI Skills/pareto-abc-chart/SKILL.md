# pareto-abc-chart

Goal: build an interactive Pareto / ABC classification chart from the SQLBI **ABC classification DAX pattern** (dynamic variant) — a line-clustered-column combo where the cumulative-% line rises over three full-height background bands (A / B / C) with small A/B/C tags at each band boundary, PLUS two selector slicers: a **Threshold Scheme** slicer (disconnected scheme table — e.g. A 70 | B 20 | C 10 — band cuts follow the selection via SELECTEDVALUE) and a **Classify by** field-parameter slicer that re-bases the whole chart on any chosen dimension (Product, Warehouse, Category…). Classes recompute dynamically within the current report selection. ZERO visual calculations — everything is model DAX.

### Design Target
![Design target — reproduce this exact look](chart.png)
The output MUST visually match `chart.png` (layout, colors, fonts, spacing, slicer arrangement, band/line treatment). View this image with the view tool BEFORE building.

## Prerequisites (confirm each with the user before applying)

1. PBIP project with PBIR format (report JSON schema 2.11.0) and TMDL model.
2. A base measure to rank by (e.g. `Total Demand`) in the measures table (`_Measures`).
3. Candidate dimension columns for the field parameter (dim-table columns or fact columns). If a needed dim table is missing, create it with `templates\dim-table-distinct.tmdl` — `DISTINCT('<FACT_TABLE>'[<COLUMN>])`, fact table single-quoted.
4. A fact table the base measure aggregates over (needed inside SUMMARIZE in the measures).
5. Power BI Desktop closed, or user saves first — Desktop re-saves the whole PBIP from memory and overwrites file edits.
6. SQLBI reference pbix files in `reference\` (read-only): static / snapshot / dynamic / compute-class variants of the pattern.

## Setup questions — ask the user first (Step 0)

Ask via ask_user, ONE at a time, with real candidates from a model scan. NEVER assume — even on re-runs.

1. **Which base measure ranks the entities?** Scan the measures table, offer real measure names.
2. **Which dimensions should the "Classify by" field parameter offer?** Multi-select from real dim/fact columns (e.g. Product, Warehouse, Category). Each becomes a NAMEOF tuple AND a SWITCH branch in the measures. Ask which is the DEFAULT.
3. **Which threshold schemes should the scheme slicer offer?** Offer defaults `A 50 | B 30 | C 20` (cuts .5/.8), `A 70 | B 20 | C 10` (cuts .7/.9), `A 80 | B 15 | C 5` (cuts .8/.95); let the user add/remove schemes and pick the DEFAULT (also used as SELECTEDVALUE fallback cuts).
4. **Which page, and position/size?** Default: slicers at y=90 (h 64), chart at 96,170 1480×480.
5. **Band colors?** Defaults (green ramp): A `#8FA67F`, B `#C2D2B6`, C `#E6F3DD`.
6. **Title / subtitle?** Defaults: `Demand Pareto (ABC)` / `Pick a threshold scheme and a dimension - classes recompute within the current selection`.

## Tokens

| Token | Meaning | Example value |
|---|---|---|
| `<VISUAL_ID>` / `<SCHEME_SLICER_ID>` / `<DIM_SLICER_ID>` | fresh 20-hex ids (`secrets.token_hex(10)`) | `165f3b9e...` |
| `<MEASURES_TABLE>` | measures home table | `_Measures` |
| `<BASE_MEASURE>` | measure ranked/cumulated | `Total Demand` |
| `<FACT_TABLE>` | fact table used in SUMMARIZE | `Dataset` |
| `<SCHEME_TABLE>` | disconnected threshold-scheme table | `ABC Classes` |
| `<SCHEME_LABEL_1..3>` / `<A_CUT_1..3>` / `<B_CUT_1..3>` | scheme rows: label + cumulative cuts | `A 70 \| B 20 \| C 10` / `0.7` / `0.9` |
| `<DEFAULT_SCHEME_LABEL>` / `<DEFAULT_A_CUT>` / `<DEFAULT_B_CUT>` | default scheme + SELECTEDVALUE fallbacks | `A 70 \| B 20 \| C 10` / `0.7` / `0.9` |
| `<DIM_PARAM>` | field parameter table name | `ABC Dimension` |
| `<DIM_LABEL_N>` / `<DIM_TABLE_N>` / `<DIM_COLUMN_N>` / `<N>` | per-dimension tuple: label, table, column, order (0-based) | `Product` / `Dim_Product` / `Product` / `0` |
| `<DEFAULT_DIM_LABEL>` | default dimension (slicer preselect; order 0 recommended) | `Product` |
| `<BAND_A_HEX>` / `<BAND_B_HEX>` / `<BAND_C_HEX>` | band fill colors | `#8FA67F` / `#C2D2B6` / `#E6F3DD` |
| `<POS_X>` `<POS_Y>` `<WIDTH>` `<HEIGHT>` | chart geometry | `96.0` `170.0` `1480.0` `480.0` |
| `<SLICER_Y>` / `<SCHEME_SLICER_X>` `<SCHEME_SLICER_W>` / `<DIM_SLICER_X>` `<DIM_SLICER_W>` | slicer geometry | `90.0` / `96.0` `420.0` / `536.0` `320.0` |
| `<SCHEME_SLICER_HEADER>` / `<DIM_SLICER_HEADER>` | slicer header texts | `Threshold Scheme:` / `Classify by:` |
| `<CHART_TITLE>` / `<CHART_SUBTITLE>` | card texts | `Demand Pareto (ABC)` |
| `<LT>` | lineageTag — fresh GUID each occurrence | `92f8fcd3-...` |
| `<PBI_ID>` | partition annotation — fresh 32-char hex | `ebeb20e5...` |

## How the mechanism works (do not simplify)

SQLBI dynamic ABC classification (see `reference\13 03 - Dynamic ABC Analysis.pbix` and daxpatterns.com/abc-classification), parameterized twice:

- **Scheme slicer → SELECTEDVALUE cuts**: `<SCHEME_TABLE>` is DISCONNECTED (no relationships — load-bearing; a relationship would filter facts). `ABC A Cut` / `ABC B Cut` read the selected row via `SELECTEDVALUE` with the default scheme's cuts as fallback. Everything downstream (class, band heights) reads these two measures, so switching scheme re-classifies instantly.
- **Field parameter → SWITCH branches**: `<DIM_PARAM>` is a column field parameter (`NAMEOF` tuples + `ParameterMetadata` v3 kind 2 + `relatedColumnDetails/groupByColumn`). The chart's Category carries a `fieldParameters` block so Desktop swaps the axis column on slicer change. BUT measures cannot read "the current axis column" — so `ABC Cumulative %` and each Tag measure hold ONE SWITCH BRANCH PER DIMENSION keyed on `SELECTEDVALUE('<DIM_PARAM>'[<DIM_PARAM> Order], 0)`. Branch order numbers MUST equal the tuple Order values; a missing branch silently blanks that dimension.
- **Per-branch cumulative %** (dynamic pattern core): `HASONEVALUE` guard → `CALCULATETABLE(ADDCOLUMNS(SUMMARIZE('<FACT_TABLE>', col), "@D", [<BASE_MEASURE>]), ALLSELECTED(dim))` → cumulated = SUMX of rows with `@D >=` current → `MIN(DIVIDE(cum, all), 1)` (MIN clamps rounding overflow). `ALLSELECTED` makes classes recompute inside slicer/cross-filter selections — that IS the dynamic behavior. For fact-resident columns (e.g. Category) use `ALLSELECTED('<FACT_TABLE>'[<COLUMN>])` — column-level, NEVER table-level ALLSELECTED on the fact (would drop all other fact filters).
- **`ABC Class`** = SWITCH(TRUE, pct ≤ A Cut → "A", pct ≤ B Cut → "B", "C"), blank-guarded — used in tooltip and reusable in any visual.
- **Flat-top bands**: `ABC Band A` = `IF(class="A", [ABC A Cut])` (column of constant height = the cut!), `Band B` = cut B for classes A **and** B, `Band C` = 1 for all. Bands overlap via `layout.clusteredGapOverlaps:true` + `clusteredGapSize:100D` + `clusteredGapOverlapReverse:true` (reverse paints A on top) + `categoryAxis.innerPadding:0L` → contiguous full-height bands whose heights FOLLOW the selected scheme.
- **A/B/C boundary tags**: each Tag measure recomputes the pct table for the active branch, finds `MAXX(FILTER(P, @Pct <= Cut))` = the LAST entity inside the band, returns `0` only there. Their lines/markers are hidden (`strokeShow:false`, `showMarker:false`); only series-title data labels show (`enableTitleDataLabel:true`, `enableValueDataLabel:false`) → the small A/B/C tags at the bottom. The recomputation looks redundant next to `ABC Cumulative %` — it is load-bearing: a measure cannot return the whole table for reuse.
- **Visual-level renames**: the tag measures project with `"displayName": "A"/"B"/"C"` so the tags read as single letters without polluting the model with measures named `A`.
- **Sort**: `sortDefinition` on `<BASE_MEASURE>` Descending — mandatory; the bands assume the axis is ranked.
- Both slicers are strict single-select with a default-selection `general.filter` (Version 2 In-condition) so the chart never opens unfiltered.

## Schema reference (verified)

Desktop-saved Nova Retail Aug 2026 challenge (End project) — chart, both slicers, scheme table, field parameter all round-tripped through Desktop. Global rules that apply:

- `visualContainerObjects` lives INSIDE the `visual` object, never at file root.
- Combo dataPoint/lineStyles/labels selectors use `selector.metadata` = the series queryRef (`<MEASURES_TABLE>.ABC Band A` etc.), NO extra keys.
- Field parameter TMDL: parameter column needs `sortByColumn` + `relatedColumnDetails/groupByColumn` → Fields column; Fields column carries `extendedProperty ParameterMetadata = {"version":3,"kind":2}`; tuples are `("Label", NAMEOF('T'[Col]), Order)`.
- Chart axis with field parameter: normal Column projection of the DEFAULT dimension + sibling `fieldParameters` array `[{"parameterExpr": {Column of '<DIM_PARAM>'[<DIM_PARAM>]}, "index":0, "length":1}]`.
- Constructor calc-table columns: `isNameInferred` + `sourceColumn: [ValueN]`, no dataType; SELECTCOLUMNS over tuple constructor.
- Slicer header font key is `textSize` (slicers only!); chart title/subTitle use `fontSize`, never `textSize`, and need `show:true` + non-empty `text`.
- `labelDisplayUnits: 1D` = None. Slicer default selection: `objects.general[0].properties.filter.filter` Version 2 with In-condition.

## File map (apply in this order)

| # | Template | Target | Notes |
|---|---|---|---|
| 1 | `templates\dim-table-distinct.tmdl` | `definition\tables\Dim_<name>.tmdl` | Only if a chosen dimension's dim table is missing. Add `ref table` to model.tmdl. |
| 2 | `templates\abc-classes-table.tmdl` | `definition\tables\<SCHEME_TABLE>.tmdl` | CREATE. One tuple per scheme. Add `ref table '<SCHEME_TABLE>'` BEFORE `ref cultureInfo`. |
| 3 | `templates\abc-dimension-fieldparam.tmdl` | `definition\tables\<DIM_PARAM>.tmdl` | CREATE. One NAMEOF tuple per chosen dimension, Order 0..n. Add `ref table '<DIM_PARAM>'`. |
| 4 | `templates\abc-measures.tmdl` | APPEND into `<MEASURES_TABLE>.tmdl` before `column Value` | 10 measures. Extend/trim SWITCH branches (in `ABC Cumulative %` AND all 3 Tag measures) to exactly match the field-parameter tuples. |
| 5 | `templates\scheme-slicer.json` | `pages\<page>\visuals\<SCHEME_SLICER_ID>\visual.json` | White-card dropdown, strict single-select, default = `<DEFAULT_SCHEME_LABEL>`. |
| 6 | `templates\dimension-slicer.json` | `pages\<page>\visuals\<DIM_SLICER_ID>\visual.json` | Same style, default = `<DEFAULT_DIM_LABEL>`. |
| 7 | `templates\pareto-combo-chart.json` | `pages\<page>\visuals\<VISUAL_ID>\visual.json` | Category projection = DEFAULT dimension's column + fieldParameters block. |

## Composition notes

- Canvas 1920×1080, content origin x=96 y=90 (nav rail 72 + gutter, header 68). Slicer row: scheme card 96,90 420×64; dimension card 536,90 320×64; chart 96,170 1480×480 fills remaining content width (right filter rail starts x=1624).
- White card style everywhere: bg #FFFFFF, border #E0E5EC radius 15, dropShadow Outer BottomRight #1F3A5F 85% blur 12 distance 3. Slicer headers navy `#1F3A5F` bold Segoe UI Semibold 11; items `#3B4A5A` 10.
- Y axis (bands) tops at 1.0 = 100%; do not add other Y-bucket series — the flat-top trick breaks.
- Subtitle should mention that classes recompute with selection; scheme labels themselves encode the cut percentages so the subtitle needn't repeat them.
- Composes with pbi-report-theme (band colors from theme ramp) and page-layout-navigation. Cross-filtering from other visuals (e.g. a matrix on the same page) legitimately re-ranks the chart — that's the dynamic pattern working, not a bug.
- Performance: the dynamic pattern is O(entities²) per branch — fine to a few thousand entities; beyond ~10k prefer the static/snapshot variants (see `reference\` pbix files).

## Validation

1. All touched JSON parses (`json.load`); TMDL re-reads clean; no leftover `<TOKENS>` anywhere.
2. Model refs for `<SCHEME_TABLE>` and `<DIM_PARAM>` sit BEFORE `ref cultureInfo`; no relationships were created to either table.
3. SWITCH branch count in `ABC Cumulative %` and all 3 Tag measures == field-parameter tuple count, orders aligned.
4. Open in Desktop: both slicers show their defaults; chart shows contiguous full-height bands, cumulative line to 100%, A/B/C tags at boundaries; tooltip shows base measure + Class.
5. Switch scheme → band heights and class split change instantly. Switch dimension → axis re-bases and re-ranks. Cross-filter (click another visual) → classes recompute within selection.
6. Edge cases: single-entity selection (line at 100%, everything class A per cuts); scheme slicer cleared (fallback cuts apply via SELECTEDVALUE defaults).
7. User verifies in Desktop and screenshots the result as `chart.png`.

## Universal model conventions (apply in EVERY skill)

- **DAX table names ALWAYS in single quotes**: `'Dataset'[Product]`, `DISTINCT('Dataset'[Product])` — never unquoted, even for single-word names.
- **Table naming**: dimension tables = `Dim_<Name>` (e.g. `Dim_Product`), fact tables = `Fact_<Name>`. Never `<Name>_Dim` or unprefixed.
- TMDL calc tables from `DISTINCT('T'[Col])`: column def needs `isNameInferred` + `sourceColumn: T[Col]` (qualified, unquoted in sourceColumn metadata only), no `dataType` line — else "invalid column ID" on load.
- Measure names ASCII-only (use `UNICHAR()` for arrows); color measures return hex literals only; `Measures` is reserved — use `_Measures`.
- **Every measure the skill creates MUST carry a TMDL description** (`/// text` line directly above the `measure` declaration): one or two plain-English sentences covering what it returns, key behavior (e.g. reset/filter semantics), and the pattern source. Users may never run the measure-description skill, so descriptions must ship with the skill itself.
- Period-over-period logic uses continuous Index columns (Month Index = Y*12+M, Quarter Index = Y*4+Q, Week Index = QUOTIENT(INT(date)-INT(DATE(2000,1,3)),7)) — never `Sort - 1` arithmetic (breaks at period boundaries).
