import sys

# Import guard. If the interpreter Power BI is pointed at lacks a library, render a
# readable instruction inside the visual instead of letting the process die with the
# undiagnosable "The Python process ended unexpectedly" error.
try:
    import numpy as np
    import pandas as pd
    import matplotlib
    import matplotlib.pyplot as plt
    import matplotlib.dates as mdates
    from matplotlib.ticker import FuncFormatter
    from statsmodels.tsa.exponential_smoothing.ets import ETSModel
except ImportError as _err:
    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except ImportError:
        raise _err
    _name = getattr(_err, "name", None) or "a required library"
    _fig, _ax = plt.subplots(figsize=(14.5, 4.4))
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

# ---- settings (the skill rewrites these from Step 0 answers) ----
PERIOD_COL  = "<PERIOD_COLUMN>"
VALUE_COL   = "<VALUE_MEASURE>"
HORIZON_COL = "<HORIZON_MEASURE>"
PERIOD_FMT  = "<PERIOD_FMT>"
FREQ        = "<FREQ>"
SEASON_LEN  = <SEASON_LEN>
ALPHA       = <ALPHA>
DEF_HORIZON = <DEFAULT_HORIZON>
TITLE       = "<CHART_TITLE>"
C_HIST  = "<COLOR_HISTORY>"
C_FC    = "<COLOR_FORECAST>"
C_LABEL = "#5C7185"
C_GRID  = "#EDF1F6"

plt.rcParams["font.family"] = ["Segoe UI", "DejaVu Sans"]


def bail(msg):
    fig, ax = plt.subplots(figsize=(14.5, 4.4))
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
            cands.append((fit(sea), "Holt-Winters, %s seasonality" % sea))
        except Exception:
            pass
if not cands:
    try:
        cands.append((fit(None), "damped trend, no seasonality"))
    except Exception:
        bail("The forecast model could not be fitted to this data.")
res, model_name = min(cands, key=lambda t: t[0].aic)

sf = res.get_prediction(start=n, end=n + horizon - 1).summary_frame(alpha=ALPHA)
fc = sf["mean"]
lo = sf["pi_lower"] if "pi_lower" in sf else fc
hi = sf["pi_upper"] if "pi_upper" in sf else fc
if positive:
    lo = lo.clip(lower=0)

acc = ""
h_test = min(max(horizon, 3), max(1, n // 4))
if n - h_test >= max(4, SEASON_LEN if seasonal_ok else 4):
    try:
        train = s.iloc[:-h_test]
        bsea = "add" if len(train) >= 2 * SEASON_LEN else None
        bm = ETSModel(train, error="add", trend="add", damped_trend=True, seasonal=bsea,
                      seasonal_periods=SEASON_LEN if bsea else None).fit(disp=False)
        bp = bm.get_prediction(start=len(train), end=n - 1).summary_frame()["mean"].values
        act = s.iloc[-h_test:].values
        m = act != 0
        mape = np.mean(np.abs((act[m] - bp[m]) / act[m])) * 100 if m.any() else float("nan")
        rmse = float(np.sqrt(np.mean((act - bp) ** 2)))
        acc = "backtest on last %d periods: MAPE %.1f%%, RMSE %s" % (h_test, mape, format(rmse, ",.0f"))
    except Exception:
        acc = ""

fig, ax = plt.subplots(figsize=(14.5, 4.4), dpi=110)
fig.patch.set_facecolor("white")
ax.set_facecolor("white")

ax.plot(s.index, s.values, color=C_HIST, lw=2.4, label="Actual", zorder=3)
bx = [s.index[-1]] + list(fc.index)
ax.plot(bx, [s.iloc[-1]] + list(fc.values), color=C_FC, lw=2.4, ls="--", label="Forecast", zorder=3)
ax.fill_between(bx, [s.iloc[-1]] + list(lo.values), [s.iloc[-1]] + list(hi.values),
                color=C_FC, alpha=0.15, lw=0,
                label="%d%% interval" % round((1 - ALPHA) * 100), zorder=2)
ax.axvline(s.index[-1], color=C_LABEL, lw=1, ls=":", alpha=0.7, zorder=1)


def money(v, _):
    a = abs(v)
    for d, suf in ((1e9, "bn"), (1e6, "M"), (1e3, "K")):
        if a >= d:
            return "%g%s" % (round(v / d, 1), suf)
    return "%g" % v


ax.yaxis.set_major_formatter(FuncFormatter(money))
total = n + horizon
step = max(1, int(np.ceil(total / 14.0)))
ax.xaxis.set_major_locator(mdates.MonthLocator(interval=step))
ax.xaxis.set_major_formatter(mdates.DateFormatter(PERIOD_FMT))

ax.grid(axis="y", color=C_GRID, lw=1)
ax.set_axisbelow(True)
for sp in ("top", "right", "left"):
    ax.spines[sp].set_visible(False)
ax.spines["bottom"].set_color(C_GRID)
ax.tick_params(colors=C_LABEL, labelsize=9, length=0)
plt.setp(ax.get_xticklabels(), rotation=0)

ax.set_title(TITLE, color=C_HIST, fontsize=15, fontweight="bold", loc="left", pad=20)
sub = "%s, %d periods ahead" % (model_name, horizon)
if acc:
    sub = sub + ", " + acc
ax.text(0, 1.045, sub, transform=ax.transAxes, color=C_LABEL, fontsize=9.5)
ax.legend(frameon=False, loc="upper left", bbox_to_anchor=(0, -0.14), ncol=3,
          fontsize=9, labelcolor=C_LABEL)
plt.tight_layout()
plt.show()
