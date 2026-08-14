# pbi-trend-period-comparison

![Design target - reproduce this exact look](chart.png)

**`chart.png` is the design target.** View the image before building and match its layout, colors, labels and spacing exactly.

## Goal

Add a "single-instance trend comparison" line chart to a Power BI project (PBIP / TMDL format). The chart plots a base measure across all periods on a disconnected calendar axis, while a strict single-select period slicer (bound to the connected calendar) highlights the selected period and its comparison period with vertical error-bar bands, draws a windowed constant line between them, and shows a dynamic ▲/▼ percentage-change label at the selected period. Because the axis uses a disconnected calendar, slicing to one period never collapses the trend line — the full history stays visible while the comparison is emphasized.

## Prerequisites

- The report is saved in Power BI Project (PBIP) format with TMDL semantic model definitions (a `definition/tables/` folder of `.tmdl` files) and PBIR report definitions (a `definition/pages/<page>/visuals/` folder of `visual.json` files).
- A connected calendar/date table already exists, is related to the fact table(s), and exposes: a date column, a fiscal (or calendar) year column, a month name column with a month-number sort column, and a quarter name column with a quarter-number sort column.
- A base measure to be trended already exists (for example a simple SUM over a fact column).
- A dedicated measures table (or a home table for measures) already exists.
- A report page already exists to receive the two visuals.
- Power BI Desktop recent enough to support error bars on line charts and dynamic (measure-driven) data label value and color.

## Comparison mode — ask the user first

Before resolving tokens, ask the user which comparison they want. Their answer sets three tokens (`<PERIOD_INDEX_COLUMN>`, `<AXIS_LEVEL2_COLUMN>`, `<COMPARISON_OFFSET>`) and decides whether the second axis/slicer field is kept:

| Mode | `<PERIOD_INDEX_COLUMN>` | `<AXIS_LEVEL2_COLUMN>` | `<COMPARISON_OFFSET>` | Notes |
|---|---|---|---|---|
| Same month, previous year | `<MONTH_INDEX_COLUMN>` | `<FISCAL_MONTH_COLUMN>` | 12 | Monthly axis; compares selected month to the same month one year earlier. |
| Same quarter, previous year | `<QUARTER_INDEX_COLUMN>` | `<FISCAL_QUARTER_COLUMN>` | 4 | Quarterly axis; compares selected quarter to the same quarter one year earlier. |
| Previous quarter | `<QUARTER_INDEX_COLUMN>` | `<FISCAL_QUARTER_COLUMN>` | 1 | Quarterly axis; compares selected quarter to the immediately preceding quarter. |
| Previous year | `<FISCAL_YEAR_COLUMN>` | (none) | 1 | Yearly axis; compares selected year total to the prior year total. Remove the second Category projection and the second sort entry from the line chart template, and remove the second Values projection from the slicer template. |

Only the mode-dependent tokens change between modes; the measure template in `templates/comparison-measures.tmdl` is written once against these tokens, so filling them updates the required measures accordingly.

## Tokens

