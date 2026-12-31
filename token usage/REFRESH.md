# Token Usage tracker — how to refresh

## One command
```bash
cd "/Users/andrewcheng/Claude Code/Token Usage tracking model"
ruby scrapers/run_all.rb            # pull every source -> raw/<date>/ and clean/*.csv
ruby scrapers/run_all.rb --build    # same, then append the new dates into Token-Tracker_Dec-2026.xlsx
```
Uses the Mac's built-in Ruby (no installs). The `--build` step opens Excel and drives it; leave Excel alone while it runs.

**Run it at least weekly.** Several sources only show a rolling window (OpenRouter per-model activity and provider pages: about 30–90 days; task/use-case shares: 30-day snapshot; top apps), so their history exists only if we save it. Every run archives the untouched responses in `raw/<run date>/`.

## Before the first run
- **OpenRouter API key** (exact daily totals since Jan-2025, context-length buckets, coding-agent requests): add `export OPENROUTER_API_KEY=...` to `~/.zshrc`, then open a new terminal. The key lives only in your `~/.zshrc`; the scripts read it from the environment and never copy it into this folder. Without it, `or_keyed.rb` skips itself. Run the refresh from Terminal so the key is loaded.
- **Similarweb**: monthly manual exports into `inputs/similarweb/` (paid login, so not scraped). See "Similarweb exports" below.

