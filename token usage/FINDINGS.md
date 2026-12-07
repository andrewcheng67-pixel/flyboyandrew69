# Token usage note — refreshed findings (data through 2 Dec 2026)

Draft for Andrew and Peter to edit. Each section follows the draft note's order. Each bullet gives the claim, the number, the exhibit it supports, and caveats in *italics*. All numbers come from `clean/_findings_numbers.json` (produced by `scrapers/analysis.rb`) and the new `Token-Tracker_Dec-2026.xlsx`.

---

## Headline changes since the draft
1. **Growth hasn't plateaued.** On OpenRouter's official daily totals (API dataset), monthly tokens grew Sep +52%, Oct +37% and Nov +35%, reaching 1,061T in November (about 35T/day). The top-models chart used in Weekly Total Token shows a slower but steady +30–32% MoM. *The draft's "incremental growth is plateauing" headline should be reworded.*
2. **Open-weight models now take most of the increase.** Open-weight share of OpenRouter tokens went from about 70% in Aug to 78–82% in Nov. Open-weight models captured 83% of the extra weekly tokens between Aug and Nov (+132T/week vs. +28T for closed).
3. **Closed-weight volume is still growing, but slowly.** Closed-weight weekly tokens rose from 27T (week of 24-Aug) to 56T (week of 23-Nov). This supports the draft's "competition remains somewhat stable on closed weights" point.
4. **DeepSeek and Tencent lead the share gains.** DeepSeek's token share went from 22% (Aug) to 37% (Nov) and Tencent's from 12% to 19%. OpenAI fell from 13% to 7%, and Google from 8% to 3%. Anthropic held steady at about 6%.
5. **Prices are falling fast in corporate data too.** Ramp's realized blended price fell from $0.71 to $0.42 per million tokens between late Aug and late Nov (OpenAI $0.53→$0.32, Anthropic $0.82→$0.48). The average discount rose from 11.3% to 13.1% (Oct→Nov). This supports "price drives share shift."
6. **Context windows keep getting longer.** 65% of OpenRouter tokens now come from requests with 100K–1M tokens of context, up from 35% in early Jun-26 and 16% in Jan-26.
7. **Coding agents are about a fifth of OpenRouter.** The top 100 coding apps used 54.5T tokens and 615M requests in the week of 23-Nov, up from 32.4T and 349M in late Aug. Hermes Agent (open source) is #1 at 13.4T/week. Claude Code is #2 at 11.9T/week, up 2.6x since August.

---

## How much growth is left on an adoption basis?
- **Corporate adoption is still rising, but more slowly.** Ramp: 56.8% of US businesses paid for AI in Oct-26, vs. 54.7% in Jul-26 and 43.5% in Oct-25 (+13pt YoY, but only about 0.7pt/month recently). [Data_Ramp_Adoption]
- **Anthropic leads OpenAI in business adoption on Ramp:** 44.7% vs. 40.5% of businesses (Oct-26); xAI 6.3%, DeepSeek 0.2%. [Ramp vendor adoption]
- **Consumer web usage has nearly plateaued while tokens compound.** Monthly web visits to the seven main AI assistants (ChatGPT, Gemini, Claude, DeepSeek, Grok, Perplexity, Meta AI) were 10.4B in Nov-26: +28% YoY but only +2% since May-26 (10.2B). Over the same May→Nov months OpenRouter tokens grew 8.6x (123T → 1,061T). The US grew faster than the world (+15% May→Nov, to 1.9B visits). [Similarweb, Data_Similarweb; dashboard "Consumer web"]
- **Within that flat total, share is shifting to Claude and Gemini.** ChatGPT's share of assistant web visits fell from 72% (Nov-25) to 57% (Nov-26) and its visits are flat YoY (5.84B → 5.89B). Gemini rose from 17% to 24% (it was 28% in May-26); claude.ai rose from 2% to 14% (7.8x YoY, 1.41B visits in Nov-26; +50% from early Jun to late Nov on daily data). In the US, Claude (15.8%) is now level with Gemini (15.9%). [Similarweb]
- *Caveats: Similarweb web estimates only - mobile apps are excluded, and app usage is a large share for ChatGPT, so levels understate usage. The model's OpenAI/Anthropic tabs use engaged visits (~70% of all visits); the numbers above are total visits. Sensor Tower app data would complete the picture.*
- *"[???] Europe lags": no source in hand. Candidates are the Eurostat ICT survey (share of EU enterprises using AI, annual) and the US Census BTOS AI-use question (biweekly). Tell me if you want either pulled.*