| Token | Meaning | Example value |
|---|---|---|
| `<TABLES_FOLDER>` | Path to the semantic model tables folder | `MyReport.SemanticModel/definition/tables` |
| `<MODEL_FILE>` | Path to the semantic model `model.tmdl` file | `MyReport.SemanticModel/definition/model.tmdl` |
| `<PAGE_FOLDER>` | Path to the target report page folder | `MyReport.Report/definition/pages/ReportSection1` |
| `<CALENDAR_TABLE>` | Name of the existing connected calendar table | `CalendarLookup` |
| `<DISCONNECTED_CALENDAR_TABLE>` | Name for the new disconnected calendar table | `Disconnected Calendar` |
| `<MEASURES_TABLE>` | Name of the existing measures home table | `MeasuresTable` |
| `<BASE_MEASURE>` | Name of the existing base measure being trended | `Total Investment` |
| `<DATE_COLUMN>` | Date column on the calendar table | `Date` |
| `<FISCAL_YEAR_COLUMN>` | Fiscal (or calendar) year column | `FiscalYear` |
| `<FISCAL_MONTH_COLUMN>` | Month name column | `FiscalMonth` |
| `<FISCAL_MONTH_NUMBER_COLUMN>` | Month number sort column | `FiscalMonthNo.` |
| `<FISCAL_QUARTER_COLUMN>` | Quarter name column | `FiscalQtr` |
| `<FISCAL_QUARTER_NUMBER_COLUMN>` | Quarter number sort column | `FiscalQtrNo` |
| `<MONTH_INDEX_COLUMN>` | Name for the sequential month index column | `Fiscal Month Index` |
| `<QUARTER_INDEX_COLUMN>` | Name for the sequential quarter index column | `Fiscal Quarter Index` |
| `<PERIOD_INDEX_COLUMN>` | Mode-dependent: index column driving the comparison | `Fiscal Month Index` |
| `<AXIS_LEVEL1_COLUMN>` | First (outer) axis and slicer field | `FiscalYear` |
| `<AXIS_LEVEL2_COLUMN>` | Mode-dependent: second (inner) axis and slicer field | `FiscalMonth` |
| `<COMPARISON_OFFSET>` | Mode-dependent: periods to step back for comparison | `12` |
| `<TREND_LINE_MEASURE>` | Name for the trend line measure | `Investment Trend line` |
| `<CONSTANT_LINE_MEASURE>` | Name for the windowed constant line measure | `Constant Line` |
| `<UPPER_BOUND_MEASURE>` | Name for the highlight-band upper bound measure | `Investment Upper Bound` |
| `<LABEL_MEASURE>` | Name for the ▲/▼ percent-change label measure | `Comparison line label` |
| `<LABEL_COLOR_MEASURE>` | Name for the label color measure | `Comparison label color` |
| `<AXIS_MIN_MEASURE>` | Name for the value-axis start measure | `min Investment Value` |
| `<DISPLAY_FOLDER>` | Display folder for the new measures | `Trend Comparison` |
| `<HEADROOM_FACTOR>` | Multiplier lifting band/constant line above the max value | `1.5` |
| `<POSITIVE_LABEL_COLOR>` | Label color when change is positive | `green` |
| `<NEGATIVE_LABEL_COLOR>` | Label color when change is negative | `red` |
| `<TREND_LINE_COLOR>` | Hex color of the trend line | `#4A8C4F` |
| `<BAND_COLOR>` | Hex color of the highlight bands and constant line | `#666666` |
| `<CHART_TITLE>` | Line chart title text | `Investments over period` |
| `<LINE_CHART_VISUAL_NAME>` | Unique 20-char lowercase hex id for the line chart visual | `4d558f2487706158d633` |
| `<SLICER_VISUAL_NAME>` | Unique 20-char lowercase hex id for the slicer visual | `25f61972a2819047a856` |
| `<LINE_CHART_X>` | Line chart x position (px) | `100` |
| `<LINE_CHART_Y>` | Line chart y position (px) | `250` |
| `<LINE_CHART_WIDTH>` | Line chart width (px) | `1150` |
| `<LINE_CHART_HEIGHT>` | Line chart height (px) | `360` |
| `<LINE_CHART_Z>` | Line chart z order | `26000` |
| `<LINE_CHART_TAB_ORDER>` | Line chart tab order | `12000` |
| `<SLICER_X>` | Slicer x position (px) | `120` |
| `<SLICER_Y>` | Slicer y position (px) | `140` |
| `<SLICER_WIDTH>` | Slicer width (px) | `215` |
| `<SLICER_HEIGHT>` | Slicer height (px) | `80` |
| `<SLICER_Z>` | Slicer z order | `27000` |
| `<SLICER_TAB_ORDER>` | Slicer tab order | `17000` |
| `<SLICER_TITLE>` | Slicer header text | `Select period` |

## File map (apply in this order)

