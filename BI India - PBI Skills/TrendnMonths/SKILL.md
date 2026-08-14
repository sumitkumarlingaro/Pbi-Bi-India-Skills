# Skill: Last N Months Trend Line Chart (Power BI Project / PBIP)

## Goal

Add a dynamic "trailing N months" line chart to a Power BI project (PBIP, TMDL
semantic model + PBIR report). One slicer picks a reference month-year; a second
slicer picks how many months to look back (N); the line chart then plots the
chosen KPI over exactly that trailing window, ending at the reference period and
re-drawing whenever either slicer changes. The line's stroke color is
conditionally formatted with a value-based gradient (light at the low end, dark
at the high end). Reverse-engineered from a working reference project
("Last n Months.pbip", Microsoft's `financials` sample data).

## Design Target

![Design target — reproduce this exact look](chart.png)

The output MUST visually match `chart.png` (layout, colors, fonts, spacing,
slicer arrangement). **View this image with the view tool BEFORE building.**
Reading of the target:

- Top-left: the reference-period dropdown slicer, labelled with the month-year
  column name (e.g. `MonthYear`) and showing a single selected value (`Jul-14`).
- Immediately to its right: the N-months what-if slicer, labelled with the
  parameter name (e.g. `NMonths`), rendered as a **numeric range slider with the
  value box above the track** (single-value mode, not a min/max range).
- Below, occupying the full content width: a white rounded chart card containing
  the line chart, with the measure name as the title and `by <MONTH_YEAR_COLUMN>`
  as the subtitle (e.g. "SalesPreviousPeriod" / "by MonthYear").
- The line itself is a **smooth single series with a light-to-dark gradient
  stroke** driven by the value-based `FillRule` (lighter at low values, more
  saturated at high values) — no markers, no data labels, no legend.
- Chrome is minimal: horizontal gridlines only, no vertical gridlines, no Y-axis
  line, muted grey axis text.

## How it works

- **Two calendar tables.** The existing, connected calendar table
  (`<CALENDAR_TABLE>`) is what the reference-period slicer filters. A second
  calendar table (`<PREVIOUS_CALENDAR_TABLE>`) — a straight calculated copy of
  the first — is what the chart's X-axis reads from. They are joined by an
  **inactive** relationship on the date column.
- **Why inactive:** the trend measure has to see dates *outside* whatever the
  reference-period slicer currently filters (the trailing window reaches
  backward from the selected month). Inside the measure, `REMOVEFILTERS` +
  `USERELATIONSHIP` + `DATESINPERIOD` do that. If the relationship were active,
  the slicer would just clip the second table to the same single month and
  there would be no trend to draw.
- **The N-months control is a what-if parameter**, not a plain filter — a
  calculated table `GENERATESERIES(0, max, 1)` plus a `SELECTEDVALUE` measure,
  read by `DATESINPERIOD` as the number of months to look back.
- **Conditional formatting** is a 2-color gradient `FillRule` on the line's
  stroke color, keyed to the Y measure's value at each point — not a static
  color.

## Prerequisites

- An existing PBIP project (Report + SemanticModel folders, TMDL format) that
  opens in Power BI Desktop.
- A calendar table already exists and is related (active relationship) to the
  fact table on a date column.It exposes a chronological month-year label
  column backed by a numeric sort column (e.g. `MonthYear` formatted `mmm-yy`,
  sorted by `yearMonthSort` = `YEAR([Date])*100 + MONTH([Date])`). If it doesn't
  expose that pair yet, add the two columns to the existing calendar table
  first — this skill only adds the *second* (previous-date) calendar table, not
  the label columns on the first one. If the calendar table does not exist
  then create one and add a relationship to the fact table after asking the user which
  column to use for relationship. 
- A KPI to trend: either an existing measure, or a fact table + numeric column
  to `SUM`.
- A report page already exists to receive the two slicers and the chart.
- The slicer for NMonths must refer the value column of the table and not the measure, the original trend measure
  must refer the NMonths Value measure.

## Intake — ask the user first

Before resolving tokens, ask:

1. **"Which KPI should be used for this analysis?"** — an existing measure name
   (fills `<KPI_AGGREGATION_DAX>` as `[<Measure>]`, `<MEASURES_HOME_TABLE>` as
   wherever that measure lives), or a table + numeric column (fills
   `<KPI_AGGREGATION_DAX>` as `SUM('<Table>'[<Column>])`,
   `<MEASURES_HOME_TABLE>` as that table).
2. Only if not obvious from the model: which table/column is the connected
   calendar's date column and month-year label (+ sort) column.
3. Default N to preselect on load — **default 6** unless told otherwise.
4. Gradient colors for the line — default `#F5C4AF` → `#EB895F`
   (light-to-dark orange, matching the reference project) unless told
   otherwise.

Then, before creating anything, inspect the model for objects that may already
exist and should be reused instead of duplicated:

- A calendar table already joined to `<CALENDAR_TABLE>` via an **inactive**
  relationship on the date column → treat it as `<PREVIOUS_CALENDAR_TABLE>`,
  skip step 1 of the file map.
- A numeric what-if parameter table (a calculated `GENERATESERIES` table with a
  `SELECTEDVALUE` measure) → treat it as `<PARAMETER_TABLE>`, skip step 2.

## Token Table

| Token | Meaning | Example value |
|---|---|---|
| `<TABLES_FOLDER>` | Semantic model tables folder | `MyReport.SemanticModel/definition/tables` |
| `<MODEL_FILE>` | Path to `model.tmdl` | `MyReport.SemanticModel/definition/model.tmdl` |
| `<RELATIONSHIPS_FILE>` | Path to `relationships.tmdl` | `MyReport.SemanticModel/definition/relationships.tmdl` |
| `<PAGE_FOLDER>` | Path to the target report page folder | `MyReport.Report/definition/pages/ReportSection1` |
| `<FACT_TABLE>` | Fact table holding the KPI | `financials` |
| `<CALENDAR_TABLE>` | Existing, connected calendar table | `Calendar` |
| `<CALENDAR_DATE_COLUMN>` | Date column on the calendar table (same name on both calendar tables) | `Date` |
| `<MONTHYEAR_COLUMN>` | Chronological month-year label column on the calendar table | `MonthYear` |
| `<MONTHYEAR_SORT_COLUMN>` | Numeric sort column backing `<MONTHYEAR_COLUMN>` | `yearMonthSort` |
| `<PREVIOUS_CALENDAR_TABLE>` | Name for the new previous-date calendar table | `DimPreviousDate` |
| `<PARAMETER_TABLE>` | Name for the new N-months parameter table | `NMonth(s)` |
| `<PARAMETER_COLUMN>` | Column on the parameter table holding candidate N values | `NMonth(s)` |
| `<PARAMETER_MAX>` | Highest N the parameter's series generates | `24` |
| `<PARAMETER_VALUE_MEASURE>` | `SELECTEDVALUE` measure reading the parameter | `NMonth(s) Value` |
| `<MEASURES_HOME_TABLE>` | Table the new trend measure is added to | `financials` |
| `<KPI_AGGREGATION_DAX>` | DAX for the KPI being trended | `SUM('financials'[Sales])` |
| `<TREND_MEASURE>` | Name for the new trend measure | `SalesPreviousPeriod` |
| `<TREND_MEASURE_FORMAT>` | Format string for the trend measure | `0` |
| `<DISPLAY_FOLDER>` | Display folder for the new measure | `Trend` |
| `<DEFAULT_PERIOD_LABEL>` | Value of `<MONTHYEAR_COLUMN>` preselected in the period slicer | `Jul-14` |
| `<DEFAULT_N>` | N preselected in the N-months slicer | `6` |
| `<GRADIENT_MIN_COLOR>` | Line color at the lowest KPI value | `#F5C4AF` |
| `<GRADIENT_MAX_COLOR>` | Line color at the highest KPI value | `#EB895F` |
| `<CHART_TITLE>` | Line chart title text | `Sales — trailing N months` |
| `<PERIOD_SLICER_VISUAL_ID>` | Period slicer folder/visual name, 20 hex chars | `5b94deb1467d5204aba1` |
| `<NMONTHS_SLICER_VISUAL_ID>` | N-months slicer folder/visual name, 20 hex chars | `0714b9db6b3e81d65cb1` |
| `<LINE_CHART_VISUAL_ID>` | Line chart folder/visual name, 20 hex chars | `02a14da2da7edc919e86` |
| `<PERIOD_SLICER_FILTER_ID>` / `<NMONTHS_SLICER_FILTER_ID>` / `<LINE_CHART_CATEGORY_FILTER_ID>` / `<LINE_CHART_MEASURE_FILTER_ID>` | `filterConfig` filter names, 20 hex chars each | `d48cafad7ee019ad920c` |
| `<PERIOD_SLICER_X>` / `_Y` / `_Z` / `_HEIGHT` / `_WIDTH` / `_TAB_ORDER` | Period slicer position | `22.2` / `70.4` / `0` / `73.7` / `178.6` / `0` |
| `<NMONTHS_SLICER_X>` / `_Y` / `_Z` / `_HEIGHT` / `_WIDTH` / `_TAB_ORDER` | N-months slicer position | `243.8` / `70.9` / `1` / `116.2` / `178.6` / `1` |
| `<LINE_CHART_X>` / `_Y` / `_Z` / `_HEIGHT` / `_WIDTH` / `_TAB_ORDER` | Line chart position | `21.3` / `236.3` / `2` / `455.1` / `1229.9` / `2` |
| `<PARAM_RELATIONSHIP_ID>` | GUID for the new inactive relationship | generate a fresh GUID |
| `<LT_PREVIOUS_CALENDAR_TABLE>`, `<LT_PREV_DATE_COLUMN>`, `<LT_PREV_MONTHYEAR_COLUMN>`, `<LT_PREV_MONTHYEAR_SORT_COLUMN>`, `<LT_PARAMETER_TABLE>`, `<LT_PARAMETER_COLUMN>`, `<LT_PARAMETER_VALUE_MEASURE>`, `<LT_TREND_MEASURE>` | Lineage tag GUIDs for each new table/column/measure | generate a fresh GUID each |

All GUID tokens must be unique, freshly generated GUIDs. All 20-hex-character
name tokens must be unique, freshly generated lowercase hexadecimal strings.

## Substitution Rules (mandatory — prevents DAX/TMDL syntax errors)

1. **Never guess table or column names.** Before substituting `<FACT_TABLE>`,
   `<CALENDAR_TABLE>`, `<CALENDAR_DATE_COLUMN>`, `<MONTHYEAR_COLUMN>`, or
   `<MONTHYEAR_SORT_COLUMN>`, open the existing `.tmdl` files under
   `<TABLES_FOLDER>` and copy the names exactly as declared. A mismatch
   produces errors like *"Cannot find table"* or *"The syntax for 'X' is
   incorrect"*.
2. **Table references in DAX are pre-quoted in the templates**
   (`MAX('<CALENDAR_TABLE>'[...])`). Keep the single quotes — they're always
   valid, including for names with spaces, leading digits, or reserved words.
3. **Column references stay inside square brackets** (`[column name]`) and
   need no extra quoting, even with spaces.
4. **TMDL object declarations/references are pre-quoted in the templates**
   (`table '<PREVIOUS_CALENDAR_TABLE>'`, `ref table '<PARAMETER_TABLE>'`,
   `fromColumn: '<CALENDAR_TABLE>'.<CALENDAR_DATE_COLUMN>`). Keep these quotes.
   If a substituted name itself contains a single quote, escape it by doubling
   it (`''`).
5. **Do not quote names inside report JSON** — visual `Entity`/`Property`
   values are plain JSON strings (`"Entity": "<CALENDAR_TABLE>"`), never
   `'<CALENDAR_TABLE>'`.
6. **Preserve template indentation exactly.** TMDL is whitespace-sensitive:
   multi-line DAX after `=` must keep its tab indentation, otherwise lines
   merge and the expression fails to parse.
7. **Both calendar tables must use the same date column name.** The relationship,
   the trend measure's `USERELATIONSHIP`/`DATESINPERIOD` calls, and both
   `previous-date-table.tmdl`'s and the original calendar table's `Date` column
   all reference `<CALENDAR_DATE_COLUMN>` — do not substitute different names
   on either side.
8. After substitution, scan every generated file for a leftover `<` token;
   none may remain.

## Ordered File Map

Apply the templates in this order. Target paths are relative to the PBIP
project root.

1. `templates/previous-date-table.tmdl` → `<TABLES_FOLDER>/<PREVIOUS_CALENDAR_TABLE>.tmdl` — new calculated table, a straight copy of `<CALENDAR_TABLE>` (`source = '<CALENDAR_TABLE>'`). **Skip if a suitable table already exists** (see Intake) — reuse its name as `<PREVIOUS_CALENDAR_TABLE>` instead.
2. `templates/parameter-table.tmdl` → `<TABLES_FOLDER>/<PARAMETER_TABLE>.tmdl` — new calculated what-if parameter table (`GENERATESERIES(0, <PARAMETER_MAX>, 1)`) plus its `SELECTEDVALUE` measure. **Skip if one already exists** — reuse its table/column/measure names instead.
3. `templates/relationships.tmdl` → append the relationship block into `<RELATIONSHIPS_FILE>` — the inactive `<CALENDAR_TABLE>`-to-`<PREVIOUS_CALENDAR_TABLE>` join. Skip if it already exists.
4. `templates/model-table-ref.tmdl` → append into `<MODEL_FILE>` — only the `ref table` lines for tables actually created in steps 1–2 (omit any line for a reused table).
5. `templates/trend-measure.tmdl` → append into `<TABLES_FOLDER>/<MEASURES_HOME_TABLE>.tmdl`, indented as a sibling of its existing measures, before any `partition` block. Always applied — this measure is specific to the chosen KPI even when every other object was reused.
6. `templates/period-slicer-visual.json` → create `<PAGE_FOLDER>/visuals/<PERIOD_SLICER_VISUAL_ID>/visual.json` — single-select dropdown on `<CALENDAR_TABLE>[<MONTHYEAR_COLUMN>]`, defaulted to `<DEFAULT_PERIOD_LABEL>`.
7. `templates/nmonths-slicer-visual.json` → create `<PAGE_FOLDER>/visuals/<NMONTHS_SLICER_VISUAL_ID>/visual.json` — numeric slicer on `<PARAMETER_TABLE>[<PARAMETER_COLUMN>]`, defaulted to `<DEFAULT_N>`. Don't change the filter shape (`ComparisonKind: 0` + matching `numericStart`) — that's what makes it behave as a single starting value rather than a range.
8. `templates/line-chart-visual.json` → create `<PAGE_FOLDER>/visuals/<LINE_CHART_VISUAL_ID>/visual.json` — X-axis from `<PREVIOUS_CALENDAR_TABLE>[<MONTHYEAR_COLUMN>]` (never from `<CALENDAR_TABLE>` — that would clip the axis to the slicer's single selection), Y from `<TREND_MEASURE>`, no point markers, and a 2-color gradient `FillRule` on the line's stroke keyed to `<TREND_MEASURE>`'s value.

Also add `<PAGE_FOLDER>/pages.json`'s `pageOrder`/`activePageName` and each new
visual's id to the page if this isn't the already-active page — reuse the
existing page rather than creating one, per Prerequisites.

## Notes

- Optionally mark `<PARAMETER_TABLE>` as a formal What-if Parameter via Power BI
  Desktop's *Modeling → New Parameter* UI after applying this skill — that's a
  cosmetic recognition flag only; the DAX and relationship behavior are
  identical either way.
- Hiding `<MONTHYEAR_SORT_COLUMN>` on `<PREVIOUS_CALENDAR_TABLE>` (`isHidden`)
  is optional cleanup, not required for the chart to work.
- The chart's chronological ordering comes entirely from the `sortByColumn` on
  `<MONTHYEAR_COLUMN>` in the model — don't add an explicit sort override in
  the line chart's `objects`.

## Validation

1. Open the `.pbip` file in Power BI Desktop; the project loads with no TMDL
   parse errors and no report definition errors.
2. `<PREVIOUS_CALENDAR_TABLE>` appears in the model view with **no active**
   relationship to any fact table, and an **inactive** one to `<CALENDAR_TABLE>`
   on `<CALENDAR_DATE_COLUMN>`.
3. `<PARAMETER_TABLE>` contains integers `0`–`<PARAMETER_MAX>`, and
   `<PARAMETER_VALUE_MEASURE>` evaluates to whatever is selected in the
   N-months slicer.
4. Changing the period slicer changes the reference date used by
   `<TREND_MEASURE>`; changing the N-months slicer changes how many points
   appear on the line, without needing to touch the period slicer.
5. The line chart's X-axis is in chronological order (Jan-24, Feb-24, ... not
   alphabetical) — alphabetical order means `<MONTHYEAR_SORT_COLUMN>` was
   dropped or didn't bind on `<PREVIOUS_CALENDAR_TABLE>`.
6. The line has no point markers, and its color visibly shifts along the
   `<GRADIENT_MIN_COLOR>` → `<GRADIENT_MAX_COLOR>` gradient as
   `<TREND_MEASURE>`'s value changes across the trailing window.
7. Selecting the earliest available period still renders a (shorter) trend
   without raising errors.
8. The rendered page visually matches `chart.png` — slicer arrangement, chart
   card, gradient line and minimal axis chrome. User verifies in Desktop and
   screenshots the result as `chart.png`.
