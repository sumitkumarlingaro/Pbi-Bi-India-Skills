# fiscal-calendar-time-intelligence

A complete time intelligence layer for models whose fiscal year does **not** start in January — Apr–Mar, Jul–Jun, Oct–Sep, or any other month. Extends the date table with fiscal index columns and generates up to 42 measures that are all built from `CALCULATE` + `FILTER` over those index columns instead of DAX's built-in time intelligence.

![Design target](chart.png)

## Why this exists

`DATESQTD` has **no year-end parameter**. It always assumes calendar quarters. On an Apr–Mar fiscal year it silently returns Jan–Mar when the report says FQ4 — no error, no warning, just wrong numbers in front of the CFO. `DATESYTD` can take a `"MM-DD"` year-end and `DATESMTD` is always fine, but mixing two idioms in one model is how the bug creeps back in. This skill replaces all three with one uniform approach that works for **any** fiscal start month.

It also fixes three problems built-in time intelligence does not solve at all:

- **Future periods show stale figures.** A running total stops changing after the last date with data, so a full-year matrix repeats the same YTD number for every remaining month. `ShowValueForDates` blanks them.
- **Slicing by working day breaks the totals.** The usual `REMOVEFILTERS(<date table>)` wipes the user's slicer selection, so YTD counts seven days while the base measure counts five. Filter-keep columns plus `ALLEXCEPT` preserve it.
- **A part-month is compared against a whole month.** `DateWithSales` stops the prior period at the same relative point, so growth % stays honest mid-period.

## What it does

- Adds **15 fiscal calculated columns** to the existing date table (fiscal year / quarter / month indexes, leap-safe day-of-fiscal-year, day-of-week and working-day filter-keep columns, and a `DateWithSales` cut-off flag), plus a `Fiscal` hierarchy.
- Generates up to **42 measures** across seven groups, each in its own display folder and each with a `///` description.
- Builds a demo page: a fiscal matrix (base, YTD, QTD, MTD, PY, YOY %), a moving-annual-total trend line chart, a fiscal year slicer and a working-day slicer.
- Optionally wires a new nav-rail button into every existing page.

## Prerequisites

- PBIP project (TMDL + PBIR), Power BI Desktop closed.
- A marked date table (`dataCategory: Time`) covering **full fiscal years**, not just full calendar years.
- A base measure to wrap, a fact date column, and a measures home table.
- No pre-existing `Fiscal *` columns on the date table.

## Artifacts created

| Artifact | Type | Notes |
|---|---|---|
| 15 fiscal columns | Calculated columns | Added to the existing date table; index columns hidden |
| `Fiscal` hierarchy | Hierarchy | Fiscal Year → Fiscal Year Quarter → Month |
| `ShowValueForDates` | Hidden measure | Blanks future periods; every measure wraps in it |
| Period-to-date | 3 measures | `YTD`, `QTD`, `MTD` |
| Period-over-period | 12 measures | `PY`, `PQ`, `PM`, `YOY(%)`, `QOQ(%)`, `MOM(%)`, `PP`, `POP(%)` |
| To-date growth | 9 measures | `PYTD`, `PQTD`, `PMTD`, `YOYTD(%)`, `QOQTD(%)`, `MOMTD(%)` |
| To-date vs full prior | 9 measures | `PYC`, `PQC`, `PMC`, `YTDOPY(%)`, `QTDOPQ(%)`, `MTDOPM(%)` |
| Moving annual total | 5 measures | `MAT`, `MAT 364`, `PYMAT`, `MATG`, `MATG %` |
| Moving averages | 3 measures | `AVG 30D`, `AVG 3M`, `AVG 1Y` |
| Demo page | Page + 4 visuals | Matrix, MAT line chart, fiscal year slicer, working-day slicer |

Measure groups are individually selectable — do not generate all 42 if the user only wants YTD and YOY %.

## Naming convention

| Suffix | Meaning |
|---|---|
| `PY` / `PQ` / `PM` | Prior period, **same length** |
| `PYTD` / `PQTD` / `PMTD` | Prior period, **to the same point** |
| `PYC` / `PQC` / `PMC` | Prior period, **complete** |
| `YOY` / `QOQ` / `MOM` | Growth vs the prior full period |
| `YOYTD` / `QOQTD` / `MOMTD` | To-date growth vs prior period to-date |
| `YTDOPY` / `QTDOPQ` / `MTDOPM` | To-date **over prior** full period |
| `MAT` / `MATG` | Moving annual total, and its growth |
| `PP` / `POP` | Auto-detects the visual's grain via `ISINSCOPE` |

## Gotchas

- `QTD` **equals** `YTD` in Q1. That is correct — the fiscal quarter and fiscal year begin on the same day. It resets in the first month of Q2.
- `PP` / `POP` / `POP %` only resolve inside a matrix built on the `Fiscal` hierarchy. They return blank on a card.
- `AVG 30D` / `AVG 3M` / `AVG 1Y` are **daily** averages. On the same axis as `MAT` they render as a flat line at zero. Use a secondary axis.
- Reuse existing month label / month index columns rather than adding duplicates — but only if the index is continuous (`YEAR * 12 + MONTH`).

## Usage

Ask the agent, for example:

> Add fiscal calendar time intelligence to this report. Our fiscal year runs April to March.

See `SKILL.md` for the full Step 0 question set, token table and file map.
