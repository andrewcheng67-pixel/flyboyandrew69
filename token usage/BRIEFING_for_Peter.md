# Token usage note: what we thought, what the data says, and what it means for Datadog
Prepared 10-Dec-2026, data through 9-Dec-2026. "Ex. N" = exhibit N on the token-usage dashboard (`dashboard/index.html`). Figures not on the dashboard name their source.

**Bottom line.** Token growth is real but is now driven by agents and heavier use per person, not by more people or by "thinking" (Ex. 12, 32, 50). Price per token keeps falling through usage mix, and business budgets absorb the cuts as volume, so spend grows at roughly a quarter to a third of token growth (Ex. 10, 55, 56). For Datadog that argues for keeping the token-to-revenue conversion at ~0.3, using consumer usage rather than API tokens for OpenAI (Ex. 59), and leaning on Anthropic and the other AI-native companies for upside (Ex. 8, 9). December is the first sign of slowing (Ex. 1, 2).

---

## 1. Overall growth: "Incremental growth in token usage volume is plateauing"
- **Our view: disagree through November; December is the first real test.**
- **Evidence:**
  - OpenRouter daily tokens averaged 19.2T in Sep (+57% MoM), 25.4T in Oct (+32%) and 35.4T in Nov (+39%) (Ex. 1).
  - December to the 9th averages 33.6T/day, −5% vs Nov, but +10% excluding Tencent's one-off launch spike in November (Ex. 1, 2; spike in Ex. 27).
  - The Dec 5–6 weekend fell to ~25T/day (Ex. 2, 58), and Dec 9 was back at 39.4T (Ex. 2).
- **Significance:**
  - Through November nothing points to saturation.
  - If December stays flat, Q4 exit rates (the inputs to Q1-27 under the one-quarter lag) come in lower than the QTD averages suggest.
  - Watch 2–3 more weeks before changing the Datadog Q1-27 view.

## 2. Adoption: "Consumer adoption on a per-user basis is plateauing; consumers rotate from web to apps"
- **Our view: half right.** The rotation to apps is real; the plateau is only on the web; per-user usage is rising, not flat.
- **Evidence:**
  - Web visits to the main assistants were flat (+2% May→Nov) while OpenRouter tokens grew 8.6x (Ex. 43, 44).
  - Assistant app users kept growing: 2.68B monthly users, +27% since May and +74% YoY (Ex. 46). ChatGPT daily app users rose from 454M to 706M (Ex. 47).
  - In-app revenue doubled to $660M a month (Ex. 49).
  - Tokens per user are up 2–3x at OpenAI, Google and Anthropic (Ex. 50, 51).
- **Significance:**
  - Consumer AI is moving from occasional web chat to a daily app habit, and each user consumes more.
  - Datadog's OpenAI exposure tracks ChatGPT's infrastructure load, which is still growing (see point 12).

## 3. Adoption: "Corporate buyers are still inching up, with some industries much deeper"
- **Our view: agree for the US.** We have no China data.
- **Evidence:**
  - Ramp: 57.8% of US businesses paid for AI in Nov, +14pt YoY but only ~1pt/month recently (Ex. 36).
  - By industry: Information 81%, Finance 75%, Professional services 71% vs Healthcare 44%, Public administration 37%, Accommodation & food 36%. The laggards grew fastest, +11–13pt YoY (Ex. 40).
- **Significance:**
  - The breadth of corporate adoption is slowing, so further corporate growth must come from depth: more use per business.
  - Lagging regulated industries (healthcare, government) are the next pool, and they buy through hyperscalers and enterprise platforms. That is Datadog's traditional-customer revenue, not the AI-native cohort.

## 4. Adoption: "Corporate penetration is highest in the US; Europe lags"
- **Our view: agree directionally, but on estimates only.**
- **Evidence:**
  - Tokens per person per day: US ~221K vs Europe ~39K, about 5x (Ex. 6).
  - Europe's total is ~29T/day vs ~75T/day for the US (Ex. 5). The US and Europe figures are tokensperday.com estimates.
  - It measures token use, not corporate penetration; a survey source (Eurostat or Census BTOS) is still needed for the note's "[???]".
