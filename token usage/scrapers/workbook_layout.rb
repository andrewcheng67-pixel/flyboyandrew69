# Where every tab lives (22-Dec-2026 clean-up, Peter's request: fewer tabs, key tabs first, data at the back).
#   MAIN  Token-Tracker_Dec-2026.xlsx            Contents, note exhibits and the analysis tabs in use, then the data that feeds them
#   RAW   Token-Tracker_Raw-Data_Dec-2026.xlsx   live sources that no main tab uses (still refreshed daily)
#   ARCHIVE  archive/..._full-76-tabs_...xlsx    the workbook before the clean-up, incl. all frozen tabs
# build_workbook.rb's tell() sends any command that names a RAW tab to the raw-data workbook, so loaders need no changes.
MAIN_XLSX = 'Token-Tracker_Dec-2026.xlsx'
RAW_XLSX  = 'Token-Tracker_Raw-Data_Dec-2026.xlsx'
ARCHIVE_XLSX = 'archive/Token-Tracker_Dec-2026_full-76-tabs_2026-12-22.xlsx'

# [tab, what it shows, source, note exhibits, how it is updated]
FRONT = [
  ['Note Exhibits', 'The 12 charts in the Q4 update note, with their data', 'All sources', '1-12', 'Linked; month-to-date cut-off date in F2'],
  ['Weekly Summary', 'Weekly tokens with what drove each peak; top 3 closed and top 3 open labs, the rest, requests, tokens per request, price', 'OpenRouter, State of AI 2026', '', 'Daily refresh'],
  ['Open vs Closed Drivers', 'Why open and closed diverge: requests vs. tokens per request, caching, tool calls, what is inside one request', 'OpenRouter', '', 'Daily refresh'],
  ['Coding Split', 'Claude Code and Codex separately; what else grew at OpenAI and Anthropic; other coding tools', 'OpenRouter, State of AI 2026', '', 'Daily refresh'],
  ['Price and Spend', 'Price, tokens and spend (Jevons test); dollars per 1,000 requests, open vs. closed; Jevons multiplier, Ramp and OpenRouter (columns N to BP)', 'OpenRouter State of AI 2026', '', 'To 23-Nov-2026 (annual report)'],
  ['Tokens vs Revenue', 'Do usage signals track reported revenue: Anthropic by quarter and by run-rate month, OpenAI by quarter', 'OpenRouter, Ramp, Similarweb, Sensor Tower, Anthropic S-1/A, press', '', 'Daily refresh; revenue when reported'],
  ['Model Launches', 'Launches per month vs. token growth, how fast models hit peak usage, who the other closed-weight labs are', 'OpenRouter', '', 'Daily refresh'],
  ['Model Replacement', 'Each top lab\'s weekly tokens = 100%, split by its main models: how fast models age and are replaced; list price per model over time', 'OpenRouter', '', 'Daily refresh'],
  ['Heavy-Mid-Light Mix', 'How token usage splits between heavy, mid and light models: OpenAI + Anthropic (Robin\'s list) and open-weight models', 'OpenRouter', '', 'Daily refresh'],
  ['Weekly Total Token', 'Total weekly tokens, MoM growth, OpenAI + Anthropic share', 'OpenRouter', '', 'Daily refresh'],
  ['Weekly OpenAI vs Anthropic', 'Weekly tokens, OpenAI vs Anthropic', 'OpenRouter', '', 'Linked; weeks added on request'],
  ['Weekly Requests_Lab', 'Weekly requests by lab, with quarterly growth (AO3)', 'OpenRouter', '', 'Daily refresh'],
  ['Open Closed', 'Open- vs closed-weight models: tokens, requests, tokens per request, caching, tool calls (all models)', 'OpenRouter', '', 'Daily refresh'],
  ['Weekly Token_Coding Agents', 'Weekly tokens by coding agent; Claude Code and Codex shares', 'OpenRouter', '', 'Daily refresh'],
  ['Weekly Coding vs Agent PRs', 'Coding tokens vs pull requests by AI agents', 'OpenRouter, Amplifying', '', 'Linked; weeks added on request'],
  ['Share by use case', 'What tokens are used for: old categories 17-Jul to 5-Oct; regrouped use cases July to December (categories changed after 5-Oct) and coding vs. coding agents from row 57', 'OpenRouter (0.25% sample)', '', 'Rows 57+ follow the daily data; rows above are frozen'],
  ['Daily Input vs. Output', 'Token types and average request size (text models)', 'OpenRouter', '', 'Daily refresh'],
  ['Monthly Total Token_Lab', 'Monthly tokens by lab, and tokens vs lab revenue', 'OpenRouter, company reports', '', 'Monthly'],
  ['PR by Agent', 'GitHub pull requests by AI coding agent', 'Amplifying', '', 'Daily refresh']
].freeze
SUPPORT = [
  ['Open vs Closed', 'Open- vs closed-weight share of tokens, requests and spend on Vercel (cross-check on OpenRouter)', 'Vercel AI Gateway', '', 'Daily refresh'],
  ['Tokenomics', 'Business token use by model maker', 'Ramp', '', 'Daily refresh'],
  ['OpenAI', 'Engaged web visits: openai.com, chatgpt.com', 'Similarweb', '', 'Monthly, manual export'],
  ['Anthropic', 'Engaged web visits: claude.ai', 'Similarweb', '', 'Monthly, manual export']
].freeze
DATA = [
  ['Daily Total Token_Lab', 'Daily tokens by lab', 'OpenRouter', '', 'Daily refresh'],
  ['Weekly Total Token_Model', 'Weekly tokens by model, May-2023 to Aug-2026 (feeds 2023-24 weekly totals)', 'OpenRouter', '', 'Frozen'],
  ['Data_OR_Daily_Official', 'Official daily token totals', 'OpenRouter', '1', 'Daily refresh'],
  ['Data_OR_Lab_Weekly_Long', 'Weekly tokens by lab since Jan-2025', 'OpenRouter', '2, 3, 7, 10', 'Daily refresh'],
  ['Data_OR_OpenClosed_Long', 'Weekly open- vs closed-weight tokens since Jan-2025', 'OpenRouter', '', 'Daily refresh'],
  ['Data_OR_CodingApps_Weekly', 'Weekly tokens and requests by coding app', 'OpenRouter', '4', 'Daily refresh'],
  ['Data_OR_Weekly_Drivers', 'Weekly tokens by OpenAI and Claude model family, open models of closed labs, TypeSafe requests', 'OpenRouter', '', 'Daily refresh'],
  ['Data_OR_UseCase_v2', 'Use-case shares, new categories (since Dec-2026)', 'OpenRouter (0.25% sample)', '', 'Daily refresh'],
  ['Data_SoAI_Weekly', 'Spend, price per token, requests, agentic tokens', 'OpenRouter State of AI 2026', '', 'Annual report'],
  ['Data_SoAI_Monthly', 'Agentic share of tokens, spend and requests', 'OpenRouter State of AI 2026', '', 'Annual report'],
  ['Data_SoAI_Coding_Labs', 'Coding tokens and spend by lab', 'OpenRouter State of AI 2026', '', 'Annual report'],
  [%q(Data_Ramp_Weekly_Total), %q(Weekly tokens and spend of Ramp business customers, all models (Jevons multiplier)), %q(Ramp), %q(), %q(Daily refresh)],
  ['Data_Amplifying_AgentPRs', 'Weekly pull requests by AI agent', 'Amplifying', '4', 'Daily refresh'],
  ['Data_DDOG_Segments', 'Datadog AI-native segments: tokens per day and QoQ', 'OpenRouter', '11, 12', 'Daily refresh'],
  ['Data_Lab_Revenue', 'OpenAI and Anthropic revenue inputs', 'Company filings, press', '10', 'Manual'],
  ['Data_Anthropic_Daily', 'Anthropic daily tokens (OpenRouter) and price paid (Ramp)', 'OpenRouter, Ramp', '', 'Daily refresh'],
  ['Data_Similarweb', 'Web visits by AI site (licensed)', 'Similarweb', '10, 11', 'Monthly, manual export'],
  ['Data_SensorTower_Apps', 'AI app users, downloads, in-app revenue (licensed)', 'Sensor Tower', '11', 'Monthly, manual export'],
  ['Data_SensorTower_DAU', 'AI app daily users (licensed)', 'Sensor Tower', '11', 'Monthly, manual export'],
  ['Data_Note_Inputs', 'Cost per request, price drivers, model age, month-to-date lab tokens', 'OpenRouter, State of AI 2026', '3, 5, 6, 8, 9', 'With the daily refresh']
].freeze
ADMIN = [
  ['Data Status', 'Latest data date for every source', '', '', 'Daily refresh'],
  ['Change Log', 'Every change made to the workbook', '', '', 'Daily refresh']
].freeze
MAIN_TABS = (['Contents'] + (FRONT + SUPPORT + DATA + ADMIN).map(&:first)).freeze

