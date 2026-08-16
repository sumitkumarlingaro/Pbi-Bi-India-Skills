# kpi-sparkline-card

Goal: build modern "glow" KPI cards — a rounded white card whose soft outer glow is conditionally colored by performance, containing an SVG icon, a Card (new) `cardVisual` with the KPI value (display units NONE) and a reference label showing the % change vs the previous period with ▲/▼ and conditional font color, plus a smooth sparkline area chart at the bottom. One visual group per KPI.

![Design target - reproduce this exact look](chart.png)

> The PNG above is THE DESIGN TARGET — reproduce this exact look. VIEW it before building.
> `chart-2.png` shows the full card row in context.

## Prerequisites (confirm each with the user before applying)

1. A PBIP project with PBIR format (`definition\pages\...`), report JSON schema 2.11.0.
2. A calendar/date table marked as date table, with a contiguous `Date` column and a Year/Quarter/Month hierarchy (see `templates\calendar-lookup.tmdl` if missing).
3. A relationship from the fact table date to the calendar table (required for `DATEADD`).
4. A dedicated measure table (e.g. `_Measures` — `Measures` is reserved).
5. Base measures already exist for every KPI (e.g. `Total Sales`). This skill only adds delta/CF measures.
6. Power BI Desktop closed, or user saves first — Desktop re-saves the whole PBIP from memory and will overwrite file edits.

## Setup questions — ask the user first (Step 0)

1. Which KPIs (base measures)? One glow card is generated per KPI.
2. Comparison period: **vs last MONTH (default, as in the design target), QUARTER, or YEAR**? The same skill generates any variant — it only changes `<PERIOD>`, `<PERIOD_LABEL>` and the measure names (e.g. `Sales vs Last Quarter`).
3. Which page, and where (x/y)? Default card size 269×243, gap ~24px.
4. Positive / negative colors (defaults: `#0E9594` teal / `#C0392B` red)?
5. Accent color for the circle icons (default `#0E9594`)? Distinct SVG glyph per KPI or same?
6. Does the page already have Year and Qtr/Month slicers? If not, this skill adds them (`year-slicer.json`, `drill-slicer.json`); sparklines must be excluded from the Qtr/Month slicer via `visualInteractions` (see Composition notes).

## Tokens

| Token | Meaning | Example |
|---|---|---|
| `<MEASURE_TABLE>` | Measure table name | `_Measures` |
| `<BASE_MEASURE>` | Existing base measure | `Total Demand` |
| `<DELTA_MEASURE>` | New ▲/▼ % change measure | `Demand vs Last Month` |
| `<CF_MEASURE>` | New hex color measure | `CF Demand Last Month` |
| `<CALENDAR_TABLE>` / `<DATE_COLUMN>` | Date table / date column | `Calendar_Lookup` / `Date` |
| `<PERIOD>` | DATEADD interval: `MONTH` \| `QUARTER` \| `YEAR` | `MONTH` |
| `<PERIOD_LABEL>` | Text in reference-label title: `month` \| `quarter` \| `year` | `month` |
| `<POSITIVE_HEX>` / `<NEGATIVE_HEX>` | CF colors | `#0E9594` / `#C0392B` |
| `<ACCENT_HEX>` | Icon circle fill | `#0E9594` |
| `<CARD_LABEL>` | Small label above the value (UPPERCASE) | `TOTAL DEMAND` |
| `<GROUP_ID>` `<SHAPE_ID>` `<IMAGE_ID>` `<CARD_ID>` `<SPARKLINE_ID>` | 20-hex visual ids (`secrets.token_hex(10)`) | `b5e8a82e...` |
| `<FIELD_ID>` | `field-<uuid4>` reference-label id | `field-9dd1...` |
| `<ICON_SVG>` | Registered SVG file name | `kpidemand.svg` |
| `<YEAR_SLICER_ID>` | Year slicer visual id | `d539e7fe...` |
| `<DRILL_SLICER_ID>` | Qtr/Month date-hierarchy slicer visual id | `9f35772e...` |
| `<DEFAULT_YEAR>` | Pre-selected year in Year slicer filter | `2018` |
| `<HEADER_HEX>` | Slicer header font color | `#1F3A5F` |
| `<LT_nn>` | Fresh lineageTag GUIDs | — |

