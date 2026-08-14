# new-returning-lost-customers

Implements the DAX Patterns "New and Returning Customers" pattern
(https://www.daxpatterns.com/new-and-returning-customers/) in any Power BI model. It classifies
every customer, in whatever time period the report is sliced to, into one of five lifecycle
events — **New**, **Lost**, **Returning**, **Temporarily lost**, **Recovered** — using two
calculated columns on the main transaction table, four calculated tables (`CustomerEvents`,
`CustomerEventsSingleTable`, a Temporarily-Lost-Dates staging table and a Recovered-Dates staging
table), and a full set of counting/sales measures. The pattern is table-naming agnostic: it works
on whichever table holds one row per sale/transaction, no matter what it's called (it does not
need to be named "Fact_..." or "Sales") — the skill scans the model for a customer key column, an
order-date column, a Customer dimension and a calendar table first and asks the user to confirm
or fills the gaps.

### Design Target
![Design target — reproduce this exact look](chart.png)
The output MUST visually match `chart.png`: a matrix by Calendar Year/Month showing, side by
side, `# Customers`, `# New Customers`, `# Lost Customers`, `# Returning Customers`,
`# Recovered Customers` and `# Temporarily Lost Customers` — the same shape as the "Sample New
and Returning" / "Sample Recovered" pages of the DAX Patterns reference PBIX. View this image
with the view tool BEFORE building. `chart.png` is supplied by the user after they verify the
matrix in Desktop (see Validation) — until then, build strictly from this SKILL.md and the
reference measure logic below.

## Prerequisites (confirm each with the user before applying)

- PBIP project in **PBIR + TMDL** format (`<Report>.SemanticModel/definition/tables/*.tmdl`,
  `<Report>.Report/definition/pages/...`).
- A **main analysis table** with one row per sale/transaction/order, holding a customer key
  column and an order-date column — whatever it's called (`Sales`, `Orders`, `Transactions`, a
  plain business name, etc.). **Required — cannot be auto-created.**
- A **Customer dimension** related to that table on the customer key. If it doesn't exist, the
  skill builds a minimal one (`templates/customer-dimension-if-missing.tmdl`) as
  `DISTINCT('<FACT_TABLE>'[<CUSTOMER_KEY_COLUMN>])` plus the matching relationship — say so to the
  user and get confirmation before creating it.
- A **calendar/date table** related to that table on the order-date column. If it doesn't
  exist, the skill builds a standard one (`templates/calendar-table-if-missing.tmdl` —
  `CALENDARAUTO()` + Year/Month columns). **Only build this if Step 0 confirms no calendar table
  is present — never create a second one if a date table already exists,** even a minimal one.
- A measures home table to receive the new measures (can be the main analysis table itself,
  matching the DAX Patterns reference model, or a dedicated `_Measures` table if the model already
  uses one).
- Power BI Desktop recent enough to open TMDL/PBIR projects.

## Setup questions — ask the user first (Step 0)

Ask one at a time with `ask_user`. Scan the model (tables, columns, relationships) before asking so
choices are real candidates, not guesses.

1. **Which is the main table this analysis should run on — the one with one row per
   sale/transaction/order?** Don't assume it's named "Fact_..." or "Sales" — scan the model for
   candidate tables (largest row count, numeric quantity/price columns, a date column, a customer
   key column) and present the real candidates found, even if none of them look like a
   conventionally-named fact table. Let the user pick regardless of naming. → `<FACT_TABLE>`
   (internal token only — never require the table to actually be renamed or prefixed).
2. **Which column in `<FACT_TABLE>` is the customer key?** First check whether a Customer
   dimension already exists in the model and inspect its key column/relationship to the fact
   table; present that column as the recommended default, but always let the user confirm or pick
   a different fact-table column. → `<CUSTOMER_KEY_COLUMN>`. This is the single value that gets
   substituted across every DAX expression in the pattern — there is no per-measure customer-key
   variation.
