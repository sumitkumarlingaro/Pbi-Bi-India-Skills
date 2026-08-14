# Seasonality Heatmap Matrix

Builds a dynamic heatmap from a standard Power BI matrix visual. Users can switch the KPI, row field, column field, and whether values are shown, while the heat colors normalize at runtime for the current row-by-column selection.

## Design target
![Design target](chart.png)
The skill reproduces this layout - view the image before building.

## What it does

Creates field parameters, switch tables, measures, slicer cards, and a matrix formatted as a monochrome heatmap.

- Adds `Heat Rows` and `Heat Columns` field parameter tables.
- Adds `Heat KPI` and `Heat Display` switch tables.
- Wraps existing KPI measures in one switchable heatmap value measure.
- Computes runtime min/max normalization for the selected row and column combination.
- Uses measure-bound background and font colors to create the heatmap effect.
- Provides Show Values and Heat Only display modes without custom visuals.

## When to use it

- Let report users compare seasonality across different row and time-grain combinations.
- Switch among 2-4 existing KPI measures in one heatmap.
- Build a matrix heatmap without custom visuals or hardcoded thresholds.
- Add page-level selector cards that work alongside other page filters.

## Prerequisites

- PBIP project in PBIR + TMDL format with `definition\pages\...` and `definition\tables\...`.
- A calendar/date table related to the fact table and containing candidate column fields.
- A measures home table such as `_Measures`.
- 2-3 existing base KPI measures; the skill wraps them and does not define business logic.
- Row-candidate fields on dimension tables or low-cardinality fact columns.
- Missing dimension tables may be auto-created with a `DISTINCT` calculated table pattern and relationship.
- A target page with free space for three selector cards, one toggle card, and the matrix.
- Power BI Desktop recent enough to support field parameters with ParameterMetadata version 3.

## What it creates

| Artifact | Type | Purpose |
|---|---|---|
| `Heat Rows` | Field parameter table | Runtime row-field selector for the matrix. |
| `Heat Columns` | Field parameter table | Runtime column-field selector for the matrix. |
| `Heat KPI` | Switch table | Slicer-driven KPI choice. |
| `Heat Display` | Switch table | Slicer-driven Show Values / Heat Only choice. |
| `Heat KPI Value` | Measure | SWITCH wrapper over the selected base KPI measure. |
| `Heat Norm` | Measure | Runtime-normalized 0-1 value for the selected row-column grain. |
| `Heat BG Color` | Measure | Five-step heatmap background color ramp. |
| `Heat Font Color` | Measure | Text color or hidden-text effect for Heat Only mode. |
| `heatmap-matrix.json` visual | PBIR visual | Main matrix with measure-bound conditional colors. |
| KPI selector slicer | PBIR visual | Card for choosing the KPI. |
| Row field slicer | PBIR visual | Card for choosing the row field parameter. |
| Column field slicer | PBIR visual | Card for choosing the column field parameter. |
| Display toggle slicer | PBIR visual | Card for Show Values / Heat Only. |
| `ref table` lines | Model references | Adds new tables to `model.tmdl`. |

## Setup questions

1. Which KPI measures should be switchable; the agent scans and presents real measure names.
2. Which fields should be switchable rows.
3. Which fields should be switchable columns, usually time grains from the calendar table.
4. Which page to use or whether to create one.
5. Chart title and subtitle, with defaults from the skill.
6. Heat color, defaulting to the teal ramp or theme-matched alternatives.

The agent asks these in Step 0, one at a time, and never assumes answers.

## How to use

```text
Create a seasonality heatmap where users can switch KPI, row field, and month or quarter columns.
Add a heatmap matrix with Show Values and Heat Only modes to my PBIP report.
Build the dynamic heatmap using my existing Total Demand and Total Value measures.
```

The skill creates the parameter/switch tables, appends measures, writes the matrix and slicer visuals, then validates the gradient and switches in Desktop.

## Files in this folder

| File | Purpose |
|---|---|
| `chart.png` | Design target for selector cards, toggle styling, matrix layout, and heat colors. |
| `SKILL.md` | Skill instructions, prerequisites, Step 0 questions, mechanism, file map, and validation. |
| `templates\column-field-slicer.json` | Column field selector card visual template. |
| `templates\display-toggle-slicer.json` | Show Values / Heat Only toggle card visual template. |
| `templates\field-param-heat-columns.tmdl` | `Heat Columns` field parameter table template. |
| `templates\field-param-heat-rows.tmdl` | `Heat Rows` field parameter table template. |
| `templates\heatmap-matrix.json` | Main matrix visual template. |
| `templates\kpi-selector-slicer.json` | KPI selector card visual template. |
| `templates\measures-heatmap.tmdl` | Heatmap measures template. |
| `templates\row-field-slicer.json` | Row field selector card visual template. |
| `templates\switch-table-heat-display.tmdl` | `Heat Display` switch table template. |
| `templates\switch-table-heat-kpi.tmdl` | `Heat KPI` switch table template. |

## Notes and limitations

- The skill wraps existing KPI measures; it does not define business KPI logic.
- Field parameter metadata, related-column details, and query-state field parameter bindings must not be simplified.
- `Heat Norm` order numbers must match field-parameter tuple order or colors normalize against the wrong grain.
- Matrix conditional formatting uses measure-bound colors, not gradient/fillRule serialization.
- Regenerate every visual id and lineage tag per target project.
- Validate JSON, TMDL tab indentation, Desktop schema loading, switching behavior, Heat Only text hiding, subtitles, and subtotals off.
- Save and close Desktop before editing files because Desktop re-saves PBIP from memory.
