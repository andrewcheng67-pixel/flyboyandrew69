# OpenAI vs. Anthropic revenue: making the figures comparable

Working file for the token-vs-revenue exhibits (Exhibits 2/3 in the token note; the DDOG read-across). Numbers are in `lab_revenue_harmonized.csv` and `anthropic_quarterly_revenue_sec.csv`; the raw reported figures and links are in `lab_revenue_first_pass.csv`. Not yet loaded into the model.

## Checked against SEC EDGAR (3-Dec-2026)
Source: Anthropic, PBC S-1/A Amendment No. 3, filed 2026-11-17 (CIK 0002130357, accession 0001628280-26-074338). Amendments 1 and 2 were filed 2026-11-02 and 2026-11-10.

| Item | What the filing says | Status vs. earlier draft |
|---|---|---|
| Run-rate at 31-Oct-26 | "approximately $81 billion as of October 31, 2026, up $10 billion from September 30, 2026" | Confirmed ($81B; Sep-30 = $71B) |
| Run-rate definition | Trailing 28-day consumption fees × 13 + monthly subscription fees × 12 | Confirmed |
| Gross vs. net | On CSP marketplace sales Anthropic "is the principal and recognizes revenue on a gross basis" | Confirmed |
| Marketplace share of revenue | ~11% (2023), 32% (2024), 47% (2025), **44% (9M to Sep-26)** | **Corrected:** 44%, not the 48% (H1-only) in news summaries |
| Channel-partner fee rate | **Not disclosed.** Fees sit inside "sales, marketing, and partnerships" (17% of revenue for 9M-26, including marketing) | The ~16% rate comes only from a Reuters report on the confidential draft; still unverified |
| Quarterly GAAP revenue | Q1'25 $376M · Q2'25 $787M · Q3'25 $1,382M · Q4'25 $2,040M · Q1'26 $4,731M · Q2'26 $11,555M · **Q3'26 $16,956M** | New, and more reliable than run-rates |

**OpenAI** has no SEC filings (it is still private), so its figures can only be checked against the FT/Bloomberg/CNBC originals.

## The four mismatches and how each is handled

| Mismatch | Treatment |
|---|---|
| **1. Gross vs. net.** Anthropic books CSP marketplace sales gross; OpenAI books only its share of Azure sales. | Restate Anthropic run-rate to "net of channel fees": × (1 − 44% marketplace share × 16% fee) = **× 0.930**. OpenAI kept as reported. OpenAI isn't grossed up, because it isn't the principal on Azure resale. |
| **2. Run-rate definition.** Anthropic uses 28 days × 13; OpenAI "annualized revenue" (likely the latest month × 12). | Treated as equivalent; no adjustment. |
| **3. Different as-of dates.** | Restated to quarter-ends. Missing points use geometric interpolation (constant monthly growth) between the two nearest reported figures; never across a change in basis. |
| **4. Basis break in OpenAI's series.** The mid-Aug "$40B+" and the model's Jun-26 $40B appear to include Azure resale revenue that stopped around April. | Excluded. Jun-30 implied as $50B / 1.77 (OpenAI's reported +77% Q3 run-rate growth) = **$28.2B**. |

## Results

**Cross-lab comparison (run-rate, net of channel fees, $B annualized)**

| Quarter-end | Anthropic | QoQ | OpenAI | QoQ | Anthropic ÷ OpenAI |
|---|---|---|---|---|---|
| Mar-26 | 17.6 | — | 25.0 | — | 0.7x |
| Jun-26 | 54.2 (interpolated) | +208% | 28.2 (implied) | +13% | 1.9x |
| Sep-26 | 66.0 | +22% | 50.0 | +77% | 1.3x |
| Latest | 75.3 (Oct-31) | +14% in one month | 70 (Dec target) | +40% if met | — |

**Anthropic token-vs-revenue exhibit (Exhibit 2): use the SEC quarterly revenue, not run-rates**

| | Q1'26 | Q2'26 | Q3'26 |
|---|---|---|---|
| Revenue QoQ (GAAP, EDGAR) | +132% | +144% | +47% |

The run-rate path overstates Q2 and understates Q3: interpolated quarter-end run-rates give +208% and +22%, because run-rates are point-in-time and Anthropic's ramp was steep within Q2. Recognized revenue is the cleaner series wherever it exists.

## Recommendations
- **Exhibit 2 (Anthropic):** quarterly GAAP revenue from the S-1 (verified).
- **Exhibit 3 (OpenAI):** net run-rate at quarter-ends; replace the model's Jun-26 $40B with $28.2B. Flag that it rests on press reports.
- **Comparing the two labs directly:** use the net-of-channel run-rate table above, and label the 16% fee rate as an estimate.

## Still unverified
1. The 16% CSP fee rate. It is not in the filing, but changing it barely moves the answer: at 10% the factor is 0.956, at 20% it is 0.912.
2. OpenAI's +77% Q3 run-rate growth and +107% enterprise growth: FT/Bloomberg originals.
3. The Mar-26 figures carried over from the November model ($25B OpenAI, $18.9B Anthropic).
