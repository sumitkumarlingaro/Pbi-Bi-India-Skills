# service-inventory-dashboard

## Goal

Produce a single self-contained HTML page that inventories everything the signed-in user can see in the **Power BI Service**: workspaces they have access to, reports and semantic models per workspace, dashboards, dataflows, installed apps with direct open-links, and — where the platform actually permits it — semantic model size. Two PowerShell scripts do the work: `collect-inventory.ps1` signs in and writes `inventory.json`, `build-dashboard.ps1` renders that JSON into one HTML file with no CDN, no external CSS/JS and no fonts, so it opens offline, from a file share, or from a locked-down browser, and can be emailed as a single attachment.

Unlike every other skill in this library, this one **does not touch a PBIP project**. It produces an operational artifact — a "what do I actually have in the tenant" page — for BI leads, consultants joining a new client, and anyone auditing sprawl.

It requires **no Azure AD app registration and no tenant-admin rights**.

### Design Target
![Design target — reproduce this exact look](chart.png)
The output MUST visually match `chart.png` (card row, amber "About size" disclosure band,
filter bar with capacity-only toggle, tab strip, table styling, `n/a` cells in italic grey).
View this image with the view tool BEFORE building.

## Prerequisites (confirm each with the user before applying)

- **PowerShell 5.1 or later** (Windows built-in is fine). No admin rights needed for anything below.
- **`MicrosoftPowerBIMgmt` module.** Install with `Install-Module MicrosoftPowerBIMgmt -Scope CurrentUser` — `-Scope CurrentUser` means no admin prompt. This module authenticates through a **Microsoft first-party AAD application**, which is why no app registration is required. If it is missing the skill still runs via Azure CLI, but **sizes will be unavailable** (see Mechanism).
- **A Power BI Service account** with at least Viewer on the workspaces of interest. Everything collected is scoped to what this user can already see — the skill never elevates.
- **For model sizes only:**
  - **ADOMD.NET client library.** Ships with SSMS, Excel, or the standalone *Analysis Services client libraries* download. The script locates it under `C:\Program Files\Microsoft.NET\ADOMD.NET\<version>\` automatically. Absent → sizes report as unavailable, collection still succeeds.
  - **A capacity-backed workspace** (Premium, PPU or Fabric). Shared (Pro) capacity has no XMLA endpoint at all.
  - **Build permission** on the model (Contributor/Member/Admin on the workspace normally grants it).
  - The tenant setting **"Allow XMLA endpoints and Analyze in Excel with on-premises semantic models"** enabled, and the capacity's **XMLA Endpoint** set to at least *Read*.
- **A browser on the machine** for the sign-in pop-up, OR use `-DeviceCode` for headless/scheduled runs.

None of these can be auto-created. If the module is missing, offer to run the `Install-Module` line for the user rather than assuming.

## Setup questions — ask the user first (Step 0)

Ask one at a time with `ask_user`. Each answer maps to a script switch or a token.

1. **Scope — which workspaces?** → *All workspaces I can see (Recommended)* / *Only these named workspaces* / *First N workspaces (quick test run)*
   Maps to: nothing, `-WorkspaceFilter "A","B"`, `-MaxWorkspaces N`.
2. **Include "My workspace"?** → *No (Recommended — it is personal clutter)* / *Yes*
   Maps to `-IncludeMyWorkspace`.
3. **Collect semantic model sizes?** → *Yes, where the platform allows it (Recommended)* / *No, skip it and run faster*
   Maps to `-IncludeSize`. Warn that this adds roughly 2–6 seconds per model and only works on capacity-backed workspaces.
4. **How should the agent sign in?** → *Open a browser window (Recommended)* / *Device code (headless, scheduled task, remote session)*
   Maps to `-DeviceCode`. **If the calling shell is not an interactive desktop session, choose device code** — a browser pop-up cannot render and the run will hang.
5. **Dashboard title?** → free text, default `Power BI Service inventory`. → `<DASHBOARD_TITLE>`.
6. **Accent colour?** → *House teal `#0E9594` (Recommended)* / *client colour* → `<ACCENT>`, `<ACCENT_DARK>`.
7. **Where should the two output files go?** → free text path, default the current folder → `-OutFile`, `-OutFile` of the builder.
8. **Open the HTML when it is done?** → *Yes (Recommended)* / *No* → `-Open`.

Do NOT ask the user to supply a tenant id, client id or secret. Needing any of those means the wrong approach was taken.

## Tokens

