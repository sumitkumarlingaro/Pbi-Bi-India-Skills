# python-forecast-visual

## Goal

Adds a statistical time-series forecast to a report using two Power BI **Python visuals**: a
line chart showing history, a projected forward path and a shaded confidence band, plus a
companion detail table listing each forecast period with its interval and period-over-period
change. The model is Holt-Winters / ETS exponential smoothing fitted by `statsmodels`, with
additive vs multiplicative seasonality chosen automatically by AIC and a damped trend. A
what-if slicer lets the end user drag the forecast horizon and see the projection re-fit live.

The value is that Power BI's built-in forecast (Analytics pane) only works on a line chart,
cannot be placed in a table, gives no accuracy figure, and silently refuses to run on many
axis configurations. This skill gives a real forecast with published prediction intervals, a
backtested MAPE/RMSE printed in the subtitle, and full control over the model.

### Design Target
![Design target — reproduce this exact look](chart.png)
The output MUST visually match `chart.png` (layout, colors, fonts, spacing,
slicer arrangement, toggle styling). View this image with the view tool BEFORE building.

Note in the design target: the chart card sits above the detail table card, both are white
cards with rounded corners and a soft shadow, the horizon slicer and the filter slicer sit
above the chart on the page chrome, and the forecast segment is a dashed teal line with a
pale teal band while history is a solid navy line.

## Prerequisites (confirm each with the user before applying)

- **PBIP project** in TMDL + PBIR (enhanced report format) — this skill writes `.tmdl` and
  `definition/pages/**/visual.json` directly.
- **A Python environment Power BI Desktop can actually launch.** This is the single biggest
  failure point and it is NOT optional — see *Python environment* below. Run
  `templates/setup-python.ps1` and set the Python home BEFORE applying the skill.
- **A date/calendar table with a period label column** whose text can be parsed by a single
  `strftime` format — e.g. `"Jan 2018"` from `FORMAT([Date], "mmm yyyy")`. The column must be
  the granularity being forecast (month, quarter, week). If only a `Date` column exists, the
  skill can add the label column.
- **A base measure to forecast** (e.g. `Total Demand`, `Total Sales`) that aggregates cleanly
  over the chosen period grain.
- **A measures home table** (`_Measures` or similar) is NOT required — the what-if measure
  ships inside its own parameter table.
- **Enough history.** Minimum 4 periods to forecast at all; **at least `2 × season length`**
  (24 months for monthly data) before seasonality can be fitted. Below that the script silently
  falls back to a damped trend with no seasonality and says so in the subtitle.
- **Desktop only, unless a gateway is configured.** Python visuals do not render in the Power BI
  Service without a **personal gateway**. Confirm the user accepts this. They will not render in
  Power BI Embedded, Publish to web, or export to PDF/PowerPoint at all.

### Python environment (the cause of nearly every failure)

Power BI Desktop is extremely fussy about which interpreter it will launch. When it dislikes
one, the visual fails with a generic, undiagnosable message:

> The Python process ended unexpectedly, so the visual can't be displayed.

There is no traceback behind *See details*, because the interpreter dies at startup before any
script runs. Two causes account for essentially all of it:

1. **Python 3.12 or newer.** Desktop tops out at 3.11.
2. **Microsoft Store Python.** Its `python.exe` under `WindowsApps` is an app-execution alias
   Desktop cannot launch. **A venv created from Store Python fails too** — it still loads
   `pythonXX.dll` out of the ACL-restricted `WindowsApps` package, so the child process Desktop
   spawns is killed. This one is nasty because the venv looks like a completely normal
   interpreter at a completely normal path.

`templates/setup-python.ps1` handles all of this. It is idempotent, needs **no administrator
rights**, and:

- finds an interpreter Desktop can use, rejecting 3.12+, 32-bit, Store Python, and
  Store-based venvs (it follows `pyvenv.cfg` back to the base interpreter to catch the last one);
- if none is suitable, installs the **python.org embeddable zip** — no MSI, no UAC prompt, no
  Microsoft Store, so it works on a locked-down corporate machine;