3. **Which column in `<FACT_TABLE>` is the order/transaction date?** Ask once and confirm — most
   models expose it directly on the fact table (e.g. `Order Date`). → `<ORDER_DATE_COLUMN>`.
4. **Does a Customer dimension table already exist related to `<FACT_TABLE>` on the customer key?**
   - Yes → capture `<CUSTOMER_TABLE>` and `<CUSTOMER_KEY_COLUMN_DIM>` (its key column name; often
     identical to `<CUSTOMER_KEY_COLUMN>` but confirm — it can differ, e.g. `Customer Code`).
   - No → confirm with the user that the skill should build a minimal Customer dimension from
     `DISTINCT('<FACT_TABLE>'[<CUSTOMER_KEY_COLUMN>])` (`customer-dimension-if-missing.tmdl`) and
     add the fact→dimension relationship.
5. **Does a calendar/date table already exist related to `<FACT_TABLE>` on `<ORDER_DATE_COLUMN>`?**
   - Yes → capture `<CALENDAR_TABLE>` and `<CALENDAR_DATE_COLUMN>`.
   - No → confirm with the user that the skill should build a standard calendar table
     (`calendar-table-if-missing.tmdl`, `<CALENDAR_DATE_COLUMN>` = `Date`) and add the
     fact→calendar relationship. **Do not build one if a calendar table is already present in the
     model — even a partial one.**
6. **Which table should host the new measures?** Default: `<FACT_TABLE>` itself (matches the
   reference model). Offer a dedicated measures table if the model already uses one. →
   `<MEASURES_TABLE>`.
7. **Which existing measure totals sales amount?** If none exists, offer to create
   `<BASE_SALES_MEASURE>` as `SUMX('<FACT_TABLE>', '<FACT_TABLE>'[Quantity] * '<FACT_TABLE>'[Net Price])`
   (adjust column names to the model) or ask which quantity/price columns to multiply.
8. **How many months of inactivity define "lost"?** Default `2` (the DAX Patterns default — a
   customer with no purchase for 2 months after their last transaction is considered lost). →
   `<LOST_MONTHS_OFFSET>`.
9. **Include the optional convenience measures?** (tooltip "Show Date ..." helpers and the
   trailing-12-month "Sales Lost Customers" reactivation-exclusion measure) — yes/no. →
   whether `templates/optional-measures.tmdl` is applied.
10. **Table/measure names** — offer the DAX Patterns reference names as defaults and let the user
    rename: `CustomerEvents`, `CustomerEventsSingleTable`, `Temporarily Lost Dates`,
    `Recovered Dates`. → `<CUSTOMER_EVENTS_TABLE>`, `<CUSTOMER_EVENTS_SINGLE_TABLE>`,
    `<TEMP_LOST_DATES_TABLE>`, `<RECOVERED_DATES_TABLE>`.

## Tokens

