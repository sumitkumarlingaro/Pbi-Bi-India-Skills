# Last N Months Trend Line Chart

Adds a dynamic trailing-N-months line chart to an existing Power BI PBIP project.
It lets a report user choose a reference month-year and a lookback length, then plots the selected KPI over that window.

## Design target

![Design target](chart.png)

The skill reproduces this layout - view the image before building. A month-year dropdown slicer and an `NMonths` numeric-range slider sit across the top; below them a white chart card holds the trend line, whose stroke uses a light-to-dark value gradient with no markers, no legend and horizontal gridlines only.

## What it does

This skill updates a PBIP project with model objects and PBIR visuals for a trailing-month trend analysis.

- Adds or reuses a previous-date calendar table for the line chart X-axis.
- Adds or reuses an N-months what-if parameter table built with `GENERATESERIES`.
- Adds an inactive relationship between the connected calendar and previous-date calendar.
- Adds a KPI-specific trend measure that uses `REMOVEFILTERS`, `USERELATIONSHIP`, and `DATESINPERIOD`.
- Adds two slicers and one line chart to an existing report page.
- Applies a value-based two-color gradient to the line stroke.

## When to use it

- You need a line chart that always ends at a user-selected reference month.
- You want users to choose how many prior months to include in the trend.
- You have an existing KPI measure or a fact-table numeric column to trend.
- You need the chart axis to show months before the selected slicer month.
- You want conditional line coloring from low to high KPI values.

## Prerequisites

- An existing PBIP project with Report and SemanticModel folders in TMDL format.
- The project opens in Power BI Desktop.
- A calendar table exists and is actively related to the fact table on a date column.
- The calendar table exposes a chronological month-year label column with a numeric sort column.
- If the calendar table or relationship does not exist, create it after asking which column to use.
- A KPI exists as either a measure or a fact table plus numeric column to `SUM`.
- A report page already exists to receive the visuals.
- The N-months slicer must use the parameter value column, not the measure.
- The trend measure must refer to the N-months value measure.

## What it creates

| Artifact | Type | Purpose |
|---|---|---|
| `<PREVIOUS_CALENDAR_TABLE>` such as `DimPreviousDate` | Calculated table | Copy of `<CALENDAR_TABLE>` used by the line chart X-axis. |
| `<PARAMETER_TABLE>` such as `NMonth(s)` | Calculated table | What-if parameter table with values from `0` to `<PARAMETER_MAX>`. |
| `<PARAMETER_VALUE_MEASURE>` such as `NMonth(s) Value` | Measure | Reads the selected N-months value with `SELECTEDVALUE`. |
| `<PARAM_RELATIONSHIP_ID>` | Inactive relationship | Joins `<CALENDAR_TABLE>` to `<PREVIOUS_CALENDAR_TABLE>` on `<CALENDAR_DATE_COLUMN>`. |
| `<TREND_MEASURE>` such as `SalesPreviousPeriod` | Measure | Calculates the KPI over the trailing period. |
| `<PERIOD_SLICER_VISUAL_ID>` | PBIR visual | Single-select dropdown on `<CALENDAR_TABLE>[<MONTHYEAR_COLUMN>]`. |
| `<NMONTHS_SLICER_VISUAL_ID>` | PBIR visual | Numeric slicer on `<PARAMETER_TABLE>[<PARAMETER_COLUMN>]`. |
| `<LINE_CHART_VISUAL_ID>` | PBIR visual | Line chart with previous-date month-year on X and `<TREND_MEASURE>` on Y. |
| `<MODEL_FILE>` table references | Model metadata | Adds `ref table` lines for newly created tables. |
| `<PAGE_FOLDER>/pages.json` updates | Report metadata | Adds visual IDs and page order or active-page metadata when needed. |

## Setup questions

1. Ask: "Which KPI should be used for this analysis?"
2. If not obvious from the model, ask for the connected calendar date column and month-year label plus sort column.
3. Ask for the default N to preselect on load; use default `6` unless told otherwise.
4. Ask for gradient colors; use `#F5C4AF` to `#EB895F` unless told otherwise.
5. Ask one question at a time and never assume answers.
6. Before creating anything, inspect whether a reusable previous-date calendar table already exists.
7. Before creating anything, inspect whether a reusable `GENERATESERIES` what-if parameter table already exists.

## How to use

```text
Add a last 6 months trend line chart for Sales to this PBIP report.
Create a trailing N months trend using my existing KPI measure.
Build a dynamic N-month trend chart ending at the selected month-year.
```

The agent asks the setup questions, resolves tokens from the model, applies the templates, and validates the PBIP in Power BI Desktop.

## Files in this folder

| File | Purpose |
|---|---|
| `chart.png` | Design target for the slicer arrangement, chart card, gradient line and axis styling. |
| `SKILL.md` | Full implementation instructions, tokens, ordered file map, notes, and validation steps. |
| `templates\line-chart-visual.json` | Template for the line chart visual JSON. |
| `templates\model-table-ref.tmdl` | Template for model `ref table` entries. |
| `templates\nmonths-slicer-visual.json` | Template for the N-months slicer visual JSON. |
| `templates\parameter-table.tmdl` | Template for the N-months what-if parameter table and value measure. |
| `templates\period-slicer-visual.json` | Template for the reference month-year slicer visual JSON. |
| `templates\previous-date-table.tmdl` | Template for the previous-date calculated calendar table. |
| `templates\relationships.tmdl` | Template for the inactive calendar-to-previous-calendar relationship. |
| `templates\trend-measure.tmdl` | Template for the KPI-specific trailing-period trend measure. |

## Notes and limitations

- Never guess table or column names; copy them exactly from existing `.tmdl` files.
- Keep the quoting already present in DAX and TMDL templates.
- Do not quote table or column names inside report JSON entity and property strings.
- Preserve template indentation exactly because TMDL is whitespace-sensitive.
- Both calendar tables must use the same date column name.
- Generate fresh unique GUIDs and lowercase 20-hex-character visual or filter names.
- Scan generated files for leftover `<` tokens; none may remain.
- Do not use `<CALENDAR_TABLE>[<MONTHYEAR_COLUMN>]` as the line chart X-axis.
- Chronological chart ordering depends on `sortByColumn` for `<MONTHYEAR_COLUMN>`.
- Opening the `.pbip` in Power BI Desktop is part of validation.
