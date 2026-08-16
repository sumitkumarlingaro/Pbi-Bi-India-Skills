# page-layout-navigation

![Design target - reproduce this exact look](chart.png)

**`chart.png` is the design target.** View the image before building and match its layout, colors, labels and spacing exactly.

## Goal

Give a PBIP report a real application feel: a **landing page** with hero title and SVG tile buttons (one per content page, each tile stating the business question that page answers), a slim **left navigation rail** repeated on every content page with SVG icons and page-navigation actions (active page highlighted), and a consistent **header band** with the page title. All icons and rail/tile artwork are SVG files registered as report resources, so they stay crisp at any zoom with no marketplace visuals required.

## Prerequisites (confirm each with the user before applying)

1. An existing PBIP project in PBIR enhanced format (`definition/pages/` folder). Ask for the project root path and verify.
2. The list of content pages: name, SVG icon (from `templates/icons/` or user-provided), and one-line business question per page. Pages may already exist or the skill creates empty ones — confirm which.
3. A registered custom theme is recommended but NOT required (if present, read its section/accent colors as token defaults; otherwise ask for colors).
4. Power BI Desktop recent enough for PBIR visual schema 2.11.0 and SVG registered-resource image fills. If Desktop rejects an SVG image fill, convert that icon to PNG at the same path and re-reference — keep this fallback in mind during validation.

## Interactive setup questions — ask the user first

| # | Question | Choices | Fills tokens |
|---|---|---|---|
| Q1 | Which pages, in nav order? (name + icon + business question each) | free list | `<PAGE_LIST>`, per-page tokens |
| Q2 | Nav rail side? | `Left rail` (default) / `Top bar` | `<RAIL_SIDE>`, rail geometry |
| Q3 | Rail colors? | `From theme` (SECTION/ACCENT) / custom | `<RAIL_BG_COLOR>`, `<RAIL_ACTIVE_COLOR>`, `<ICON_COLOR>`, `<ICON_ACTIVE_COLOR>` |
| Q4 | Landing hero title & subtitle? | free text | `<HERO_TITLE>`, `<HERO_SUBTITLE>` |
| Q5 | Tile grid columns? | `3` (default) / 2 / 4 | `<TILE_COLUMNS>` |
| Q6 | Page size? | `1280×720` (default) / `1920×1080` / custom | `<PAGE_WIDTH>`, `<PAGE_HEIGHT>` |

## Tokens

| Token | Meaning | Default |
|---|---|---|
| `<PAGE_LIST>` | Ordered list of content pages (name, icon, question) | — |
| `<LANDING_PAGE_NAME>` | 20-hex folder name for the landing page | fresh 20 hex |
| `<CONTENT_PAGE_NAME_n>` | 20-hex folder name per content page | fresh 20 hex each |
| `<PAGE_WIDTH>` / `<PAGE_HEIGHT>` | Page size px | 1280 / 720 |
| `<RAIL_SIDE>` | `left` or `top` | left |
| `<RAIL_WIDTH>` | Rail thickness px | 60 |
| `<RAIL_BG_COLOR>` | Rail background | theme `<SECTION_COLOR>` or #EDF1F6 |
| `<RAIL_ACTIVE_COLOR>` | Active page pill color | theme accent #0E9594 |
| `<ICON_COLOR>` | Inactive icon stroke/fill | #5C7185 |
| `<ICON_ACTIVE_COLOR>` | Active icon stroke/fill | #FFFFFF |
| `<HEADER_HEIGHT>` | Header band height px | 68 |
| `<HEADER_BG_COLOR>` | Header band color | #FFFFFF |
| `<TITLE_COLOR>` | Header title text color | #1F3A5F |
| `<FONT_FAMILY_BOLD>` | Title font | Segoe UI Semibold |
| `<HERO_TITLE>` / `<HERO_SUBTITLE>` | Landing hero texts | project name / mission line |
| `<TILE_COLUMNS>` | Landing tile grid columns | 3 |
| `<TILE_WIDTH>` / `<TILE_HEIGHT>` | Tile size px | 360 / 150 |
| `<TILE_BG_COLOR>` | Tile background | #FFFFFF |
| `<TILE_HOVER_COLOR>` | Tile hover background (keep light — never the rail navy) | #EDF1F6 |
| `<TILE_QUESTION_n>` | Business question shown on tile n | from Q1 |
| `<ICON_FILE_n>` | Registered resource name of icon n — keep SHORT, e.g. `nv<slug><V>.svg` (`nvhomeL.svg`) | fresh per icon+color |
| `<VISUAL_ID_*>` | 20-hex ids for every visual container | fresh each |

