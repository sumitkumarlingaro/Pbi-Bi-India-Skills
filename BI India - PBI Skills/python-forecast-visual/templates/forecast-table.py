import sys

# Import guard. If the interpreter Power BI is pointed at lacks a library, render a
# readable instruction inside the visual instead of letting the process die with the
# undiagnosable "The Python process ended unexpectedly" error.
try:
    import numpy as np
    import pandas as pd
    import matplotlib
    import matplotlib.pyplot as plt
    from statsmodels.tsa.exponential_smoothing.ets import ETSModel
except ImportError as _err:
    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except ImportError:
        raise _err
    _name = getattr(_err, "name", None) or "a required library"
    _fig, _ax = plt.subplots(figsize=(14.5, 3.6))
    _ax.axis("off")
    _ax.text(
        0.5, 0.5,
        "Python environment is not ready.\n\n"
        "Missing library: " + str(_name) + "\n\n"
        "Run setup-python.ps1 from the skill folder, then set\n"
        "File > Options and settings > Options > Python scripting >\n"
        "Python home directory to the path it prints,\n"
        "and restart Power BI Desktop.",
        ha="center", va="center", fontsize=12, color="#B03A2E",
        linespacing=1.6,
    )
    plt.tight_layout()
    plt.show()
    sys.exit(0)

GRAIN_COL   = "<GRAIN_COLUMN>"
PERIOD_COL  = "<PERIOD_COLUMN>"
VALUE_COL   = "<VALUE_MEASURE>"
HORIZON_COL = "<HORIZON_MEASURE>"
PERIOD_FMT  = "<PERIOD_FMT>"
FREQ        = "<FREQ>"
SEASON_LEN  = <SEASON_LEN>
DEF_HORIZON = <DEFAULT_HORIZON>
N_ACTUAL    = <ACTUAL_COLUMNS>
MAX_ROWS    = <MAX_ROWS>
TITLE       = "<TABLE_TITLE>"
C_HIST  = "<COLOR_HISTORY>"
C_FC    = "<COLOR_FORECAST>"
C_LABEL = "#5C7185"
C_ROW   = "#F7F9FC"
C_FCBG  = "#EAF7F5"

plt.rcParams["font.family"] = ["Segoe UI", "DejaVu Sans"]


def bail(msg):
    fig, ax = plt.subplots(figsize=(14.5, 3.6))
    ax.axis("off")
    ax.text(0.5, 0.5, msg, ha="center", va="center", fontsize=13, color=C_LABEL, wrap=True)
    plt.tight_layout()
    plt.show()
    sys.exit(0)


def compact(v):
    if v is None or (isinstance(v, float) and (np.isnan(v) or np.isinf(v))):
        return ""
    a = abs(v)
    if a >= 1e9:
        return "%.1fB" % (v / 1e9)
    if a >= 1e6:
        return "%.1fM" % (v / 1e6)
    if a >= 1e3:
        return "%.0fK" % (v / 1e3)
    return "%.0f" % v


df = dataset.copy()
missing = [c for c in (GRAIN_COL, PERIOD_COL, VALUE_COL) if c not in df.columns]
if df.empty or missing:
    bail("Add the grain column, the period column and the value measure to the Values well "
         "of this visual. Missing: " + ", ".join(missing))

horizon = DEF_HORIZON
if HORIZON_COL in df.columns:
    h = pd.to_numeric(df[HORIZON_COL], errors="coerce").dropna()
    if len(h):
        horizon = int(h.iloc[0])
horizon = max(1, min(horizon, 12))

# Row order from Power BI is not guaranteed, so the period is parsed and sorted.
df["_p"] = pd.to_datetime(df[PERIOD_COL], format=PERIOD_FMT, errors="coerce")
df = df.dropna(subset=["_p"])
if df.empty:
    bail("Could not read the period labels. Check that PERIOD_FMT matches the period column format.")

df[VALUE_COL] = pd.to_numeric(df[VALUE_COL], errors="coerce")
wide = df.pivot_table(index=GRAIN_COL, columns="_p", values=VALUE_COL,
                      aggfunc="sum", fill_value=0.0).sort_index(axis=1)

# Gap-free monthly index; ETS cannot extend an index with no frequency.
full = pd.date_range(wide.columns.min(), wide.columns.max(), freq=FREQ)
wide = wide.reindex(columns=full, fill_value=0.0)
n = wide.shape[1]
if n < 4:
    bail("Not enough history to forecast. Need at least 4 periods, found %d." % n)

