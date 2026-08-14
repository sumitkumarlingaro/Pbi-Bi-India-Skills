# Slicer Pane Collapse

Adds an app-style collapsible filter pane to Power BI report pages. A funnel button opens a panel of slicers, and a close button hides it while slicer selections persist.

## Design target
![Design target](chart.png)
The skill reproduces this layout - view the image before building.

## What it does

Creates per-page PBIR visuals and bookmarks that toggle only display state for a slicer panel.

- Adds a header funnel toggle button that opens the pane.
- Adds a rounded panel background, title, close button, and one slicer per selected field.
- Creates open and closed bookmarks for each page.
- Uses bookmark options that target only panel visuals and suppress data changes.
- Keeps slicer selections alive across open and close actions.
- Supports closed or open default page state.

## When to use it

- Add a reusable filter pane to existing PBIR report pages.
- Hide slicers until users need them without moving content visuals.
- Preserve slicer selections when a pane is collapsed and reopened.
- Pair with a page header layout that reserves right-edge space for the toggle.

## Prerequisites

- A PBIP project in PBIR format with `definition\pages\...`; get the exact `.Report` folder path.
- Existing pages that will receive the pane.
- Model fields already exist for the slicers; the agent asks which table and columns to use.
- A registered custom theme is recommended but not required.
- If present, theme colors can be reused as token defaults.

## What it creates

| Artifact | Type | Purpose |
|---|---|---|
| `<ICON_FILE_FUNNEL>` | Registered SVG resource | Funnel icon for the toggle button. |
| `<ICON_FILE_CLOSE>` | Registered SVG resource | Close icon for the pane. |
| `filter-toggle-button.json` visual | PBIR visual | Always-visible header button targeting the open bookmark. |
| `panel-background.json` visual | PBIR visual | Rounded panel card overlay. |
| `panel-title.json` visual | PBIR visual | `Filters` title text box. |
| `close-button.json` visual | PBIR visual | Close button targeting the closed bookmark. |
| `slicer-visual.json` visuals | PBIR visuals | One slicer per selected field, stacked inside the panel. |
| `<BOOKMARK_OPEN_n>` | Bookmark | Shows panel visuals. |
| `<BOOKMARK_CLOSED_n>` | Bookmark | Hides panel visuals. |
| `definition\bookmarks\bookmarks.json` | Bookmark metadata | Registers the generated bookmark names. |
| `report.json` resource package items | Report metadata | Registers recolored SVG icon resources. |

## Setup questions

1. Which existing pages should receive the filter pane.
2. Which fields become slicers, as table.column values, up to about five.
3. Panel side and width: right 300 px by default, left, or custom.
4. Panel style: card or flat.
5. Default state on page load: closed or open.
6. Colors: reuse theme by default or provide custom hex values.

The agent asks these questions one at a time, fills the tokens, and never assumes answers.

## How to use

```text
Add a collapsible slicer pane to my report pages using Product, Region, and Year slicers.
Create a right-side filter pane that opens from a funnel button and loads closed by default.
Add slicer-pane-collapse to the pages created by my navigation layout.
```

The skill writes icons, visuals, bookmarks, and bookmark metadata, then validates the open/close behavior and selection persistence.

## Files in this folder

| File | Purpose |
|---|---|
| `chart.png` | Design target image for layout, colors, labels, and spacing. |
| `SKILL.md` | Skill instructions, prerequisites, tokens, mechanism, schema notes, file map, and validation. |
| `templates\bookmark-closed.json` | Closed-state bookmark template. |
| `templates\bookmark-open.json` | Open-state bookmark template. |
| `templates\bookmarks-metadata.json` | Bookmark metadata file template. |
| `templates\close-button.json` | Close button visual template. |
| `templates\filter-toggle-button.json` | Funnel toggle button visual template. |
| `templates\panel-background.json` | Rounded panel background visual template. |
| `templates\panel-title.json` | Panel title visual template. |
| `templates\slicer-visual.json` | Slicer visual template used once per selected field. |
| `templates\icons\close.svg` | Source close icon SVG recolored during implementation. |
| `templates\icons\funnel.svg` | Source funnel icon SVG recolored during implementation. |

## Notes and limitations

- Bookmarks must capture only visibility for panel visuals, never slicer data or the toggle button.
- `suppressData` is required so slicer selections survive open and close.
- Both bookmarks must list the same panel visuals in `visualContainers` and `targetVisualNames`.
- Closed default state also requires `isHidden: true` on panel visual JSON files.
- The panel overlays content at z >= 1000; content visuals do not move.
- Skills that add slicers later must update both bookmarks so the new slicer participates in collapse.
- Validate Desktop loading, bookmark presence, Ctrl+click open/close behavior, selection persistence, closed-state loading, and page filtering while closed.
