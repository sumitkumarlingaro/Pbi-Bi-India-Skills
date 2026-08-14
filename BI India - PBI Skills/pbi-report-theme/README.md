# Power BI Report Theme

Generates and registers a complete customizable Power BI report theme JSON for a PBIP project. The theme sets report-wide styling defaults without editing individual `visual.json` files.

## What it does

This skill creates a registered custom theme that becomes the styling baseline for the whole report.

- Controls canvas background, visual card surfaces, rounded corners, and shadow.
- Defines categorical data colors and semantic good/bad/neutral colors.
- Sets fonts and title, label, and gridline colors.
- Provides defaults for cards, slicers, line/bar charts, and matrices.
- Registers the theme as a `RegisteredResources` custom theme.
- Re-running can restyle the report, including light/dark mode, without touching visual JSON.

## When to use it

- You want a consistent Power BI report style before adding visuals.
- You need a light or dark theme for a PBIP report.
- You want future visuals to inherit card, chart, slicer, and matrix defaults.
- You need to switch report mode or brand colors without rewriting visuals.

## Prerequisites

- Existing PBIP project saved in PBIR enhanced format.
- Verified `<ReportName>.Report\definition\report.json` exists.
- Power BI Desktop recent enough to support report theme schema 2.114 or later.
- If `themeCollection.customTheme` already exists in `report.json`, the user must choose overwrite or abort; never overwrite silently.

## What it creates

| Artifact | Type | Purpose |
|---|---|---|
| `<RR_FILE_NAME>` | Theme JSON resource | Generated theme file in `StaticResources\RegisteredResources`. |
| `<RR_FILE_NAME_NO_EXT>` | Theme internal name | Used for the theme `"name"` and `themeCollection` pointer. |
| `themeCollection.customTheme` | Report metadata | Points the report at the registered custom theme. |
| RegisteredResources package item | Report resource entry | Adds `{ "type": "CustomTheme" }` for the theme file. |
| `<CANVAS_COLOR>` | Theme entry | Sets page background by light or dark mode preset. |
| `<CARD_COLOR>` | Theme entry | Sets visual card surface color. |
| `<PRIMARY_COLOR>` and `<ACCENT_COLOR>` | Theme entries | Set brand emphasis and interactive accent colors. |
| `<DATA_COLOR_1>`..`<DATA_COLOR_8>` | Theme entries | Set categorical palette order. |
| `<GOOD_COLOR>`, `<BAD_COLOR>`, `<NEUTRAL_COLOR>` | Theme entries | Set semantic KPI colors. |
| `<FONT_FAMILY>` and `<FONT_FAMILY_BOLD>` | Theme entries | Set body and title/header fonts. |
| `<CORNER_RADIUS>` and shadow tokens | Theme entries | Set visual card rounding and shadow strength. |

## Setup questions

The agent asks these one at a time and never assumes answers.

1. Should the theme use Light mode or Dark mode?
2. Should default brand colors be kept, or should custom primary and accent hex colors be used?
3. Should the default 8-color data palette be kept, or should a custom list be provided?
4. Should default green/red semantic colors be used, or should a custom good/bad pair be used?
5. Which font family should be used, with `Segoe UI` as the safe default?
6. Which corner radius and shadow strength should be used: Soft, Sharp, or custom?
7. What theme name should be used, with `NovaTheme` as the default?

## How to use

```text
Create a light Power BI report theme for this PBIP using the default palette.
Register a dark report theme with custom primary and accent colors.
Switch this report theme from light mode to dark mode.
```

The agent gathers theme choices, writes the registered theme JSON, patches `report.json`, and validates that Desktop can load the theme.

## Files in this folder

| File | Purpose |
|---|---|
| `SKILL.md` | Skill instructions, mode presets, token table, file map, and validation rules. |
| `theme.json` | Custom report theme JSON template. |

## Notes and limitations

- The skill edits the theme file and `themeCollection` pointer; it does not modify any `visual.json` file.
- Per-visual overrides survive and win over theme defaults.
- A light/dark switch is a re-run with a different Q1 answer.
- Custom fonts must be installed on every viewer machine.
- `<RR_FILE_NAME>` must include a fresh lowercase hex suffix so Desktop does not serve a stale cached theme.
- `reportVersionAtImport` is required in `themeCollection.customTheme`.
- Never remove existing `resourcePackages` items while adding the custom theme.
- Validate that Desktop opens without theme errors and that new cards and bar charts inherit the expected theme defaults.