| Token | Meaning | Example value |
|---|---|---|
| `<TABLES_FOLDER>` | Path to the semantic model tables folder | `MyReport.SemanticModel/definition/tables` |
| `<MODEL_FILE>` | Path to `model.tmdl` | `MyReport.SemanticModel/definition/model.tmdl` |
| `<RELATIONSHIPS_FILE>` | Path to `relationships.tmdl` | `MyReport.SemanticModel/definition/relationships.tmdl` |
| `<PAGE_FOLDER>` | Path to the target report page folder | `MyReport.Report/definition/pages/ReportSection1` |
| `<FACT_TABLE>` | Sales/transaction fact table | `Sales` |
| `<CUSTOMER_KEY_COLUMN>` | Customer key column on `<FACT_TABLE>` | `CustomerKey` |
| `<ORDER_DATE_COLUMN>` | Order/transaction date column on `<FACT_TABLE>` | `Order Date` |
| `<CUSTOMER_TABLE>` | Customer dimension table | `Customer` |
| `<CUSTOMER_KEY_COLUMN_DIM>` | Key column on `<CUSTOMER_TABLE>` | `CustomerKey` |
| `<CALENDAR_TABLE>` | Calendar/date table | `Date` |
| `<CALENDAR_DATE_COLUMN>` | Date column on `<CALENDAR_TABLE>` | `Date` |
| `<CALENDAR_YEAR_COLUMN>` | Year column on `<CALENDAR_TABLE>` (matrix rows) | `Calendar Year` |
| `<CALENDAR_MONTH_COLUMN>` | Month column on `<CALENDAR_TABLE>` (matrix rows) | `Month` |
| `<MEASURES_TABLE>` | Table hosting the new measures | `Sales` |
| `<DISPLAY_FOLDER>` | Display folder for the new measures | `New and Returning Customers` |
| `<LOST_MONTHS_OFFSET>` | Months of inactivity that define "lost" | `2` |
| `<ROLLING_MONTHS>` | Rolling window for the optional 12M lost-sales measure | `12` |
| `<CUSTOMER_EVENTS_TABLE>` | Modular multi-event calculated table | `CustomerEvents` |
| `<CUSTOMER_EVENTS_SINGLE_TABLE>` | Self-contained (no dependency on the two staging tables) calculated table | `CustomerEventsSingleTable` |
| `<TEMP_LOST_DATES_TABLE>` | Staging calculated table for temporarily-lost events | `Temporarily Lost Dates` |
| `<RECOVERED_DATES_TABLE>` | Staging calculated table for recovered events | `Recovered Dates` |
| `<BASE_SALES_MEASURE>` | Total sales amount measure | `Sales Amount` |
| `<COUNT_CUSTOMERS_MEASURE>` | Distinct customers in context | `# Customers` |
| `<DATE_NEW_MEASURE>` | First-purchase date measure | `Date New Customer` |
| `<DATE_LOST_MEASURE>` | Lost-cutoff date measure | `Date Lost Customer` |
| `<DATE_TEMP_LOST_MEASURE>` | Temporarily-lost cutoff date measure (row context) | `Date Temporary Lost Customer` |
| `<COUNT_NEW_MEASURE>` | Count of "New" event rows | `# New Customers` |
| `<COUNT_LOST_MEASURE>` | Count of "Lost" event rows | `# Lost Customers` |
| `<COUNT_RETURNING_MEASURE>` | Count of returning customers | `# Returning Customers` |
| `<COUNT_RECOVERED_MEASURE>` | Distinct count of "Recovered" customers | `# Recovered Customers` |
| `<COUNT_TEMP_LOST_MEASURE>` | Distinct count of "Temporarily lost" customers | `# Temporarily Lost Customers` |
| `<SALES_NEW_MEASURE>` | Sales from new customers | `Sales New Customers` |
| `<SALES_RETURNING_MEASURE>` | Sales from returning customers | `Sales Returning Customers` |
| `<SALES_RECOVERED_MEASURE>` | Sales from recovered customers | `Sales Recovered Customers` |
| `<SHOW_WINDOW_MEASURE>` | Optional: blank-suppression helper for the valid data window | `Show Month` |
| `<SHOW_DATE_LOST_MEASURE>` | Optional: tooltip helper for `<DATE_LOST_MEASURE>` | `Show Date Lost` |
| `<SHOW_DATE_NEW_MEASURE>` | Optional: tooltip helper for `<DATE_NEW_MEASURE>` | `Show Date New` |
| `<SHOW_DATE_TEMP_LOST_MEASURE>` | Optional: tooltip helper for `<DATE_TEMP_LOST_MEASURE>` | `Show Temporary Lost` |
| `<SALES_LOST_ROLLING_MEASURE>` | Optional: trailing `<ROLLING_MONTHS>`-month sales from lost customers | `Sales Lost Customers (12M)` |
| `<MATRIX_VISUAL_ID>` | Unique 20-char lowercase hex id for the matrix visual | `4d558f2487706158d633` |
| `<CUSTOMER_NAME_COLUMN>` | Customer name column on `<CUSTOMER_TABLE>` (optional slicer) | `Customer Name` |
| `<CALENDAR_MONTH_NAME_COLUMN>` | Month name column on `<CALENDAR_TABLE>` (optional slicer, distinct from the numeric `<CALENDAR_MONTH_COLUMN>` used for matrix sort order) | `Month Name` |
| `<CUSTOMER_SLICER_VISUAL_ID>` | Unique 20-char lowercase hex id for the Customer Name slicer visual | `a1e2c3d4b5f607182930` |
| `<YEAR_SLICER_VISUAL_ID>` | Unique 20-char lowercase hex id for the Year slicer visual | `b2f3d4e5c6071829304a` |
| `<MONTH_SLICER_VISUAL_ID>` | Unique 20-char lowercase hex id for the Month Name slicer visual | `c3041e5f6d182930415b` |
| `<LT_01>..<LT_26>` | Fresh lineageTag GUID per new column/table (generate one per placeholder, never reuse) | `a1b2c3d4-...` |
| `<REL_EVENTS_CUSTOMER>`, `<REL_EVENTS_DATE>`, `<REL_EVENTS_SINGLE_CUSTOMER>`, `<REL_EVENTS_SINGLE_DATE>`, `<REL_FACT_DATE>`, `<REL_FACT_CUSTOMER>` | Fresh relationship GUIDs | `9f1c2e3a-...` |

