# report-glossary-page

A self-maintaining data dictionary page for a Power BI report.

A calculated table reads the model's own metadata through the DAX `INFO.VIEW.*`
functions, so every measure, column and table description written in TMDL shows up
in the report automatically. No spreadsheet to maintain, nothing to keep in sync.

## What it does

- Creates a `Glossary` calculated table — one row per visible measure, column and table,
  with its description, home table, display folder and a Documented / Not documented status.
- Adds four coverage measures and four stat cards: objects listed, documented,
  **coverage %**, and when the metadata was last read.
- Builds a searchable glossary table plus right-rail slicers for name, object type
  and folder.
- Lists undocumented objects **and flags them**, so the page doubles as a documentation
  backlog instead of quietly hiding the gaps.

It pairs with **measure-description-generator**, which writes the `///` descriptions
this page reads.

## Why not a hand-maintained dictionary

The typical alternative is a spreadsheet or an imported "Data Dictionary" table. It is
correct on the day it is written and drifts from then on — rename a measure and nothing
tells you. This page cannot drift in that way, because the text it shows *is* the text
in the model.

It is not, however, magic: a calculated table only re-evaluates on refresh, so the page
ships a **METADATA READ** timestamp rather than claiming to be live. See *Limitations*.

## Prerequisites

- PBIP / TMDL project (not `.pbix`).
- Desktop new enough for `INFO.VIEW.*` — verified on **2.156.951.0**, model
  compatibility level **1606**. (`INFO.*` shipped Dec 2023, `INFO.VIEW.*` later; no
  official minimum version is published, so the skill does not assert one.)
- A measures home table (`_Measures`).
- A target page. The skill adds **no navigation** — the page should already carry the
  report's nav idiom, or run `page-layout-navigation` first.
- Ideally, a model that already has `///` descriptions. Without them the page renders
  correctly and reads 0% coverage.

## Artifacts created

| Template | Creates |
|---|---|
| `glossary-table.tmdl` | `Glossary` calculated table (10 columns, 2 hidden) |
| `glossary-measures.tmdl` | 4 coverage measures, each with a `///` description |
| `visual-subtitle.json` | Explainer line under the page title |
| `visual-stat-card.json` | One `cardVisual` per stat (applied 4×) |
| `visual-glossary-table.json` | The `tableEx` glossary |
| `visual-slicer.json` | One slicer per chosen filter (applied 3×) |

Plus one line appended to `model.tmdl` (`ref table Glossary`, placed with the other
table refs before `ref cultureInfo`).

## Setup questions

1. Which objects to list — measures + columns + tables / measures only / measures + columns.
2. Include undocumented objects, flagged, with a coverage % card? (recommended: yes)
3. Which page to build on.
4. Which right-rail filters — search on name, object type, folder, status.
5. Show each measure's DAX expression? **Default No — see the security note below.**
6. Name for the glossary table (default `Glossary`).

## ⚠ Security note

`INFO.VIEW.MEASURES()` exposes `[Expression]`. Microsoft gates that column behind *write*
permission, but the gate applies at **query** time — once materialised into a calculated
table the DAX becomes ordinary data, visible to **every** consumer of the report. A viewer
who could never open the model in Desktop would be able to read all of its DAX.
Perspectives are verified not respected; OLS/RLS behaviour is undocumented. This is why
question 5 defaults to No, and why the shipped templates exclude the expression.

## Limitations

- **`INFO.VIEW.MEASURES()[DataType]` crashes the engine inside a calculated table.**
  Recalc fails with a bare *"An unexpected exception occurred."*, which Desktop surfaces
  as a crash dialog **on save** — it looks like a corrupt file, not a DAX problem. The
  same column on `INFO.VIEW.COLUMNS()` is fine. The skill uses `[FormatString]` for
  measures instead and labels the column `Type / Format`. Do not put `[DataType]` back.
- The page reflects metadata as of the **last refresh**, not as of now. Hence the
  METADATA READ card.
- **Calculation items are not listed** — `INFO.CALCULATIONITEMS()` cannot be used in a
  calculated table.
- Hidden objects are excluded; perspectives are ignored.
- DirectQuery / Direct Lake models only reflect changes after an explicit refresh.
- On older Desktop builds without `INFO.VIEW.*`, the practical fallback is to parse the
  TMDL `///` lines at build time and emit a static table — offline and permission-free,
  but a snapshot rather than a live view.

## Validation performed

Templates are fully tokenized and carry no project-specific names. The build validates
JSON parse, UTF-8-without-BOM, zero leftover tokens, a formatting-property sweep against
a corpus of 2,777 Desktop-generated visuals, layout bounds/overlap, and that every
`queryRef` resolves to a real model object.
