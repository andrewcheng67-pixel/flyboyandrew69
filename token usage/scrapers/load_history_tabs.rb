# Loads the longer history and the Datadog segment tables into Token-Tracker_Dec-2026.xlsx.
#  Every run (daily, from run_all.rb --build): rebuilds the data tabs
#    Data_DDOG_Segments          quarterly tokens/day and QoQ for OpenAI / Anthropic / rest ex-China / Chinese labs
#    Data_DDOG_Segments_Weekly   weekly tokens and % vs the same week 13 weeks earlier, by segment
#    Data_OR_Hosting_Mix         share of Chinese-lab model tokens served by non-Chinese hosts (monthly)
#    Data_OR_Lab_Weekly_Long     weekly tokens by lab since Jan-2025 (52-week author chart + scaled official dataset)
#    Data_OR_OpenClosed_Long     weekly open- vs closed-weight tokens since Jan-2025
#  With --rewrite-history (one-off, 8-Dec-2026): rewrites the date rows of 'Daily Input vs. Output' and 'Open Closed'
#    as one contiguous daily grid from 17-May-2026: senior associate's Codex per-model scrape (endpoint dates, which
#    match OpenRouter's official totals; the old rows were one day early), Internet Archive captures for 3-4 Sep and
#    6-Oct..2-Nov, our own collection from 3-Nov. Re-applies the formula columns, widens the monthly summary
#    (Open Closed AL12:AM20) and logs chart extensions for extend_charts.rb.
require_relative 'build_workbook'

REWRITE = ARGV.include?('--rewrite-history')
osa(<<~AS, 'open_hist')
  tell application "Microsoft Excel"
    set display alerts to false
    try
      set wb to workbook "#{WB}"
    on error
      open (POSIX file "#{OUT_XLSX}")
    end try
    set calculation to calculation manual
  end tell
AS

