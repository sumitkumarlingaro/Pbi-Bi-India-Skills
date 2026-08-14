# parent-child-hierarchies

Drillable ragged org-chart / parent-child hierarchy for Power BI PBIP projects, built on the SQLBI Parent-Child DAX pattern (PATH / PATHITEM / PATHLENGTH + ISINSCOPE depth measures).

![Design target](chart.png)

## What it does

- Turns any self-referencing table (EmployeeKey/ManagerKey, OrgKey/ParentOrgKey, account/parent account) into a flat Level1..LevelN hierarchy with a TMDL `hierarchy` object.
- Adds rollup measures (`<KPI> P-C`) that aggregate values up the tree and **hide the blank padded rows** naturalized hierarchies create below each branch's real depth.
- Creates a styled stepped matrix (white rounded card, navy headers, expand/collapse per level) with one value column per selected KPI.
- Mode B: if the model has no parent-child table, generates a sample constructor org table and relates it to your fact.

## Prerequisites

- PBIP project (PBIR report + TMDL semantic model).
- A parent-child table + related fact table (Mode A), or willingness to add a sample dim (Mode B).
- Aggregatable KPI measures or fact columns.

## Setup questions asked (Step 0)

1. Hierarchy table + child/parent key columns (scanned candidates offered)
2. Node display-name column
3. KPI(s) to roll up (multi-select; measures or fact columns)
4. Level count (real max depth computed from data, offered as recommendation)
5. Target page
6. Measures home (existing table / create `_Measures`)
7. Title/subtitle text

## Artifacts created

| Artifact | Where |
|---|---|
| Path/Depth/Level1..N hidden calc columns + `hierarchy` | hierarchy table `.tmdl` |
| Base KPI measures (if missing), hidden Row/Browse depth, `<KPI> P-C` per KPI | measures table |
| `_Measures` table | created if none exists |
| fact→hierarchy relationship | `relationships.tmdl` (skipped if present) |
| Stepped hierarchy matrix (pivotTable) | chosen page |

## Templates

`templates\hierarchy-columns.tmdl`, `hierarchy-measures.tmdl`, `measures-table.tmdl`, `dim-hierarchy-standalone.tmdl`, `relationship.tmdl-snippet`, `hierarchy-matrix-visual.json` — fully tokenized; see SKILL.md for the token table and apply order.

## Reference

`reference\` contains the SQLBI Parent-Child Hierarchies sample .pbix (read-only, from daxpatterns.com).

## Verified on

- Nova Retail August 2026 Challenge (sample 4-level org, name-join relationship)
- Org_Hierarchy_and_Sales (real 132-employee, 5-level org; 3 KPIs: Sales, Quantity, Order Count)

## Limitations

- Level count is fixed at build time — re-run the skill if the org grows deeper than `<LEVEL_COUNT>`.
- One hierarchy per run; unary operators / chart-of-accounts sign logic not included (see SQLBI pattern for that variant).
