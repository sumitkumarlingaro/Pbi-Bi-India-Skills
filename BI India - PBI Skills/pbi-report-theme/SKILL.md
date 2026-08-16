# pbi-report-theme

![Design target - reproduce this exact look](chart.png)

**`chart.png` is the design target.** View the image before building and match its layout, colors, labels and spacing exactly.

## Goal

Generate and register a complete, customizable Power BI report theme JSON for a PBIP project. The theme controls canvas background, visual "card" styling (rounded corners, soft shadow, light/dark surfaces), the categorical data color palette, semantic good/bad KPI colors, fonts, and per-visual defaults (cards, slicers, line/bar charts, matrices) so that every visual added later — by hand or by other skills — lands already styled and consistent. Re-running the skill with different answers restyles the whole report (including a light ⇄ dark switch) without touching any visual.json file.

## Prerequisites (confirm each with the user before applying)

1. An existing PBIP project saved in PBIR enhanced format. Ask the user for the project root path and verify `<ReportName>.Report/definition/report.json` exists.
2. Power BI Desktop recent enough to support report theme schema 2.114 or later.
3. No conflicting custom theme: if `themeCollection.customTheme` already exists in `report.json`, ask the user whether to overwrite it or abort. Never overwrite silently.

## Interactive setup questions — ask the user first

Ask these questions in order and wait for answers before resolving any token. Each answer fills tokens in the Token Table.

| # | Question | Choices | Fills tokens |
|---|---|---|---|
| Q1 | Light or dark theme? | `Light` (default) / `Dark` | Selects the entire Mode Preset column: `<CANVAS_COLOR>`, `<CARD_COLOR>`, `<TITLE_COLOR>`, `<LABEL_COLOR>`, `<GRIDLINE_COLOR>`, `<SECTION_COLOR>` |
| Q2 | Keep default brand colors or customize? | `Keep defaults` / user provides primary + accent hex | `<PRIMARY_COLOR>`, `<ACCENT_COLOR>` |
| Q3 | Keep the default 8-color data palette or provide your own? | `Keep` / custom list of up to 8 hex colors | `<DATA_COLOR_1>`..`<DATA_COLOR_8>` |
| Q4 | Semantic colors for good/bad (e.g., YoY up/down)? | `Green/Red defaults` / custom pair | `<GOOD_COLOR>`, `<BAD_COLOR>` |
| Q5 | Font family? | `Segoe UI` (safe on all machines) / custom font — warn that a custom font must be installed on every viewer machine | `<FONT_FAMILY>`, `<FONT_FAMILY_BOLD>` |
| Q6 | Corner radius and shadow strength? | `Soft` (15 px, subtle shadow — default) / `Sharp` (4 px, no shadow) / custom values | `<CORNER_RADIUS>`, `<SHADOW_BLUR>`, `<SHADOW_SPREAD>`, `<SHADOW_TRANSPARENCY>` |
| Q7 | Theme name? | free text, default `NovaTheme` | `<THEME_NAME>` |

## Mode presets (Q1)

| Token | Light | Dark |
|---|---|---|
| `<CANVAS_COLOR>` | #F5F7FA | #16181D |
| `<CARD_COLOR>` | #FFFFFF | #22252C |
| `<TITLE_COLOR>` | #1F3A5F | #E8EAF0 |
| `<LABEL_COLOR>` | #5C7185 | #A9B1BD |
| `<GRIDLINE_COLOR>` | #E3E8EF | #2E323B |
| `<SECTION_COLOR>` | #EDF1F6 | #1B1E24 |

Both modes share the same data palette and semantic colors unless the user customizes them. For dark mode, offer once to brighten the palette; keep the user's answer.

## Tokens

