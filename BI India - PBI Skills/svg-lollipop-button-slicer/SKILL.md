---
name: svg-lollipop-button-slicer
description: Create a Power BI button slicer (advancedSlicerVisual, PBIP/PBIR format) whose buttons render as an SVG lollipop chart showing the measure value per dimension member, with SVG checkbox icons for selected/unselected states. Use when the user asks for a "lollipop slicer", "SVG button slicer", "slicer with trend/numbers", or a button slicer that visualizes values per category.
---

# SVG Lollipop Button Slicer

## Goal

Add a button slicer to a PBIP (PBIR-format) Power BI project where each button is an SVG lollipop (stem + circle + value label + category label) driven by a DAX measure, and the selection state is shown by SVG checked/unchecked checkbox icons. The lollipop height is scaled relative to the maximum value across the currently selected dimension members, so the slicer doubles as a mini bar/lollipop chart.

## Prerequisites

- A PBIP project saved in PBIR (enhanced report format): a `*.Report` folder with `definition/pages/<PAGE_ID>/visuals/` and a `*.SemanticModel` folder with `definition/tables/*.tmdl`.
- A table containing the dimension column to slice by and the numeric data for the value measure.
- Power BI Desktop with the PBIR preview feature enabled, to open and validate the result.
- The lollipop image only renders when the slicer buttons are tall enough; plan a visual height of roughly 200 px or more.

## User inputs — always ask first

Before writing anything, ask the user (do not guess):

1. Which table and column go on the slicer (the dimension, e.g. month name, region, product category).
2. Which measure or numeric column the lollipop should visualize (e.g. sales amount).
3. Whether the dimension needs a sort column (e.g. month number for month names). If yes and the column is not already sorted, plan the optional dimension-column artifact.
4. Which report page the slicer goes on, and optionally position, size, and accent colors. Offer sensible defaults from the token table below.

Then inspect the semantic model TMDL to resolve actual table, column, and measure names, and count the distinct dimension members. If the dimension has more than ~16 members, warn the user that the buttons will wrap onto multiple rows (or suggest a lower-cardinality dimension) before proceeding.

## Sizing — compute before substituting tokens

The lollipop SVG has a fixed 1:2 aspect ratio (viewBox 100×200) and scales with the button. If buttons get narrow, the whole lollipop shrinks to an unreadable sliver, so button size drives everything. Never squeeze all members into one row; wrap instead.

Given `N` = distinct count of the dimension column and the page width (from `page.json`, default 1280):

1. `MAX_COLUMNS = floor((page width - 2 * <VISUAL_X>) / 80)` — each button needs at least ~80 px of width.
2. `<COLUMN_COUNT> = min(N, MAX_COLUMNS)`
3. `<ROW_COUNT> = ceiling(N / <COLUMN_COUNT>)`
4. `<VISUAL_WIDTH> = <COLUMN_COUNT> * 80` (approximately; may stretch to fill available width)
5. `<VISUAL_HEIGHT> = <ROW_COUNT> * 232` — every row needs the full 232 px (≈200 px lollipop area + checkbox row); confirm the visual still fits the page height, and if not, tell the user instead of shrinking the buttons.

Example: 12 months on a 1280 px page → 12 columns × 1 row, ~952×232. Example: 33 products → 15 columns × 3 rows, 1200×696 — on a 720 px page this only fits with `<VISUAL_Y>` ≤ 24, so lower the y position or ask the user before proceeding.

## Token table

Every `<TOKEN>` appearing in the template files must be replaced. Values marked "generate" must be newly generated, never copied from examples.

