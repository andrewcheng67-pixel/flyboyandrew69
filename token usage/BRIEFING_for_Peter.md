# Token usage note: the questions, what the data says, and what it means for Datadog
Prepared 10-Dec-2026, data through 9-Dec-2026. "Ex. N" = exhibit N on the token-usage dashboard (`dashboard/index.html`). Figures not on the dashboard name their source.

## Top findings for Peter
1. **The OpenRouter headline is a DeepSeek story; the market Datadog cares about slowed in November and is re-accelerating in December.**
   - DeepSeek alone made 53% of OpenRouter's weekly-token growth from early August to late November (Ex. 61).
   - One model, DeepSeek V4.1 Flash, reached ~20T tokens/day, about half of OpenRouter, by Nov 30 (Ex. 63).
   - Without DeepSeek and Tencent, tokens were flat in November (+1% MoM) and the Western labs grew only 9% (Ex. 62).
   - December's headline drop is all DeepSeek (−4.3T/day vs late Nov) and Tencent (−2.9T/day). The Western labs rose 27% (6.2 → 7.9T/day), Anthropic +39% (Ex. 63).
2. **Most token growth is re-reading, not new work, and the new work grows in line with spend.**
   - Since Dec-2025, requests grew ~8.8x and tokens per request 5.3x (4.3K → 22.6K), but fresh tokens per request (non-cached input + output) only 1.3x (2.9K → 3.8K) (Ex. 64).
   - So fresh tokens grew ~11x while total tokens grew ~46x. Spend grew 8.4x in 2026 against tokens 52x (OpenRouter State of AI III.11; Ex. 10).
   - Fresh tokens are the better revenue proxy; total tokens overstate it about 4–5x. This mechanically supports the 0.3 conversion in our Datadog scenario.
3. **Agents are shipping more software, and getting more efficient at it.**
   - Agent-marked pull requests reached 2.2–2.3M a week, about 6x since early March (Ex. 65).
   - Coding tokens per PR tripled from ~11M (Mar) to ~36M (late Aug), then fell to ~25M as PRs (2.5x since late Aug) outgrew coding tokens (1.7x) (Ex. 65).
   - Output is concentrated: Claude Code opens 82% of agent PRs (Ex. 52), while big token users on OpenRouter (Kilo Code 7.7T/week, pi 6.2T, Hermes) open almost none (Ex. 53).
4. **OpenAI's growth has moved to consumers; Anthropic is growing on both sides.**
   - ChatGPT app daily users grew +9%, +10%, +13% QoQ and in-app revenue +13%, +15%, +20%, while OpenAI's API tokens on OpenRouter have been flat since September (Ex. 59).
   - Claude: app daily users +48% QoQ (Ex. 47), API tokens +152% QoQ (Ex. 8).
5. **Agents are still human-paced, and the non-coding wave has stalled.**
   - Weekend tokens are 79–87% of weekday levels in every month of 2026, even as agents rose from 19% to 79% of tokens (Ex. 58).
   - Personal assistant agents led the first wave through July, then stalled while coding agents grew 2.5x (Ex. 57).

---

## The six topics: hypothesis, evidence, verdict, outlook, Datadog
Each topic gives our starting hypothesis, the evidence (with exhibits), the verdict, where we think it goes next, and what it means for Datadog.

### Topic 1. Overall token consumption: where growth comes from, input vs output, tokens per request
- **Hypothesis:** growth is broad-based and compounding, driven by more people using AI.
- **Evidence:**
  - *Narrow, not broad.* DeepSeek contributed 53% of the Aug → Nov increase in weekly tokens (79T → 236T) (Ex. 61). Without DeepSeek and Tencent, monthly growth fell from +53% (Sep) to +16% (Oct) and +1% (Nov). The Western labs were +29%, +22% and +9% (Ex. 62), then +27% in early December vs late November (Ex. 63).
  - *Agents, not people.* Agents sent 79% of tokens in November (Ex. 12). 61–68% of token growth since May came from more requests; the rest came from bigger requests (Ex. 64).
  - *Input, not output.* Input is ~98% of tokens; visible output is ~0.9% and reasoning ~1% (Ex. 32). Agentic keys send ~94 input tokens per output token (State of AI III.6).
  - *Bigger requests are re-reads.* Tokens per request rose from 4.3K to 22.6K since Dec-2025, but fresh tokens per request (non-cached input + output) only from 2.9K to 3.8K (Ex. 64). Cached share of input rose from 62% to 87% (Ex. 17, 31), and 65% of tokens now come from requests with 100K–1M tokens of context (Ex. 33).
