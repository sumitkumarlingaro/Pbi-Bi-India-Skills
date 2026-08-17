# measure-description-generator

Writes a short, accurate description onto every measure in a PBIP/TMDL semantic
model - and keeps them honest as the DAX changes.

## What it does

- Scans `definition/tables/*.tmdl` and classifies every measure as
  **missing / stale / unhashed / ok**.
- Proposes wording for the ones that need it, following a style guide with
  per-archetype rules (ratios, time intelligence, ranking, hidden helpers,
  colour measures...).
- Renders a review file for a human to approve before anything is written.
- Applies the descriptions as TMDL `///` lines, plus a `DescriptionHash`
  annotation so a later DAX edit shows up as **stale** instead of rotting
  silently.
- Verifies coverage, BOM-freedom and idempotency afterwards.

Descriptions show up in the Desktop field-list tooltip, the Service data hub,
Tabular Editor and exported documentation - and they are what **Copilot and Q&A
ground on** when interpreting the model.

This skill adds no visual and no report page; it changes model metadata only.
The report-facing glossary is the separate `report-glossary-page` skill.

## Prerequisites

- PBIP project with **TMDL** semantic model serialization.
- **Python 3.8+** on PATH (standard library only).
- Project **closed in Desktop** while applying.
- A backup or clean git state for the model folder.

## Artifacts created

Nothing is added to the model. Existing measures gain:

- a `/// <description>` line directly above the `measure` declaration, and
- an `annotation DescriptionHash = <12 hex>` at the end of the measure block.

`formatString`, `displayFolder`, `lineageTag` and the DAX are never touched.

## Setup questions

Model folder; table scope; which statuses to act on; wording style; whether to
include hidden measures; whether to backfill hashes onto existing descriptions;
business domain, unit and fiscal year start; patterns to cite; review-before-
apply; where to put the working files. See SKILL.md Step 0.

## File map

| Template | Purpose |
|---|---|
| `describe-measures.py` | The engine - `scan`, `review`, `apply`, `backfill`, `verify` |
| `description-style-guide.md` | Wording rules and the per-archetype requirements |
| `measure-description.tmdl` | Reference for the exact TMDL shape produced |

Typical run:

```
python describe-measures.py scan   --model "<MODEL>.SemanticModel" --out work.json
# agent fills the "proposed" fields
python describe-measures.py review --json work.json --out description-review.md
python describe-measures.py apply  --model "<MODEL>.SemanticModel" --json work.json --dry-run
python describe-measures.py apply  --model "<MODEL>.SemanticModel" --json work.json
python describe-measures.py backfill --model "<MODEL>.SemanticModel"
python describe-measures.py verify --model "<MODEL>.SemanticModel"
```

## Limitations

- **PBIP/TMDL only.** A PBIX model cannot be edited this way - use Tabular
  Editor.
- **Measures only.** Columns and tables are out of scope by design.
- **Do not run with the project open in Desktop** - Desktop owns the files and
  will overwrite external edits on its next save.
- The agent cannot invent business meaning that is not derivable from the DAX;
  magic constants are described mechanically and flagged in the review rather
  than guessed at.
- `unhashed` measures are trusted as-is by `backfill`. If you inherited a model
  with bad descriptions, choose the "rewrite existing" scope instead.
- Descriptions are stored per measure, so a rename in Desktop keeps the
  description but the work file's old name will no longer match - re-run `scan`
  after bulk renames.
