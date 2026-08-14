---
name: comparison-bar-chart
description: Build a Power BI horizontal comparison bar chart (PBIP format) that overlays error bars on a clustered bar chart to show the delta between an actual value and a comparison value. Supports four comparison modes - current vs previous year/period, selected category vs other categories, selected country/region vs other countries, and aggregate (average/median/min/max) of all vs actual. Creates the required TMDL tables, columns, measures, relationships, and report visual JSON from templates.
---

# Comparison Bar Chart (Error-Bar Delta Pattern)

## Goal

Add a horizontal clustered bar chart to a Power BI project (PBIP / TMDL format) that compares each category's actual value against a comparison value and renders the difference as green (gain) / red (loss) error bars anchored on two invisible helper bars. A dropdown slicer drives the comparison context. The skill generates every required artifact: semantic-model tables, calculated columns, measures, relationship entries, and report visual definitions.

The chart is composed of three measures on the Y axis:

1. The base measure — the visible bar, colored by a conditional color measure.
2. An anchor measure (max of all bars x a scale factor) — invisible bar that hosts the positive-difference error bar.
3. A dummy anchor measure (same value) — invisible bar that hosts the negative-difference error bar.

A constant reference line at the anchor value, a dynamic data-label measure (actual | comparison), and a conditional label-font-color measure complete the pattern.

## Comparison Modes

Ask the user which comparison they want before generating anything. Exactly one mode is applied per chart.

| Mode | What is compared | Slicer | Extra model artifacts |
| --- | --- | --- | --- |
| previous-period | Each category's value in the selected year vs the same category one period earlier | Year slicer on the calendar table (synced, dropdown) | Calendar lookup table + relationship to the fact table (only if no usable date table exists) |
| selected-category | Every category's value vs the value of one category picked in a slicer | Item slicer on a disconnected category table (single-select dropdown) | Disconnected slicer table built from the category column |
| selected-region | Every country/region's value vs the value of one country/region picked in a slicer | Item slicer on a disconnected region table (single-select dropdown) | Disconnected slicer table built from the region column (same template as selected-category) |
| aggregate-of-all | Each category's value vs an aggregate (average, median, min, or max) of all categories in scope | None required (optional year slicer for period context) | None |

selected-category and selected-region are the same construction with different token values; both use the selected-item templates.

## Prerequisites

- A PBIP project with a `.SemanticModel` folder (TMDL `definition` folder with `model.tmdl` and a `tables` subfolder) and a `.Report` folder (PBIR `definition` folder with `pages`).
- A fact table containing the numeric column(s) for the base measure and the category (axis) column.
- For previous-period mode: a date column on the fact table. If a calendar/date dimension with a year column already exists, reuse it and skip the calendar templates.
- Report visual schema 2.11.0 or later (error-bar support on clustered bar charts).
- Power BI Desktop with PBIP developer mode enabled, to open and validate the result.

## Token Table

Every `<TOKEN>` occurring in a template file must be replaced. After substitution no `<` `>` token may remain in any produced file.

### Model naming tokens

| Token | Meaning | Example |
| --- | --- | --- |
| `<MEASURE_TABLE>` | Name of the measure-home table | Calculations |
| `<FACT_TABLE>` | Fact table holding the raw numeric data | Sales_State |
| `<CATEGORY_TABLE>` | Table holding the axis category column (often the fact table) | Sales_State |
| `<CATEGORY_COLUMN>` | Axis category column (category, state, country, region...) | state |
| `<FACT_DATE_COLUMN>` | Date column on the fact table | date |
| `<CALENDAR_TABLE>` | Calendar lookup table name | Calendar_Lookup |
| `<YEAR_COLUMN>` | Year column on the calendar table | fiscal_year |
| `<FY_START_MONTH>` | First month of the fiscal year (1 = calendar year) | 4 |
| `<SLICER_TABLE>` | Disconnected slicer table name (selected-item modes) | Selected State |
| `<SLICER_COLUMN>` | Column of the disconnected table; must equal `<CATEGORY_COLUMN>` because the table is built with DISTINCT over it | state |
| `<DISPLAY_FOLDER>` | Display folder for all generated measures | Comparison Chart |

### Measure tokens