RAW = [
  ['Daily Token Usage_Lab', 'Vercel: daily share of tokens by lab'], ['Daily Requests_Lab', 'Vercel: daily share of requests by lab'],
  ['Daily Spend_Lab', 'Vercel: daily share of spend by lab'], ['npm downloads', 'npm: weekly downloads of coding agents'],
  ['Data_OR_Author_Weekly', 'OpenRouter: weekly tokens by lab (chart version)'], ['Data_OR_OpenClosed_Weekly', 'OpenRouter: weekly open vs closed (chart version)'],
  ['Data_OR_Routing_v2', 'OpenRouter: direct vs third-party hosting'], ['Data_OR_ContextLen_Weekly', 'OpenRouter: tokens by request size'],
  ['Data_OR_Hosting_Mix', 'OpenRouter: who hosts Chinese-lab models'], ['Data_OR_Hyperscalers', 'OpenRouter: Bedrock, Vertex, Azure'],
  ['Data_DDOG_Segments_Weekly', 'OpenRouter: Datadog segments by week'], ['Data_AWS_SSO', 'Similarweb: AWS sign-in traffic (Datadog signal)'],
  ['Data_Users_Intensity', 'Users vs usage per user'], ['Data_TokensPerDay', 'tokensperday.com: global token estimates'],
  ['Data_Ramp_TokenTypes', 'Ramp: token types'], ['Data_Ramp_TokenPrices', 'Ramp: price per token'], ['Data_Ramp_Discounts', 'Ramp: discounts'],
  ['Data_Ramp_SpendPerEmployee', 'Ramp: AI spend per employee'], ['Data_Ramp_Adoption', 'Ramp: AI adoption by vendor'],
  ['Data_Gartner_IDC', 'Gartner and IDC forecasts (licensed)']
].freeze
RAW_TABS = RAW.map(&:first).freeze
ARCHIVED = ['Linear Data', 'TokensPerDay', 'AI Index', 'AI Index Spend', 'Model serving share', 'Sheet1', 'AI Spend by sector', 'Lab share in closed',
            'Lab share in open', 'Daily Token_Routing', 'Weekly Tokens_Coding Category', 'Weekly Request_Context Length', 'Monthly Request_Context Length',
            'Latest Model', 'Share of requests', 'Share of users', 'External Link Register',
            'Similarweb', 'Ramp', 'Vercel', 'OpenRouter', 'Amplifying', 'HuggingFace'].freeze