- **Significance:** Europe is under-penetrated relative to the US, which is a longer runway for global SaaS and observability vendors as European enterprises catch up.

## 5. Variance per user: "Token consumption is deepest in China and the US"
- **Our view: agree, with a refinement.**
- **Evidence:**
  - China is the largest in absolute terms, ~140T/day measured (Ex. 5).
  - Per person the US is deeper, ~221K vs ~99K tokens/day (Ex. 6).
  - On OpenRouter, Chinese labs are ~66% of tokens (Ex. 27).
- **Significance:**
  - Much of China's volume runs on Chinese clouds and is outside Datadog's market.
  - But 42–53% of Chinese-lab model tokens on OpenRouter are served by non-Chinese hosts (DeepInfra, Together, Fireworks; FINDINGS hosting mix), and those hosts are plausible Datadog customers.

## 6. Variance per user: "Large differences between median, top decile and top 1% in the US"
- **Our view: agree strongly.**
- **Evidence:**
  - Ramp AI spend per employee per month, Nov: median $16, top-10% median $740, top-1% median $9,656, about 600x the median (Ex. 37).
  - All three tiers are up 3.0–3.6x YoY (Ex. 37).
- **Significance:**
  - Usage is extremely concentrated in heavy users (agent builders, engineering teams).
  - The upside case is the median employee moving toward the top decile. That is a delegation problem, not a price problem (see points 7 and 15).

## 7. Variance per user: "Spend steps up each quarter as budget is released; April tokenmaxxing"
- **Our view: disagree.**
- **Evidence:**
  - Ramp's weekly business token spend shows no quarter-start jump: week-over-week change in quarter-start weeks has a median of −3% vs +3% in other weeks (Ex. 41).
  - Spend ramps through each quarter, from ~67% of the quarter's average in week 1 to ~117% by weeks 10–12 (Ex. 42).
  - April was a price effect: tokens per dollar rose ~30%, spend dipped then rose 44% into May (Ex. 41, 56).
- **Significance:**
  - AI spend behaves like usage-based consumption, not budgeted subscriptions.
  - For Datadog, intra-quarter AI-native usage should build toward quarter-end rather than front-load, which matters for reading early-quarter checks.

## 8. Waves: "Overall token consumption moves in waves with major advancements"
- **Our view: partly agree.** Waves exist, but they are driven by use cases and cheap launches on top of steady compounding, and they are getting shorter.
- **Evidence:**
  - Steady +30–40% monthly growth Sep–Nov, with a +60% month in August around gpt-5.6 luna and price cuts (Ex. 1).
  - Launch spikes fade: Tencent's Hy4-Flash briefly took ~45% of tokens, then fell back (Ex. 27).
  - Agents came in two waves: personal assistant agents first (over half of agent-app tokens through July), then coding agents from August (17.5T → 43T/week) while personal agents stalled (Ex. 57).
  - 85% of November tokens went to models less than three months old, vs 52% a year earlier (Ex. 60).
- **Significance:**
  - Lab share on OpenRouter is rented, not owned; leadership can flip within a month.
  - Datadog's AI-native exposure is better diversified across labs and hosts than concentrated in one; one lab's OpenRouter share is a weak predictor of its next-quarter spend.

## 9. Waves: "Model thinking intensity has an outsized effect on overall token consumption"
- **Our view: disagree as written.** It is agent/context intensity, not thinking.
- **Evidence:**
  - Reasoning tokens are ~1% of tokens (Ex. 32).
  - The growth is re-sent context:
    - cached share of input 62% (May) → 87% (Nov) (Ex. 17, 31)
    - tokens per request 10.6K → 31.6K (Ex. 30)
    - requests with 100K–1M tokens of context went from 16% to 65% of tokens (Ex. 33)
  - Agents sent 79% of tokens in November, up from 19% a year earlier (Ex. 12).
- **Significance:**
  - Token volume now scales with agent loops, which are machine-driven, cache-heavy and cheap per token.
  - Expect volume to keep outgrowing revenue (see point 11), so token growth overstates revenue growth for model providers and for vendors priced on usage.

