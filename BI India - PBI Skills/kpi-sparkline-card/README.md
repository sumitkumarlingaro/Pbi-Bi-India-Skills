# KPI Sparkline Card

Builds modern glow KPI cards for PBIP reports. Each KPI becomes a grouped white rounded card with conditional glow, an SVG icon, a Card (new) value, a previous-period reference label, and a smooth sparkline area chart.

## Design target
![Design target](chart.png)
The skill reproduces this layout - view the image before building.

## What it does

This skill creates one visual group per KPI and adds the supporting measures, resources, and optional slicers needed for the design.

- Adds a delta text measure and conditional-format color measure per KPI.
- Creates a rounded white shape whose glow color is measure-bound.
- Adds an SVG icon image from `StaticResources\RegisteredResources`.
- Adds a transparent `cardVisual` with the base KPI value and ▲/▼ reference label.
- Adds a smooth axis-free sparkline area chart at the bottom of each card.
- Optionally adds Year and Qtr/Month slicers with visual interactions for sparklines.

## When to use it

- You need compact executive KPI cards with trend context.
- You want conditional green/red glow and delta coloring by performance.
- You already have base measures and need previous month, quarter, or year comparison cards.
- You want sparklines that keep the full trend while drill slicers filter other visuals.
- You are editing a PBIP report using PBIR schema 2.11.0.

## Prerequisites

- PBIP project with PBIR format under `definition\pages` and report JSON schema 2.11.0.
- Calendar/date table marked as date table, with contiguous `Date` column and Year/Quarter/Month hierarchy.
- Relationship from the fact table date to the calendar table for `DATEADD`.
- Dedicated measure table such as `_Measures`; `Measures` is reserved.
- Base measures already exist for every KPI.
- Power BI Desktop is closed, or the user saves first, so Desktop does not overwrite file edits.

## What it creates

| Artifact | Type | Purpose |
|---|---|---|
| `<DELTA_MEASURE>` | Measure | Text measure returning ▲/▼ percent change or an en dash for blank. |
| `<CF_MEASURE>` | Measure | Hex color measure for glow and reference-label font color. |
| `<GROUP_ID>` | Visual group | Parent group for one KPI card. |
| `<SHAPE_ID>` | Shape visual | Rounded white card background with conditional glow. |
| `<IMAGE_ID>` | Image visual | Registered SVG icon displayed on the card. |
| `<CARD_ID>` | Card (new) visual | KPI value and previous-period reference label. |
| `<SPARKLINE_ID>` | Area chart visual | Smooth sparkline with axes, legend, markers, and labels hidden. |
| `<ICON_SVG>` | SVG resource | Registered icon file in `StaticResources\RegisteredResources`. |
| `<YEAR_SLICER_ID>` | Optional slicer visual | Year dropdown that filters everything including sparklines. |
| `<DRILL_SLICER_ID>` | Optional slicer visual | Qtr/Month hierarchy dropdown. |
| `visualInteractions` entries | Page setting | Sets Qtr/Month slicer to `NoFilter` for each sparkline. |
| `calendar-lookup.tmdl` output | Optional table | Calendar lookup table if no date table exists. |

## Setup questions

1. Which base measures should become KPI cards?
2. Should comparison be versus last month, quarter, or year?
3. Which page and x/y positions should be used?
4. What positive, negative, and accent colors should be used?
5. Which SVG icon should each KPI use?
6. Does the page already have Year and Qtr/Month slicers?

The agent asks setup questions one at a time and never assumes answers.

## How to use

```text
Create glow KPI sparkline cards for Total Sales and Total Demand.
Add KPI cards comparing each measure versus last month.
Build sparkline KPI cards and add Year and Qtr/Month slicers if missing.
```

The agent confirms the KPIs, period, layout, colors, icons, and slicer needs, then repeats the group templates per KPI.

## Files in this folder

| File | Purpose |
|---|---|
| `chart-2.png` | Full card row context image. |
| `chart.png` | Design target image to reproduce. |
| `SKILL.md` | Skill instructions, tokens, mechanism details, file map, and validation checklist. |
| `templates\calendar-lookup.tmdl` | Optional calendar lookup table template. |
| `templates\dim-table-distinct.tmdl` | Helper DISTINCT dimension table template. |
| `templates\drill-slicer.json` | Optional Qtr/Month hierarchy dropdown slicer template. |
| `templates\glow-bg-shape.json` | Rounded card background shape template with glow. |
| `templates\glow-group.json` | Parent visual group template. |
| `templates\icon-image.json` | Registered SVG image visual template. |
| `templates\icon-sample.svg` | Sample SVG icon resource template. |
| `templates\kpi-card-new.json` | Card (new) visual template with reference label. |
| `templates\measures-glow-kpi.tmdl` | Delta and conditional-format measure template. |
| `templates\sparkline-areachart.json` | Smooth sparkline area chart template. |
| `templates\visual-interactions.json` | Page interaction template for slicer-to-sparkline `NoFilter`. |
| `templates\year-slicer.json` | Optional Year dropdown slicer template. |

## Notes and limitations

- Base measures must already exist; the skill only adds delta and color-format measures.
- One card group is generated per KPI with fresh 20-hex visual IDs.
- SVG files must exist in `RegisteredResources` and be registered in `report.json`.
- The Qtr/Month slicer must not filter sparklines; merge `visualInteractions` entries for each sparkline.
- Delta measures return text and do not need format strings; color measures return hex strings only.
- Validate schema 2.11.0 JSON, unique IDs, fresh lineageTags, Desktop rendering, display units set to None, glow colors, slicer behavior, and no leftover `<TOKEN>` strings.
