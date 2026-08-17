# Description style guide

The rules the agent follows when writing the `proposed` text in `work.json`.
Without these, an LLM writes 200 variations of *"This measure calculates the
total sales."* — grammatically fine, informationally worthless, because it only
restates the measure name.

## The house format

```
<business meaning>: <mechanism>. <behaviour the reader cannot guess>
```

One line. Business meaning first, because that is what a report consumer needs;
mechanism second, because that is what the next developer needs.

```
Total ordered demand in units: SUM of Dataset[Order Demand]. Base measure for most KPIs.
```

## Hard rules

1. **One line, roughly 80-200 characters.** It has to fit a field-list tooltip.
2. **Never open with "This measure..." / "Calculates..." / "A measure that..."**
   Open with the noun phrase: *"Share of total demand..."*, *"Rank of the
   product..."*.
3. **Never just restate the name.** `Total Sales` -> "Total sales" adds nothing.
   Add the unit, the source column, or the grain: *"Total sales amount in INR:
   SUM of Fact_Sales[Amount]."*
4. **Name the source column or base measure** so a reader can trace it without
   opening the DAX.
5. **State the unit** when the name does not: units, INR, %, days, ratio, rank.
6. **Spell out anything the reader would get wrong.** This is the whole value of
   the description. See the archetype table below.
7. **Do not narrate the DAX.** "Uses CALCULATE with ALLSELECTED to remove the
   filter" is worse than "ignores the product slicer".
8. **ASCII only** - no smart quotes, em-dashes or ellipsis characters. The
   applier normalizes them, but write clean text.
9. **Name the pattern** when the measure implements a known one:
   *"Pattern: daxpatterns.com cumulative total."*
10. **Never invent business meaning you cannot see.** If the DAX gives no clue
    what a magic constant means, describe the mechanism and flag it in the
    review file rather than guessing that `0.85` is "the target margin".

## Archetypes - what MUST be said for each

| Archetype | DAX signature | The thing that must be stated |
|---|---|---|
| Base aggregate | `SUM`, `COUNT`, `DISTINCTCOUNT` | Unit and source column. Say "base measure" if others build on it. |
| Ratio / share | `DIVIDE(a, b)` | What the denominator is, and that it is a share **of what**. |
| Filter-removing | `ALL`, `ALLSELECTED`, `REMOVEFILTERS` | **Which slicers it ignores.** This is the number-one support question. |
| Time intelligence | `DATEADD`, `SAMEPERIODLASTYEAR`, `TOTALYTD` | The offset and the calendar used, plus fiscal vs calendar year. |
| Cumulative | `FILTER(ALL(Calendar), ... <= MAX(...))` | **Where it resets** (year / quarter / never). |
| Variance | `[a] - [b]`, `DIVIDE([a]-[b],[b])` | Direction of the comparison, and whether it is absolute or percent. |
| Ranking | `RANKX`, `TOPN` | What it ranks over, tie handling, and whether 1 = best or worst. |
| Conditional / blanking | `IF(...)`, `ISINSCOPE` | **When it deliberately returns BLANK**, so a blank is not read as a bug. |
| Hidden helper | `isHidden`, scalar used elsewhere | Say "Hidden helper for X" so nobody deletes it during cleanup. |
| Harvest / selection | `SELECTEDVALUE` on a disconnected table | Which slicer feeds it and the default when nothing is selected. |
| Formatting / colour | returns a hex string or SVG | The output format **and which visual property consumes it**. These get deleted by accident more than any other kind. |
| Statistical / forecast | `LINEST`, Python, moving averages | The method, the window, and that values are estimates. |

## Worked examples

```
Total ordered demand in units: SUM of Dataset[Order Demand]. Base measure for most KPIs.

Share of total demand: Total Demand divided by demand across all products, ignoring the product slicer.

Demand for the same month last year, shifted with DATEADD on Calendar_Lookup. Blank before the first full year of data.

Running total of demand within the fiscal year: resets on the first day of each fiscal year, not the calendar year.

Rank of the product by Total Demand in the current filter context, 1 = highest. Ties share a rank and skip the next value.

Total Sales for a naturalized parent-child matrix: blanks out once the browse depth goes past the employee's own depth. Pattern: daxpatterns.com parent-child hierarchies.

Hidden helper for the KPI card: returns the hex colour for the variance value, green above target and red below. Consumed by the card's font-colour conditional formatting.

Number of levels the user has drilled into, counted with ISINSCOPE across Level1-Level5. Hidden helper for the parent-child blanking pattern.
```

## Anti-examples

| Bad | Why | Better |
|---|---|---|
| "This measure calculates the total sales." | Restates the name, opens with the banned phrase. | "Total sales amount in INR: SUM of Fact_Sales[Amount]." |
| "Uses CALCULATE and ALLSELECTED." | Narrates DAX, states no meaning. | "Share of the visible total; ignores the product slicer but respects the date slicer." |
| "Sales for the previous year." | Silent on the calendar and on the blank edge case. | "Sales for the same period last fiscal year via DATEADD on Calendar_Lookup. Blank before FY2023." |
| "Colour measure." | Nobody can tell what consumes it. | "Returns the hex colour for the variance card: green at or above target, red below. Consumed by the card's font-colour rule." |
| "Ranks products." | Does not say the direction - a 1 could mean best or worst. | "Rank of the product by Total Demand, 1 = highest, ties share a rank." |