## 10. Waves: "Certain models' capabilities spur more adoption"
- **Our view: agree, mostly for Anthropic.**
- **Evidence:**
  - Claude Code's share of AI-agent pull requests rose from 58% to 82% (Ex. 52).
  - Anthropic's share of US businesses paying for it rose from 17% to 46%, passing OpenAI's 41% (Ex. 36).
  - Claude's app grew from 9M to 145M monthly users (Ex. 46).
  - Anthropic takes 34% of programming spend on 4% of programming tokens (Ex. 15).
- **Significance:**
  - Capability wins enterprise budgets and pricing power.
  - Anthropic is the strongest part of the Datadog AI-native signal: Q4-to-date tokens +152% QoQ, and its latest week was +230% vs the same week last quarter (Ex. 8, 9).

## 11. Waves: "Price seems to drive more share shift than actual token uplift"
- **Our view: agree for developers, disagree for enterprise.** Also, price falls through usage mix rather than list-price cuts.
- **Evidence:**
  - On OpenRouter, the blended price fell $0.88 → $0.17 per 1M paid tokens (Jan → Nov, −81%) (Ex. 55, 16). In percentage points of the January price, the drivers were caching (−33 pts), the shift to open-weight (−28 pts) and input-heavy agent traffic (−16 pts); as shares of the decline: 41%, 35% and 20% (Ex. 55). Same-model list prices rose slightly (+1 pt) (Ex. 55).
  - Developers chase price: DeepSeek 22% → 37% of tokens, OpenAI 13% → 7% (Ex. 27). Open-weight is 73–78% of tokens but 28–31% of spend (Ex. 14).
  - Enterprises pay for capability: Anthropic has 61% of Ramp business token spend (Ex. 38).
  - Budgets absorb price cuts as volume: Ramp Aug → Nov volume 2.0x, spend +8%; YoY volume 11.6x, spend 4.5x (Ex. 56). On OpenRouter, spend grew +40% vs tokens +163% QoQ in Q4 to date (Ex. 10, 11).
  - Of OpenRouter enterprise accounts that used more tokens in Nov than Jun, 31% spent the same or less (State of AI V.9, not on dashboard).
- **Significance:**
  - Revenue per token keeps falling as long as agents and caching grow.
  - For Datadog, AI-native revenue should follow customers' AI spend, not tokens. Spend grows at ~0.25–0.33x token growth, which supports the 0.3 conversion in our scenario (scenario model and memo).

## 12. Consumer side vs tokens (team ask: incorporate Similarweb)
- **Our view: OpenAI's growth has moved to consumers. Using API tokens alone understates OpenAI.**
- **Evidence:**
  - ChatGPT app daily users grew +9%, +10%, +13% QoQ (Q2, Q3, Q4 to date); web visits −2%, +3%, +5%; in-app revenue +13%, +15%, +20% (Ex. 59; levels in Ex. 43, 47, 49).
  - OpenAI's API tokens on OpenRouter have been flat since September. Q4's +51% is carry-over, and the latest week was −4% vs the same week last quarter (Ex. 59, 8, 9).
  - Claude is accelerating on both sides: app daily users +48% QoQ (Ex. 47) and tokens +152% (Ex. 8).
- **Significance:**
  - For Datadog's OpenAI segment, use consumer usage (+10–13% QoQ) rather than flat API tokens. Planned for the Q4-close refresh of the scenario model.
  - Q4 guidance assumes only OpenAI's contractual minimum, so the consumer re-acceleration is upside, not a risk.

## 13. Team hypothesis: "Token growth is coming from non-coding use cases"
- **Our view: true in the first half of 2026, not since August.**
- **Evidence:**
  - Personal assistant agents (Hermes, OpenClaw) led through July, then stalled while coding agents grew 2.5x (Ex. 57).
  - Coding apps have held ~23–27% of OpenRouter tokens since mid-2026 (Ex. 53 vs Ex. 1).
  - OpenRouter's use-case data shows Software at 51% of tokens (Ex. 35).
  - Non-coding use is concentrated at the slower-growing labs: Software is 36% of OpenAI's tokens and 17% of Google's vs 51% of Anthropic's (State of AI I.7, not on dashboard).
  - The largest non-coding agent use is bulk data processing (classification/tagging ~16% of classified tokens; State of AI III.9, not on dashboard).