- installs libraries **pinned to the versions the Power BI Service ships**, so Desktop and
  Service behave identically: `pandas==2.2.2`, `matplotlib==3.8.4`, `statsmodels==0.14.2`,
  `numpy==1.26.4`, `scipy==1.13.1`. Do not let pip resolve these freely — it pulls numpy 2.x,
  which is binary-incompatible with statsmodels 0.14.2;
- ends with a smoke test that emulates how Desktop runs a Python visual (Agg backend, DataFrame
  in, `plt.show()` redirected to `savefig`) and fits a real ETS model with prediction intervals.

Run it, then paste the path it prints into
**File > Options and settings > Options > Python scripting > Python home directory**, and
restart Desktop. It is the folder *containing* `python.exe` — note that the embeddable build
puts `python.exe` at the folder root, whereas a venv puts it under `Scripts\`.

```powershell
powershell -ExecutionPolicy Bypass -File templates\setup-python.ps1
```

Library drift shows up as **slowness** before it shows up as errors: on a mismatched
3.13 / numpy 2.x stack the ETS fits failed to converge and took ~36 s; on the pinned stack the
identical script fits in ~2 s. If a Python visual is mysteriously slow, suspect the library
stack before optimising the script.

## Setup questions — ask the user first (Step 0)

Ask via `ask_user`, one question at a time. Scan the model first and offer real candidates.

1. **Where should the forecast render?** — *Python visual only* (accept the Python dependency,
   analyst/Desktop use) / *native line-chart Analytics forecast* (no dependency, far less
   capable) / *both*. If the user needs the Service without a gateway, they cannot use this skill.
2. **Which forecasting model?** — *Holt-Winters / ETS exponential smoothing* (recommended;
   handles trend + seasonality, gives prediction intervals) / *ARIMA* / *linear trend*.
3. **Which measure should be forecast?** — list the real measures found in the model.
4. **What is the period grain?** — *monthly* / *quarterly* / *weekly* / *daily*. This sets
   `FREQ`, `SEASON_LEN` and `PERIOD_FMT` together; they must be consistent.
5. **How many periods ahead?** — a fixed number, or *user-controllable via a what-if slider*
   (recommended — ships the `Forecast Horizon` parameter table and slicer).
6. **Confidence band?** — *95%* / *80%* / *none*.
7. **Where should it go?** — *a new page with cloned chrome and a nav button* / *an existing page*.
   If a new page is chosen, follow up: **does the report have a landing/Home page?** If it does,
   the page must be reachable from BOTH navigation idioms — a rail button on every rail page AND
   a tile on the landing page. Scan for a tile page (a page of 380×220 `actionButton` visuals with
   no rail shape) and, if found, confirm the tile caption and tooltip with the user.
8. **Show backtest accuracy?** — *yes, MAPE + RMSE in the subtitle* (recommended) / *no*.
9. **Seasonality mode?** — *auto-select additive vs multiplicative by AIC* (recommended) /
   force one. Auto falls back to trend-only when history is shorter than `2 × season length`.
10. **Companion forecast detail table?** — yes/no. If yes, ask **which grain to break it down by**
    (e.g. Product, Category, Warehouse) — offer real columns from the model. The table forecasts
    each member of that grain **separately**, one row each.
11. **How many recent actual periods** should the detail table show beside the forecast columns?
    Default 6. Warn that history + horizon columns must fit the visual width: 24 months of history
    plus a 10-period horizon is 34 columns and is unreadable at 1484 px.
12. **Any filter slicer** to sit beside the horizon slicer (e.g. Category)? Offer real columns.

Confirm the period-label format explicitly: show the user two or three actual values from the
column (e.g. `Jan 2018`) and state the `PERIOD_FMT` that will be used (`%b %Y`).

## Tokens

| Token | Meaning | Example value |
|---|---|---|
| `<PERIOD_TABLE>` | Calendar/date table entity name | `Calendar_Lookup` |
| `<PERIOD_COLUMN>` | Period label column; must parse with `<PERIOD_FMT>` | `Month` |
| `<PERIOD_FMT>` | Python `strftime` format matching the label text | `%b %Y` |
| `<FREQ>` | pandas offset alias for the grain | `MS` (month start), `QS`, `W-MON`, `D` |
| `<SEASON_LEN>` | Periods in one seasonal cycle | `12` monthly, `4` quarterly, `52` weekly |
| `<MEASURES_TABLE>` | Home table of the measure being forecast | `_Measures` |
| `<VALUE_MEASURE>` | Measure to forecast | `Total Demand` |
| `<GRAIN_TABLE>` / `<GRAIN_COLUMN>` | Row grain of the detail table — one forecast per member | `Dim_Product` / `Product` |
| `<ACTUAL_COLUMNS>` | Recent actual period columns shown beside the forecast | `6` |
| `<MAX_ROWS>` | Max grain rows rendered; the rest are summarised away | `12` |
| `<TILE_ID>` | Fresh 20-char hex for the landing-page tile | `05a849a161044267a877` |
| `<PAGE_ID>` / `<PAGE_NAME>` | Target page id and its caption on the tile | `5c1e0d7b…` / `Demand Forecast` |
| `<TILE_TOOLTIP>` | Landing-page tile tooltip | `Where is demand heading next?` |
| `<NAV_ICON_TEAL>` | Registered name of the teal icon used on tiles | `nvforecastT.svg` |
| `<HORIZON_TABLE>` | What-if parameter table name | `Forecast Horizon` |
| `<HORIZON_COLUMN>` | Parameter column inside that table | `Forecast Horizon` |
| `<HORIZON_MEASURE>` | `SELECTEDVALUE` measure the visuals consume | `Forecast Horizon Value` |
| `<DEFAULT_HORIZON>` | Fallback + slicer start value | `6` |
| `<MAX_HORIZON>` | Upper bound of `GENERATESERIES` | `12` |
| `<HORIZON_SLICER_HEADER>` | Horizon slicer header text | `Forecast horizon (periods)` |
| `<ALPHA>` | 1 − confidence. `0.05` = 95% band | `0.05` |
| `<CHART_TITLE>` | Title drawn inside the chart script | `Demand Forecast` |
| `<TABLE_TITLE>` | Title drawn inside the table script | `Forecast detail` |
| `<COLOR_HISTORY>` | History line colour | `#1F3A5F` |
| `<COLOR_FORECAST>` | Forecast line + band colour | `#0E9594` |
| `<FILTER_TABLE>` / `<FILTER_COLUMN>` | Optional filter slicer field | `Dataset` / `Category` |
| `<SCRIPT_LITERAL>` | The whole Python script as a DAX single-quoted literal | see *Schema reference* |
| `<VISUAL_ID>` / `<SLICER_ID>` | Fresh 20-char lowercase hex per visual | `2abc6c7fe1754aee8797` |
| `<X>` `<Y>` `<Z>` `<WIDTH>` `<HEIGHT>` | Position/size; `tabOrder` = `<Z>` | `96` `250` `16000` `1484` `430` |
| `<LT_nn>` | Fresh GUID per lineageTag | `c716a2ad-fadf-47a4-a4af-721d8751e469` |
| `<PBI_ID>` | Fresh 32-char lowercase hex | `41715cc96f8b4136a2bee761e5a0db5c` |
| `<ICON_COLOR>` | Nav icon stroke; light `#EDF1F6`, active teal `#0E9594` | `#EDF1F6` |

