# measure-description-generator

## Goal

Give every measure in a semantic model a short, accurate, business-readable
description stored as a TMDL `///` line, and keep those descriptions honest as
the DAX changes. The skill scans the model, classifies each measure as
**missing / stale / unhashed / ok**, proposes wording for the ones that need it,
renders a review file a human approves, then writes the descriptions back into
the TMDL and verifies the result.

Descriptions are not cosmetic. They appear in the Desktop field-list tooltip, in
the Service data hub and OneLake catalog, in Tabular Editor and exported model
documentation, and - the reason this now matters far more than it used to -
**they are the text Copilot and Q&A ground on when they interpret your model**.
An undescribed model makes Copilot guess from the measure name alone.

Unlike every other skill in this library this one adds **no visual and no report
page**. It changes model metadata only. The report-facing glossary lives in the
separate `report-glossary-page` skill.

### Design Target
![Design target - reproduce this exact look](chart.png)
The output MUST visually match `chart.png` (the description surfacing in the
Desktop field-list tooltip, one line, business meaning first). View this image
with the view tool BEFORE building.

## Prerequisites (confirm each with the user before applying)

- Project is in **PBIP format with TMDL** semantic model serialization
  (`definition/tables/*.tmdl`). PBIX-only models cannot be edited by this skill -
  use Tabular Editor instead.
- **Python 3.8+** on PATH. Standard library only, no packages needed.
- The model **saved and closed in Desktop** before applying. Desktop holds the
  TMDL files and will overwrite external edits made while the project is open.
- A **backup or clean git state** for the semantic model folder, so a bad batch
  can be reverted in one command. The applier is idempotent, but a description
  is still a content change across many files.
- Enough **domain knowledge available to the agent** to say what the numbers
  mean - the model alone rarely reveals the unit, the currency or the fiscal
  year start. Step 0 asks for these.

## Setup questions - ask the user first (Step 0)

Ask one at a time with ask_user. Scan the model first and present real counts
and real measure names, never placeholders.

1. **Which semantic model?** Offer the `.SemanticModel` folders found under the
   project root. -> `<MODEL_PATH>`
2. **Scope** - every table, or only some? Present the tables that actually
   contain measures with their counts (e.g. `_Measures` (80), `Forecast
   Horizon` (1)). -> `<SCOPE_TABLES>`
3. **Which statuses to act on?** Offer: *missing only* (safest, default) /
   *missing + stale* / *missing + stale + rewrite existing unhashed
   descriptions*. Run `scan` first so the real counts can be shown.
4. **Style** - offer: *house style, one line, business meaning then mechanism*
   (default, matches this library) / *two sentences, meaning then filter
   behaviour* / *business-only, no DAX function names*. -> `<STYLE>`
5. **Include hidden measures?** Default yes - hidden helpers are exactly the
   ones a future developer deletes by mistake. -> `<INCLUDE_HIDDEN>`
6. **Backfill hashes** onto measures that already have hand-written
   descriptions? Default yes - it is metadata only, changes no text, and is what
   makes future drift detectable. -> `<BACKFILL>`
7. **Business context** - what does this model measure, in one or two
   sentences? Ask specifically for the **unit** (units, INR, USD, days),
   the **grain** of the fact table, and the **fiscal year start month** if the
   model has any time intelligence. -> `<BUSINESS_DOMAIN>`, `<UNIT>`,
   `<FISCAL_YEAR_START>`
8. **Pattern sources to cite**, if the model implements known patterns
   (daxpatterns.com cumulative total, ABC classification, parent-child...).
   -> `<PATTERN_SOURCE>`
9. **Review before apply?** Default yes. Only offer "apply directly" for models
   under ~10 measures. -> `<REVIEW_FIRST>`
10. **Where to put the working files** - default the project root, and say they
    are throwaway artifacts to delete after applying.
    -> `<WORK_JSON>`, `<REVIEW_MD>`

## Tokens

