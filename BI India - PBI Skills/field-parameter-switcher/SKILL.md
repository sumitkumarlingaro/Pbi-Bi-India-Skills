# field-parameter-switcher

Turns any standard cartesian chart into a **dynamic metric/dimension explorer**: two field parameters (one of MEASURES, one of DIMENSION COLUMNS) drive a single clustered column chart, so end users switch what is measured and what it is broken down by — no bookmarks, no duplicate visuals. This is the general-purpose "make any chart dynamic" pattern; the same binding works on bar, line and area charts.

### Design Target
![Design target — reproduce this exact look](chart.png)
The output MUST visually match `chart.png` (layout, colors, fonts, spacing, slicer arrangement). View this image with the view tool BEFORE building: two white rounded selector cards top-left titled "Select a Metric:" and "Select a Dimension:" with radio items, and below them a full-width white card chart "Dynamic Metric Explorer" with teal columns, data labels above bars, subtle grey axes.

## Prerequisites (confirm each with the user before applying)

- PBIP project in **PBIR + TMDL** format.
- A measures home table (e.g. `_Measures`) with the candidate measures ALREADY defined — this skill only exposes them, it never creates business measures.
- Candidate dimension columns on dim tables or low-cardinality fact columns. Missing dim tables can be auto-created (DISTINCT calculated table + relationship — see kpi-sparkline-card `dim-table-distinct.tmdl` pattern).
- A target page with free content space: 2 selector cards (~y=86, 280×160) + chart below (~y=280, up to 1480×600).
- Power BI Desktop with **field parameters** support (ParameterMetadata version 3).

## Setup questions — ask the user first (Step 0)

1. **Which measures (KPIs) should be switchable in the Metric field parameter?** Scan the measures table and present the real measure names; user multi-selects **2–4** (more allowed, but the selector card grows). → `<METRIC_1>..<METRIC_n>` tuples in `field-param-metric.tmdl` (one tuple per metric, order 0..n-1).
2. **Which dimension columns should be switchable in the Dimension field parameter?** Scan dim tables + fact table for low-cardinality columns and present real candidates; user multi-selects **2–6** (avoid very high-cardinality fields on a column chart). → `<DIM_TABLE_n>`/`<DIM_FIELD_n>`/`<DIM_LABEL_n>` tuples in `field-param-dimension.tmdl`. If sizes differ from the 3-tuple templates, add/remove tuple lines — keep order values contiguous from 0.
3. **Default selections?** Which metric and which dimension should be pre-selected when the page opens. → the `Values` literal in each selector's `general.filter` (NAMEOF-style literal, e.g. `'''_Measures''[Total Demand]'`).
4. **Which chart type?** Default `clusteredColumnChart`; `barChart`, `lineChart` and `areaChart` accept identical Category/Y + fieldParameters binding — only `visualType` changes.
5. **Which page?** Present existing pages or offer to create one.
6. **Chart title / subtitle?** Defaults: "Dynamic Metric Explorer" / selector hint. → `<CHART_TITLE>`, `<CHART_SUBTITLE>`.

## Tokens

| Token | Meaning | Example value |
|---|---|---|
| `<VISUAL_ID>` | 20-hex id, unique per visual (`secrets.token_hex(10)`) | `3d5160799eb4bf3c2ee2` |
| `<MEASURES_TABLE>` | Measures home table | `_Measures` |
| `<METRIC_PARAM_TABLE>` | Name of the measures field-param table | `Chart Metric` |
| `<DIM_PARAM_TABLE>` | Name of the dimension field-param table | `Chart Dimension` |
| `<METRIC_1..n>` | Measure names offered in the metric switcher | `Total Demand` |
| `<DIM_TABLE_1..n>` | Table owning each dimension column | `Dataset`, `Dim_Product` |
| `<DIM_FIELD_1..n>` | Dimension column names | `Category` |
| `<DIM_LABEL_1..n>` | Display labels in the dimension switcher | `Category` |
| `<METRIC_SELECTOR_TITLE>` | Metric selector header | `Select a Metric:` |
| `<DIM_SELECTOR_TITLE>` | Dimension selector header | `Select a Dimension:` |
| `<CHART_TITLE>` | Chart title | `Dynamic Metric Explorer` |
| `<CHART_SUBTITLE>` | Chart subtitle | `Use the selectors above…` |

## How the mechanism works (do not simplify)

