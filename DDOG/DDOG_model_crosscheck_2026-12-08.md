# DDOG model vs. OpenRouter token signals (8-Dec-2026)

**Internal: contains Bernstein model estimates.** Don't upload this file to the public GitHub folder.

- **Model:** `Datadog - Post Q3 2026_vMASTER Test.xlsx`, AI Cohort tab, rows 9–47, read from the copy last saved in Downloads.
- **Token data:** `clean/ddog_segments_quarterly.csv` (OpenRouter official daily dataset, average tokens per day, data through 7-Dec).

## How the model is built (AI Cohort tab, $K)
| Segment | Q3-26A | Q4-26E | Q1-27E | Q2-27E | Driver |
|---|---|---|---|---|---|
| OpenAI (row 9) | 48.2M | 43.1M (−11%) | 49.6M (+15%) | 57.0M (+15%) | contract minimum (row 17) + "QoQ growth before discount" (row 21: 50% / 20% / 20%) less 25% discount |
| Anthropic (row 32) | 35.6M | 33.5M (−6%) | 48.6M (+45%) | 55.8M (+15%) | "QoQ growth before discount" (row 36: 15% / 60% / 20%) less 25% discount |
| Other AI-native (row 43) | 111.8M | 120.8M (+8%) | 138.9M (+15%) | 152.8M (+10%) | hard-coded QoQ % (row 47) |
| Total AI-native (row 5 → Revenue Build row 22) | 195.7M | 197.4M (+1%) | 237.1M (+20%) | 265.7M (+12%) | |

The three model segments map to our token segments: OpenAI → OpenAI, Anthropic → Anthropic, Other AI-native → rest excluding Chinese labs, unattributed and stealth models.