## How the mechanism works (do not simplify)

- **Glow** — the background is a `shape` (rectangle, roundEdge 20, white fill, `#E6E6E6` outline) whose `objects.glow` is `[{show:true}, {color: <measure-bound>, transparency:"44D", selector:{id:"default"}}]`. Binding the glow color to `<CF_MEASURE>` makes the halo turn green/red with performance.
- **Delta measure** — `DATEADD('<CALENDAR_TABLE>'[<DATE_COLUMN>], -1, <PERIOD>)` computes the previous period; the RETURN builds `▲  4.2%` via `UNICHAR(9650/9660)` + `FORMAT(ABS(_pct),"0.0%")`, or `–` (UNICHAR 8211) when blank. Because it returns TEXT, no format string is needed and it can feed a reference label directly.
- **Card (new)** — `cardVisual` with the base measure in the `Data` bucket. `value.labelDisplayUnits = "1D"` = display units **None** (mandatory — dynamic format strings on the measure then control formatting). The reference label carries the delta: `referenceLabel.value` = `<DELTA_MEASURE>`, `referenceLabelTitle.titleText` = `'vs past <PERIOD_LABEL>'`, `referenceLabelValue.valueDisplayUnits = "1D"` and `valueFontColor` bound to `<CF_MEASURE>`. Reference-label object entries need BOTH the `selector.metadata` (measure queryRef) AND the shared `selector.id = <FIELD_ID>`; the entry binding the measure also needs `data:[{dataViewWildcard:{matchingOption:0}}]` and `order:0`.
- **Sparkline** — an `areaChart` (date hierarchy on Category, base measure on Y) styled as a sparkline: `lineStyles` `lineChartType:'smooth'` + `interpolationSmooth:'monotoneX'`, `strokeWidth 2D`, markers off, fill `transparency 85D`, all axes/legend/labels off.
- **Icon** — an `image` visual pointing at a registered SVG via `general.imageUrl.expr.ResourcePackageItem {PackageName:"RegisteredResources", PackageType:1, ItemName:"<ICON_SVG>"}`. The SVG file goes in `StaticResources\RegisteredResources\` AND must be listed in `report.json → resourcePackages → RegisteredResources.items` as `{name, path, type:"Image"}`.
- **Group** — all five visuals share `parentGroupName: <GROUP_ID>` with group-relative positions; the group visual.json is `{name, position, visualGroup:{displayName, groupMode:"ScaleMode"}}` (no `visual` key).

## Schema reference (verified)

- Shape glow / measure-bound properties: DRPO reference project; render-verified in Nova Retail (Aug 2026 challenge).
- `cardVisual` reference labels: user-verified Desktop serialization (Nova Retail) — see `templates\kpi-card-new.json`.
- areaChart smooth lineStyles: Error Bars reference project.
- image + ResourcePackageItem: DRPO reference project.
- `visualInteractions` array lives at top level of `page.json`: `[{source, target, type:"NoFilter"}]`.
- `visualContainerObjects` is INSIDE the `visual` object, never at visual.json root.

## File map (apply in this order)

| # | Template | Target | Notes |
|---|---|---|---|
| 1 | `templates\calendar-lookup.tmdl` | `definition\tables\` | Only if no date table. Add `ref table` to model.tmdl. |
| 2 | `templates\measures-glow-kpi.tmdl` | append to `<MEASURE_TABLE>.tmdl` | One `<DELTA_MEASURE>` + `<CF_MEASURE>` pair per KPI. |
| 3 | `templates\icon-sample.svg` | `StaticResources\RegisteredResources\<ICON_SVG>` | One per KPI; register each in `report.json`. |
| 4 | `templates\glow-group.json` | `pages\<page>\visuals\<GROUP_ID>\visual.json` | Page-absolute position; 269×243. |
| 5 | `templates\glow-bg-shape.json` | `visuals\<SHAPE_ID>\` | 0,0 269×243 z=0. |
| 6 | `templates\icon-image.json` | `visuals\<IMAGE_ID>\` | 205,18 44×44 z=500. |
| 7 | `templates\kpi-card-new.json` | `visuals\<CARD_ID>\` | 12,12 245×128 z=400. |
| 8 | `templates\sparkline-areachart.json` | `visuals\<SPARKLINE_ID>\` | 4,146 261×93 z=300. |
| 9 | `templates\year-slicer.json` | `pages\<page>\visuals\<YEAR_SLICER_ID>\` | Skip if page already has a Year slicer. Dropdown, strict single-select, default `<DEFAULT_YEAR>`. Filters everything incl. sparklines. |
| 10 | `templates\drill-slicer.json` | `pages\<page>\visuals\<DRILL_SLICER_ID>\` | Skip if already present. Qtr+Month hierarchy dropdown. |
| 11 | `templates\visual-interactions.json` | merge into `pages\<page>\page.json` | One entry per (`<DRILL_SLICER_ID>`, sparkline). |

`templates\dim-table-distinct.tmdl` — helper for a missing dim table (DISTINCT over quoted fact table).

## Composition notes

- Repeat steps 4–8 per KPI with fresh ids; step horizontally by width + ~24px gap.
- Children use group-relative coordinates; z inside group: shape 0 < sparkline 300 < card 400 < image 500.
- The card visual is transparent (background/header/shadow/title all off) so the shape's glow and the icon show through.
- **Slicer interaction**: keep a standalone Year slicer filtering everything; set the Qtr/Month drill slicer → each sparkline to `NoFilter` in `page.json` `visualInteractions` so sparklines keep the full trend.
- To generate a QUARTER or YEAR variant later, rerun with different `<PERIOD>`/`<PERIOD_LABEL>` and new measure names — visuals templates are period-agnostic except the reference-label title literal and the bound measure names.
- Composes with pbi-report-theme (colors), page-layout-navigation (canvas grid: content x=96, y≥90), slicer-pane-collapse.

## Validation

1. Every visual.json parses and uses schema 2.11.0.
2. No duplicate visual ids; children reference an existing `<GROUP_ID>`.
3. TMDL: measure names ASCII, table names in DAX single-quoted, fresh lineageTags, no format strings on the text delta measure.
4. Each `<ICON_SVG>` exists in RegisteredResources folder AND `report.json` items.
5. Open in Desktop: value shows with NO display-unit scaling; glow + delta color flip green/red; sparkline smooth with no axes; Qtr/Month slicer does NOT filter sparklines; Year slicer does.
6. After user verification, resync templates from the project and RE-TOKENIZE (zero project-specific names).

## Universal model conventions (apply in EVERY skill)

- **Every measure the skill creates MUST carry a TMDL description** (`/// text` line directly above the `measure` declaration): one or two plain-English sentences covering what it returns, key behavior, and the pattern source. Users may never run the measure-description skill, so descriptions must ship with the skill itself.
- Table names in DAX ALWAYS single-quoted: `DISTINCT('Dataset'[Product])`.
- Dim tables `Dim_<name>`, fact tables `Fact_<name>`.
- Measure table named `_Measures` (`Measures` is reserved); ASCII-only measure names.
- Color measures return hex strings only (no format string).
- Calc tables from DISTINCT need `isNameInferred` + `sourceColumn: Table[Col]` and no dataType.
- Display units: `labelDisplayUnits`/`valueDisplayUnits` `"1D"` = None.
- New ids: 20-hex via `secrets.token_hex(10)`; lineageTags fresh GUIDs.