1. [templates/calendar-index-columns.tmdl](templates/calendar-index-columns.tmdl) — append the column definitions into the existing `<TABLES_FOLDER>/<CALENDAR_TABLE>.tmdl`, indented as siblings of its existing columns, before the `partition` block. Add only the index column(s) the chosen mode needs (month index for monthly modes, quarter index for quarterly modes, neither for the Previous year mode).
2. [templates/model-table-ref.tmdl](templates/model-table-ref.tmdl) — append the table reference line into `<MODEL_FILE>`, alongside the existing `ref table` lines.
3. [templates/disconnected-calendar-table.tmdl](templates/disconnected-calendar-table.tmdl) — create the new file `<TABLES_FOLDER>/<DISCONNECTED_CALENDAR_TABLE>.tmdl`. For monthly modes keep `<DATE_COLUMN>`, `<FISCAL_YEAR_COLUMN>`, `<FISCAL_MONTH_COLUMN>`, `<FISCAL_MONTH_NUMBER_COLUMN>`, and `<MONTH_INDEX_COLUMN>`; for quarterly modes keep `<DATE_COLUMN>`, `<FISCAL_YEAR_COLUMN>`, `<FISCAL_QUARTER_COLUMN>`, `<FISCAL_QUARTER_NUMBER_COLUMN>`, and `<QUARTER_INDEX_COLUMN>`; for the Previous year mode keep `<DATE_COLUMN>` and `<FISCAL_YEAR_COLUMN>`. Never remove a `<..._NUMBER_COLUMN>` sort column or the mode's index column: the name column's `sortByColumn` needs the number column (otherwise the axis sorts alphabetically), and every measure reads `<PERIOD_INDEX_COLUMN>` from this table. Keep `sourceColumn` values exactly as templated — an unquoted table name (`CalendarLookup[Date]`, not `'CalendarLookup'[Date]`) — or the columns will not bind to the calculated table's inferred columns.
4. [templates/comparison-measures.tmdl](templates/comparison-measures.tmdl) — append all six measure definitions into the existing `<TABLES_FOLDER>/<MEASURES_TABLE>.tmdl`, indented as siblings of its existing measures, before any `partition` or trailing `annotation` block. All six are required; none is optional.
5. [templates/period-slicer-visual.json](templates/period-slicer-visual.json) — create `<PAGE_FOLDER>/visuals/<SLICER_VISUAL_NAME>/visual.json`. For the Previous year mode remove the second Values projection so only `<AXIS_LEVEL1_COLUMN>` remains.
6. [templates/line-chart-visual.json](templates/line-chart-visual.json) — create `<PAGE_FOLDER>/visuals/<LINE_CHART_VISUAL_NAME>/visual.json`. For the Previous year mode remove the second Category projection and the second sort entry so only `<AXIS_LEVEL1_COLUMN>` remains. Do not simplify this file: the comparison rendering depends on keeping the second Y projection (`<CONSTANT_LINE_MEASURE>`), the entire `error` object block (highlight bands), and the entire `labels` object block (dynamic ▲/▼ label bound to `<LABEL_MEASURE>` and `<LABEL_COLOR_MEASURE>`). A chart with only `<TREND_LINE_MEASURE>` in Y shows a bare trend line and no comparison.

Do not create any relationship between `<DISCONNECTED_CALENDAR_TABLE>` and the fact tables — the table must stay disconnected; the measures bridge it to `<CALENDAR_TABLE>` via the shared `<PERIOD_INDEX_COLUMN>` values.

## Validation

- The PBIP opens in Power BI Desktop with no TMDL or report definition errors.
- `<DISCONNECTED_CALENDAR_TABLE>` appears in the model with no relationships to any fact table, and its period name column still carries its `sortByColumn` after Desktop loads the model.
- The line chart X-axis shows periods in chronological order (Apr, May, Jun, ... for a fiscal month axis), not alphabetical order. Alphabetical order means the sort/number columns were dropped or the `sourceColumn` values did not bind.
- The line chart field well contains two measures (`<TREND_LINE_MEASURE>` and `<CONSTANT_LINE_MEASURE>`); if only the trend line renders, confirm the second Y projection and the `error`/`labels` object blocks survived into the visual.json.
- The slicer renders as a dropdown and enforces exactly one leaf selection (strict single select).
- With one period selected in the slicer, the line chart still shows the full trend across all axis periods (the disconnected axis is not filtered by the slicer).
- Vertical highlight bands (error bars) appear at exactly two axis points: the selected period and the comparison period defined by `<COMPARISON_OFFSET>`.
- A horizontal constant line spans only the window from the comparison period to the selected period, at roughly `<HEADROOM_FACTOR>` times the window maximum.
- A ▲ or ▼ percentage label appears only at the selected period, colored `<POSITIVE_LABEL_COLOR>` for growth and `<NEGATIVE_LABEL_COLOR>` for decline, and its value equals the base measure's change versus the comparison period.
- Selecting the earliest available period blanks the label and shows a single band (no comparison data exists) without raising errors.
- The value axis starts at the `<AXIS_MIN_MEASURE>` value rather than zero.

## Universal model conventions (apply in EVERY skill)

- **DAX table names ALWAYS in single quotes**: `'Dataset'[Product]`, `DISTINCT('Dataset'[Product])` ? never unquoted, even for single-word names.
- **Table naming**: dimension tables = `Dim_<Name>` (e.g. `Dim_Product`), fact tables = `Fact_<Name>`. Never `<Name>_Dim` or unprefixed.
- TMDL calc tables from `DISTINCT('T'[Col])`: column def needs `isNameInferred` + `sourceColumn: T[Col]` (qualified, unquoted in sourceColumn metadata only), no `dataType` line ? else "invalid column ID" on load.