| Token | Meaning | Example value |
|---|---|---|
| `<MODEL_PATH>` | Path to the `.SemanticModel` folder (or its `definition/tables`) | `...\Nova Retail Solutions....SemanticModel` |
| `<SCOPE_TABLES>` | Tables to process; empty = all | `_Measures` |
| `<STYLE>` | Which style block of the style guide applies | `house one-line` |
| `<INCLUDE_HIDDEN>` | Whether hidden measures are described | `yes` |
| `<BACKFILL>` | Whether to stamp hashes on already-described measures | `yes` |
| `<BUSINESS_DOMAIN>` | One-line description of what the model is about | `Retail product demand and inventory` |
| `<UNIT>` | Unit of the primary fact | `units` |
| `<FISCAL_YEAR_START>` | Fiscal year start month, or `calendar` | `April` |
| `<PATTERN_SOURCE>` | Pattern to cite in relevant descriptions | `daxpatterns.com parent-child hierarchies` |
| `<REVIEW_FIRST>` | Whether a human approves before apply | `yes` |
| `<WORK_JSON>` | Working file written by `scan`, filled by the agent | `work.json` |
| `<REVIEW_MD>` | Human-readable review rendered from the work file | `description-review.md` |
| `<TABLE_NAME>` | Table holding the measure | `_Measures` |
| `<MEASURE_NAME>` | Measure name, unquoted | `Total Demand` |
| `<DESCRIPTION_TEXT>` | The description written onto the `///` line | `Total ordered demand in units: SUM of Dataset[Order Demand]. Base measure for most KPIs.` |
| `<DAX_EXPRESSION>` | The measure's DAX | `SUM('Dataset'[Order Demand])` |
| `<FORMAT_STRING>` | Existing formatString, untouched by this skill | `#,0` |
| `<DISPLAY_FOLDER>` | Existing displayFolder, untouched by this skill | `KPI\Total Demand` |
| `<DAX_HASH>` | First 12 hex chars of the SHA-1 of the normalized DAX | `9bd142c7b698` |
| `<LT_00>`, `<LT_01>` | Existing lineageTags - never regenerate these | `feeb9c61-7ac3-...` |

## How the mechanism works (do not simplify)

**Four stages, because a one-shot rewrite of 200 measures is unreviewable.**
`scan` -> agent writes -> `review` -> `apply`. The work file is the single
source of truth; the markdown review is *rendered from it* for human eyes and is
never parsed back. Parsing edited markdown is fragile, so corrections go into
the JSON. Nothing touches the model until `apply`.

**The hash annotation is what makes the skill re-runnable instead of one-shot.**
On apply, each measure gets `annotation DescriptionHash = <12 hex>` holding a
SHA-1 of its own DAX. On the next run the hash is recomputed and compared:

- match -> `ok`, skipped silently
- differ -> `stale`, the DAX was edited after the description was written, so
  the description is now a lie and gets re-proposed
- no annotation -> `unhashed`, the description predates the skill and cannot be
  trusted or distrusted; `backfill` adopts it as-is

Without this, a description library rots invisibly - the worst failure mode,
because a confidently wrong description is more harmful than none at all.

**The hash is deliberately whitespace-insensitive.** It is computed over the DAX
with each line stripped and blank lines dropped. Desktop and formatters
re-indent expressions constantly; if that counted as drift, every measure would
show up stale after any Desktop save and the signal would be worthless. A real
edit - adding `+ 0` to an expression - still flags. Both directions are tested.

**Block-extent parsing, not regex-per-line.** A measure block runs from the
`measure` line to the next non-blank line at the same or shallower tab depth.
This is what makes the annotation land correctly at the *end* of the block even
when the measure carries a `formatStringDefinition` or `changedProperty` block,
and what lets the expression be read whether it is inline, a
back-tick block, or bare indented continuation lines. Verified against 306 real
measures across three models with zero mis-parses.

**Edits are applied bottom-up.** Descriptions change line counts, so measures
are rewritten in reverse line order and every line index stays valid.

**Punctuation is normalized on apply.** LLM-authored text arrives full of smart
quotes, em-dashes and ellipsis characters. They are legal UTF-8 but render badly
in the field list and pollute plain-ASCII diffs, so they are folded to ASCII
automatically (`--keep-unicode` warns instead).

## Schema reference (verified)

Verified against `Refrence Pbi project\` (Mondelez Theme Sample, DRPO,
Commercial Insights Cockpit) and the Nova Retail testbed.

- A TMDL description is one or more `///` lines **immediately above** the object
  declaration, at the **same indent** as it. A blank line between the `///` and
  the `measure` line detaches it - the description is silently lost, with no
  error.
- Object annotations are `<2 tabs>annotation <Name> = <value>`, placed at the
  **end** of the measure block and separated from the properties by one blank
  line. Confirmed by Desktop's own `PBI_FormatHint` annotations.
- Annotation values are unquoted bare text. A 12-hex-character hash needs no
  quoting or escaping - which is part of why the hash is hex and short.
- Custom annotation names are preserved by TOM through Desktop save/load.
  `DescriptionHash` is deliberately outside Microsoft's `PBI_` namespace.
- Descriptions and annotations do **not** alter `lineageTag`, `formatString`,
  `displayFolder` or the DAX. This skill never touches those.
- TMDL indentation is **tabs**. Spaces will not parse.
- TMDL files are UTF-8 **without BOM**. A BOM makes Desktop refuse the project,
  and no JSON/TMDL parser will warn you.

> Never write TMDL with PowerShell `Set-Content`/`Out-File`/`>` - on PowerShell
> 5.1 they all emit a BOM. The applier writes bytes directly through Python.

## File map (apply in this order)

1. `templates/describe-measures.py` -> copy anywhere (project root is fine; it
   is a tool, not a model artifact). Run:
   `python describe-measures.py scan --model "<MODEL_PATH>" --out <WORK_JSON>`
   Report the counts to the user before doing anything else.
