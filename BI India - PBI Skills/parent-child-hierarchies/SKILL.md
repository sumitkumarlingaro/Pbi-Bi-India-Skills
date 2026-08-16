# parent-child-hierarchies

Goal: turn any parent-child (self-referencing) table — employees→managers, org units, chart of accounts — into a drillable ragged hierarchy using the SQLBI Parent-Child pattern (PATH / PATHITEM / PATHLENGTH), with KPI measures that roll values up the tree and hide the artificial blank rows that naturalized hierarchies otherwise show. Output is a styled stepped matrix (pivotTable) the user expands level by level. Verified end-to-end on TWO projects: the Nova Retail End testbed (sample 4-level org built from scratch) and a real 132-employee, 5-level org chart (Org_Hierarchy_and_Sales).

### Design Target
![Design target — reproduce this exact look](chart.png)
The output MUST visually match `chart.png` (stepped indented rows, navy bold row headers per level, white rounded card, title + subtitle, one value column per KPI, no subtotals). View this image with the view tool BEFORE building.

## Prerequisites (confirm each with the user before applying)

- PBIP project in PBIR + TMDL format.
- **Mode A (preferred)**: a table with a self-referencing key pair (child key + parent key on the same table, root's parent is blank/null) and a display-name column, e.g. `Org_Hierarchy` with `EmployeeKey`/`ManagerKey`/`EmployeeName`. A fact table related (or relatable) to it.
- **Mode B (no such table)**: skill creates a sample constructor table via `templates/dim-hierarchy-standalone.tmdl` (user supplies node list, or accepts a demo org) and relates the fact to it by name column.
- One or more base KPI measures OR aggregatable fact columns (skill can create base measures like `SUM('Fact'[SalesAmount])`).
- A measures table (`_Measures`) — can be auto-created via `templates/measures-table.tmdl`.
- A target report page for the matrix.
- SQLBI reference pbix in `reference\` (read-only) — consult if pattern details are unclear.

## Setup questions — ask the user first (Step 0)

Ask via ask_user, ONE at a time, with real candidates found by scanning the model. NEVER assume — even on re-runs.

1. **Which table holds the parent-child hierarchy, and which columns are the CHILD key and PARENT key?** Scan all tables for same-type column pairs like `XKey`/`ParentXKey`, `EmployeeKey`/`ManagerKey`. Offer detected candidates + "no such table" (→ Mode B: build sample dim, ask for node list or offer demo org).
2. **Which column is the node display name at each level?** Offer the string columns of the hierarchy table (e.g. EmployeeName, JobTitle, or a combined "Name - Title").
3. **Which KPI(s) should roll up the hierarchy?** Offer existing measures AND aggregatable fact columns (SUM numeric, DISTINCTCOUNT id-like). Multi-select — each selected KPI gets a base measure (if missing) + a `<KPI> P-C` measure and a matrix value column.
4. **How many levels?** COMPUTE the real max depth first (walk child→parent in the source data, or note it after PATHLENGTH exists) and present it as the recommended answer; allow capping lower. Never guess.
5. **Which page gets the matrix?** List real page displayNames (or offer new page / the only empty page).
6. **Where do measures live?** Offer existing measures table if found, else "create _Measures" (recommended) vs fact table.
7. Confirm title/subtitle text (offer sensible defaults).

## Tokens

| Token | Meaning | Example value |
|---|---|---|
| `<HIER_TABLE>` | parent-child table name | `Org_Hierarchy` |
| `<CHILD_KEY_COL>` | child/node key column | `EmployeeKey` |
| `<PARENT_KEY_COL>` | parent key column (blank at root) | `ManagerKey` |
| `<NAME_COL>` | node display-name column | `EmployeeName` |
| `<PATH_COL>` | PATH calc column name | `OrgPath` |
| `<DEPTH_COL>` | PATHLENGTH calc column name | `Depth` |
| `<HIERARCHY_NAME>` | TMDL hierarchy name | `Organization` |
| `<LEVEL_COUNT>` | number of levels (= max PATHLENGTH, user-confirmed) | `5` |
| `<N>` | level number, repeat blocks 1..`<LEVEL_COUNT>` | `3` |
| `<MEASURES_TABLE>` | measures home table | `_Measures` |
| `<BASE_MEASURE_K>` | k-th base KPI measure name | `Total Sales` |
| `<BASE_MEASURE_DAX_K>` | its DAX (if creating) | `SUM('Employee_Sales'[SalesAmount])` |
| `<BASE_MEASURE_DESC_K>` | its `///` TMDL description (mandatory) | `Total sales amount: SUM of Employee_Sales[SalesAmount].` |
| `<PC_MEASURE_K>` | k-th rollup measure name | `Total Sales P-C` |
| `<ROW_DEPTH_MEASURE>` | hidden MAX-depth measure | `Org Row Depth` |
| `<BROWSE_DEPTH_MEASURE>` | hidden ISINSCOPE-sum measure | `Org Browse Depth` |
| `<FACT_TABLE>` / `<FACT_JOIN_COL>` / `<HIER_JOIN_COL>` | relationship endpoints | `Employee_Sales` / `EmployeeKey` / `EmployeeKey` |
| `<REL_NAME>` | relationship name (fresh GUID) | `a1b2c3d4-...` |
| `<VISUAL_ID>` | matrix visual name (fresh 20-char lowercase hex) | `25c4bf05cfa576b36ecd` |
| `<POS_X>` `<POS_Y>` `<WIDTH>` `<HEIGHT>` | matrix geometry | `96.0` `90.0` `1400.0` `900.0` |
| `<TITLE_TEXT>` / `<SUBTITLE_TEXT>` | card texts | `Organization Hierarchy` / `Sales rolled up the org chart - expand rows to drill` |
| `<ROOT_NODE_NAME>` `<NODE_KEY>` `<NODE_PARENT_KEY>` `<NODE_NAME>` | Mode B constructor tuples | `Nova Retail HQ` / `8` / `4` / `Cedar Park` |
| `<LT_nn>` / `<LT_1N>` `<LT_2N>` `<LT_3K>` `<LT_4K>` | lineageTags — fresh GUID each | `92f8fcd3-...` |
| `<PBI_ID>` | partition annotation — fresh 32-char hex | `ebeb20e5...` |

## How the mechanism works (do not simplify)

SQLBI Parent-Child pattern (see `reference\` pbix and daxpatterns.com/parent-child-hierarchies):

- `<PATH_COL> = PATH(child, parent)` materializes the full ancestor chain per row as a pipe-delimited string (`"1|2|3|9"`). This is the ONLY place the self-reference is resolved; everything else reads the path.
- `Level<N> = LOOKUPVALUE(name, childkey, PATHITEM(path, N, INTEGER))` denormalizes the ragged tree into N flat columns — Power BI hierarchies require flat columns. `INTEGER` in PATHITEM is load-bearing: keys are numeric, and LOOKUPVALUE type-mismatches otherwise. Below a node's own depth, LevelN is BLANK — that's what creates ragged branches.
- `<DEPTH_COL> = PATHLENGTH(path)` = how deep THIS row's leaf sits.
- `<ROW_DEPTH_MEASURE> = MAX(Depth)` = deepest real node in the current filter context.
- `<BROWSE_DEPTH_MEASURE>` = sum of `ISINSCOPE(LevelN)` — counts how deep the USER has drilled. ISINSCOPE (not HASONEVALUE) so slicers/filters on those columns don't fake a drill. It MUST include every LevelN, or lower levels become invisible.
- `<PC_MEASURE_K> = IF(browse <= row, base)` — when the user drills BELOW the deepest real node of a branch, the naturalized hierarchy invents blank descendants; browse-depth exceeds row-depth exactly there, so the measure returns BLANK and the matrix (which hides fully-blank rows) suppresses them. This IF looks removable — it is not; without it every branch pads to the full level count with duplicated leaf rows.
- All LevelN/path/depth columns and the two depth measures are `isHidden`: users touch only the hierarchy and the P-C measures.
- Matrix uses `HierarchyLevel` projections (the TMDL hierarchy), NOT raw columns — this gives the +/- expand buttons; `stepped: true` keeps one indenting column.

## Schema reference (verified)

Verified against TWO Desktop-saved projects: `Org_Hierarchy_and_Sales` (real data) and the Nova Retail End testbed. Plus global rules:

- `visualContainerObjects` lives INSIDE the `visual` object, never at file root.
- Title/subTitle use `fontSize`, NEVER `textSize` (Desktop rejects textSize there); both need `show: true` AND non-empty `text`.
- Matrix HierarchyLevel projection shape (exact): `{"field":{"HierarchyLevel":{"Expression":{"Hierarchy":{"Expression":{"SourceRef":{"Entity":"<HIER_TABLE>"}},"Hierarchy":"<HIERARCHY_NAME>"}},"Level":"Level<N>"}},"queryRef":"<HIER_TABLE>.<HIERARCHY_NAME>.Level<N>","nativeQueryRef":"Level<N>"}` — first level also gets `"active": true`.
- TMDL hierarchy block: `hierarchy <Name>` → `lineageTag` → repeated `level LevelN` each with own `lineageTag` + `column: LevelN`.
- TMDL calc columns: `column Name = <expr>` (multi-line DAX indented with 3 tabs), then `dataType`, `isDataTypeInferred`, `lineageTag`, `summarizeBy` — NO sourceColumn.
- Constructor-table columns (Mode B): `isNameInferred` + `sourceColumn: [ValueN]`, no dataType; SELECTCOLUMNS over tuple constructor (NOT DATATABLE) so BLANK() parent works.
- `ref table` lines in model.tmdl go BEFORE `ref cultureInfo`.
- Measure-driven fill dataPoint selector rule and calc-table `sourceColumn` rule as per SKILLCREATION.md §6.

## File map (apply in this order)

1. `templates/dim-hierarchy-standalone.tmdl` → `definition\tables\<HIER_TABLE>.tmdl` — **Mode B only**: CREATE constructor table; add `ref table` in model.tmdl. Skip in Mode A.
2. `templates/hierarchy-columns.tmdl` → APPEND into `definition\tables\<HIER_TABLE>.tmdl` BEFORE its `partition` line (path + depth + Level1..N calc columns + hierarchy block). Repeat Level blocks to `<LEVEL_COUNT>`.
3. `templates/measures-table.tmdl` → `definition\tables\<MEASURES_TABLE>.tmdl` — only if no measures table exists: CREATE with the base KPI measures; add `ref table <MEASURES_TABLE>` in model.tmdl BEFORE `ref cultureInfo`.
4. `templates/hierarchy-measures.tmdl` → APPEND into the measures table (before `column Value` if it has one): row-depth, browse-depth, one P-C measure per KPI. Browse-depth must list ALL levels.
5. `templates/relationship.tmdl-snippet` → APPEND into `definition\relationships.tmdl` — ONLY if fact↔hierarchy relationship doesn't already exist (check first; Desktop may have auto-detected it).
6. `templates/hierarchy-matrix-visual.json` → CREATE `definition\pages\<PAGE_ID>\visuals\<VISUAL_ID>\visual.json`. Include exactly one Values projection per selected KPI (template shows three; delete/extend `<PC_MEASURE_K>` entries to match).

## Composition notes

- Canvas 1920×1080; on themed reports use content origin x=96 y=90 (nav rail 72px + gutter); default matrix 1400×900 — shrink height if sharing the page.
- White card: background #FFFFFF, border #E0E5EC radius 15, dropShadow navy 85% transparency BottomRight.
- Row headers navy `#1F3A5F` 11pt stepped (indent 20px); values `#5C7185` 10pt; horizontal gridlines `#EDF1F6` only; row/column subtotals OFF (totals duplicate the root row in a rollup matrix).
- Title 16pt Segoe UI Semibold navy; subtitle 11pt `#5C7185` — tell users to "expand rows to drill".
- One value column per KPI; order = user's KPI selection order.
- Plays well with slicers: ISINSCOPE-based browse depth is slicer-safe; cross-filtering the fact simply re-rolls the tree.

## Validation

- `json.load` the visual.json; TMDL files re-read cleanly.
- Model refs: hierarchy + measures tables listed before `ref cultureInfo`; no duplicate relationship.
- Open in Desktop: no schema errors; hierarchy shows +/- expanders at every non-leaf node.
- Drill all levels: each branch stops at its real depth (no blank padded rows below leaves); values at every node equal the sum of the visible children beneath it; root row equals grand total.
- Rows with no fact data show blank (not zero) and collapse away when the P-C measure is blank.
- Edge cases: single-node branches at low depth (ragged) render without phantom children; matrix with multiple KPIs keeps all columns aligned.
- User verifies in Desktop and screenshots the result as `chart.png`.

## Universal model conventions (apply in EVERY skill)

- **DAX table names ALWAYS in single quotes**: `'Dataset'[Product]`, `DISTINCT('Dataset'[Product])` — never unquoted, even for single-word names.
- **Table naming**: dimension tables = `Dim_<Name>` (e.g. `Dim_Product`), fact tables = `Fact_<Name>`. Never `<Name>_Dim` or unprefixed.
- TMDL calc tables from `DISTINCT('T'[Col])`: column def needs `isNameInferred` + `sourceColumn: T[Col]` (qualified, unquoted in sourceColumn metadata only), no `dataType` line — else "invalid column ID" on load.
- Measure names ASCII-only (use `UNICHAR()` for arrows); color measures return hex literals only; `Measures` is reserved — use `_Measures`.
- **Every measure the skill creates MUST carry a TMDL description** (`/// text` line directly above the `measure` declaration): one or two plain-English sentences covering what it returns, key behavior (e.g. reset/filter semantics), and the pattern source. Users may never run the measure-description skill, so descriptions must ship with the skill itself.
- Period-over-period logic uses continuous Index columns (Month Index = Y*12+M, Quarter Index = Y*4+Q, Week Index = QUOTIENT(INT(date)-INT(DATE(2000,1,3)),7)) — never `Sort - 1` arithmetic (breaks at period boundaries).