| Token | Meaning | Example |
| --- | --- | --- |
| `<BASE_MEASURE>` | Name of the actual-value measure | EV Penetration Rate |
| `<BASE_MEASURE_DAX>` | Single-expression DAX body of the base measure | DIVIDE(SUM(Sales_State[electric_vehicles_sold]), SUM(Sales_State[total_vehicles_sold])) |
| `<BASE_FORMAT_STRING>` | Format string of the base, comparison and diff measures | 0.0%;-0.0%;0.0% |
| `<LABEL_FORMAT>` | FORMAT() picture used inside the data-label measure | 0.0% |
| `<COMPARISON_MEASURE>` | Name of the comparison-value measure | EV Penetration Rate PY |
| `<COMPARISON_LABEL_PREFIX>` | Short prefix shown before the comparison value in data labels | PY |
| `<DIFF_MEASURE>` | Name of the difference measure | EV Penetration Diff |
| `<POSITIVE_DIFF_MEASURE>` | Name of the positive-only difference measure | EV Penetration Diff Positive |
| `<NEGATIVE_DIFF_MEASURE>` | Name of the negative-only difference measure | EV Penetration Diff Negative |
| `<ANCHOR_MEASURE>` | Name of the invisible anchor-bar measure | Max Bar Anchor |
| `<DUMMY_ANCHOR_MEASURE>` | Name of the duplicate anchor measure | Dummy Max Bar Anchor |
| `<RANK_MEASURE>` | Name of the ranking measure | Category Rank |
| `<DATA_LABEL_MEASURE>` | Name of the dynamic data-label measure | Comparison Data Label |
| `<LABEL_COLOR_MEASURE>` | Name of the label font-color measure | Comparison Label Color |
| `<BAR_COLOR_MEASURE>` | Name of the conditional bar-fill measure (defined per mode) | Comparison Bar Color |
| `<ANCHOR_SCALE_FACTOR>` | Multiplier applied to the max bar to place the anchors off-canvas | 1.75 |
| `<PERIOD_OFFSET>` | How many periods back to compare (previous-period mode) | 1 |
| `<AGGREGATE_FUNCTION>` | Iterator used in aggregate-of-all mode: AVERAGEX, MEDIANX, MINX or MAXX | AVERAGEX |
| `<TOP_N>` | Number of top-ranked bars highlighted (previous-period mode) | 5 |

### Color tokens

| Token | Meaning | Example |
| --- | --- | --- |
| `<POSITIVE_COLOR>` | Hex color of the positive error bar / above-benchmark bars | #30B462 |
| `<NEGATIVE_COLOR>` | Hex color of the negative error bar / below-benchmark bars | #CF3838 |
| `<HIGHLIGHT_COLOR>` | Hex color of highlighted bars | #30B462 |
| `<DEFAULT_BAR_COLOR>` | Hex color of non-highlighted bars | #CCCCCC |
| `<POSITIVE_FONT_COLOR>` | Label font color when the difference is positive | Green |
| `<NEGATIVE_FONT_COLOR>` | Label font color when the difference is negative | Red |

### Report tokens

| Token | Meaning | Example |
| --- | --- | --- |
| `<PAGE_ID>` | 20-character lowercase hex page folder name; generate a fresh random one | a1b2c3d4e5f60718293a |
| `<PAGE_DISPLAY_NAME>` | Page display name | Comparison |
| `<CHART_VISUAL_ID>` | 20-character lowercase hex visual name; fresh random | b2c3d4e5f60718293a4b |
| `<YEAR_SLICER_VISUAL_ID>` | 20-character lowercase hex visual name; fresh random | c3d4e5f60718293a4b5c |
| `<ITEM_SLICER_VISUAL_ID>` | 20-character lowercase hex visual name; fresh random | d4e5f60718293a4b5c6d |
| `<VISUAL_TITLE>` | Bar chart title text | EV penetration rate by state vs previous year |
| `<SYNC_GROUP_NAME>` | Slicer sync-group name | fiscal_year |
| `<DEFAULT_YEAR>` | Year pre-selected in the year slicer (integer, no quotes) | 2023 |
| `<YEAR_VALUE_1>` `<YEAR_VALUE_2>` `<YEAR_VALUE_3>` | Years allowed in the year slicer; duplicate or delete value blocks to match the data | 2021 / 2022 / 2023 |
| `<DEFAULT_ITEM>` | Item pre-selected in the item slicer | Karnataka |
| `<CHART_X>` `<CHART_Y>` `<CHART_WIDTH>` `<CHART_HEIGHT>` | Bar chart position and size in px | 677 / 24 / 569 / 670 |
| `<SLICER_X>` `<SLICER_Y>` `<SLICER_WIDTH>` `<SLICER_HEIGHT>` | Slicer position and size in px | 15 / 35 / 176 / 71 |

### Identity tokens

| Token | Meaning | Example |
| --- | --- | --- |
| `<NEW_GUID>` | Replace EVERY occurrence with a freshly generated, unique GUID (each occurrence gets its own value) | 7f3a9c1e-2b4d-4e6f-8a90-1b2c3d4e5f60 |

