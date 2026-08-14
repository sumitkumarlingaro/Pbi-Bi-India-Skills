# pareto-abc-chart

Goal: build a Pareto / ABC analysis chart — a line-clustered-column combo where the cumulative-% line rises over three full-height background bands (A / B / C) colored by class, with small A/B/C labels at each band boundary. Built entirely with **visual calculations** (RUNNINGSUM / COLLAPSEALL / NEXT) — ZERO model measures beyond the existing base measure.

![Design target - reproduce this exact look](chart.png)

> The PNG above is THE DESIGN TARGET — reproduce this exact look. VIEW it before building.

## Prerequisites (confirm each with the user before applying)

1. A PBIP project with PBIR format, report JSON schema 2.11.0.
2. A base measure to rank by (e.g. `Total Demand`) in the measure table.
3. A dim table with the entity column to rank (e.g. `Dim_Product`[Product]). If only a fact table exists, create the dim first with `templates\dim-table-distinct.tmdl` — `DISTINCT('<FACT_TABLE>'[<ENTITY_COLUMN>])` with the fact table single-quoted.
4. Power BI Desktop supporting visual calculations (Feb 2024+; GA in current versions).
5. Power BI Desktop closed, or user saves first — Desktop re-saves the whole PBIP from memory and overwrites file edits.

## Setup questions — ask the user first (Step 0)

1. Which base measure to rank by, and which entity column (product, warehouse, customer, category…)?
2. ABC thresholds? Defaults: A = top 80% (`0.8`), B = next 15% (`0.95` cumulative), C = tail 5%.
3. Which page and position/size? Default 96,83 1460×697 (full content width).
4. Band colors? Defaults (green ramp): A `#8FA67F`, B `#C2D2B6`, C `#E6F3DD`.
5. Title / subtitle? Default: `Product Demand Pareto (ABC)` / `A-top 80% of Demand, B- next 15 %,C-tail 5%`.

## Tokens

| Token | Meaning | Example |
|---|---|---|
| `<VISUAL_ID>` | 20-hex visual id (`secrets.token_hex(10)`) | `54b66106...` |
| `<MEASURE_TABLE>` | Measure table name | `_Measures` |
| `<BASE_MEASURE>` | Base measure to rank by | `Total Demand` |
| `<DIM_TABLE>` | Dim table (prefix `Dim_`) | `Dim_Product` |
| `<ENTITY_COLUMN>` | Column being ranked | `Product` |
| `<A_THRESHOLD>` / `<B_THRESHOLD>` | Cumulative cutoffs (decimals) | `0.8` / `0.95` |
| `<BAND_A_HEX>` / `<BAND_B_HEX>` / `<BAND_C_HEX>` | Band fill colors | `#8FA67F` / `#C2D2B6` / `#E6F3DD` |
| `<CHART_TITLE>` / `<CHART_SUBTITLE>` | Title / subtitle literals | `Product Demand Pareto (ABC)` |
| `<FACT_TABLE>` | Fact table (only for dim-table helper) | `Fact_Dataset` |

## How the mechanism works (do not simplify)

Everything lives inside the visual's query as `NativeVisualCalculation` projections — no model changes:

- **Y2 (line axis)** carries the calculation chain:
  - `Percent of grand total` = `DIVIDE([<BASE_MEASURE>], COLLAPSEALL([<BASE_MEASURE>], ROWS))` — hidden (`"hidden": true`), format `0%;-0%;0%`.
  - `Running sum` = `RUNNINGSUM([Percent of grand total], ROWS, ORDERBY([Percent of grand total], DESC))` — THE visible cumulative line (thin, small markers, theme color 1).
  - `A`, `B`, `C` = boundary detectors, e.g. `If([GroupA]-NEXT([GroupA],1,ROWS,ORDERBY([Running sum]))>0,0)` — return `0` ONLY on the last category of each band. Their lines/markers are hidden (`strokeShow:false`, `showMarker:false`); only their **series data labels** show (`enableTitleDataLabel:true`, `enableValueDataLabel:false`) → the little `A` `B` `C` tags at the bottom.