| Token | Meaning | Example / default |
|---|---|---|
| `<TABLE_NAME>` | Table holding the dimension column and measures (quote inside DAX if it contains spaces) | `Sheet1` |
| `<DIMENSION_COLUMN>` | Column shown on the slicer buttons | `MonthNameShort` |
| `<SORT_COLUMN_GROUPBY>` | Extra SUMMARIZE group-by line for the sort column, including trailing comma, e.g. `Sheet1[Month],` — use an empty string (delete the line) when there is no sort column | `Sheet1[Month],` |
| `<VALUE_MEASURE_NAME>` | Measure the lollipop visualizes | `Sales Amount` |
| `<VALUE_MEASURE_DAX>` | DAX expression for the value measure (only if it must be created) | `SUM(Sheet1[Sales])` |
| `<VALUE_FORMAT_STRING>` | Format string for the value measure | `#,0.00` |
| `<LOLLIPOP_MEASURE_NAME>` | Name of the lollipop SVG measure | `Sales Lollipop SVG` |
| `<CHECKED_MEASURE_NAME>` | Name of the checked-checkbox SVG measure | `Checked SVG` |
| `<UNCHECKED_MEASURE_NAME>` | Name of the unchecked-checkbox SVG measure | `Unchecked SVG` |
| `<CURRENCY_SYMBOL>` | Prefix symbol used in the lollipop value label | `$` |
| `<LOLLIPOP_COLOR>` | Hex color of the lollipop stem and circle | `#094780` |
| `<CHECKBOX_COLOR>` | Hex color of the checkbox icons | `#09124F` |
| `<LINEAGE_TAG_VALUE>` | GUID lineage tag for the value measure | generate |
| `<LINEAGE_TAG_LOLLIPOP>` | GUID lineage tag for the lollipop measure | generate |
| `<LINEAGE_TAG_CHECKED>` | GUID lineage tag for the checked measure | generate |
| `<LINEAGE_TAG_UNCHECKED>` | GUID lineage tag for the unchecked measure | generate |
| `<LINEAGE_TAG_DIMENSION>` | GUID lineage tag for the optional dimension column | generate |
| `<DIMENSION_COLUMN_DAX>` | DAX expression for the optional calculated dimension column | `FORMAT(DATE(1, Sheet1[Month], 1), "MMM")` |
| `<DIMENSION_DATA_TYPE>` | TMDL data type of the optional dimension column | `string` |
| `<SORT_BY_COLUMN>` | Column name the optional dimension column sorts by (unquoted) | `Month` |
| `<PAGE_ID>` | Existing page folder name under `definition/pages/` | `9adeeb513b0018b3b06c` |
| `<VISUAL_NAME>` | New 20-character lowercase hex id for the visual (also the folder name) | generate |
| `<VISUAL_X>` | Visual x position in px | `40` |
| `<VISUAL_Y>` | Visual y position in px | `56` |
| `<VISUAL_WIDTH>` | Visual width in px = `<COLUMN_COUNT>` × 80 (never less than 80 px per button) | `952` |
| `<VISUAL_HEIGHT>` | Visual height in px = `<ROW_COUNT>` × 232 (each row needs the full lollipop area plus the checkbox row) | `232` |
| `<VISUAL_Z>` | Visual z order | `1000` |
| `<COLUMN_COUNT>` | Buttons per row, from the sizing algorithm above (capped so each button keeps ≥80 px) | `12` |
| `<ROW_COUNT>` | Button rows = `ceiling(distinct members / <COLUMN_COUNT>)` | `1` |

## Ordered file map

Apply in this order. TMDL fragments are appended inside the existing `table <TABLE_NAME>` block of `<ProjectName>.SemanticModel/definition/tables/<TABLE_NAME>.tmdl`, keeping the file's tab indentation exactly as in the templates. Never embed template content here — read it from the referenced file.

| # | Template | Produces | Notes |
|---|---|---|---|
| 1 | [templates/value-measure.tmdl](templates/value-measure.tmdl) | Value measure in `<TABLE_NAME>.tmdl` | Skip if a suitable measure already exists; then reuse its name for `<VALUE_MEASURE_NAME>`. |
| 2 | [templates/dimension-column.tmdl](templates/dimension-column.tmdl) | Calculated dimension column in `<TABLE_NAME>.tmdl` | Optional — only when the dimension column is missing or needs a sort-by column and cannot be sourced from the query. |
| 3 | [templates/unchecked-svg-measure.tmdl](templates/unchecked-svg-measure.tmdl) | Unchecked checkbox SVG measure in `<TABLE_NAME>.tmdl` | Must keep `dataCategory: ImageUrl`. |
| 4 | [templates/checked-svg-measure.tmdl](templates/checked-svg-measure.tmdl) | Checked checkbox SVG measure in `<TABLE_NAME>.tmdl` | Must keep `dataCategory: ImageUrl`. |
| 5 | [templates/lollipop-svg-measure.tmdl](templates/lollipop-svg-measure.tmdl) | Lollipop SVG measure in `<TABLE_NAME>.tmdl` | Deliberately has no `dataCategory` — the slicer consumes it via fillCustom imageData. Keep the triple-backtick fencing around the multi-line DAX. Copy the DAX body **verbatim**, changing only tokens — do not re-derive, reorder, or "simplify" any expression; every VAR is a rendering guard and past regressions (missing circles, stems drawn downward through the label) came from paraphrased DAX. |
| 6 | [templates/slicer-visual.json](templates/slicer-visual.json) | `<ProjectName>.Report/definition/pages/<PAGE_ID>/visuals/<VISUAL_NAME>/visual.json` | Create the `<VISUAL_NAME>` folder. File is valid JSON only after numeric tokens are substituted. |

