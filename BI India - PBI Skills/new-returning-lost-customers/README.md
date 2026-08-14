# New, Returning & Lost Customers (DAX Patterns)

Implements the DAX Patterns "New and Returning Customers" pattern
(https://www.daxpatterns.com/new-and-returning-customers/) in any Power BI model: classifies every
customer, per period, as New, Lost, Returning, Temporarily Lost or Recovered, and adds a matrix to
visualize the breakdown over time.

## Design target
![Design target](chart.png)
The skill reproduces a matrix by Calendar Year/Month with `# Customers`, `# New Customers`,
`# Lost Customers`, `# Returning Customers`, `# Recovered Customers` and `# Temporarily Lost
Customers` side by side — view the image before building.

## What it does

- Adds two calculated columns to the fact table (`TemporarilyLostDate`, `RecoveredDate`) that
  carry each customer's future churn/recovery dates forward onto their transaction rows.
- Builds four calculated tables: `CustomerEvents`, `CustomerEventsSingleTable` (a self-contained
  alternative), a Temporarily-Lost-Dates staging table and a Recovered-Dates staging table.
- Adds the full set of DAX Patterns measures: `# Customers`, `# New Customers`, `# Lost
  Customers`, `# Returning Customers`, `# Recovered Customers`, `# Temporarily Lost Customers`,
  `Sales New/Returning/Recovered Customers`, plus the date-cutoff measures that drive them.
- Optionally adds convenience measures: three "Show Date ..." tooltip helpers and a trailing
  12-month "Sales Lost Customers" measure.
- Builds a Customer dimension and/or a calendar table if the model doesn't already have one.
- Wires up all required relationships and adds a Year/Month matrix visual to a report page.

## Lifecycle events explained

Every customer transaction row carries forward two calculated dates (`TemporarilyLostDate`,
`RecoveredDate`) that define the customer's lifecycle state at that point in time:

| Event | Meaning |
|---|---|
| **New** | First-ever purchase falls in the selected period. |
| **Lost** | No purchase for `<LOST_MONTHS_OFFSET>` (default 2) months after the customer's *overall last* transaction — a permanent-looking churn as of now. |
| **Returning** | Active this period, but not "New" this period (total distinct customers minus new customers). |
| **Temporarily Lost** | The customer went `<LOST_MONTHS_OFFSET>` (default 2)+ months silent at some point *mid-history* — a provisional/soft churn state, not necessarily their final gap. |
| **Recovered** | Came back and made another purchase after being Temporarily Lost — `RecoveredDate` is the date of that next purchase. |

Unlike New/Lost (typically one-time-per-customer events tied to their first/last transaction),
**Temporarily Lost** and **Recovered** can occur **multiple times per customer** across their
history — each gap-then-return pair produces its own event row.

## When to use it

- Track customer acquisition, churn and win-back over any time grain.
- Report on how much revenue comes from new vs. returning customers.
- Identify customers who went quiet ("temporarily lost") vs. customers who came back
  ("recovered") vs. customers who are gone for good ("lost").
- Works with ANY fact/customer/calendar table naming — the skill scans the model and asks.

## Prerequisites

- A Power BI Project in PBIP format with TMDL semantic model files and PBIR report definitions.
- A fact/transaction table with a customer key column and an order-date column.
- A Customer dimension related to the fact table (auto-created from the fact table's customer key
  if missing, with user confirmation).
- A calendar/date table related to the fact table (auto-created with `CALENDARAUTO()` only if
  Step 0 confirms none exists — never created if one is already present).
- An existing report page to receive the matrix visual.

## What it creates

| Artifact | Type | Purpose |
|---|---|---|
| `TemporarilyLostDate`, `RecoveredDate` | Calculated columns (fact table) | Per-row churn/recovery cutoff dates. |
| `<CUSTOMER_EVENTS_TABLE>` | Calculated table | One row per customer per lifecycle event (New/Lost/Temporarily lost/Recovered). |
| `<CUSTOMER_EVENTS_SINGLE_TABLE>` | Calculated table | Self-contained alternative to the above (no dependency on the staging tables). |
| `<TEMP_LOST_DATES_TABLE>` | Calculated table | Staging table of temporarily-lost events. |
| `<RECOVERED_DATES_TABLE>` | Calculated table | Staging table of recovered events. |
| `# Customers`, `# New/Lost/Returning/Recovered/Temporarily Lost Customers` | Measures | Lifecycle counting measures. |
| `Sales New/Returning/Recovered Customers` | Measures | Sales split by lifecycle event. |
| `Date New/Lost/Temporary Lost Customer` | Measures | Cutoff-date logic driving the events. |
| `Show Date New/Lost/Temporary Lost`, `Show Month`, `Sales Lost Customers (12M)` | Measures (optional) | Tooltip helpers and rolling churn-revenue analysis. |
| Customer dimension / calendar table | Calculated tables (conditional) | Only built if missing from the model. |
| Relationships | Model | `CustomerEvents`/`CustomerEventsSingleTable` ↔ Customer/Calendar, plus fact↔dimension ones if newly created. |
| Matrix visual | PBIR visual | Year/Month breakdown of all lifecycle counts. |

## Setup questions

1. Which is the main table this analysis should run on (one row per sale/transaction) — asked regardless of naming, never assuming a "Fact_..." or "Sales" table exists.
2. Which column on that table is the customer key (checked against the Customer dimension first, then confirmed with the user — this one value is substituted across every measure).
3. Which column on that table is the order/transaction date.
4. Whether a Customer dimension already exists (and its key column), or whether to build one from the fact table.
5. Whether a calendar table already exists (and its date column), or whether to build one — only when genuinely missing.
6. Which table should host the new measures.
7. Which measure (or columns) to use for total sales amount.
8. How many months of inactivity define "lost" (default 2).
9. Whether to include the optional convenience measures.
10. Names for the four calculated tables (defaults: `CustomerEvents`, `CustomerEventsSingleTable`, `Temporarily Lost Dates`, `Recovered Dates`).

The agent asks these one at a time and never assumes answers — especially whether the Customer
dimension or calendar table already exist.

## How to use

```text
Add the DAX Patterns New and Returning Customers pattern to my model.
Build customer lifecycle tracking (new/lost/returning/recovered/temporarily lost) for my Sales table.
Add churn and win-back measures using my CustomerKey and Order Date columns.
```

## Files in this folder

| File | Purpose |
|---|---|
| `chart.png` | Design target image for the Year/Month lifecycle matrix. |
| `SKILL.md` | Skill instructions, prerequisites, tokens, file map, and validation rules. |
| `templates\fact-calculated-columns.tmdl` | `TemporarilyLostDate` / `RecoveredDate` calculated columns. |
| `templates\temp-lost-dates-table.tmdl` | Temporarily-lost staging calculated table. |
| `templates\recovered-dates-table.tmdl` | Recovered staging calculated table. |
| `templates\customer-events-table.tmdl` | Modular `CustomerEvents` calculated table (unions the two staging tables). |
| `templates\customer-events-single-table.tmdl` | Self-contained `CustomerEventsSingleTable` alternative. |
| `templates\core-measures.tmdl` | Core counting/sales/date-cutoff measures. |
| `templates\optional-measures.tmdl` | Optional tooltip helpers and rolling lost-sales measure. |
| `templates\customer-dimension-if-missing.tmdl` | Conditional: minimal Customer dimension built from the fact table. |
| `templates\calendar-table-if-missing.tmdl` | Conditional: minimal calendar table built with `CALENDARAUTO()`. |
| `templates\relationships.tmdl` | Required and conditional relationships. |
| `templates\model-table-refs.tmdl` | `ref table` lines for `model.tmdl`. |
| `templates\customer-lifecycle-matrix.json` | Year/Month matrix visual template. |

## Notes and limitations

- `<LOST_MONTHS_OFFSET>` must be identical everywhere it's used (both calculated columns and both
  date-cutoff measures) — mixing values breaks event classification at period boundaries.
- The two staging tables (`TempLostDates`/`RecoveredDates`) are never given relationships of their
  own — they only feed `CustomerEvents` via `UNION`.
- Build both `CustomerEvents` and `CustomerEventsSingleTable` even though only one is typically
  wired into visuals at a time — they're documented, interchangeable alternatives, matching the
  DAX Patterns reference project.
- The Customer dimension / calendar table are only auto-created if genuinely absent from the
  model — never recreate one that already exists, even a minimal one.
- Validation requires Desktop to open without errors and the matrix to show mutually consistent
  lifecycle counts per period; the user provides `chart.png` after visually confirming the result.
