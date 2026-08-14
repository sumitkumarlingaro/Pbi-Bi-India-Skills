# Page Layout Navigation

Creates an app-like navigation shell for a PBIP report: a landing page, SVG tile buttons, a repeated left navigation rail, and a consistent page header. It uses registered SVG resources, so no marketplace visuals or model measures are required.

## Design target
![Design target](chart.png)
The skill reproduces this layout - view the image before building.

## What it does

This skill turns a PBIR enhanced report into a navigable report application with a landing page and content-page chrome.

- Adds a landing page with hero title, subtitle, and one tile per content page.
- Adds a slim left rail or top bar navigation pattern, with left rail as the default.
- Adds a header band and page title to each content page.
- Registers recolored SVG icons as `RegisteredResources`.
- Adds page-navigation actions and business-question tooltips.
- Updates `definition\pages\pages.json` so the landing page is active.

## When to use it

- You want a Power BI report to feel like an application.
- You need a landing page that routes users to report sections.
- You want a repeated navigation rail with active-page highlighting.
- You need SVG icon navigation without marketplace visuals.
- You are adding or regenerating navigation after adding pages.

## Prerequisites

- Existing PBIP project in PBIR enhanced format with a `definition\pages\` folder.
- Confirmed list of content pages, in order: page name, SVG icon, and one-line business question for each.
- Existing pages or confirmation that the skill should create empty content pages.
- A registered custom theme is recommended, but not required.
- Power BI Desktop recent enough for PBIR visual schema 2.11.0 and SVG registered-resource image fills.

## What it creates

| Artifact | Type | Purpose |
|---|---|---|
| `<LANDING_PAGE_NAME>` | Page folder | Landing page with hero text and tile buttons. |
| `<CONTENT_PAGE_NAME_n>` | Page folder | Empty content page when a requested page does not already exist. |
| RegisteredResources package items | Report resource entries | Registers recolored SVG icon files in `definition\report.json`. |
| `<ICON_FILE_n>` | SVG image resource | Short registered icon file name for each icon/color variant used. |
| Hero title and subtitle visuals | Text box visuals | Display `<HERO_TITLE>` and `<HERO_SUBTITLE>` on the landing page. |
| Header band visual | Shape visual | Adds a consistent full-width header band to content pages. |
| Header title visual | Text box visual | Displays the content page name. |
| Nav rail visual | Shape visual | Adds the repeated rail background. |
| Nav button visuals | Action button visuals | Navigate to target pages with SVG icons and tooltips. |
| Nav active pill visual | Shape visual | Highlights the current page's rail icon. |
| Tile button visuals | Action button visuals | Navigate from the landing page to content pages. |
| `definition\pages\pages.json` entries | Report page metadata | Adds new page names to `pageOrder` and sets the landing page active. |

## Setup questions

The agent asks these one at a time and never assumes answers.

1. Which pages should appear in nav order, including name, icon, and business question?
2. Should the navigation use the default left rail or a top bar?
3. Should rail colors come from the theme or custom colors?
4. What landing hero title and subtitle should be used?
5. How many tile grid columns should be used: 3 by default, 2, or 4?
6. What page size should be used: 1280×720 by default, 1920×1080, or custom?

## How to use

```text
Add an app-style landing page and left navigation rail to this PBIP report.
Create navigation for Sales, Product, Warehouse, and Glossary pages with SVG icons.
Regenerate the navigation rail after adding a new Demand Trends page.
```

The agent gathers setup answers, registers SVG resources, writes page and visual JSON, and validates the PBIP structure.

## Files in this folder

| File | Purpose |
|---|---|
| `chart.png` | Primary design target image. |
| `chart-2.png` | Additional design image present in the skill folder. |
| `SKILL.md` | Skill instructions, tokens, schema gotchas, and validation rules. |
| `templates\landing-page.json` | Landing page template. |
| `templates\content-page.json` | Content page template. |
| `templates\hero-title-visual.json` | Hero title text visual template. |
| `templates\hero-subtitle-visual.json` | Hero subtitle text visual template. |
| `templates\header-band-visual.json` | Header band shape template. |
| `templates\header-title-visual.json` | Header title text visual template. |
| `templates\nav-rail-visual.json` | Navigation rail shape template. |
| `templates\nav-button-visual.json` | SVG page-navigation button template. |
| `templates\nav-active-pill-visual.json` | Active-page pill shape template. |
| `templates\tile-button-visual.json` | Landing-page tile button template. |
| `templates\icons\bars.svg` | Built-in SVG icon template. |
| `templates\icons\glossary.svg` | Built-in SVG icon template. |
| `templates\icons\home.svg` | Built-in SVG icon template. |
| `templates\icons\map.svg` | Built-in SVG icon template. |
| `templates\icons\product.svg` | Built-in SVG icon template. |
| `templates\icons\pulse.svg` | Built-in SVG icon template. |
| `templates\icons\trend.svg` | Built-in SVG icon template. |
| `templates\icons\warehouse.svg` | Built-in SVG icon template. |

## Notes and limitations

- This skill creates no DAX measures; icons are registered SVG resources, not measure data URIs.
- All 20-hex names and GUIDs must be freshly generated.
- Keep registered icon file names short because Desktop enforces a 256-character full-path limit.
- Do not simplify the `visualLink`, action button, shape fill, or SVG serialization patterns.
- Leave at least 120 px clear on the far right of the header band for other skills.
- Validate that the PBIP opens, landing page is active, navigation works, tooltips show business questions, icons render, and no pages or visual folders are orphaned.
