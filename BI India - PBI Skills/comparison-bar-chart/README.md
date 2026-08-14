# Comparison Bar Chart (Error-Bar Delta Pattern)

Adds a horizontal clustered bar chart to a PBIP report that compares each category's actual value against a comparison value and renders the difference as green (gain) / red (loss) error bars anchored on two invisible helper bars. A dropdown slicer drives the comparison context.

## What it does

This skill adds the semantic model objects and PBIR visuals needed for a comparison bar chart page.

- Builds the chart from three Y-axis measures: the visible base bar, an invisible anchor bar hosting the positive error bar, and an invisible dummy anchor hosting the negative error bar.
- Creates the comparison measures: difference, positive-only difference, negative-only difference, rank, dynamic data label (actual | comparison), label font color, and conditional bar color.
- Adds a constant reference line at the anchor value beyond the longest bar.
- Adds the mode-specific slicer: a synced fiscal year dropdown, a single-select disconnected item dropdown, or none.
- Optionally creates a calendar lookup table and fact relationship, or a disconnected slicer table, depending on the mode.

## Comparison modes

Exactly one mode is applied per chart.

| Mode | What is compared | Slicer |
|---|---|---|
| previous-period | Each category's value in the selected year vs the same category one period earlier | Year slicer on the calendar table (synced, dropdown) |
| selected-category | Every category's value vs the value of one category picked in a slicer | Item slicer on a disconnected category table (single-select dropdown) |
| selected-region | Every country/region's value vs the value of one country/region picked in a slicer | Item slicer on a disconnected region table (single-select dropdown) |
| aggregate-of-all | Each category's value vs an aggregate (average, median, min, or max) of all categories in scope | None required (optional year slicer) |

selected-category and selected-region are the same construction with different token values.

## When to use it

- You need to show, per category, how the actual value compares to a benchmark: last year, a chosen peer, or the average of all.
- Your fact table has the numeric column(s) for the base measure and a category (axis) column.
- You want green and red delta bars showing whether each category is above or below the comparison value.
- You want data labels reading actual value, a pipe, then the comparison prefix and value, with green/red font by sign.
- You are editing an existing PBIP project in PBIR + TMDL format.

## Prerequisites

- Existing PBIP project with Report and SemanticModel folders in TMDL format.
- Fact table already loaded with the numeric column(s) for the base measure and the category column.
- For previous-period mode: a date column on the fact table; an existing calendar table with a year column is reused if present.
- Report definition uses PBIR enhanced format with `definition\pages`.
- Power BI Desktop supports visual container schema 2.11.0 and error bars on clustered bar charts.

## What it creates

| Artifact | Type | Purpose |
|---|---|---|
| `<CALENDAR_TABLE>` | Calculated table (previous-period only, if none exists) | Calendar lookup with Date and year columns. |
| `<RELATIONSHIP_ID>` | Relationship (previous-period only, if calendar created) | Active fact-date to calendar-date relationship. |
| `<SLICER_TABLE>` | Calculated table (selected-item modes only) | Disconnected table built with DISTINCT over the category column; never related. |
| `<MEASURE_TABLE>` | Table | Dedicated measure home table, or destination for merged measure blocks. |
| `<BASE_MEASURE>` | Measure | Actual value plotted as the visible bar. |
| `<COMPARISON_MEASURE>` | Measure | Previous-period, selected-item, or aggregate comparison value (one mode fragment). |
| `<DIFF_MEASURE>` / `<POSITIVE_DIFF_MEASURE>` / `<NEGATIVE_DIFF_MEASURE>` | Measures | Difference and its sign-split variants feeding the error bars. |
| `<ANCHOR_MEASURE>` / `<DUMMY_ANCHOR_MEASURE>` | Measures | Invisible anchor bars (max of all bars x scale factor) hosting the error bars. |
| `<RANK_MEASURE>` | Measure | Category ranking used for top-N highlighting. |
| `<DATA_LABEL_MEASURE>` / `<LABEL_COLOR_MEASURE>` / `<BAR_COLOR_MEASURE>` | Measures | Dynamic data label, conditional label font color, and conditional bar fill. |
| `<PAGE_ID>` | Report page | Page hosting the comparison visuals (or reuse an existing page). |
| `<CHART_VISUAL_ID>` | Bar chart visual | Clustered bar chart with error bars, reference line, colors, and labels. |
| `<YEAR_SLICER_VISUAL_ID>` | Slicer visual (previous-period; optional for aggregate) | Single-select year dropdown with `<DEFAULT_YEAR>`; first data year excluded. |
| `<ITEM_SLICER_VISUAL_ID>` | Slicer visual (selected-item modes) | Single-select item dropdown with `<DEFAULT_ITEM>`. |

## Setup questions

1. Which comparison mode should be applied: previous-period, selected-category, selected-region, or aggregate-of-all?
2. What base measure should be plotted, and what DAX and format string should define it?
3. Which fact table, category (axis) column, and — for previous-period — date/calendar table and default year should be used?
4. For aggregate-of-all: which iterator (AVERAGEX, MEDIANX, MINX, MAXX)? For selected-item modes: which default item?
5. What title, colors, anchor scale factor, top-N count, visual positions, page, and generated IDs should be used?

The agent asks which comparison mode the user wants before generating anything.

## How to use

```text
Create a comparison bar chart of sales by product vs previous year.
Build a comparison bar chart where every category is compared to one picked in a slicer.
Add a bar chart comparing each store's profit to the average of all stores.
```

The agent confirms the mode and token values, substitutes the templates, and validates the PBIP in Desktop.

## Files in this folder

| File | Purpose |
|---|---|
| `SKILL.md` | Skill instructions, tokens, substitution rules, ordered file map, and validation checklist. |
| `templates\calendar-lookup.table.tmdl` | Calendar lookup table template (previous-period mode). |
| `templates\calendar-relationship.tmdl` | Fact-to-calendar relationship template (previous-period mode). |
| `templates\comparison-measures.table.tmdl` | Measure table with base, diff, anchor, rank, label, and color measures. |
| `templates\comparison-measure-previous-period.tmdl` | Comparison + bar-color measure fragment for previous-period mode. |
| `templates\comparison-measure-selected-item.tmdl` | Comparison + bar-color measure fragment for selected-category/region modes. |
| `templates\comparison-measure-aggregate.tmdl` | Comparison + bar-color measure fragment for aggregate-of-all mode. |
| `templates\disconnected-slicer.table.tmdl` | Disconnected slicer table template (selected-item modes). |
| `templates\comparison-bar-chart.visual.json` | Clustered bar chart visual with error bars, anchors, and labels. |
| `templates\year-slicer.visual.json` | Synced fiscal year dropdown slicer visual template. |
| `templates\item-slicer.visual.json` | Single-select item dropdown slicer visual template. |
| `templates\page.json` | Report page template. |
| `templates\pages.json` | PBIR page registry template. |

## Notes and limitations

- Never guess table or column names; copy them exactly from existing `.tmdl` files.
- Keep DAX and TMDL table references single-quoted as the templates show; names without spaces need no quotes in relationship references.
- Preserve TMDL indentation exactly (tabs) and scan generated files for leftover `<TOKEN>` strings.
- GUID and 20-hex ID tokens must be freshly generated and unique.
- If a measure table already exists, merge only the measure blocks instead of replacing the file, and skip the base measure block when the measure already exists.
- Append exactly one mode fragment per chart — the measure table must contain one comparison measure and one bar-color measure.
- The disconnected slicer table must never get a relationship entry.
- Validate by opening the PBIP in Desktop and checking invisible anchors, the reference line, error-bar colors, data labels, and slicer interactions per mode.