1. **Metric field parameter** = calculated table of `("Label", NAMEOF('<MEASURES_TABLE>'[Measure]), order)` tuples — NAMEOF over a MEASURE makes it a measure-type parameter; Desktop resolves the selected measure at query time. Same 3-column TMDL shape as a column parameter: visible column (`relatedColumnDetails/groupByColumn`), hidden `… Fields` column (`extendedProperty ParameterMetadata = {"version":3,"kind":2}`), hidden `… Order` column. BOTH relatedColumnDetails and ParameterMetadata are required.
2. **Dimension field parameter** = identical structure with `NAMEOF('Table'[Column])` tuples over columns (tables may differ per tuple).
3. **The chart binds parameters per bucket**: `queryState.Y.projections` holds the currently-resolved measure AND `queryState.Y.fieldParameters` holds `{parameterExpr: <metric param column>, index:0, length:1}`; `queryState.Category` does the same with the dimension param. The projection must be a REAL field (the default selection), not the parameter column itself — Desktop swaps it when the user changes the slicer.
4. **Selector slicers** target the parameter's visible column; default selection = `objects.general[0].properties.filter` with an `In` condition on the hidden `… Fields` column whose literal is the NAMEOF-style escaped reference (e.g. `'''_Measures''[Total Demand]'` — note the tripled quotes).
5. Single-select radio behaviour comes from the slicer's `selection` object (strict single select) cloned from the verified template.
6. Because both parameters resolve inside one visual, cross-filtering, sorting and data labels all keep working — no measure SWITCH wrapper is needed (unlike seasonality-heatmap-matrix, which needs one for color normalization).

## Schema reference (verified)

- Field-param TMDL verified against DRPO `Parameter-Metric-Role.tmdl` (measure-type: `NAMEOF('_Measures'[Tasks Count])`).
- `fieldParameters` array sits INSIDE the bucket object (`Y`/`Category`), sibling of `projections`.
- `visualContainerObjects.title/subTitle` use **`fontSize`** (NOT `textSize`); slicer `header`/`items` use **`textSize`**.
- Title needs BOTH `show: true` and non-empty `text`.
- Card styling (white background, border radius 15, navy dropShadow 85% transparency) lives in `visualContainerObjects`, INSIDE `visual`.

## File map (apply in this order)

1. `templates/field-param-metric.tmdl` → `definition\tables\<METRIC_PARAM_TABLE>.tmdl` (+ `ref table '<METRIC_PARAM_TABLE>'` in model.tmdl, placed with the other table refs BEFORE `ref cultureInfo`)
2. `templates/field-param-dimension.tmdl` → `definition\tables\<DIM_PARAM_TABLE>.tmdl` (+ model ref)
3. `templates/metric-selector-slicer.json` → `pages\<PAGE_ID>\visuals\<VISUAL_ID>\visual.json` at x=96 y=86, 280×160
4. `templates/dimension-selector-slicer.json` → x=416 y=86, 280×160
5. `templates/switcher-column-chart.json` → x=96 y=280, 1480×600

Regenerate every `lineageTag` GUID and `<VISUAL_ID>` per target project.

## Composition notes

- Pairs with **pbi-report-theme** (teal `#0E9594` fill, navy `#1F3A5F` titles, grey `#5C7185` labels).
- The selector cards use the same white-card style as **seasonality-heatmap-matrix** — keep sizes/positions consistent when both live in one report.
- To make MULTIPLE charts obey the same selectors, bind the same parameter tables' `fieldParameters` into each chart — one pair of slicers drives them all.
- Adding a metric later = one tuple in the metric param table (no visual edit needed). Same for dimensions.
- For line/area variants set `visualType` accordingly and move the dimension param to the Category (axis) bucket — identical structure.

## Validation

1. `json.load` every touched visual.json; TMDL indentation is TABS; model refs sit before `ref cultureInfo`.
2. PBIP opens in Desktop with no schema warnings.
3. Chart renders with the default metric/dimension; data labels show.
4. Switching Metric changes the measure AND the axis scale; switching Dimension swaps the X axis.
5. Both selectors enforce single-select; default selections persist on page load.
6. No leftover `<TOKEN>` strings in any applied file.
7. User verifies in Desktop and screenshots the result as `chart.png`.

## Universal model conventions (apply in EVERY skill)

- **Every measure the skill creates MUST carry a TMDL description** (`/// text` line directly above the `measure` declaration): one or two plain-English sentences covering what it returns, key behavior, and the pattern source. Users may never run the measure-description skill, so descriptions must ship with the skill itself.
- DAX table references ALWAYS single-quoted: `'Chart Metric'[Chart Metric]`.
- Dim tables prefixed `Dim_`; DISTINCT calculated dim tables need `isNameInferred` + unquoted `sourceColumn: Table[Col]`, no dataType.
- Measures live in the dedicated measures table (`_Measures` pattern).
- New tables need a `ref table` line in `model.tmdl`.
- Visual ids: 20-hex via `secrets.token_hex(10)`; fresh `lineageTag` GUIDs per object.
- Save/close Desktop before editing files — Desktop re-saves the whole PBIP from memory.
