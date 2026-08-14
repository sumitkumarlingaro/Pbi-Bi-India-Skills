# Trend Period Comparison

Adds a single-instance trend comparison line chart to a PBIP report. The visual keeps the full historical trend visible while a strict single-select period slicer highlights the selected period and its comparison period.

## Design target
![Design target](chart.png)
The skill reproduces this layout - view the image before building.

## What it does

Builds a disconnected-calendar trend axis, comparison measures, a period slicer, and a line chart with comparison highlighting.

- Plots a base measure across all periods on a disconnected calendar axis.
- Uses a connected-calendar slicer to select exactly one period.
- Highlights the selected and comparison periods with vertical error-bar bands.
- Draws a windowed constant line between the comparison period and selected period.
- Shows a dynamic ▲/▼ percentage-change label at the selected period.
- Keeps the full trend visible because the axis table remains disconnected.

## When to use it

- Compare a selected month with the same month in the previous year.
- Compare a selected quarter with the same quarter in the previous year.
- Compare a selected quarter with the immediately previous quarter.
- Compare a selected year with the previous year.
- Show context around a selected period without collapsing the trend line.

## Prerequisites

- A Power BI Project in PBIP format with TMDL semantic model files and PBIR report definitions.
- An existing connected calendar/date table related to fact tables.
- Calendar fields for date, year, month name plus month sort number, and quarter name plus quarter sort number.
- An existing base measure to trend.
- An existing measures home table.
- An existing report page to receive the slicer and line chart.
- Power BI Desktop recent enough for line-chart error bars and measure-driven data label value/color.

## What it creates

| Artifact | Type | Purpose |
|---|---|---|
| `<MONTH_INDEX_COLUMN>` | Calendar column | Sequential month index for monthly comparison modes. |
| `<QUARTER_INDEX_COLUMN>` | Calendar column | Sequential quarter index for quarterly comparison modes. |
| `<DISCONNECTED_CALENDAR_TABLE>` | Calculated table | Disconnected axis table that preserves full trend history. |
| `<TREND_LINE_MEASURE>` | Measure | Base trend value shown across disconnected periods. |
| `<CONSTANT_LINE_MEASURE>` | Measure | Windowed constant line between selected and comparison periods. |
| `<UPPER_BOUND_MEASURE>` | Measure | Upper bound used by vertical highlight bands. |
| `<LABEL_MEASURE>` | Measure | Dynamic ▲/▼ percent-change label. |
| `<LABEL_COLOR_MEASURE>` | Measure | Positive/negative label color. |
| `<AXIS_MIN_MEASURE>` | Measure | Value-axis start value. |
| `<SLICER_VISUAL_NAME>` | PBIR visual | Strict single-select period dropdown slicer. |
| `<LINE_CHART_VISUAL_NAME>` | PBIR visual | Line chart with trend, error bars, constant line, and dynamic label. |
| `ref table '<DISCONNECTED_CALENDAR_TABLE>'` | Model reference | Adds the disconnected table to `model.tmdl`. |

## Setup questions

1. Which comparison mode to build: same month previous year, same quarter previous year, previous quarter, or previous year.
2. Where the semantic model tables folder and `model.tmdl` file are located.
3. Which report page folder receives the visuals.
4. Which calendar table and date/year/month/quarter fields to use.
5. Which base measure and measures table to use.
6. What names, display folder, colors, title, positions, and visual ids to use for the new artifacts.

The agent asks needed questions one at a time and never assumes answers.

## How to use

```text
Add a trend comparison chart comparing selected month to the same month last year.
Create a previous-quarter trend comparison for Total Investment on my report page.
Build a previous-year comparison trend line with a period slicer.
```

The skill fills the templates, writes the TMDL/PBIR files in order, and validates the disconnected-axis comparison behavior.

## Files in this folder

| File | Purpose |
|---|---|
| `chart.png` | Design target image for layout, colors, labels, and spacing. |
| `SKILL.md` | Skill instructions, prerequisites, tokens, file map, and validation rules. |
| `templates\calendar-index-columns.tmdl` | Calendar month/quarter index column definitions. |
| `templates\comparison-measures.tmdl` | Six comparison measure definitions. |
| `templates\disconnected-calendar-table.tmdl` | Calculated disconnected calendar table template. |
| `templates\line-chart-visual.json` | PBIR line chart visual template with trend, constant line, error bars, and labels. |
| `templates\model-table-ref.tmdl` | Model table reference line template. |
| `templates\period-slicer-visual.json` | PBIR period slicer visual template. |

## Notes and limitations

- Do not create relationships from the disconnected calendar to fact tables.
- For previous-year mode, remove the second axis/slicer field and related sort entry as instructed.
- All six comparison measures are required; none is optional.
- Keep the second Y projection, `error` object, and `labels` object in the line chart JSON.
- Keep sort-number columns and exact `sourceColumn` bindings so periods sort chronologically.
- Validation requires Desktop to open without errors, strict single-select slicer behavior, full trend visibility, two highlight bands when comparison data exists, and a correctly colored ▲/▼ label.