2. `templates/description-style-guide.md` -> read it, do not copy it into the
   project. It defines the wording rules and the per-archetype requirements.
3. Fill the `proposed` field of every item in `<WORK_JSON>`, following the style
   guide and the `<BUSINESS_DOMAIN>` / `<UNIT>` / `<FISCAL_YEAR_START>` answers.
   Read each item's `expression` - the description must reflect the DAX that is
   actually there, not what the name suggests.
4. `python describe-measures.py review --json <WORK_JSON> --out <REVIEW_MD>`
   -> show `<REVIEW_MD>` to the user and get approval. It exits non-zero while
   any `proposed` is still blank.
5. `python describe-measures.py apply --model "<MODEL_PATH>" --json <WORK_JSON> --dry-run`
   -> confirm the per-file counts look right, then re-run without `--dry-run`.
6. `templates/measure-description.tmdl` -> the reference for the exact TMDL
   shape produced. Use it to hand-check one measure after the first apply.
7. If `<BACKFILL>` is yes:
   `python describe-measures.py backfill --model "<MODEL_PATH>"`
   -> stamps hashes on already-described measures without changing their text.
8. `python describe-measures.py verify --model "<MODEL_PATH>"`
   -> must print `OK` with 0 missing and 0 stale.
9. Delete `<WORK_JSON>` and `<REVIEW_MD>` - they are throwaway artifacts and
   must not be committed with the project.

## Composition notes

- **Runs after every other skill in this library, not before.** Each skill ships
  its own descriptions (a SKILLCREATION rule), so on a library-built model this
  skill mostly finds `unhashed` and only needs `backfill`. On an inherited model
  it finds hundreds of `missing`.
- **Complements `report-glossary-page`**, which surfaces these descriptions to
  report consumers. Run this one first so the glossary has something to show.
- Touches **model metadata only** - no page, no visual, no theme, no bookmark.
  It composes with everything and conflicts with nothing.
- Safe to run repeatedly. A second apply with the same work file is a byte-level
  no-op (verified with a file hash).
- **Do not run while the project is open in Desktop.** Desktop will overwrite
  the changes on its next save.
- Scales fine: 216 measures parse in well under a second. The slow part is the
  agent writing 216 good descriptions, so for large models agree the scope with
  the user first - a table at a time is a reasonable rhythm.

## Validation

- [ ] `verify` prints `OK`, with `missing 0` and `stale 0`.
- [ ] `verify` reports no BOM in any touched file.
- [ ] Byte-check: run `apply` twice with the same work file and confirm the file
      hash is unchanged the second time (idempotency).
- [ ] Drift check: temporarily edit one measure's DAX, run `verify`, confirm it
      reports exactly that measure as `stale`, then revert.
- [ ] Whitespace check: re-indent one expression, run `verify`, confirm it does
      **not** report stale.
- [ ] Spot-check one measure of each archetype in the TMDL by eye against
      `templates/measure-description.tmdl` - `///` directly above the `measure`
      line at the same indent, annotation at the end of the block.
- [ ] No description restates its measure name and nothing opens with "This
      measure..." - grep the work file for `"proposed": "This measure` and for
      `Calculates the`.
- [ ] Non-ASCII sweep: `apply` prints no remaining non-ASCII warnings.
- [ ] **PBIP opens in Desktop with no errors** - the annotation is a custom one,
      so this is the check that matters most on the first run.
- [ ] In Desktop, hover a measure in the field list and confirm the description
      appears in the tooltip.
- [ ] Working files deleted from the project folder.
- [ ] User verifies in Desktop and screenshots the tooltip as `chart.png`.

## Universal model conventions (apply in EVERY skill)

- **DAX table names ALWAYS in single quotes**: `'Dataset'[Product]`,
  `DISTINCT('Dataset'[Product])` - never unquoted, even for single-word names.
- **Table naming**: dimension tables = `Dim_<Name>` (e.g. `Dim_Product`), fact
  tables = `Fact_<Name>`. Never `<Name>_Dim` or unprefixed.
- TMDL calc tables from `DISTINCT('T'[Col])`: column def needs `isNameInferred`
  + `sourceColumn: T[Col]` (qualified, unquoted in sourceColumn metadata only),
  no `dataType` line - else "invalid column ID" on load.
- Measure names ASCII-only (use `UNICHAR()` for arrows); color measures return
  hex literals only; `Measures` is reserved - use `_Measures`.
- **Every measure the skill creates MUST carry a TMDL description** (`/// text`
  line directly above the `measure` declaration): one or two plain-English
  sentences covering what it returns, key behavior (e.g. reset/filter
  semantics), and the pattern source. Users may never run the measure-description
  skill, so descriptions must ship with the skill itself.
- Period-over-period logic uses continuous Index columns (Month Index = Y*12+M,
  Quarter Index = Y*4+Q, Week Index = QUOTIENT(INT(date)-INT(DATE(2000,1,3)),7))
  - never `Sort - 1` arithmetic (breaks at period boundaries).