Every placeholder in `dashboard-template.html`. The two `.ps1` files are parameterised, not tokenised — they ship as-is.

| Token | Meaning | Example value |
|---|---|---|
| `<DASHBOARD_TITLE>` | Page `<title>` and header text | `Power BI Service Inventory` |
| `<USER_NAME>` | UPN of the signed-in user, stamped in the header | `first.last@contoso.com` |
| `<GENERATED_AT>` | Local timestamp of collection | `2026-08-17 17:45` |
| `<ACCENT>` | Primary accent — links, active tab underline, focus ring | `#0E9594` |
| `<ACCENT_DARK>` | Heading/number colour, must read on white | `#1F3A5F` |
| `<INVENTORY_JSON>` | The entire `inventory.json` payload, injected into a `<script type="application/json">` block | `{"workspaces":[…]}` |

`build-dashboard.ps1` fills all six. `<USER_NAME>` and `<GENERATED_AT>` are read out of the JSON, not passed on the command line.

## How the mechanism works (do not simplify)

### The three hard walls — read this before promising anything

These are platform limits, not script gaps. Verified against Microsoft Learn. **Never fabricate, estimate or interpolate around them** — an invented number in an inventory report is worse than a blank cell, because it will be believed.

1. **There is no REST API field for semantic model size, at any permission level.** Not in [Get Datasets In Group](https://learn.microsoft.com/rest/api/power-bi/datasets/get-datasets-in-group), not in the admin scanner. [Execute Queries](https://learn.microsoft.com/rest/api/power-bi/datasets/execute-queries) would be the obvious workaround, but its documentation explicitly states *"MDX, INFO functions and DMV queries are not supported"* — so the DMVs that carry size cannot be reached that way. **XMLA is the only route**, and XMLA exists only on capacity-backed workspaces.
2. **Workspace storage is not exposed by any REST API, to any role.** It is portal-only (*Workspace settings → OneLake → Storage report*) or capacity-admin. The dashboard therefore shows a workspace "size" column that is the **sum of the models it could actually measure**, clearly labelled, and `n/a` when nothing in that workspace was measurable. It is not, and does not claim to be, workspace storage.
3. **[Get Apps](https://learn.microsoft.com/rest/api/power-bi/apps/get-apps) returns only apps the user has *installed*,** and the App object carries no `workspaceId`. Apps published in the tenant but not installed are invisible. The source workspace is recovered by calling [Get Reports (apps)](https://learn.microsoft.com/rest/api/power-bi/apps/get-reports) and joining each `originalReportId` back to the report ids already collected — which resolves only when the user can also see the source workspace. Otherwise the cell reads *unknown*, with the reason in the tooltip. That is the documented limitation behaving correctly, not a bug.

### Authentication: four routes, and why the order matters

`Connect-Pbi` tries, in order:

1. an existing `MicrosoftPowerBIMgmt` session (free, silent);
2. an existing Azure CLI session — **skipped entirely when `-IncludeSize` is set** (see below);
3. `Connect-PowerBIServiceAccount` interactive browser;
4. `Connect-PowerBIServiceAccount -DeviceCode`, then Azure CLI device code as a last resort.

**The load-bearing subtlety: an Azure CLI token opens REST but is rejected 401 by XMLA.** `az account get-access-token --resource https://analysis.windows.net/powerbi/api` returns a token with the right audience and it works perfectly against `api.powerbi.com` — but the Azure CLI application (`04b07795-…`) is not an authorised client of the XMLA endpoint, and `AdomdConnection.Open()` returns **401 Unauthorized** for every model. The `MicrosoftPowerBIMgmt` token (app `23d8f6bd-…`, which carries the full Power BI scope set) connects immediately. This is why route 2 is skipped when sizes are requested, and why `$script:TokenSource` is tracked and checked inside `Get-ModelSize`. **Do not "simplify" the auth chain by preferring the CLI — it silently costs every size in the report.**

Route 4 exists because **interactive browser sign-in cannot work from a non-interactive host** — a scheduled task, CI, a remote session, or an agent shell. It hangs rather than failing fast.

### Size measurement: the VertiPaq definition

`Get-ModelSize` opens ADOMD against `powerbi://api.powerbi.com/v1.0/myorg/<workspace>` and sums three DMV figures, which together are the VertiPaq Analyzer definition of model size:

| Source | Column | Covers |
|---|---|---|
| `$SYSTEM.DISCOVER_STORAGE_TABLE_COLUMN_SEGMENTS` | `USED_SIZE` | compressed column data — **and** user hierarchies (`H$…`) and relationship structures (`R$…`, `RI$…`), which appear as rows here |
| `$SYSTEM.DISCOVER_STORAGE_TABLE_COLUMNS` | `DICTIONARY_SIZE` | value dictionaries |
| `$SYSTEM.DISCOVER_STORAGE_TABLE_COLUMNS` | `STRING_INDEX_SIZE` | string indexes |

Segments alone would understate a text-heavy model badly — the dictionary is frequently the largest single component. That is why two queries are issued rather than one.

`DISCOVER_STORAGE_TABLE_COLUMN_HIERARCHIES` and `DISCOVER_STORAGE_TABLE_RELATIONSHIPS` are **not** recognised by the Power BI XMLA endpoint (they exist on full Analysis Services). Do not add them — they throw *"request type was not recognized by the server"*.

The connection string that works is minimal:

```
Provider=MSOLAP;Data Source=powerbi://api.powerbi.com/v1.0/myorg/<workspace>;Initial Catalog=<model>;Password=<accessToken>;
```

`User ID=` is omitted, and `Persist Security Info` / `Impersonation Level` are unnecessary. The bearer token goes in `Password`.

### Resilience

- **429 back-off.** Power BI throttles per user and publishes no numeric limit. `Invoke-Pbi` retries five times with a 10/20/30/40/50-second escalation.
- **Per-workspace failure isolation.** One inaccessible workspace warns and continues; it never aborts the run. Every warning is collected into `errors[]` in the JSON so the dashboard can be honest about coverage.
- **Dataflows are the schema oddity:** they use `objectId`, not `id`, and carry no `webUrl`. The link is synthesised as `https://app.powerbi.com/groups/{groupId}/dataflows/{objectId}`.
- **App deep-link:** `https://app.powerbi.com/Redirect?action=OpenApp&appId={id}` — community-verified, not documented on Learn. It works today; treat it as best-effort.

### The dashboard itself

One file, zero network dependencies. The JSON lives in a `<script type="application/json">` block — the only escaping needed is `</script>` inside the payload, because nothing else can terminate that element. Five tabs share one filter box and one capacity-only toggle; sorting is click-to-header with numeric awareness (so `817 MB` sorts above `95 MB`, not below it alphabetically). Every `n/a` cell carries its reason as a `title` tooltip — **this is the most important design decision in the page**, because it turns "the tool is broken" into "Shared (Pro) capacity — no XMLA endpoint, size not obtainable".

## Schema reference (verified)

No PBIR/TMDL is written, so the usual PBIP schema rules do not apply. The verified surfaces are:

| Endpoint | Notes |
|---|---|
| `GET /v1.0/myorg/groups` | [Get Groups](https://learn.microsoft.com/rest/api/power-bi/groups/get-groups). Returns `id, name, isOnDedicatedCapacity, capacityId, isReadOnly, type`. Scope `Workspace.Read.All`. |
| `GET /v1.0/myorg/groups/{id}/reports` | [Get Reports In Group](https://learn.microsoft.com/rest/api/power-bi/reports/get-reports-in-group). Has `webUrl`, `datasetId`, `reportType`. |
| `GET /v1.0/myorg/groups/{id}/datasets` | [Get Datasets In Group](https://learn.microsoft.com/rest/api/power-bi/datasets/get-datasets-in-group). Has `configuredBy`, `isRefreshable`. **No size field.** |
| `GET /v1.0/myorg/groups/{id}/dashboards` | Standard `id`, `displayName`, `webUrl`. |
| `GET /v1.0/myorg/groups/{id}/dataflows` | **`objectId` not `id`; no `webUrl`.** |
| `GET /v1.0/myorg/apps` | [Get Apps](https://learn.microsoft.com/rest/api/power-bi/apps/get-apps). Five fields only, **installed apps only, no `workspaceId`**. |
| `GET /v1.0/myorg/apps/{id}/reports` | Carries `originalReportId` — the join key back to a workspace. |
| XMLA | [Connect with client tools](https://learn.microsoft.com/power-bi/enterprise/service-premium-connect-tools). Capacity-backed workspaces only. |

Token audiences differ and are not interchangeable: `https://analysis.windows.net/powerbi/api` for `api.powerbi.com` **and** XMLA; `https://api.fabric.microsoft.com` for the Fabric API.

## File map (apply in this order)

1. `templates/collect-inventory.ps1` → CREATE at the user's chosen working folder. Run it first; it writes `inventory.json`.
2. `templates/dashboard-template.html` → CREATE alongside the builder (it is located via `$PSScriptRoot`, so keep the two together).
3. `templates/build-dashboard.ps1` → CREATE alongside the template. Run it second, pointing `-InFile` at the JSON from step 1.

```powershell
Install-Module MicrosoftPowerBIMgmt -Scope CurrentUser      # once, no admin
.\collect-inventory.ps1 -OutFile inventory.json -IncludeSize
.\build-dashboard.ps1  -InFile  inventory.json -OutFile pbi-inventory.html -Open
```

Nothing is written into a PBIP project. Both outputs are disposable — re-run to refresh.

## Composition notes

- Canvas is a browser page, not the 1920×1080 report grid, so the usual nav-rail/header geometry does not apply.
- Theme matches the rest of the library: accent `#0E9594`, heading navy `#1F3A5F`, amber `#E9A13B` for the disclosure band, page background `#F7F9FC`.
- The **amber "About size" band sits directly under the card row and above the filter**, deliberately unmissable. It states how many models were measured out of how many exist. Do not move it into a footnote — the whole credibility of the page rests on it.
- Card row order is Workspaces, Reports, Semantic models, Apps, Dashboards, Dataflows, Measured size. "Measured size" is last and is labelled *measured*, never *total*.
- Tab order runs most-used first: Workspaces, Reports, Semantic models, Apps, Dashboards & dataflows.
- The output pairs naturally with `pbi-semantic-model-doc-generator`: this page tells you **what** exists; that skill documents **one** model in depth.

## Validation

Run after every build:

1. `ConvertFrom-Json` the collected `inventory.json` — it must parse, and `workspaces` must be a non-empty array.
2. **Byte-check both output files for a UTF-8 BOM.** `build-dashboard.ps1` writes via `[System.IO.File]::WriteAllText` with `UTF8Encoding($false)` for exactly this reason. Never introduce `Set-Content`/`Out-File`/`>` into these scripts — PowerShell 5.1 emits a BOM from all three.
3. Open the HTML in a browser **with the network disabled** — it must render fully. Any CDN reference is a defect.
4. Exercise the page: type in the filter (row counts and the "n of m" caption update on every tab), toggle capacity-only, click each column header twice (ascending then descending), and confirm numeric columns sort numerically. A headless jsdom harness is the fast way to check all of this at once — **pin `jsdom@22`**, later versions fail on Node 20 with `ERR_REQUIRE_ESM`.
5. Confirm zero JavaScript console errors.
6. Every `n/a` cell must carry a `title` tooltip giving the reason. A bare `n/a` is a bug.
7. Cross-check the counts against the Power BI portal for one workspace.
8. If `-IncludeSize` was used, confirm the measured/total count in the amber band matches the tables, and that **no `sizeNote` leaks a raw exception** — check for `<oii>` tags, stack traces, or multi-line text.
9. Confirm `errors[]` in the JSON is surfaced, not swallowed.

End with: the user opens the HTML, verifies the numbers against what they know of the tenant, and screenshots the result as `chart.png`.

## Universal model conventions (apply in EVERY skill)

- **DAX table names ALWAYS in single quotes**: `'Dataset'[Product]`, `DISTINCT('Dataset'[Product])` — never unquoted, even for single-word names.
- **Table naming**: dimension tables = `Dim_<Name>` (e.g. `Dim_Product`), fact tables = `Fact_<Name>`. Never `<Name>_Dim` or unprefixed.
- TMDL calc tables from `DISTINCT('T'[Col])`: column def needs `isNameInferred` + `sourceColumn: T[Col]` (qualified, unquoted in sourceColumn metadata only), no `dataType` line — else "invalid column ID" on load.
- Measure names ASCII-only (use `UNICHAR()` for arrows); color measures return hex literals only; `Measures` is reserved — use `_Measures`.
- **Every measure the skill creates MUST carry a TMDL description** (`/// text` line directly above the `measure` declaration): one or two plain-English sentences covering what it returns, key behavior (e.g. reset/filter semantics), and the pattern source. Users may never run the measure-description skill, so descriptions must ship with the skill itself.
- Period-over-period logic uses continuous Index columns (Month Index = Y*12+M, Quarter Index = Y*4+Q, Week Index = QUOTIENT(INT(date)-INT(DATE(2000,1,3)),7)) — never `Sort - 1` arithmetic (breaks at period boundaries).

*(This skill creates no model objects, so the conventions above apply only if it is extended to write DAX or TMDL.)*
