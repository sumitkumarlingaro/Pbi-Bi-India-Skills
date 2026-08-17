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
    _fig, _ax = plt.subplots(figsize=(14.5, 3.2))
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

PERIOD_COL  = "<PERIOD_COLUMN>"
VALUE_COL   = "<VALUE_MEASURE>"
HORIZON_COL = "<HORIZON_MEASURE>"
PERIOD_FMT  = "<PERIOD_FMT>"
FREQ        = "<FREQ>"
SEASON_LEN  = <SEASON_LEN>
ALPHA       = <ALPHA>
DEF_HORIZON = <DEFAULT_HORIZON>
TITLE       = "<TABLE_TITLE>"
C_HIST  = "<COLOR_HISTORY>"
C_FC    = "<COLOR_FORECAST>"
C_LABEL = "#5C7185"
C_ROW   = "#F7F9FC"

plt.rcParams["font.family"] = ["Segoe UI", "DejaVu Sans"]


def bail(msg):
    fig, ax = plt.subplots(figsize=(14.5, 3.2))
    ax.axis("off")
    ax.text(0.5, 0.5, msg, ha="center", va="center", fontsize=13, color=C_LABEL, wrap=True)
    plt.tight_layout()
    plt.show()
    sys.exit(0)


df = dataset.copy()
if df.empty or PERIOD_COL not in df.columns or VALUE_COL not in df.columns:
    bail("Add the period column and the value measure to the Values well of this visual.")

horizon = DEF_HORIZON
if HORIZON_COL in df.columns:
    h = pd.to_numeric(df[HORIZON_COL], errors="coerce").dropna()
    if len(h):
        horizon = int(h.iloc[0])
horizon = max(1, min(horizon, 60))

df["_p"] = pd.to_datetime(df[PERIOD_COL], format=PERIOD_FMT, errors="coerce")
df = df.dropna(subset=["_p"])
if df.empty:
    bail("Could not read the period labels. Check that PERIOD_FMT matches the period column format.")

s = df.groupby("_p")[VALUE_COL].sum().sort_index().asfreq(FREQ)
s = s.interpolate(limit_direction="both")
n = len(s)
if n < 4:
    bail("Not enough history to forecast. Need at least 4 periods, found %d." % n)

positive = bool((s > 0).all())
seasonal_ok = n >= 2 * SEASON_LEN


def fit(seasonal):
    return ETSModel(s, error="add", trend="add", damped_trend=True,
                    seasonal=seasonal,
                    seasonal_periods=SEASON_LEN if seasonal else None).fit(disp=False)


cands = []
if seasonal_ok:
    for sea in (["add", "mul"] if positive else ["add"]):
        try:
            cands.append((fit(sea), sea))
        except Exception:
            pass
if not cands:
    try:
        cands.append((fit(None), "none"))
    except Exception:
        bail("The forecast model could not be fitted to this data.")
res, _sea = min(cands, key=lambda t: t[0].aic)

sf = res.get_prediction(start=n, end=n + horizon - 1).summary_frame(alpha=ALPHA)
fc = sf["mean"]
lo = sf["pi_lower"] if "pi_lower" in sf else fc
hi = sf["pi_upper"] if "pi_upper" in sf else fc
if positive:
    lo = lo.clip(lower=0)

last_actual = float(s.iloc[-1])
py = s.reindex(fc.index - pd.DateOffset(months=SEASON_LEN)) if FREQ == "MS" else None

rows = []
for i, ts in enumerate(fc.index):
    prev = last_actual if i == 0 else float(fc.iloc[i - 1])
    chg = (float(fc.iloc[i]) - prev) / prev * 100 if prev else float("nan")
    rows.append([ts.strftime(PERIOD_FMT),
                 format(float(fc.iloc[i]), ",.0f"),
                 format(float(lo.iloc[i]), ",.0f"),
                 format(float(hi.iloc[i]), ",.0f"),
                 "n/a" if np.isnan(chg) else "%+.1f%%" % chg])

cols = ["Period", "Forecast", "Lower %d%%" % round((1 - ALPHA) * 100),
        "Upper %d%%" % round((1 - ALPHA) * 100), "Change vs prior"]

fig, ax = plt.subplots(figsize=(14.5, 3.2), dpi=110)
fig.patch.set_facecolor("white")
ax.axis("off")
ax.set_title(TITLE, color=C_HIST, fontsize=13, fontweight="bold", loc="left", pad=14)

tbl = ax.table(cellText=rows, colLabels=cols, cellLoc="right", loc="upper center")
tbl.auto_set_font_size(False)
tbl.set_fontsize(10)
tbl.scale(1, 1.55)

ncol = len(cols)
for (r, c), cell in tbl.get_celld().items():
    cell.set_linewidth(0)
    cell.set_edgecolor("white")
    if r == 0:
        cell.set_facecolor("white")
        cell.set_text_props(color=C_LABEL, fontweight="bold")
        cell.visible_edges = "B"
        cell.set_linewidth(1.2)
        cell.set_edgecolor(C_HIST)
    else:
        cell.set_facecolor(C_ROW if r % 2 == 0 else "white")
        cell.set_text_props(color=C_HIST)
        if c == 1:
            cell.set_text_props(color=C_FC, fontweight="bold")
    if c == 0:
        cell.set_text_props(ha="left")
        cell._text.set_x(0.04)

plt.tight_layout()
plt.show()