## How variant is token consumption per user?
- **Heavy users pull away from the median.** Ramp AI spend per employee per month, Oct-25 → Oct-26:

  | | Oct-25 | Oct-26 | Change |
  |---|---|---|---|
  | Median | $5 | $16 | ~3x |
  | Top-10% median | $222 | $792 | 3.6x |
  | Top-1% median | $3,127 | $10,130 | 3.2x |

  The top 1% spend about 600x the median. [Data_Ramp_SpendPerEmployee]
- **Country view ([ex5]):** tokensperday.com country series is in Data_TokensPerDay. *That site's last measured point is 16-Jul-2026; everything after is its own 2.2x/yr extrapolation. Exhibit 5 should say so or end at July.*
- **Corporate token spend vs. volume by lab (Ramp, week of 21-Nov):** Anthropic has 61% of spend and 58% of volume; OpenAI 35% and 40%. OpenRouter looks very different (Anthropic about 6%, DeepSeek 37%). This is the clearest evidence that enterprise buyers (Ramp) and developer/indie traffic (OpenRouter) are different markets.

## Overall token consumption tends to move in waves
- **Monthly OpenRouter tokens** (Weekly Total Token tab, 4-week normalized; Exhibit 1):

  | Jun | Jul | Aug | Sep | Oct | Nov |
  |---|---|---|---|---|---|
  | 177T | 230T | 369T | 486T | 635T | 834T |

  MoM growth: Jul +30%, Aug +60%, Sep +32%, Oct +30%, Nov +31%. Quarterly: 3Q26 1,178T (+180% QoQ); 4Q26 quarter-to-date (Oct+Nov) is on pace for about +87% QoQ.
- **Model launches still drive spikes.** Tencent HY4-Flash launched 16-Nov at about 24T/day for its first 4 days, taking Tencent's weekly tokens from 20T to 116T in one week before falling back to 32T. *OpenRouter's top-models chart excludes most of that launch traffic (18T vs. 116T in the author chart). Weekly Total Token uses the top-models chart, so its week of 16-Nov is understated relative to the lab data.*
- **Ramp corporate token spend** "fell 10.6% vs. the same week last month" (Ramp commentary, week ending 27-Nov). That's consistent with falling unit prices rather than lower volume.

