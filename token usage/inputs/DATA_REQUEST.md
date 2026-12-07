# Data request: Similarweb, Sensor Tower, IDC, Gartner

Save each export as **CSV or Excel**, unedited, into the folder shown, using the file names below. Keep each export's default columns; don't reformat or delete rows. When a tool caps the date range, split it into several files (e.g. `_part1`, `_part2`).

Time frames (same across sources so they line up with the token data):
- **Monthly:** Jan-2023 → Nov-2026 (pre-ChatGPT-scale baseline through the latest full month)
- **Daily:** 1-Jun-2026 → 6-Dec-2026 (overlaps the daily OpenRouter / Vercel data; needed for weekly views and the DDOG same-week-vs-last-quarter signal)

Geography: **Worldwide**, plus a separate **United States** export where marked [US].

---

## 1. Similarweb → `inputs/similarweb/`

**Domains** (as their own domains, not including subdomains, unless noted):

| Lab | Domains |
|---|---|
| OpenAI | chatgpt.com, openai.com |
| Anthropic | claude.ai, anthropic.com |
| Google | gemini.google.com (subdomain) |
| DeepSeek | chat.deepseek.com (subdomain), deepseek.com |
| xAI | grok.com |
| Perplexity | perplexity.ai |
| Meta | meta.ai |
| Developer consoles (API demand proxy) | platform.openai.com (subdomain), console.anthropic.com (subdomain), openrouter.ai |

**Metrics:** Visits, Engaged Visits (if your plan has it), Unique Visitors, Avg. Visit Duration, Pages per Visit, Bounce Rate. **Device:** Desktop + Mobile Web combined, plus the split if it's a separate export.

| File | Granularity | Range | Geography |
|---|---|---|---|
| `sw_monthly_ww.xlsx` | Monthly | Jan-2023 → Nov-2026 | Worldwide |
| `sw_monthly_us.xlsx` | Monthly | Jan-2023 → Nov-2026 | US |
| `sw_daily_ww.xlsx` | Daily | 1-Jun-2026 → 6-Dec-2026 | Worldwide (chatgpt.com and claude.ai at minimum) |

**DDOG signal (separate):** the "AWS SSO web metrics" series from the Oct-26 Datadog note. Ask your senior associate for the exact domain(s) and settings they used, then export the same view **monthly Jan-2023 → Nov-2026 and daily 1-Jun-2026 → 6-Dec-2026** as `sw_aws_sso_monthly.xlsx` / `sw_aws_sso_daily.xlsx`.

---

## 2. Sensor Tower → `inputs/sensortower/`

**Apps** (iOS + Android combined; if combining isn't available, export each platform separately):
ChatGPT, Claude, Google Gemini, DeepSeek, Grok, Perplexity, Meta AI, Microsoft Copilot.

**Metrics:**
- Usage: **MAU, DAU**, Sessions (total and per user), Time Spent / Avg. session duration
- Acquisition: **Downloads**
- Monetization: **Revenue** (in-app purchases, i.e. consumer subscriptions)

| File | Metrics | Granularity | Range | Geography |
|---|---|---|---|---|
| `st_usage_monthly_ww.xlsx` | MAU, sessions, time spent | Monthly | Jan-2023 → Nov-2026 | Worldwide |
| `st_usage_monthly_us.xlsx` | MAU, sessions, time spent | Monthly | Jan-2023 → Nov-2026 | US |
| `st_dau_daily_ww.xlsx` | DAU, sessions | Daily | 1-Jun-2026 → 6-Dec-2026 | Worldwide |
| `st_downloads_revenue_monthly_ww.xlsx` | Downloads, revenue | Monthly | Jan-2023 → Nov-2026 | Worldwide |

---

## 3. IDC → `inputs/idc/`

Reference data (annual/semiannual, not weekly). Latest editions available to you:

| Report | What to pull | File |
|---|---|---|
| **Worldwide Semiannual Software Tracker** (or Software Market Forecast) | Software revenue by segment and by vendor, 2022–2026 actual/estimate + forecast to 2029, worldwide (US if available) | `idc_software_tracker.xlsx` |
| **Worldwide AI and Generative AI Spending Guide** | AI spending by technology (software / services / hardware), by use case and industry, 2023–2029 | `idc_ai_spending.xlsx` |
| Vendor-share reports for covered segments (see section 5) | Market share by vendor, latest 3 years | `idc_share_<segment>.xlsx` |

## 4. Gartner → `inputs/gartner/`

| Report | What to pull | File |
|---|---|---|
| **IT Spending Forecast** (latest quarterly) | Software spending by segment, 2023–2027 | `gartner_it_spending.xlsx` |
| **GenAI spending forecast** | GenAI spend by segment (software, services, devices, servers), 2024–2027 | `gartner_genai_spending.xlsx` |
| **Market Share** reports for covered segments (section 5) | Vendor revenue and share, latest 3 years | `gartner_share_<segment>.xlsx` |

Prefer the Excel/data downloads over PDFs. If only a PDF is available, save the PDF; I can extract the tables.

## 5. Segments to pull (mapped to the coverage list)

| Segment | Covered names |
|---|---|
| Observability / APM & monitoring | DDOG |
| Security: network/firewall, SASE/SSE, endpoint, identity | PANW, FTNT, ZS, NET, CRWD, S, OKTA |
| IT service management | NOW |
| Application development / DevOps / collaboration | TEAM, GTLB |
| Communications platforms (CPaaS / UCaaS) | TWLO, ZM |

Start with **Observability** (it feeds the DDOG read-across). The rest can follow.

---

## Priority order
1. Similarweb monthly worldwide + daily (chatgpt.com, claude.ai first)
2. Sensor Tower usage monthly worldwide + DAU daily
3. AWS SSO series (ask your senior associate for the settings)
4. US splits for both
5. IDC/Gartner (observability first)

Before anything from these sources goes into a published note, check with compliance or the data team what can be shown and how to attribute it (licences are usually for internal use).