## Validation

- All `<...>` tokens are gone from every written file; search each output file for `<` followed by an uppercase letter.
- TMDL fragments are indented with real tab characters (one tab for `measure`/`column`, deeper for bodies), matching the host file; no spaces-for-tabs.
- Every lineage tag is a fresh, unique GUID; `<VISUAL_NAME>` is a fresh 20-character hex string not used by any other visual in the report.
- The checked and unchecked measures carry `dataCategory: ImageUrl`; the lollipop measure does not.
- `<SORT_COLUMN_GROUPBY>` either names a real column with a trailing comma or the line was removed — SUMMARIZE must not list the same column twice.
- `visual.json` parses as JSON after substitution; `layout.columnCount` and `layout.rowCount` match the sizing algorithm, `columnCount * rowCount >= distinct member count`, and `<VISUAL_WIDTH> / <COLUMN_COUNT> >= 80` px per button with `<VISUAL_HEIGHT> / <ROW_COUNT> >= 232` px per row — undersized buttons render the lollipop as an unreadable sliver.
- The visual fits inside the page bounds (`<VISUAL_X> + <VISUAL_WIDTH> <= page width`, `<VISUAL_Y> + <VISUAL_HEIGHT> <= page height`).
- The `fillCustom` default-state entry binds the lollipop measure with `sourceType` imageData; the `image` entries bind checked/unchecked measures to the selected/unselected selectors; `padding.topMargin` stays 180 so the checkbox row sits below the lollipop area.
- SVG-safety guards in the lollipop measure are intact (they prevent buttons rendering as broken-image icons, missing circles, or stems drawn downward below the labels — Power BI silently drops any SVG element with an invalid attribute, so a bad `r` or `cy` erases just the circle while the rest of the lollipop renders):
  - the category label passes through the nested `SUBSTITUTE` chain escaping `&`, `<`, `>` before being embedded in the SVG;
  - `_CY` uses `DIVIDE` (never `/`) so a zero/blank max cannot yield NaN or Infinity coordinates;
  - every numeric coordinate is emitted via `FORMAT(ROUND(x, 0), "0", "en-US")` — integer-only text that can never contain a decimal or thousands separator. Never use `"0.##"` (whole numbers render with a trailing dot, `r='20.'`, an invalid SVG length that silently drops the circle), never raw concatenation (comma-decimal locales emit `cy='99,64'`, same silent drop), and never omit the `"en-US"` locale argument;
  - `_CY` is clamped with `MAX(_MinY, MIN(_CYRaw, _BaseY - _CircleR))` **and** `_StemY2` is clamped with `MIN(_CY + _CircleR, _BaseY)`, so the stem's y2 can never exceed the 180 baseline — without both clamps, small values next to an outlier max draw the stem downward past the category label;
  - the value-label `<text>` is wrapped in `IF(_CircleR > 0, …, "")` so no floating number appears when there is no circle (zero/blank/negative values);
  - the value-label `SWITCH` ends with an unconditional default branch so no value range yields a blank format string.
- Spot-check the emitted SVG for the largest and smallest members: the `<circle>` must carry `cy` between `30` and `160` and `r='20'`, and the stem `<line>` must have `y2` ≤ `180` and `y2` ≥ `cy`. Any coordinate containing `,` or ending in `.` is a defect.
- Open the PBIP in Power BI Desktop: each button shows a lollipop scaled to the value, the tallest lollipop belongs to the max value, labels render under the baseline, and clicking a button swaps the unchecked icon for the checked icon while cross-filtering the page.
