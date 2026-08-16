# seasonality-heatmap-matrix

Adds a fully **dynamic heatmap** built from a standard matrix visual: end users switch the KPI, the row field and the column field at runtime via field parameters, and toggle between "Show Values" and "Heat Only" modes. Cell color intensity is a runtime-normalized gradient (darker = higher) computed relative to whatever row×column combination is currently selected — no hardcoded thresholds, no custom visuals.

### Design Target
![Design target — reproduce this exact look](chart.png)
The output MUST visually match `chart.png` (layout, colors, fonts, spacing, slicer arrangement, toggle styling). View this image with the view tool BEFORE building: white rounded selector cards titled "Select a KPI:", "Select a Row Field:", "Select a Column Field:" across the top, a Show Values/Heat Only toggle card at the right, and the matrix below with a monochrome gradient (white = low, dark teal = high).

## Prerequisites (confirm each with the user before applying)

- PBIP project in **PBIR + TMDL** format (`definition\pages\...` and `definition\tables\...`).
- A calendar/date table with the column-candidate fields (e.g. Month Name, Quarter, Year) related to the fact table.
- A measures home table (e.g. `_Measures`) — see universal conventions.
- 2–3 **base KPI measures** already existing (e.g. Total Demand, Total Value). The skill only wraps them; it does not define business logic.
- Row-candidate fields: each should live on a dim table (or the fact table for low-cardinality columns like Category). Missing dim tables can be auto-created with a `DISTINCT` calculated table (see kpi-sparkline-card's `dim-table-distinct.tmdl` pattern + relationship).
- A target page with free space: 3 selector cards + toggle across the top (~y=86, heights 110–160) and the matrix below (~y=270+).
- Power BI Desktop recent enough to support **field parameters** (ParameterMetadata version 3).

## Setup questions — ask the user first (Step 0)

1. **Which KPIs should be switchable?** Scan the measures table, present real measure names, multi-select 2–4. → `<KPI_1>..<KPI_3>` (extend/shrink the switch table and `Heat KPI Value` accordingly).
2. **Which fields as switchable ROWS?** Present dim/fact columns (e.g. Product, Warehouse, Category). → `<ROW_FIELD_n>`/`<ROW_LABEL_n>` + their tables `<ROW_DIM_TABLE_n>`/`<FACT_TABLE>`.
3. **Which fields as switchable COLUMNS?** Usually time grains from the calendar table (Month/Quarter/Year). → `<COL_FIELD_n>`/`<COL_LABEL_n>`.
4. **Which page?** Present existing pages or offer to create one. → page id for the file map.
5. **Chart title / subtitle?** Defaults: "Seasonality Heatmap" / gradient explanation. → `<CHART_TITLE>`, `<CHART_SUBTITLE>`.
6. **Heat color?** Default teal ramp `#F2F8F8 → #0E9594`; offer theme-matched alternatives (the video reference used purple).

## Tokens

| Token | Meaning | Example value |
|---|---|---|
| `<VISUAL_ID>` | 20-hex id, unique per visual (`secrets.token_hex(10)`) | `10fe27e69c1746dc8065` |
| `<MEASURES_TABLE>` | Measures home table | `_Measures` |
| `<CALENDAR_TABLE>` | Calendar table | `Calendar_Lookup` |
| `<FACT_TABLE>` | Fact table (also the ALLSELECTED anchor in Heat Norm) | `Dataset` |
| `<KPI_1>..<KPI_3>` | Base measure names offered in the KPI switcher | `Total Demand` |
| `<ROW_FIELD_1..3>` | Row candidate column names | `Category` |
| `<ROW_LABEL_1..3>` | Display labels for row candidates | `Category` |
| `<ROW_DIM_TABLE_2..3>` | Tables owning row fields 2/3 (field 1 may live on the fact table) | `Dim_Product` |
| `<COL_FIELD_1..3>` | Column candidate column names on the calendar table | `Month Name` |
| `<COL_LABEL_1..3>` | Display labels for column candidates | `Month` |
| `<CHART_TITLE>` | Matrix title | `Seasonality Heatmap` |
| `<CHART_SUBTITLE>` | Matrix subtitle | `Darker = higher — …` |

## How the mechanism works (do not simplify)

1. **Two field parameters** (`Heat Rows`, `Heat Columns`) are calculated tables of `("Label", NAMEOF('Table'[Col]), order)` tuples. The hidden `… Fields` column carries `extendedProperty ParameterMetadata = {"version":3,"kind":2}` and the visible column carries `relatedColumnDetails / groupByColumn` pointing at it — BOTH are required or Desktop treats it as a plain table. The matrix binds the parameter column in Rows/Columns via `queryState.<bucket>.fieldParameters` (parameterExpr + index/length) alongside the currently-resolved projection.
2. **Two plain switch tables** (`Heat KPI`, `Heat Display`) are label+order tuples with NO ParameterMetadata — they only drive `SELECTEDVALUE` in measures.
3. **`Heat KPI Value`** = `SWITCH(SELECTEDVALUE('Heat KPI'[KPI]), …)` over the base measures — the single measure the matrix displays.
4. **`Heat Norm`** reads BOTH selected parameters (via their hidden Order columns) and, per combo, computes scalar min/max: `MINX(SUMMARIZE(ALLSELECTED('<FACT_TABLE>'), <rowcol>, <colcol>), [Heat KPI Value])` (same with MAXX), then `DIVIDE(value − min, max − min)`. This renormalizes the gradient to whatever the user selected. **SWITCH branches must return scalars — never put a table expression (ADDCOLUMNS/SUMMARIZE) in a SWITCH branch or a VAR consumed as scalar.** ⚠️ The order numbers in `Heat Norm` MUST match the order values in the field-param partitions — if the user reorders parameter tuples, remap the measure (or its combos silently normalize against the wrong grain and everything renders near-white).
5. **`Heat BG Color`** buckets `[Heat Norm]` into a 5-step ramp (`#F2F8F8/#C9E5E4/#9FD3D1/#56AEAB/#0E9594`, blank → `#FFFFFF`). **`Heat Font Color`**: when `Heat Display` = "Heat Only", it returns `[Heat BG Color]` (text becomes invisible — the video's "no values" heatmap without touching the visual); otherwise white on dark cells (`norm > 0.6`), navy on light.
6. The matrix `objects.values` binds `backColor` + `fontColorPrimary` to those measures with selector `{data:[{dataViewWildcard:{matchingOption:1}}], metadata:"<MEASURES_TABLE>.Heat KPI Value"}` (metadata MUST stay), plus a second `{properties:{…}}` entry for measure-agnostic formatting.
7. Tutorial-derived polish baked into the template: style preset None, white 2px grid lines both directions (cell-spacing illusion), centered column headers, row/column subtotals OFF, Segoe UI Semibold values.

## Schema reference (verified)

- Field-param TMDL: 3 columns — visible (`sourceColumn: [Value1]`, `sortByColumn`, `relatedColumnDetails/groupByColumn`), hidden Fields (`[Value2]`, ParameterMetadata), hidden Order (`[Value3]`); calculated partition of tuples. Verified against DRPO `Parameter-Metric-Role.tmdl`.
- Matrix CF: `backColor`/`fontColorPrimary` as `{"solid":{"color":{"expr":{"Measure":{…}}}}}` — no gradient/fillRule serialization exists; ALWAYS use measure-bound colors.
- `visualContainerObjects.title/subTitle` use **`fontSize`** (NOT `textSize`); slicer `header`/`items` use **`textSize`**. Mixing them fails Desktop schema validation.
- Slicer default selection = `objects.general[0].properties.filter` with an `In` condition; for field-param slicers the Where targets the hidden `… Fields` column with the NAMEOF-style literal (e.g. `'''Dim_Product''[Product]'`).
- `visualContainerObjects` sits INSIDE `visual`, next to `objects`.

## File map (apply in this order)

1. `templates/field-param-heat-rows.tmdl` → `definition\tables\Heat Rows.tmdl` (+ `ref table 'Heat Rows'` in model.tmdl)
2. `templates/field-param-heat-columns.tmdl` → `definition\tables\Heat Columns.tmdl` (+ model ref)
3. `templates/switch-table-heat-kpi.tmdl` → `definition\tables\Heat KPI.tmdl` (+ model ref)
4. `templates/switch-table-heat-display.tmdl` → `definition\tables\Heat Display.tmdl` (+ model ref)
5. `templates/measures-heatmap.tmdl` → append 4 measures inside `<MEASURES_TABLE>.tmdl` (before the hidden `column Value`)
6. `templates/heatmap-matrix.json` → `pages\<PAGE_ID>\visuals\<VISUAL_ID>\visual.json` (~x=96 y=270, 1240×560)
7. `templates/kpi-selector-slicer.json`, `row-field-slicer.json`, `column-field-slicer.json` → three cards at y=86, x=96/416/736, 280×160
8. `templates/display-toggle-slicer.json` → toggle card at x=1056 y=96, 280×110

Regenerate every `lineageTag`/`<VISUAL_ID>` per target project; never reuse ids across visuals.

## Composition notes

- Pairs with **pbi-report-theme** (colors assume navy `#1F3A5F` / teal `#0E9594` palette) and sits alongside **slicer-pane-collapse** — the heat selector cards are page-level, NOT part of the collapsible filter pane.
- If a Year slicer from **kpi-sparkline-card** exists on the page, heat cells respect it automatically (`ALLSELECTED` keeps external filters).
- Extending KPIs later = one tuple in `Heat KPI.tmdl` + one SWITCH line in `Heat KPI Value`. Extending rows/columns = one tuple + the matching MINX/MAXX combo lines in `Heat Norm`.

## Validation

1. `json.load` every touched visual.json; TMDL indentation is TABS.
2. PBIP opens in Desktop with no schema warnings (watch for `textSize` vs `fontSize`).
3. Matrix shows the gradient immediately (if all cells are white, check Heat Norm order-mapping vs parameter tuple order).
4. Switch Row Field / Column Field / KPI — gradient must re-normalize each time.
5. "Heat Only" hides numbers (font = background); "Show Values" restores them.
6. Subtotals stay OFF; title + subtitle render (title needs BOTH `show:true` and non-empty text).
7. User verifies in Desktop and screenshots the result as `chart.png`.

## Universal model conventions (apply in EVERY skill)

- **Every measure the skill creates MUST carry a TMDL description** (`/// text` line directly above the `measure` declaration): one or two plain-English sentences covering what it returns, key behavior, and the pattern source. Users may never run the measure-description skill, so descriptions must ship with the skill itself.
- DAX table references ALWAYS single-quoted: `'Heat Rows'[Heat Rows]`.
- Dim tables prefixed `Dim_`, facts `Fact_` (or existing names kept as-is).
- DISTINCT calculated dim tables need `isNameInferred`, `sourceColumn: Table[Col]` (unquoted), no dataType.
- Measures live in the dedicated measures table (`_Measures` pattern: hidden `Value` column + `{BLANK()}` partition).
- New tables need a `ref table` line in `model.tmdl`.
- Visual ids: 20-hex via `secrets.token_hex(10)`; fresh `lineageTag` GUIDs per object.
- Save/close Desktop before editing files — Desktop re-saves the whole PBIP from memory.