total_rank = wide.sum(axis=1).sort_values(ascending=False)
shown = list(total_rank.index[:MAX_ROWS])
hidden = len(total_rank) - len(shown)

future = pd.date_range(full[-1] + pd.tseries.frequencies.to_offset(FREQ), periods=horizon, freq=FREQ)
seasonal_ok = n >= 2 * SEASON_LEN


def forecast_row(vals):
    s = pd.Series(vals, index=full, dtype="float64")
    if s.abs().sum() == 0:
        return np.zeros(horizon)
    positive = bool((s > 0).all())
    # One fit per row: additive seasonality only when there is enough history.
    # Comparing add vs mul per row would multiply run time by the row count.
    for sea in (["add", None] if seasonal_ok else [None]):
        try:
            res = ETSModel(s, error="add", trend="add", damped_trend=True, seasonal=sea,
                           seasonal_periods=SEASON_LEN if sea else None).fit(disp=False)
            out = np.asarray(res.forecast(horizon), dtype="float64")
            if np.all(np.isfinite(out)):
                return np.clip(out, 0, None) if positive else out
        except Exception:
            pass
    # Last resort: seasonal naive, else the trailing mean.
    if seasonal_ok:
        return np.asarray([s.iloc[-SEASON_LEN + (i % SEASON_LEN)] for i in range(horizon)])
    return np.repeat(float(s.iloc[-min(3, n):].mean()), horizon)


fc = {g: forecast_row(wide.loc[g].values) for g in shown}

act_cols = list(full[-N_ACTUAL:])
head = [GRAIN_COL] + [c.strftime(PERIOD_FMT) for c in act_cols] + \
       [c.strftime(PERIOD_FMT) for c in future]
n_act = len(act_cols)

rows = []
for g in shown:
    rows.append([str(g)] + [compact(float(wide.loc[g, c])) for c in act_cols] +
                [compact(float(v)) for v in fc[g]])
if len(shown) > 1:
    rows.append(["Total"] + [compact(float(wide[c].loc[shown].sum())) for c in act_cols] +
                [compact(float(sum(fc[g][i] for g in shown))) for i in range(horizon)])

fig, ax = plt.subplots(figsize=(14.5, 3.6), dpi=110)
fig.patch.set_facecolor("white")
ax.axis("off")

sub = "actual to %s, forecast %s onward" % (full[-1].strftime(PERIOD_FMT), future[0].strftime(PERIOD_FMT))
if hidden > 0:
    sub += "  |  top %d of %d by total, remainder not shown" % (len(shown), len(total_rank))
ax.set_title(TITLE, color=C_HIST, fontsize=13, fontweight="bold", loc="left", pad=20)
ax.text(0, 1.045, sub, transform=ax.transAxes, color=C_LABEL, fontsize=9, va="bottom")

tbl = ax.table(cellText=rows, colLabels=head, cellLoc="right", loc="upper center")
tbl.auto_set_font_size(False)
tbl.set_fontsize(9)
tbl.scale(1, 1.42)

ncol = len(head)
grain_w = 0.16
other_w = (1.0 - grain_w) / (ncol - 1)
total_row = len(rows) if len(shown) > 1 else -1

for (r, c), cell in tbl.get_celld().items():
    cell.set_linewidth(0)
    cell.set_edgecolor("white")
    cell.set_width(grain_w if c == 0 else other_w)
    forecast_col = c > n_act
    if r == 0:
        cell.set_facecolor(C_FCBG if forecast_col else "white")
        cell.set_text_props(color=C_FC if forecast_col else C_LABEL, fontweight="bold")
        cell.visible_edges = "B"
        cell.set_linewidth(1.2)
        cell.set_edgecolor(C_HIST)
    else:
        cell.set_facecolor(C_FCBG if forecast_col else (C_ROW if r % 2 == 0 else "white"))
        cell.set_text_props(color=C_FC if forecast_col else C_HIST)
        if forecast_col:
            cell.set_text_props(fontweight="bold")
        if r == total_row:
            cell.set_text_props(fontweight="bold", color=C_HIST)
            cell.visible_edges = "T"
            cell.set_linewidth(1.0)
            cell.set_edgecolor("#D6DEE8")
    if c == 0:
        cell.set_text_props(ha="left")
        cell._text.set_x(0.03)

plt.tight_layout()
plt.show()