- **Y (column axis)** carries the three bands as flat-topped columns:
  - `GroupA` = `If([Running sum]<<A_THRESHOLD>,<A_THRESHOLD>)` — a column of constant height 0.8 for every category inside band A, blank outside; likewise `GroupB` (0.95) and `GroupC` (1).
- **The band effect**: `layout.clusteredGapOverlaps:true` + `clusteredGapSize:100D` + `clusteredGapOverlapReverse:true` makes the three column series overlap fully (reverse order so A paints on top), and `categoryAxis.innerPadding:0L` removes gaps → contiguous full-height color bands behind the line.
- **Sort**: `sortDefinition` on `<BASE_MEASURE>` descending — mandatory, the RUNNINGSUM ORDERBY assumes it.
- **Tooltips bucket** carries `<BASE_MEASURE>` so hover shows the actual value.
- `valueAxis.labelDisplayUnits = "1D"` (None) and gridlines off; legend off; per-series `labels.showSeries:false` for everything except the A/B/C boundary series.
- Visual-calc series are referenced by their `queryRef` (`select`, `select1`…`select7`) in `dataPoint`/`lineStyles`/`labels` selectors — keep these EXACTLY as in the template; they are positional, not display names.

## Schema reference (verified)

- `NativeVisualCalculation` field: `{Language:"dax", Expression:"...", Name:"..."}`, with `queryRef` = `select`/`selectN`; `"hidden": true` hides a series entirely; `"format"` sets its format string. User-built and Desktop-render-verified (Nova Retail Aug 2026 challenge).
- `layout` object (`clusteredGapOverlaps`/`clusteredGapSize`/`clusteredGapOverlapReverse`) on `lineClusteredColumnComboChart`: Desktop-verified same source.
- Combo dataPoint selectors use `selector.metadata` = the series queryRef; NO extra keys.
- `visualContainerObjects` sits INSIDE `visual`, never at visual.json root.

## File map (apply in this order)

| # | Template | Target | Notes |
|---|---|---|---|
| 1 | `templates\dim-table-distinct.tmdl` | `definition\tables\Dim_<name>.tmdl` | Only if dim table missing. Add `ref table` to model.tmdl. |
| 2 | `templates\pareto-combo-chart.json` | `pages\<page>\visuals\<VISUAL_ID>\visual.json` | Fill all tokens; fresh `<VISUAL_ID>`. |

No measure template — the skill intentionally adds NOTHING to the model.

## Composition notes

- `<B_THRESHOLD>` appears twice per band boundary (in `GroupB` and in the subtitle); keep subtitle wording in sync with thresholds.
- For a second Pareto (e.g. warehouse ABC for stock control), rerun with a different `<DIM_TABLE>`/`<ENTITY_COLUMN>` — nothing collides since no model objects are created.
- Y axis (bands) tops out at 1.0 = 100%; don't add other Y-bucket series or the flat-top trick breaks.
- Composes with pbi-report-theme (band colors can come from theme ramp) and page-layout-navigation (content area x=96, y=83, width 1460).

## Validation

1. visual.json parses; schema 2.11.0; no leftover `<TOKENS>`.
2. `title` object has BOTH `show:true` AND non-empty `text` — themes may hide titles by default, and a blank literal renders nothing.
3. `queryRef` chain intact: `select`…`select7` in the exact template order.
4. Open in Desktop: title + subtitle visible, three contiguous full-height bands, cumulative line with markers, A/B/C tags at band boundaries, tooltip shows base measure, axis without display units, sorted descending.
5. After user verification, resync the template from the project and RE-TOKENIZE (zero project-specific names).

## Universal model conventions (apply in EVERY skill)

- Table names in DAX ALWAYS single-quoted: `DISTINCT('Dataset'[Product])`.
- Dim tables `Dim_<name>`, fact tables `Fact_<name>`.
- Measure table named `_Measures` (`Measures` is reserved); ASCII-only measure names.
- Calc tables from DISTINCT need `isNameInferred` + `sourceColumn: Table[Col]` and no dataType.
- Display units: `labelDisplayUnits` `"1D"` = None.
- New ids: 20-hex via `secrets.token_hex(10)`; lineageTags fresh GUIDs.