## How the mechanism works (do not simplify)

- **Two calculated columns on the fact table** carry a customer's future churn/recovery dates
  forward onto every one of their transaction rows so table-level DAX can read them without
  re-scanning the fact table per row:
  - `TemporarilyLostDate` — for each transaction row, looks `<LOST_MONTHS_OFFSET>` months past the
    customer's row-context last purchase and checks (`ISEMPTY`/`CALCULATETABLE`) whether that
    customer made **no** purchase between the current row's date and that cutoff. If none exists,
    the current row's cutoff date IS the date the customer becomes temporarily lost.
  - `RecoveredDate` — only when `TemporarilyLostDate` is non-blank, finds the customer's next
    purchase strictly after that date (`DATESBETWEEN` from `TemporarilyLostDate+1` onward).
  - These two columns look redundant with the measures of the same shape (`Date Temporary Lost
    Customer`) but they are NOT: the measure version evaluates in whatever filter context the
    visual sets (a whole period), while the calculated columns evaluate **per transaction row**
    (`ALLEXCEPT` pinned to `Order Date`/`CustomerKey`) so the temporarily-lost/recovered staging
    tables can be built with a simple `SUMMARIZE`. Do not try to replace the calculated columns
    with the measure — the grain is different and the staging tables would break.
- **Two staging calculated tables** (`<TEMP_LOST_DATES_TABLE>`, `<RECOVERED_DATES_TABLE>`) turn the
  non-blank values of those two calculated columns into one row per customer per event
  (`SUMMARIZE` + `NOT ISBLANK`), each row tagged `"Event"` = `"Temporarily lost"` / `"Recovered"`.
- **`<CUSTOMER_EVENTS_TABLE>`** unions four row sets — every customer's `New` event (their
  `<DATE_NEW_MEASURE>`), every customer's `Lost` event (their `<DATE_LOST_MEASURE>`), and the two
  staging tables — into one long "one row per customer per lifecycle event" table. It is the
  single table every counting measure (`# New/Lost/Recovered/Temporarily Lost Customers`) filters
  by `Event`.
- **`<CUSTOMER_EVENTS_SINGLE_TABLE>`** is a self-contained alternative that recomputes the
  temporarily-lost/recovered row sets INLINE instead of unioning the two staging tables — useful
  when a leaner model (fewer visible tables) is preferred. Build BOTH tables; they are independent
  and interchangeable in any visual — the staging tables are only a dependency of
  `<CUSTOMER_EVENTS_TABLE>`, not of `<CUSTOMER_EVENTS_SINGLE_TABLE>`.
