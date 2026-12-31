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

## Hypothesis scorecard (added 10-Dec)
*For the presentation version (what the note said → our view → evidence with dashboard exhibits → significance for the industry and Datadog), see `BRIEFING_for_Peter.md`.*

Each hypothesis in the draft note, scored against the data. ✅ supported · 🟡 partly / needs rewording · ❌ not supported. Detail and caveats are in the sections below.

| # | Draft hypothesis | Verdict | Key evidence | Charts / tabs |
|---|---|---|---|---|
| 1.1 | Consumer adoption is plateauing; consumers rotate from web to apps | 🟡 | Web +2% May→Nov (10.2B→10.4B visits); apps +27% May→Nov and +74% YoY (2.68B MAU); ChatGPT app DAU 706M vs 454M; Claude app 9M→145M MAU; in-app revenue $660M/month (2x). Rotation to apps: yes. Saturation: only web, and ChatGPT's total reach (+17%). Per-user plateau: no, tokens per user up 2–3x | Dashboard "Consumer web", "Consumer apps"; Data_Similarweb, Data_SensorTower_*, Data_Users_Intensity |
| 1.2 | Corporate buyers inching up; some industries much deeper (US, China) | ✅ US / no China data | Ramp 57.8% of US businesses pay for AI (Nov-26), +14pt YoY but ~1pt/month now. Information 81%, Finance 75%, Professional services 71% vs Healthcare 44%, Public admin 37%, Accommodation & food 36%; laggards grew fastest (+11–13pt) | Dashboard "Corporate (Ramp)"; Data_Ramp_Adoption |
| 1.3 | US penetration highest, Europe lags | 🟡 | tokensperday Jun-26 estimates: US ~75T/day (~225K tokens/person) vs Europe ~29T (~40–55K/person), a 4–5x gap. Estimates, and token use rather than corporate penetration; Eurostat / Census BTOS would fill the [???] | Exhibit 5 (Data_TokensPerDay; end it at Jul-26) |
| 2.1 | Consumption deepest in China and the US | ✅ | China largest in absolute terms (~140T/day measured Mar-26; Doubao alone 180T/day in Jun-26); US highest per person (~225K vs ~100K tokens/day) | Exhibit 5 |
| 2.2 | Large gaps between median, top 10% and top 1% (US) | ✅ | Ramp AI spend per employee/month: median $16, top-10% $792, top-1% $10,130 (~600x the median); all ~3x YoY | Data_Ramp_SpendPerEmployee |
| 2.3 | Spend steps up each quarter as budget is released; April "tokenmaxxing" | ❌ | Ramp weekly spend: quarter-start weeks median −3% WoW vs +3% in other weeks; spend ramps through each quarter (first 3 weeks 54–94% of the quarter average, last 3 weeks 104–147%), which is steady growth, not a budget step. April: spend dipped Mar→early Apr then rose +44% to early May, while tokens per $ rose ~30% (Mar→Apr): a price effect. Bedrock's OpenRouter share peaked at 12% (w/c 13-Apr) | Tokenomics; Data_Ramp_TokenTypes |
| 3.0 | Token consumption moves in waves with major advances | 🟡 | Underlying trend is steady compounding (+30–32% MoM Sep–Nov) with launch spikes on top (Aug +60%: gpt-5.6 luna + price cuts). Spikes fade: Tencent Hy4-Flash took ~45% of tokens for 4 days | Exhibit 1 (Weekly Total Token); dashboard daily totals |
| 3.1 | Model thinking intensity has an outsized effect on tokens | ❌ as written | Reasoning is ~1% of tokens (~330 of ~31.6K per request). The growth is cached context: 87% of input cached; 100K–1M-context requests 16%→65% of tokens. Agents re-send tools and history each step. Suggest: "agent/context intensity" | Exhibits 9, 11, 12–14; dashboard tokens per request |
| 3.2 | Model capabilities spur adoption | ✅ (mostly Anthropic) | Claude Code share of agent PRs 58%→82%; Anthropic Ramp adoption 17%→46%, passing OpenAI; Claude app 15x | Exhibits 31–35; Ramp vendor adoption; dashboard "Consumer apps" |
| 3.3 | Price drives share more than token uplift | ✅ developers / ❌ enterprise | OpenRouter: open-weight 73–78% of tokens but 28–31% of spend; DeepSeek 22%→37%; Hy4-Flash at ~1/10 the price spiked then faded. Ramp: Anthropic, the priciest lab, has 61% of spend and the highest adoption | Exhibits 15/17, 24–26; State of AI spend vs tokens; Ramp spend vs volume by lab |
| OC1 | Closed-weight competition fairly stable | ✅ | Closed 27T→56T/week, but open-weight took 83% of the growth since Aug | Open vs Closed tabs |
| OC2 | Open weight less efficient | ✅ | 36.6K vs 10.9K tokens per request (3.4x) | Exhibit 19 |
| OC3 | Open weight = personal projects | 🟡 weak | Weekend open-weight share only +1.7pt | Daily open/closed series |
| OC4 | Closed-to-open cost <4x in August | 🟡 wrong date | 7.4x Aug, 3.8x Oct, 4–6x Nov | Exhibits 15/17 |
| OC5 | Open weight wins volume, not dollars | ✅ | Vercel: 66% of tokens, 27% of requests, 25% of spend | Exhibits 15/17 |
| OC6 | Third-party hosting only 2–3% | ❌ | Hosts other than the model's lab serve 40–49% of OpenRouter tokens | Exhibits 29/30 |
| — | Incremental growth is plateauing | 🟡 | Not through Nov (+57% Sep, +32% Oct, +39% Nov MoM). December to the 9th: 33.6T/day, −5% vs Nov; +10% excluding Tencent's Nov spike (29.2T → 32.2T/day); Dec 5–6 weekend ~25T/day, Dec 9 39.4T. Decelerating; 2–3 more weeks to tell holidays from a real slowdown | Exhibit 1 (Dash Ex. 1, 2) |

### Presentation guide: note points → dashboard exhibits (updated 10-Dec)
The dashboard numbers every chart and table card in page order ("Exhibit 1: Monthly OpenRouter tokens" … "Exhibit 71"). **"Dash Ex." below means those numbers.** Elsewhere in this file, "Exhibit N" still means the draft note's own exhibit numbers. Country and Ramp industry / weekly-spend charts were added 10-Dec (Dash Ex. 5–6, 40–42).

