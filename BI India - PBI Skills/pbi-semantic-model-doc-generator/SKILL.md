---
name: pbi-semantic-model-doc-generator
description: Generate professional HTML + PDF documentation for Power BI semantic models (Desktop local or Fabric workspace) at three depths (high/mid/low), including business context, ER diagrams, measure catalogs with DAX, Power Query lineage, report bookmarks, per-column storage sizes, and an 8-dimension health audit. USE WHEN the user asks to document a semantic model, document a Power BI report/dataset, generate model documentation, run a model health audit, or says "start documentation workflow" or "resume" a documentation run.
---

# Semantic Model Documentation Generator

This skill generates complete, self-contained HTML and PDF documentation for Power BI
semantic models by connecting read-only to a live model (Power BI Desktop local instance
or Fabric workspace), extracting metadata, and rendering styled documents.

## How to run

Read `workflow.md` in this skill folder and follow it **exactly** â€” it is the master
prompt containing:

- Â§1 Hard Rules (read-only guarantee, no fabrication, exact naming, secrets hygiene, color/brand rules)
- Â§2 Configuration & default theme (purple `#662E90` primary, orange `#EE8C14` accent, blue `#3EA6ED` selective/links, fixed severity colors)
- Â§3 Tooling detection (Power BI Modeling MCP preferred)
- Â§4 Phase A intake â€” 10 questions asked in order, one at a time (source, workspace/dir, models, depths, alias, output path, audit scope, optional metadata, business context, theme colors); then a Run Summary confirmation
- Â§5 Phase B execution pipeline (connect â†’ TMDL export â†’ row counts & VertiPaq for ALL columns â†’ report bookmarks from the PBIX/PBIR definition â†’ health audit â†’ UDF proposals â†’ HTML generation â†’ PDF conversion â†’ retention cleanup)
- Â§6 Health audit rubric (8 dimensions, scoring, themes)
- Â§7 Depth matrix (which sections appear at high/mid/low level)
- Â§8 Output specification (exact file naming, folder layout, HTML requirements: fixed left nav with separate scroll, named TOC navigation, working go-to-top, no horizontal scroll)
- Â§9 Run manifest & resume support

Start with tooling detection, then Phase A intake. Say nothing about internal file
structure to the user â€” just run the workflow.

## Key reminders

- **Read-only always.** Never modify the model. Never write secrets to artifacts.
- **Never fabricate** metadata; label anything inferred (e.g., business context) as
  `Inferred from model analysis â€” please verify`.
- Colors are allowed; never use the documented model's client/company branding
  (e.g., the word "Mars" in prose â€” model column names containing it stay as-is).
- All columns get storage sizes; bookmarks come from the PBIX report definition
  (locate the .pbix from the PBIDesktop.exe process command line, open as zip, read-only).
- `resume` continues an interrupted run from the run manifest.
- **Fabric source prerequisite:** if the user selects a Fabric workspace semantic model,
  the workspace MUST be hosted on a **Fabric capacity (F SKU), Premium capacity (P SKU), or PPU** —
  Pro-only workspaces have no XMLA endpoint and connections fail with a
  "does not have permission to call the Discover method" error. Verify/ask up front
  during intake before attempting to connect.
