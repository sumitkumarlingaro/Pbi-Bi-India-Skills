# Skill: Year-over-Year Comparison Line Chart (Power BI Project / PBIP)

## Goal

Add a slicer-driven year-over-year comparison line chart to a Power BI project (PBIP) report. The user picks a single fiscal year in a dropdown slicer; the line chart plots the current measure by month and overlays previous-year values as colored markers — green where the current year is higher than previous year, red where it is lower — with vertical error-bar connectors between each previous-year marker and the current-year line. An optional second slicer filters by a business category. The pattern requires a dedicated calendar lookup table related to the fact table, a measure table holding the base measure and three comparison measures, and three report visuals on one page.

## Prerequisites

- An existing PBIP project (Report + SemanticModel folders, TMDL format) that opens in Power BI Desktop.
- A fact table already loaded in the semantic model containing a date column and the numeric column(s) the base measure aggregates.
- The fact table date column covers at least two consecutive fiscal years (otherwise the previous-year series is blank).
- Report definition uses the PBIR enhanced format (definition/pages folder with one folder per page and per visual).
- Power BI Desktop recent enough to support visual container schema 2.11.0 and error bars on line charts.

## Token Table

| Token | Meaning | Example value from reference project |
|---|---|---|
| `<CALENDAR_TABLE>` | Name of the calendar lookup table | Calendar_Lookup |
| `<FACT_TABLE>` | Name of the fact table the base measure reads | Sales_State |
| `<FACT_DATE_COLUMN>` | Date column on the fact table | date |
| `<CALENDAR_END_DATE_DAX>` | DAX expression for the last calendar date | DATE(2030, 12, 31) |
| `<FISCAL_YEAR_START_MONTH>` | Month number the fiscal year starts on | 4 |
| `<YEAR_COLUMN>` | Fiscal year column on the calendar table | fiscal_year |
| `<MONTH_COLUMN>` | Month name column on the calendar table | Month |
| `<MONTH_SORT_COLUMN>` | Hidden month sort column | Month Sort |
| `<QUARTER_COLUMN>` | Fiscal quarter label column | fiscal_quarter |
| `<QUARTER_SORT_COLUMN>` | Hidden fiscal quarter sort column | fiscal_quarter Sorter |
| `<MEASURE_TABLE>` | Name of the dedicated measure table | Calculations |
| `<BASE_MEASURE>` | Current-year measure plotted as the line | States EV Penetration Rate |
| `<BASE_MEASURE_DAX>` | DAX expression of the base measure | DIVIDE(SUM(Sales_State[electric_vehicles_sold]), SUM(Sales_State[total_vehicles_sold])) |
| `<BASE_MEASURE_FORMAT>` | Format string of base and PY measures | 0.0%;-0.0%;0.0% |
| `<PY_MEASURE>` | Previous-year value of the base measure | States EV Penetration Rate Prev Year |
| `<HIGHER_MEASURE>` | PY value shown only when current year is higher | EV Penetration Higher than PY |
| `<LOWER_MEASURE>` | PY value shown only when current year is lower | EV Penetration Lower than PY |
| `<DIFF_MEASURE_FORMAT>` | Format string of the higher/lower measures | 0.00%;-0.00%;0.00% |
| `<DISPLAY_FOLDER>` | Display folder for the comparison measures | STATES\Trend Line |
| `<TOOLTIP_CURRENT_MEASURE>` | Extra tooltip measure for the current year | States - EV sold |
| `<TOOLTIP_CURRENT_LABEL>` | Tooltip display name for the current-year measure | EV sold |
| `<TOOLTIP_PY_MEASURE>` | Extra tooltip measure for the previous year | States - EV Sold - PY |
| `<TOOLTIP_PY_LABEL>` | Tooltip display name for the previous-year measure | EV Sold - PY |
| `<CATEGORY_TABLE>` | Dimension table for the optional category slicer | Vehicle Categories |
| `<CATEGORY_COLUMN>` | Column shown in the category slicer | vehicle_category |
| `<DEFAULT_CATEGORY>` | Category pre-selected in the slicer | 2-Wheelers |
| `<DEFAULT_YEAR>` | Fiscal year pre-selected in the year slicer | 2023 |
| `<YEAR_SYNC_GROUP>` | Sync-group name for the year slicer | fiscal_year |
| `<CATEGORY_SYNC_GROUP>` | Sync-group name for the category slicer | vehicle_category |
| `<CHART_TITLE>` | Line chart title text | EV Penetration Rate Trend Vs Previous Year |
| `<HIGHER_COLOR>` | Hex color for higher-than-PY markers and labels | #00C01D |
| `<LOWER_COLOR>` | Hex color for lower-than-PY markers and labels | #E60707 |
| `<CULTURE>` | Model culture | en-IN |
| `<PAGE_NAME>` | Page folder name, 20 lowercase hex characters | ed4161eb499c259e8057 |
| `<PAGE_DISPLAY_NAME>` | Page display name | Page 1 |
| `<PAGE_WIDTH>` | Page width in pixels | 1280 |
| `<PAGE_HEIGHT>` | Page height in pixels | 720 |
| `<LINE_CHART_VISUAL_ID>` | Line chart folder/visual name, 20 hex characters | 65fcbc22ffd690511758 |
| `<YEAR_SLICER_VISUAL_ID>` | Year slicer folder/visual name, 20 hex characters | 0d8f21a01336ea21a013 |
| `<CATEGORY_SLICER_VISUAL_ID>` | Category slicer folder/visual name, 20 hex characters | 21bb38502ae4dd2b83a4 |
| `<LINE_CHART_X>` | Line chart x position | 14.5 |
| `<LINE_CHART_Y>` | Line chart y position | 143.3 |
| `<LINE_CHART_WIDTH>` | Line chart width | 759 |
| `<LINE_CHART_HEIGHT>` | Line chart height | 367 |
| `<YEAR_SLICER_X>` | Year slicer x position | 14.7 |
| `<YEAR_SLICER_Y>` | Year slicer y position | 34.7 |
| `<YEAR_SLICER_WIDTH>` | Year slicer width | 176 |
| `<YEAR_SLICER_HEIGHT>` | Year slicer height | 70.7 |
| `<CATEGORY_SLICER_X>` | Category slicer x position | 253.4 |
| `<CATEGORY_SLICER_Y>` | Category slicer y position | 34.8 |
| `<CATEGORY_SLICER_WIDTH>` | Category slicer width | 175.6 |
| `<CATEGORY_SLICER_HEIGHT>` | Category slicer height | 69.6 |
| `<RELATIONSHIP_ID>` | GUID for the fact-to-calendar relationship | c471befd-80c1-cc46-d923-05acbddc53c6 |
| `<LT_CALENDAR_TABLE>` | Lineage tag GUID for the calendar table | generate a fresh GUID |
| `<LT_DATE_COLUMN>` | Lineage tag GUID for the calendar Date column | generate a fresh GUID |
| `<LT_YEAR_COLUMN>` | Lineage tag GUID for the fiscal year column | generate a fresh GUID |
| `<LT_MONTH_COLUMN>` | Lineage tag GUID for the month column | generate a fresh GUID |
| `<LT_MONTH_SORT_COLUMN>` | Lineage tag GUID for the month sort column | generate a fresh GUID |
| `<LT_QUARTER_COLUMN>` | Lineage tag GUID for the quarter column | generate a fresh GUID |
| `<LT_QUARTER_SORT_COLUMN>` | Lineage tag GUID for the quarter sort column | generate a fresh GUID |
| `<LT_MEASURE_TABLE>` | Lineage tag GUID for the measure table | generate a fresh GUID |
| `<LT_BASE_MEASURE>` | Lineage tag GUID for the base measure | generate a fresh GUID |
| `<LT_PY_MEASURE>` | Lineage tag GUID for the PY measure | generate a fresh GUID |
| `<LT_HIGHER_MEASURE>` | Lineage tag GUID for the higher-than-PY measure | generate a fresh GUID |
| `<LT_LOWER_MEASURE>` | Lineage tag GUID for the lower-than-PY measure | generate a fresh GUID |
| `<LT_HIDDEN_COLUMN>` | Lineage tag GUID for the hidden placeholder column | generate a fresh GUID |