- **`CROSSFILTER(..., BOTH)`** inside `<SALES_NEW_MEASURE>` / `<SALES_RECOVERED_MEASURE>` is
  load-bearing: `<CUSTOMER_EVENTS_TABLE>` → `<CUSTOMER_TABLE>` is a normal many-to-one
  relationship (filters flow from events to customer), but these two sales measures need the
  reverse direction too (filtering `<CUSTOMER_TABLE>` by name/attribute must still narrow which
  event rows count) — removing `BOTH` silently breaks slicing sales by customer attributes.
- **`# Returning Customers`** is deliberately NOT `COUNTROWS` of an "Returning" event row (there is
  no such event) — it is `(distinct customers active in the whole current context) − (new
  customers)`, computed with `ALLEXCEPT('<FACT_TABLE>', '<CALENDAR_TABLE>', '<CUSTOMER_TABLE>')` so
  every OTHER filter (product, store, promotion, ...) still applies while date/customer context is
  preserved from the caller.
- **`<LOST_MONTHS_OFFSET>`** appears in three independent places (`<DATE_LOST_MEASURE>`,
  `<DATE_TEMP_LOST_MEASURE>`, and the calculated columns) — it must be the SAME value everywhere,
  or a customer's fact-table-level "temporarily lost" cutoff will disagree with the
  measure-context "lost" cutoff and events will double-count or vanish at period boundaries.

## Schema reference (verified)

Serialization rules verified against the DAX Patterns reference project supplied by the user
(`18 04 - SNAPSHOT ABSOLUTE - New and Returning customers (Full).pbip`, TMSL/`model.bim` format,
translated to TMDL here since every other skill in this repo targets PBIP+TMDL):

- Calculated table columns need `isNameInferred` + `sourceColumn: Table[Col]` (qualified table name
  UNQUALIFIED with quotes in `sourceColumn`, e.g. `Sales[CustomerKey]` not `'Sales'[CustomerKey]`)
  and no `dataType` line — matches the universal convention below.
- Calculated columns on a physical table (`TemporarilyLostDate`, `RecoveredDate`) DO declare
  `dataType` explicitly and attach the DAX expression directly to the `column` line with
  `column Name = ```...``` ` (triple-backtick block right after `=`), NOT as a separate
  `expression = ...` property — TMDL has no `expression` keyword for columns and Desktop will
  fail to load with `UnknownKeyword: 'expression' is neither a property nor an object` if it's
  used. All other properties (`dataType`, `isHidden`, `formatString`, `lineageTag`, `summarizeBy`,
  `displayFolder`, `annotation ...`) go on their own indented lines AFTER the closing ``` ` of the
  expression block, exactly like a plain (non-expression) column's properties.
- `CustomerEvents`/`CustomerEventsSingleTable` relate to Customer/Calendar the same way a fact
  table would: one relationship on the key column, one on the date column, default (single-
  direction) cardinality — verified against the reference `model.bim`'s `relationships` array,
  which sets no explicit `crossFilteringBehavior` for these four relationships.
- The two staging tables (`<TEMP_LOST_DATES_TABLE>`, `<RECOVERED_DATES_TABLE>`) have NO
  relationships of their own in the reference model — they are pure staging tables consumed only
  via `UNION` inside `<CUSTOMER_EVENTS_TABLE>`. Do not create relationships from them.
- `isHidden` is set on every calculated table's columns and on the two fact-table calculated
  columns in the reference model (all of this pattern's tables/columns are technical, not meant
  for direct browsing).

## File map (apply in this order)