All 20-hex names and GUIDs must be freshly generated. Icon SVGs are recolored by replacing `currentColor` with the required color **before** registering (one file per color variant actually used).

## SVG icon technique

- Icons live in `templates/icons/*.svg`, drawn on a 24×24 viewBox with `stroke="currentColor"` / `fill="currentColor"`.
- To use one: copy it, replace `currentColor` with the hex for that state, save as `<ReportName>.Report/StaticResources/RegisteredResources/<ICON_FILE_n>`, and add `{ "name": "<ICON_FILE_n>", "path": "<ICON_FILE_n>", "type": "Image" }` to the `RegisteredResources` package items in `definition/report.json` (create the package if missing; never remove existing items). Keep file names short — the full path must stay under Desktop's 256-char limit.
- Buttons reference the icon via their `icon` object: `"shapeType": "'custom'"` with a `ResourcePackageItem` expression plus a standalone `show: true` entry (see `templates/nav-button-visual.json` and the Schema gotchas below).

## Model conventions

- If any skill in this suite needs DAX measures, put them in a dedicated measure table named `_Measures` (organized into display folders by topic, e.g. `Navigation`, `Demand\YoY`, `_Internal\SVG`). Note: the bare name `Measures` is a **reserved word** in Power BI — Desktop refuses to load a table with that name.
- This skill itself creates NO measures — icons are registered SVG resources, not measure data URIs.

## File map (apply in this order)

1. For each icon+color actually used → recolored copy of [templates/icons/&lt;icon&gt;.svg](templates/icons/) into `StaticResources/RegisteredResources/<ICON_FILE_n>`, plus its item entry in `report.json` `resourcePackages` (package `RegisteredResources`).
2. [templates/landing-page.json](templates/landing-page.json) → `definition/pages/<LANDING_PAGE_NAME>/page.json` — landing page, hero, no rail.
3. [templates/hero-title-visual.json](templates/hero-title-visual.json) + [templates/hero-subtitle-visual.json](templates/hero-subtitle-visual.json) → text boxes on the landing page.
4. Per content page in `<PAGE_LIST>`: [templates/content-page.json](templates/content-page.json) → `definition/pages/<CONTENT_PAGE_NAME_n>/page.json` (skip creation if the page already exists — then only add rail/header visuals to it).
5. Per content page: [templates/header-band-visual.json](templates/header-band-visual.json) (rectangle, full width, `<HEADER_HEIGHT>`) and [templates/header-title-visual.json](templates/header-title-visual.json) (text box with the page name).
6. Per content page: [templates/nav-rail-visual.json](templates/nav-rail-visual.json) (rectangle, `<RAIL_WIDTH>` wide, full height, z-order above header).
7. Per content page × per nav target: [templates/nav-button-visual.json](templates/nav-button-visual.json) — actionButton with SVG icon fill, `pageNavigation` action pointing at the target page's section name, tooltip = target page's business question. The button for the page itself uses `<ICON_ACTIVE_COLOR>` icon + [templates/nav-active-pill-visual.json](templates/nav-active-pill-visual.json) behind it, and its action is disabled.
8. On the landing page × per content page: [templates/tile-button-visual.json](templates/tile-button-visual.json) — large actionButton tile (icon + page name + `<TILE_QUESTION_n>` as description text), `pageNavigation` action, laid out in a `<TILE_COLUMNS>`-column grid centered under the hero.
9. Update `definition/pages/pages.json`: add all new page names to `pageOrder`; set `activePageName` to `<LANDING_PAGE_NAME>`.

## Composition notes

- Reserve the far right of the header band for other skills (e.g., a filter-pane toggle from `slicer-pane-collapse`); leave ≥120 px clear.
- Other visual skills should place content below `<HEADER_HEIGHT>` and right of `<RAIL_WIDTH>` (content origin ≈ x=`<RAIL_WIDTH>`+16, y=`<HEADER_HEIGHT>`+16).
- Re-running the skill after adding a page: regenerate the nav buttons on every content page so the new target appears everywhere.

