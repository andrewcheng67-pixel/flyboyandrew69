# OpenRouter "State of AI 2026" report (https://openrouter.ai/state-of-ai/2026), published Dec-2026, data through
# 30-Nov-2026. The report ships its chart data as JSON (https://openrouter.ai/state-of-ai-2026.json). This pulls the
# series we use into clean CSVs. Annual report: run once per edition (or when OpenRouter revises it).
#   or_soai_weekly.csv         week: tokens, requests (all models, Nov-2024..Nov-2026); open-weight share of tokens
#                              and spend; agentic vs human tokens; cached share of prompt tokens by key type;
#                              paid tokens / spend / price index (2026, week of 5-Jan = 1); blended $ per 1M tokens
#   or_soai_monthly.csv        month x metric: agentic share of tokens / spend / keys / generations; agentic share by
#                              lab; prompt tokens per request by key type
#   or_soai_coding_labs.csv    week x lab: share of programming tokens and of programming spend (4-week avg)
# Source citation: "OpenRouter, State of AI 2026".
require_relative 'common'

SRC = 'openrouter-state-of-ai'
URL = 'https://openrouter.ai/state-of-ai-2026.json'
body = TU.get(URL)
TU.save_raw('openrouter/state_of_ai_2026.json', body)
File.write(File.join(TU::ROOT, 'inputs', 'openrouter_state_of_ai_2026.json'), body) # keep the edition locally
j = JSON.parse(body)
cd = j['chart_data'].map { |c| [c['id'], c] }.to_h
TU.qa(SRC, 'report loaded', cd.size > 30, "#{cd.size} charts, data through #{j['data_through']}")

wk = Hash.new { |h, k| h[k] = {} }
put = ->(d, k, v) { wk[d][k] = v unless v.nil? }
# 0.1 tiles: weekly tokens and requests
cd['0.1']['tiles'].each { |name, _, _, pts| (pts || []).each { |d, v| put.(d, name.downcase, v) } if %w[Tokens Requests].include?(name) }
# II.1: open-weight share of tokens and of spend
cd['II.1']['views'].each { |v| (v['series'].find { |s| s['name'] =~ /Open/ } || {})['pts'].to_a.each { |d, x| put.(d, "open_share_#{v['label'].downcase}", x) } }
# I.1: agentic vs human tokens (vals aligned to x)
x = cd['I.1']['x']
cd['I.1']['series'].each { |s| s['vals'].each_with_index { |v, i| put.(x[i], "#{s['key'] || s['name'].downcase}_tokens", v) } }
# I.5: cached share of prompt tokens, agentic vs human
cd['I.5']['series'].each { |s| s['pts'].each { |d, v| put.(d, "cached_share_#{s['name'].downcase}", v) } }
# III.11: indexed paid tokens / spend / price per token (2026)
cd['III.11']['views'][0]['series'].each { |s| s['pts'].each { |d, v| put.(d, "idx_#{s['name'].downcase.gsub(/\W+/, '_')}", v) } }
# III.1: blended price per 1M paid tokens, overall and open/closed
cd['III.1']['views'].each { |v| v['series'].each { |s| s['pts'].each { |d, p| put.(d, "price_per_m_#{s['name'].downcase.gsub(/\W+/, '_')}", p) } } }
cols = wk.values.flat_map(&:keys).uniq
weekly = wk.keys.sort.map { |d| { 'week_start' => d }.merge(cols.map { |c| [c, wk[d][c]] }.to_h) }
TU.write_csv('or_soai_weekly', weekly)

monthly = []
cd['I.2']['series'].each { |s| s['pts'].each { |m, v| monthly << { 'month' => m, 'metric' => "agentic_share_#{s['name'].downcase}", 'series' => 'all', 'value' => v } } }
c = cd['I.3b']; c['rows'].each { |lab, vals| vals.each_with_index { |v, i| monthly << { 'month' => c['cols'][i], 'metric' => 'agentic_share_tokens', 'series' => lab, 'value' => v } } }
cd['I.4']['panels'].each { |p| p['series'].each { |s| s['pts'].each { |m, v| monthly << { 'month' => m, 'metric' => p['title'].downcase.gsub(/\W+/, '_'), 'series' => s['name'], 'value' => v } } } }
TU.write_csv('or_soai_monthly', monthly)

coding = []
cd['II.5b']['views'].each do |v|
  v['series'].each { |s| s['pts'].each { |d, x| coding << { 'week_start' => d, 'metric' => v['label'].downcase, 'lab' => s['name'], 'share' => x } } }
end
TU.write_csv('or_soai_coding_labs', coding)

# QA: report weekly tokens vs our official-dataset weekly totals. The report excludes stealth (unannounced) models and some
# account types, so it runs ~5-7% below the official dataset (more in weeks with big stealth launches, e.g. Sep-2026).
ours = TU.read_csv('or_rankings_daily_all_totals').group_by { |r| TU.week_start(Date.parse(r['date'])).iso8601 }
           .select { |_, rs| rs.size == 7 }.transform_values { |rs| rs.sum { |r| r['total_tokens'].to_f } }
gaps = weekly.select { |r| r['tokens'] && ours[r['week_start']] }.map { |r| (r['tokens'].to_f / ours[r['week_start']] - 1).abs }
TU.qa(SRC, 'weekly tokens vs official dataset (report excludes stealth; median gap <10%)', gaps.any? && gaps.sort[gaps.size / 2] < 0.10,
      "#{gaps.size} weeks, median gap #{gaps.empty? ? 'n/a' : (gaps.sort[gaps.size / 2] * 100).round(2)}%, max #{gaps.empty? ? 'n/a' : (gaps.max * 100).round(1)}%")
TU.qa(SRC, 'series present', weekly.size > 100 && monthly.size > 50 && coding.size > 500, "weekly #{weekly.size}, monthly #{monthly.size}, coding #{coding.size}")
puts "or_state_of_ai: weekly #{weekly.size} rows (#{cols.size} fields), monthly #{monthly.size}, coding #{coding.size}"

# III.9: share of classified tokens by task under the new categories (OpenRouter's classifier runs from 24-Sep-2026; the report gives no exact window)
tasks = (cd['III.9'] || {})['pts'].to_a.map { |t| { 'task' => t[0].downcase.gsub(/[^a-z]+/, '_'), 'share_tokens' => t[2], 'price_per_m' => t[1] } }
TU.qa(SRC, 'task shares sum to 100%', (tasks.sum { |t| t['share_tokens'].to_f } - 1).abs < 0.01, "#{tasks.size} tasks")
CSV.open(File.join(TU::ROOT, 'clean', 'or_soai_task_share.csv'), 'w') { |c| c << %w[task share_tokens price_per_m]; tasks.each { |t| c << t.values } } if tasks.any?
