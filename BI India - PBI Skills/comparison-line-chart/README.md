# Year-over-Year Comparison Line Chart

Adds a slicer-driven fiscal year comparison line chart to a PBIP report. It plots a current-year measure by month, overlays previous-year marker values, and connects the two series with vertical error bars.

## Design target
![Design target](chart.png)
The skill reproduces this layout - view the image before building.

## What it does

This skill adds the semantic model objects and PBIR visuals needed for a year-over-year trend comparison page.

- Creates a dedicated calendar lookup table for fiscal year, month, and quarter analysis.
- Creates or merges a measure table containing the base measure and three comparison measures.
- Adds a fiscal year dropdown slicer with a default selected year.
- Optionally adds a business category dropdown slicer.
- Adds a line chart with current-year line, previous-year markers, error-bar connectors, and colored higher/lower labels.

## When to use it

- You need to compare a selected fiscal year against the previous fiscal year by month.
- Your fact table has a date column and numeric columns for a base measure.
- You want green and red previous-year markers showing whether current year is higher or lower.
- You want an optional category slicer to filter the comparison.
- You are editing an existing PBIP project in PBIR + TMDL format.

## Prerequisites

- Existing PBIP project with Report and SemanticModel folders in TMDL format.
- Fact table already loaded in the semantic model with a date column and numeric column(s) for the base measure.
- Fact table date column covers at least two consecutive fiscal years.
- Report definition uses PBIR enhanced format with `definition\pages`.
- Power BI Desktop supports visual container schema 2.11.0 and error bars on line charts.

## What it creates

| Artifact | Type | Purpose |
|---|---|---|
| `<CALENDAR_TABLE>` | Calculated table | Calendar lookup with Date, fiscal year, month, month sort, fiscal quarter, and quarter sort columns. |
| `<MEASURE_TABLE>` | Table | Dedicated measure home table, or destination for merged measure blocks. |
| `<BASE_MEASURE>` | Measure | Current-year measure plotted as the continuous line. |
| `<PY_MEASURE>` | Measure | Previous-year value of the base measure. |
| `<HIGHER_MEASURE>` | Measure | Previous-year marker value shown when current year is higher. |
| `<LOWER_MEASURE>` | Measure | Previous-year marker value shown when current year is lower. |
| `<RELATIONSHIP_ID>` | Relationship | Active fact-date to calendar-date relationship. |
| `<PAGE_NAME>` | Report page | Page hosting the comparison visuals. |
| `<YEAR_SLICER_VISUAL_ID>` | Slicer visual | Single-select fiscal year dropdown with `<DEFAULT_YEAR>`. |
| `<CATEGORY_SLICER_VISUAL_ID>` | Optional slicer visual | Category dropdown using `<CATEGORY_TABLE>` and `<CATEGORY_COLUMN>`. |
| `<LINE_CHART_VISUAL_ID>` | Line chart visual | Current-year line, previous-year markers, error bars, colors, and labels. |

## Setup questions

1. Which fact table and date column should drive the calendar relationship?
2. What base measure should be plotted, and what DAX and format string should define it?
3. What fiscal year start month, calendar end date, default year, and page should be used?
4. Should an optional category slicer be added, and if so which category table, column, and default category?
5. What title, colors, tooltip measures, visual positions, and generated IDs should be used?

The agent asks setup questions one at a time and never assumes answers.

## How to use

```text
Add a year-over-year comparison line chart for EV penetration by fiscal month.
Create a comparison line chart with fiscal year slicer and previous-year markers.
Build the YoY trend visual and include a category slicer for vehicle category.
```

The agent confirms the required fields and measures, substitutes the templates, and validates the PBIP in Desktop.

## Files in this folder

| File | Purpose |
|---|---|
| `chart.png` | Design target image to reproduce. |
| `SKILL.md` | Skill instructions, tokens, substitution rules, file map, and validation checklist. |
| `templates\calendar-table.tmdl` | Calculated calendar lookup table template. |
| `templates\category-slicer-visual.json` | Optional category dropdown slicer visual template. |
| `templates\line-chart-visual.json` | Comparison line chart visual template. |
| `templates\measures-table.tmdl` | Measure table and comparison measures template. |
| `templates\model.tmdl` | Model reference template for new tables. |
| `templates\page.json` | Report page template. |
| `templates\pages.json` | PBIR page registry template. |
| `templates\relationships.tmdl` | Fact-to-calendar relationship template. |
| `templates\year-slicer-visual.json` | Fiscal year dropdown slicer visual template. |

## Notes and limitations

- Never guess table or column names; copy them exactly from existing `.tmdl` files.
- Keep DAX and TMDL table references single-quoted as the templates show.
- Preserve TMDL indentation exactly and scan generated files for leftover `<TOKEN>` strings.
- GUID and 20-hex ID tokens must be freshly generated and unique.
- If a measure table already exists, merge only the four measure blocks instead of replacing the file.
- Validate by opening the PBIP in Desktop and checking slicers, markers, error bars, labels, and optional category filtering.