- **Verdict:** growth is real but concentrated: one lab, agent loops, and cached context.
- **Outlook:**
  - *Total tokens should converge down toward request growth.* Requests grew ~32%/month (Aug–Nov) but ~22%/month (Oct–Nov) (Ex. 64). Context windows are already near their limits (65% of tokens in the 100K–1M bucket; Ex. 33), so growth in request size has less room left.
  - *Core market scenarios (Western labs, OpenRouter):* Q4 is tracking ~+80–90% QoQ. For Q1-27: about +19% if December's run-rate just holds, about +45% if it grows 10% a month (our calculation from Ex. 62, 63).
- **Datadog:** read the core series, not the headline. Q1-27 AI-native inputs (one-quarter lag) look like +20% to +45% for the Western labs, below Q4's pace.

### Topic 2. Relative share between labs: what drives share gains
- **Hypothesis:** price drives share.
- **Evidence:**
  - *Developer market: yes.* The cheapest lab took the growth:
    - DeepSeek's blended price fell ~90% in 2026 to ~$0.03 per 1M tokens (State of AI III.7).
    - Its share rose from 22% to 37% (Ex. 27), and it took 53% of the growth (Ex. 61).
  - *But share is rented.*
    - 85% of November tokens went to models less than three months old (52% a year earlier) (Ex. 60).
    - Launch spikes fade: Tencent's Hy4-Flash, and DeepSeek V4.1 Flash falling from 20T to 8T/day in a week (Ex. 63).
  - *Enterprise and output: capability wins.*
    - Anthropic is the priciest lab (~$0.82 per 1M vs OpenAI ~$0.31; State of AI III.7), yet it has 61% of Ramp business token spend (Ex. 38) and 46% business adoption, passing OpenAI (Ex. 36).
    - It opens 82% of agent pull requests (Ex. 52).
    - Claude Sonnet 5.5 had 1.0% of OpenRouter tokens but 4.9% of spend in November (State of AI II.6).
- **Verdict:** two different share games. Price wins token share among developers, but that share is volatile. Capability wins spend and output share among businesses, and that share is sticky.
- **Outlook:** the developer leader can change within a month of a cheap launch. Anthropic's enterprise lead is the more durable trend. Watch Ex. 36 and Ex. 38 rather than Ex. 27.
- **Datadog:** weight labs by spend, not tokens. Anthropic is the strongest AI-native driver, and DeepSeek's swings are noise for Datadog.

### Topic 3. Correlation to the labs' revenue (OpenAI and Anthropic)
- **Hypothesis:** lab revenue tracks token growth.
- **Evidence:**
  - *Anthropic: roughly one-for-one, but noisy by quarter.* Q2-26 revenue was +144% QoQ vs OpenRouter tokens +147% (Ex. 66). In Q3, revenue was +47% vs tokens +15% (Ex. 66), when OpenRouter undercounted Anthropic's growth.
  - *Anthropic's company-level revenue per token is roughly stable.* GAAP revenue (S-1) against its estimated tokens per day (Ex. 3) works out to about $5–6 per 1M tokens in both Q1 and Q2, so revenue scales with its total tokens.
  - *OpenAI: revenue grows at ~0.2x its API tokens.* Q2: revenue +13% vs OpenRouter tokens +82%. Q3: +77% vs +335% (Ex. 66; OpenAI figures unverified, as it is private).
  - *OpenAI's Q2 revenue matched its consumer side.* ChatGPT in-app revenue was also +13% (Ex. 59), consistent with subscriptions, not API, driving OpenAI's revenue.
