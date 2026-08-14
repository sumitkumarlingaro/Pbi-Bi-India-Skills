# Pareto ABC Chart

Creates a Pareto / ABC analysis chart in a PBIR report: a line-clustered-column combo with a cumulative-percent line over full-height A, B, and C background bands. It uses visual calculations, not new model measures.

## Design target
![Design target](chart.png)
The skill reproduces this layout - view the image before building.

## What it does

This skill adds a Desktop-verified Pareto visual that ranks an entity by an existing base measure and shows cumulative contribution by ABC class.

- Builds a line-clustered-column combo chart.
- Uses `RUNNINGSUM`, `COLLAPSEALL`, and `NEXT` as `NativeVisualCalculation` projections.
- Draws contiguous A/B/C bands using overlapping column series.
- Shows the cumulative-percent line with small markers.
- Shows A, B, and C tags at band boundaries.
- Optionally creates a `Dim_<name>` table from a fact-table column if the dimension is missing.

## When to use it

- You need to identify the top entities contributing most of a measure.
- You want ABC analysis for products, warehouses, customers, categories, or similar entities.
- You already have a base measure and need the Pareto logic contained in the visual.
- You want another Pareto visual with different `<DIM_TABLE>` and `<ENTITY_COLUMN>` values.

## Prerequisites

- PBIP project with PBIR format and report JSON schema 2.11.0.
- Existing base measure to rank by, such as `Total Demand`, in the measure table.
- Dimension table with the entity column to rank, such as `Dim_Product`[Product].
- If only a fact table exists, create the dimension first from `templates\dim-table-distinct.tmdl`.
- Power BI Desktop supporting visual calculations, Feb 2024+ or current GA versions.
- Power BI Desktop closed, or the user has saved first, because Desktop can overwrite file edits from memory.

## What it creates

| Artifact | Type | Purpose |
|---|---|---|
| `Dim_<name>` | Calculated table | Optional dimension created from `DISTINCT('<FACT_TABLE>'[<ENTITY_COLUMN>])` when missing. |
| `ref table` entry | Model metadata | Adds the optional dimension table to `model.tmdl`. |
| `<VISUAL_ID>` | Visual folder | Fresh 20-hex visual container for the Pareto chart. |
| `pareto-combo-chart.json` output | Visual JSON | Adds the line-clustered-column combo chart to the selected page. |
| `Percent of grand total` | Visual calculation | Hidden percent-of-total calculation. |
| `Running sum` | Visual calculation | Visible cumulative-percent line. |
| `GroupA`, `GroupB`, `GroupC` | Visual calculations | Flat-topped background band columns. |
| `A`, `B`, `C` | Visual calculations | Boundary detectors whose labels show the ABC tags. |
| Tooltip bucket | Visual field bucket | Carries `<BASE_MEASURE>` so hover shows the actual value. |

## Setup questions

The agent asks these one at a time and never assumes answers.

1. Which base measure should be ranked, and which entity column should be used?
2. What ABC thresholds should be used, with defaults A = 0.8 and B = 0.95 cumulative?
3. Which report page, position, and size should host the visual, with default 96,83 1460×697?
4. Which band colors should be used, with defaults `#8FA67F`, `#C2D2B6`, and `#E6F3DD`?
5. What title and subtitle should be used, with defaults from the skill?

## How to use

```text
Create a Product Demand Pareto ABC chart using Total Demand by Dim_Product[Product].
Add a warehouse ABC chart with thresholds 0.8 and 0.95.
Build the Pareto visual on the current page using the default green band colors.
```

The agent confirms inputs, creates any missing dimension helper, writes the visual JSON, and validates the chart in the PBIP.

## Files in this folder

| File | Purpose |
|---|---|
| `chart.png` | Design target image. |
| `SKILL.md` | Skill instructions, token table, mechanism details, schema reference, and validation rules. |
| `templates\dim-table-distinct.tmdl` | Optional dimension-table helper template. |
| `templates\pareto-combo-chart.json` | Pareto line-clustered-column combo visual template. |

## Notes and limitations

- The skill intentionally adds no model measures beyond using the existing base measure.
- The visual calculation queryRef chain `select` through `select7` must stay in the exact template order.
- Sort by `<BASE_MEASURE>` descending is mandatory because the running sum depends on it.
- Do not add other Y-bucket series; the band effect depends on the Y axis topping out at 1.0.
- `visualContainerObjects` belongs inside `visual`, never at the visual JSON root.
- Validate that there are no leftover tokens, title and subtitle are visible, bands are contiguous, tooltips show the base measure, and the chart is sorted descending.
