# SVG Lollipop Button Slicer

Adds a button slicer (advancedSlicerVisual) to a PBIP report where each button renders as an SVG lollipop chart — stem, circle, value label, and category label — driven by a DAX measure, with SVG checkbox icons indicating the selected/unselected state. The slicer doubles as a mini lollipop chart while cross-filtering the page.

## What it does

This skill adds the semantic model measures and the PBIR button slicer visual needed for an SVG lollipop slicer.

- Creates the lollipop SVG measure that draws a stem, circle, value label, and category label per dimension member, scaled relative to the maximum value across the currently selected members.
- Creates checked and unchecked checkbox SVG measures (`dataCategory: ImageUrl`) that swap when a button is selected.
- Creates the value measure if a suitable one does not already exist.
- Optionally creates a calculated dimension column with a sort-by column (e.g. month names sorted by month number).
- Adds the button slicer visual bound to the dimension column, with the lollipop measure as the button background image (`fillCustom` imageData) and the checkbox measures as selected/unselected state icons.

## When to use it

- You want a slicer whose buttons also visualize the measure value per category — a "lollipop slicer", "SVG button slicer", or "slicer with trend/numbers".
- Your table has the dimension column to slice by and the numeric data for the value measure.
- You want selection state shown with checked/unchecked checkbox icons instead of plain button highlighting.
- You are editing an existing PBIP project in PBIR + TMDL format.

## Prerequisites

- Existing PBIP project saved in PBIR enhanced report format: a `*.Report` folder with `definition\pages\<PAGE_ID>\visuals\` and a `*.SemanticModel` folder with `definition\tables\*.tmdl`.
- A table containing the dimension column and the numeric data for the value measure.
- Power BI Desktop with the PBIR preview feature enabled, to open and validate the result.
- Enough space per button (roughly 80 px wide × 232 px tall) — the lollipop SVG scales with the button and becomes unreadable when buttons are squeezed; high-cardinality dimensions wrap onto multiple rows.

## What it creates

| Artifact | Type | Purpose |
|---|---|---|
| `<VALUE_MEASURE_NAME>` | Measure | Numeric value the lollipop visualizes (skipped if a suitable measure exists). |
| `<DIMENSION_COLUMN>` | Calculated column (optional) | Dimension column with sort-by column, only when missing or unsorted. |
| `<UNCHECKED_MEASURE_NAME>` | Measure (`dataCategory: ImageUrl`) | Unchecked checkbox SVG icon for unselected buttons. |
| `<CHECKED_MEASURE_NAME>` | Measure (`dataCategory: ImageUrl`) | Checked checkbox SVG icon for selected buttons. |
| `<LOLLIPOP_MEASURE_NAME>` | Measure (no dataCategory) | SVG lollipop image consumed by the slicer via fillCustom imageData. |
| `<VISUAL_NAME>` | Button slicer visual | advancedSlicerVisual sized so every button keeps ~80×232 px, wrapping onto multiple rows when the dimension has many members. |

## Setup questions

1. Which table and column go on the slicer (the dimension, e.g. month name, region, product category)?
2. Which measure or numeric column should the lollipop visualize (e.g. sales amount)?
3. Does the dimension need a sort column (e.g. month number for month names)?
4. Which report page should host the slicer, and what position, size, and accent colors should be used?

The agent asks these questions first, then inspects the semantic model TMDL to resolve actual table, column, and measure names and to count the distinct dimension members, from which it computes the column count, row count, and visual size (each button needs ~80×232 px or the lollipop shrinks to an unreadable sliver).

## How to use

```text
Create a lollipop slicer for sales by month.
Add an SVG button slicer that shows the value per region with checkbox selection.
Build a button slicer where each button is a mini lollipop chart of profit by category.
```

The agent confirms the inputs, substitutes the template tokens, appends the TMDL fragments, writes the visual, and validates the PBIP in Desktop.

## Files in this folder

| File | Purpose |
|---|---|
| `SKILL.md` | Skill instructions, token table, ordered file map, and validation checklist. |
| `templates\value-measure.tmdl` | Value measure template. |
| `templates\dimension-column.tmdl` | Optional calculated dimension column with sort-by column. |
| `templates\unchecked-svg-measure.tmdl` | Unchecked checkbox SVG measure template. |
| `templates\checked-svg-measure.tmdl` | Checked checkbox SVG measure template. |
| `templates\lollipop-svg-measure.tmdl` | Lollipop SVG measure template (multi-line DAX). |
| `templates\slicer-visual.json` | Button slicer visual with fillCustom imageData and state icons. |

## Notes and limitations

- Never guess table, column, or measure names; resolve them from the existing `.tmdl` files.
- TMDL fragments must keep real tab indentation exactly as in the templates; no spaces-for-tabs.
- Every lineage tag must be a fresh GUID, and `<VISUAL_NAME>` a fresh 20-character hex string unique in the report.
- The checked and unchecked measures must keep `dataCategory: ImageUrl`; the lollipop measure deliberately has none.
- `layout.columnCount` and `layout.rowCount` come from the sizing algorithm (≥80 px per button, ≥232 px per row); `padding.topMargin` stays 180 so the checkbox row sits below the lollipop area.
- Validate by opening the PBIP in Desktop: lollipops scale to the values, labels render under the baseline, and clicking a button swaps the checkbox icon while cross-filtering the page.