## AWS SSO web metric (DDOG traditional-customer signal; Exhibits 1–3 of the Oct/Nov DDOG notes)
- **Method recovered (7-Dec):** Similarweb daily visits to **awsapps.com** (AWS IAM Identity Center / SSO login portals), worldwide, desktop + mobile web; Sunday–Saturday weeks, week 1 = the week containing the quarter's first day; each week's average daily visits vs. the prior quarter's average. Against the 4-Nov note, Q3-26 matches within ~1pt every week, and week-to-week moves correlate 0.97–0.99 across all four published lines. Three lines sit 2–6% off in level (her Q2-25, Q3-25 and Q3-26 baselines vs ours), probably Similarweb revisions since her export or a baseline adjustment ("adj."). Our plan only reaches back to Nov-2024, so the 2023–24 lines can't be rebuilt. [Data_AWS_SSO; dashboard "AWS SSO"]
- **Q3-26 (vs Q2 avg):** weeks ran −5% to +7%, ending +6% in early October, below 2025's +12–19% path, consistent with the note's "weaker than expected".
- **Q4-26 so far (vs Q3 avg):** the first six weeks were −0% to +7% (the note's "early Q4 signals are stronger"). **From the week of 8-Nov the series dropped to −17%, −17% and −27% (Thanksgiving week).** The same weeks of 2025 were +3% to +6% (−5% Thanksgiving week).
- **Caution on the November drop:** weekday awsapps.com visits stepped down from ~750K to ~600K/day overnight on Mon 9-Nov and stayed there through 4-Dec. signin.aws.amazon.com (−6%), console.aws.amazon.com (−5%) and aws.amazon.com (−1%) didn't move with it. An overnight, persistent step in one domain looks more like a measurement or routing change (e.g. AWS moving part of the login flow to another domain, or a Similarweb panel change) than a demand collapse. **Flag to Peter before using Q4-26 from this series; worth asking the senior associate whether she sees the same.**

## Industry reference data (Gartner / IDC; licensed, internal use)
- **Observability: Datadog is gaining share fast.** IDC puts worldwide IT operations management software at $26.0B in 2025 (+16.1%). Datadog is #2 with 12.0% share (up from 11.1%), growing 26.3%, behind Cisco at 15.1% (+14.8%, includes Splunk). Dynatrace is 7.0% (+18.3%) and New Relic 5.3% (+18.6%); Grafana Labs grew 58.9%. Public cloud is 64% of the market, up from 61%. [IDC US54267026, Jun-2026; Data_Gartner_IDC]
- **ITSM: ServiceNow holds 37% of a $12.1B market** (2025, +12.2%), growing 12.6%; Atlassian is #2 at 6.8% (+25.8%). [IDC US53598826]
- **Cybersecurity software: $138.8B in 2025, forecast to reach $270.5B by 2030** (14.3% CAGR); public cloud is 79% of 2025 revenue. [IDC US53665725, Mar-2026]
- **Gartner's AI spending forecast:** $2.75T in 2026 (+53%), $7.0T by 2030; 57% of 2026 is infrastructure. GenAI models (foundation + specialized) are only $28B in 2026 and consumer chatbots/assistants $26B. **Gartner looks low versus the labs:** Anthropic alone booked $33.2B of GAAP revenue in Q1–Q3 2026 (S-1/A-3), more than Gartner's full-year 2026 foundation-model segment ($23.3B). The definitions differ (Gartner splits spend across consumer, agentic and embedded segments), but this supports using token data and lab disclosures rather than analyst forecasts for the growth argument. [Gartner G00862061, Oct-2026]
- **Gartner IT spending (Market Databook 3Q26):** $6.39T in 2026 (+13.2%); software is $1.46T (+14.1% in constant currency per the document). AI is moving spend into data-center systems (+71.5% in 2026, $879B). Within software, "AI platforms and models" is $64B in 2026 (+63%), still only 4% of software. [Gartner G00862058, Sep-2026]
- **Gartner's view of the covered infrastructure markets (2025 → 2026, 2025–30 CAGR):** IT operations $61.8B → $69.8B (+12.9%, 10.4% CAGR); security software $101.4B → $117.9B (+16.3%, 14.2%); database management $140.2B → $166.8B (+18.9%, 17.4%); application development $27.3B → $31.3B (+14.8%); CPaaS $15.1B → $17.0B (+12.3%). [Gartner G00862056, Sep-2026; the forecast's scope is wider than the Databook's "infrastructure software" line, so don't mix totals across the two]
- **Gartner ITOM shares (2025) agree with IDC on Datadog.** Across all ITOM categories Datadog has $3.33B of revenue (+27.4%, 5.4% of a $61.8B market Gartner defines more broadly than IDC). In the "Observability Platforms" category ($9.7B, +15.1%) Datadog grew 33.9%, faster than Dynatrace (+18.9%), Cisco/Splunk (+3.3%) and New Relic (+3.5%); only Grafana Labs grew faster (+55.6%). [Gartner G00851902]
- **Gartner security software shares (2025):** market $110.0B (+15.0%); CrowdStrike $4.0B (+21.6%), Okta $2.8B (+11.8%), Palo Alto Networks $2.2B (+21.3%), Zscaler $2.1B (+19.0%), SentinelOne $0.9B (+22.4%). Fortinet shows only $0.3B because Gartner counts its appliances as hardware, and Cloudflare isn't tracked in this market. [Gartner G00846509]