`<FREQ>`, `<SEASON_LEN>` and `<PERIOD_FMT>` are a **matched set** — changing the grain means
changing all three. A `<PERIOD_FMT>` that does not match the real label text is the most common
silent failure: every row parses to `NaT`, and the visual renders the "Could not read the period
labels" message instead of a forecast.

## How the mechanism works (do not simplify)

**The data contract.** Power BI hands the script a pandas DataFrame named `dataset` whose
columns are the projections' `nativeQueryRef` values. Everything in the Values well arrives as
text or numbers with **no guaranteed row order**, and Power BI **de-duplicates rows** before
handing them over.

**Row order is never trusted.** The script parses `<PERIOD_COLUMN>` with
`pd.to_datetime(..., format=PERIOD_FMT)` and re-sorts by the parsed datetime. This is
load-bearing: relying on the order Power BI supplies produces a scrambled series and a garbage
forecast that still *looks* plausible. Verified by deliberately scrambling the test frame.

**Why the horizon arrives as a measure.** `<HORIZON_MEASURE>` is added to the Values well so
the slider value reaches Python at all — a slicer on a disconnected parameter table cannot
otherwise influence a script. Because it is a measure it repeats identically on every row, so
the script reads `.iloc[0]` and clamps it to 1..60.

**`asfreq` + `interpolate` is required, not cosmetic.** ETS needs a gap-free series with a real
frequency. `groupby().sum().sort_index().asfreq(FREQ)` inserts missing periods as NaN, and
`interpolate(limit_direction="both")` fills them. Without a set frequency, statsmodels cannot
extend the index into the future and `get_prediction` fails.