All GUID tokens must be unique, freshly generated GUIDs. All 20-hex-character name tokens must be unique, freshly generated lowercase hexadecimal strings.

## Ordered File Map

Apply the templates in this order. Target paths are relative to the PBIP project root; `<ReportName>` is the existing report/semantic-model folder prefix.

1. templates/calendar-table.tmdl → `<ReportName>.SemanticModel/definition/tables/<CALENDAR_TABLE>.tmdl` — new calculated calendar table.
2. templates/measures-table.tmdl → `<ReportName>.SemanticModel/definition/tables/<MEASURE_TABLE>.tmdl` — new dedicated measure table with the base and three comparison measures. If a measure table already exists, merge only the four measure blocks into it instead of creating the file.
3. templates/relationships.tmdl → `<ReportName>.SemanticModel/definition/relationships.tmdl` — relationship from the fact date column to the calendar Date column. If the file already exists, append only the relationship block.
4. templates/model.tmdl → `<ReportName>.SemanticModel/definition/model.tmdl` — model file including ref table entries for the calendar and measure tables. If the file already exists, only append the two new ref table lines and keep everything else unchanged.
5. templates/page.json → `<ReportName>.Report/definition/pages/<PAGE_NAME>/page.json` — the report page hosting the visuals. Reuse an existing page by substituting its name instead of creating a new one.
6. templates/pages.json → `<ReportName>.Report/definition/pages/pages.json` — page registry. If it already exists, only add `<PAGE_NAME>` to the page order.
7. templates/year-slicer-visual.json → `<ReportName>.Report/definition/pages/<PAGE_NAME>/visuals/<YEAR_SLICER_VISUAL_ID>/visual.json` — single-select fiscal year dropdown slicer with a default year.
8. templates/category-slicer-visual.json → `<ReportName>.Report/definition/pages/<PAGE_NAME>/visuals/<CATEGORY_SLICER_VISUAL_ID>/visual.json` — optional category dropdown slicer; skip if no category dimension is needed.
9. templates/line-chart-visual.json → `<ReportName>.Report/definition/pages/<PAGE_NAME>/visuals/<LINE_CHART_VISUAL_ID>/visual.json` — the comparison line chart with marker-only PY series, error-bar connectors, colors, and data labels.