## Schema gotchas (do not simplify)

- **The navigation action object is named `visualLink`, under `visual.visualContainerObjects`.** There is NO `actionButton` object — the schema's allowed visualContainerObjects are: title, subTitle, divider, spacing, background, padding, lockAspect, general, border, dropShadow, **visualLink**, visualTooltip, stylePreset, visualHeader, visualHeaderTooltip. Put all action properties (`show`, `type: 'PageNavigation'`, `navigationSection`, `tooltip`) in ONE entry's `properties`, no selector.
- **Button object serialization (matches Desktop output — verified against real .pbip repos):**
  - `icon.shapeType` for a custom image is `'custom'`, NOT `'image'`.
  - For text/subText/fill/outline: the `show` property goes in its OWN entry with NO selector; all styled properties (text, fontColor, fontSize…) go in a second entry with `"selector": {"id": "default"}` (hover overrides in a `{"id": "hover"}` entry).
  - `fontSize` uses the `D` suffix (`14D`), not `L`.
  - Button rounded corners use `shape.roundEdge` (e.g. `15L`) with selector default — NOT `tileShape`/`rectangleRoundedCurve`.
  - **Shape visuals (rail, header band, pill): fill must be TWO entries** — `{"properties": {"show": true-literal}}` (no selector) + `{"properties": {"fillColor": ..., "transparency": "0D"}, "selector": {"id": "default"}}`. A single merged entry is IGNORED (renders theme-default blue). Rounding: `shape.tileShape: 'rectangle'` + `shape.roundEdge: NL` — `'rectangleRounded'`/`rectangleRoundedCurve` render as a giant pill. Verified against Desktop-generated shapes.
- **SVG icons work as RegisteredResources — but only with the exact Desktop serialization** (verified from a Desktop-saved button):
  - `icon.shapeType` = `'custom'`; `image.url.expr` = `{"ResourcePackageItem": {"PackageName": "RegisteredResources", "PackageType": 1, "ItemName": "<file>"}}`; register the file in report.json with `type: "Image"`.
  - The icon object MUST also include a separate `{"properties": {"show": {"expr": {"Literal": {"Value": "true"}}}}}` entry (no selector) or nothing renders.
  - Do NOT try measure-based data-URI icons on buttons (`image.url` bound to an ImageUrl measure) — Desktop does not render them for action buttons.
  - **Keep resource file names SHORT** (e.g. `nvhomeL.svg`): Desktop enforces a 256-char max full path on save; long generated names inside a deep project folder crash the save.

## Validation

1. The .pbip opens with no report definition errors; landing page is the active page.
2. Landing shows hero + one tile per content page; clicking a tile (Ctrl+click in Desktop) navigates to that page.
3. Every content page shows the header band with its title, and the rail with one icon per page; the current page's icon sits on an accent pill and does not navigate.
4. Hovering a rail icon or tile shows the target page's business question as tooltip.
5. Icons render crisply (SVG registered resources with short file names). If an icon is blank, confirm the icon object has the standalone `show: true` entry and the file is registered in report.json.
6. pages.json lists all pages exactly once; no orphan visual folders.

## Universal model conventions (apply in EVERY skill)

- **Every measure the skill creates MUST carry a TMDL description** (`/// text` line directly above the `measure` declaration): one or two plain-English sentences covering what it returns, key behavior, and the pattern source. Users may never run the measure-description skill, so descriptions must ship with the skill itself.
- **DAX table names ALWAYS in single quotes**: `'Dataset'[Product]`, `DISTINCT('Dataset'[Product])` ? never unquoted, even for single-word names.
- **Table naming**: dimension tables = `Dim_<Name>` (e.g. `Dim_Product`), fact tables = `Fact_<Name>`. Never `<Name>_Dim` or unprefixed.
- TMDL calc tables from `DISTINCT('T'[Col])`: column def needs `isNameInferred` + `sourceColumn: T[Col]` (qualified, unquoted in sourceColumn metadata only), no `dataType` line ? else "invalid column ID" on load.
