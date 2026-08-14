# pareto-abc-chart

Interactive Pareto / ABC classification chart built on the SQLBI **ABC classification DAX pattern** (dynamic variant) — no visual calculations, all model DAX, fully parameterized by two slicers.

![Design target](chart.png)

## What it does

- **Pareto combo chart**: cumulative-% line rising over three contiguous full-height A/B/C bands, small A/B/C tags at each band boundary, sorted by the base measure.
- **Threshold Scheme slicer**: disconnected scheme table (e.g. `A 50 | B 30 | C 20`, `A 70 | B 20 | C 10`, `A 80 | B 15 | C 5`) — band cuts and classes follow the selection via SELECTEDVALUE.
- **Classify by slicer**: column field parameter (Product / Warehouse / Category / …) — the whole chart re-bases on the chosen dimension.
- Classes recompute **dynamically within the current report selection** (ALLSELECTED) — cross-filtering re-ranks live.
- Reusable `ABC Class` measure for tooltips or any other visual.

## Prerequisites

- PBIP project (PBIR 2.11.0 report + TMDL model).
- A base measure to rank by (e.g. Total Demand) in `_Measures`.
- Dimension columns to offer in the field parameter (dim helper template included).

## Setup questions asked (Step 0)

1. Base measure to rank by (scanned candidates)
2. Dimensions for the "Classify by" field parameter (multi-select) + default
3. Threshold schemes for the scheme slicer + default
4. Page and position/size
5. Band colors
6. Title / subtitle

## Artifacts created

| Artifact | Where |
|---|---|
| `ABC Classes` scheme table (disconnected) | new `.tmdl` |
| `ABC Dimension` field parameter | new `.tmdl` |
| 10 measures: A/B cuts, Cumulative %, Class, 3 bands, 3 boundary tags | `_Measures` |
| Scheme + dimension dropdown slicers (white cards) | chosen page |
| Pareto combo chart (fieldParameters-driven axis) | chosen page |

## Templates

`abc-classes-table.tmdl`, `abc-dimension-fieldparam.tmdl`, `abc-measures.tmdl`, `dim-table-distinct.tmdl`, `scheme-slicer.json`, `dimension-slicer.json`, `pareto-combo-chart.json` — fully tokenized; see SKILL.md for the token table and apply order.

## Reference

`reference\` contains the four SQLBI ABC sample .pbix files (static / snapshot / dynamic / compute-class, read-only, from daxpatterns.com).

## Verified on

Nova Retail August 2026 Challenge (End project) — Warehouse & Region page: 3 schemes × 3 dimensions (Product / Warehouse / Category), Desktop round-trip confirmed.

## Limitations

- Dynamic pattern is O(entities²) per SWITCH branch — fine to a few thousand entities; beyond ~10k use the static/snapshot variants (reference pbix).
- Adding a dimension later requires extending BOTH the field-parameter tuples and the SWITCH branches in 4 measures.