## Validation

1. Open the .pbip file in Power BI Desktop; the project must load with no TMDL parse errors and no report definition errors.
2. Model view: `<CALENDAR_TABLE>` exists with Date, `<YEAR_COLUMN>`, `<MONTH_COLUMN>` (sorted by `<MONTH_SORT_COLUMN>`), and `<QUARTER_COLUMN>` (sorted by `<QUARTER_SORT_COLUMN>`); a single active one-to-many relationship joins `<CALENDAR_TABLE>` Date to `<FACT_TABLE>` `<FACT_DATE_COLUMN>`.
3. `<MEASURE_TABLE>` shows the four measures; evaluating `<PY_MEASURE>` for a selected year equals `<BASE_MEASURE>` evaluated for the prior year, and exactly one of `<HIGHER_MEASURE>` or `<LOWER_MEASURE>` is non-blank per month.
4. Report page: the year slicer is a dropdown with `<DEFAULT_YEAR>` selected; changing the year re-renders the chart with no interaction errors.
5. Line chart: one continuous line for `<BASE_MEASURE>`; previous-year values appear only as markers (no connecting line) colored `<HIGHER_COLOR>` when below the line and `<LOWER_COLOR>` when above it; vertical error bars connect each marker to the current-year line; data labels for the marker series render under (higher) and above (lower) the markers with matching background colors.
6. Selecting the earliest available year blanks the previous-year markers without errors.
7. If the category slicer was added, changing category updates both the line and markers consistently.