1. [templates/customer-dimension-if-missing.tmdl](templates/customer-dimension-if-missing.tmdl) — **CONDITIONAL**, only if Step 0 found no Customer dimension. Create `<TABLES_FOLDER>/<CUSTOMER_TABLE>.tmdl`.
2. [templates/calendar-table-if-missing.tmdl](templates/calendar-table-if-missing.tmdl) — **CONDITIONAL**, only if Step 0 found no calendar table. Create `<TABLES_FOLDER>/<CALENDAR_TABLE>.tmdl`. Set `<CALENDAR_DATE_COLUMN>` = `Date` when this file is used.
3. [templates/fact-calculated-columns.tmdl](templates/fact-calculated-columns.tmdl) — append the two calculated columns into the existing `<TABLES_FOLDER>/<FACT_TABLE>.tmdl`, indented as siblings of its existing columns, before the `partition` block.
4. [templates/temp-lost-dates-table.tmdl](templates/temp-lost-dates-table.tmdl) — create `<TABLES_FOLDER>/<TEMP_LOST_DATES_TABLE>.tmdl`.
5. [templates/recovered-dates-table.tmdl](templates/recovered-dates-table.tmdl) — create `<TABLES_FOLDER>/<RECOVERED_DATES_TABLE>.tmdl`.
6. [templates/customer-events-table.tmdl](templates/customer-events-table.tmdl) — create `<TABLES_FOLDER>/<CUSTOMER_EVENTS_TABLE>.tmdl` (depends on step 4 and 5's tables existing).
7. [templates/customer-events-single-table.tmdl](templates/customer-events-single-table.tmdl) — create `<TABLES_FOLDER>/<CUSTOMER_EVENTS_SINGLE_TABLE>.tmdl` (self-contained, no dependency on steps 4/5).
8. [templates/core-measures.tmdl](templates/core-measures.tmdl) — append all measures into the existing `<TABLES_FOLDER>/<MEASURES_TABLE>.tmdl`, indented as siblings of its existing measures, before any `partition`/trailing `annotation` block. Skip the `<BASE_SALES_MEASURE>` block if an equivalent sales-total measure already exists — reuse it instead (rename references accordingly).
9. [templates/optional-measures.tmdl](templates/optional-measures.tmdl) — **CONDITIONAL**, only if Step 0's user opted into the convenience measures. Append into the same `<MEASURES_TABLE>.tmdl`.
10. [templates/model-table-refs.tmdl](templates/model-table-refs.tmdl) — append the `ref table` lines into `<MODEL_FILE>`. The Customer/Calendar ref lines are conditional on steps 1/2 having been applied.
11. [templates/relationships.tmdl](templates/relationships.tmdl) — append into `<RELATIONSHIPS_FILE>` (create the file if the model has none yet). The four `CustomerEvents`/`CustomerEventsSingleTable` relationships are always required; the fact→calendar and fact→customer relationships are conditional on steps 1/2.
12. [templates/customer-lifecycle-matrix.json](templates/customer-lifecycle-matrix.json) — create `<PAGE_FOLDER>/visuals/<MATRIX_VISUAL_ID>/visual.json`, a matrix by `<CALENDAR_YEAR_COLUMN>`/`<CALENDAR_MONTH_COLUMN>` with all six counting measures as values, matching the reference PBIX's "Sample New and Returning"/"Sample Recovered" pages. Reuse an existing page or create a new one and register it in `pages.json`.
13. **OPTIONAL** — filter slicers above the matrix:
    - [templates/customer-name-slicer.json](templates/customer-name-slicer.json) — create `<PAGE_FOLDER>/visuals/<CUSTOMER_SLICER_VISUAL_ID>/visual.json`, a slicer on `<CUSTOMER_TABLE>[<CUSTOMER_NAME_COLUMN>]`.
    - [templates/year-slicer.json](templates/year-slicer.json) — create `<PAGE_FOLDER>/visuals/<YEAR_SLICER_VISUAL_ID>/visual.json`, a slicer on `<CALENDAR_TABLE>[<CALENDAR_YEAR_COLUMN>]`.
    - [templates/month-name-slicer.json](templates/month-name-slicer.json) — create `<PAGE_FOLDER>/visuals/<MONTH_SLICER_VISUAL_ID>/visual.json`, a slicer on `<CALENDAR_TABLE>[<CALENDAR_MONTH_NAME_COLUMN>]`.
    - All three are placed in a row above the matrix (`y=20`, `height=110`), left-to-right at `x=96`/`516`/`836`, so they sit directly above the matrix's `y=150` top edge without overlapping it. Register each in `pages.json` alongside the matrix visual.

## Composition notes

- Every new table/column from steps 1–7 is hidden (`isHidden`) — only the measures from steps 8–9,
  the matrix from step 12, and the slicers from step 13 are user-facing.
- The matrix (step 12) targets a page with free space from `y=150`, size `1240×560` (matches the
  1920×1080 canvas convention used across this repo's skills, scaled to the reference project's
  1280×720 pages if the report still uses the legacy page size).
- The slicers (step 13) occupy `y=20` to `y=130`, leaving a clear gap before the matrix's `y=150`
  top edge — do not resize the matrix upward into that gap.
- If both `<CUSTOMER_EVENTS_TABLE>` and `<CUSTOMER_EVENTS_SINGLE_TABLE>` are built, only one needs
  to be referenced by any given visual/measure — keep both in the model as documented alternatives
  (matches the reference project, which ships both).

## Validation

- `json.load` the touched visual.json; TMDL files use TAB indentation.
- The PBIP opens in Power BI Desktop with no TMDL or report-definition errors.
- `<TEMP_LOST_DATES_TABLE>` and `<RECOVERED_DATES_TABLE>` return rows only for customers who
  actually had a `<LOST_MONTHS_OFFSET>`-month gap followed by a later purchase.
- `<CUSTOMER_EVENTS_TABLE>` row count = (# distinct customers × 2, for New+Lost) + rows from the
  two staging tables; `<CUSTOMER_EVENTS_SINGLE_TABLE>` returns the same total independently.
- The matrix shows, for each Year/Month, `# Customers` ≥ `# New Customers` + `# Returning
  Customers`♦ (♦ blank/zero rows allowed), and `# Recovered` / `# Temporarily Lost` are mutually
  exclusive per customer per period.
- Selecting a single customer in a slicer and clearing the date filter should make
  `<SHOW_DATE_NEW_MEASURE>` / `<SHOW_DATE_LOST_MEASURE>` show that customer's actual new/lost dates
  (only if optional measures were built).
- No circular-relationship or ambiguous-relationship-path warnings from Desktop after adding the
  four `CustomerEvents*` relationships plus any conditional fact→calendar/fact→customer ones.
- User verifies the matrix in Desktop and screenshots the result as `chart.png`.

## Universal model conventions (apply in EVERY skill)

- **DAX table names ALWAYS in single quotes**: `'Dataset'[Product]`, `DISTINCT('Dataset'[Product])` — never unquoted, even for single-word names.
- **DAX measure/column references inside `[...]` NEVER get single quotes around the name** — quotes are
  a TABLE-name device only. `[# New Customers]`, `[Sales Amount]`, `[Date Lost Customer]` are correct;
  `['# New Customers']`, `['Sales Amount']` are NOT valid DAX and can fail to evaluate (seen with
  `VAR NewCustomers = ['# New Customers']` in this skill — fix is `VAR NewCustomers = [# New Customers]`).
  Only `'Table Name'[Column]` (table quoted, column/measure bare) is ever valid — never quote what's
  inside the brackets themselves, in any measure, calculated column or calculated table expression.
- **Table naming**: dimension tables = `Dim_<Name>` (e.g. `Dim_Product`), fact tables = `Fact_<Name>`. Never `<Name>_Dim` or unprefixed.
- TMDL calc tables from `DISTINCT('T'[Col])`: column def needs `isNameInferred` + `sourceColumn: T[Col]` (qualified, unquoted in sourceColumn metadata only), no `dataType` line — else "invalid column ID" on load.
- Measure names ASCII-only (use `UNICHAR()` for arrows); color measures return hex literals only; `Measures` is reserved — use `_Measures`.
- Period-over-period logic uses continuous Index columns (Month Index = Y*12+M, Quarter Index = Y*4+Q, Week Index = QUOTIENT(INT(date)-INT(DATE(2000,1,3)),7)) — never `Sort - 1` arithmetic (breaks at period boundaries).