| Note point | Verdict | Dash Ex. |
|---|---|---|
| Growth plateauing (headline) | 🟡 headline no; core (ex-DeepSeek/Tencent) +1% in Nov, Western labs +27% in early Dec | 1, 2, 61, 62, 63 |
| Price drives share more than token uplift | ✅ developers / ❌ enterprise | 14, 15, 16, 27, 38, 39 |
| Consumer plateau; web → apps | 🟡 | 43, 44, 46, 47, 49, 50 |
| Corporate buyers inching up; industries deeper | ✅ US | 36, 40 |
| US highest, Europe lags / China and US deepest | 🟡 / ✅ | 5, 6 (3 for company disclosures) |
| Median vs top 10% vs top 1% | ✅ | 37 |
| Quarterly budget step-up; April tokenmaxxing | ❌ | 41, 42 |
| Waves with major advances | 🟡 | 1, 2 |
| Thinking intensity drives tokens | ❌ (it's context) | 17, 30, 31, 32, 33 |
| Capabilities spur adoption | ✅ (Anthropic) | 36 (vendor lines), 46, 52 |
| Input vs output stable; tool calls rising | ✅ | 12, 30, 31, 32 |
| Closed-weight competition stable | ✅ split / ❌ within closed | 28, 7 |
| Open weight less efficient | ✅ | 30 |
| Closed/open cost gap <4x in August | 🟡 wrong month | 29 |
| Open weight wins volume, not dollars | ✅ | 14, 29 |
| Share by lab: two markets | ✅ | 27 vs 38 |
| Third-party hosting only 2–3% | ❌ (40–49%) | 34, 18, 20 |
| Coding agents | ✅ Claude Code leads | 52, 53, 54, 15 |
| Context length | ✅ long context dominant | 33 |
| Use cases (taxonomy break) | — | 35 |
| Datadog link | — | 7, 8, 9, 22–26, 66 |
| What drives incremental tokens | DeepSeek 53% of Aug–Nov growth; core flat in Nov, up in Dec | 61, 62, 63 |
| More work or more re-reading | fresh tokens/request ~1.3x vs total 5.3x | 64 |
| Agent PRs vs coding tokens | PRs ~6x since Mar; tokens/PR now falling | 65 |
| Non-coding vs coding growth | ❌ lately (personal agents first, coding since Aug) | 57 |
| Consumer side (OpenAI vs API) | ChatGPT re-accelerating, API flat | 59 |
| Why price fell / budgets absorb cuts | mix, not list prices / volume not spend | 55, 56 |
| Human rhythm (delegation limit) | weekend 79–87% of weekday in every month of 2026 | 58 |
| Model turnover | 85% of tokens on models <3 months old | 60 |

Suggested short deck: Dash Ex. 61–63 (what drives growth; core vs headline; December), 64 (fresh vs re-read tokens), 65 (agent PRs), 59 (OpenAI consumer vs API), 55–56 (why price fell; budgets absorb cuts), 58 (human rhythm). The presentation version is BRIEFING_for_Peter.md.

### What drives incremental tokens (added 10-Dec; Dash Ex. 61–65)
- **One lab, one model.** DeepSeek contributed 53% of the increase in weekly tokens from early Aug to late Nov (79T → 236T/week; Z.ai 9%, Tencent 8%, Anthropic 7%, OpenAI 5%) (Dash Ex. 61). DeepSeek V4.1 Flash alone reached ~20T/day, about half of OpenRouter, by 30-Nov (Dash Ex. 63).
- **The core market slowed before December.** Without DeepSeek and Tencent, monthly growth was +53% (Sep), +16% (Oct), +1% (Nov); Western labs +29%, +22%, +9% (Dash Ex. 62).
- **December's headline drop is DeepSeek and Tencent.** Vs late Nov: DeepSeek −4.3T/day, Tencent −2.9T/day; Western labs +27% (6.2 → 7.9T/day), Anthropic +39%, OpenAI +13% (Dash Ex. 63; nine days incl. one weekend).
- **Re-reading, not new work.** Since Dec-2025 requests grew ~8.8x and tokens per request 5.3x (4.3K → 22.6K), but fresh tokens per request (non-cached input + output) only 1.3x (2.9K → 3.8K) (Dash Ex. 64). Fresh tokens (~11x) track spend (8.4x in 2026, State of AI III.11) far better than total tokens (~46x).
- **Agent PRs vs coding tokens.** Agent-marked PRs ~6x since early March (377K → 2.3M/week) vs coding tokens ~13x; coding tokens per PR ~11M (Mar) → ~36M (late Aug) → ~25M now, as PRs (2.5x since late Aug) outgrew tokens (1.7x) (Dash Ex. 65). Claude Code opens 82% of agent PRs (Dash Ex. 52); several of the largest token users on OpenRouter open almost none (Dash Ex. 53).

### Deeper findings (added 10-Dec; Dash Ex. 55–60)
**Is growth coming from non-coding use cases?** On the API side, not lately: non-coding agents came first and coding took over from August.
- *Two waves of agents (Dash Ex. 57).* Personal assistant agents (Hermes Agent family, OpenClaw) were over half of agent-app tokens on OpenRouter through July. They peaked at 15–17T/week in Aug–Oct and slipped to 13T (w/c 30-Nov), while coding agents grew from 17.5T to 43T/week. Hermes alone (56T/month) is level with Claude Code.
- *Coding's share is steady to rising.* Coding apps have held ~23–27% of all OpenRouter tokens since mid-2026. On OpenRouter's old taxonomy, Code rose 31% → 35% (Jul → Oct) while General fell 28.5% → 25%; on the new one, Software is 51%.
- *Non-coding use is concentrated at the slowest-growing labs.* Software is 36% of OpenAI's tokens and 17% of Google's (Data 38% / 31%, Google Creative 21%), vs 51% for Anthropic, 60% DeepSeek, 72% Moonshot (State of AI I.7).
- *The biggest non-coding agent use is bulk data processing:* classification/tagging is ~16% of classified tokens with the most requests (13M). TypeSafe, 21% of the Datadog "rest ex-China" group, is 99% data tasks.
- *Other non-coding agents (top apps, month to 10-Dec):* ISEKAI ZERO (game) 3.5T, HighLevel (CRM automation) 2.3T, Hello Minds (companion) 2.2T, LangChain 1.5T; all run agent-sized requests (30–150K tokens). History exists only for Hermes/OpenClaw; full top-app snapshots started 3-Dec.
- *Next test outside OpenRouter:* Ramp now splits business AI spend into subscriptions / coding agents / tokens & APIs; adding that series to ramp.rb would test coding vs non-coding on corporate data.

**Consumer side (Similarweb + Sensor Tower), QoQ — Dash Ex. 59**

| | Q2-26 | Q3-26 | Q4-26 to date |
|---|---|---|---|
| ChatGPT web visits | −2% | +3% | +5% |
| ChatGPT app daily users | +9% | +10% | +13% |
| ChatGPT in-app revenue | +13% | +15% | +20% |
| OpenAI API tokens (OpenRouter) | +82% | +335% | +51% (flat exit) |
| Claude web visits | +146% | +8% | +36% |
| Claude app daily users | +263% | +34% | +48% |
| Gemini web visits | +26% | −7% | −3% |
| Gemini app daily users | +40% | +16% | +18% |

- *OpenAI's growth has moved to consumers:* ChatGPT is re-accelerating (676M app DAU, in-app revenue +20% QoQ) while its API tokens on OpenRouter have been flat since September. For the Datadog model, use consumer usage for OpenAI (Peter's "add web/app usage" step; planned for the Q4-close refresh) and tokens + consumer for Anthropic.
- *Claude monetizes ~4x more per daily user* (~$3.08 vs $0.71 per DAU per month in-app) and its DAU/MAU is rising (21% → 27%); ChatGPT's habit is the strongest (DAU/MAU steady at 44%); Gemini is buying reach (web falling, app growing, ~no in-app revenue because it is bundled).

**Four more findings**
1. **Price per token fell through usage mix, not price cuts (Dash Ex. 55).** OpenRouter's blended price fell $0.88 → $0.17 per 1M paid tokens (5-Jan → 9-Nov, −81%). State of AI's decomposition, in percentage points of the January price: caching −33 pts, shift to open-weight −28, input-heavy agent mix −16, newer models −3, same-model list prices **+1**. As shares of the decline: caching 41%, open-weight 35%, input mix 20%, newer models 4%. Reframe "price drives share" as "cheap usage patterns drive price": revenue per token keeps falling as long as agents and caching grow.
2. **Corporate budgets absorb price cuts as volume (Dash Ex. 56).** Ramp business tokens Aug → Nov: volume 2.0x, spend +8%, implied price −46%; Nov-25 → Nov-26: volume 11.6x, spend 4.5x. OpenRouter enterprise accounts agree: of those using more tokens in Nov than Jun, 31% spent the same or less (State of AI V.9). Budgets, not price, are the binding constraint; Datadog revenue follows spend, not tokens (supports k = 0.3).
3. **People still set the rhythm (Dash Ex. 58).** Weekend tokens have been 79–87% of weekday levels in every month of 2026 (79–94% since Jan-2025), even as agentic share rose from 19% to 79%: agents still run when people work. A measurable proxy for "limited by what people can delegate": a ratio moving toward 100% would mean agents running autonomously. December to the 9th dipped to 69%.
4. **Model share is rented, not owned (Dash Ex. 60).** 85% of November tokens went to models less than three months old (52% a year earlier). Developer-market leadership flips within a month, so OpenRouter lab share is a weak predictor of next quarter, and the "waves" are getting shorter.

