# cumulative-trend-chart

Running-total (cumulative) trend visuals from the SQLBI **Cumulative total** DAX pattern.

![chart](chart.png)

## What it does

- **Date-based running total** measure (line chart): accumulates a base measure from the first date up to the last visible date, blanks future dates, and works unchanged at every date-hierarchy level (Year/Quarter/Month/Week/Day).
- **Reset option**: no reset (classic), or restart at Year/Quarter/Month boundary (YTD-pace sawtooth) via one extra `VALUES()` filter.
- **Sortable-column running total** measure (matrix): accumulates over any sortable column (e.g. Warehouse) with `ALLSELECTED + <=`, SQLBI Figure-4 style, incl. the Sort-By-column caveat.
- Optional dynamic K/M/bn format strings; every measure ships with a TMDL description.

## Prerequisites

- PBIP (PBIR 2.11.0 report + TMDL model), a base measure, a date table (ideally marked as date table), a fact date column.
- Power BI Desktop closed while files are edited.

## Artifacts created

- 1–3 measures in the measures table (`KPI\Cumulative` folder), each with `///` description.
- Line chart visual (date variant) and/or matrix visual (sortable variant), white-card styled.

## Setup questions (asked one at a time)

1. Base measure to accumulate (with BA framing: YTD pace / revenue pacing / stock needs in-out data)
2. Variant(s): date-based / sortable-column / both — unselected variants are skipped
3. Reset behavior: none / Year / Quarter / Month (comparison pair optional)
4. Dynamic K/M/bn or static format string
5. Sortable column (if that variant chosen)
6. Page + position
7. Titles/subtitles

## File map

| Template | Purpose |
|---|---|
| `templates\rt-date-measure.tmdl` | date RT measure (reset via `<RESET_FILTER>` token) |
| `templates\rt-sortable-measure.tmdl` | sortable-column RT measure |
| `templates\dynamic-format-block.tmdl-snippet` | optional dynamic format string block |
| `templates\rt-line-chart.json` | line chart visual |
| `templates\rt-matrix.json` | matrix visual |
| `reference\07 01 - Cumulative total.pbix` | SQLBI sample — date RT (read-only) |
| `reference\07 02 - Cumulative total on customer class.pbix` | SQLBI sample — sortable column (read-only) |

## Limitations

- The date RT intentionally ignores date-range slicers for history before the visible window — that is the pattern, not a bug.
- Sortable variant accumulates in the column's sort order; with a Sort-By column, both columns must be in ALLSELECTED (documented in SKILL.md).
- True stock-on-hand needs in/out movement data; a one-directional demand fact only gives accumulated demand.

Pattern source: [daxpatterns.com/cumulative-total](https://www.daxpatterns.com/cumulative-total/)
