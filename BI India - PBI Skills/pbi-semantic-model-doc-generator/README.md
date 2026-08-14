# Semantic Model Documentation Generator

Generates self-contained HTML and PDF documentation for Power BI semantic models from read-only metadata extraction. It can document local Power BI Desktop models or Fabric workspace semantic models at High, Mid, and Low detail levels, with a scored health audit.

## What it does

Connects read-only to a live semantic model, extracts metadata and storage metrics, audits model health, and renders polished offline documentation.

- Extracts tables, columns, measures, relationships, partitions, M expressions, roles, calc groups, perspectives, UDFs, and model info.
- Captures row counts and VertiPaq metrics for all columns, including per-column storage sizes.
- Reads report bookmarks from PBIX/PBIR definitions when available.
- Scores up to 8 health-audit dimensions and proposes DAX UDF opportunities.
- Produces consistent HTML/PDF outputs with ER diagrams, lineage maps, scorecards, and depth-specific sections.
- Pipeline stages are connect, metadata export, row counts, VertiPaq metrics, bookmark extraction, health audit, UDF proposals, HTML generation, PDF conversion, cleanup, and delivery.

## When to use it

- Document a Power BI semantic model, dataset, or report.
- Generate a model health audit or governance recommendations.
- Review VertiPaq storage, top columns, row counts, and model size.
- Create High / Mid / Low documentation packs for developers, analysts, or executives.
- Resume an interrupted documentation workflow.

## Prerequisites

- A semantic model hosted in a Fabric/Power BI workspace or open locally in Power BI Desktop.
- For local Desktop: the `.pbix` must already be open; the workflow does not open it.
- Power BI Modeling MCP server is preferred; fallback uses PowerShell plus Analysis Services client tooling.
- For Fabric: the workspace must be on Fabric capacity (F SKU), Premium capacity (P SKU), or PPU; Pro-only workspaces have no XMLA endpoint.
- Output and run-artifact paths must exist or be creatable.
- Microsoft Edge is required for PDF conversion; if Edge is missing, HTML is still delivered.

## What it creates

| Artifact | Type | Purpose |
|---|---|---|
| `*_highlevel.html` / `*_highlevel.pdf` | Output document | Executive 3-6 page read with summary, ER diagram, health scorecard, and top actions. |
| `*_midlevel.html` / `*_midlevel.pdf` | Output document | Analyst/developer reference with inventories, DAX catalog, bookmarks, lineage, and full audit findings. |
| `*_lowlevel.html` / `*_lowlevel.pdf` | Output document | Comprehensive deep reference with partition details, storage audit detail, full M, RLS/OLS, and calculated/source column breakdowns. |
| `run-manifest.json` | Run artifact | Tracks source, model, depths, audit scope, step status, errors, and resume state. |
| `model.tmdl\` or `model_metadata.json` | Run artifact | Extracted model metadata used to render all selected depths. |
| `rowcounts.json` | Run artifact | Table row counts from storage metadata. |
| `vertipaq_metrics.json` | Run artifact | Per-column dictionary/data sizes, cardinality, and model-size aggregates. |
| `bookmarks.json` | Run artifact | Best-effort report bookmark inventory when a report definition is reachable. |
| `health_audit.json` | Run artifact | Scores, findings, theme scores, and Top-5 actions. |
| `udf_proposals.json` | Run artifact | Ready-to-paste DAX `FUNCTION` proposals for repeated sub-expressions. |

## Setup questions

1. Source type: Power BI Desktop local or Fabric workspace semantic model.
2. Workspace name for Fabric, or directory name for Desktop output grouping.
3. Model name or names, discovered from the selected source.
4. Documentation depth: High-level, Mid-level, Low-level, or multiple depths.
5. User alias for Desktop runs; Fabric derives it from the signed-in account.
6. Output base path, defaulting to the configured documentation folder.
7. Health audit scope: all 8 dimensions or a selected subset.
8. Optional metadata: report/app URL, model settings URL, product owner, support team, and technology owner.
9. Business context, or permission to infer it and label it as inferred.
10. Optional theme colors: primary, accent, and table-header hex values.

The agent asks the questions in order, one at a time, never assumes answers, then shows a Run Summary for confirmation before execution.

## How to use

```text
Document my open Power BI Desktop semantic model at high, mid, and low levels.
Generate a Power BI model health audit and documentation for a Fabric workspace model.
resume
```

The workflow detects tooling, runs intake, extracts metadata read-only, generates HTML/PDF, and can continue an interrupted run from the manifest with `resume`.

## Files in this folder

| File | Purpose |
|---|---|
| `SKILL.md` | Skill entry point, trigger description, run instructions, and key reminders. |
| `workflow.md` | Master prompt containing hard rules, intake, pipeline, audit rubric, depth matrix, output specification, resume, and error handling. |

## Notes and limitations

- Read-only guarantee: never creates, modifies, deletes, deploys, or processes anything in the model, workspace, or source.
- Health audit dimensions are Schema & Relationships, DAX Quality, DAX UDF Opportunities, Power Query / M, VertiPaq & Storage, Maintainability, RLS & Security, and AI & Copilot Readiness.
- Theme scores are Performance, Scalability, Maintainability, Supportability, and an overall score.
- Never fabricates metadata; unavailable items are marked `Not available`, and inferred business context is labeled for verification.
- Secrets and connection strings containing secrets are not written to outputs or artifacts.
- Fabric Pro-only workspaces are not supported because they have no XMLA endpoint and can fail with a Discover-method permission error.
- Report bookmark extraction is best effort and depends on reaching the PBIX/PBIR report definition.
- PDF output depends on headless Microsoft Edge; missing Edge results in HTML-only delivery with a note.
- Retention cleanup only removes old run folders for the current alias and never deletes final output files.