### Key takeaways
1. **Machines, not people, now generate most tokens.** Agentic API keys sent 79% of OpenRouter tokens in Nov-26 (19% in Dec-25); agentic requests average ~86K tokens vs ~3.5K for human ones.
2. **Usage per user is the growth engine.** Reach is saturating at the leader (ChatGPT +17%) while tokens per user are up 2–3x at every lab.
3. **Usage is extremely concentrated.** The top 1% of corporate users spend ~600x the median; software is ~51% of OpenRouter tokens.
4. **Tokens get cheaper faster than spend grows.** OpenRouter spend grows ~0.25–0.3x as fast as tokens; Ramp's blended price fell 41% Aug→Nov. Revenue lags volume.
5. **Two markets.** Developers (OpenRouter) chase price; enterprises (Ramp) pay for capability.

### Is AI limited by what humans can prompt it to do?
**Mostly no for volume, yes for breadth.** The constraint has moved from how much people can type to which tasks people can delegate and verify.
- *Not the limit on volume:* agentic tokens passed human tokens in Feb-26. Each request carries ~27K tokens of re-sent cached context against ~300 visible output tokens, so the volume is machine-generated. Tool calls per request rose 0.15→0.28. Tokens per user tripled while chat (web visits) stayed flat.
- *Still the limit on breadth:* the median employee spends $16/month and Ramp adoption rises ~1pt/month. Agent use concentrates where tasks are easy to specify and check (software ~51% of tokens; Claude Code ~1.9M PRs/week). Cheap bulk traffic (Hy4-Flash) fades within days, so cheap tokens alone don't create lasting demand.
- **Suggested reframe for the note:** "AI is limited by which tasks people can delegate, not by how much they can prompt." The next leg of growth depends on agents spreading beyond coding and beyond the top 1% of users. Watch the non-coding use-case shares on OpenRouter, Ramp's median and top-10% spend tiers, and adoption in lagging industries (healthcare, public administration, hospitality).

---

## How much growth is left on an adoption basis?
- **Corporate adoption is still rising, but more slowly.** Ramp: 56.8% of US businesses paid for AI in Oct-26, vs. 54.7% in Jul-26 and 43.5% in Oct-25 (+13pt YoY, but only about 0.7pt/month recently). [Data_Ramp_Adoption]
- **Anthropic leads OpenAI in business adoption on Ramp:** 44.7% vs. 40.5% of businesses (Oct-26); xAI 6.3%, DeepSeek 0.2%. [Ramp vendor adoption]
- **Consumer web usage has nearly plateaued while tokens compound.** Monthly web visits to the seven main AI assistants (ChatGPT, Gemini, Claude, DeepSeek, Grok, Perplexity, Meta AI) were 10.4B in Nov-26: +28% YoY but only +2% since May-26 (10.2B). Over the same May→Nov months OpenRouter tokens grew 8.6x (123T → 1,061T). The US grew faster than the world (+15% May→Nov, to 1.9B visits). [Similarweb, Data_Similarweb; dashboard "Consumer web"]
- **Within that flat total, share is shifting to Claude and Gemini.** ChatGPT's share of assistant web visits fell from 72% (Nov-25) to 57% (Nov-26) and its visits are flat YoY (5.84B → 5.89B). Gemini rose from 17% to 24% (it was 28% in May-26); claude.ai rose from 2% to 14% (7.8x YoY, 1.41B visits in Nov-26; +50% from early Jun to late Nov on daily data). In the US, Claude (15.8%) is now level with Gemini (15.9%). [Similarweb]
- *Caveats: Similarweb web estimates only - mobile apps are excluded, and app usage is a large share for ChatGPT, so levels understate usage. The model's OpenAI/Anthropic tabs use engaged visits (~70% of all visits); the numbers above are total visits. The app data below fills the gap.*
- **But mobile apps are still growing fast, so the consumer plateau is a web story.** Sensor Tower (iOS + Android, worldwide): monthly app users of the seven assistants (ex-Microsoft Copilot) were 2.68B in Nov-26, +74% YoY (1.54B) and +27% since May-26 (2.12B), versus +2% for web visits over the same months. ChatGPT's app has 1.59B monthly users (+57% YoY; 1.29B in May-26) and 706M daily users (454M a year ago). [Sensor Tower, Data_SensorTower_Apps / _DAU; dashboard "Consumer apps"]
- **Claude's app is the fastest grower; Gemini is a clear #2.** Claude: 145M monthly app users in Nov-26 vs. 9M a year earlier (15.5x) and 73M in May-26; daily users 45M vs. 2M. Gemini: 707M monthly (337M a year ago), 167M daily. Microsoft Copilot fell to 134M monthly (237M a year ago; and that figure includes the Microsoft 365 app).
- **In-app consumer revenue doubled.** The eight apps took $660M of in-app revenue in Nov-26 vs. $308M a year earlier. ChatGPT $483M (+70% YoY); Claude $115M ($5M a year ago); Grok $37M. Gross of app-store fees, consumer subscriptions bought in the app only (excludes web subscriptions and API).
- *Caveats: Sensor Tower estimates (panel + modelled), 112 countries/regions, Android in China not covered (understates DeepSeek). Exported by hand monthly into inputs/sensortower/.*
- *"[???] Europe lags": no source in hand. Candidates are the Eurostat ICT survey (share of EU enterprises using AI, annual) and the US Census BTOS AI-use question (biweekly). Tell me if you want either pulled.*

## How variant is token consumption per user?
- **Heavy users pull away from the median.** Ramp AI spend per employee per month, Oct-25 → Oct-26:

  | | Oct-25 | Oct-26 | Change |
  |---|---|---|---|
  | Median | $5 | $16 | ~3x |
  | Top-10% median | $222 | $792 | 3.6x |
  | Top-1% median | $3,127 | $10,130 | 3.2x |

  The top 1% spend about 600x the median. [Data_Ramp_SpendPerEmployee]
- **Users × usage per user: where token growth comes from (added 9-Dec).** Tokens = people reached × tokens per person. Reach = the assistant's app monthly users (Sensor Tower) + web monthly unique visitors (Similarweb). [Data_Users_Intensity; dashboard "Consumer apps"]

  | Lab (companies' own token counts) | Period | Tokens | Reach | Tokens per user | Share of growth from reach |
  |---|---|---|---|---|---|
  | OpenAI (announced) | Oct-25 → Mar-26 | 2.5x | 1.17x | 2.1x | 17% |
  | Google (announced; incl. Search AI Overviews) | May-25 → May-26 | 6.6x | 2.8x | 2.4x | 54% |
  | Anthropic (tokensperday estimates) | Dec-24 → May-26 | 43x | 13x | 3.3x | 68% |

  - **Usage per person is rising at every lab** (2–3x over the periods shown). How much of the growth it explains depends on how saturated the lab's reach is: about 80% for OpenAI (ChatGPT reach +17%), about half for Google, about a third for Anthropic (Claude's reach is still multiplying).
  - **Read-through:** for OpenAI, the most mature consumer franchise, token growth is now mostly heavier use (agents, coding, longer context), so it no longer depends on adding users. Anthropic still has both drivers. Business adoption tells the same story: on Ramp, Anthropic's share of paying US businesses rose 2.7x in the year to Oct-26 while OpenAI's was flat (1.0x).
  - **OpenRouter lens (direction only):** over the last 6 months OpenAI's tokens on OpenRouter rose 6.4x against reach of 1.17x; Anthropic 3.3x vs. 1.75x; Google 2.2x vs. 1.2x. But OpenRouter as a whole grew 8.7x in those months (39x over 12 months) and every lab lost OpenRouter share, so per-user growth on OpenRouter mostly reflects OpenRouter's own growth.
  - *Caveats: company token counts are sparse (2–7 points per lab) and cover apps + API, while reach is consumer only. App and web audiences overlap, so reach levels are overstated, but growth rates are what matter. Anthropic's points are third-party estimates.*