## Datadog link: OpenAI + Anthropic tokens vs. the same week last quarter (DDOG note Ex. 2/3)
- **Combined OpenAI + Anthropic weekly tokens on OpenRouter:** 29T in early Oct, 32–37T through Nov, 31T in the week of 23-Nov.
- **Growth vs. the same week a quarter earlier** was +134% to +260% in Sep/Oct, slowing to +103% (week of 9-Nov), +117% (16-Nov) and +75% (23-Nov).
- **Implication for DDOG:** still well above the 50% QoQ assumed in the October upgrade, but decelerating into Q4. Keep adjusting for OpenRouter's share gain (Exhibit 8 approach) before reading it across to lab revenue.
- *Revenue comparisons (Exhibits 2/3) need the latest OpenAI/Anthropic revenue and ARR inputs (Monthly Total Token_Lab CS:CY).*

## Input vs. output: the extra tokens are cached context, not fresh input
- **Input dominates.** In Nov, input was 98.1% of text-model tokens, visible output 0.9% and reasoning 1.0%. Exhibit 9 showed 97% in early Sep.
- **Caching keeps rising.** Cached share of input: 62% (May), 79% (Aug), 87% (Nov). Exhibit 9 reported 77%.
- **Answer to the draft comment.** Non-cached input per unit of output has stayed flat at about 14x (May 14.7x, Aug 12.9x, Nov 14.6x). The growth in tokens per request is almost all cached context:

  | Per request (Nov) | Tokens |
  |---|---|
  | Cached input | 27.1K |
  | Non-cached input | 3.9K |
  | Output | 0.27K |
  | Reasoning | 0.33K |
  | Total (vs. 10.6K May, 19.7K Aug) | 31.6K |

  This fits longer system prompts, tool definitions and agent harnesses being re-sent each turn.
- **Corporate data shows the same pattern.** Ramp token types (week of 21-Nov): cache reads are 88% of business token volume but 25% of spend; cache writes are 8% of volume but 37% of spend.
- **Tool calls are rising.** Tool calls per request: 0.15 (May), 0.19 (Aug), 0.28 (Nov). [Exhibit 11]
- *Gap: OpenRouter's token-type detail between early Sep and 2-Nov isn't available from the 30-day window. The associate's Codex daily-activity file can partly fill it.*

## Open weight vs. closed weight
- **Open-weight share depends heavily on the metric** (Vercel, Nov; Exhibits 15/17):

  | Metric | Open-weight share |
  |---|---|
  | Tokens | 66% (vs. 33% in Jun) |
  | Requests | 27% (flat since Jul) |
  | Spend | 25% |

- **Open-weight requests are much heavier.** On OpenRouter in Nov, open-weight requests averaged 36.6K tokens vs. 10.9K for closed (3.4x; Exhibit 19). That supports the draft's "open weight less efficient" point. OpenRouter's request split is about 51/49.
- **The closed-vs-open cost gap has narrowed.** Implied closed-to-open cost per token on Vercel went from about 10x (Jun) to 4–6x (Oct/Nov). The draft said "<4x in August"; on the API-derived series Aug is 7.4x and Oct 3.8x. *The September value is distorted by month-end mix.*
- **Weekend effect is small.** Open-weight share of OpenRouter tokens is 78.5% at weekends vs. 76.8% on weekdays (Nov daily data). That's directionally consistent with "personal projects," but only 1.7pt. *Suggest softening that bullet.*

## Share by lab
- **OpenRouter token share** (Exhibits 24–26):

  | Lab | Aug | Nov |
  |---|---|---|
  | DeepSeek | 22% | 37% |
  | Tencent | 12% | 19% |
  | OpenAI | 13% | 7% |
  | Z.ai | 9% | 7% |
  | Anthropic | 6% | 6% |
  | Google | 8% | 3% |
  | NVIDIA | 5% | 3% |

- **Text request share** (Weekly Requests_Lab) is refreshed through the week of 23-Nov.

## Using OpenRouter together with third-party hosting (Exhibits 29/30) — the draft needs correcting
- **Third parties now serve about half of OpenRouter tokens.** Hosts that aren't the model's own lab (DeepInfra, Wafer, Nebius, Together, Bedrock, Vertex, etc.) served 40% in Sep and 49% in Nov. The draft's "only 2–3%" came from an older series with a different definition. *The two can't be lined up because they don't overlap; ask the associate how the old series was built.*
- **DeepSeek is the main driver.** On 25-Nov, DeepSeek models used 16.6T tokens, of which DeepSeek's own endpoint served 3.7T. DeepInfra served 2.5T, and the rest went to others.
- **Hyperscalers serve most Claude tokens on OpenRouter** (Nov):

  | Host | Share of Claude tokens |
  |---|---|
  | Claude Platform on AWS | 34% |
  | Amazon Bedrock | 22% |
  | Anthropic's own API | 27% |
  | Google Vertex | 14% |
  | Azure | 3% |

  That's a read-across for AMZN/GOOGL consumption.

