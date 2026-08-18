---
name: paginated-visual
description: Build a Power BI paginated data visual (PBIP/PBIR + TMDL format) that pages through a dimension using an "Items Per Page" numeric-input slicer and numbered page buttons (button slicer), like a paginated report table. Works with any dimension, any measure, and a user-chosen data visual (table, matrix, or bar chart). Creates the ItemsPerPage and Pages parameter tables, the Rank / Item Filter / Page Filter measures, and the three report visuals from templates. Use when the user asks for "pagination", "paginated table/visual", "page numbers on a visual", "items per page", or "next/previous page buttons" in Power BI.
---

# Paginated Visual (Power BI PBIP)

## Goal

Add pagination to a Power BI report authored in PBIP format (PBIR report + TMDL semantic model). The finished page contains three coordinated visuals:

1. **Items Per Page slicer** — a numeric-input slicer bound to a `GENERATESERIES` parameter table so the user types how many rows appear per page (default 10).
2. **Data visual** — a table, matrix, or bar chart showing one dimension and one measure, restricted to the current page's items by an `Item Filter` measure (rank-window logic).
3. **Page buttons** — a single-select button slicer (`advancedSlicerVisual`) of page numbers 1..N, styled as round pills in one row; page numbers beyond the last needed page are hidden by a `Page Filter` measure.

All three visuals inherit the report's base theme (Segoe UI, theme-default colors) so they blend with existing report styling.

## Prerequisites

- A PBIP project with a `*.Report` folder (PBIR `definition/` with `pages/`) and a `*.SemanticModel` folder (TMDL `definition/` with `tables/`). If the user only has a `.pbix`, ask them to save it as a `.pbip` project first (File > Save As > Power BI project files).
- A fact/source table already exists in the model containing the dimension column to paginate.
- No existing tables named `ItemsPerPage` or `Pages`, and no existing measures named `Item Filter` or `Page Filter` on the fact table (if they exist, confirm with the user before overwriting).

**Interview the user before generating anything.** Ask, using the ask-questions tool:

1. **Dimension** — which column should be paginated (one row/bar per member)? Discover candidate columns by reading the model's table TMDL files and offer them as options.
2. **Measure / calculation** — which measure (or aggregation of a column) should be shown against the dimension? If the measure does not exist yet, ask for the calculation and format, and create it from the value-measure template.
3. **Visual type** — table, matrix, or bar chart? Place exactly one data visual template accordingly.
4. **Paging defaults** (offer sensible defaults, do not block on them) — default items per page (10), items-per-page input range (10–50), and maximum page count (10).

Also read the target report's `definition/report.json` (theme) and the target page's `page.json` (canvas size, default 1280x720) so position tokens keep the layout centered and inside the canvas, matching the reference layout: slicer top-left of the data visual, data visual in the middle, page buttons centered directly below it.

## Token table

| Token | Meaning | Example / default |
|---|---|---|
| `<FACT_TABLE>` | Table containing the dimension and measures | Company Sales |
| `<DIMENSION_COLUMN>` | Column being paginated | Company |
| `<VALUE_MEASURE_NAME>` | Measure displayed in the data visual | Total Sales |
| `<VALUE_MEASURE_DAX>` | DAX expression if the measure must be created | SUM('Company Sales'[Sales]) |
| `<VALUE_MEASURE_FORMAT>` | Format string for the created measure | #,0 |
| `<RANK_MEASURE_NAME>` | Name of the rank measure | Company Rank |
| `<DEFAULT_ITEMS_PER_PAGE>` | Default page size (numericStart + default slicer selection) | 10 |
| `<ITEMS_PER_PAGE_MIN>` | Lower bound of the ItemsPerPage series | 10 |
| `<ITEMS_PER_PAGE_MAX>` | Upper bound of the ItemsPerPage series | 50 |
| `<MAX_PAGES>` | Upper bound of the Pages series, also button column count / maxTiles | 10 |
| `<PAGE_NAME>` | Report page folder name under `definition/pages/` | ReportSection |
| `<ITEMS_SLICER_VISUAL_NAME>` | 20-char lowercase hex id of the items-per-page slicer | 00fb0464c2618bd8a079 |
| `<PAGE_BUTTONS_VISUAL_NAME>` | 20-char lowercase hex id of the page-buttons visual | b2242db9775cd3b225b3 |
| `<DATA_VISUAL_NAME>` | 20-char lowercase hex id of the data visual | df48d29a7756977ddd43 |
| `<ITEMS_SLICER_TITLE>` | Title text above the numeric input | Items Per Page |
| `<ITEMS_SLICER_X>` / `<ITEMS_SLICER_Y>` | Position of the items slicer | 316 / 22 |
| `<ITEMS_SLICER_WIDTH>` / `<ITEMS_SLICER_HEIGHT>` | Size of the items slicer | 175 / 76 |
| `<DATA_VISUAL_X>` / `<DATA_VISUAL_Y>` | Position of the data visual | 316 / 98 |
| `<DATA_VISUAL_WIDTH>` / `<DATA_VISUAL_HEIGHT>` | Size of the data visual | 461 / 450 |
| `<PAGE_BUTTONS_X>` / `<PAGE_BUTTONS_Y>` | Position of the page buttons (centered under the data visual) | 367 / 548 |
| `<PAGE_BUTTONS_WIDTH>` / `<PAGE_BUTTONS_HEIGHT>` | Size of the page buttons strip (~37 px per button width) | 369 / 37 |
| `<DIMENSION_COLUMN_WIDTH>` | Fixed width of the dimension column (table visual only, ~75% of visual width) | 346 |
| `<PAGE_FILTER_FILTER_NAME>` | Filter id on the page-buttons visual: `Filter` + 20 hex chars | Filterdb3037c9b4d473b0e7b9 |
| `<ITEM_FILTER_FILTER_NAME>` | Filter id on the data visual: `Filter` + 20 hex chars | Filter2b0e0926e3a4eb17a506 |
| `<ITEMS_PER_PAGE_TABLE_LINEAGE_TAG>` | New GUID for the ItemsPerPage table | 2f1766ed-bcee-4fb6-b734-fb698edfdc57 |
| `<ITEMS_PER_PAGE_COLUMN_LINEAGE_TAG>` | New GUID for the ItemsPerPage column | any GUID |
| `<ITEMS_PER_PAGE_MEASURE_LINEAGE_TAG>` | New GUID for the ItemsPerPage Value measure | any GUID |
| `<ITEMS_PER_PAGE_PBI_ID>` | New 32-char hex (GUID without dashes) table annotation | 12bcdcdb166d4652a0156f59fa042531 |
| `<PAGES_TABLE_LINEAGE_TAG>` | New GUID for the Pages table | any GUID |
| `<PAGES_COLUMN_LINEAGE_TAG>` | New GUID for the Pages column | any GUID |
| `<PAGES_MEASURE_LINEAGE_TAG>` | New GUID for the Pages Value measure | any GUID |
| `<PAGES_PBI_ID>` | New 32-char hex (GUID without dashes) table annotation | any 32-hex |
| `<RANK_MEASURE_LINEAGE_TAG>` | New GUID for the rank measure | any GUID |
| `<ITEM_FILTER_MEASURE_LINEAGE_TAG>` | New GUID for the Item Filter measure | any GUID |
| `<PAGE_FILTER_MEASURE_LINEAGE_TAG>` | New GUID for the Page Filter measure | any GUID |
| `<VALUE_MEASURE_LINEAGE_TAG>` | New GUID for the created value measure | any GUID |

