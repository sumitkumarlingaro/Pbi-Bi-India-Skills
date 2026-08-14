# Field Parameter Switcher

Turns a standard cartesian chart into a dynamic metric and dimension explorer. Two field parameters drive one chart so users can switch both the measure and the breakdown field without bookmarks or duplicate visuals.

## Design target
![Design target](chart.png)
The skill reproduces this layout - view the image before building.

## What it does

This skill builds the field-parameter tables, selector slicers, and chart wiring for a single dynamic explorer visual.

- Creates a metric field parameter over existing measures.
- Creates a dimension field parameter over selected dimension or low-cardinality fact columns.
- Adds two white rounded selector cards for metric and dimension choices.
- Adds a dynamic chart titled with `<CHART_TITLE>`, defaulting to a clustered column chart.
- Binds field parameters inside the chart buckets so the selected fields resolve at query time.

## When to use it

- You want one chart to switch between multiple existing KPIs.
- You want one chart to switch between multiple dimension breakdowns.
- You want this behavior without bookmarks, duplicate visuals, or a DAX `SWITCH` wrapper.
- You need a reusable selector pair that can also drive multiple charts.
- You are working in a PBIP project with PBIR + TMDL.

## Prerequisites

- PBIP project in PBIR + TMDL format.
- Measures home table, such as `_Measures`, with candidate measures already defined.
- Candidate dimension columns on dimension tables or low-cardinality fact columns.
- Missing dimension tables may be auto-created using a DISTINCT calculated table and relationship pattern.
- Target page with free content space for two selector cards and the chart.
- Power BI Desktop with field parameters support, ParameterMetadata version 3.

## What it creates

| Artifact | Type | Purpose |
|---|---|---|
| `<METRIC_PARAM_TABLE>` | Calculated table | Measure field parameter table with NAMEOF measure tuples. |
| `<DIM_PARAM_TABLE>` | Calculated table | Dimension field parameter table with NAMEOF column tuples. |
| `<METRIC_1..n>` | Field parameter tuples | Switchable measures in contiguous order. |
| `<DIM_TABLE_1..n>` / `<DIM_FIELD_1..n>` | Field parameter tuples | Switchable dimension columns in contiguous order. |
| `<METRIC_SELECTOR_TITLE>` | Slicer header | Metric selector title, defaulting to `Select a Metric:`. |
| `<DIM_SELECTOR_TITLE>` | Slicer header | Dimension selector title, defaulting to `Select a Dimension:`. |
| `metric-selector-slicer.json` visual | Slicer visual | Single-select radio selector for the metric parameter. |
| `dimension-selector-slicer.json` visual | Slicer visual | Single-select radio selector for the dimension parameter. |
| `switcher-column-chart.json` visual | Chart visual | Dynamic chart using parameter-aware Y and Category buckets. |
| `<CHART_TITLE>` / `<CHART_SUBTITLE>` | Visual text | Chart title and subtitle. |

## Setup questions

1. Which measures should be switchable in the Metric field parameter?
2. Which dimension columns should be switchable in the Dimension field parameter?
3. Which metric and dimension should be selected by default?
4. Which chart type should be used: clustered column, bar, line, or area?
5. Which page should host the visuals?
6. What chart title and subtitle should be used?

The agent asks setup questions one at a time and never assumes answers.

## How to use

```text
Create a dynamic metric and dimension switcher chart on this report page.
Add field parameter selectors so users can switch KPIs and dimensions.
Turn this clustered column chart into a dynamic metric explorer.
```

The agent scans real measures and candidate dimensions, asks for selections, then applies the parameter and visual templates.

## Files in this folder

| File | Purpose |
|---|---|
| `chart.png` | Design target image to reproduce. |
| `SKILL.md` | Skill instructions, tokens, mechanism details, file map, and validation checklist. |
| `templates\dimension-selector-slicer.json` | Dimension selector slicer visual template. |
| `templates\field-param-dimension.tmdl` | Dimension field parameter table template. |
| `templates\field-param-metric.tmdl` | Metric field parameter table template. |
| `templates\metric-selector-slicer.json` | Metric selector slicer visual template. |
| `templates\switcher-column-chart.json` | Dynamic chart visual template. |

## Notes and limitations

- The skill exposes existing business measures; it does not create them.
- `relatedColumnDetails` and hidden `ParameterMetadata` are both required for field parameters.
- Default slicer selections use NAMEOF-style escaped literals on the hidden parameter fields column.
- If tuple counts change, add or remove tuple lines and keep order values contiguous.
- Regenerate every `lineageTag` GUID and `<VISUAL_ID>` per target project.
- Validate JSON, TMDL indentation, model refs, single-select selectors, default selections, and absence of leftover `<TOKEN>` strings.
