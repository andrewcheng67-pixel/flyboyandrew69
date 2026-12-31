# CLAUDE.md: AI Token Usage Tracker (Bernstein U.S. SMID-Cap Software)

Read this first. It hands the project over to a new Claude session, written 15-Dec-2026 when the project moved from Andrew's Mac to his Windows PC. Detailed run steps are in `REFRESH.md`, analysis in `FINDINGS.md`, and the talking points for Peter in `BRIEFING_for_Peter.md`.

## 1. What this project is

**People**
- **Andrew Cheng:** Research Associate. The user.
- **Peter Weed:** senior analyst.
- **Luwei Yang:** senior research associate.
- **Coverage:** U.S. SMID-Cap Software (DDOG, NET, CRWD, S, OKTA, PLTR, GTLB, …).

**What it does.** It tracks AI token usage from public web data to support research notes on the AI labs, Datadog's born-in-AI revenue and AWS AI revenue. It produces:
1. **Data.** Ruby scrapers pull OpenRouter, Vercel AI Gateway, Ramp AI Index, Amplifying (agent PRs), npm, Hugging Face, Linear, tokensperday, SEC EDGAR and Google News, plus manual Similarweb, Sensor Tower, Gartner and IDC exports. Output: tidy CSVs in `clean/`.
2. **The Excel model, `Token-Tracker_Dec-2026.xlsx`.** 45 tabs: Contents, **"Note Exhibits"** (the 12 charts for the note), four weekly tabs built for Peter on 22-Dec (Weekly Summary, Open vs Closed Drivers, Coding Split, Price and Spend) and the analysis tabs in use first, then the data they link to. Other live data is in `Token-Tracker_Raw-Data_Dec-2026.xlsx`; the full 76-tab version is in `archive/`. Both live files are rebuilt daily. Structure: REFRESH.md, "Workbook structure".
3. **The dashboard, `dashboard/index.html`.** Self-contained Chart.js. It has about 71 exhibits, numbered automatically in page order. "Ex. N" in our docs means dashboard exhibit N.
4. **Findings and briefings:**
   - `FINDINGS.md`: findings for each note section and the hypothesis scorecard.
   - `BRIEFING_for_Peter.md`: Part A Q&A, Part B and the Datadog implications.
5. **The research note in BlueMatrix.** "Token Usage Tracker - Q4 Update" (document 750325, IND). See section 7.
6. **The DDOG token-signal scenario model,** `analysis/Datadog - Post Q3 2026 - token signal scenario.xlsx`. It isn't on GitHub (it uses Bernstein estimates).

GitHub repo: https://github.com/andrewcheng67-pixel/flyboyandrew69. Project files are in the folder **`token usage/`**. The repo is **public**; Andrew knows and accepted that (it was briefly private around 21-Dec). Only re-flag if genuinely new sensitive data (for example, Bernstein model estimates) would be uploaded.

## 2. Layout