- **Significance:**
  - Near-term AI-native growth, and Datadog's AI-native revenue, is driven by coding and developer workloads.
  - A second non-coding wave (data pipelines, business automation, consumer agents) would broaden the base. Watch Ex. 35 as daily snapshots build, and Ramp's new split of spend into subscriptions, coding agents and tokens/APIs (not yet scraped).

## 14. Open vs. closed: "Competition remains somewhat stable"
- **Our view: agree for the open/closed split, disagree within closed.**
- **Evidence:**
  - Closed-weight volume keeps growing: 27T → 56T → 64T a week. Its share recovered from 22% to 27% after the Tencent spike faded (Ex. 28). Open-weight took 83% of the growth from Aug to Nov (Ex. 28).
  - Within closed: Anthropic +152% QoQ vs OpenAI +51% with a flat exit rate (Ex. 8, 9); Anthropic passed OpenAI in business adoption (Ex. 36).
  - Open-weight is less efficient: 36.6K vs 10.9K tokens per request (Ex. 30).
  - The closed-to-open cost gap was 7.4x in Aug, 3.8x in Oct and 4–6x in Nov, not "<4x in August" (Ex. 29).
  - The weekend skew ("personal projects") is weak at +1.7pt.
- **Significance:**
  - Open-weight wins volume, closed wins dollars.
  - Open-weight traffic runs on third-party hosts, which now serve 40–49% of OpenRouter tokens, not 2–3% (Ex. 34). About half of Claude's tokens there run on AWS (Ex. 20).
  - That spreads AI-native workloads across many inference hosts and clouds. Good for an observability vendor that monitors across providers.

## 15. Team hypothesis: "AI is limited by what humans can prompt it to do"
- **Our view: no for volume, yes for breadth.** The limit is which tasks people can delegate and verify, not how much they can type.
- **Evidence:**
  - Agent traffic passed human traffic in February and is 79% of tokens (Ex. 12).
  - Each request carries ~27K cached tokens against ~300 visible output tokens (Ex. 30, 32), and tool calls per request rose from 0.15 to 0.28 (Ex. 31). So volume is machine-generated.
  - But weekend tokens are still only 79–87% of weekday levels in every month of 2026, as agent share rose from 19% to 79% (Ex. 58): agents still run on a human work week.
  - The median employee spends $16/month (Ex. 37), and agent use is concentrated in coding (Ex. 52, 57).
- **Significance:**
  - The next leg of growth needs agents beyond coding and beyond the top 1% of users.
  - Two indicators to watch:
    - the weekend ratio moving toward 100% (agents running on their own) (Ex. 58)
    - the Ramp median rising (Ex. 37)
  - Both would accelerate AI-native and enterprise workloads that Datadog monitors.

---

## What this means for Datadog revenue
1. **Keep the conversion near 0.3.** Spend grows at ~0.25–0.33x token growth on both OpenRouter and Ramp (Ex. 10, 11, 56), and price per token keeps falling through mix (Ex. 55).
2. **Upside comes from Anthropic and the other AI-native companies, not OpenAI.** Q4-to-date: Anthropic +152%, rest ex-China +96%, OpenAI +51% with a flat exit (Ex. 8, 9). Our scenario puts AI-native revenue ahead of the model ($215M / $268M / $279M vs $197M / $237M / $266M; scenario model).
3. **Use consumer usage for OpenAI.** ChatGPT is re-accelerating (+13% app daily users QoQ) while its API tokens are flat (Ex. 59). Q4 guidance already assumes only OpenAI's contractual minimum.
4. **Enterprise AI mostly runs outside OpenRouter** (Bedrock, Vertex, Azure; OpenRouter is ~2% of global tokens; Ex. 4, 18, 20). The token signal tracks the AI-native cohort; enterprise AI shows up in traditional-customer revenue.
5. **Risk to watch:** December's slowdown (Ex. 1, 2). If it persists, Q1-27 AI-native inputs soften. The scenario model will be refreshed when Q4 closes (first week of January).