Token rules:

- Every GUID / hex token must be freshly generated and unique — never reuse the examples.
- Numeric literal tokens inside visual JSON keep their PBIR type suffix, e.g. `<DEFAULT_ITEMS_PER_PAGE>D` and `<MAX_PAGES>L` — replace only the token, keep the suffix.
- If `<FACT_TABLE>`, `<DIMENSION_COLUMN>`, or `<VALUE_MEASURE_NAME>` contain spaces, keep the surrounding single quotes already present in the templates; do not add extra quoting.

## Ordered file map

Apply in this order. Paths are relative to the PBIP project root; `{Model}` and `{Report}` are the existing `*.SemanticModel` and `*.Report` folders.

| # | Template | Target | Action |
|---|---|---|---|
| 1 | templates/ItemsPerPage-table.tmdl | {Model}/definition/tables/ItemsPerPage.tmdl | Create new file |
| 2 | templates/Pages-table.tmdl | {Model}/definition/tables/Pages.tmdl | Create new file |
| 3 | templates/value-measure.tmdl | {Model}/definition/tables/{FACT_TABLE}.tmdl | Only if the measure does not exist: insert after the last existing measure (or after the table line if none) |
| 4 | templates/pagination-measures.tmdl | {Model}/definition/tables/{FACT_TABLE}.tmdl | Insert the three measures after the existing measures, before the columns |
| 5 | templates/model-table-refs.tmdl | {Model}/definition/model.tmdl | Append the two ref lines to the existing `ref table` block |
| 6 | templates/items-per-page-slicer-visual.json | {Report}/definition/pages/&lt;PAGE_NAME&gt;/visuals/&lt;ITEMS_SLICER_VISUAL_NAME&gt;/visual.json | Create new folder + file |
| 7 | templates/page-buttons-visual.json | {Report}/definition/pages/&lt;PAGE_NAME&gt;/visuals/&lt;PAGE_BUTTONS_VISUAL_NAME&gt;/visual.json | Create new folder + file |
| 8 | Exactly one of: templates/data-visual-table.json, templates/data-visual-matrix.json, templates/data-visual-bar-chart.json (per user's visual choice) | {Report}/definition/pages/&lt;PAGE_NAME&gt;/visuals/&lt;DATA_VISUAL_NAME&gt;/visual.json | Create new folder + file |

Notes:

- Step 3 is skipped when the user picked an existing measure; then `<VALUE_MEASURE_NAME>` in steps 4 and 8 refers to that existing measure.
- TMDL is tab-indented and indentation-sensitive: the measure templates in steps 3–4 are already indented one tab to sit directly under the `table` declaration — paste them verbatim without re-indenting.
- If the target page already has visuals, choose an empty region of the canvas for the position tokens instead of the defaults, keeping the three visuals in the same relative arrangement (slicer above, data visual middle, buttons below, horizontally centered on the data visual).

## Validation

1. Run a JSON syntax check on every created visual.json and confirm no editor/lint errors are reported for the modified TMDL files.
2. Confirm `model.tmdl` now references both `Pages` and `ItemsPerPage` tables exactly once each.
3. Confirm every GUID, PBI_Id, visual name, and filter name token was replaced with a fresh unique value (search the project for any remaining `<` + uppercase token text).
4. Open the `.pbip` in Power BI Desktop; the model must load without TMDL errors and the report must render three visuals.
5. Functional checks: default state shows page 1 with the default items per page; clicking page button 2 shows the next rank window; typing a larger items-per-page value reduces the number of visible page buttons (Page Filter hides the surplus); the data visual's total row (table/matrix) reflects only the visible page.
6. Theme check: fonts and colors of the three visuals match the rest of the report (templates only set Segoe UI sizes/weights; colors are inherited from the report theme), and the layout matches the reference: title-less numeric input with a caption, data visual with bold headers, round single-row page pills centered below.
