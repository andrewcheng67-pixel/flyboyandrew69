# Token usage tracker

Everything behind the team's AI token-usage research (U.S. SMID-Cap Software): scrapers and loaders, the token-usage Excel model, the dashboard, findings, and the source data as of 7-Dec-2026.

- `Token-Tracker_Dec-2026.xlsx`: the live model (`Token-Tracker_Nov-2026 - cleaned.xlsx` is the cleaned November baseline it was built from)
- `FINDINGS.md`: findings for each section of the draft note
- `REFRESH.md`: how to run a refresh, sources, caveats, the daily/monthly automation, Similarweb / Gartner / IDC / AWS SSO steps
- `dashboard/index.html`: the dashboard (self-contained; open in a browser). `preview_midweek.html` shows the week-to-date estimate
- `scrapers/`: Ruby (macOS system Ruby 2.6, standard library only) plus AppleScript for Excel; `ruby scrapers/run_all.rb --build` runs everything
- `clean/`: tidy CSV outputs from every source
- `inputs/`: lab revenue inputs, Similarweb exports, Gartner and IDC downloads (unzipped), the data-request list
- `exports/`: Amplifying agent-marked PR export

Sources: OpenRouter (CC BY 4.0, cite "OpenRouter"), Vercel AI Gateway, Ramp AI Index, Amplifying, npm, Hugging Face, Linear, tokensperday, SEC EDGAR; Similarweb, Gartner and IDC (shared with the vendors' permission). The OpenRouter API key is read from the environment and is not stored here. Not included: `raw/` (response archives, logs and workbook backups).
