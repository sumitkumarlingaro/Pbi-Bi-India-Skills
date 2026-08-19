# column-chart-with-fill-patterns

Builds a "column chart" from a Power BI **matrix visual + SVG ImageUrl measure**, where every column's interior fill can be a solid color, empty, diagonal hatch (either direction) or vertical lines — switchable at runtime through a button slicer, or fixed to one pattern. PBIP (TMDL + PBIR) format only.

## What it does

- Creates a disconnected calculated table `ct_fill_patterns` (5 patterns: Fill ■, No fill ▢, Hatch left-to-right ▨, Vertical lines ▥, Hatch right-to-left ▧).
- Creates an SVG bar measure (`dataCategory: ImageUrl`) that draws one normalized column per matrix cell — level-aware max scaling, value label, tinted track, pattern-filled bar.
- Creates a matrix (pivotTable) visual with the chosen dimension level(s) on Columns and the SVG measure as the only value — the matrix IS the chart.
- Optionally creates a chromeless single-select button slicer over the pattern icons.
- Optionally creates a tooltip measure + hidden tooltip page + card showing percent-of-group / percent-of-total.

## Prerequisites

- PBIP project (TMDL semantic model + PBIR report).
- A dimension table with one or two categorical levels.
- An existing base measure and a measures home table.
- Optional: a hex color column on the dimension for per-member bar colors.

## Artifacts created

| Artifact | Template |
|---|---|
| `ct_fill_patterns` calc table | `templates/ct_fill_patterns.tmdl` |
| SVG bar measure (two-level) | `templates/measure_svg_bar_two_level.tmdl` |
| SVG bar measure (single-level) | `templates/measure_svg_bar_single_level.tmdl` |
| Tooltip measure (two-level) | `templates/measure_tooltip_two_level.tmdl` |
| Tooltip measure (single-level) | `templates/measure_tooltip_single_level.tmdl` |
| Tooltip page | `templates/page_tooltip.json` |
| Tooltip card visual | `templates/visual_tooltip_card.json` |
| Matrix "column chart" visual | `templates/visual_matrix_svg_columns.json` |
| Pattern button slicer | `templates/visual_pattern_slicer.json` |

## Setup questions (Step 0)

1. Which dimension (and one or two levels)?
2. Which measure/calculation, which measures table, which value label format?
3. Which fill pattern — fixed, or switchable on the report (and which default)?
4. Bar color: per-member color column or one fixed hex? Report accent color?
5. Custom tooltip: yes/no?
6. Target page and placement.

## Limitations

- The matrix column headers act as the category axis — very long member names widen columns (word wrap is off by design).
- Bars only (no negative-value support; values below 0 render as an empty track).
- Pattern switching applies to the whole chart, not per column.
- The SVG viewport (default 440×100) must stay equal to the matrix image height/width settings.
