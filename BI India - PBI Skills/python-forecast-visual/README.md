# python-forecast-visual

A statistical time-series forecast rendered by two Power BI **Python visuals** — a line chart with a confidence band, plus a companion detail table. The model is Holt-Winters / ETS exponential smoothing fitted by `statsmodels`, with additive vs multiplicative seasonality chosen automatically by AIC, a damped trend, real prediction intervals, and a backtested MAPE/RMSE printed in the subtitle. A what-if slicer lets the end user drag the forecast horizon and watch the projection re-fit.

![Design target](chart.png)

## Why this exists

Power BI's built-in forecast (Analytics pane) is very limited: it works **only** on a line chart, cannot be placed in a table, reports no accuracy figure, exposes no model choice, and silently refuses to run on many axis configurations. There is no way to show a forecast table, and no way to tell a business user how far off the model has historically been.

This skill replaces it with a real forecast: published 95% (or 80%) prediction intervals, an explicit model name, a backtest score, and full control over seasonality — all themed to match the report.

## Requires Python — read this first

Power BI Desktop is very fussy about which interpreter it launches. When it dislikes one, you get a generic, undiagnosable error with no traceback:

> The Python process ended unexpectedly, so the visual can't be displayed.

Two causes account for almost all of it:

1. **Python 3.12 or newer.** Desktop tops out at 3.11.
2. **Microsoft Store Python** — its `python.exe` under `WindowsApps` is an app-execution alias Desktop cannot launch. **A venv built from Store Python fails too**, because it still loads its DLL from the restricted `WindowsApps` package. That one is nasty: the venv looks completely normal.

`templates/setup-python.ps1` solves this. It is idempotent and needs **no administrator rights**:

```powershell
powershell -ExecutionPolicy Bypass -File templates\setup-python.ps1
```

It finds a usable interpreter (rejecting 3.12+, 32-bit, Store Python and Store-based venvs), or installs the python.org **embeddable zip** — no MSI, no UAC, no Microsoft Store, so it works on a locked-down corporate machine. It then installs libraries pinned to the exact versions the **Power BI Service** ships, so Desktop and Service behave identically, and finishes with a smoke test that emulates how Desktop runs a Python visual.

Paste the path it prints into **File > Options > Python scripting > Python home directory** and restart Desktop.

> Library drift shows up as **slowness** before it shows up as errors. On a mismatched 3.13 / numpy 2.x stack the model failed to converge and took ~36 s; on the pinned stack the same script fits in ~2 s.

## What it does

- Adds a **`Forecast Horizon` what-if parameter table** (`GENERATESERIES`) plus a `SELECTEDVALUE` measure, so the horizon is user-controllable from a slicer.
- Builds a **forecast chart**: solid history line, dashed forecast line, shaded confidence band, a vertical "today" divider, and a subtitle naming the winning model and its backtest MAPE/RMSE.
- Builds a **forecast detail grid**: rows are a grain you choose (Product, Category, Warehouse…), columns are the recent actual months followed by the forecast months, shaded teal. **Each grain member is forecast separately**, so you can read one product's projection across the row, with a `Total` row underneath.
- Adds a horizon slicer and an optional filter slicer (e.g. Category) that cross-filters the forecast.
- Optionally creates a new page with cloned chrome and wires navigation into **both** idioms the report uses — a rail button on every rail page, and a tile on the landing/Home page.

## Prerequisites

- PBIP project (TMDL + PBIR), Power BI Desktop closed while files are edited.
- **A working Python environment** — see above. This is the main failure point.
- A date table with a **period label column** parseable by one `strftime` format (e.g. `Jan 2018` → `%b %Y`).
- A base measure to forecast that aggregates cleanly at the chosen grain.
- **Enough history**: 4 periods minimum, and at least `2 × season length` (24 months for monthly) before seasonality can be fitted. Below that it falls back to a trend-only model and says so.
- **Desktop only, unless a personal gateway is configured.** Python visuals do not render in the Service without one, and never render in Embedded, Publish to web, or PDF/PowerPoint export.

## Artifacts created

| Artifact | Type | Notes |
|---|---|---|
| `Forecast Horizon` | What-if parameter table | `GENERATESERIES(1, 12, 1)`, `ParameterMetadata` v3 |
| `Forecast Horizon Value` | Measure | `SELECTEDVALUE(..., 6)`; ships with a `///` description |
| Forecast chart | Python visual | History, forecast, confidence band, accuracy subtitle |
| Forecast detail grid | Python visual | Rows = chosen grain, columns = recent actuals + forecast months; one model per row |
| Horizon slicer | Slicer | Numeric `Single` mode, starts at the default horizon |
| Filter slicer | Slicer | Optional, e.g. Category |
| Nav icons | 2 SVGs | Light (rail) + teal (tiles / active) variants |
| Nav rail button | actionButton | Added to every page that has a rail |
| Landing page tile | actionButton | Added if the report has a Home/tile page; row is re-spaced |
| Demo page | Page | Cloned chrome |

## Gotchas

- **`FREQ`, `SEASON_LEN` and `PERIOD_FMT` are a matched set.** Changing the grain means changing all three. A `PERIOD_FMT` that does not match the real label text is the most common silent failure — every row parses to `NaT` and the visual renders an explanatory message instead of a forecast.
- **Row order from Power BI is not guaranteed**, and rows are de-duplicated. The script re-sorts by the parsed period; never rely on the incoming order.
- **The horizon must be in the Values well as a measure.** A slicer on a disconnected table cannot otherwise reach a Python script.
- `plt.show()` is **mandatory** as the last statement — Power BI captures only the final figure. No `plt.show()`, blank visual.
- The script is stored as a **DAX single-quoted literal**: internal apostrophes must be doubled. The shipped scripts deliberately contain none.
- Static PNG at 72 DPI — **no tooltips, no interactivity, no drill**. 150k row cap, 5-minute timeout.
- Multiplicative seasonality is only attempted on strictly positive series (it is undefined otherwise).
- `ETSModel` is used rather than `ExponentialSmoothing` because only it yields real prediction intervals. Do not "simplify" this.
- **The detail grid runs one fit per grain row**, so run time scales with row count (~5 s for 7 products). It deliberately skips the add-vs-mul comparison and the backtest that the chart does; rows are capped at `MAX_ROWS` by total, and the subtitle says "top N of M" when any are hidden.
- **Column count is the real limit** on the grid: actual columns + horizon must fit 1484 px. Six actuals plus a 10-period horizon is already 17 columns, rendered compactly (`49.9M`).
- **Navigation has two idioms.** Rail pages get a button; a landing/tile page gets a tile. Adding a tile re-spaces the whole centred row — do not just append one.

## Usage

Ask the agent, for example:

> Add a Python forecast of Total Demand to this report, monthly, with a 95% band and a slider for the horizon.

See `SKILL.md` for the full Step 0 question set, token table and file map.