**`ETSModel`, not `ExponentialSmoothing`.** Only the state-space `ETSModel` produces genuine
prediction intervals via `get_prediction(...).summary_frame(alpha=ALPHA)` → `pi_lower`/`pi_upper`.
The older `ExponentialSmoothing` gives point forecasts only, so the confidence band would have to
be faked. Do not "simplify" this back.

**Model selection.** Fits `error="add", trend="add", damped_trend=True` with seasonal `"add"`
and, only when the series is strictly positive, `"mul"`; keeps the lower **AIC**. Multiplicative
seasonality is undefined for non-positive values, hence the guard. `damped_trend=True` stops the
trend extrapolating implausibly far on long horizons. When history is shorter than
`2 × SEASON_LEN`, seasonality cannot be identified and it falls back to `seasonal=None` — the
subtitle names whichever model actually won, so the user always knows.

**Lower bound clipping.** For a strictly positive series the lower interval is clipped at 0;
a negative lower bound on a demand forecast is meaningless. Deliberately NOT applied when the
series legitimately contains negatives.

**Backtest.** Holds out `min(max(horizon,3), max(1, n//4))` periods, refits on the remainder and
compares. MAPE skips zero actuals (division by zero); RMSE is reported alongside precisely
because MAPE is unstable near zero.

**`bail()` and the import guard — two layers of graceful failure.** Any Python visual whose
process dies shows the generic "process ended unexpectedly" error, which tells the user nothing.
So the script never lets that happen:

- `bail()` draws an explanatory message on the canvas and `sys.exit(0)` for *data* problems
  (empty frame, wrong columns, unparseable labels, too little history).
- The **import guard** wraps every import in `try/except ImportError` and, if anything is
  missing, paints "Python environment is not ready — missing library: X — run setup-python.ps1"
  on the canvas instead of crashing.

Both end with `plt.show()`, because Power BI captures the visual *only* from the final
`plt.show()` — a script that exits without it renders blank.

### The detail table forecasts every grain member separately

The table is not a breakdown of the chart's single total — it **pivots to a grid** (rows =
`<GRAIN_COLUMN>`, columns = periods) and fits its own model to each row, so each product carries
its own forecast. Recent actual columns sit on the left in the normal palette and the forecast
columns follow, shaded teal, so the boundary between fact and projection is unmistakable.

Three deliberate constraints keep this usable:

- **One fit per row, not four.** The chart compares additive vs multiplicative seasonality by AIC
  and then backtests, which is three or four fits. Doing that per row would multiply run time by
  the row count. The table tries additive seasonality, then trend-only, and stops at the first
  that converges — roughly 5 s for 7 products versus about 20 s for the full comparison.
- **A graceful ladder, never an exception.** A grain member can easily be all zeros, brand new, or
  too short to model. Rows fall back seasonal-naive → trailing mean → zeros. One unmodellable
  product must never take the whole visual down.
- **Rows are capped at `<MAX_ROWS>`, ordered by total.** The subtitle states "top N of M" when
  members are hidden, so a truncated grid can never be mistaken for the whole population. The
  `Total` row sums only the rows shown, for exactly that reason.