| Token | Meaning | Default |
|---|---|---|
| `<THEME_NAME>` | Theme display name (also drives the file name) | NovaTheme |
| `<PRIMARY_COLOR>` | Brand primary — titles, headers, emphasis | #1F3A5F |
| `<ACCENT_COLOR>` | First data color and interactive accents | #0E9594 |
| `<DATA_COLOR_1>`..`<DATA_COLOR_8>` | Categorical palette in order | #0E9594, #1F3A5F, #F2A104, #E4572E, #5C7185, #7CA982, #6B4E71, #8DA9C4 |
| `<GOOD_COLOR>` | Positive/growth semantic color | #00C01D |
| `<BAD_COLOR>` | Negative/decline semantic color | #E60707 |
| `<NEUTRAL_COLOR>` | Neutral semantic color | #8A8A8A |
| `<FONT_FAMILY>` | Body/label font | Segoe UI |
| `<FONT_FAMILY_BOLD>` | Title/header font | Segoe UI Semibold |
| `<CANVAS_COLOR>` | Page background | per Q1 |
| `<CARD_COLOR>` | Visual background ("card" surface) | per Q1 |
| `<TITLE_COLOR>` | Visual title text color | per Q1 |
| `<LABEL_COLOR>` | Axis/data label text color | per Q1 |
| `<GRIDLINE_COLOR>` | Chart gridline color | per Q1 |
| `<SECTION_COLOR>` | Secondary surface (header bars, slicer panel) | per Q1 |
| `<CORNER_RADIUS>` | Visual corner radius in px | 15 |
| `<SHADOW_BLUR>` | Card shadow blur | 15 |
| `<SHADOW_SPREAD>` | Card shadow spread | 3 |
| `<SHADOW_TRANSPARENCY>` | Card shadow transparency (0-100) | 70 |
| `<TITLE_SIZE>` | Title font size (pt) | 12 |
| `<LABEL_SIZE>` | Label font size (pt) | 9 |
| `<RR_FILE_NAME>` | Registered resource file name: `<THEME_NAME>` + 8 fresh lowercase hex chars + `.json` | NovaTheme1a2b3c4d.json |
| `<RR_FILE_NAME_NO_EXT>` | `<RR_FILE_NAME>` without the `.json` extension — used for the theme's internal `name` and the `themeCollection` pointer | NovaTheme1a2b3c4d |

`<RR_FILE_NAME>`'s hex suffix must be freshly generated for each run so Desktop does not serve a stale cached theme.

## File map (apply in this order)

1. [templates/theme.json](templates/theme.json) — create `<ReportName>.Report/StaticResources/RegisteredResources/<RR_FILE_NAME>` with every token substituted. The internal `"name"` property must equal `<RR_FILE_NAME>` without the `.json` extension.
2. Patch `<ReportName>.Report/definition/report.json` (edit, do not recreate):
   - Set `themeCollection.customTheme` to `{ "name": "<RR_FILE_NAME minus .json>", "reportVersionAtImport": <copy the same object used by the existing baseTheme, e.g. { "visual": "2.11.0", "report": "3.4.0", "page": "2.3.1" }>, "type": "RegisteredResources" }`. `reportVersionAtImport` is **required** — omitting it makes Desktop fail with "Required property 'reportVersionAtImport' was not included". Keep any existing `baseTheme` entry unchanged.
   - Under `resourcePackages`, find (or append) the package with `"type": "RegisteredResources"` and append `{ "name": "<RR_FILE_NAME>", "path": "<RR_FILE_NAME>", "type": "CustomTheme" }` to its `items`. Never remove existing items.
   - If a previous run of this skill registered an older theme file, ask the user whether to remove the superseded file and its item entry.

## Customization scope

- Re-running the skill with different answers overwrites only the theme file and the `themeCollection` pointer — visual.json files are never modified, so per-visual overrides made by other skills always survive and always win over theme defaults (theme = baseline, not enforcement).
- A light ⇄ dark switch is exactly a re-run with a different Q1 answer.

## Validation

1. Open the .pbip in Power BI Desktop — the report loads with no resource or theme errors.
2. View ▸ Themes shows the custom theme active; the page canvas renders `<CANVAS_COLOR>`.
3. Insert a brand-new card and a bar chart with no manual formatting: both inherit `<CARD_COLOR>` background, `<CORNER_RADIUS>` corners, the shadow, palette order `<DATA_COLOR_1..8>`, and `<FONT_FAMILY>`.
4. Existing visuals with explicit per-visual formatting keep their own formatting (theme does not override it).
5. Optional mode-switch test: re-run the skill choosing the other Q1 mode — canvas, cards, and label colors flip without any visual.json diff.

## Universal model conventions (apply in EVERY skill)

- **Every measure the skill creates MUST carry a TMDL description** (`/// text` line directly above the `measure` declaration): one or two plain-English sentences covering what it returns, key behavior, and the pattern source. Users may never run the measure-description skill, so descriptions must ship with the skill itself.
- **DAX table names ALWAYS in single quotes**: `'Dataset'[Product]`, `DISTINCT('Dataset'[Product])` ? never unquoted, even for single-word names.
- **Table naming**: dimension tables = `Dim_<Name>` (e.g. `Dim_Product`), fact tables = `Fact_<Name>`. Never `<Name>_Dim` or unprefixed.
- TMDL calc tables from `DISTINCT('T'[Col])`: column def needs `isNameInferred` + `sourceColumn: T[Col]` (qualified, unquoted in sourceColumn metadata only), no `dataType` line ? else "invalid column ID" on load.