- **Country view ([ex5]):** tokensperday.com country series is in Data_TokensPerDay. *That site's last measured point is 16-Jul-2026; everything after is its own 2.2x/yr extrapolation. Exhibit 5 should say so or end at July.*
- **Corporate token spend vs. volume by lab (Ramp, week of 21-Nov):** Anthropic has 61% of spend and 58% of volume; OpenAI 35% and 40%. OpenRouter looks very different (Anthropic about 6%, DeepSeek 37%). This is the clearest evidence that enterprise buyers (Ramp) and developer/indie traffic (OpenRouter) are different markets.

## Overall token consumption tends to move in waves
- **Monthly OpenRouter tokens** (Weekly Total Token tab, 4-week normalized; Exhibit 1):

  | Jun | Jul | Aug | Sep | Oct | Nov |
  |---|---|---|---|---|---|
  | 177T | 230T | 369T | 486T | 635T | 834T |

  MoM growth: Jul +30%, Aug +60%, Sep +32%, Oct +30%, Nov +31%. Quarterly: 3Q26 1,178T (+180% QoQ); 4Q26 quarter-to-date (Oct+Nov) is on pace for about +87% QoQ.
- **Model launches still drive spikes.** Tencent HY4-Flash launched 16-Nov at about 24T/day for its first 4 days, taking Tencent's weekly tokens from 20T to 116T in one week before falling back to 32T. *Since 22-Dec, Weekly Total Token uses OpenRouter's official uncapped totals (week of 16-Nov: 315T, previously 213T); see the next bullet.*
- **Why two tabs show different totals (Peter's questions in the file, 29-Dec).** *Tokens:* Open vs Closed Drivers adds up OpenRouter's per-model feed, the only source with input, cached and reasoning detail; Weekly Total Token uses the official daily totals. The feed runs 2-10% lower (week of 14-Dec: 292.8T vs 312.7T). *Requests:* Drivers counts every request (11.33B that week, including 2.09B from the TypeSafe classifier and about 1B other non-text); Weekly Requests_Lab counts text requests only (8.44B).
- **Use cases, open vs. closed (30-day window to 30-Dec; 0.25% sample, top-10 models per task, which cover about 70%).** In software, open-weight models are about 93% of tokens but 36% of spend. Data is the only category where closed models lead on tokens (53%). No source gives requests, or input/reasoning/output, by use case.
- **Do better models use fewer reasoning tokens? (Luwei, 29-Dec.)** On the same task, yes: tokens per correct answer fell 8.5x from o1 to GPT-6 Astra and 4.8x from Opus 4.5 to Fable 5.1, with a smaller decline for DeepSeek ([arXiv 2612.35831](https://arxiv.org/abs/2612.35831v1), 40 competition math problems). Open models use more tokens for equivalent tasks ([Nous Research](https://nousresearch.com/measuring-thinking-efficiency-in-reasoning-models-the-missing-benchmark)). In our data (7 to 27-Dec) GPT-6.3 Astra uses 82 reasoning tokens per request vs. 233 for GPT-6 Astra, but GLM 5.4, MiniMax M4 and DeepSeek V4.1 Flash use more than their predecessors. Requests differ in task, so our data does not isolate efficiency.
- **Why the total changed on 22-Dec (Peter's question, 23-Dec).** The old source, OpenRouter's top-models chart, caps BYOK ("bring your own key") traffic: for a model whose BYOK tokens exceed 2x its other tokens over 90 days, only 2x counts ([rankings methodology](https://openrouter.ai/docs/guides/features/rankings-methodology)). The official totals don't. Applying the rule to our per-model data gives Hy4 Flash 18.1T for the week of 16-Nov, exactly the old chart's figure, and a total gap of 104.1T vs. 105.2T actual. Weeks before 31-Aug didn't change.
  - *MoM growth, old to new:* Aug 60% to 62%, Sep 32% to 52%, Oct 31% to 26%, Nov 35% to 38%, Dec (two weeks) 31% to 15%. [Weekly Total Token, monthly block. The old-vs-new chart and the with/without-outliers chart are held in the 30-Dec backup until Peter confirms]
  - *Repeatability:* the official weekly totals were identical in all 14 pulls from 3 to 23-Dec for completed weeks; the old chart was restated down ~1-2% between 16 and 21-Dec.
  - *Excluding Tencent:* Nov +23%, Dec (two weeks) +33%. The November spike flatters November and depresses December: the week of 14-Dec is -1% MoM in total, +54% excluding Tencent, and +14% excluding Tencent and DeepSeek (DeepSeek doubled, 87T to 178T). Stealth models were 4T a week or less in Nov-Dec, so they don't explain the slowdown.
- **BYO keys as separate volume (Peter, 23-Dec)** [held in the 30-Dec backup until Peter confirms]. 48T, 130T, 51T, 27T, 25T, 26T a week from 9-Nov to 14-Dec (23%, 41%, 20%, 11%, 10%, 8% of tokens). Outside Tencent they are steady at 22-30T, so the one-off is Tencent alone. Complete weeks only from 9-Nov. Stealth models were already in the old source with the same totals (Space Bunny Alpha: 57T), so they are not part of the old-vs-new gap; that gap was ~14-28T a week from 7-Sep to 9-Nov, 102T in the week of 16-Nov and under 10T since.
- **Tencent spike, week of 16-Nov: one-off.** Hy4 Flash ran 21-24T a day on 17-20 Nov, over 99% of it BYOK and all served by Tencent Cloud. BYOK fell from 23T to 4T overnight on 21-Nov. That pattern points to one or a few large customers. A likely candidate is OpenCode, which offered the model free from 16-Nov, but this isn't confirmed: OpenCode cited ~10T a day on 26-Nov, when OpenRouter's BYOK volume was only ~3T.
- **Stealth** = unnamed preview models that labs test on OpenRouter before launch. OpenRouter has since named the big ones: Ox Alpha (Aug, 27T) was Z.ai's GLM-5.3 Flash; Space Bunny Alpha (21-Sep to early Oct, 57T) was MiniMax M3.1 Flash; Crouton Alpha (Nov, 5T) was an early Meta Muse Ember. [Weekly Summary, column N]
- **Ramp corporate token spend** "fell 10.6% vs. the same week last month" (Ramp commentary, week ending 27-Nov). That's consistent with falling unit prices rather than lower volume.

## AWS SSO web metric (DDOG traditional-customer signal; Exhibits 1–3 of the Oct/Nov DDOG notes)
- **Method recovered (7-Dec):** Similarweb daily visits to **awsapps.com** (AWS IAM Identity Center / SSO login portals), worldwide, desktop + mobile web; Sunday–Saturday weeks, week 1 = the week containing the quarter's first day; each week's average daily visits vs. the prior quarter's average. Against the 4-Nov note, Q3-26 matches within ~1pt every week, and week-to-week moves correlate 0.97–0.99 across all four published lines. Three lines sit 2–6% off in level (her Q2-25, Q3-25 and Q3-26 baselines vs ours), probably Similarweb revisions since her export or a baseline adjustment ("adj."). Our plan only reaches back to Nov-2024, so the 2023–24 lines can't be rebuilt. The dashboard now shows every quarter we have, Q1-25 to Q4-26: a full-history chart plus one chart per calendar quarter comparing 2025 with 2026. Q1-25 is estimated: its Q4-24 baseline has only Nov–Dec, scaled using the Q4-25 full-quarter/Nov–Dec ratio. [Data_AWS_SSO; dashboard "AWS SSO"]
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

## Datadog AI-native segments: OpenAI / Anthropic / rest ex-China (added 8-Dec, per SA comment)
Average OpenRouter tokens per day, QoQ (official daily dataset; "rest" excludes Chinese labs, the unattributed "other" bucket and anonymous stealth models; `clean/ddog_segments_quarterly.csv`):

| | Q1-26 | Q2-26 | Q3-26 | Q4-26 QTD (to 7-Dec) |
|---|---|---|---|---|
| OpenAI | +124% | +82% | +335% | +51% |
| Anthropic | +130% | +147% | +15% | +147% |
| Rest ex-China | +31% | +70% | +103% | +92% |

- **Consistent with the October note:** it had OpenAI ~+300% and non-Chinese labs excluding the largest +100%+ for Q3; we get +335% and +103%. The cross-check against OpenRouter's own weekly lab chart lands within ~15 pts (OpenAI Q2/Q3/Q4 +96/+303/+49%).
- **Exit rates matter more than the QoQ averages** (tokens per day by month, Sep → Oct → Nov → Dec-to-date):
  - OpenAI: 2.55 → 2.17 → 2.14 → 2.28T. It stepped up in Aug–Sep (gpt-5.6 luna was 59% of its Q3 tokens, plus the August price cuts) and has been flat since. Its Q4 +51% is mostly carry-over from a low July/Aug base, and weekly tokens are now about flat with the same weeks last quarter (−4% in the week of 30-Nov). If December holds through Q1-27, that is only about +4% QoQ.
  - Anthropic: 0.66 → 1.66 → 1.87 → 2.55T. It recovered from a weak Q3 and is accelerating (+200–230% vs the same weeks last quarter in late Nov). Holding the December level through Q1-27 alone gives about +25% QoQ (with Dec at that level for the full Q4 average).
  - Rest ex-China: 2.56 → 3.23 → 3.80 → 4.81T, compounding ~20% a month. Holding the December level gives about +20% QoQ into Q1-27.
- **Translating to Datadog revenue** (Peter's framework from the Oct/Nov notes): take token growth, net of OpenRouter's own share gain (Model serving share tab); add web/app usage for OpenAI's consumer side; discount the incremental 25% vs list price; apply a **one-quarter lag** (the Nov note's change, since Q3 strength showed up in Q4). So Q3 tokens (OpenAI +335%, Anthropic +15%, rest +103%) drive Q4-26 revenue, and Q4 tokens (+51% / +147% / +92%) drive Q1-27. Two cautions:
  - The Q4 guide assumes only OpenAI's contractual minimum, so OpenAI tokens may not translate at all near term.
  - The Nov note found the token-to-revenue ratio was set too high (~$14M of the ~$34M Q3 miss).
  - *Needs the DDOG model to turn into dollar estimates.*
- **Caveat on excluding Chinese labs:** OpenRouter's provider pages show who serves the tokens. 42% (Sep), 53% (Oct) and 50% (Nov) of Chinese-lab model tokens were served by non-Chinese inference hosts (DeepInfra, Together, Fireworks, CoreWeave and others), which are plausible Datadog customers. Excluding all Chinese-lab tokens therefore understates the "other AI-native" group. `clean/ddog_hosting_mix_monthly.csv`.
- **Mix inside "rest ex-China":** in Q4 to date it is NVIDIA 34%, Typesafe 21%, Meta 15%, Upstage 7% (stealth models excluded), so mostly open-weight models served by third parties. Google is only +11% QoQ in Q4.
- **gpt-oss** (OpenAI's open-weight models, hosted by others) was 30% of OpenAI's tokens in Q1-26 but only 2% in Q4, so it no longer distorts the OpenAI line.

## Answers to the 8-Dec comments on specific charts
- **Tencent, early November:** Hy4 replaced Hy4 preview on 4-Nov (Tencent ~2T → ~3.2T tokens/day, 6% → 11% share). Then Hy4 flash launched 16-Nov at about a tenth of Hy4's price ($0.07/M input, $0.003/M cached). From 17 to 20 Nov it ran 22–25T tokens/day, ~45% of all OpenRouter tokens. Requests jumped from ~14M to ~190M/day with the same agent-style profile (~120K tokens/request, 95% cached, ~0.9 tool calls/request). None of the tracked coding apps picked it up, consistent with a burst of cheap bulk agent traffic. It faded to ~3.5T/day by 25-Nov.
- **Vercel, 22-Sep:** DeepSeek V4.1 Flash launched 10-Sep, and DeepSeek's share of Vercel tokens went from ~35% to 60–70% through 27-Sep; open-weight spend share peaked at 33% on 22-Sep. It fell back to 36% overnight on 28-Sep while DeepSeek kept growing on OpenRouter, so the drop is Vercel-specific: likely one large customer switching, or a Vercel promotion ending. (gpt-6 luna/sol also launched 22-Sep, but that would push the open-weight share down, not up.)
- **Cached share / tool calls, 5-Dec low:** a mix effect. That Saturday gpt-oss-20b added ~186M near-empty requests (no tokens, no tool calls). Without them, tool calls/request were ~0.22 (a normal weekend), and they were back to 0.28 on Monday. The cached share is drifting gently from ~90% to ~85%.
- **History for the per-request, cache and token-type charts (updated 8-Dec with the Codex outputs):** now continuous from 17-May-2026. 17-May..5-Oct comes from the senior associate's per-model scrape, using OpenRouter's endpoint dates, which match the official daily totals (the old model's tabs are one day earlier). 6-Oct..2-Nov is rebuilt from Internet Archive captures of the same endpoint, covering 83–95% of official daily tokens, about the same as a live scrape. Cached share of input rose 61% → 83% from May to early Oct, and tool calls/request 0.13 → 0.23. Only 3-Sep and 6-Oct were dropped as partial scrape days. Nothing usable exists before mid-May.
- **Lab share / DDOG signal / open vs closed** now start Jan-2025. OpenRouter's charts only serve 52 weeks, so earlier weeks come from the official daily dataset (top-50 models a day), scaled per lab to the chart over 8 overlapping weeks (OpenAI ×1.14, Anthropic ×1.02, Google ×1.02, DeepSeek ×1.09). The dataset's open/closed split is within ~2 pts of the chart where they overlap. OpenRouter's dataset has no data for 15-Jun and 15-Jul-2025.
- **Coding-app tokens:** backfilled to Jan-2025 (OpenRouter's coding-app rankings: 0.2T/week then, 56T/week now). The dashboard now shows the top 6 apps, plus all other coding apps and the total.
- **npm anomaly:** @openai/codex logged 20–46M downloads a day from 30-Apr to 6-May-2026 (normally ~1M). It's a download anomaly, not adoption.

## Input vs. output: the extra tokens are cached context, not fresh input
- **Input dominates.** In Nov, input was 98.1% of text-model tokens, visible output 0.9% and reasoning 1.0%. Exhibit 9 showed 97% in early Sep.
- **Caching keeps rising.** Cached share of input: 62% (May), 79% (Aug), 87% (Nov). Exhibit 9 reported 77%.
- **Answer to the draft comment.** Non-cached input per unit of output has stayed flat at about 13-15x (May 13.0x, Aug 12.8x, Nov 14.5x, Dec 13.8x; visible output, corrected 30-Dec). The growth in tokens per request is almost all cached context:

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

## OpenRouter State of AI 2026 and tokensperday (added 8-Dec)
- **Spend grows far more slowly than tokens.** On OpenRouter, paid spend vs paid tokens, QoQ: Q2-26 +104% vs +134%; Q3-26 +59% vs +209%; Q4-26 QTD +40% vs +163%. Spend growth is ~0.25–0.3x token growth since Q3 (blended price per 1M paid tokens fell ~84% in 2026). If Datadog's AI-native revenue tracks what customers spend rather than raw tokens, this independently supports the cautious 0.3 conversion in the Datadog scenario.
- **Agents now dominate.** Agentic API keys sent 79% of tokens in Nov-26 (19% in Dec-25); agentic tokens passed human tokens in the week of 2-Feb-2026. By lab, agentic share of tokens in Nov-26: DeepSeek 85%, Anthropic 77%, OpenAI 61%, Google 42%. Agentic requests average ~86K tokens vs ~3.5K for human keys, and read >90% of input from cache.
- **Coding: tokens understate Anthropic's economic weight.** In the 4 weeks to 23-Nov, Anthropic had 34% of programming spend on 4% of programming tokens; DeepSeek had 36% of tokens and 10% of spend; OpenAI 13% of spend on 6% of tokens.
- **Open-weight models win volume, not dollars.** ~73–78% of tokens in Nov-26 but ~28–31% of spend.
- **Scale (tokensperday.com).** OpenRouter was ~2% of estimated global tokens per day in Jul-2026 (0.7% in Feb). Company disclosures: Google 105T/day (May-26), Doubao 180T (Jun-26), OpenAI 21.6T (Mar-26), Anthropic ~26T (May-26, estimate). OpenRouter is a small, fast-growing sample: read it for direction, not size.

## Hyperscalers / Bedrock on OpenRouter (added 9-Dec, team request)
- **Bedrock's share of OpenRouter tokens is rising:** 1.4% (week of 7-Sep) to 2.5% (week of 30-Nov), ~6T tokens/week. With Claude Platform on AWS, AWS served 2.5–5.8% of all tokens. Google Vertex was 2.4–5.4%; Azure ~1–2.4%.
- **About half of Anthropic-model tokens on OpenRouter run on AWS:** Claude Platform on AWS 30–46% plus Bedrock ~20–21% (51% in the week of 30-Nov). Anthropic's own API 21–35%, Vertex 8–15%, Azure ≤3%.
- **Open-weight models on Bedrock are growing:** 0–7% of Bedrock tokens through mid-Nov, 24% in the week of 30-Nov, mostly Amazon's ergo-1.0 plus GLM and Kimi. This supports the team's read on self-hosted / open models on Bedrock.
- **Bring-your-own-key:** ~26–29% of Anthropic prompt tokens and 16–21% of OpenAI's (Nov). This is enterprise-style traffic, but the cloud behind the key is not disclosed.
- **Implication for the OpenRouter → Datadog link:**
  - Enterprise AI mostly runs on Bedrock / Vertex / Azure directly, outside OpenRouter (~2% of global tokens).
  - Where the clouds run the inference, Datadog's revenue comes from monitoring the enterprise's own applications, i.e. traditional-customer revenue, not AI-native.
  - As enterprise adoption ramps, OpenRouter tokens should keep tracking the AI-native cohort but will under-read enterprise AI. Pair them with the hyperscaler share and the AWS SSO metric.
- **Update 9-Dec: Bedrock share history extended to mid-Dec-2025** (senior associate's Codex scrape of the provider pages, matching ours exactly where they overlap). Bedrock's share of OpenRouter's official tokens was ~3.5% in Dec-25, peaked at ~12% (week of 13-Apr-26), fell to ~0.9% (week of 21-Sep) as cheap open-weight models flooded OpenRouter, and has recovered to ~2.5% (week of 30-Nov). Bedrock's own volume rose ~29x over the same period (0.21T → 6.0T a week). **Read the share alongside the volume**: the share moves with what other models do.

## Morning-meeting answers (30-Dec-2026)
- **Models age in weeks, not quarters [Model Replacement].** Each lab's tokens = 100%. DeepSeek has had one model at a time: V3.2 peaked at 86% of its tokens (week of 13-Apr), V4 Flash at 84% (31-Aug) and V4.1 Flash is at 97%. V4 Flash fell from 84% to 34% in three weeks, GPT-5.6 Luna from 76% (7-Sep) to 23% in three, GLM-5.2 from 94% to 28% in two, and Hy4 Flash from 94% to 18% in one. Anthropic overlaps more: no model has passed 57%, and Opus 5 took six weeks to go from 42% to 17% as Opus 5.5 took over (53% at its peak, 37% now).
- **Tool share is not model share [Coding Split, columns O to W and AJ:AN].** From January to late November, Claude Code went from 7-10% to 20% of coding-tool tokens while Anthropic models fell from about 20% to 4% of coding tokens; they crossed in late July. Codex went from 0% to 6% while OpenAI models went from about 7% to a 13% peak in mid-September and back to 6%. Claude Code also runs other labs' models. By spend Anthropic still leads: 34% of coding spend on 4% of tokens.
- **Cost per output did fall [Note Exhibits, Exhibit 9].** Since May, price per token is down 81%, cost per request 34% and cost per 1,000 output tokens about 50%. The earlier "down only ~10%" came from output data that was too high before 25-Jul. Usage per unit of output still offsets part of the price cut.
- **TypeSafe break [Open vs Closed Drivers, AM:AQ].** Closed-weight models are not getting more efficient. Like-for-like (text models, without TypeSafe and stealth models), closed tokens per request rose from 11.5K in Jun-Aug to 17.0K in November and 20.2K in December; open rose from 17.6K to 40.4K and 37.0K. The reported fall (17K in late September to 11K in November) is TypeSafe's tiny requests, plus embeddings, entering the count.
- **October corrected (Peter, 30-Dec) [Open vs Closed Drivers, rows 106-109].** TypeSafe looked too high (35-40% of closed-weight requests) because our October data was missing other closed models. TypeSafe's own count was right: OpenRouter's rankings show 1,049M, 1,120M, 1,343M and 1,465M requests in the four weeks. Corrected share: 27-32%, between 21% in late September and 32% in early November. Like-for-like tokens per request in October (estimates): about 14-19K closed and 28-31K open.
- **TypeSafe left out of the main columns (Peter, 30-Dec) [Open vs Closed Drivers, H and K].** Week of 21-Dec: open-weight is 62% of requests without TypeSafe (52% with it), and closed-weight tokens per request are 15.5K (11.4K with it) against 37.3K for open. Breakdown for that week [Q:X]: cached input 12.0K closed vs. 33.7K open, reasoning 0.20K vs. 0.36K, fresh input 3.1K vs. 3.0K, visible output 0.21K vs. 0.25K.
- **Closed-weight tokens per request without test models (30-Dec) [Open vs Closed Drivers, column K; Price and Spend, J, L and N].** The jumps in late August (19.1K, now 13.3K) and late September (21.2K, now 12.5K) were unnamed test models. Closed-weight now rises gradually, from ~9-10K in May-June to 15.5-17.0K in December. The closed vs. open cost gap per request in those weeks narrows too (week of 28-Sep: 3.1x, was 5.3x).
- **Closed-weight fresh input is flat, not dipping and spiking (Peter, 30-Dec) [Open vs Closed Drivers, column Q].** Peter saw a dip in October and a spike in the week of 2-Nov and suspected the TypeSafe counts. Those are actual. The dip was our estimate of October's token split, and the spike was one unnamed test model. After both fixes closed-weight stays at 3.1-3.9K from mid-August on (October 3.2-3.9K, was 2.7-3.6K; week of 2-Nov 3.4K, was 4.5K). Closed was 3.6K in mid-December and 3.1K in the week of 21-Dec, so a rising trend is not supported. Open-weight eased from 3.5-3.9K in September to 3.0-3.3K in December.
- **Why Peter saw a different TypeSafe number.** The Model Router Rankings page shows Jev Router (about 0.4M requests in the last 7 days), which forwards requests to other models. The Jev models we count are on the Decisions page (1.86B in the same 7 days).
- **Claude Opus requests [Note Exhibits, Exhibit 5].** Per day: 8.7M in May, 8.8M in June, 5.6M in September, 9.0M in October, 13.7M in December to the 20th. Requests did not surge after Opus 4.8 (the May bar covered half a month); tokens per request did rise, from 45K to 67K. The old October bar (35M for the month) covered five days; the month was about 278M.
- **Open-weight is not losing request share.** Like-for-like it went from 59% in Jun-Aug to 62% in November and 64% in December.
- **August and September spikes are stealth models,** counted as closed: 11.6T and 15.7T in the weeks of 17 and 24-Aug, 13.9T and 38.7T in the weeks of 21 and 28-Sep. TypeSafe only launched on 18-Sep. The two big ones turned out to be open-weight labs' models (Z.ai, MiniMax).
- **Release pace [Model Launches].** The 16 leading labs made 32 launches in Q1, 34 in Q2, 42 in Q3 and 56 in Q4 to 29-Dec (25 in December, the most of any month). Growth in daily tokens slowed from +56% MoM in September to +10% in December to date.
- **Time to peak [Model Launches].** Of 37 large models at least 13 weeks old, 8 peaked in their first two weeks; the median was week 6 for closed and week 8.5 for open. "Peak within a week" isn't supported.
- **Who the closed-weight "others" are [Model Launches].** Week of 14-Dec: Meta 15.2T, TypeSafe 8.5T, Upstage 4.5T, MiniMax M4 1.1T, Perplexity 0.8T. The red cells (weeks of 23 and 30-Mar) are Xiaomi MiMo-V2-Pro and Qwen3.6-Plus.
- **Closed-weight is no longer three labs [Weekly Total Token, chart at AQ193].** OpenAI, Anthropic and Google went from ~96% of closed-weight tokens (week of 29-Jun) to ~58% (week of 21-Dec), while their own tokens rose from ~14T to ~38T a week. Week of 21-Dec: Meta 10%, TypeSafe 10%, Upstage 8%, Perplexity 4%, MiniMax 4%, rest ~6%. *Caveats:* Meta's jump (week of 7-Dec, 5T to 20T) came with the free Muse Ember 1.1 and is already back to ~7T; TypeSafe is a decision model, not a like-for-like rival; this is OpenRouter tokens, not spend.
- **Tokens vs. revenue [Tokens vs Revenue].** *Anthropic, six quarters (Q2'25 to Q3'26):* growth correlates 0.88 with tokens, 0.89 with tokens x price, 0.84 with claude.ai visits, 0.90 with a half/half blend. These are statistically indistinguishable: the 95% range for tokens is 0.22 to 0.99. *Last four quarters (Q4'25 to Q3'26, Peter's growth chart):* tokens 1.00, tokens x price 0.96, but only four points, and that line would put Q4 revenue growth near +160% (about $44B), against about $20B a quarter at the October run-rate. *With OpenRouter's own price (Peter, rows 50-58):* the price fell from $1.92 to $0.76 per 1M between Q3 and Q4 as use moved in October to Opus 5.5 (cheaper, half of tokens) and Haiku 5.5 ($0.10 input, about 20%). So Q4 tokens +165% become +5% in tokens x price (+5% to +14% depending on how the estimate is scaled), against +53% with Ramp's price. The three-quarter line then implies about $25B for Q4 instead of $44B; still three points. Anthropic has given no Q4 guidance that we could find (31-Dec); Barclays is at about $19.3B (+14%), and consensus is reported at $20.5-21.8B by secondary sources (check on Bloomberg). *Level:* R-squared 0.98 with tokens a week, 0.99 with total tokens in the quarter. *28 days before each dated run-rate:* R-squared 0.98 through July (tokens x price 0.94), 0.75 with September and October (0.83). Run-rate per 1T tokens held at $2.5-3.1B from December to July, then $3.4B in September and $1.5B in October as the price paid fell from $1.00 to $0.55 per 1M. From 31-Dec-25 to 31-Oct-26 run-rate rose 9.0x, tokens x price 8.9x, tokens 16.8x (tokens x price was well off in between: 4.6x vs. 7.9x at 30-Sep). *Why price matters now:* Q4 to date tokens +168%, tokens x price +53% (Ramp price, weighted by tokens), visits +36%, app revenue +27%; 30-Sep to 31-Oct, prior-28-day tokens +160% vs. reported run-rate +14%. *OpenAI:* tokens overstate (Q2 +99% vs. run-rate +13%; Q3 +295% vs. +77%); app revenue matched Q2 (+13%) but missed Q3 (+15%). Use as a direction check, not a forecast. *Smoothed Ramp price (Peter, table at R65):* Ramp's Anthropic price is odd in places: $0.86 to $2.38 within a month in June 2025 and back to about $1.12 by late July, while OpenAI's barely moved; and $1.00 to $1.44 in Feb-Mar 2026. Peter's hand-smoothed prices lift the correlation of tokens x price with revenue growth from 0.95 to 0.99 (Q3'25 to Q3'26, five points). A 5-month average also gives 0.99, a 3-month one 0.98, other fixed rules 0.93 to 0.98; tokens alone give 0.99, so price is not what drives the fit. Q4 to date stays at +49%.
- **Peter's Q4'26 estimate for Anthropic [Tokens vs Revenue, R65:Z80].** Revenue growth = 0.67 x growth in tokens x smoothed Ramp price + 0.50, plus a 2% error, gives +85% and about $31.5B. *Open with Peter:* (1) Peter's error column takes 10 points off the line, but the Q4 estimate does not; treated the same way it is +75%, about $29.8B. (2) The line rests on four quarters and 13 hand-set prices. (3) It uses Ramp's price (+49% tokens x price in Q4); on OpenRouter's own price that is about +5%. Both are well above consensus ($20.5-21.8B, secondary sources).
- **Use cases regrouped [Share by use case, row 57 on].** 30 days to 30-Dec, tokens / spend: coding 52% / 39%, data processing 23% / 25%, research and writing 11% / 16%, business agents 6% / 6%, single-prompt Q&A and chat 2% / 3%, vertical-specific 0.2% / 1.1%. Through December coding rose 2 points and research and writing fell 3. No finance category exists any more.
- **Coding is about half of tokens, and half of that is outside coding agents [Share by use case, row 57 on; Z82].** OpenRouter changed its categories after 5-Oct, so only the level (about half) compares across the change, not small moves. Coding was 49% (17-Jul), 51% (17-Aug), ~56% (4-Sep, part estimated), ~54% (5-Oct, part estimated), 46-48% (Oct-Nov, State of AI) and 50-52% in December. The old "jump" was OpenRouter's category change. Coding agents were 25-29% over the same weeks, so the gap has held at ~19-28 points: at least 42-52% of coding tokens came from outside named coding agents.
- **What the rest is.** OpenRouter does not name the apps. State of AI: agentic keys sent 81% of classified-key tokens in the week of 23-Nov, while named coding agents were 21% of all tokens, so most automated use runs through apps or company systems that are not on the coding-agent list. Likely companies' own tools calling models directly; that is inference, not measured.

## Heavy, mid and light models (30-Dec-2026) [Heavy-Mid-Light Mix]
OpenAI + Anthropic tiers are Robin's (Astra/Sol/Fable/Opus, Terra/Sonnet, Luna/Haiku). Open-weight tiers are our proposal, by place in the lab's own lineup; Robin has not checked them yet.
- **Open-weight is scaling at the light end.** Light models were 32% of open-weight tokens in Jun-Aug, 81% in November and 88% in December (weeks of 30-Nov to 21-Dec). DeepSeek is 80% of light tokens in December; without DeepSeek, light still rose from 14% to 61%.
- **Light models are not doing simpler tasks.** Tokens per request on light open-weight models rose from 10.3K in Jun-Aug to 37.9K in December, close to heavy open-weight models (40.5K). DeepSeek's light models average 49K, other labs' 20K. The model got lighter; the work did not.
- **OpenAI runs much lighter than Anthropic (Peter's hunch, 30-Dec) [Heavy-Mid-Light Mix, W66].** Weeks of 30-Nov to 21-Dec: light models are 60% of OpenAI tokens (Luna) and 19% of Anthropic's (Haiku); heavy models are 33% and 62%. OpenAI's light share is down from 86% in the week of 7-Sep. Before GPT-5.6 (July) OpenAI models have no tier.
- **Open-weight heavy use sits with a few smaller vendors (Peter, 30-Dec; from OpenRouter's daily data, not in the workbook).** December 1-27: Moonshot (Kimi) is 100% heavy, Nvidia 47%, Z.ai 34%, against 10% for all open-weight. Moonshot is 3% of open-weight tokens but 32% of heavy; Z.ai is 28% of heavy. DeepSeek is 71% of open-weight tokens and 1% heavy. Tencent went from 100% heavy in Jun-Aug to 7%. Uses our proposed open-weight tiers, which Robin has not checked.

## Coding agents' share of tokens (Peter, 30-Dec-2026) [Weekly Token_Coding Agents, column C]
- **No 50% peak.** On actual totals the 2026 high is 39% (week of 23-Mar), with 37% the weeks before and after; the 53% came from cutting total tokens without cutting coding tokens. Xiaomi (MiMo-V2-Pro) and Qwen (Qwen3.6-Plus) launches lifted both. Taking both labs out, those weeks are 38-39% on published 4-week averages (Peter's approach) or about 23-30% if the averages are unwound to single weeks (our estimate).
- **The March-April dip in open-weight share is mostly two launches, not tokenmaxxing.** [Weekly Summary, columns I and Q] Open share fell from 50% (week of 9-Mar) to 31% (30-Mar). Without MiMo-V2-Pro/Omni and Qwen3.6-Plus it holds at 47-49% through the week of 6-Apr. All 6.2T of Qwen3.6-Plus tokens in the week of 30-Mar were on the free version; Xiaomi offered MiMo free for the first week through five agent tools (how much later use was paid is unknown). OpenAI, Anthropic and Google together were flat at about 7T a week.

## Do labs cut the price of old models? Mostly no (Peter, 30-Dec-2026) [Model Replacement, charts from S5; prices CP70]

- **Anthropic: never on input or output.** Opus 4.5, 4.6, 4.7, 4.8 and 5 all launched at $5 / $25 and are still there; Sonnet 4.5 and 4.6 still $3 / $15. Users moved to each new Opus at the same price, then to Opus 5.5 at $4 / $20 (20% less).
- **OpenAI: new models got dearer, then cheaper; the old ones stayed put.** GPT-5.2 $1.75, GPT-5.4 $2.50, GPT-5.5 $5 input, all unchanged; GPT-6.1 Sol came in at $2. Cuts were on the current generation: GPT-5.6 Luna -80% (30-Jul), GPT-5.6 Sol $5 to $4 (21-Aug, ended 1-Dec).
- **The one clean test of a cut on a replaced model: Gemini 3.6 Flash.** Halved to $0.75 on 13-Aug, the day 3.7 Flash launched at the same price; its tokens fell from 2.3T to 0.07T a week in three weeks while 3.7 Flash went from 0.4T to 4.0T in two.
- **Counter-example:** GPT-5.6 Luna's 80% cut did lift use, from 0.3T to 4.4T a week in two weeks, but it was three weeks old and had no successor until September.

## What the weekly spikes were (Peter, 30-Dec-2026) [Open vs Closed Drivers, list at AS83]
- **Open tokens per request, week of 16-Nov: Tencent, a one-off.** Hy4-Flash launched with 903M requests at 121K tokens each, almost all on customers' own Tencent keys for the first days. Without it the week is 28.9K, not 43.8K.
- **Open tokens per request, weeks of 14 and 21-Dec: DeepSeek, not a one-off.** V4.1 Flash went from 1.9B requests at 51K tokens to 2.6B at 66K; it was still at 54-58K on 28-29 Dec. Left in (38.8K and 37.0K).
- **Open share of tokens, week of 7-Dec: mostly Meta.** The free, closed-weight Muse Ember 1.1 added 14.5T. Without the one-offs the share is 70%, not 66%.
- **Open share of requests, week of 28-Sep: partly a test model.** Space Bunny (677M requests) counted as closed. Without it the share is 54%, not 48%; the rest is real (GPT-6 Luna launched, Gemini 2.5 Flash-Lite doubled its requests).
- **Closed visible output, week of 7-Sep: GPT-5.6 Luna.** Six days with more than double the requests and double the output per request, then back to normal. Without the excess the line is flat. The open-weight bump in late August is GLM-5.3 Flash's launch and stays in.
- **OpenAI + Anthropic: heavy peaked at 71% in June, fell to 17% in the week of 7-Sep after GPT-5.6 Luna, and was 42-52% in December.** Heavy volume was 10-13T a week from October to November and 11-19T in December.
- Older GPT models have no tier name and are left out: 20-38% of OpenAI + Anthropic tokens until mid-July, about 0% since September.

## Jevons multiplier (30-Dec-2026) [Price and Spend, charts N4:AB42, tables from AC]
Robin Zhu's method: latest four weeks vs. the four weeks ended 13 (or 26) weeks earlier. Multiplier = LN(token growth factor) / LN(token growth factor / spend growth factor). Above 1x, total spend rose while the price per token fell. It describes price and usage moving together; it does not show that price cuts caused the growth.
- **Jevons still holds, by less.** 13 weeks: Ramp 1.22x (to 18-Dec: tokens +94%, price -42%, spend +13%), down from 2.18x in late August, with a low of 1.04x in early November. OpenRouter 1.54x on published data (to 29-Nov: tokens +232%, price -54%, spend +52%), close to 1.5-1.7x since late August.
- **By quarter:** Ramp 1.75x, 1.92x, 1.19x in Q2, Q3 and Q4 to date. OpenRouter, our calculation, 4.04x, 1.65x, 1.28x (to 29-Nov). OpenRouter's own published ratios are 5.4x, 5.5x, 1.6x, 1.2x for Q1 to Q4.
- **December is Robin's estimate.** With it OpenRouter is 1.45x for 13 weeks and Q4. It would be about 1.39x with a lower DeepSeek V4.1 Flash cache price (open question with Robin).

## Weekly tabs for Peter (22-Dec-2026)
Numbers from the workbook tabs named in brackets. Summer = Jun-Aug 2026 weekly average; November = weeks of 2 to 23-Nov.

- **Open vs closed gap [Open vs Closed Drivers].** Open-weight tokens rose from 42T to 193T a week and closed-weight from 17T to 54T. DeepSeek (+80T) and Tencent (+41T) are 80% of the open increase.
- **Why open grew faster.** Requests rose 133% for open and 107% for closed excluding TypeSafe (205% including it). Tokens per request rose 110% for open and 30% for closed excluding TypeSafe and unnamed test models (16% with the test models; like-for-like, also without stealth and non-text models: +130% and +48%; see the 30-Dec section). The extra open tokens are re-read context: cached input per open request went from 12.7K to 32.1K, while fresh input stayed flat (3.8K to 3.5K).
- **Tokens per request by lab [Weekly Summary].** DeepSeek went from 5.8K in the week of 5-Jan to 54K in the week of 14-Dec and has been above Anthropic every week since 2-Nov. In the week of 14-Dec Anthropic was 34K, OpenAI 14K and Google 10K.
- **Inside one request, by week [Open vs Closed Drivers].** Re-read (cached) text per open-weight request rose from 6.8K in the week of 18-May to 35.5K in the week of 14-Dec, while fresh input stayed at 3-4K. This supports longer sessions, not deeper thinking: reasoning is about 0.4K.
- **Smaller labs [Weekly Summary].** In the week of 14-Dec the named smaller labs were 47T of the 65T outside the top six; Meta was the largest at 15.5T, then TypeSafe 8.5T and NVIDIA 7.6T.
- **Requests [Weekly Summary].** Weekly text requests rose from 3.6B to 7.5B. DeepSeek is 36% of the increase and OpenAI 19%.
- **What offset the coding share gain at OpenAI and Anthropic [Coding Split].** Growth came from small, cheap models and Opus: OpenAI Luna +7.9T a week, Claude Opus +3.4T, OpenAI Sol +3.1T, Claude Haiku +2.6T. Claude Code itself rose 9.2T and Codex 2.9T, but part of that runs on other labs' models.
- **Other coding tools [Coding Split].** Hermes +5.3T, Kilo Code +5.3T and pi +4.4T a week from summer to November. pi added another 4.2T in the last four weeks.
- **Jevons [Price and Spend].** Token growth beat the price cut in every quarter, by less each time: spend rose 104% in Q2, 59% in Q3 and 40% in Q4 to 23-Nov. (Price is spend divided by tokens, so Q3 and Q4 price changes differ slightly from earlier quotes.)
- **Dollars per 1,000 requests [Price and Spend, estimate].** $7.48 at the July peak, $3.23 in the week of 23-Nov. Closed-weight costs 8.8x open per token but about 3.4x per request (excluding TypeSafe), because open requests carry more tokens.