Column count is the real design limit: `<ACTUAL_COLUMNS>` + horizon must fit the visual width.
Six actual columns plus a 10-period horizon is already 17 columns at 1484 px. Values are rendered
compactly (`49.9M`, `183.5K`) because full digit groups do not fit.

### Navigation must cover every idiom in the report

A new page is only "added" once users can actually reach it. Reports commonly carry **two**
navigation idioms at once, and the skill must satisfy both:

- **Rail pages** — a 72 px shape at `(0,0,72,1080)` holding 44×44 buttons. Add one button at the
  next free `y` slot.
- **A landing/tile page** — no rail at all, just 380×220 `actionButton` tiles. Add one tile.

Checking for the rail and cloning a button onto "all pages" is not enough: on a tile landing page
that produces a stray floating button, and the tile that users actually look for is still missing.
Both were real defects during this build.

## Schema reference (verified)

Verified against the Desktop-generated projects in `Refrence Pbi project\` and the live
`August 2026 Challenge\End` testbed.

- `visualType` is **`"pythonVisual"`** (R scripts use `"scriptVisual"`).
- `visualContainerObjects` lives INSIDE the `visual` object, never at file root.
- The script and language live under `visual.objects.script[0].properties`:
  `source.expr.Literal.Value` = the script, `provider.expr.Literal.Value` = `'Python'`.
- **The script is a DAX single-quoted literal.** The whole script is wrapped in `'...'` and every
  internal apostrophe must be **doubled** (`'` → `''`). Newlines are real newlines inside the
  literal; `json.dumps` escapes them correctly. Safest practice: avoid apostrophes in the script
  entirely (the shipped scripts contain zero) *and* still implement the doubling in the injector.
  Always round-trip verify after writing: read the value back, strip the outer quotes, undouble,
  and assert it equals the source.
- Every field in the Values well is a `Values` projection; `nativeQueryRef` becomes the pandas
  column name, so it must match the script's `PERIOD_COL` / `VALUE_COL` / `HORIZON_COL` exactly.
- What-if parameter table: `extendedProperty ParameterMetadata` with `{"version": 3, "kind": 0}`,
  column `sourceColumn: [Value]`, `partition ... = calculated` with `GENERATESERIES(min,max,step)`.
- Numeric-range slicer: `objects.data[0].properties.mode` = `'Single'` plus `numericStart`, and
  an `objects.general[0].properties.filter` holding the initial selection. The literal is typed
  `D` (`10D`) because the parameter column is numeric — a mistyped literal throws no error, the
  slicer just silently starts unset.
- `dropShadow` keys are `show, position ('Outer'/'Inner'), preset ('BottomRight'/'Center'/
  'BottomCenter'), color, transparency, shadowBlur, shadowDistance, shadowSpread, angle`. There is
  **no `blur`** key — it is `shadowBlur`, and `position`/`preset` do not mean what their names
  suggest. Copy an existing block rather than reasoning about them.

