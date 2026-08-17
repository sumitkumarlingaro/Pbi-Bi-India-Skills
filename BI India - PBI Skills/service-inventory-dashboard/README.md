# service-inventory-dashboard

Sign in to the **Power BI Service** and get back a single self-contained HTML page showing everything you have access to — workspaces, reports, semantic models, dashboards, dataflows, installed apps with direct open-links, and semantic model sizes where the platform allows them to be read.

No Azure AD app registration. No tenant-admin rights. No admin consent.

![Inventory dashboard](chart.png)

## What it does

Two PowerShell scripts:

| Script | Does |
|---|---|
| `collect-inventory.ps1` | Signs in, walks the Power BI REST API, optionally measures model size over XMLA, writes `inventory.json` |
| `build-dashboard.ps1` | Renders that JSON into one HTML file — no CDN, no external CSS/JS/fonts |

The HTML opens offline, from a file share, or from a locked-down browser, and can be emailed as one attachment.

Five tabs share a live filter box and a capacity-backed-only toggle. Every column sorts on click, numerically where the values are numbers.

## Prerequisites

- PowerShell 5.1+
- `Install-Module MicrosoftPowerBIMgmt -Scope CurrentUser` — no admin prompt
- A Power BI account with at least Viewer on the workspaces of interest
- **For sizes only:** the ADOMD.NET client library (ships with SSMS or Excel), a capacity-backed workspace (Premium/PPU/Fabric), Build permission on the model, and the XMLA endpoint enabled at Read or above

## Usage

```powershell
Install-Module MicrosoftPowerBIMgmt -Scope CurrentUser      # once

.\collect-inventory.ps1 -OutFile inventory.json -IncludeSize
.\build-dashboard.ps1  -InFile  inventory.json -OutFile pbi-inventory.html -Open
```

### `collect-inventory.ps1`

| Parameter | Meaning |
|---|---|
| `-OutFile` | JSON output path (default `inventory.json`) |
| `-IncludeSize` | Measure semantic model size over XMLA. Adds ~2–6 s per model |
| `-IncludeMyWorkspace` | Include the personal "My workspace" |
| `-WorkspaceFilter` | Limit to named workspaces, e.g. `-WorkspaceFilter "Finance","Sales"` |
| `-MaxWorkspaces` | Stop after N workspaces — useful for a quick test run |
| `-DeviceCode` | Device-code sign-in for headless / scheduled / remote runs |

### `build-dashboard.ps1`

| Parameter | Meaning |
|---|---|
| `-InFile` | The JSON from the collector |
| `-OutFile` | HTML output path |
| `-Title` | Page title |
| `-Accent` / `-AccentDark` | Brand colours (default house teal `#0E9594` / navy `#1F3A5F`) |
| `-Open` | Open the result when done |

## Artifacts created

Nothing is written into a PBIP project. The two outputs — `inventory.json` and the HTML — are disposable; re-run to refresh.

## Setup questions the skill will ask

Scope (all / named / first N workspaces) · include My workspace · collect sizes · browser vs device-code sign-in · dashboard title · accent colour · output folder · open when done.

It will never ask for a tenant id, client id or secret. Needing one means the wrong approach was taken.

## Limitations — read before promising anything

These are **platform** limits, not gaps in the script. The dashboard reports each one honestly rather than estimating around it.

1. **No REST API exposes semantic model size**, at any permission level. [Execute Queries](https://learn.microsoft.com/rest/api/power-bi/datasets/execute-queries) explicitly does not support DMV queries. **XMLA is the only route**, and XMLA exists only on capacity-backed workspaces — so models on Shared (Pro) capacity show `n/a`, with the reason in the tooltip.
2. **Workspace storage is not exposed by any API, to any role.** It is portal-only (*Workspace settings → OneLake → Storage report*). The workspace "size" column is the sum of the models that could actually be measured, and is labelled as such — it is not workspace storage.
3. **[Get Apps](https://learn.microsoft.com/rest/api/power-bi/apps/get-apps) returns only apps you have installed**, and the App object carries no `workspaceId`. Apps published in the tenant but not installed are invisible. The source workspace is recovered by joining each app report's `originalReportId` back to the collected reports, which resolves only when you can also see the source workspace — otherwise the cell reads *unknown*.
4. **An Azure CLI token will not work for sizes.** It opens the REST API fine, but the Azure CLI application is not an authorised XMLA client and `AdomdConnection.Open()` returns 401. This is why the skill prefers `MicrosoftPowerBIMgmt` whenever `-IncludeSize` is set.
5. The app deep-link `https://app.powerbi.com/Redirect?action=OpenApp&appId={id}` is community-verified, not documented on Learn. Treat it as best-effort.
6. Everything is scoped to what the signed-in user can already see. The skill never elevates and is not a substitute for the admin scanner API or the Fabric Capacity Metrics app.

## Related skills

Pairs with **pbi-semantic-model-doc-generator**: this page tells you *what* exists across the tenant; that skill documents *one* model in depth.
