# rank-change-chart

Rank movement analysis for a Power BI report page: a matrix showing current rank, prior-period rank and a colour-coded movement badge, plus an inverted-axis bump chart of how ranks crossed over time. Includes a dynamic Top N what-if slider and an optional runtime-switchable hierarchy.

![Design target](chart.png)

## What it does

- Ranks any entity by any base measure with a **single level-aware measure** — the same measure works at every level of a matrix, so ranking never goes blank when you expand a category.
- Computes the rank held in a **comparison period** (previous year by default) and the positions gained or lost.
- Renders movement as an arrow badge (▲ 4 / ▼ 1 / – / New) with **green / red / grey conditional formatting**.
- Plots a **bump chart** with an inverted value axis so rank 1 sits at the top.
- Adds a **dynamic Top N slider** (what-if parameter) that limits both visuals without breaking the trend lines.
- Optionally adds a **Rank Level field parameter** so report users can swap, add or remove hierarchy levels at runtime.

## Prerequisites

- PBIP project (TMDL + PBIR).
- Marked date table with a `Date` column and a period column (`Year`/`Quarter`/`Month`).
- At least two periods of data.
- A base measure to rank by, and a measures home table (`_Measures`).
- A target page with ~1480×420 of free space plus a right-hand slicer rail.
- Desktop that supports field parameters and numeric what-if parameters.

## Artifacts created

| Artifact | Type | Notes |
|---|---|---|
| `<TOPN_TABLE>` | Calculated table | `GENERATESERIES` what-if + `SELECTEDVALUE` measure |
| `<LEVEL_TABLE>` | Field-parameter table | **Only when more than one level is chosen** |
| Rank measure | Measure | Level-aware `SWITCH` + `ISINSCOPE` + `RANKX(ALLSELECTED(...))` |
| Prior-period rank | Measure | `CALCULATE(rank, SAMEPERIODLASTYEAR(...))` |
| Rank change + label | Measures | Signed delta and the `UNICHAR` arrow badge |
| Rank change colour | Measure | Hex string bound to the matrix font colour |
| Top N filter measures | Measures | One for the matrix, one (date-stable) for the trend chart |
| Rank matrix | `pivotTable` visual | Hierarchy rows, conditional formatting, Top N filter |
| Bump chart | `lineChart` visual | Inverted axis, fixed lowest-level legend |
| Top N / period / level slicers | `slicer` visuals | Level slicer only when the parameter table exists |
| Page interaction | `page.json` | Period slicer → bump chart = `NoFilter` |

All measures ship with `///` TMDL descriptions.

## Setup questions

1. Which entity is being ranked? (lowest level + bump-chart legend)
2. Which measure drives the ranking?
3. Which levels should the matrix be able to rank? (**one** → bind the column directly; **many** → build the field parameter)
4. What is the comparison period?
5. Matrix, bump chart, or both?
6. Top N limit — dynamic slider (min/max/step/default), fixed, or none?
7. Which page and where?
8. Titles and subtitles?

## File map

See `SKILL.md` → *File map*. Summary order: what-if table → level parameter table → `model.tmdl` refs → `SWITCH` branches → measures → matrix → bump chart → slicers → page interactions → reflow existing visuals.

## Limitations

- The "latest period" slicer default is a **static literal**; PBIR has no auto-select. Re-run the skill or edit the literal when the data rolls forward.
- The bump chart legend is intentionally fixed to the lowest level. Binding a field parameter to a Legend/Series bucket resolves to the *coarsest* selected level and plots the wrong grain.
- The `SWITCH` branch order must mirror the field parameter's sort order in reverse (finest → coarsest). Reordering the parameter tuples without remapping the branches silently ranks at the wrong level.
- With a single period of data, the prior rank and every badge read `New`.
- Very high-cardinality levels make `RANKX` expensive; keep Top N on for large models.