Quoting rule for TMDL: any table or column name containing spaces or special characters must be wrapped in single quotes wherever it appears in TMDL files, exactly as the templates show; names without spaces need no quotes in relationship from/to references.

## Ordered File Map

Perform the steps in order. "Append" means add the template content to the end of an existing file; "create" means write a new file from the template with all tokens substituted.

1. Choose the comparison mode with the user, collect token values (base measure DAX, category column, colors, defaults), and generate fresh GUIDs and hex IDs.
2. previous-period mode only, and only if the model has no calendar table with a year column: create `<SemanticModel>/definition/tables/<CALENDAR_TABLE>.tmdl` from templates/calendar-lookup.table.tmdl.
3. previous-period mode only, and only if step 2 ran: append the content of templates/calendar-relationship.tmdl to `<SemanticModel>/definition/relationships.tmdl` (create the file with that content if it does not exist).
4. selected-category / selected-region modes only: create `<SemanticModel>/definition/tables/<SLICER_TABLE>.tmdl` from templates/disconnected-slicer.table.tmdl. Do NOT create a relationship for this table — it must stay disconnected.
5. All modes: create `<SemanticModel>/definition/tables/<MEASURE_TABLE>.tmdl` from templates/comparison-measures.table.tmdl. If a measure table already exists, instead append only the measure blocks (everything below the table line) into it.
6. All modes: append exactly one mode fragment (the comparison-value measure plus the mode-specific bar-color measure) into the measure table file created in step 5, keeping the one-tab indentation intact:
   - previous-period: templates/comparison-measure-previous-period.tmdl
   - selected-category / selected-region: templates/comparison-measure-selected-item.tmdl
   - aggregate-of-all: templates/comparison-measure-aggregate.tmdl
7. All modes: edit `<SemanticModel>/definition/model.tmdl` and append one ref table line per table created in steps 2, 4 and 5 (same syntax as the existing ref table lines; quote names containing spaces).
8. All modes: create the page folder `<Report>/definition/pages/<PAGE_ID>/` and write page.json into it from templates/page.json. If the user wants the chart on an existing page, skip this step and use the existing page folder and id instead.
9. All modes: update `<Report>/definition/pages/pages.json`. If the report has no pages yet, create it from templates/pages.json; otherwise append `<PAGE_ID>` to the existing pageOrder array (and optionally set it as activePageName).
10. All modes: create `<Report>/definition/pages/<PAGE_ID>/visuals/<CHART_VISUAL_ID>/visual.json` from templates/comparison-bar-chart.visual.json.
11. previous-period mode only: create `<Report>/definition/pages/<PAGE_ID>/visuals/<YEAR_SLICER_VISUAL_ID>/visual.json` from templates/year-slicer.visual.json. Adjust the allowed-years value blocks so the first data year (which has no prior period) is excluded.
12. selected-category / selected-region modes only: create `<Report>/definition/pages/<PAGE_ID>/visuals/<ITEM_SLICER_VISUAL_ID>/visual.json` from templates/item-slicer.visual.json.
13. aggregate-of-all mode: no slicer is required; optionally add the year slicer from step 11 if the model has a calendar table and the user wants period context.

## Validation

- Search every produced file for the characters `<` and `>`; no unreplaced token may remain (JSON schema URLs and DAX comparison operators are the only legitimate matches).
- Confirm every lineageTag, relationship id, page id and visual id is unique within the project; no GUID may appear twice.
- Confirm TMDL indentation uses tabs: table children at one tab, measure/column properties at two tabs, multi-line DAX expressions at three tabs.
- Confirm the measure table contains exactly one `<COMPARISON_MEASURE>` and one `<BAR_COLOR_MEASURE>` definition (one mode fragment appended, not several).
- Confirm model.tmdl has a ref table line for every new table and none for tables that were not created.
- Confirm the disconnected slicer table (selected-item modes) has no entry in relationships.tmdl.
- Open the .pbip in Power BI Desktop: the project must load with no TMDL or report-definition errors.
- Visual checks: the two anchor bars are invisible (fill transparency 100) and unlabeled; the reference line sits beyond the longest bar; each visible bar shows a green error bar when actual exceeds the comparison and a red one when it falls short; data labels read actual value, a pipe, then the comparison prefix and value; label font turns green/red with the sign of the difference.
- Interaction checks per mode: previous-period — changing the year slicer flips error bars accordingly, and the earliest year shows no error bars; selected-item — changing the slicer item moves the highlight color and re-bases all error bars against the newly selected item's value; aggregate-of-all — bars above the aggregate show positive bars and highlight color, bars below show negative.