def set_col_formula(sheet, col, r0, r1, f)
  osa(tell("set formula of range #{q("#{col}#{r0}:#{col}#{r1}")} of worksheet #{q(sheet)} of wb to #{q(f)}"), "hf_#{sheet}_#{col}")
end

def copy_fmt(sheet, src, rng, last_col)
  osa(tell("set ws to worksheet #{q(sheet)} of wb\ncopy range range #{q("A#{src}:#{last_col}#{src}")} of ws\npaste special range #{q(rng)} of ws what paste formats"), "hfmt_#{sheet}")
rescue => e
  warn "format copy skipped for #{sheet}: #{e.message[0, 80]}"
end

charts = []
changes = []

if REWRITE
  hist = TU.read_csv('or_daily_totals_sra') + TU.read_csv('or_daily_totals').select { |r| r['date'] >= '2026-11-03' && Date.parse(r['date']) < TU::TODAY }
  by = hist.group_by { |r| [r['date'], r['segment']] }
  dates = hist.map { |r| r['date'] }.uniq.sort
  span = (Date.parse(dates.first)..Date.parse(dates.last)).map(&:iso8601)
  missing = span - dates
  abort "history not contiguous, missing: #{missing.first(10).join(', ')}" unless missing.empty?
  n = dates.size

  # ---- Daily Input vs. Output (text models; tokens in billions, requests/tool calls in millions), rows 4.. ----
  sh = 'Daily Input vs. Output'
  old_last = sheet_info(sh, 'A', 4, 400)
  r0 = 4; r1 = r0 + n - 1
  m = dates.map do |d|
    x = by[[d, 'text_models']].first
    [d, x['input_tokens'].to_f / 1e9, x['output_visible_tokens'].to_f / 1e9, x['reasoning_tokens'].to_f / 1e9,
     x['cached_input_tokens'].to_f / 1e9, x['total_tokens'].to_f / 1e9, x['requests'].to_f / 1e6, x['tool_calls'].to_f / 1e6]
  end
  write_block(sh, r0, 'A', m)
  dt_row = 4 + (Date.parse(dates.first) - Date.new(2025, 12, 22)).to_i # Daily Total Token_Lab row for the first date
  { 'J' => '=+B4/$F4', 'K' => '=+C4/$F4', 'L' => '=+D4/$F4', 'M' => '=+E4/B4', 'N' => "=+F4*(10^9)/'Daily Total Token_Lab'!CA#{dt_row}",
    'P' => '=+B4/$G4', 'Q' => '=+C4/$G4', 'R' => '=+D4/$G4', 'S' => '=+F4/$G4', 'T' => '=+H4/G4', 'U' => '=+(B4-E4)/G4', 'V' => '=+E4/G4' }
    .each { |c, f| set_col_formula(sh, c, r0, r1, f) }
  { 'Y' => '=AVERAGE(B4:B10)', 'Z' => '=AVERAGE(C4:C10)', 'AA' => '=AVERAGE(D4:D10)', 'AB' => '=AVERAGE(F4:F10)' }.each { |c, f| set_col_formula(sh, c, r0 + 6, r1, f) }
  osa(tell("set value of range #{q("Y#{r0}:AB#{r0 + 5}")} of worksheet #{q(sh)} of wb to \"\""), 'hclear_dio')
  copy_fmt(sh, old_last, "A#{r0}:AB#{r1}", 'AB')
  [old_last, 90, 91].uniq.each { |o| charts << [sh, o, r1] }
  changes << [sh, "A#{r0}:AB#{r1}", 'Gap 3-Sep..2-Nov-2026; old rows (16-May..2-Sep) dated one day early (website chart date)',
              "Rewrote as one contiguous daily grid #{dates.first}..#{dates.last}: senior associate's Codex per-model scrape (17-May..5-Oct, endpoint dates = OpenRouter official dates), Internet Archive captures of the same endpoint (3-4 Sep, 6-Oct..2-Nov; 83-95% of official tokens), our collection from 3-Nov. Formula columns J:V, N and 7-day averages Y:AB re-applied; charts extended.",
              'Dates shift one day later vs the old tab; Sep-Oct now filled. Ratios (cached share, tool calls/request) continuous.']

  # ---- Open Closed (closed B:H, open J:P; raw units), rows 5.. ----
  sh = 'Open Closed'
  old_last = sheet_info(sh, 'A', 5, 600)
  r0 = 5; r1 = r0 + n - 1
  seg = ->(d, s) { x = by[[d, s]].first; [x['input_tokens'], x['output_visible_tokens'], x['reasoning_tokens'], x['cached_input_tokens'], x['total_tokens'], x['requests'], x['tool_calls']].map(&:to_f) }
  write_block(sh, r0, 'A', dates.map { |d| [d] + seg.(d, 'closed_weight') + [nil] + seg.(d, 'open_weight') })
  { 'R' => '=+F5/(F5+N5)', 'S' => '=+N5/(F5+N5)', 'T' => '=G5/(G5+O5)', 'U' => '=+O5/(O5+G5)',
    'W' => '=+B5/$F5', 'X' => '=+C5/$F5', 'Y' => '=+D5/$F5', 'Z' => '=+E5/B5', 'AA' => '=+F5/G5', 'AB' => '=+H5/G5',
    'AD' => '=+J5/$N5', 'AE' => '=+K5/$N5', 'AF' => '=+L5/$N5', 'AG' => '=+M5/J5', 'AH' => '=+N5/O5', 'AI' => '=+P5/O5' }
    .each { |c, f| set_col_formula(sh, c, r0, r1, f) }
  copy_fmt(sh, old_last, "A#{r0}:AI#{r1}", 'AI')
  extend_refs(sh, 'AK12:AQ20', 146, r1) # monthly summary SUMPRODUCT ranges ($A$5:$A$146 -> new last row)
  [old_last, 114].uniq.each { |o| charts << [sh, o, r1] }
  changes << [sh, "A#{r0}:AI#{r1}", 'Sep-3..Nov-2 had totals only (or nothing); old rows dated one day early',
              "Rewrote #{dates.first}..#{dates.last} with full open/closed components from the same sources as 'Daily Input vs. Output'. Ratio columns R:AI re-applied for every row; monthly summary AL12:AM20 now sums through row #{r1}; charts extended.",
              'Open/closed split, tokens per request and tool calls/request now continuous from mid-May.']
end

# ---------- data tabs (rebuilt every run) ----------
sq = TU.read_csv('ddog_segments_quarterly')
unless sq.empty?
  add_data_tab('Data_DDOG_Segments', ['Quarter', 'Days of data', 'Segment', 'Tokens per day', 'QoQ % (tokens per day)', 'gpt-oss share of OpenAI tokens %'],
               sq.map { |r| [r['quarter'], r['days'].to_i, r['segment'], r['tokens_per_day'].to_f, r['qoq_pct'].to_s == '' ? nil : r['qoq_pct'].to_f, r['openai_open_weight_share'].to_s == '' ? nil : r['openai_open_weight_share'].to_f] },
               "Datadog AI-native segments on OpenRouter (official daily dataset, top-50 models/day by author). Rest ex-China excludes Chinese labs, the unattributed 'other' bucket and anonymous stealth models. Tokens per day so a partial quarter compares fairly. Source: scrapers/ddog_segments.rb; see FINDINGS.md.")
  sw = TU.read_csv('ddog_segments_weekly')
  segs = sw.map { |r| r['segment'] }.uniq
  wk = sw.group_by { |r| r['week_start'] }
  add_data_tab('Data_DDOG_Segments_Weekly', ['Week starting'] + segs.map { |s| "#{s} tokens" } + segs.map { |s| "#{s} % vs same week -13" },
               wk.keys.sort.map { |w| x = wk[w].map { |r| [r['segment'], r] }.to_h; [w] + segs.map { |s| x[s] && x[s]['tokens'].to_f } + segs.map { |s| x[s] && x[s]['vs_q_pct'].to_s != '' ? x[s]['vs_q_pct'].to_f : nil } },
               'Weekly OpenRouter tokens by Datadog segment and growth vs the same week 13 weeks earlier (the DDOG note method). Complete Mon-Sun weeks.')
  hm = TU.read_csv('ddog_hosting_mix_monthly')
  add_data_tab('Data_OR_Hosting_Mix', ['Month', 'All tokens (provider pages)', 'Chinese-lab model tokens', '% of Chinese-lab model tokens served outside China', '% of all tokens on non-Chinese hosts'],
               hm.map { |r| [r['month'], r['all_tokens'].to_f, r['chinese_model_tokens'].to_f, r['pct_chinese_models_served_outside_china'].to_f, r['pct_all_tokens_on_non_chinese_hosts'].to_f] },
               'Who serves the tokens (OpenRouter provider pages, from Sep-2026). Non-Chinese inference hosts (DeepInfra, Together, Fireworks, CoreWeave...) are plausible Datadog customers even when the model is Chinese.')
  lw = TU.read_csv('lab_weekly_spliced')
  tot = lw.select { |r| r['author'] != 'TOTAL' }.group_by { |r| r['author'] }.map { |a, rs| [a, rs.sum { |r| r['tokens'].to_f }] }.sort_by { |_, v| -v }.first(20).map(&:first)
  tot |= %w[anthropic openai google x-ai meta-llama mistralai amazon nvidia] # Western labs are always needed (Note Exhibits, Exhibit 3)
  lwk = lw.group_by { |r| r['week_start'] }
  add_data_tab('Data_OR_Lab_Weekly_Long', ['Week starting', 'Source', 'Total'] + tot,
               lwk.keys.sort.map { |w| x = lwk[w].map { |r| [r['author'], r] }.to_h; [w, x['TOTAL'] && x['TOTAL']['source'], x['TOTAL'] && x['TOTAL']['tokens'].to_f] + tot.map { |a| x[a] && x[a]['tokens'].to_f } },
               "Weekly OpenRouter tokens by lab (top 20 labs) since Jan-2025. From 8-Dec-2025: OpenRouter's author-share chart; earlier: official daily dataset scaled per lab to the chart over 8 overlapping weeks (OpenAI x1.14, Anthropic x1.02).")
  oc = TU.read_csv('open_closed_weekly_spliced')
  add_data_tab('Data_OR_OpenClosed_Long', ['Week starting', 'Open-weight tokens', 'Closed-weight tokens', 'Open-weight share %', 'Source'],
               oc.map { |r| o = r['open'].to_f; c = r['closed'].to_f; [r['week_start'], o, c, (o + c) > 0 ? (o / (o + c) * 100).round(2) : nil, r['source']] },
               "Weekly OpenRouter open- vs closed-weight tokens since Jan-2025. From 8-Dec-2025 OpenRouter's open-closed chart; earlier the official daily dataset classified by model (within ~2 pts of the chart where they overlap).")
  { 'Data_DDOG_Segments' => 'D4:D200', 'Data_DDOG_Segments_Weekly' => 'B4:E200', 'Data_OR_Hosting_Mix' => 'B4:C50', 'Data_OR_Lab_Weekly_Long' => 'C4:W200', 'Data_OR_OpenClosed_Long' => 'B4:C200' }.each do |t, rng|
    osa(tell("set number format of range #{q(rng)} of worksheet #{q(t)} of wb to \"#,##0\""), "nf_#{t}") rescue nil
  end
  changes << ['Data_DDOG_Segments (+ _Weekly, Data_OR_Hosting_Mix, Data_OR_Lab_Weekly_Long, Data_OR_OpenClosed_Long)', 'new tabs', 'New analysis (8-Dec review comments)',
              'Datadog AI-native segment tables (OpenAI / Anthropic / rest ex-China), serving-company mix, and the long weekly lab and open/closed history. Rebuilt every refresh by scrapers/load_history_tabs.rb.', 'None on existing tabs.'] if REWRITE
end

# ---------- OpenRouter State of AI 2026 (annual report; scrapers/or_state_of_ai.rb) ----------
sw = TU.read_csv('or_soai_weekly')
unless sw.empty?
  hdr = sw.first.keys
  numv = ->(v) { v.to_s == '' ? nil : v.to_f }
  add_data_tab('Data_SoAI_Weekly', hdr, sw.map { |r| [r['week_start']] + hdr[1..].map { |k| numv.(r[k]) } },
               "OpenRouter State of AI 2026 (openrouter.ai/state-of-ai/2026), weekly: tokens and requests (all models); open-weight share of tokens and spend; agentic / mixed / human tokens and cached share of prompt tokens; 2026 paid tokens / spend / price-per-token index (week of 5-Jan = 1); blended $ per 1M paid tokens. Paid series exclude free models, BYOK, resellers, internal accounts and stealth models.")
  mo = TU.read_csv('or_soai_monthly')
  add_data_tab('Data_SoAI_Monthly', %w[month metric series value], mo.map { |r| [r['month'], r['metric'], r['series'], numv.(r['value'])] },
               'OpenRouter State of AI 2026, monthly: agentic share of tokens / spend / keys / generations; agentic share of tokens by lab; prompt tokens per request by key type.')
  co = TU.read_csv('or_soai_coding_labs')
  add_data_tab('Data_SoAI_Coding_Labs', %w[week_start metric lab share], co.map { |r| [r['week_start'], r['metric'], r['lab'], numv.(r['share'])] },
               'OpenRouter State of AI 2026: share of programming tokens and of programming spend by lab (4-week rolling average, ten largest labs).')
  osa(tell("set number format of range \"B4:C200\" of worksheet \"Data_SoAI_Weekly\" of wb to \"#,##0\""), 'nf_soai') rescue nil
end

# ---------- Hyperscalers on OpenRouter: Bedrock / AWS / Vertex / Azure, Anthropic serving split, BYOK (or_hyperscalers.rb) ----------
hy = TU.read_csv('or_hyperscaler_weekly')
unless hy.empty?
  asv = TU.read_csv('or_anthropic_serving_weekly').group_by { |r| r['week_start'] }
  provs = ['Anthropic (own API)', 'Claude Platform on AWS', 'Amazon Bedrock', 'Google Vertex', 'Azure', 'Other']
  byk = TU.read_csv('or_byok_weekly').group_by { |r| r['week_start'] }
  labs = %w[anthropic openai google all]
  pct = ->(a, b) { b.to_f > 0 ? (a.to_f / b.to_f * 100).round(2) : nil }
  hy = hy.drop_while { |r| r['bedrock'].to_s == '' } # first week with Bedrock coverage (mid-Dec-2025)
  header = ['Week starting', 'OpenRouter official tokens', 'Amazon Bedrock tokens', 'Claude Platform on AWS tokens', 'Google Vertex tokens', 'Azure tokens',
            'Bedrock % of all', 'AWS (Bedrock + Claude on AWS) % of all', 'Vertex % of all', 'Azure % of all',
            'Bedrock: Anthropic', 'Bedrock: OpenAI', 'Bedrock: open-weight', 'Bedrock: Amazon closed', 'Bedrock: other'] +
           provs.map { |p| "Anthropic tokens served by #{p} %" } + labs.map { |l| "BYOK % of prompt tokens: #{l}" } + ['Source']
  numv = ->(v) { v.to_s == '' ? nil : v.to_f }
  rows = hy.map do |r|
    t = r['official_total']
    aws = r['claude_on_aws'].to_s == '' ? nil : r['bedrock'].to_f + r['claude_on_aws'].to_f
    [r['week_start'], t.to_f, numv.(r['bedrock']), numv.(r['claude_on_aws']), numv.(r['vertex']), numv.(r['azure']),
     r['bedrock'].to_s == '' ? nil : pct.(r['bedrock'], t), aws && pct.(aws, t), r['vertex'].to_s == '' ? nil : pct.(r['vertex'], t), r['azure'].to_s == '' ? nil : pct.(r['azure'], t),
     numv.(r['bedrock_anthropic']), numv.(r['bedrock_openai']), numv.(r['bedrock_open_weight']), numv.(r['bedrock_amazon']), numv.(r['bedrock_other'])] +
      provs.map { |p| (x = (asv[r['week_start']] || []).find { |y| y['provider'] == p }) ? (x['share'].to_f * 100).round(2) : nil } +
      labs.map { |l| (x = (byk[r['week_start']] || []).find { |y| y['lab'] == l }) && x['byok_share'].to_s != '' ? (x['byok_share'].to_f * 100).round(2) : nil } +
      [r['source']]
  end
  add_data_tab('Data_OR_Hyperscalers', header, rows,
               "OpenRouter traffic served by the big clouds' AI services (Amazon Bedrock, Claude Platform on AWS, Google Vertex, Azure), as a share of OpenRouter's official weekly total, from mid-Dec-2025 (senior associate's Codex scrape of the provider pages until early Sep-2026, our own collection after; they match where they overlap). Also: what runs on Bedrock and who serves Anthropic models (from Sep-2026), and the bring-your-own-key (BYOK) share of prompt tokens (from Nov-2026). Blank = not covered. OpenRouter does not say which cloud a BYOK key belongs to. Source: scrapers/or_hyperscalers.rb.")
  osa(tell("set number format of range \"B4:F100\" of worksheet \"Data_OR_Hyperscalers\" of wb to \"#,##0\"\nset number format of range \"K4:O100\" of worksheet \"Data_OR_Hyperscalers\" of wb to \"#,##0\""), 'nf_hyper') rescue nil
end

# Weekly Total Token, OpenAI + Anthropic block (rows from w/c 18-May-26; charts "OpenAI and Anthropic's share", "OAI % of
# OAI + Anthropic", "growth vs. June 8th", "growth since May"). The senior associate filled H (OpenAI) and I (Anthropic) by hand
# from a per-model daily pull saved 9-Aug-26, which stopped at w/c 3-Aug and caught only part of Sunday 9-Aug (and probably
# missed some OpenAI models in May-Jun). Since 9-Dec H and I come from our OpenRouter weekly lab totals (lab_weekly_spliced,
# billions) for every week of the block, and the block's formulas are filled down to the last week with a total. Columns
# (On 22-Dec the block moved from H:AF to V:AT to make room for the top-3 section, and was filled back to w/c 5-Jan-26.)
# (On 29-Dec Peter inserted a column, so the block is now W:AU, and added share tables in AX:BF.)
# AH, AI, AT, AU (was S, T, AE, AF) are not filled: they compare with inputs (R, AD) that only exist for the old weeks.
lab_w = TU.read_csv('lab_weekly_spliced') rescue []
unless lab_w.empty?
  WTT = 'Weekly Total Token'; WTT_FIRST = 141; WTT_SRC = 171
  lw = lab_w.map { |r| [[r['week_start'], r['author']], r['tokens'].to_f / 1e9] }.to_h
  avals = osa(tell("set ws to worksheet #{q(WTT)} of wb\nset o to \"\"\nrepeat with i from #{WTT_FIRST} to #{WTT_FIRST + 150}\nset o to o & (formula of range (\"A\" & i) of ws) & \";\" & (formula of range (\"B\" & i) of ws) & \"|\"\nend repeat\nreturn o"), 'wtt_dates')
  rows_hi = []
  avals.split('|').each_with_index do |cell, k|
    a, b = cell.split(';')
    break if a.to_s.strip == '' || b.to_s.strip == ''
    wk = (Date.new(1899, 12, 30) + a.to_f.round).iso8601
    o = lw[[wk, 'openai']]; an = lw[[wk, 'anthropic']]
    break unless o && an
    rows_hi << [o.round(6), an.round(6)]
  end
  if rows_hi.size > WTT_SRC - WTT_FIRST
    last = WTT_FIRST + rows_hi.size - 1
    write_block(WTT, WTT_FIRST, 'W', rows_hi)
    fill_down(WTT, %w[Y Z AA AB AD AK AL AM AP AQ AX AY AZ BA BC BD BE BF], WTT_SRC, last)
    puts "Weekly Total Token: W/X refilled rows #{WTT_FIRST}-#{last} (w/c 5-Jan-26 onward), formulas to row #{last}"
  end
end

# Sensor Tower mobile-app data (monthly MAU / downloads / revenue, wide by app; daily DAU, wide by app)
stm = TU.read_csv('st_monthly') rescue []
unless stm.empty?
  apps = ['ChatGPT', 'Gemini', 'Claude', 'Microsoft Copilot (incl. M365 app)', 'DeepSeek', 'Meta AI', 'Grok', 'Perplexity']
  g = stm.map { |r| [[r['app'], r['month']], r] }.to_h
  months = stm.map { |r| r['month'] }.uniq.sort
  cell = ->(a, m, f) { (x = g[[a, m]]) && x[f].to_s != '' ? x[f].to_f : nil }
  header = ['Month'] + apps.map { |a| "MAU: #{a}" } + apps.map { |a| "Downloads: #{a}" } + apps.map { |a| "In-app revenue US$: #{a}" }
  rows = months.map { |m| [m] + %w[mau downloads revenue_usd].flat_map { |f| apps.map { |a| cell.(a, m, f) } } }
  add_data_tab('Data_SensorTower_Apps', header, rows,
               "Sensor Tower estimates for the 8 main AI assistant mobile apps: monthly active users, downloads and in-app revenue (US$, gross), iOS + Android combined, 112 countries/regions, from Jan-2024. Exported by hand from the Sensor Tower CSV report builder (inputs/sensortower/st_monthly_ww.csv); source: scrapers/sensortower.rb. 'Microsoft Copilot' includes the Microsoft 365 app, so it is inflated. Blank = app not yet launched.")
  osa(tell("set number format of range \"B4:Y60\" of worksheet \"Data_SensorTower_Apps\" of wb to \"#,##0\""), 'nf_st') rescue nil
  dd = TU.read_csv('st_dau_daily') rescue []
  unless dd.empty?
    dm = dd.map { |r| [[r['app'], r['date']], r['dau'].to_f] }.to_h
    rows = dd.map { |r| r['date'] }.uniq.sort.map { |d| [d] + apps.map { |a| dm[[a, d]] } }
    add_data_tab('Data_SensorTower_DAU', ['Date'] + apps.map { |a| "DAU: #{a}" }, rows,
                 "Sensor Tower daily active users for the same 8 AI assistant apps (iOS + Android, worldwide), last 12 months of the latest export (inputs/sensortower/st_dau_daily_ww.csv). Source: scrapers/sensortower.rb.")
    osa(tell("set number format of range \"B4:I400\" of worksheet \"Data_SensorTower_DAU\" of wb to \"#,##0\""), 'nf_st_dau') rescue nil
  end
end

# Users x usage-per-user split (users_intensity.rb): summary table on top, monthly detail and company points below
uis = TU.read_csv('users_intensity_split') rescue []
unless uis.empty?
  cols = %w[lens window from to lab tokens_x consumer_reach_x tokens_per_user_x share_of_growth_from_reach_pct or_total_market_x lab_or_share_x ramp_adoption_x ramp_window]
  head = ['Lens', 'Window', 'From', 'To', 'Lab', 'Tokens growth (x)', 'Consumer reach growth (x)', 'Tokens per user growth (x)', 'Share of growth from reach %',
          'OpenRouter total growth (x)', 'Lab OpenRouter share change (x)', 'Ramp business adoption growth (x)', 'Ramp window']
  num = ->(v) { v.to_s == '' ? nil : (v =~ /\A-?\d+(\.\d+)?\z/ ? v.to_f : v) }
  rows = uis.map { |r| cols.map { |c| num.(r[c]) } }
  um = TU.read_csv('users_intensity_monthly'); uc = TU.read_csv('users_intensity_company')
  rows << Array.new(head.size); rows << ['Monthly detail (OpenRouter lens)', 'Month', 'Lab', 'OR tokens/day', 'App MAU', 'Web unique visitors', 'Consumer reach', 'OR tokens per reached user/day', 'Ramp adoption %'] + [nil] * 4
  um.each { |r| rows << [nil, r['month'], r['lab'], num.(r['or_tokens_per_day']), num.(r['app_mau']), num.(r['web_unique_visitors']), num.(r['consumer_reach']), num.(r['or_tokens_per_reached_user_day']), num.(r['ramp_business_adoption_pct'])] + [nil] * 4 }
  rows << Array.new(head.size); rows << ['Company-announced points', 'Date', 'Lab', 'Company tokens/day', 'Consumer reach', 'Tokens per reached user/day', 'Estimate?'] + [nil] * 6
  uc.each { |r| rows << [nil, r['date'], r['lab'], num.(r['company_tokens_per_day']), num.(r['consumer_reach']), num.(r['tokens_per_reached_user_day']), r['is_estimate']] + [nil] * 6 }
  add_data_tab('Data_Users_Intensity', head, rows,
               "Where token growth comes from: tokens = people reached x tokens per person. Reach = assistant app monthly users (Sensor Tower) + web monthly unique visitors (Similarweb); app and web audiences overlap, so levels are overstated but growth rates hold. Company lens = tokens/day the companies announced (tokensperday.com; Anthropic = estimates; Google includes Search AI Overviews). OpenRouter lens = API tokens, and OpenRouter grew faster than every lab, so its per-user growth is direction only. Share from reach = ln(reach x)/ln(tokens x). Source: scrapers/users_intensity.rb.")
end

# Change Log (only for the one-off rewrite; daily rebuilds of data tabs are not logged)
unless changes.empty?
  cl = sheet_info('Change Log', 'A', 24, 600)
  write_block('Change Log', cl + 1, 'A', changes.each_with_index.map { |c, i| ["#{TU::TODAY.strftime('%m%d')}-H#{i + 1}"] + c })
end
File.write(File.join(TU::RAW, 'build_log_history.json'), JSON.pretty_generate(log: changes, charts: charts))
osa(tell("set calculation to calculation automatic\ncalculate full\nsave wb"), "hist_save") # run_all closes the workbook later
puts "history tabs loaded#{REWRITE ? " (rewrite: #{charts.size} chart extensions logged)" : ''}"