## Coding agents
- **Claude Code dominates GitHub PRs.** Its share of agent-attributed PRs (Amplifying) went from 58% (week ending 30-Aug) to 82% (29-Nov), at about 1.9M PRs/week. Codex fell from 25% to 13%, Cursor from 12% to 5%. [Exhibits 31/32/35]
- **npm downloads tell a different story.** Weekly CLI downloads, week of 23-Nov vs. 13 weeks earlier:

  | CLI | Weekly downloads | Change |
  |---|---|---|
  | OpenAI Codex | 26.6M | +25% |
  | Claude Code | 11.8M | −43% |
  | Pi | 7.5M | +112% |
  | opencode | 4.5M | +71% |
  | DeepSeek `dsh` (new) | 0.7M | — |

  *Downloads are a noisy proxy (CI installs, auto-updates); PRs look like the better usage signal.*
- **Coding agents on OpenRouter** (Exhibits 33/34; Data_OR_CodingApps_Weekly; Weekly Token_Coding Agents now uses exact data in place of the rounded chart reads):

  | Week of 23-Nov | Tokens/week | Requests/week | Since late Aug |
  |---|---|---|---|
  | Hermes Agent (open source) | 13.4T | 119M | flat |
  | Claude Code | 11.9T | 109M | 2.6x |
  | Kilo Code | 7.7T | 72M | 2.9x |
  | pi | 6.2T | 74M | 3.3x |
  | Codex | 3.2T | 39M | about 3.3x |

  - All agents run about 80–115K tokens per request, so per-request intensity is similar and the growth is mainly more requests.
  - Claude Code + Codex are roughly 45–49% of combined OpenAI + Anthropic tokens on OpenRouter.

## Context length (Exhibits 12–14)
- **Token share by request context length** (official dataset, weekly):

  | | Jan-26 | early Jun-26 | late Aug-26 | 23-Nov-26 |
  |---|---|---|---|---|
  | 100K–1M context | 16% | 35% | 57% | 65% |
  | 10K–100K | 50% | 50% | 35% | 28% |
  | 1K–10K | 30% | 14% | 7% | 7% |

  Pairs with the cached-input finding: requests carry ever-larger re-sent context. Data_OR_ContextLen_Weekly goes back to Jan-2025.

## Share by use case — taxonomy break
- **OpenRouter changed its groupings.** The draft's Agent/Code/General/Data split is replaced by 8 categories. Last 30 days (as of 3-Dec):

  | Category | Share of tokens | Share of spend |
  |---|---|---|
  | Software | 51% | 39% |
  | Data | 23% | 24% |
  | Information | 11% | 14% |
  | Assistance | 6% | 6% |
  | Writing | 5% | 7% |
  | Creative | 4% | 6% |
  | Media | 1% | 4% |

  Exhibits 20–23 can't be extended. Suggest showing the new snapshot and starting a weekly time series from now (the scraper saves one snapshot per run).

---

### Data gaps and follow-ups
1. ~~OpenRouter API key~~ **Done (3-Dec).** Official daily totals since Jan-2025, context-length buckets and coding-agent tokens and requests are now loaded. Daily Total Token_Lab uses official totals from 4-Nov (matches the Nov model within 0.2% on 3-Nov).
2. ~~Similarweb exports~~ **Done (7-Dec)** for web traffic (worldwide + US, 12 domains, monthly to Nov-26; daily ChatGPT/Claude Jun–Nov). AWS SSO series rebuilt 7-Dec (method matched to the notes; see its section). Still open: the current Anthropic console domain.
3. **The associate's Codex output folder** (`.../2026-06-11/i-want-to-extract-the-top/outputs`): fills the Sep–Oct daily token-type gap and explains the old routing series.
4. **Latest OpenAI/Anthropic revenue and ARR figures:** needed for the token-vs-revenue exhibits.