## Method used to translate tokens into revenue
1. **One-quarter lag** (per the Nov note): Q3 tokens drive Q4 revenue, Q4 tokens drive Q1-27. For Q2-27 we use the carry-over if December's daily run-rate holds through Q1.
2. **Net out OpenRouter's own share gain:** OpenRouter's share of Ramp businesses buying model-serving services (the token workbook's Model serving share tab) grew +4.2% in Q1-26, +10.1% in Q2 and +7.5% in Q3. Q4 is assumed at +5%, because the Ramp data stops in Sep.
3. **Conversion:** in normal quarters, the model's own segment revenue grew about **0.65×** the share-adjusted token growth of the quarter before: Anthropic Q2-26 0.66, Anthropic Q3-26 0.64, Other Q3-26 0.69. That is close to Peter's 25% discount on the increment.
   - Other Q1-26 (0.05) and Q2-26 (5.8) don't fit at all. They were deal-driven quarters (row 42 notes: "2 large deals", "rationalization/early renewal").
   - So treat 0.65 as a rough guide based on three quarters, not a fitted elasticity.

## Result
| Segment | Quarter | Tokens, share-adjusted, prior quarter | × 0.65 | Model |
|---|---|---|---|---|
| OpenAI | Q4-26E | +305% (Q3) | n/m | −11% (contract minimum) |
| | Q1-27E | +44% (Q4 to date) | +28% | +15% |
| | Q2-27E | −1% (Dec run-rate held) | −1% | +15% |
| Anthropic | Q4-26E | +7% (Q3) | +4% | −6% (+15% before discount) |
| | Q1-27E | +135% (Q4 to date) | +88% | +45% (+60% before discount) |
| | Q2-27E | +20% | +13% | +15% |
| Other AI-native | Q4-26E | +88% (Q3) | +58% | +8% |
| | Q1-27E | +82% (Q4 to date) | +54% | +15% |
| | Q2-27E | +16% | +11% | +10% |

**Sensitivity (Q4-26E, per +10 pts of QoQ growth):** Other $11.2M, OpenAI $4.8M, Anthropic $3.6M. Q4-26E total revenue is $1,255.9M, so each 10 pts on Other is about 0.9%.

## Read-across
- **OpenAI:** tokens don't drive Q4 (the guidance assumes only the contract minimum). Q1-27's +15% is supported: tokens +44% share-adjusted. **Q2-27 onward is the risk.** OpenAI tokens have been flat at ~2.1–2.3T a day since October, which implies roughly 0% growth into Q1-27. The model's +15% a quarter from Q2-27 needs a new launch, like gpt-5.6 luna in Q3.
- **Anthropic:**
  - **Q1-27 looks conservative.** Tokens rose from 0.66T a day in Sep to 2.55T in Dec (+135% share-adjusted for Q4), against 60% before discount in the model.
  - **Q4 −6%:** this comes from applying the 25% discount to all overage accumulated since Q1 (Q2 + Q3 + Q4 increments, about $30M × 25% = $7.5M). That's right if a Q4 renewal is assumed; without it, Q4 would be about +11%.
  - Q2-27's +20% before discount is in line with the carry-over.
- **Other AI-native: the biggest gap.** Tokens for non-Chinese labs, excluding the largest two, grew +103% in Q3 and +92% in Q4 to date, against +8% and +15% in the model. Reasons it may not translate, which are Peter's calls:
  - the row 42 note on "rationalization / early renewal" in Q4
  - some of these customers use Datadog only for GPU monitoring
  - the mix is mostly open-weight models (NVIDIA, Typesafe, Meta) served by third-party hosts
  - the Nov note found the token-to-revenue ratio had been set too high

  Even at a fraction of the 0.65 conversion, the signal points to upside in Q1-27.
- **Excluding Chinese labs:** about half of Chinese-model tokens on OpenRouter are served by non-Chinese hosts (DeepInfra, Together, Fireworks, CoreWeave). If those hosts are Datadog customers, the Other segment's token base is larger than the ex-China cut shows.

## Caveats
- **OpenRouter coverage:** OpenRouter is developer and indie traffic, and it misses first-party enterprise and consumer usage. For OpenAI, the Oct note adds a consumer web/app signal; our Similarweb data shows ChatGPT web visits flat at ~180–200M a day since mid-2025.
- **Q4 is quarter-to-date** (68 days), and December holidays historically weaken token use.
- **The conversion is based on the model's own revenue estimates, not reported segment revenue.** Datadog doesn't disclose these segments.

## Dollar scenarios: AI-native revenue, $M (added 8-Dec)
Each segment grows from Q3-26A at k × (share-adjusted token growth from the prior quarter). OpenAI Q4 is held at the model's contract-minimum $43.1M.

| | Q4-26E | Q1-27E | Q2-27E |
|---|---|---|---|
| Model | 197.4 | 237.1 | 265.7 |
| Conservative, k = 0.3 | 220.9 (+23.5) | 276.1 (+39.0) | 287.5 (+21.8) |
| Base, k = 0.65 (fits Anthropic Q2/Q3-26 and Other Q3-26) | 256.2 (+58.8) | 395.0 (+157.9) | 431.7 (+166.0) |

By segment, the conservative case vs the model:
- **OpenAI:** 43.1 / 48.8 / 48.7 vs 43.1 / 49.6 / 57.0. It runs short from Q2-27 because tokens have been flat since October.
- **Anthropic:** 36.4 / 51.1 / 54.2 vs 33.5 / 48.6 / 55.8.
- **Other:** 141.4 / 176.2 / 184.6 vs 120.8 / 138.9 / 152.8.

**Context:** the Nov note found the token approach overshot Q3 by ~$34M, ~$20M of it timing and ~$14M ratio. The conservative case is the defensible one to bring to Peter; the base case shows the size of the upside if conversion holds at the Q2/Q3 rate.

## Run through the model's own mechanics (added 8-Dec, scenario copy)
`analysis/Datadog - Post Q3 2026 - token signal scenario.xlsx` adds a **Token signal** tab. Its switch (C5) feeds the token-implied growth into AI Cohort rows 21, 36 and 47; switch = 0 reproduces the original model exactly.

| $M, switch on | Q4-26E | Q1-27E | Q2-27E |
|---|---|---|---|
| Model as is | 197.4 | 237.1 | 265.7 |
| Conversion 0.3: OpenAI / Anthropic / Other | 43.1 / 30.2 / 141.5 | 48.8 / 42.4 / 176.5 | 48.6 / 45.0 / 185.1 |
| Conversion 0.3: total AI-native | **214.9** (+17.5) | **267.7** (+30.6) | **278.7** (+13.0) |
| Conversion 0.65: total AI-native | 250.4 | 384.1 | 419.8 |

**Corrections to the standalone view above:**
- **Anthropic** sits **below** the model at the 0.3 conversion once the model's discount mechanics apply. Its 60% before-discount input for Q1-27 is above the token-implied 54%. Anthropic only shows upside at conversions above ~0.35. The whole gap at 0.3 comes from Other AI-native.
- **Total Datadog revenue does not change with the switch.** Total revenue comes from the ARR build, and the AI Cohort only splits it into AI and ex-AI. A higher AI-native line implies either a higher total (if Peter raises the ARR drivers) or a lower ex-AI line.

## Update 9-Dec: new evidence (OpenRouter State of AI 2026; Bedrock / hyperscaler cut)
Model figures above are unchanged; they use OpenRouter data through 7-Dec.

**1. The conversion question now has independent evidence.** OpenRouter's State of AI 2026 report gives paid spend alongside paid tokens:

| Quarter | Paid spend QoQ | Paid tokens QoQ | Spend ÷ token growth |
|---|---|---|---|
| Q2-26 | +104% | +134% | 0.77x |
| Q3-26 | +59% | +209% | 0.28x |
| Q4-26 QTD | +40% | +163% | 0.25x |

- The blended price per 1M paid tokens fell ~80–84% in 2026.
- If Datadog's AI-native revenue follows what customers spend (and the infrastructure behind it) rather than raw tokens, the recent relationship is ~0.25–0.3x. That backs the 0.3 conversion used in the base scenario and argues against the 0.65 upper bound.

**2. Agents dominate usage.**
- Agentic API keys sent 79% of OpenRouter tokens in Nov-26, up from 19% in Dec-25: 77% of Anthropic's and 61% of OpenAI's.
- Agentic requests average ~86K tokens vs ~3.5K for human keys.
- These are long-running, tool-heavy workloads, a qualitative positive for Datadog's AI observability attach.

**3. Tokens understate premium labs' economics.**
- In coding (4 weeks to 23-Nov), Anthropic had 34% of spend on 4% of tokens; DeepSeek had 36% of tokens and 10% of spend.
- Open-weight models are ~75% of tokens but ~30% of spend.
- So for the Anthropic segment, token growth may understate the spend (and infrastructure) behind it.

**4. Enterprise channel: Bedrock and the hyperscalers** (provider pages, complete weeks 7-Sep to 30-Nov).
- Amazon Bedrock served 1.4% → 2.5% of OpenRouter tokens.
- AWS (Bedrock + Claude Platform on AWS) served ~51% of Claude-model tokens on OpenRouter in the week of 30-Nov; Anthropic's own API ~31%, Vertex ~15%, Azure ~3%.
- Open-weight models rose to 24% of Bedrock's OpenRouter traffic in that week (mainly Amazon ergo-1.0), consistent with team colour on self-hosted models on Bedrock.
- Bring-your-own-key traffic is ~26% of Claude prompt tokens and ~20% of OpenAI's (Nov). OpenRouter does not disclose which cloud a key belongs to, so Bedrock-keyed traffic cannot be isolated.
- **Implication for the model:**
  - Enterprise AI largely runs on Bedrock / Vertex / Azure directly, outside OpenRouter (~2% of global tokens).
  - Where the cloud runs inference, Datadog's revenue comes from monitoring the enterprise's own applications, i.e. the traditional cohort, not the AI-native cohort.
  - The OpenRouter → AI-native link should hold for labs and AI startups, but OpenRouter will under-read enterprise AI as adoption ramps.
  - Track the hyperscaler share (dashboard "Hyperscalers on OpenRouter", workbook Data_OR_Hyperscalers) and the AWS SSO metric for the traditional side.
- **Added question for Peter:** should enterprise AI on Bedrock / Vertex be modeled within the traditional cohort, with OpenRouter used only for AI-native?

**Update 9-Dec (later): Bedrock share history extended to mid-Dec-2025.** Peter flagged Bedrock's share of OpenRouter tokens as the key series.
- **Source:** the senior associate's Codex scrape of the same provider pages, which matches ours exactly where they overlap.
- **Share of OpenRouter's official weekly tokens:** 3.5% (week of 15-Dec-25), a 12.0% peak (13-Apr-26), a 0.9% low (21-Sep-26), then 2.5% (30-Nov-26).
- **Volume:** Bedrock's own tokens grew ~29x over the same period (0.21T to 6.0T a week).
- **Why the share fell:** the mid-2026 decline is dilution from the surge in cheap open-weight models (DeepSeek, Tencent and others), not Bedrock weakness. Read the share alongside the volume.
- **Where:** dashboard "Hyperscalers on OpenRouter"; workbook Data_OR_Hyperscalers.