- **Verdict:** tokens predict Anthropic's revenue direction and rough size, but not OpenAI's. For OpenAI, consumer usage is the better predictor.
- **Outlook:** Anthropic's Q4 tokens (+152% QoQ to date; Ex. 8) and its October run-rate ($81B gross vs $71B in September; Ex. 67) point to another strong quarter. ChatGPT's re-acceleration (+13% app daily users, +20% in-app revenue; Ex. 59) supports OpenAI's Q4 target.
- **Datadog:** use tokens for the Anthropic line and consumer usage for the OpenAI line (planned for the Q4-close refresh).

### Topic 4. Open-weight share changes
- **Hypothesis:** open-weight share keeps rising, but competition with closed models is stable.
- **Evidence:**
  - Open-weight share of OpenRouter tokens rose from 34% (January) to ~75% (November) (State of AI, in Ex. 55's notes) and ~78–82% on our weekly data (Ex. 28).
  - It took 83% of the Aug → Nov growth (Ex. 28), but only 28–31% of spend (Ex. 14). On Vercel: 66% of tokens, 27% of requests, 25% of spend (Ex. 29).
  - Open-weight requests are 3.4x heavier (36.6K vs 10.9K tokens; Ex. 30).
  - Third-party hosts serve 40–49% of OpenRouter tokens (Ex. 34).
- **Verdict:** open-weight dominates volume but not dollars. The split is stable at the spend level.
- **Outlook:** open-weight token share is near its ceiling (~75–80%) and moves with DeepSeek's swings. In early December the closed share rose as DeepSeek fell (Ex. 63).
- **Datadog:** open-weight traffic runs on third-party inference hosts (DeepInfra, Together, Fireworks, Bedrock), which are potential monitoring customers. It's a lot of volume but little spend per token.

### Topic 5. Usage on the latest model vs prior models
- **Hypothesis:** users move quickly to the newest models.
- **Evidence:**
  - 85% of November tokens went to models less than three months old, vs 52% a year earlier (Ex. 60). Models less than one month old peaked at 44% of tokens in September (Ex. 60).
  - gpt-5.6 luna was 59% of OpenAI's Q3 tokens within about two months of its July launch, and gpt-oss fell from 30% to 2% of OpenAI's tokens (FINDINGS, Datadog segments).
  - Gemini 2.5 Flash fell from 5.7% of tokens (January) to ~1% by mid-year (State of AI II.7).
  - Launch-week users stick best: Claude Opus 5.5's launch cohort kept ~25% of users after seven weeks vs ~16–20% for later cohorts (State of AI II.10).
  - Labs keep customers far longer than models keep share: ~38–40% of Anthropic's and OpenAI's Dec-2025 accounts were still active ten months later (State of AI II.9).
- **Verdict:** yes, and faster each year. Model half-lives are now months.
- **Outlook:** constant launches keep resetting share; customer loyalty sits with the lab, not the model.
- **Datadog:** model churn doesn't hurt Datadog as long as the AI-native customer stays. Each launch also brings a burst of new inference traffic to monitor.

### Topic 6. Spend on tokens: Jevons paradox and how pricing is trending
- **Hypothesis:** cheaper tokens raise total spend (Jevons paradox).
- **Evidence:**
  - *Over a year, strongly yes.*
    - OpenRouter 2026: price per token down ~84%, tokens 52x, spend 8.4x (State of AI III.11; Ex. 10, 16). Volume rose ~2.2% for every 1% price cut.
    - Ramp year over year: price −61%, volume 11.6x, spend 4.5x (Ex. 56), ~2.6% per 1%.
  - *Over a quarter, barely.* Ramp Aug → Nov: price −46%, volume 2.0x, spend +8% (Ex. 56), ~1.1% per 1%. Budgets adjust with a lag.
  - *How price falls.*
    - Of the 81% decline, caching explains 41%, the shift to open-weight 35%, input-heavy agent traffic 20%; same-model list prices rose slightly (Ex. 55).
    - By lab, 2026: DeepSeek −90%, Anthropic −70%, OpenAI −57%, Google −27% (State of AI III.7).
- **Verdict:** Jevons holds over a year, but not quarter to quarter: budgets absorb price cuts as volume first and expand later.
- **Outlook:** the two biggest drivers of the price decline are nearing their ceilings. Caching is already at 87% of input (Ex. 17) and open-weight at ~75–80% of tokens (Ex. 28). Our hypothesis is that price-per-token declines slow in 2027, so spend growth moves closer to token growth.
- **Datadog:** the 0.3 conversion fits today, but it could drift up in 2027 if price declines slow. That is an upside case to monitor via Ex. 16 and Ex. 55.

---

## Part A. The questions we asked, and what the analysis answers

### Q1. What is actually driving incremental token volume?
- **Hypothesis:** broad-based growth across labs and use cases.
- **Analysis:** contribution of each lab to the change in weekly tokens (early Aug → late Nov, Tencent's launch week excluded); OpenRouter with and without DeepSeek and Tencent.
- **Answer: mostly one lab, and one model.**
  - Weekly tokens rose from 79T to 236T, and DeepSeek contributed 53% of the increase (Ex. 61).
  - The other contributors: Z.ai 9%, Tencent 8%, Anthropic 7%, OpenAI 5% (Ex. 61).
  - Without DeepSeek and Tencent, monthly growth was +53% (Sep), +16% (Oct), +1% (Nov). Western labs: +29%, +22%, +9% (Ex. 62).
- **So what:**
  - The OpenRouter headline mostly measures cheap Chinese open-weight traffic.
  - The market that maps to Datadog's AI-native customers (Western labs and AI startups) decelerated through October–November.
  - Our Datadog segments already exclude Chinese labs (Ex. 8, 9). Keep reading the core series, not the headline. Note that 42–53% of Chinese-lab tokens are served by non-Chinese hosts, which are plausible Datadog customers (FINDINGS, hosting mix).

### Q2. Is the December slowdown real?
- **Hypothesis:** demand is plateauing.
- **Analysis:** daily tokens by group, Nov 3 – Dec 9 (Ex. 63).
- **Answer: no for the core market.**
  - DeepSeek V4.1 Flash fell from 20.4T/day (Nov 30) to 8.4T/day (Dec 6), then recovered to 14.0T (Dec 9). Tencent faded after its launch (Ex. 63).
  - The Western labs went from 6.2T/day (Nov 17–30) to 7.9T/day (Dec 1–9), +27%. Anthropic rose from 2.08T to 2.90T (+39%), OpenAI from 2.41T to 2.73T (+13%) (Ex. 63).
  - Caveat: nine days, including one weekend.
- **So what:** the December headline weakness is not a Datadog negative. If the Western re-acceleration holds, Q4 exit rates (the Q1-27 inputs under the one-quarter lag) are stronger than November suggested.

### Q3. Is token growth more work, or more re-reading of the same context?
- **Hypothesis:** model "thinking" drives token intensity (the note).
- **Analysis:** split weekly tokens into requests × tokens per request, and separate fresh tokens (non-cached input + output) from cached re-reads (Ex. 64).
- **Answer: mostly re-reading.**
  - Since Dec-2025, requests grew ~8.8x and tokens per request 5.3x, but fresh tokens per request only 1.3x (2.9K → 3.8K) (Ex. 64).
  - Reasoning is ~1% of tokens (Ex. 32).
  - Agent loops re-send tool definitions and history every step: cached share of input 62% → 87% (Ex. 17, 31), and requests with 100K–1M tokens of context are now 65% of tokens (Ex. 33).
- **So what:**
  - Fresh tokens (~11x) track spend (8.4x in 2026; Ex. 10, State of AI III.11) far better than total tokens (~46x).
  - Caching explains 41% of the 81% fall in price per token (Ex. 55).
  - For Datadog: track requests and fresh tokens, not total tokens. Total tokens overstate the economic signal about 4–5x, which is why a ~0.3 conversion fits.

### Q4. Do more coding tokens mean more software shipped?
- **Hypothesis:** coding tokens are a proxy for development output.
- **Analysis:** agent-marked PRs per week (Amplifying, all agents) vs coding-app tokens on OpenRouter, aligned by week (Ex. 65).
- **Answer: yes in direction, no in ratio.**
  - Since early March, PRs grew ~6x (377K → 2.3M a week) while coding tokens grew ~13x (4.3T → 56T a week) (Ex. 65).
  - Tokens per PR tripled into late August (~11M → ~36M), as agents got heavier and context ballooned, then fell back to ~25M as PR output caught up (Ex. 65).
  - Output is concentrated in Claude Code (82% of PRs; Codex 12.5%, Cursor 4.7%) (Ex. 52). Several of the largest token users on OpenRouter open almost no tracked PRs (Ex. 53).
- **So what:**
  - Software creation by agents is growing ~6x in nine months. More code shipped means more services, deployments and infrastructure to monitor: a leading indicator for observability demand across both AI-native and traditional customers.
  - Anthropic's dominance of output (not tokens) supports reading Anthropic as the strongest Datadog AI-native driver.

### Q5. Is growth coming from non-coding use cases?
- **Hypothesis (team):** yes.
- **Analysis:** personal-assistant agents vs coding agents (Ex. 57); coding apps' share of total tokens (Ex. 53 vs Ex. 1); use-case shares (Ex. 35); each lab's task mix (State of AI I.7).
- **Answer: true in the first half of 2026, not since August.**
  - Personal agents (Hermes, OpenClaw) were over half of agent-app tokens through July, then stalled at 13–17T/week while coding agents grew from 17.5T to 43T/week (Ex. 57).
  - Coding apps have held ~23–27% of OpenRouter tokens since mid-2026 (Ex. 53 vs Ex. 1), and Software is 51% of tokens (Ex. 35).
  - Non-coding use is concentrated at OpenAI (Software 36% of its tokens) and Google (17%), the two labs flat or losing share on OpenRouter (State of AI I.7, not on dashboard).
  - The largest non-coding agent use is bulk data processing: classification/tagging is ~16% of classified tokens (State of AI III.9, not on dashboard).
  - Non-coding growth now shows up on the consumer side instead (Q6).
- **So what:** near-term AI-native growth is a coding and developer story. A second non-coding wave (data pipelines, business automation, consumer agents) has not arrived; watch Ex. 35 as daily snapshots build.

### Q6. What does the consumer side say that tokens do not?
- **Hypothesis:** consumer usage has plateaued (the note).
- **Analysis:** quarterly growth of web visits (Similarweb), app daily users and in-app revenue (Sensor Tower) vs API tokens (Ex. 59; levels in Ex. 43, 47, 49).
- **Answer: consumer use is re-accelerating at OpenAI, the opposite of its API.**
  - ChatGPT app daily users grew +9%, +10%, +13% QoQ (Q2, Q3, Q4 to date); web visits −2%, +3%, +5%; in-app revenue +13%, +15%, +20% (Ex. 59).
  - OpenAI's API tokens on OpenRouter have been flat since September (Ex. 59, 8).
  - Claude is accelerating on both: app daily users +48% (Ex. 47), tokens +152% (Ex. 8).
  - Gemini's web traffic is falling while its app grows (Ex. 43, 47).
- **So what:** for Datadog's OpenAI line, ChatGPT usage (+10–13% QoQ) is the steadier signal than API tokens (planned for the Q4-close model refresh). Q4 guidance already assumes only OpenAI's contractual minimum.

### Q7. Why don't tokens turn into revenue one-for-one?
- **Hypothesis:** price cuts drive share (the note).
- **Analysis:** OpenRouter's price decomposition (Ex. 55); Ramp business volume vs spend (Ex. 56); enterprise accounts (State of AI V.9).
- **Answer: price falls through usage mix, and budgets absorb the cuts as volume.**
  - Of the 81% fall in price per token, caching explains 41%, the shift to open-weight 35%, input-heavy agent traffic 20%; same-model list prices rose slightly (Ex. 55).
  - On Ramp, Aug → Nov token volume doubled while spend rose 8%; year over year volume 11.6x, spend 4.5x (Ex. 56).
  - Of OpenRouter enterprise accounts using more tokens in November than June, 31% spent the same or less (State of AI V.9, not on dashboard).
- **So what:** budgets, not price, are the binding constraint, and revenue per token will keep falling as long as agents and caching grow. Datadog's AI-native revenue should follow customers' spend and fresh work (Q3), not total tokens.

### Q8. Are agents running on their own yet?
- **Hypothesis (team):** AI is limited by what humans can prompt it to do.
- **Analysis:** weekend-to-weekday token ratio vs agent share of tokens (Ex. 58).
- **Answer: not yet.**
  - Weekend tokens are 79–87% of weekday levels in every month of 2026, even as agents rose from 19% to 79% of tokens (Ex. 58). If agents ran autonomously, the ratio would move toward 100%.
  - The median employee spends $16 a month on AI vs $9,656 for the top 1% (Ex. 37).
- **So what:** the constraint is which tasks people can delegate and verify, not how much they type. Two indicators would signal the next leg for AI-native and enterprise workloads:
  - the weekend ratio rising (Ex. 58)
  - the Ramp median rising (Ex. 37)

---

## Part B. Point by point against the draft note

## 1. Overall growth: "Incremental growth in token usage volume is plateauing"
- **Our view: the headline is not plateauing, but the core market slowed in October–November and is re-accelerating in December.**
- **Evidence:**
  - Headline OpenRouter daily tokens: 19.2T (Sep, +57% MoM), 25.4T (Oct, +32%), 35.4T (Nov, +39%) (Ex. 1).
  - That growth was mostly DeepSeek: 53% of the Aug → Nov increase (Ex. 61). Without DeepSeek and Tencent, November was +1% and the Western labs +9% (Ex. 62).
  - In December the headline is −5% month to date, but that is DeepSeek and Tencent. The Western labs are up 27% vs late November (Ex. 63).
- **Significance:** for the industry, OpenRouter's headline overstates broad demand. For Datadog, the relevant core series slowed into November but is turning up again in December; watch 2–3 more weeks before changing the Q1-27 view.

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
1. **Read the core, not the headline.** OpenRouter's headline is dominated by DeepSeek (53% of the Aug → Nov growth; Ex. 61). The Western labs slowed to +9% in November (Ex. 62) and are re-accelerating in December (+27% vs late Nov; Ex. 63). Our Datadog segments already exclude Chinese labs (Ex. 8, 9).
2. **Keep the conversion near 0.3, and track fresh tokens.** Fresh tokens (~11x since Dec-2025) move with spend (8.4x in 2026), while total tokens (~46x) are inflated by cached re-reads (Ex. 64, 10, 55, 56).
3. **Upside comes from Anthropic and the other AI-native companies.**
   - Q4 to date: Anthropic +152%, rest ex-China +96%, OpenAI +51% with a flat exit (Ex. 8, 9). Anthropic is +39% in December so far (Ex. 63).
   - Our scenario puts AI-native revenue ahead of the model: $215M / $268M / $279M vs $197M / $237M / $266M (scenario model).
4. **Use consumer usage for OpenAI.** ChatGPT is re-accelerating (+13% app daily users QoQ) while its API tokens are flat (Ex. 59). Q4 guidance already assumes only OpenAI's contractual minimum.
5. **Agent-built software is a demand driver beyond AI-native customers.** Agent PRs are ~6x since March at ~2.3M a week (Ex. 65). More shipped code means more services to monitor. Enterprise AI itself mostly runs on Bedrock, Vertex and Azure, outside OpenRouter (~2% of global tokens; Ex. 4, 18, 20), and shows up in traditional-customer revenue.
6. **Next refresh:** the scenario model is refreshed when Q4 closes (first week of January), adding the consumer input for OpenAI and reading the core series.