## Sources → scripts → output
| Script | Source | Clean output | Workbook tab(s) |
|---|---|---|---|
| `or_rankings.rb` | openrouter.ai/rankings feeds (public) | `or_weekly_*`, `or_task_*`, `or_top_apps_snapshots` | Weekly Total Token, Weekly Requests_Lab, Data_OR_* |
| `or_model_activity.rb` | per-model daily activity, ~30 days, every model | `or_model_daily`, `or_lab_daily`, `or_daily_totals` | Daily Total Token_Lab, Daily Input vs. Output, Open Closed |
| `or_providers.rb` | /provider/<slug> pages, ~90 days | `or_provider_*` | Data_OR_Routing_v2 |
| `or_keyed.rb` + `load_keyed.rb` | OpenRouter datasets API (key) | `or_rankings_daily_*`, `or_context_bucket_weekly`, `or_coding_apps_weekly` | Daily Total Token_Lab (Grand Total), Weekly Token_Coding Agents, Data_OR_Daily_Official, Data_OR_ContextLen_Weekly, Data_OR_CodingApps_Weekly |
| `vercel.rb` | Vercel AI Gateway leaderboard API | `vercel_lab_daily_share`, `vercel_open_closed_daily` | Daily *_Lab (Vercel), Open vs Closed |
| `ramp.rb` (+ Model Serving category snapshot, monthly, from 9-Dec) | ramp.com/data/ai-index (+ token-data feeds) | `ramp_*` | Tokenomics, Data_Ramp_* |
| `coding_agents.rb` (+ `load_amplifying_agents.rb`) | Amplifying (Trends chart + every agent page), npm registry, Hugging Face | `amplifying_*` (incl. `amplifying_agent_prs_weekly` - all ~31 agents, PRs + commits), `npm_*`, `hf_agent_usage_*` | PR by Agent, Data_Amplifying_AgentPRs (last 6 months), npm downloads |
| `web_misc.rb` | linear.app/data, tokensperday.com, Epoch AI | `linear_charts`, `tokensperday_series`, `epoch_ai_usage_reports` | Data_TokensPerDay |
| `sensortower.rb` (+ `load_history_tabs.rb`) | Sensor Tower CSV exports in `inputs/sensortower/` (manual, monthly) | `st_monthly`, `st_dau_daily` | Data_SensorTower_Apps, Data_SensorTower_DAU; dashboard "Consumer apps" |
| `users_intensity.rb` (+ `load_history_tabs.rb`) | Derived: lab weekly tokens, Sensor Tower MAU, Similarweb unique visitors, Ramp vendor adoption, tokensperday company points | `users_intensity_monthly`, `users_intensity_company`, `users_intensity_split` | Data_Users_Intensity; dashboard "Consumer apps" (users × usage per user) |
| `similarweb.rb` + `load_similarweb.rb` | Similarweb Pro exports in `inputs/similarweb/` (manual) | `similarweb_monthly`, `similarweb_daily` | OpenAI, Anthropic (engaged visits, appended monthly), Data_Similarweb |
| `analysis.rb` | clean/*.csv | `_findings_numbers.json` | numbers for FINDINGS.md |

Every script logs pass/fail checks (duplicates, coverage, shares summing to 100%) to `clean/_qa_log.csv`.

## Rules carried over from the Codex work
- Never split weekly data into days; complete days or weeks only (the oldest week of a rolling chart is partial and is dropped).
- Fields a source doesn't report stay blank; they are never inferred.
- Model name variants are merged with `TU.model_clean` in `scrapers/common.rb` (for example, `openai/gpt-5.2-codex-20260114` → `openai/gpt-5.2-codex`).
- OpenRouter use-case shares are a sampled estimate (~0.25% of prompts).
- Citation, if quoting OpenRouter datasets: "Source: OpenRouter (openrouter.ai/rankings), as of <date>."

## Known caveats (Dec-2026)
- **OpenRouter per-model totals** run about 5% below the official totals (deleted or hidden models are missing). Daily Total Token_Lab uses official totals for the Grand Total (`load_keyed.rb`); per-lab columns are per-model sums, so Others absorbs the gap.
- **Gap from early Sep to 2-Nov** in the OpenRouter token-type split (input, output, reasoning, cache; open vs. closed daily). The associate's Codex daily-activity file (through about 6-Oct) can partly fill it.
- **Use-case taxonomy:** OpenRouter replaced Agent/Code/General/Data with 8 categories, so rows 1-56 of "Share by use case" are not comparable with later data. Rows 57 onward regroup both, but only the coding total roughly compares across the change. New data is in Data_OR_UseCase_v2.
- **Provider routing:** the old Daily Token_Routing history uses a different definition; the new series is in Data_OR_Routing_v2.
- **Ramp** rebased its token index, so Tokenomics was replaced whole rather than spliced.
- **tokensperday.com** has had no new measured point since its 16-Jul-2026 anchor; its "estimate" now compounds forward at an assumed 2.2x/yr.
- **Hugging Face agent-usage** has not been updated since 30-Sep-2026. Linear's data page stops at 3-Aug-2026.

## Revenue checks (`scrapers/revenue_checks.rb`, runs with every refresh)
Read-only checks on `inputs/lab_revenue_*.csv`; results are in `clean/revenue_checks.csv`. FLAG lines need a manual look (Bloomberg).
1. **Consistency:** Anthropic quarterly revenue × 4 (from its SEC filing) must sit between the run-rates either side of that quarter.
2. **Corroboration:** Google News headlines from the last 120 days that mention revenue, run-rate or ARR. A figure reported by fewer than 2 outlets is flagged. A newer, higher figure in the last 45 days is flagged as a possible update.
3. **EDGAR watcher: ON** (approved by compliance, 3-Dec-2026).
   - Checks SEC's data feed and full-text search with a generic request header: no name, email or firm details; SEC only sees the requesting IP address.
   - Flags new Anthropic 10-Q/10-K/8-K/S-1 filings and any filing by an OpenAI entity. Turn it off with `DISABLE_EDGAR=1`.
   - SEC blocks undeclared scripts from downloading filing documents, so open flagged filings in a browser: https://www.sec.gov/cgi-bin/browse-edgar?action=getcompany&CIK=0002130357
4. **Reviewed exclusions:** figures already checked and rejected (e.g. the $89.1B Anthropic analyst estimate) stay in `inputs/lab_revenue_first_pass.csv` with "excluded" in the metric, so they stop re-flagging.

## Sharing exports
- `ruby scrapers/export_amplifying.rb` writes a standalone Amplifying workbook to `exports/Amplifying_Coding_Agent_PRs_<date>.xlsx` (README with sources and caveats, weekly PRs/share/commits by agent for the last 6 months, the daily Trends-chart series, and the full history in long format).

## Dashboard (`dashboard/index.html`)
- Rebuilt at the end of every `run_all.rb` run by `scrapers/dashboard.rb` (layout in `scrapers/dashboard_template.html`). Double-click the file to open it in your browser; it works offline (charting library bundled).
- Sections follow the note: headline numbers, overall growth, DDOG signal (OpenAI+Anthropic vs. same week last quarter), lab share, open vs. closed, input/caching, context length, third-party hosting, use cases, Ramp corporate metrics, coding agents, revenue vs. tokens, and data status.
- **Exhibit numbers (added 10-Dec):** every chart/table card is numbered in page order at render time ("Exhibit 1: Monthly OpenRouter tokens" … currently 71); Data status and Definitions are not numbered. Adding or moving a card renumbers everything after it, so refresh the note-to-exhibit guide in FINDINGS.md ("Presentation guide") when the layout changes.
- Internal working page: it stays on this Mac unless you choose to share it.
- Charts show all history held (from Jan-2025 where available), not a trailing window. Long-history charts have a "log scale" tick box.
- `scrapers/ddog_segments.rb` (in the daily run) builds:
  - the long lab and open/closed history: OpenRouter's 52-week charts from 8-Dec-2025, plus the official daily dataset scaled per lab before that
  - the Datadog segment tables (OpenAI / Anthropic / rest ex-China, quarterly and weekly)
  - the serving-company mix (`clean/ddog_hosting_mix_monthly.csv`)
- One-off backfills, already run; rerun only if the files are lost:
  - `ruby scrapers/backfill_wayback_activity.rb` rebuilds per-model daily activity for 3–4 Sep and 6-Oct..2-Nov-2026 from Internet Archive captures of OpenRouter's model-activity endpoint into `clean/or_model_daily_wayback.csv`. Run it before the import below.
  - `ruby scrapers/import_sra_history.rb` builds `clean/or_daily_totals_sra.csv` (history for the per-request, cache and token-mix charts): the senior associate's per-model Codex scrape (`inputs/codex/`, 17-May..5-Oct-2026, endpoint dates) plus the Wayback rows. Days under 70% of official tokens are dropped. The original Codex zip is in `raw/backups/codex_outputs_2026-12-08.zip`.
  - `ruby scrapers/load_history_tabs.rb --rewrite-history` (run once, 8-Dec) rewrote the workbook's "Daily Input vs. Output" and "Open Closed" tabs as one contiguous daily grid from 17-May-2026 (true dates, Sep–Oct gap filled). Without the flag, it runs in every `--build` and rebuilds Data_DDOG_Segments, Data_DDOG_Segments_Weekly, Data_OR_Hosting_Mix, Data_OR_Lab_Weekly_Long and Data_OR_OpenClosed_Long.
  - `ruby scrapers/backfill_coding_apps.rb 2025-01-06 2025-08-25` fetches coding-app weeks before the daily scraper's start. It needs `OPENROUTER_API_KEY` and uses ~40 of the 500 daily API calls.

## Workbook structure (since 22-Dec-2026)
Peter asked for fewer tabs, the important ones first, and no typed-in numbers where another tab has the data. `scrapers/workbook_layout.rb` is the single list of where every tab lives.

| File | What's in it | Refreshed? |
|---|---|---|
| `Token-Tracker_Dec-2026.xlsx` (44 tabs) | Contents, Note Exhibits and the analysis tabs in use (dark blue); supporting analysis (light blue); the data they use (grey); Data Status and Change Log | Daily |
| `Token-Tracker_Raw-Data_Dec-2026.xlsx` (20 tabs) | Live sources that no main tab uses: Vercel by lab, npm, Ramp, hyperscalers, AWS SSO, Gartner/IDC and others | Daily |
| `archive/Token-Tracker_Dec-2026_full-76-tabs_2026-12-22.xlsx` | The workbook before the clean-up. Tabs that had stopped updating or weren't used are only here (AI Index, Model serving share, Latest Model, Lab share in open/closed, External Link Register and others) | No |

- **Loaders didn't need re-pointing.** `tell()` in `build_workbook.rb` sends any command naming a raw-data tab to the raw-data workbook. To move a tab between files, move its row in `workbook_layout.rb` and move the sheet itself.
- **Links, not typed numbers (`scrapers/link_workbook.rb`).** Runs in `--build` after the loaders and replaces their values with formulas:
  - *Weekly Total Token:* B (total); H:R from row 141 (Peter's top 3 closed, top 3 open and the rest, from Weekly Summary, w/c 5-Jan-2026 on); V and W (OpenAI, Anthropic).
  - *Weekly Token_Coding Agents:* every app column, Others, BI and BM.
  - *Daily Total Token_Lab:* CA from 4-Nov-2026.
  - *Note Exhibits* (all 12), the two weekly chart tabs, and the revenue inputs on Monthly Total Token_Lab.
  - It builds **Data_Note_Inputs**, and checks every exhibit cell against `clean/note_exhibits.json` (a FAIL in the QA log means they differ).
- **Note Exhibits cut-off date.** F2 (20-Dec-2026) holds Exhibits 1 and 3 at the published date. Change it to roll them forward. Quarter-to-date figures in Exhibits 10-12 move with their data tabs. The QA check skips those rows for that reason.
- **Still typed in, on purpose.** Source data pasted straight into an analysis tab has no earlier tab to link to (for example Open Closed A-P, Weekly Requests_Lab A-T, PR by Agent). Daily Total Token_Lab CA before 4-Nov-2026 is the original pull: its lab columns were pulled at the same time, so linking the total alone would distort the shares. In late August the official total is up to 50% higher.
- **`organize_workbook.rb`** rebuilds Contents and restores the tab order; `extend_charts.rb` sets the tab colours.
- **Before sending the file outside the firm,** remove the licensed data tabs (Data_Similarweb, Data_SensorTower_*, OpenAI, Anthropic) or get permission, and paste Exhibits 10 and 11 as values.
- **Excel's 255-character limit.** Excel silently ignores AppleScript's `set formula` above 255 characters and keeps the old value. `tell()` now sends long formulas with `set value`, and `link_workbook.rb` fails its QA check if any linked range still holds typed numbers. (The 22-Dec morning clean-up left some cells typed for this reason; fixed the same day.)

### Weekly tabs for Peter (built 22-Dec-2026)
Four tabs, 29 charts, all formulas. Charts sit on top, weekly data below, small summary tables to the right of the data.

| Tab | Shows | Weeks |
|---|---|---|
| Weekly Summary | Total tokens and MoM growth with the models behind each peak; top 3 closed labs (OpenAI, Anthropic, Google), top 3 open (DeepSeek, Tencent, Z.ai) and the rest; requests by lab; tokens per request; price | From 5-Jan-2026 |
| Open vs Closed Drivers | Open share of tokens vs requests, tokens per request, what is inside one request, caching, tool calls, change by lab | From 18-May-2026 |
| Coding Split | Claude Code and Codex separately; OpenAI and Anthropic by model family; coding vs other (estimate); other coding tools | From 5-Jan-2026 |
| Price and Spend | Price, tokens and spend; Jevons test by quarter and month; dollars per 1,000 requests, open vs closed | 5-Jan to 23-Nov-2026 (State of AI ends there) |

- **Scripts:** `weekly_drivers.rb` (runs with the scrapers) writes `clean/or_weekly_drivers.csv`; `load_weekly_tabs.rb` (runs in `--build`) loads it to Data_OR_Weekly_Drivers and adds new weeks. `load_weekly_tabs.rb --rebuild` recreates the four tabs and charts from `weekly_tabs_charts.rb`; **anything drawn on them is lost**, so back up first.
- **Five chart panels added 22-Dec** for cuts that had data but no chart: tokens per request by lab and the smaller labs (Weekly Summary); weekly requests closed vs open, and what is inside one closed / open request by week (Open vs Closed Drivers). The two inside-a-request charts share a fixed 0-60K axis so they compare: raise `max` in `weekly_tabs_charts.rb` and in Excel if a week passes 60K (open was 39K in w/c 14-Dec).
- **Legend check (22-Dec):** every legend in both workbooks was compared with the column it plots. Fixed: Claude Code and Codex charts now say "% share of all coding-agent tokens" (not total tokens); Z.AI line restored in Weekly Requests_Lab; Vercel closed-weight chart dates realigned; Math added to the spend bars in Share by use case.
- **Do not use `load_weekly_tabs.rb --rebuild`.** It would delete Peter's columns, notes and charts; the script now stops unless `REBUILD_OK=1`.
- **Peak and dip captions** are typed in `EVENTS` (`weekly_tabs_charts.rb`). New weeks are added automatically; new captions are not.
- **Caveats:**
  - *TypeSafe* (classifier models, many tiny requests) distorts closed-weight request counts from mid-September. "Excl. TypeSafe" columns now run through every week (actual counts, 30-Dec). For trends use the *like-for-like* series on Open vs Closed Drivers (AM:AQ, charts at G135 and K135): text models only, without TypeSafe and stealth models, with the weeks of 5-Oct to 26-Oct estimated.
  - *Main columns leave TypeSafe out (Peter, 30-Dec).* On Open vs Closed Drivers, H (share of requests) and K (closed-weight tokens per request) exclude TypeSafe's requests, and K its tokens too; I and Y include it. Price and Spend follows: J, L and N exclude it, O and P include it. The closed-weight breakdown (Q:T) leaves it out too, so the four pieces add up to K: TypeSafe's input and visible output are taken off with the data column "TypeSafe input share of tokens" (it reports no cached input or reasoning). The summer vs. November summary (AA87) still includes it and says so. Peter's typed cuts to TypeSafe requests (21-Sep to 26-Oct, in the 30-Dec copy) were not carried over, because the October counts are now actual.
  - *Closed-weight breakdown, second fix (Peter, 30-Dec).* Open vs Closed Drivers Q:T (and Peter's AH:AK, six charts) and K (total closed-weight tokens per request) now also leave out OpenRouter's unnamed test (stealth) models in every week (`load_closed_per_request.rb`, one-off), and Price and Spend J, L and N follow. The biggest change is w/c 28-Sep: K is 12.5K, was 21.2K. (H followed later the same day, see the next bullet.) The w/c 2-Nov spike was one test model, crouton-alpha (173M requests, ~24K fresh input each). For 5 to 26-Oct, Q:T link to `october_split.rb` -> `clean/or_october_split.csv` (static): fresh input, reasoning and visible output are the average of the archive's token mix and a lab-by-lab rebuild, and cached input is the remainder. Test on 8 known weeks: worst miss 6% for fresh input, 7% for reasoning, 6% for visible output. Written by `load_october_split.rb` (one-off); new weeks get the formula from `load_weekly_tabs.rb`.
  - *One-offs taken out (Peter, 30-Dec).* Open vs Closed Drivers G, H, K, L and Q:X leave out unnamed test models plus three bursts: Tencent Hy4-Flash (from 16-Nov), Meta Muse Ember 1.1 (from 7-Dec) and the GPT-5.6 Luna burst of 6 to 12-Sep (only the excess over a normal day, an estimate). Price and Spend J:L and N follow. The list, sizes and reasons are at AS83; raw totals stay in B:E. Hy4-Flash and Muse Ember are left out in every week, not only the spike. `weekly_drivers.rb` computes them, `load_weekly_tabs.rb` holds the formulas for new weeks, `load_one_offs.rb` (one-off) rewrote the older rows. The chart "Open Weight % of tokens, requests" used to draw its token line from Weekly Total Token S; it now reads G. Muse Ember's requests are partial (the per-model feed misses its first week). October keeps its estimates.
  - *October correction (30-Dec).* No per-model feed was saved for 6-Oct to 2-Nov, and the Internet Archive copies miss many models. What is used now:
    - TypeSafe and all other non-text requests are **actual** weekly counts from OpenRouter's rankings (`or_request_categories.rb` -> `clean/or_weekly_requests_by_category.csv`, refreshed daily; TypeSafe matches the per-model feed exactly in the other weeks).
    - Text models by weight are **estimates** (`october_estimate.rb` -> `clean/or_october_estimate.csv`, static): complete weekly requests by lab and official tokens, scaled to the full weeks around October. Within 9% (closed) and 4% (open) for tokens per request on 8 known weeks.
    - `import_sra_history.rb` scales the archive days to those weekly totals, which corrects *Open Closed*, *Daily Input vs. Output* (`load_october_history.rb`) and the dashboard. *Open vs Closed Drivers* rows 106-109 link to the estimate (`load_october_estimate.rb`).
    - Still partial: October cached share and tool calls per request (charts labelled). No complete source exists.
  - *Two TypeSafe products.* `openrouter.ai/rankings/routers` shows **Jev Router** (1-3M requests a week), which forwards requests to other models. We count the **Jev** decision models (0.8-2.1B a week), shown at `openrouter.ai/rankings/decisions`.
  - *Stealth models* count as closed in the per-model feed and are shown separately in Weekly Summary.
  - *Claude Code tokens / Anthropic tokens* is a ratio, not a share. It passed 100% in September because people run other labs' models in Claude Code.
  - *Coding vs other* and *dollars per request* are estimates (State of AI shares and average paid prices).
  - *Weekly Requests_Lab* keeps the values first loaded; OpenRouter has since restated past weeks by under 0.8%.

### Morning-meeting additions (30-Dec-2026)
- **Source fix (`import_sra_history.rb`).** The senior associate's file tags TypeSafe "Unverified", so it was left out of closed-weight until 5-Oct but included from 7-Oct. It now counts as closed from launch (18-Sep). 3-Sep and 6-Oct had two sources added together; now one source per day. Open Closed and Daily Input vs. Output rows were corrected.
- **Model Launches tab.** `model_launches.rb` (with the scrapers) writes `or_launch_pace_monthly`, `or_model_ramps` and `or_closed_others_weekly`; `load_model_launches.rb` (in `--build`) loads them and redraws its three charts. A launch = one lab on one day; 16 leading labs, text models. Models OpenRouter has removed may be missing, mostly from early 2026.
- **Peter's launches chart (Model Launches, 31-Dec).** Peter redrew it (title "Top 16 Labs: # of model launches", arrows and notes). `load_model_launches.rb` keeps it and only extends its ranges when a month is added; if the title no longer starts with "Top 16 Labs", our version is drawn instead. Peter's arrows don't move when months are added, so check them each month.
- **Share by use case, rows 57 onward.** `load_use_case_groups.rb` regroups OpenRouter's tasks into eight groups (DevOps once, inside Coding; finance and math together). The last snapshot column follows the newest day by itself; re-run the script to add snapshot dates. **Agent steps taken out (Peter, 31-Dec):** old "agent steps" (~34% of tokens) say how a request ran, not what it was for, so they are taken out and the rest rescaled to 100%; the share removed is shown under the total. 4-Sep and 5-Oct had broad categories only, so they are split with the 19-Aug task mix (part estimated). "Oct-Nov" is Fig. III.9 of the State of AI report (`clean/or_soai_task_share.csv`; classifier runs from 24-Sep, exact window not stated; Fig. II.6b of the same report gives coding 48.0%, not 45.6%). **Not directly comparable across the change (Peter, 31-Dec):** up to 5-Oct the bars use OpenRouter's old categories, from Oct-Nov on its new ones, so the chart has a gap there and says so in its title. Only the coding total (about half) roughly compares; the shifts in single-prompt Q&A, research and images at the break are probably mostly relabeling. **October alone, backed out (Peter, 31-Dec; not in the workbook):** treating 3-Dec as November and weighting by total tokens, Oct-Nov implies October coding of ~40% (45.6% figure) to ~45% (48.0% figure). Not reliable: coding agents alone were 27% of tokens in October vs. 25% in November, so all coding rising 5-10 points is unlikely; the report leaves out unnamed test models and gives no dates. Z82 onward compares all coding with coding agents over the same four weeks. Internet Archive captures for Oct-Nov could not be checked (it refused automated requests on 31-Dec).
- **Closed-weight share with Meta and TypeSafe separate (Weekly Total Token BH:BM, chart at AQ193).** `load_closed_share_labs.rb` runs in `--build` after Model Launches. All formulas: OpenAI, Anthropic and Google link to Peter's AX:AZ; Meta and TypeSafe come from Model Launches U:AD. Peter's own chart ("Closed-weight token share", AQ153) is kept. Once the chart exists only its ranges grow, so hand edits stay. Upstage stays in "Other" (Peter's choice, 31-Dec). A copy of both versions is in `exports/previews/`.
- **Tokens vs Revenue tab (31-Dec).** `load_revenue_signal.rb` runs in `--build`. All formulas; the inputs are two data blocks it writes: *Data_Anthropic_Daily* (daily Anthropic tokens on OpenRouter and Ramp's price) and *Data_Lab_Revenue* row 31 on (dated run-rates, from `inputs/anthropic_run_rate_dated.csv`). New quarterly revenue goes in `inputs/anthropic_quarterly_revenue_sec.csv`; a new run-rate goes in the dated file as a row (keep to 11 or fewer). Quarters use averages of monthly figures, so growth differs by a few points from Exhibit 10. The five charts keep hand edits; only their ranges move.
  - *Daily tokens are scaled.* OpenRouter's daily dataset lists only each day's top 50 models, so it misses 2-3% of Anthropic's tokens to mid-2026 and up to 17% in September. Each week's days are scaled to the complete weekly total.
  - *Ramp's price is weighted by tokens (Peter).* Months, quarters and 28-day windows weight each day's Ramp price by Anthropic's OpenRouter tokens that day. Until then they were simple averages of days; the change is at most a few percent.
  - *28-day comparison (rows 59-71, Peter).* The S-1 defines run-rate as the last 28 days of usage fees x 13 plus monthly subscriptions x 12, so each figure is set against tokens in the 28 days up to its date. Dates: 31-Jul, 30-Sep and 31-Oct are as-of dates; 12-Feb, 3-Mar and 6-Apr are announcement or report dates; 15-May is assumed ("earlier this month", said 28-May). It replaced the calendar-month version. Tokens do not capture subscriptions.
  - *OpenRouter's own price (rows 50-58, columns R to Z; Peter).* `anthropic_or_price.rb` runs daily and writes `clean/or_anthropic_price_daily.csv`: each model's tokens x its list price, with its cached share, uncached input at Anthropic's 1.25x cache-write rate. It is tied to the two paid prices OpenRouter publishes for Anthropic (State of AI III.7: $2.72 in the week of 5-Jan, $0.82 in the week of 9-Nov-2026). Estimate: cached share is only recorded in full from June, so January to May is interpolated and Q4'25 uses January's; paid prices leave out bring-your-own-key traffic; fast-mode models are priced as standard. Tokens are quarter totals by day, so no week is split between quarters. The history needs the Codex file (Mac only); elsewhere the stored rows up to 2-Nov-2026 are kept.
  - *Peter's regression (v16 copy, 31-Dec, in version 17).* Column J from row 76 holds Ramp's price with 13 months replaced by Peter's own figures (blue: Feb, Apr to Jun, Aug, Sep and Dec-25, Jan to Jun-26); column C stays as Ramp publishes it. The figures are typed in `load_revenue_signal.rb` (`smooth`). The table is at R65: growth in reported revenue vs. growth in tokens x smoothed price, Peter's error by quarter (column Z) and Peter's Q4'26 estimate (row 74, blue italics, not reported). Slope and intercept are in S79:S80, fitted on Q4'25 to Q3'26. The Q4 error (2%) is typed in the same script (`err`); a new quarter shows no estimate until Peter gives an error for it, and a reported quarter replaces the estimate. Five charts: R81, R99 (two each) and M76. Peter's working on Data_Anthropic_Daily (E:F, quarter sums G723:K730) is written back on every run. Peter's charts keep hand edits; only their ranges follow the table.
  - *Peter's note charts (v13 copy, 31-Dec, in version 17).* The charts on *Open vs Closed Drivers*, *Weekly Total Token* and *Weekly Token_Coding Agents* are Peter's own versions, arrows and labels included. The daily rebuild only extends their ranges. Do not run `load_weekly_tabs.rb --rebuild` or delete `WTT_closed_share_labs`: that would redraw them without Peter's edits.
  - *Scatter charts (R5, W5, X27).* Quarterly revenue vs. tokens a week, vs. tokens x price, and Peter's growth-on-growth chart from Q4'25 (Peter does not trust OpenRouter data before Q3'25, when volume was small).
- **Model Replacement tab.** `weekly_drivers.rb` writes one column per main model ("MODEL OpenAI: ...") for six labs; `load_model_replacement.rb` turns them into shares of each lab's total. A model is named if it reached about 15% of its lab's tokens in some week of 2026 (at most 12 a lab); the list updates itself. Per-model data covers the top 50 models a day, so small models sit in "All other". Tencent starts on 20-Apr.
- **Agent share vs. model share (Coding Split, AJ:AN).** Tool share = the tool's tokens / all coding-tool tokens (app rankings). Model share = the lab's share of requests OpenRouter's topic classifier marks as programming (State of AI 2026, paid tokens, to 23-Nov). Both are 4-week averages. The bases differ, so compare direction, not points.
- **Output correction (30-Dec).** Until 24-Jul the per-model file overstated visible output (its totals were 2-7% above OpenRouter's official ones; from 25-Jul they match). `output_fix.rb` sets output = official tokens - input - reasoning for models in the official daily top 50 (81% of tokens) and scales the rest by the same models' average ratio (0.28 open, 0.53 closed). Input, cached input, reasoning and requests did not change. Used by `import_sra_history.rb`, `weekly_drivers.rb` and `note_cost_per_request.rb`; `load_output_fix.rb` wrote it into Open Closed and Daily Input vs. Output.
- **Note exhibits are frozen at 20-Dec.** `clean/note_exhibits.json` is a snapshot for the note. Running `note_exhibits.rb` moves it to today and adds rows, which shifts every block in the tab: only do that together with `load_note_exhibits.rb`.
- **Heavy-Mid-Light Mix tab.** `model_tiers.rb` holds the tier rules (Robin's list for OpenAI and Anthropic; our proposal for open-weight). `weekly_drivers.rb` adds the open-weight tiers to `or_weekly_drivers.csv`; `load_model_mix.rb` (in `--build`) fills the table with formulas to Data_OR_Weekly_Drivers and redraws the six charts (combined, open-weight, and since 30-Dec Anthropic and OpenAI on their own, table at W66). To move a model, edit `model_tiers.rb`, run `weekly_drivers.rb`, then `--build`.
- **Jevons multiplier (Price and Spend, AC onward).** `load_jevons.rb` (in `--build`) loads Ramp's weekly totals to Data_Ramp_Weekly_Total, fills the formulas and redraws four charts. OpenRouter comes from Data_SoAI_Weekly, which ends 23-Nov. Typed inputs (blue): Robin's four December weeks (`inputs/jevons/or_december_estimates.csv`) and OpenRouter's published ratios. #N/A = price rose or not enough data. Checked 30-Dec: 138 weekly multipliers match Robin's file.
- **`chart_tools.rb`** builds Bernstein-format charts for new loaders. Chart ranges must run down a column.

## Workbook refresh notes (Dec-2026)
- `run_all.rb --build` appends new rows, extends formula ranges and chart ranges, updates the Data Status and Change Log tabs, then rebuilds the dashboard. A backup copy before each big refresh is worth keeping in `raw/`.
- Excel sometimes returns dates as serials in scientific notation ("4.6358E+4"); the loader handles this. If a step fails, rerun just that step: `ruby scrapers/build_workbook.rb "<Tab name>"` (workbook open in Excel), then close it and run `ruby scrapers/extend_charts.rb`.
- **Chart catch-up (`scrapers/catchup_charts.rb`, added 9-Dec, runs in `--build` after `extend_charts.rb`).** `extend_charts.rb` only moves chart ranges that end exactly where a loader appended rows, so charts that were already behind in the original workbook never moved. The catch-up moves each chart down by the number of rows of data that continue directly below *every* one of its series (so series stay aligned and nothing runs into a blank or another block). Run it with no flag for a dry run; `--apply` edits the file (Excel closed); `--force=chartN:rows` for a chart whose series have gaps (used once for "Lab share in closed", chart45, +18 rows); `--skip=chartN` to leave one alone. Back up first (`raw/backups/`).
- **Peter's H1'26 and H2'26 charts (Weekly Total Token, above the growth chart), 22-Dec:** H2'26 extends each week. H1'26 ends in June on purpose, and catchup_charts.rb skips it by its title.
- **Weekly Token_Coding Agents, 22-Dec:** column C is Peter's coding share, `=B/BO` (same week's total), from row 24. Agents are now in E:AE, Others in V, OpenAI + Anthropic in BK, total tokens in BO.
- **Coding share, March launch bursts (Peter's v10 copy, 30-Dec).** Peter deleted the outlier cuts for the weeks of 23 and 30-Mar (Weekly Total Token T152:T153), so coding share (Weekly Token_Coding Agents C, BQ) is over actual totals there: 39% and 37%. It had read 45% and 53% because the cuts came off total tokens only. Peter's check is on Data_SoAI_Coding_Labs, E:F (Xiaomi and Qwen share x coding tokens, published 4-week averages). Side effect: growth in Weekly Total Token H for the week of 30-Mar is +83% (was +29%) and for 27-Apr -12% (was +25%). Later cuts (13-Jul and November) are unchanged and still lower total tokens only. `load_coding_backout.rb` (Xiaomi and Qwen out of both sides, unwound to single weeks: 30%, 30%, 23%, 29%) is not in use.
- **Peter's v11 copy (30-Dec) is now the live file.** Cells are identical to v10. Two charts on Weekly Total Token changed: labels moved on the outliers growth chart, and a "Tokenmaxxing emphasizes closed weight, less cost conciousness" label added to "Open-weight % of token consumption". Our data does not support that label (FINDINGS.md); the wording is Peter's call, so it is unchanged.
- **Peter's working on Data_SoAI_Coding_Labs (31-Dec).** The 31-Dec refresh wiped Peter's formulas there (E18:F26, E486:E494) and stretched Peter's Qwen chart. Both were restored, and `keep_peter_soai.rb` now puts them back in every `--build`, right after the tab is rebuilt; `catchup_charts.rb` leaves that chart alone.
- **List price per model (Peter, 30-Dec).** Model Replacement: three charts at S5 (Anthropic, OpenAI, Google), price changes at CP70, weekly prices at DA70. `load_model_prices.rb` runs in `--build` right after `load_model_replacement.rb`. Prices are typed in `inputs/model_list_prices.csv` (launch and every change, with source); **when the QA check "latest list price ... = OpenRouter catalog" fails, add a row there**. Known next change: Gemini 3.8 Flash doubles to $1.50 / $7.50 on 1-Jan-2027. Standard rate, short prompts. Open-weight models are left out (price differs by host), and so are Gemini 2.5 Pro and 2.5 Flash (no longer listed). Launch prices of Gemini 3.6 Flash and the end of the GPT-5.6 Sol cut rest on press reports.
- **Datadog chart (Weekly Token_Coding Agents), 22-Dec:** bars are now Claude Code (Anthropic, column F) stacked with Codex (OpenAI, column I); together they equal column BI. The chart below it (tokens by model family) reads from Coding Split.
- **Weekly growth chart (Chart 6, Weekly Total Token) is Peter's version from 22-Dec:** starts at row 141 (w/c 5-Jan-26), and its range extends each week. The labels, brackets and arrows are drawn on the chart, so they do not move when a week is added; check them after each refresh.
- **Weekly Total Token layout changed 22-Dec (afternoon):** the OpenAI + Anthropic block moved from H:AF to V:AT and now starts at row 141 (w/c 5-Jan-26); H:R holds the top-3 section. Charts sit above the data (rows 101-136). Column letters in the next note are the old ones.
- **Weekly Total Token, OpenAI + Anthropic block (rows 160 on, w/c 18-May-26): refilled 9-Dec.** H (OpenAI) and I (Anthropic) were typed in by the senior associate from a per-model daily pull saved 9-Aug-26 (`openrouter_model_daily_activity_all_models_Aug 9 2026.xlsx`, sheet "Frontier labs", 7-day sums of columns AK/AM; the formulas are recorded on the External Link Register tab). That pull stopped at w/c 3-Aug and caught only about half of Sunday 9-Aug (the day it was saved), and its OpenAI numbers in May-Jun were 6-11% below the full lab total (probably models missing from its list). `load_history_tabs.rb` now fills H and I for every week of the block from our OpenRouter weekly lab totals (`lab_weekly_spliced`, billions) and fills the block's formulas (J, K, L, M, O, V, W, X, AA, AB) to the last week on every build; S, T, AE, AF are left as they were (they compare with inputs that only exist for the old weeks). Anthropic before August is unchanged; OpenAI in May-Jun moves up 5-10%. Unedited copy: `raw/backups/Token-Tracker_Dec-2026_BEFORE-H-I-refill_2026-12-09.xlsx`.
- **Filtered charts:** a chart with hidden points keeps its full range in the chart file (`c15:fullRef`) and Excel rebuilds the visible range from it on save. `catchup_charts.rb` moves both; if a chart's window jumps after a save, check this first (the Codex chart, chart65, was fixed this way on 9-Dec).
- **Changed 30-Dec:** the workbook is now based on Peter's copy of 29-Dec, which has one more column, so everything from the old H on moved right by one. G (adjusted total), H (adjusted MoM), S (open share net of T), T (typed outlier adjustments, billions) and AX:BF (vendor shares) are Peter's; the scripts only extend them to new weeks. After a week with a one-off spike, ask Peter whether to type an adjustment in T. Below the Open vs Closed Drivers table, Peter's charts and notes move down a row with each new week.
- **Changed 22-Dec:** columns B, H and I are now formulas (see "Workbook structure"). Column B used OpenRouter's top-models chart from 31-Aug, which caps BYOK-heavy models (openrouter.ai/docs/guides/features/rankings-methodology); it now uses the official uncapped totals. Don't mix the two sources in one series. `load_method_comparison.rb` (one-off, 23-Dec) added the old-vs-new MoM chart, table and note at H64:Y94; the weeks are fixed (24-Aug to 14-Dec-2026) and the old-method tokens are a typed snapshot. The ongoing version is in Weekly Summary (columns BD:BJ, chart at L4): MoM growth for all tokens, excl. Tencent, and excl. Tencent and DeepSeek. `load_weekly_tabs.rb` adds each new week. BYO key tokens (Tencent, all other labs, share of total) are in the same tab, columns BL:BQ with a chart right of L4; source `or_model_daily.csv` via `weekly_drivers.rb` (Data_OR_Weekly_Drivers, columns AC:AD), complete weeks from 9-Nov-2026.
- **Data Status tab** lists every source with its latest date; new sources must be added to the `status` list in the Data Status step of `build_workbook.rb` (done for the 9-Dec additions). Rebuild just that tab with `ruby scrapers/build_workbook.rb "Data Status"`.
- **Charts still short on 9-Dec (inputs missing, not chart ranges):**
  - *Ramp vendor-category tabs* (AI Index Spend, Model serving share; charts 16-18, 20-22): frozen at Jul/Aug-26 and **not updatable** as built. Ramp's Model Serving & Inference category (ramp.com/vendors/categories/model-serving-inference) no longer lists OpenRouter after Aug-26, so the OpenRouter-adoption adjustment has no input; Ramp has also restated vendor history (values shifted by about four months versus the tab) and replaced the 16 AI-spend product categories with 3 buckets. The three OpenRouter adoption-adjusted charts (charts 20-22) are labelled "discontinued Aug-26" in their titles (9-Dec). Rebuilding them on Ramp's overall AI adoption was considered and rejected: adoption rose only ~1.3x in a year against ~39x for OpenRouter tokens, so the adjusted line would look like raw tokens and no longer answer the question. The users x usage split (Data_Users_Intensity) and Ramp's own token volume index (Tokenomics, Data_Ramp_TokenTypes) cover that question instead. `ramp.rb` now saves Ramp's Model Serving category snapshot every run (`clean/ramp_model_serving_category.csv`: category-wide share of businesses, 2.5% in Dec-26, plus each vendor's adoption rate), one set of rows per month, because Ramp publishes no history for it.
  - *Linear Data*: Aug-26 has issues/PRs (R, S) but not the per-team inputs (Z, AD), so the derived columns stop at Jul-26.
  - *Tokenomics*: a static quarterly analysis that ends in 2025; left as is.

## Automatic daily refresh (set up 7-Dec-2026)
- A macOS LaunchAgent (`~/Library/LaunchAgents/com.tokenusage.refresh.plist`) runs `scrapers/scheduled_refresh.sh` every day at **07:00**:
  - **Every day:** scrape all sources, run the revenue checks, update the Excel model (new rows, formula and chart ranges, formatting) and rebuild `dashboard/index.html`. The Excel update runs at most once per day.
  - **Backups:** before each Excel update the workbook is copied to `raw/backups/Token-Tracker_Dec-2026_<date>.xlsx` (last 14 dated copies kept). Named backups taken before manual edits (`..._BEFORE-<change>_<date>.xlsx`, `..._pre-<change>_...`) are never rotated out (fixed 10-Dec; the old rule would have deleted them). To roll back, copy one of them over `Token-Tracker_Dec-2026.xlsx`.
  - **Change Log:** Mondays add one detailed row per tab; other days add a single summary row.
  - If the Mac is asleep at 07:00 it runs on wake; if it is off, that day is skipped. On wake it first waits up to 10 minutes for the network (added 10-Dec, after a run that started before Wi-Fi was up lost Vercel, Ramp and Amplifying). If a source still fails, re-run that scraper and its workbook steps by hand (e.g. `ruby scrapers/vercel.rb`, then `ruby scrapers/build_workbook.rb "Open vs Closed" "Data tabs"` with the workbook open), then close the workbook and run `extend_charts.rb`, `catchup_charts.rb --apply` and `dashboard.rb`.
- Logs: `raw/logs/refresh_<date>.log`. Failed checks also show in the dashboard's Data Status section.
- The first unattended run may trigger a macOS prompt asking to let `zsh`/`osascript` control Microsoft Excel. Click **OK** once.
- Close the workbook at the end of the day: if it's still open at 07:00 the refresh updates and saves the open copy, including any unsaved edits.

Manage it (run in Terminal):
```bash
launchctl kickstart gui/$(id -u)/com.tokenusage.refresh        # run now
launchctl bootout gui/$(id -u)/com.tokenusage.refresh          # stop/disable
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.tokenusage.refresh.plist   # re-enable
```
To change the time, edit `Hour`/`Minute` in the .plist, then run the bootout and bootstrap commands.

## Similarweb exports (manual, monthly)
Similarweb is a paid login (Peter's account), so nothing is scraped: export the files by hand in the **first week of each month**, once the previous month is published. Use Claude in Chrome or do it yourself; each export is free (0 data credits).

Where: Website analysis → Traffic & engagement → add the domains (max 5 per comparison) → set the country and **Last 25 Months** → leave "Engaged visits only" **unticked** → Excel icon next to "Traffic over time" → "Download for free". Save into `inputs/similarweb/` with these names (overwriting last month's file). The two AWS daily files for the DDOG AWS SSO metric are listed in the "AWS SSO web metric" section below; the monthly scheduled task (5th of each month, 9am) pulls all eight:

| File | Country | Domains | Range |
|---|---|---|---|
| `sw_monthly_ww_groupA.xlsx` | Worldwide | chatgpt.com, claude.ai, gemini.google.com, chat.deepseek.com, grok.com | Last 25 months, monthly |
| `sw_monthly_ww_groupB.xlsx` | Worldwide | perplexity.ai, meta.ai, openai.com, anthropic.com, openrouter.ai | Last 25 months, monthly |
| `sw_monthly_us_groupA.xlsx` / `sw_monthly_us_groupB.xlsx` | United States | as above | Last 25 months, monthly |
| `sw_daily_ww.xlsx` | Worldwide | chatgpt.com, claude.ai | last ~6 whole months, **D** (daily) toggle on the chart |
| `sw_consoles_monthly_ww.xlsx` | Worldwide | platform.openai.com, console.anthropic.com | Last 25 months, monthly |

Then run the normal refresh. `similarweb.rb` parses every `sw_*.xlsx` (the file name tells it the granularity; the country comes from the file's Report Details sheet). `load_similarweb.rb` appends new months to the OpenAI and Anthropic tabs, rebuilds Data_Similarweb, and the dashboard's "Consumer web" section updates.

Notes:
- **Engaged vs. total visits.** The OpenAI and Anthropic tabs (the senior associate's layout) use *engaged* visits (more than one page viewed). The loader derives them exactly from the total-visits export: engaged visits = visits × (1 − bounce rate); duration and pages per engaged visit treat each bounce as one page and zero time. Checked on 7-Dec against the existing rows: every overlapping month matches to 3+ decimals. Data_Similarweb and the dashboard show *total* visits.
- **Quarter rows** on the OpenAI / Anthropic tabs (and their quarterly charts) are added only when a quarter is complete, so Q4-26 appears after the December export.
- **console.anthropic.com** is small (~0.2M visits/month) because Anthropic's developer console moved to another domain; do not read it as falling developer usage. Find the current console domain before using it.
- **Daily export** ends at the last whole month (the date picker only offers whole months); "Last 28 days" is the alternative if you need the current month.
- The URL's country and date parameters are ignored when you paste a link; set them with the on-page filters.
- Web only: mobile-app usage is not included; see the Sensor Tower section below.

## Sensor Tower exports (manual, monthly; access from 9-Dec-2026)
Sensor Tower is a paid login, so nothing is scraped and its internal API is **not** used: export with the CSV report builder by hand (or with Claude in Chrome) in the first week of each month, alongside the Similarweb files. Where: Sensor Tower → Workspace → CSV Reports → New Custom CSV. Set **Unified** (iOS + Android), All Countries/Regions, All Devices, Breakdown = Unified Apps + Dates. Apps (8): ChatGPT, Claude by Anthropic, Google Gemini, Grok AI, DeepSeek - Your AI Assistant, Perplexity: AI Agent & Search, Meta AI, Microsoft Copilot.

| File | Metrics | Granularity / range |
|---|---|---|
| `inputs/sensortower/st_monthly_ww.csv` | Downloads (Absolute), Revenue (Absolute), MAU (Absolute) | Month; 1-Jan-2024 to the end of the last whole month |
| `inputs/sensortower/st_dau_daily_ww.csv` | DAU (Absolute) | Day; Last 12 Months preset |

Click **Download CSV**; the file lands in Downloads as `CSV Report (date).csv`. Rename it to the name above (overwriting last month's). The files are UTF-16 tab-separated; `sensortower.rb` handles that. Then run the normal refresh (`--build` to refresh the workbook tabs). Notes: "Microsoft Copilot" includes the Microsoft 365 app, so it is inflated; revenue is in-app purchases only, gross of store fees; Android in China is not covered.

## Gartner / IDC (licensed reference data, on new editions)
Peter's Gartner and IDC logins, used through Claude in Chrome (each download needs your OK). Not part of the daily refresh: these change quarterly or annually.
- **Gartner** documents have a "Download Attachments" ZIP (Excel + CSV). Save the ZIP to `inputs/gartner/`, unzip into its own folder (e.g. `inputs/gartner/ai_spending_3Q26/`). The AI Spending forecast (G00862061; new edition each quarter) is parsed from its CSV. Parsed so far: AI Spending forecast, Market Databook (IT spending), Enterprise Infrastructure Software forecast, ITOM and Security Software vendor market shares. If Chrome stops saving repeat downloads from gartner.com, allow "Automatic downloads" for the site and reload the document page.
- **IDC** market-share and forecast documents have a "Download PPT" deck and a "Data" link (small Excel with every chart's table). Save as `inputs/idc/idc_<topic>_<year>.pptx` and `..._data.xlsx`; the parser reads the `_data.xlsx` files (vendor share tables and year-by-series forecast tables). IDC's Spending Guides are query tools not in our subscription.
- Then: `ruby scrapers/industry_sources.rb && ruby scrapers/load_industry.rb` (rebuilds Data_Gartner_IDC; QA checks that vendor tables sum to their totals and the Gartner total ties to the document).
- Licensed data: internal use only. Quoting a figure in a published note needs Gartner's / IDC's citation approval (check with compliance).

## AWS SSO web metric (DDOG signal)
`scrapers/aws_sso.rb` (in the daily run) turns the Similarweb daily awsapps.com visits into the weekly "% vs prior-quarter average" series used in the Oct/Nov DDOG notes (method in the script header and FINDINGS.md); `load_similarweb.rb` writes it to Data_AWS_SSO and the dashboard shows this quarter and last quarter. Inputs, both from Similarweb Traffic & engagement with domains awsapps.com, signin.aws.amazon.com, console.aws.amazon.com, aws.amazon.com (Worldwide, chart set to **D**):
- `inputs/similarweb/sw_aws_daily_ww.xlsx`: Last 25 Months, daily (760 rows)
- `inputs/similarweb/sw_aws_daily_recent_ww.xlsx`: Last 28 days, daily (gets the current month; Similarweb's daily data lags ~3 days)
Both are parsed by `similarweb.rb` into `clean/similarweb_daily.csv` (overlapping days are identical).

## OpenRouter State of AI report (annual)
- `ruby scrapers/or_state_of_ai.rb` downloads the report's chart data (https://openrouter.ai/state-of-ai-2026.json; also saved as `inputs/openrouter_state_of_ai_2026.json`) into:
  - `clean/or_soai_weekly.csv`: tokens and requests; open-weight share of tokens and spend; agentic / mixed / human tokens; cached share; the 2026 paid tokens / spend / price index; blended price
  - `clean/or_soai_monthly.csv`
  - `clean/or_soai_coding_labs.csv`
  - `clean/or_soai_task_share.csv`
- Run it once per edition; it isn't part of the daily refresh. The dashboard's "State of AI" section and the workbook's Data_SoAI_* tabs are rebuilt from those files on every refresh.
- The report excludes stealth models and some account types, so its weekly tokens run ~5–7% below the official dataset. The quality check allows for that.
- **tokensperday.com** is already scraped daily (`web_misc.rb`). As of 8-Dec its latest observation is still 16-Jul-2026. The dashboard's "Where OpenRouter fits" section charts its company disclosures against OpenRouter.

## Hyperscaler cut (Bedrock / AWS / Vertex / Azure, BYOK): added 9-Dec
- `scrapers/or_hyperscalers.rb` runs in the daily refresh. It builds the files below from data already collected, complete weeks only: provider pages from Sep-2026, with earlier weeks (from mid-Dec-2025) from the senior associate's Codex scrape in `inputs/codex/openrouter_provider_chart_daily_totals_extended.csv`; per-model activity from 3-Nov-2026. Shares use OpenRouter's official weekly total.
  - `clean/or_hyperscaler_weekly.csv`: who served OpenRouter tokens, and what runs on Bedrock
  - `clean/or_anthropic_serving_weekly.csv`: which providers serve Anthropic models
  - `clean/or_byok_weekly.csv`: bring-your-own-key share of prompt tokens by lab
- It feeds the dashboard section "Hyperscalers on OpenRouter" and the workbook tab Data_OR_Hyperscalers.
- Limitation: OpenRouter does not say which cloud a BYOK key belongs to, so Bedrock-keyed traffic can't be isolated. The Bedrock figures are tokens Bedrock served for OpenRouter requests.

## Note exhibits (token note "Token Usage Tracker - Q4 Update"): added 11-Dec
- **Build the data.** `ruby -rcsv scrapers/note_exhibits.rb` writes `clean/note_exhibits.json`: 12 exhibits, each with its caption, chart type, data rows and source.
  - Inputs are clean/ files already refreshed daily, plus `inputs/openrouter_state_of_ai_2026.json` (Ex 6, 8).
  - Ex 5 and Ex 9 (Opus requests and tokens per request; cost per request, indexed) come from `clean/note_cost_per_request.json`, a one-off list-price analysis (data to 20-Dec). Corrected 30-Dec: October had held only 1-5 Oct; Ex 5 now shows requests per day because May starts on 17-May. Rebuild it with `ruby scrapers/note_cost_per_request.rb` (prices: `inputs/openrouter_list_prices_2026-12-10.json`; needs the local-only `inputs/codex/` file) before reusing those two exhibits.
- **Load the workbook.** `ruby scrapers/load_note_exhibits.rb`, with `Token-Tracker_Dec-2026.xlsx` open in Excel.
  - It rebuilds the **Note Exhibits** tab: each exhibit's caption, source and data block sits in column A (blocks at least 24 rows apart, more for long series so ranges never overlap), with its Bernstein-format chart beside it in column I.
  - It exports each chart to `exports/note_exhibits/exhibit_NN.png` for BlueMatrix.
  - Back up the workbook first.
- It then runs `link_workbook.rb` and `organize_workbook.rb`, so the numbers become links and the tab returns to its place.
- **Exhibit 2 fix (22-Dec):** "All others" left out the labs OpenRouter only reports together as "Others" (-4.2T). It is now the total increase less the named labs (+18.0T, 11%).
- **Not part of the daily refresh.** Re-run both scripts only to update the note's charts. The images in BlueMatrix are copies, so a re-run doesn't change them; re-insert them if the numbers move.

## Weekly OpenAI vs Anthropic chart (for Peter): added 15-Dec
- `ruby scrapers/load_weekly_lab_chart.rb` (Mac; open or closed workbook; back up first) rebuilds the tab **Weekly OpenAI vs Anthropic** in `Token-Tracker_Dec-2026.xlsx`.
  - The tab holds weekly OpenRouter tokens for OpenAI and Anthropic in billions, complete Mon–Sun weeks from 5-Jan-2026, from `clean/lab_weekly_spliced.csv` (the same numbers as Data_OR_Lab_Weekly_Long columns F–G).
  - Next to the data is a stacked-area chart titled "OR: Tokens processed per week (B)", the weekly version of Peter's monthly chart. The chart is also exported to `exports/weekly_openai_anthropic.png`.
- The values are links to the data tabs (since 22-Dec), so they update with the refresh, but new weeks are only added when the script is re-run. It isn't part of `--build`.
- `ruby scrapers/load_weekly_coding_chart.rb` does the same for Peter's coding chart. It rebuilds the tab **Weekly Coding vs Agent PRs**: weekly from 5-Jan-2026, OpenRouter coding-app tokens (B, left axis, `clean/or_coding_apps_weekly.csv`) vs agent-attributed GitHub pull requests (K, right axis, Amplifying, `clean/amplifying_agent_prs_weekly.csv`). Chart "Token Usage for Coding Tasks vs. Agent PR Commits"; PNG `exports/weekly_coding_vs_agent_prs.png`. Source line: "OpenRouter, Amplifying, Bernstein analysis". Also static: re-run it to update.
