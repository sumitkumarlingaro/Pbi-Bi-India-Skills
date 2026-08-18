# Paginated Visual

Adds pagination to a Power BI data visual in a PBIP report — an "Items Per Page" numeric-input slicer, a numbered page-button strip (advancedSlicerVisual), and a data visual (table, matrix, or bar chart) that shows only the current page's rank window of a dimension, like a paginated report table.

## What it does

This skill adds the semantic model tables and measures plus the three PBIR visuals needed for a paginated visual.

- Creates the `ItemsPerPage` parameter table (`GENERATESERIES`, default 10–50) so the user types how many rows appear per page.
- Creates the `Pages` parameter table (`GENERATESERIES`, 1 to max pages) that feeds the numbered page buttons.
- Creates three measures on the fact table: a `RANKX` rank measure, an `Item Filter` measure that keeps only the current page's rank window, and a `Page Filter` measure that hides page buttons beyond the last needed page.
- Creates the value measure if a suitable one does not already exist.
- Adds the numeric-input slicer, the single-select round page-pill button slicer (filtered by `Page Filter`), and the user-chosen data visual (filtered by `Item Filter`), arranged slicer-above / data-visual-middle / buttons-below and styled to inherit the report theme.

## When to use it

- You want to page through a long list of categories instead of scrolling — "pagination", "paginated table", "page numbers on a visual", "items per page", or "page buttons" in Power BI.
- Your table has the dimension column to paginate and the numeric data for the value measure.
- You want the page count to adapt automatically when the user changes the items-per-page value.
- You are editing an existing PBIP project in PBIR + TMDL format.

## Prerequisites

- Existing PBIP project saved in PBIR enhanced report format: a `*.Report` folder with `definition\pages\<PAGE_NAME>\visuals\` and a `*.SemanticModel` folder with `definition\tables\*.tmdl`.
- A fact/source table containing the dimension column and the numeric data for the value measure.
- Power BI Desktop with the PBIR preview feature enabled, to open and validate the result.
- No existing `ItemsPerPage` or `Pages` tables and no `Item Filter` / `Page Filter` measures on the fact table (the agent confirms before overwriting).

## What it creates

| Artifact | Type | Purpose |
|---|---|---|
| `ItemsPerPage` | Calculated table + measure | Parameter table with `ItemsPerPage Value` (`SELECTEDVALUE`, default 10) driving the page size. |
| `Pages` | Calculated table + measure | Parameter table with `Pages Value` (`SELECTEDVALUE`) driving the current page number. |
| `<VALUE_MEASURE_NAME>` | Measure | Numeric value shown against the dimension (skipped if a suitable measure exists). |
| `<RANK_MEASURE_NAME>` | Measure | `RANKX` over the dimension by the value measure; defines row order across pages. |
| `Item Filter` | Measure | Returns 1 when a member's rank falls inside the current page window; applied as a visual-level filter on the data visual. |
| `Page Filter` | Measure | Returns 1 for page numbers up to `ROUNDUP(total items / items per page)`; hides surplus page buttons. |
| `<ITEMS_SLICER_VISUAL_NAME>` | Slicer visual | Numeric-input slicer ("Items Per Page") bound to `ItemsPerPage`. |
| `<PAGE_BUTTONS_VISUAL_NAME>` | Button slicer visual | Single-select advancedSlicerVisual of round page pills in one row, filtered by `Page Filter`. |
| `<DATA_VISUAL_NAME>` | Table / matrix / bar chart visual | The paginated data visual showing dimension + measure, filtered by `Item Filter`. |

## Setup questions

1. Which dimension column should be paginated (one row/bar per member)?
2. Which measure or calculation should be shown against the dimension (created from a template if it doesn't exist)?
3. Which visual type — table, matrix, or bar chart?
4. Paging defaults — default items per page (10), items-per-page range (10–50), and maximum page count (10)?

The agent asks these questions first, then inspects the semantic model TMDL to resolve actual table, column, and measure names, and reads the report theme and page size so the three visuals stay centered, inside the canvas, and in the reference arrangement (slicer top-left, data visual middle, page pills centered below).

## How to use

```text
Add pagination to my sales by company table with 10 items per page.
Make a paginated matrix of revenue by product with page number buttons.
Create a bar chart of profit by region that pages through 15 regions at a time.
```

The agent confirms the inputs, substitutes the template tokens, writes the parameter tables, appends the TMDL measure fragments, writes the three visuals, and validates the PBIP in Desktop.

## Files in this folder

| File | Purpose |
|---|---|
| `SKILL.md` | Skill instructions, token table, ordered file map, and validation checklist. |
| `templates\ItemsPerPage-table.tmdl` | ItemsPerPage parameter table template. |
| `templates\Pages-table.tmdl` | Pages parameter table template. |
| `templates\value-measure.tmdl` | Value measure template (only when the measure must be created). |
| `templates\pagination-measures.tmdl` | Rank, Item Filter, and Page Filter measure templates (multi-line DAX). |
| `templates\model-table-refs.tmdl` | `ref table` lines to append to `model.tmdl`. |
| `templates\items-per-page-slicer-visual.json` | Numeric-input slicer visual. |
| `templates\page-buttons-visual.json` | Page-number button slicer with the Page Filter visual filter. |
| `templates\data-visual-table.json` | Table (tableEx) data visual variant. |
| `templates\data-visual-matrix.json` | Matrix (pivotTable) data visual variant. |
| `templates\data-visual-bar-chart.json` | Bar chart data visual variant. |

## Notes and limitations

- Never guess table, column, or measure names; resolve them from the existing `.tmdl` files.
- TMDL fragments must keep real tab indentation exactly as in the templates; no spaces-for-tabs.
- Every lineage tag must be a fresh GUID, every `PBI_Id` a fresh 32-char hex, and each visual name / filter name a fresh 20-character hex string unique in the report.
- Exactly one data visual template is placed, chosen by the user's visual type; all three variants carry the same `Item Filter` visual-level filter.
- Numeric literals in visual JSON keep their PBIR type suffix (`10D`, `10L`) — only the token is replaced.
- Templates only set Segoe UI fonts, sizes, and weights; colors are inherited from the report theme so the visuals blend with existing styling.
- Validate by opening the PBIP in Desktop: page 1 shows the default items per page, clicking page 2 shows the next rank window, raising items-per-page reduces the number of visible page buttons, and the table/matrix total reflects only the visible page.