```
CLAUDE.md                     this file
README.md                     short public overview
REFRESH.md                    how to refresh, every source, caveats, manual export steps (the run book)
FINDINGS.md                   findings, hypothesis scorecard, presentation guide (Dash Ex numbers)
BRIEFING_for_Peter.md         Q&A for Peter (4-part format, see §5)
Token-Tracker_Dec-2026.xlsx   live model (rebuilt daily with --build)
Token-Tracker_Raw-Data_Dec-2026.xlsx   live source data no main tab uses (rebuilt daily with --build)
archive/                      full 76-tab workbook from before the 22-Dec clean-up
Token-Tracker_Nov-2026 - cleaned.xlsx   the cleaned November baseline (senior associate's original)
scrapers/                     all code (Ruby stdlib + AppleScript for Excel)
  common.rb                   shared helpers (TU module: HTTP retry, CSV/JSON, QA log, TODAY, alias map)
  run_all.rb                  one-command refresh (scrape -> clean -> checks -> [--build workbook] -> dashboard)
  scheduled_refresh.sh        macOS daily job (LaunchAgent com.tokenusage.refresh, 07:00)
  or_*.rb, vercel.rb, ramp.rb, coding_agents.rb, web_misc.rb, similarweb.rb, sensortower.rb, aws_sso.rb,
  ddog_segments.rb, or_hyperscalers.rb, users_intensity.rb, revenue_checks.rb   scrapers/derivations
  build_workbook.rb, load_*.rb, format_workbook.rb, extend_charts.rb, catchup_charts.rb   Excel loaders (Mac only)
  workbook_layout.rb          which tab lives in which workbook, in what order (single source of truth)
  weekly_drivers.rb           weekly model-family, TypeSafe and open-model series -> clean/or_weekly_drivers.csv
  load_weekly_tabs.rb         Weekly Summary, Open vs Closed Drivers, Coding Split, Price and Spend (runs in --build; --rebuild recreates)
  weekly_tabs_charts.rb       layout, side tables, captions and charts of those four tabs
  load_method_comparison.rb   NOT IN USE since 30-Dec: old vs. new MoM chart (held until Peter confirms)
  model_launches.rb, load_model_launches.rb   data and tab for Model Launches (scrape / --build)
  model_tiers.rb, load_model_mix.rb   heavy/mid/light rules and the Heavy-Mid-Light Mix tab (weekly_drivers.rb / --build)
  load_closed_share_labs.rb   closed-weight share with Meta and TypeSafe separate, Weekly Total Token BH:BM and chart (--build)
  anthropic_or_price.rb       Anthropic's price per 1M tokens on OpenRouter, by day -> clean/or_anthropic_price_daily.csv (daily)
  load_revenue_signal.rb      Tokens vs Revenue tab: lab revenue vs. tokens, tokens x price, web visits, app revenue (--build)
  load_model_replacement.rb   Model Replacement tab: each top lab's tokens = 100%, split by model (--build)
  load_model_prices.rb        list price per model over time, same tab (--build); prices typed in inputs/model_list_prices.csv
  keep_peter_soai.rb          keeps Peter's own formulas and chart on Data_SoAI_Coding_Labs through the rebuild (--build)
  output_fix.rb, load_output_fix.rb   visible output before 25-Jul corrected to official totals (load_* is a one-off, 30-Dec)
  fix_chart_display.rb        one-off, 30-Dec: event labels at their dates, missing titles and axes
  load_jevons.rb              Jevons multiplier on Price and Spend, AC onward (--build); December estimates in inputs/jevons/
  or_request_categories.rb    weekly requests for decision (TypeSafe Jev), embedding, image, video, speech models (daily)
  october_estimate.rb, load_october_estimate.rb, load_october_history.rb   one-off October correction, 30-Dec (REFRESH.md)
  october_split.rb, load_october_split.rb   one-off, 30-Dec: closed-weight breakdown (Drivers Q:T) for October, unnamed test models taken out
  load_one_offs.rb            one-off, 30-Dec: test models and three bursts taken out of Drivers G, H, K, L, Q:X; list at AS83
  load_coding_backout.rb      NOT IN USE since 30-Dec: coding share without Xiaomi and Qwen; Peter kept actual totals
  load_use_case_groups.rb     same eight use-case groups July to December, and all coding vs. coding agents, Share by use case rows 57+ (run by hand to add dates)
  chart_tools.rb              Bernstein-format chart builder used by the two loaders above
  link_workbook.rb            typed numbers -> formulas to the data tabs; checks the note exhibits (runs in --build)
  organize_workbook.rb        Contents tab and tab order (runs in --build)
  dashboard.rb + dashboard_template.html + vendor/chart.umd.min.js   dashboard generator
  note_exhibits.rb            data for the 12 note exhibits -> clean/note_exhibits.json
  load_note_exhibits.rb       writes "Note Exhibits" tab + Bernstein-format charts + exports/note_exhibits/*.png (Mac only)
  load_weekly_lab_chart.rb    "Weekly OpenAI vs Anthropic" tab + chart (Peter, 15-Dec; Mac only, re-run to update)
  load_weekly_coding_chart.rb "Weekly Coding vs Agent PRs" tab + chart (Peter, 15-Dec; Mac only, re-run to update)
  note_cost_per_request.rb    one-off cost-per-request analysis (Ex 5 and 9 inputs) -> clean/note_cost_per_request.json
  analysis.rb                 computes clean/_findings_numbers.json used by docs
  xlsx_reader.rb              stdlib xlsx reader (needs the `unzip` command)
clean/                        tidy CSV/JSON outputs (+ _qa_log.csv: every check of every run)
inputs/                       manual inputs: lab revenue CSVs, Similarweb/Sensor Tower exports, Gartner/IDC, State of AI JSON,
                              list-price snapshot, codex/ (senior associate's scrape)
exports/note_exhibits/        exhibit_01..12.png (the charts in BlueMatrix)
dashboard/index.html          the dashboard
claude/skills/bluematrix-skill/SKILL.md   copy of the BlueMatrix Skill (install it, see §4)
analysis/                     DDOG scenario workbook + memo (local only)
raw/                          local only: raw/<date>/ response archive, raw/logs/, raw/backups/
```

## 3. Install and run