> **Never hand-invent a formatting property name.** JSON validity does not imply schema validity —
> `json.load` accepts any key and Desktop only rejects it at open time ("An additional property 'x'
> was included in ..."). Both errors above were hit building this skill: an invented `blur` key and
> an invented `padding` block. Grep the project for a visual that already uses the block and clone
> its exact key set; if none exists, build it once in Desktop by hand, save, and read the JSON back.

**Python visual runtime limits:** static PNG at 72 DPI, no interactivity or tooltips, 150 000 row
input cap, 5-minute Desktop timeout, and the rendered image is the last `plt.show()` only.

## File map (apply in this order)

0. **Environment.** Run `templates/setup-python.ps1`; set the Python home in Desktop; restart
   Desktop. Do this FIRST — nothing below can be verified until Python works.
1. **Semantic model — parameter table.** Create
   `<SemanticModel>/definition/tables/<HORIZON_TABLE>.tmdl` from
   `forecast-horizon-table.tmdl`. Fresh GUID per `<LT_nn>`, fresh hex for `<PBI_ID>`.
   Omit entirely if the user chose a fixed horizon.
2. **Semantic model — registration.** Add `ref table '<HORIZON_TABLE>'` to `model.tmdl`.
3. **Report — page.** Create `definition/pages/<PAGE_ID>/page.json` (1920×1080, `FitToPage`),
   or reuse an existing page. If cloning chrome, copy every background/header/nav visual folder
   from the source page and give each a fresh visual id.
4. **Report — chart visual.** `python-visual.json` → `visuals/<CHART_ID>/visual.json`, with
   `<SCRIPT_LITERAL>` built from `forecast-chart.py` (tokens substituted, then escaped as a DAX
   literal). Position `96,250 1484×430`, z `16000`.
5. **Report — table visual.** The same `python-visual.json` → `visuals/<TABLE_ID>/visual.json`,
   with `<SCRIPT_LITERAL>` built from `forecast-table.py`. Position `96,700 1484×370`, z `15000`.
   This visual takes **four** projections, grain first:
   `<GRAIN_TABLE>.<GRAIN_COLUMN>`, period, value measure, horizon measure.
   Omit if the user declined the detail table.
6. **Report — horizon slicer.** `horizon-slicer.json` → `visuals/<HORIZON_SLICER_ID>/visual.json`.
   Omit if the horizon is fixed.
7. **Report — filter slicer.** `filter-slicer.json` → `visuals/<FILTER_SLICER_ID>/visual.json`.
   Omit if no filter field was chosen.
8. **Report — nav icons.** `nav-icon-light.svg` and `nav-icon-teal.svg` →
   `StaticResources/RegisteredResources/`, each registered in `definition/report.json` →
   `resourcePackages` → `RegisteredResources` as `{"name","path","type":"Image"}`.
9. **Report — registration.** Add the page to `pages.json` → `pageOrder`; optionally set
   `activePageName`.
10. **Report — nav rail.** Clone the nav button into each page that **has a nav rail** (a shape at
    `0,0,72,1080`), pointing `visualContainerObjects.visualLink[0].properties.navigationSection`
    at the new page id. Skip pages without a rail.
11. **Report — landing page tile.** If a landing/tile page exists, write `home-tile.json` →
    `pages/<HOME_PAGE_ID>/visuals/<TILE_ID>/visual.json` using the **teal** icon variant. Place it
    at the next free grid slot and **re-space the whole row** — tile rows are centred, so adding a
    tile changes the x of every tile in that row (3 tiles start at x=350, 4 tiles start at x=140,
    380 wide with 40 px gaps). Do not simply append at the end of the row.

## Composition notes

Canvas 1920×1080; nav rail 72 px; header 68 px; content starts at `x=96`, `y=90`.

- Horizon slicer `95,136 253×91`, filter slicer `348,95 253×131` — both on the chrome strip above
  the cards, backgrounds/borders/shadows off so they sit flat on the page background.
- Chart card `96,250 1484×430` (z 16000); detail table `96,700 1484×370` (z 15000).
- Both Python visuals are white cards: background `#FFFFFF`, border `#E0E5EC` radius `15`,
  `dropShadow` Outer/BottomRight `#1F3A5F` 85% transparency, `shadowBlur 12`, `shadowDistance 3`.
  The visual's own `title` is **off** — the title is drawn inside the Python figure so it can carry
  the dynamic model name and accuracy subtitle.
- Theme colours: history navy `#1F3A5F`, forecast teal `#0E9594`, labels `#5C7185`, gridlines
  `#EDF1F6`, table zebra `#F7F9FC`, **forecast column wash `#EAF7F5`**.
- The figure size in each script must match the visual's aspect ratio or the PNG is letterboxed:
  chart `figsize=(14.5, 4.4)` for 1484×430, table `figsize=(14.5, 3.6)` for 1484×370. Changing a
  visual's height means changing its `figsize` in the same commit.
- **Landing-page tile** (only if the report has one): 380×220 at the next free slot, teal icon
  variant, `iconSize 48D`, `topMargin 30L`, `roundEdge 15L`, white fill with `#EDF1F6` hover,
  `dropShadow` preset `Center` `shadowBlur 15L` `shadowSpread 3L` transparency `70L`. Tile rows are
  centred: 3 tiles start at x=350, 4 tiles start at x=140, 40 px gaps.
- **Interactions:** the filter slicer cross-filters the Python visuals normally — the script
  simply receives fewer rows and re-fits. The horizon slicer must NOT filter the value measure;
  it reaches the script only as its own measure column.
- **Nav rail check:** not every page has one. Landing/tile pages use a different navigation idiom
  and must not receive rail buttons — verify each target page has a shape at `0,0,72,1080` first.

## Validation

1. `json.load` every touched file; assert zero leftover `<TOKEN>` strings.
2. **Byte-check every touched file for a UTF-8 BOM** and strip it — PBIP requires UTF-8 without
   BOM, Desktop refuses to open the project otherwise, and `json.load` will NOT catch it.
3. **Round-trip the script literal:** read `source.expr.Literal.Value` back from the saved JSON,
   assert it starts and ends with `'`, undouble the internal quotes, and assert it equals the
   source `.py` exactly. Assert the script's last statement is `plt.show()`.
4. **Run the formatting-property sweep** — check whether the build introduced any
   `objects`/`visualContainerObjects` property key that appears nowhere else in the report.
   Compare individual **keys** scoped to the visuals just written; comparing whole key sets across
   all visuals produces dozens of false positives. For this skill the only legitimately new keys
   are `objects.script.source` and `objects.script.provider`.
5. **Navigation sweep** — every page given a nav button actually has the rail, AND the new page is
   reachable from the landing/tile page if the report has one. Resolve every tile's
   `navigationSection` against real page ids, and confirm the tile row is evenly spaced.
6. **Run both scripts headless before opening Desktop**, emulating Desktop's wrapper:
   `matplotlib.use("Agg")`, build a synthetic `dataset` DataFrame, monkeypatch `plt.show` to
   `savefig`, execute the script extracted *from the visual JSON* (not the source file — this
   verifies the escaping too), and view the PNG.
7. Test the **failure paths** explicitly: block `statsmodels` from importing and confirm the visual
   renders the "environment is not ready" message rather than dying; pass an empty frame and a
   too-short series and confirm `bail()` renders.
8. PBIP opens in Desktop with no errors and both visuals render.
9. Behaviour checks: drag the horizon slicer and confirm the projection lengthens **and the table
   gains forecast columns**; select a filter slicer value and confirm both re-fit; confirm the chart
   subtitle names the model and shows MAPE/RMSE; confirm the band widens with distance; confirm the
   table's forecast columns are shaded and its `Total` row sums only the visible rows.
10. **Navigation check in Desktop:** the new page is reachable from the rail on every rail page and
    from the landing page tile; no stray rail button appears on the landing page.
11. User verifies in Desktop and screenshots the result as `chart.png`.

## Universal model conventions (apply in EVERY skill)

- **DAX table names ALWAYS in single quotes**: `'Dataset'[Product]`, `DISTINCT('Dataset'[Product])` — never unquoted, even for single-word names.
- **Table naming**: dimension tables = `Dim_<Name>` (e.g. `Dim_Product`), fact tables = `Fact_<Name>`. Never `<Name>_Dim` or unprefixed.
- TMDL calc tables from `DISTINCT('T'[Col])`: column def needs `isNameInferred` + `sourceColumn: T[Col]` (qualified, unquoted in sourceColumn metadata only), no `dataType` line — else "invalid column ID" on load.
- Measure names ASCII-only (use `UNICHAR()` for arrows); color measures return hex literals only; `Measures` is reserved — use `_Measures`.
- **Every measure the skill creates MUST carry a TMDL description** (`/// text` line directly above the `measure` declaration): one or two plain-English sentences covering what it returns, key behavior (e.g. reset/filter semantics), and the pattern source. Users may never run the measure-description skill, so descriptions must ship with the skill itself.
- Period-over-period logic uses continuous Index columns (Month Index = Y*12+M, Quarter Index = Y*4+Q, Week Index = QUOTIENT(INT(date)-INT(DATE(2000,1,3)),7)) — never `Sort - 1` arithmetic (breaks at period boundaries).
