# Skill: slicer-pane-collapse

![Design target - reproduce this exact look](chart.png)

**`chart.png` is the design target.** View the image before building and match its layout, colors, labels and spacing exactly.

Add an app-style collapsible filter pane to Power BI report pages: a funnel toggle button in the page header opens a sliding panel of slicers; a close button collapses it. Visibility is driven by two bookmarks per page that change ONLY display state — slicer selections always survive open/close.

## Prerequisites (confirm each with the user before applying)

1. A PBIP project (PBIR format: `definition/pages/...`). Get the exact `.Report` folder path.
2. Pages that will receive the pane already exist (typically created by the `page-layout-navigation` skill — its header band reserves ≥120 px at the right edge for this skill's toggle).
3. The model has the fields to slice by (ask which table/columns).
4. A registered custom theme is recommended but NOT required (if present, reuse its colors as token defaults).

## Setup questions (ask the user, fill tokens)

| # | Question | Choices | Fills tokens |
|---|---|---|---|
| Q1 | Which pages get the filter pane? | list of existing page names | per-page work list |
| Q2 | Which fields become slicers? (table.column each, max ~5) | free list | `<SLICER_FIELD_k>`, `<SLICER_TITLE_k>` |
| Q3 | Panel side and width? | right 300px (default) / left / custom | `<PANEL_SIDE>`, `<PANEL_WIDTH>` |
| Q4 | Panel style? | card (white, rounded, shadow — default) / flat | `<PANEL_BG_COLOR>`, `<PANEL_RADIUS>` |
| Q5 | Default state on page load? | closed (default) / open | which state ships as page default |
| Q6 | Colors — reuse theme? | yes (default) / custom hex | `<ACCENT_COLOR>`, `<TITLE_COLOR>`, `<ICON_COLOR>` |

## Tokens

| Token | Meaning | Default |
|---|---|---|
| `<PANEL_SIDE>` | `right` or `left` | right |
| `<PANEL_WIDTH>` | Panel width px | 300 |
| `<PANEL_BG_COLOR>` | Panel card background | #FFFFFF |
| `<PANEL_RADIUS>` | Panel corner radius | 15 |
| `<ACCENT_COLOR>` | Slicer accent | #0E9594 |
| `<TOGGLE_FILL_COLOR>` | Toggle button pill fill (icon must contrast: white icon on this fill) | #0E9594 |
| `<TITLE_COLOR>` | Panel title text | #1F3A5F |
| `<ICON_COLOR>` | Close ✕ / secondary | #5C7185 |
| `<HEADER_HEIGHT>` | Header band height (from navigation skill) | 68 |
| `<PAGE_WIDTH>` / `<PAGE_HEIGHT>` | Page size px | read from page.json |
| `<SLICER_FIELD_k>` | `Entity` + `Property` for slicer k | from Q2 |
| `<SLICER_TITLE_k>` | Slicer header text | column name |
| `<ICON_FILE_FUNNEL>` / `<ICON_FILE_CLOSE>` | Short registered-resource SVG names, e.g. `nvfunnelT.svg`, `nvcloseG.svg` | fresh per color |
| `<BOOKMARK_OPEN_n>` / `<BOOKMARK_CLOSED_n>` | Bookmark names per page: `Bookmark` + fresh 20-hex | fresh each |
| `<VISUAL_ID_*>` | 20-hex ids for every visual container | fresh each |

All 20-hex names freshly generated per run. Icons recolored from `templates/icons/*.svg` by replacing `currentColor` (same technique as page-layout-navigation).

## How the mechanism works (do not simplify)

- Per page, these visuals are created: **toggle button** (always visible, in header at `x = <PAGE_WIDTH> - 60`, `y = 14`), **panel background** (rounded shape), **panel title** ("Filters" textbox), **close button** (✕), and one **slicer per field** — panel visuals sit at z ≥ 1000 so they overlay content.
- **Toggle button contrast rule:** ALWAYS check the color of whatever sits under the toggle (header band, page background) before choosing icon color. Default recipe: solid `<TOGGLE_FILL_COLOR>` pill fill (`fill` default selector + separate `show: true` entry, `shape.roundEdge 20L`) with a WHITE stroke icon — visible on any background. Close ✕ icon must contrast with `<PANEL_BG_COLOR>` (navy/gray on white).
- Two bookmarks per page capture ONLY visibility of the panel visuals (NEVER the toggle button):
  - `<BOOKMARK_OPEN_n>` — panel visuals visible; the toggle button's action targets this.
  - `<BOOKMARK_CLOSED_n>` — panel visuals hidden; the close button's action targets this.
- **Bookmark options that make selections survive:** `"options": {"applyOnlyToTargetVisuals": true, "targetVisualNames": [panel visual ids], "suppressData": true, "suppressActiveSection": true}`. `suppressData` keeps slicer selections intact; targeting only panel visuals leaves the rest of the page untouched.
- Q5 = closed → panel visuals also get `"isHidden": true` in their own visual.json so the page loads collapsed.

## Schema reference (verified against bookmark schema 2.1.0 + real PBIR projects)

- Bookmark file: `definition/bookmarks/<BOOKMARK_NAME>.bookmark.json` — `$schema .../bookmark/2.1.0/schema.json`, `name`, `displayName`, `options`, `explorationState`.
- `explorationState`: `{"version": "1.3", "activeSection": "<page name>", "sections": {"<page name>": {"visualContainers": {...}}}}`.
  - Visible state: `{"singleVisual": {"visualType": "<type>", "objects": {}}}` — **NEVER an empty `{}`**: an empty object means "no state captured" and the bookmark silently does nothing (verified against a Desktop-generated project).
  - Hidden state: `{"singleVisual": {"visualType": "<type>", "objects": {}, "display": {"mode": "hidden"}}}`.
  - Both bookmarks list the SAME visuals in `visualContainers` and in `targetVisualNames`.
- Bookmarks metadata: `definition/bookmarks/bookmarks.json` — `{"$schema": ".../bookmarksMetadata/1.0.0/schema.json", "items": [{"name": "..."}]}`. Create if missing, else append names (never remove existing items).
- Button bookmark action (`visualContainerObjects.visualLink`, ONE entry, no selector): properties `show` (true), `type` (`'Bookmark'`), `bookmark` (`'<BOOKMARK_NAME>'`), `tooltip`.
- Button icon + text serialization follows page-layout-navigation's Schema gotchas exactly: `shapeType: 'custom'`, standalone `show: true` entry in `icon`, `ResourcePackageItem` reference, SHORT file names (256-char full-path limit), `fontSize` with `D` suffix, styled props under `selector {"id": "default"}`.
- Panel background shape: fill = TWO entries (`show` selector-less + `fillColor`/`transparency 0D` under `selector {"id":"default"}`); rounding = `tileShape: 'rectangle'` + `roundEdge: <PANEL_RADIUS>L`. Single merged fill entries or `rectangleRounded` do NOT work (theme-blue fill, pill corners).
- Slicer visual: `visualType: "slicer"`, `query.queryState.Values.projections[0]` = `{"field": {"Column": {"Expression": {"SourceRef": {"Entity": "<table>"}}, "Property": "<column>"}}, "queryRef": "<table>.<column>", "nativeQueryRef": "<column>", "active": true}`.

## File map (apply in this order)

1. Recolored icons → `StaticResources/RegisteredResources/<ICON_FILE_FUNNEL>`, `<ICON_FILE_CLOSE>` + items in `report.json` `resourcePackages` (`type: "Image"`).
2. Per page: [templates/filter-toggle-button.json](templates/filter-toggle-button.json) → header right edge, action → `<BOOKMARK_OPEN_n>`.
3. Per page: [templates/panel-background.json](templates/panel-background.json) → rounded card at `x = <PAGE_WIDTH> - <PANEL_WIDTH> - 8`, `y = <HEADER_HEIGHT> + 8`, height = `<PAGE_HEIGHT> - <HEADER_HEIGHT> - 24`, z=1000.
4. Per page: [templates/panel-title.json](templates/panel-title.json) ("Filters", z=1001) + [templates/close-button.json](templates/close-button.json) (top-right inside panel, z=1002, action → `<BOOKMARK_CLOSED_n>`).
5. Per page × per field: [templates/slicer-visual.json](templates/slicer-visual.json) stacked inside the panel (first at panel y + 60, step 90 px, z=1003+).
6. Per page: [templates/bookmark-open.json](templates/bookmark-open.json) + [templates/bookmark-closed.json](templates/bookmark-closed.json) → `definition/bookmarks/<name>.bookmark.json` with all panel visual ids (bg, title, close, slicers) in both `visualContainers` and `targetVisualNames`.
7. `definition/bookmarks/bookmarks.json` → add both names per page (create from [templates/bookmarks-metadata.json](templates/bookmarks-metadata.json) if missing).
8. If Q5 = closed: set `"isHidden": true` on the panel visuals' visual.json files.

## Composition notes

- Toggle button occupies the header-band slot reserved by `page-layout-navigation` (≥120 px at the right edge).
- The panel overlays content (z ≥ 1000) — content visuals never move.
- Skills adding slicers later must update BOTH bookmarks (`visualContainers` + `targetVisualNames`) so the new slicer participates in collapse.

## Validation

1. Project opens with no definition errors; both bookmarks per page appear in View → Bookmarks.
2. Funnel button shows the panel; ✕ hides it (Ctrl+click in Desktop).
3. Make a slicer selection, close, reopen → selection persists (proves `suppressData` works).
4. Slicer filtering still applies to the page while the panel is closed.
5. With Q5 = closed, the page loads with the panel hidden.

## Universal model conventions (apply in EVERY skill)

- **Every measure the skill creates MUST carry a TMDL description** (`/// text` line directly above the `measure` declaration): one or two plain-English sentences covering what it returns, key behavior, and the pattern source. Users may never run the measure-description skill, so descriptions must ship with the skill itself.
- **DAX table names ALWAYS in single quotes**: `'Dataset'[Product]`, `DISTINCT('Dataset'[Product])` ? never unquoted, even for single-word names.
- **Table naming**: dimension tables = `Dim_<Name>` (e.g. `Dim_Product`), fact tables = `Fact_<Name>`. Never `<Name>_Dim` or unprefixed.
- TMDL calc tables from `DISTINCT('T'[Col])`: column def needs `isNameInferred` + `sourceColumn: T[Col]` (qualified, unquoted in sourceColumn metadata only), no `dataType` line ? else "invalid column ID" on load.