### Requirements
- **Ruby, standard library only.** No gems. The Mac uses system Ruby 2.6; any Ruby 2.6+ works.
- **`unzip`** on the PATH (`xlsx_reader.rb`, used by `similarweb.rb` and `industry_sources.rb`). **`zip`** too, for `extend_charts.rb` and `catchup_charts.rb`.
- **`OPENROUTER_API_KEY`** environment variable, for the keyed OpenRouter datasets. **Never print, log, copy or commit its value.** On the Mac it's set in `~/.zshrc`. Scripts skip the keyed steps if it's missing.
- **Microsoft Excel**, for the workbook steps.
- **No Python, Node or LibreOffice were used**, by design (Python wasn't installed on the Mac). Keep to Ruby stdlib unless Andrew agrees otherwise.
- Run commands with UTF-8: `LANG=en_US.UTF-8 ruby -E UTF-8:UTF-8 scrapers/<script>.rb`. Run from the **project root**; some scripts use relative paths.

### macOS (the setup as built)
```bash
ruby scrapers/run_all.rb            # scrape + clean + checks + dashboard
ruby scrapers/run_all.rb --build    # also update Token-Tracker_Dec-2026.xlsx (Excel via osascript) and extend charts
```
- **Daily job:** `~/Library/LaunchAgents/com.tokenusage.refresh.plist` runs `scrapers/scheduled_refresh.sh` at 07:00.
- **What the job does:**
  - waits up to 10 minutes for the network
  - backs up the workbook to `raw/backups/Token-Tracker_Dec-2026_<date>.xlsx` and keeps the last 14 dated copies; named backups are never rotated
  - runs `--build` once a day
  - logs to `raw/logs/refresh_<date>.log`
- **It does not upload to GitHub.** Upload by hand (see §5).

### Windows (new; not yet tested)
1. Install Ruby (RubyInstaller for Windows, any 3.x without the devkit is fine) and **Git for Windows**. Git Bash includes `unzip`. For `zip`, install Info-ZIP or GnuWin32 zip, or swap those calls for PowerShell `Compress-Archive` (see "known issues").
2. Clone: `git clone https://github.com/andrewcheng67-pixel/flyboyandrew69.git`, then `cd "flyboyandrew69/token usage"`.
3. Set the key once for your user account, typed by Andrew: `setx OPENROUTER_API_KEY "<key>"`. Then open a new terminal.
4. **Scrape and build the dashboard:** `ruby scrapers/run_all.rb`, without `--build`. This should work on Windows apart from the `unzip` dependency. Check `clean/_qa_log.csv` and the run summary at the end.
5. **Workbook steps (`--build`, `load_note_exhibits.rb`) do NOT work on Windows yet.** They drive Excel through AppleScript (`osascript`). Options:
   - (a) port the Excel layer to PowerShell plus Excel COM (`New-Object -ComObject Excel.Application`). `build_workbook.rb`'s helpers `osa`, `tell`, `write_block`, `add_data_tab`, `fill_down` and `sheet_info` are the seam to replace.
   - (b) keep a Mac for `--build`.
   - Ask Andrew which he prefers before starting.
6. **Daily schedule on Windows:** Task Scheduler running `ruby scrapers\run_all.rb` from the project folder at 07:00. Add a network wait and the backup step, mirroring `scheduled_refresh.sh`.
7. Run `scrapers/scheduled_refresh.sh` on the Mac only (zsh, `/usr/bin/ruby`, `$HOME/Claude Code/...` paths).

### Useful environment switches
- `DISABLE_VERCEL=1`, `DISABLE_NEWS_CHECK=1`, `DISABLE_EDGAR=1`: skip those sources.
- `DASH_OUT=<path>`: write the dashboard somewhere else.

## 4. What is NOT in the GitHub repo (bring it over or recreate it)

| Item | Where on the Mac | Needed for | Notes |
|---|---|---|---|
| `OPENROUTER_API_KEY` | `~/.zshrc` | keyed OpenRouter datasets (official daily totals, app rankings, coding agents) | Andrew re-enters it himself; never handle the value |
| `raw/` (~470 MB) | project `raw/` | archive of every raw response by date; logs; workbook backups | Not required to run. History for rolling endpoints (task-spend, context length, Vercel) **only exists in raw/ + clean/**; clean/ is on GitHub, so nothing is lost if raw/ stays behind. Copy `raw/backups/` if you want old workbook versions |
| `inputs/codex/openrouter_model_daily_activity_extended_clean.csv` (43 MB) | project | per-model daily history May–Oct 2026 (cache/input mix, tokens per request); `note_cost_per_request.rb`; backfills | Too big for web upload. Copy over manually (USB/OneDrive) |
| `inputs/gartner/*.zip` (5 zips) | project | none (the unzipped folders ARE on GitHub) | Licensed; optional |
| `analysis/` (DDOG scenario workbook, memo .docx, crosscheck, build scripts) | project | DDOG token-signal scenario; refresh due ~first week Jan-2027 | Kept off the public repo (Bernstein estimates). Copy manually |
| `dashboard/preview_midweek.html` | project | nothing (old preview) | skip |
| BlueMatrix Skill | `~/.claude/skills/bluematrix-skill/SKILL.md` | writing notes into BlueMatrix | Copy in repo at `claude/skills/bluematrix-skill/SKILL.md`; install to `%USERPROFILE%\.claude\skills\bluematrix-skill\SKILL.md` |
| Claude memory notes | `~/.claude/projects/<project>/memory/*.md` | standing rules | Their content is summarized in §5–§7 here |
| LaunchAgent | `~/Library/LaunchAgents/com.tokenusage.refresh.plist` | daily 07:00 run | Recreate as a Windows scheduled task |
| Logged-in browser sessions | Chrome: BlueMatrix, Similarweb (Peter's login), Sensor Tower | manual exports and BlueMatrix | Andrew signs in himself; never type passwords |
| Microsoft Excel | installed app | model | Windows Excel works through COM, not AppleScript |
| Ruby, `unzip`/`zip`, `curl` | system | everything | see §3 |

There are no databases and no `.env` files. Configuration is only the environment variables above.

## 5. Standing rules and decisions (why we work this way)

- **Back up before any workbook edit.** Copy to `raw/backups/<name>_BEFORE-<change>_<date>.xlsx` and tell Andrew the path. If the workbook is open in Excel with unsaved changes, ask before saving or discarding. *Why:* Andrew asked ("make sure to always save a backup").
- **After any change, update the affected docs (REFRESH/FINDINGS/BRIEFING/README/CLAUDE.md) and upload the latest to GitHub, unasked.** Verify each upload by comparing git blob SHAs against the tree API. *Why:* the team works from the repo.
  - On the Mac, uploads went through the GitHub web uploader in Andrew's Chrome. Wait for "processing" to finish before clicking Commit; one early click silently failed.
  - On Windows, use `git` from a clone instead.
  - The daily refresh does NOT upload, so check for stale files every day: compare local SHA1 `"blob <size>\0"+bytes` with `api.github.com/repos/.../git/trees/main?recursive=1`.
- **Drafts and rewrites go in chat, not files.** That covers talking points, shortened versions and note text, unless Andrew asks for a file. *Why:* he said so after a short Part A was written into the briefing file; the long version was restored.
- **Findings for Peter use 4 parts per point:**
  1. what the note hypothesized
  2. agree or disagree
  3. the evidence, with a dashboard "Ex. N" for every figure
  4. what it means for the industry and for Datadog revenue
  
  Peter won't read the charts, so we walk him through them. Avoid surface-level takeaways.
- **SEC/EDGAR:** the automated EDGAR watcher in `revenue_checks.rb` is approved, with a generic User-Agent only. **Never send identifying details (name, email, firm) to the SEC.** Ask before any new automated regulator access.
- **Compliance** cleared all current scraping, including Vercel's `/api/` leaderboard and Google News RSS. Mention robots.txt/ToS for any new source.
- **Sensor Tower:** use the web UI exports only. Never call its internal API with captured CSRF/session tokens.
- **Never handle the OpenRouter key value or any password.** Andrew signs in to sites himself.
- **Every file download needs Andrew's approval.**
- **DDOG model:** never run a full recalculation (Bloomberg/BlueMatrix formulas turn into #NAME?). Set manual calc, recalc only the target sheet, then restore.
- **Never close Andrew's open Word documents.**
- **Data rules (from the senior associate's Codex work):**
  - never split weekly data into days
  - leave reasoning/cache blank when a source doesn't report it
  - one model alias map, in `common.rb`
  - complete days and weeks only
  - OpenRouter use-case data is a 0.25% sample, so label it as an estimate
  - cite OpenRouter (CC BY 4.0)
- **Tell Peter which tab (Andrew, 22-Dec).** Whenever giving instructions to Peter, tell him the workbook tab where he can find the data. He mostly cares about the tabs at the front.
- **Only charts Peter made or asked for go in the workbook (Andrew, 30-Dec).** Suggest any other chart in chat first; Andrew checks with Peter, and it is added only if Peter confirms. This narrows the 22-Dec rule that every new data cut Peter asks for gets a chart, not just columns.
- **Workbook hygiene (Peter, 22-Dec):**
  - Key tabs and exhibits at the front, data at the back, no tab sprawl. Add new tabs to `workbook_layout.rb`.
  - Always reference another tab's data where possible; never type a number that exists elsewhere in the workbook.
- **The workbook is versioned by month** (`Token-Tracker_Dec-2026.xlsx`); the Nov cleaned file is the baseline. R:-drive external links were hard-coded, and a register is kept in "External Link Register" (archive workbook).

## 6. Current status (15-Dec-2026)

- **Daily refresh:** last run 21-Dec at 17:49 (no script failures, 83 of 84 checks); dashboard data through 20-Dec. No runs 17–20 Dec (Mac off), so rolling endpoints missed those days. GitHub updated 21-Dec (6 commits). Peter's two weekly tabs were extended on 21-Dec through the week of 14-Dec (the agent-PR point for that week is blank until Amplifying publishes it); re-run their scripts to extend.
- **Key analysis results** (details and exhibit numbers in FINDINGS.md and BRIEFING_for_Peter.md):
  - **Growth:** OpenRouter ~35T tokens/day in Nov; +57/+32/+39% MoM Sep–Nov; Dec MTD −5%.
    - DeepSeek drove 53% of Aug→Nov growth.
    - Excluding DeepSeek/Tencent, growth was only +1% in Nov; Western labs were +27% in early Dec.
  - **Coding:** coding tokens and agent PRs have been flat since mid-Oct (~51–58T/week).
    - Requests explain 60–70% of growth.
    - Fresh tokens per request rose only 2.9K→3.8K, while total tokens per request went 4.3K→22.6K (re-reading cached context).
  - **Price:** the −81% price per token decomposes into caching 41%, open-weight 35%, input mix 20%. Same-model list prices were +1pt.
  - **Launches:** step-ups four weeks after launch were Opus 5.5 +241%, DeepSeek V4.1 Flash +145% and GPT-5.6 +133% (market ~+47–50%). GPT-6 was −16% and Sonnet 5 −30%.
  - **Jevons:** cost per 1K output tokens fell ~50% since May (0.84¢ to 0.43¢) while price per token fell 81% (corrected 30-Dec; it had read as flat because output before 25-Jul was overstated). Frontier cost per request rose through Sep.
  - **Revenue links:**
    - Anthropic QoQ revenue correlates 0.87 with OpenRouter tokens and 0.84 with claude.ai visits (same quarter, no lead).
    - OpenAI growth has moved to consumers: ChatGPT DAU +13% QoQ, in-app revenue +20%.
    - Datadog segments, Q4 to date: OpenAI +51%, Anthropic +152%, rest ex-China +96%.
  - **Peter's storyline:** the note follows his 9 beats in this order:
    1. growth
    2. coding
    3. requests vs thinking (our data **differs**: it's longer agent sessions, not deeper thinking; flag this rather than silently change his framing)
    4. mix
    5. open weight
    6. releases > price
    7. model quality
    8. Jevons and humans
    9. punch line (labs, AWS and Datadog born-in-AI revenue)
- **BlueMatrix:** "Token Usage Tracker - Q4 Update" (doc 750325, IND, created 10-Dec).
  - Details section entered and approved; 12 exhibits inserted with captions in the image settings.
  - All changes saved. **Not sent to approval.**
  - Authors: Firoz Valliji, Peter Weed, Mark L. Moerdler, Mark Shmulik, Robin Zhu, Luwei Yang, Shelly Tang. The **primary analyst shows as Moerdler, not Weed**; confirm with Andrew whether that's intended.
- **Front page:** written by Peter; his 12 X%/Y%/XXX placeholders were filled 21-Dec with his OK. All compare the Jun–Aug 2026 average with Nov-2026 unless noted:
  - open-weight share ~77% from ~71%
  - closed-weight growth ~16% MoM in Nov vs ~30%/month average earlier in the year
  - OpenRouter 2%+ of all tokens (tokensperday.com estimate, Jul-26)
  - input/output tokens ~+135% (~+145% after the 30-Dec output fix; the note no longer quotes it), cache re-reads ~+390%, requests ~+165% (total ~+315%)
  - implied spend ~+66% (State of AI paid-spend index)
  - DeepSeek (Andrew's pick for "XXX") ~39% share from ~20%
  - Sources: `open_closed_weekly_spliced`, `lab_weekly_spliced`, `or_soai_weekly`, `or_model_daily` + the Codex file.
    - **Checked against the data 21-Dec (three typos also fixed on the page):**
      - *Open share up, closed growth moderating:* holds. December looks like a reversal only because of Meta's free Muse Ember 1.1 (launched 8-Dec, ~13–15T/week). Without Meta, closed volume is ~+15% vs Nov and open share ~75%. The per-model feed (`or_model_daily`) under-records that model; use the rankings feeds.
      - *Coding slowed:* true for Oct–Nov (+19%, +14% MoM vs +61–74% in Aug–Sep), not December (+34%, records).
      - *Lab requests "flat lined" / data not granular enough:* contradicted. OpenAI + Anthropic requests ~+139% Nov vs summer (OpenAI +124%, Anthropic +202%) in the complete weekly series (`or_weekly_text_requests_author`, workbook tab "Weekly Requests_Lab", back to Dec-2025); their tokens per request went only 16.0K to 17.5K vs DeepSeek 15.4K to 41.8K. Wording is Peter's call.
- **Investment Implications:** holds Peter's copy of our lab/AWS/Datadog read-through, with 21-Dec numbers.
- **Note exhibits:** in the workbook's "Note Exhibits" tab (blocks stacked top to bottom, at least 24 rows each and longer for long series; each chart in column I next to its block). PNGs are in `exports/note_exhibits/`.
  - Rebuilt 21-Dec with data through 20-Dec (weekly through the week of 14-Dec). Exhibits 1, 3, 4, 5, 9, 10, 11 and 12 changed; 2, 6, 7 and 8 are fixed-period and unchanged.
  - **Charts get into BlueMatrix via the BlueMatrix Excel plug-in, which only runs on Andrew's work laptop** (Peter's instruction, 21-Dec: no screenshots). Andrew downloads the workbook from GitHub, publishes the charts, then tells Claude, who drags the published charts into the note and sets captions/sources in each image's EDIT panel.
  - **21-Dec:** all 12 published charts are in the note with captions/sources set, and the approved text updates are applied (Details + Investment Implications). Exhibit 4 was first published with a broken range (the old 24-row layout let it overlap Exhibit 5); the layout was fixed and Andrew republished it the same day. Plug-in images in the note update in place when republished under the same name. Earlier pending list, now done: the Details and Investment Implications text updates (December +8% MoM; coding framed as *output* topping out, option B, consistent with Peter's first page; Opus ~108K; 83% price fall; weekend 74% in Dec; Anthropic Q4-to-date +180%; Datadog cohort +54/+164/+122%). Apply them together with the published charts.
- **Peter's build list (22-Dec):** done as four weekly tabs, 29 charts (REFRESH.md, "Weekly tabs for Peter"). Findings are in FINDINGS.md. Not built: use-case shares (existing tab, frozen since 5-Oct) and the token primer (separate note, later).
- **Weekly Total Token (22-Dec):** Peter's cell note "Top 3 AI Labs each open and closed" / "rest" is built in the tab itself (now I140 onward, column S = open share), weekly from 5-Jan-2026. When Peter writes a note in a cell, build it where the note is.
- **Peter's edited workbook (22-Dec, 3pm copy, old 76-tab layout):** the only change since the midday copy was the weekly growth chart in Weekly Total Token. It now replaces ours, with Peter's labels as drawn and our corrected totals. A second copy ("(5)", 4pm) fixed that chart's labels (GPT 5.6, Steady growth) and added H1'26 and H2'26 weekly charts plus "Coding Agent % of TOTAL tokens" (Weekly Token_Coding Agents, column C, with a chart).
  - **Formula corrected:** Peter's column divided every week by the latest week's total (B190 locked), showing 0.3% rising to 25%. Over the same week's total, coding share is ~23-29% since May apart from three weeks (35% in w/c 28-Sep; 19% and 21% in w/c 16 and 23-Nov, when Tencent and DeepSeek jumped), after a 39% peak in March.
  - Two columns were inserted at C:D, so later columns on that tab moved right by two (scripts updated).
  - Peter still edits the old 76-tab layout; send the current workbook.
- **Peter's file is the base (30-Dec).** The live workbook is Peter's edited copy of 29-Dec plus refreshed numbers. Peter's own columns must never be overwritten: Weekly Total Token G, H, S, T, AX:BF; Open vs Closed Drivers AH:AK; Weekly Token_Coding Agents AF, BM:BO; Data_SoAI_Coding_Labs E:F and its chart. Column T holds Peter's typed outlier adjustments; new weeks have none until Peter adds one. Contents stays hidden.
- **Held until Peter confirms (30-Dec):** old vs. new token count, growth excluding the Tencent spike, bring-your-own-key volume. They are in `raw/backups/Token-Tracker_Dec-2026_BEFORE-peter-base_with-23-Dec-charts_2026-12-30.xlsx` (Mac only). To rebuild the last two: `WEEKLY_TABS_EXTRAS=1 ruby scrapers/load_weekly_tabs.rb`.
- **Morning-meeting build (30-Dec).** Added: *Model Launches* tab (release pace, time to peak, closed-weight "others"), regrouped use cases (Share by use case, row 57 on), a like-for-like series and two charts on Open vs Closed Drivers (AM:AQ, G135, K135). Fixed: TypeSafe missing from closed-weight until 5-Oct, and 3-Sep / 6-Oct counted twice. Closed-weight is not getting more efficient and open is not losing request share; Peter's note text says otherwise and is Peter's call. Still open: price vs. performance chart (needs a score source).
- **Peter's 30-Dec copy (2:35pm).** Based on our file before the October fixes; two edits, both on Open vs Closed Drivers: TypeSafe left out of H and K (adopted, REFRESH.md) and typed cuts to TypeSafe requests in F104:F109 (not adopted: the counts are now actual). Untouched copy: `raw/backups/Token-Tracker_Dec-2026_PETER-v7-ORIGINAL_2026-12-30.xlsx` (Mac only).
- **Model Replacement tab (30-Dec).** Peter's request: each top lab's weekly tokens = 100%, split by its main models. New models take over within weeks (FINDINGS.md).
- **Agent share vs. model share (30-Dec).** Peter's request: Coding Split AJ:AN and two charts (columns O to W). Claude Code's share of coding tools rose while Anthropic models' share of coding tokens fell.
- **Output before 25-Jul corrected (30-Dec).** The senior associate's per-model file overstated visible output; it now ties to OpenRouter's official totals (REFRESH.md, "Output correction"). Exhibit 9 changed: Andrew must republish it from the work laptop. The matching Details text and the Exhibit 9 caption were entered in BlueMatrix on 30-Dec (draft only), plus corrected Opus requests per day and OpenAI flagship cost per request.
- **Closed-weight breakdown fixed (30-Dec).** Peter questioned the October dip and early-November spike in fresh input per closed-weight request. Neither was TypeSafe: October's split was re-estimated and unnamed test models were taken out (REFRESH.md, "Closed-weight breakdown, second fix"). Column K (closed tokens per request) leaves them out too, and Price and Spend J, L and N follow (`load_closed_per_request.rb`). Peter has not been told about K yet; the green "rising" arrow on Peter's Input tokens chart no longer fits.
- **One-offs and lab tiers (30-Dec).** Peter asked what the weekly spikes were and for one-off adjustments, plus heavy/mid/light for Anthropic vs. OpenAI. Both done (REFRESH.md "One-offs taken out"; FINDINGS.md). The December rise in open tokens per request is DeepSeek and stays in. Peter also asked whether one open-weight vendor over-indexes to heavy: Moonshot, then Nvidia and Z.ai (FINDINGS.md, no chart yet).
- **Coding share (30-Dec).** Peter saw 53% where we had said 39%; the March cuts came off total tokens only. Peter then deleted those two cuts in the v10 copy (39% peak, REFRESH.md). Untouched copy: `raw/backups/Token-Tracker_Dec-2026_PETER-v10-ORIGINAL_2026-12-30.xlsx` (Mac only).
- **Peter's v11 copy (30-Dec, 5:54pm) was the base of the live workbook.** Same cells as v10, labels changed on two Weekly Total Token charts. Open: Peter's "Tokenmaxxing" label on the open-weight share chart does not match the data (FINDINGS.md); wording is Peter's call. Untouched copy: `raw/backups/Token-Tracker_Dec-2026_PETER-v11-ORIGINAL_2026-12-30.xlsx` (Mac only).
- **List price per model (30-Dec).** Peter's request: three charts on Model Replacement (S5). Old models are mostly not cut; people move to the newest at the same or a lower price (FINDINGS.md). Update `inputs/model_list_prices.csv` when its QA check fails (Gemini 3.8 Flash doubles on 1-Jan-2027).
- **Peter's v12 copy (31-Dec, 10:47am) merged.** Built on v11, no cell changes, two charts edited: *Model Launches* "Top 16 Labs: # of model launches" (growth line removed, Peter's notes) and the growth chart on *Weekly Total Token* ("Increased pace of model releases", "Mid-year plateaus", "Steady growth"). Both were moved into our live file, which keeps the newer work v12 lacked (price charts, 31-Dec refresh, comparable use cases). `load_model_launches.rb` now keeps Peter's launches chart. Untouched copy: `raw/backups/Token-Tracker_Dec-2026_PETER-v12-ORIGINAL_2026-12-31.xlsx` (Mac only).
- **Use cases regrouped (31-Dec).** Bars up to 5-Oct and from Oct-Nov on use different OpenRouter categories, so only the coding total (about half) roughly compares; the chart shows a gap and says so (Peter, midday). Peter's request: old agent steps taken out, three fall points added, coding vs. coding agents chart (REFRESH.md, "Share by use case"). Open in the note's first page: "coding agents reaching >50%" should be nearly 40%, and ~25-30% is coding agents only; not edited, waiting for Andrew's OK.
- **Closed-weight share chart with Meta and TypeSafe (31-Dec).** Peter chose this over a three-lab version with Upstage; it is meant for the note. New chart and columns BH:BM on *Weekly Total Token*, Peter's original kept. Peter was told to edit the 12:05pm version, so expect Peter's next copy to lack this chart: merge Peter's edits into the live file, do not replace it. Still to do: publish from the work laptop, then place it in BlueMatrix with a caption.
- **Tokens vs Revenue tab (31-Dec).** Peter's "why trust OR" request: price x tokens vs. tokens alone, and consumer mixed in. Price x tokens is not a clearly better fit, but gives a far more believable Q4 (FINDINGS.md). First page of the BlueMatrix draft: the "why do we like OR" side note was replaced with this finding on 31-Dec (Andrew OK; Peter still to review; the line on hyperscalers and observability vendors was dropped). Open: the Details paragraph on Anthropic still quotes 0.87 and Q4 token growth without the price caveat. Added the same afternoon: scatter charts, tokens in the 28 days before each run-rate, and Peter's growth chart from Q4'25 (Peter's "killer chart"; Q4'26 to date breaks its line, FINDINGS.md). Then OpenRouter's own price replaced Ramp's as the main view (rows 50-58): Q4 tokens x price is about +5%, not +56% (Ramp, now weighted by tokens: +53%). The BlueMatrix first page now says "about +5%, on OpenRouter's own price" (draft only, Andrew OK; Peter still to review).
- **Peter's v15 copy (31-Dec, 4:04pm) was the base before version 17.** Built on our 2:03pm version. Peter smoothed seven monthly Ramp prices by hand and added a growth table and five charts. Folded in with Ramp's real prices kept and Peter's in their own column (Tokens vs Revenue, J76 on; table at R65; charts from R81 and at M76). We suggested a 5-month average instead of hand-picked prices; waiting for Peter. Peter's v14 copy (2:02pm) had nothing left to fold in. Untouched copies: `raw/backups/Token-Tracker_Dec-2026_PETER-v14-ORIGINAL_2026-12-31.xlsx` and `..._PETER-v15-ORIGINAL_2026-12-31.xlsx` (Mac only). Also open: the $71B September run-rate is implied ($81B at 31-Oct less $10B), not stated in the S-1/A; relabel on hold at Andrew's request.
- **Version 17 (31-Dec, evening) is the live workbook.** Peter's request: the regression from Peter's v16 (saved 5:12pm) plus the chart edits from Peter's v13 ("CHARTS FOR NOTE", 5:13pm). v13 had no cell changes; its charts on Open vs Closed Drivers, Weekly Total Token and Weekly Token_Coding Agents were moved over whole. The regression sits at R65 of Tokens vs Revenue, not in Peter's rows 37-47, which the quarter table reuses in January. Open: whether the Q4 estimate should also take off the 10 points in Peter's error formula ($31.5B vs. $29.8B, FINDINGS.md). Untouched copies: `raw/backups/Token-Tracker_Dec-2026_PETER-v13-CHARTS-ORIGINAL_2026-12-31.xlsx` and `..._PETER-v16-ORIGINAL_2026-12-31.xlsx` (Mac only).
- **Jevons cliff test (30-Dec).** Peter wants single-model price cuts tested, or the Jevons piece left out. Ten cases were measured in chat; on hold at Andrew's request, nothing built.
- **Jevons text to revisit (Peter, 30-Dec):** total tokens vs. total cost is not like for like because the mix shifts to cheaper tokens; Peter suggests testing about 10 single-model price cuts ("cliff test"). Not to be built until the Jevons point is edited.
- **Heavy-Mid-Light Mix tab (30-Dec).** Peter asked for it on 28-Dec; Robin gave the OpenAI + Anthropic tiers on 29-Dec. The open-weight tiers are our proposal and wait for Robin's check.
- **Robin's Jevons workbook (30-Dec).** `~/Downloads/Jevons_OR_combined.xlsx`: inputs match ours exactly. Added 30-Dec to Price and Spend (columns N to BP), every value matching. Open with Robin: DeepSeek V4.1 Flash cache price (14-Dec version), and the Q4 bar is an estimate.
- **Old vs. new token count (23-Dec):** Peter asked why MoM growth changed. The old source caps bring-your-own-key traffic; the official totals don't (FINDINGS.md).
- **"SPLIT OAI/ANT" (22-Dec):** the Datadog chart in Weekly Token_Coding Agents is now split into Claude Code and Codex, with the "what grew" model-family chart below it. Peter's note text was removed from the chart once both parts were answered (Andrew's OK).
- **Workbook clean-up (22-Dec):** 76 tabs down to 35, typed numbers linked, Peter's two cell notes and his annotations on four charts carried over from his edited copy.
  - *Weekly Total Token* now uses official totals from 31-Aug on (week of 16-Nov: 315T, was 213T).
  - Exhibit 2 in the BlueMatrix note now shows the corrected "All others" bar (+18.0T, 11%).

## 7. BlueMatrix workflow (the BlueMatrix Skill) and how captions are done

The skill is at `claude/skills/bluematrix-skill/SKILL.md` in the repo; install it as in §4. The gated workflow Andrew set:
1. Understand the notes and context; ask follow-ups.
2. Draft in chat, either the full note or the section he names (for example, Details).
3. Wait for his explicit OK.
4. Enter the approved text in BlueMatrix: https://bernstein-autonomous.bluematrix.com/sellside/Home.action. Andrew is already logged in.
   - Open the document from its Status (pencil) link. The title opens the read-only DocViewer.
   - **Save drafts only. Never click Send to Approval, publish, submit or distribute.**
5. Build any exhibits in the right Excel file in Bernstein format.
   - **Workbooks:**
     - Token notes → `Token-Tracker_Dec-2026.xlsx`, "Note Exhibits" tab.
     - DDOG notes → the DDOG analysis workbook (no full recalc).
     - Ask for other companies.
   - **Chart format:**
     - Arial; axis and legend 8pt; title ~9.6pt, not bold.
     - Theme palette in order: #1E9BD7, #1F497D, #1CD8C0, #0E6C60, #8C8C8C, #43377D.
     - Legend at the bottom; no gridlines; 2pt lines with explicit palette colours (setting the weight alone turns lines black).
     - Gaps for blanks; category labels as text; reverse order for horizontal bars; category labels "low" when there are negatives.
     - Export each chart as PNG: `copy picture` → clipboard `«class PNGf»`. `save as picture` fails.
6. Insert the charts into BlueMatrix with the correct captions.

**How to put charts and captions in (Andrew taught this, 11-Dec):**
- **Uploading images.**
  - Use the left **Images** panel (file input; roughly 10 files per upload).
  - Filter the library by filename.
  - Drag a thumbnail onto an empty component. Make an empty one with the "+" on a component's bottom edge; it inserts directly after that component.
- **Captions never go in the text boxes.** To set an exhibit's caption:
  1. **Double-click the chart image.** A small toolbar appears with **trash** (delete), a **timer icon** (revision history) and a **gear with "EDIT"**.
  2. **Click EDIT.** A panel opens on the right with Rank, Image Type, Image Size, Caption, Sub-caption, Source, Alternative Text, Footnote and "Include in HTML Gallery".
  3. Set **Image Type = Exhibit**. BlueMatrix then numbers the exhibits (Rank) and renders "Exhibit N - <caption>" above the chart.
  4. Type the takeaway sentence in **Caption**, without the "EXHIBIT N:" prefix.
  5. Put the providers in **Source** without the "Source:" prefix, for example "OpenRouter, Bernstein analysis". BlueMatrix renders "*Source: …*" in italics under the chart.
  6. Click **SAVE**, then reopen EDIT once to confirm. Rank shows 1 until the type is saved, then the exhibit's position.
- **Text boxes:** keep only the note's paragraphs. Split the body only where a chart must sit between paragraphs. Delete leftover empty components with the component's own "Delete Component" control.
- **Gotchas:**
  - Clicks that miss can land on a section's "Click to add component…" placeholder (for example, Financial Forecasts) and create an empty component. Check, and delete it.
  - When screenshots look stale or offset, page coordinates from `getBoundingClientRect()` are the ones clicks hit.
  - Before any key press, confirm `document.activeElement` is inside the intended component.
  - Paste approved text as HTML through the clipboard into a component, then select all and paste.
  - Verify the text by hashing the components' `.bm-component-data` text against the approved draft.
- **Writing style:**
  - Bernstein house style.
  - Bold lead-in sentence per paragraph.
  - Figures backed by exhibits.
  - Captions state the takeaway, not the topic.

## 8. Known bugs and issues

1. **Excel automation is macOS-only** (AppleScript/osascript), so `--build` and `load_note_exhibits.rb` fail on Windows until ported (§3).
2. **`unzip`/`zip` shell commands** are needed by `xlsx_reader.rb`, `extend_charts.rb` and `catchup_charts.rb`. On Windows, install them or port to PowerShell `Expand-Archive`/`Compress-Archive`.
3. **No automatic GitHub upload.** 12–14 Dec went un-uploaded until 15-Dec. Add a push step on Windows (`git add/commit/push` after the run) if Andrew agrees.
4. **Open revenue-check flags:**
   - 15-Dec: "Anthropic possible newer figure $100.0B (saastr.com, 17-Nov)". It's likely a forecast, so verify on Bloomberg before changing `inputs/anthropic_quarterly_revenue_sec.csv`.
   - 12-Dec: OpenAI $40B corroborated by only one outlet.
5. **AWS SSO metric (awsapps.com)** stepped down ~19% on 9-Nov-2026, with no matching move on other AWS domains. Unresolved and flagged.
6. **Data gaps:**
   - Per-model input/cache/tool-call data has a permanent gap from 3-Sep to 2-Nov-2026 (30-day rolling endpoint). Oct-6..Nov-2 was rebuilt from Internet Archive captures (`clean/or_model_daily_wayback.csv`); October request counts are partial, so all tabs and the dashboard use corrected October figures since 30-Dec (REFRESH.md, "October correction"). Cached share and tool calls per request for October are still partial.
   - Exhibit 5's caption was reworded on 30-Dec (Andrew's OK): the old "surged after Opus 4.8" was not supported by the corrected data. **Open:** Exhibits 5 and 9 need republishing from the work laptop; then update Exhibit 5's source line in BlueMatrix, which still says October is partial.
   - The keyed rankings dataset has no rows for 2025-06-15 or 2025-07-15.
   - tokensperday (to 16-Jul-2026), HF agent-usage (to 30-Sep) and linear.app (to 3-Aug) are stale at the source.
7. **Rolling endpoints** (task-spend, context length, Vercel) only build history if the scraper runs regularly. Missed days are lost.
8. **Dashboard exhibit numbers** shift whenever cards are added. Re-check the "Ex. N" references in FINDINGS/BRIEFING after any dashboard change.
9. **BlueMatrix document is open in the Mac editor.** Click Exit so Peter doesn't hit component locks.
10. **Coding vs Peter's "topping out" beat.** Coding-app tokens hit records of 70.1T and 77.8T in the weeks of 7 and 14 Dec while agent PRs stayed flat (~2.2–2.3M). Resolved 21-Dec by framing it as coding *output* topping out (Exhibit 4 caption updated in the workbook; note text updated 21-Dec). Recent weeks get revised up as OpenRouter adds late data.

11. **Excel drops formulas over 255 characters** when set through AppleScript's `set formula`, with no error. Always go through `tell()` in `build_workbook.rb`, which works around it.

## 9. Next steps

1. **On the Windows PC:**
   - install Ruby and Git (with `unzip`)
   - set `OPENROUTER_API_KEY`
   - clone the repo and copy over the local-only items in §4
   - run `ruby scrapers/run_all.rb`
   - compare `clean/` and the QA summary with the last Mac run
2. **Decide the Excel path on Windows:** a PowerShell/COM port of the workbook layer, or keep the Mac for `--build`. Then set up Task Scheduler (07:00) and, if wanted, auto-push to GitHub.
3. **Token note:**
   - Peter and Luwei review the Details section.
   - Confirm the primary analyst (Moerdler vs Weed).
   - Settle the front-page points flagged for Peter (§6) before the note goes to approval.
   - Re-check the "Our data vs Peter's beats" verdicts on fresh data.
4. **DDOG token-signal scenario refresh** after Q4-26 closes (~first week Jan-2027):
   - take Q4 inputs from `clean/ddog_segments_quarterly.csv`
   - targeted recalc only; back up first
   - update the memo and crosscheck
   - add a consumer-side input for OpenAI
5. **Backtest the punch line.** Test Datadog born-in-AI and AWS AI revenue against the token signals; AWS needs Amazon 10-Q data, so ask before any EDGAR access.
6. **Verify the Anthropic $100B revenue headline** on Bloomberg.
7. **Monthly manual exports:** Similarweb and Sensor Tower (steps in REFRESH.md); Gartner/IDC on new editions; OpenRouter State of AI annually (`or_state_of_ai.rb`).
