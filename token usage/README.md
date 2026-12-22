# Token usage tracker

New Claude session or new machine? Start with `CLAUDE.md` (setup incl. Windows, decisions, status, what is not in this repo).

Everything behind the team's AI token-usage research (U.S. SMID-Cap Software): scrapers and loaders, the token-usage Excel model, the dashboard, findings, and the source data as of 8-Dec-2026.

- `Token-Tracker_Dec-2026.xlsx`: the live model. Start with its Contents tab (`Token-Tracker_Nov-2026 - cleaned.xlsx` is the cleaned November baseline it was built from)
- `Token-Tracker_Raw-Data_Dec-2026.xlsx`: other live source data, kept out of the main model
- `archive/`: the full 76-tab model as it was before the 22-Dec-2026 clean-up
- `FINDINGS.md`: findings for each section of the draft note, the Datadog AI-native segment read-through (OpenAI / Anthropic / rest ex-China), and answers to the 8-Dec review comments
- `REFRESH.md`: how to run a refresh, sources, caveats, the daily/monthly automation, Similarweb / Gartner / IDC / AWS SSO steps, one-off backfills
- `dashboard/index.html`: the dashboard (self-contained; open in a browser). Charts run from Jan-2025 where the data allows
- `scrapers/`: Ruby (macOS system Ruby 2.6, standard library only) plus AppleScript for Excel; `ruby scrapers/run_all.rb --build` runs everything
- `clean/`: tidy CSV outputs from every source, including the long lab/open-weight history and the Datadog segment tables
- `inputs/`: lab revenue inputs, Similarweb exports, Gartner and IDC downloads (unzipped), the data-request list
- `exports/`: Amplifying agent-marked PR export

**History notes (8-Dec):**
- **Before Dec-2025:** OpenRouter's 52-week charts are extended back to Jan-2025 with OpenRouter's official daily dataset.
- **Per-request, cache and token-mix history (May–Oct 2026):** from the senior associate's Codex scrape, with Oct-6..Nov-2 rebuilt from Internet Archive captures (`clean/or_model_daily_wayback.csv`).
- **AWS SSO metric:** covers Q1-25 to date; Q1-25 is estimated.

Sources: OpenRouter (CC BY 4.0, cite "OpenRouter"), Vercel AI Gateway, Ramp AI Index, Amplifying, npm, Hugging Face, Linear, tokensperday, SEC EDGAR, Internet Archive; Similarweb, Gartner and IDC (shared with the vendors' permission). The OpenRouter API key is read from the environment and is not stored here.

Not included: `raw/` (response archives, logs and workbook backups), the 43 MB Codex source file (`inputs/codex/`), and internal analysis that uses Bernstein model estimates.
