# Data for the token-usage note exhibits (Details section, Dec-2026 note "Token Usage Tracker - Q4 Update").
# Writes clean/note_exhibits.json: one block per exhibit (number, caption, chart type, header, rows, source).
# The workbook loader (scrapers/load_note_exhibits.rb) writes these to the "Note Exhibits" tab and draws
# Bernstein-format charts. Run after the daily refresh: ruby scrapers/note_exhibits.rb
require_relative 'common'
require 'json'
require 'date'

SRC = 'note_exhibits'
csv = ->(n) { TU.read_csv(n) }
r1 = ->(x, n = 1) { x.nil? ? nil : x.round(n) }
blocks = []

# ---- Exhibit 1: monthly average OpenRouter tokens/day (official daily totals) ----
dt = csv.('or_rankings_daily_all_totals')
m = Hash.new { |h, k| h[k] = [] }
dt.each { |r| m[r['date'][0, 7]] << r['total_tokens'].to_f if r['date'] >= '2026-01-01' }
mo = m.keys.sort
rows = mo.each_with_index.map { |k, i| avg = m[k].sum / m[k].size; prev = i > 0 ? m[mo[i - 1]].sum / m[mo[i - 1]].size : nil
  [Date.parse(k + '-01').strftime('%b-%y') + (k == TU::TODAY.strftime('%Y-%m') ? ' (MTD)' : ''), r1.(avg / 1e12, 1), prev ? r1.((avg / prev - 1) * 100, 0) : nil] }
blocks << { n: 1, type: 'column', y2: [2], header: ['Month', 'Tokens per day (T)', 'MoM growth (%)'], rows: rows,
            title: 'OpenRouter tokens per day (monthly average, trillions)',
            caption: 'Token usage on OpenRouter grew +57%, +32% and +39% MoM in Sep–Nov to ~35T tokens/day, and December to date is up a further 8% (~38T/day)',
            source: 'OpenRouter, Bernstein analysis' }

# ---- Exhibits 2 and 3: lab contribution and headline vs core (weekly lab tokens) ----
lw = Hash.new { |h, k| h[k] = Hash.new(0.0) }
csv.('lab_weekly_spliced').each { |r| lw[r['week_start']][r['author']] += r['tokens'].to_f }
nice = { 'deepseek' => 'DeepSeek', 'z-ai' => 'Z.ai', 'tencent' => 'Tencent', 'anthropic' => 'Anthropic', 'openai' => 'OpenAI', 'nvidia' => 'NVIDIA', 'moonshotai' => 'Moonshot', 'google' => 'Google', 'stepfun' => 'StepFun' }
aug = %w[2026-08-03 2026-08-10 2026-08-17]; nov = %w[2026-11-09 2026-11-23 2026-11-30]
av = ->(a, ws) { ws.sum { |w| lw[w][a] } / ws.size }
dtot = av.('TOTAL', nov) - av.('TOTAL', aug)
labs = lw.values.flat_map(&:keys).uniq - ['TOTAL']
con = labs.map { |a| [nice[a] || a, av.(a, nov) - av.(a, aug)] }.sort_by { |_, v| -v }
top = con.first(8); rest = dtot - top.sum { |_, v| v } # incl. labs OpenRouter only reports as "Others" (fixed 22-Dec-2026)
blocks << { n: 2, type: 'bar', header: ['Lab', 'Change in weekly tokens (T)', 'Share of increase (%)'],
            rows: (top + [['All others', rest]]).map { |l, v| [l, r1.(v / 1e12, 1), r1.(v / dtot * 100, 0)] }, plot_cols: [1],
            title: "Change in weekly OpenRouter tokens, early Aug to late Nov 2026 (T/week; #{r1.(av.('TOTAL', aug) / 1e12, 0)}T to #{r1.(av.('TOTAL', nov) / 1e12, 0)}T)",
            caption: 'DeepSeek drove 53% of the increase in weekly tokens from August to November; Anthropic 7%, OpenAI 5%',
            source: 'OpenRouter, Bernstein analysis' }
west = %w[anthropic openai google x-ai meta-llama mistralai amazon nvidia]
mm = Hash.new { |h, k| h[k] = { t: [], c: [], w: [] } }
lw.keys.sort.each { |w| next if w < '2026-01-01'; v = lw[w]; mm[w[0, 7]][:t] << v['TOTAL']; mm[w[0, 7]][:c] << v['TOTAL'] - v['deepseek'] - v['tencent']; mm[w[0, 7]][:w] << west.sum { |a| v[a] } }
# months from the weekly series (a week counts in the month it starts); December to date from the daily lab feed, x7 to weekly
ex3_rows = mm.keys.sort.reject { |k| k == TU::TODAY.strftime('%Y-%m') }.map { |k| [Date.parse(k + '-01').strftime('%b-%y')] + %i[t c w].map { |f| r1.(mm[k][f].sum / mm[k][f].size / 1e12, 1) } }
dd = Hash.new { |h, k| h[k] = Hash.new(0.0) }
csv.('or_lab_daily').each { |r| dd[r['date']][r['author']] += r['total_tokens'].to_f if r['date'] >= TU::TODAY.strftime('%Y-%m-01') }
unless dd.empty?
  fd = ->(&g) { dd.values.sum { |v| g.(v) } / dd.size * 7 / 1e12 }
  ex3_rows << [TU::TODAY.strftime('%b-%y') + ' (MTD)', r1.(fd.() { |v| v.values.sum }), r1.(fd.() { |v| v.values.sum - v['deepseek'] - v['tencent'] }), r1.(fd.() { |v| west.sum { |a| v[a] } })]
end
blocks << { n: 3, type: 'line', header: ['Month', 'Total', 'Excl. DeepSeek and Tencent', 'Western labs'],
                        rows: ex3_rows,
            title: 'OpenRouter weekly tokens, monthly average (trillions)',
            caption: 'Excluding DeepSeek and Tencent, growth slowed to +1% in November, but the core re-accelerated in December (+16% vs late November; Western labs +23%) as DeepSeek and Tencent fell 26%',
            source: 'OpenRouter, Bernstein analysis' }

# ---- Exhibit 4: coding-app tokens vs agent-marked PRs, weekly ----
prw = Hash.new(0.0); csv.('amplifying_agent_prs_weekly').each { |r| prw[r['week_ending']] += r['prs'].to_f }
ctw = Hash.new(0.0); csv.('or_coding_apps_weekly').each { |r| ctw[r['week_start']] += r['total_tokens'].to_f }
# weeks with coding tokens; the PR point stays blank until Amplifying publishes that week
last_full = TU::TODAY - TU::TODAY.cwday - 6
wk = ctw.keys.sort.map { |ws| (Date.parse(ws) + 6).iso8601 }.select { |we| we >= '2026-03-01' && Date.parse(we) - 6 <= last_full && (prw[we] > 0 || we > prw.keys.max.to_s) }
blocks << { n: 4, type: 'line', y2: [2], header: ['Week ending', 'Coding-app tokens (T/week)', 'Agent-marked PRs (M/week)'],
            rows: wk.map { |we| [Date.parse(we).strftime('%-m/%-d/%Y'), r1.(ctw[(Date.parse(we) - 6).iso8601] / 1e12, 1), prw[we] > 0 ? r1.(prw[we] / 1e6, 2) : nil] },
            title: 'Coding-app tokens on OpenRouter vs agent-marked pull requests',
            caption: 'Agent pull requests have held at ~2.2–2.3M a week since mid-October, while coding tokens hit new highs in December',
            source: 'OpenRouter, Amplifying, Bernstein analysis' }

# ---- Exhibits 5 and 9: per-model-family requests, mix and cost per request (list prices) ----
fam_file = File.join(TU::ROOT, 'clean', 'note_cost_per_request.json')
if File.exist?(fam_file)
  cpr = JSON.parse(File.read(fam_file))
  op = cpr.select { |r| r['family'] == 'Claude Opus' }
  blocks << { n: 5, type: 'column', y2: [2], header: ['Month', 'Opus requests per day (M)', 'Tokens per request (K)'],
              rows: op.map { |r| [Date.parse(r['month'] + '-01').strftime('%b-%y'), r['requests_per_day_m'], r['tokens_per_req_k']] },
              title: 'Claude Opus on OpenRouter: requests per day and tokens per request',
              caption: 'Claude Opus requests slid over the summer, then more than doubled after Opus 5.5, while tokens per request have also more than doubled since May',
              source: 'OpenRouter, Bernstein analysis', note: 'May from 17-May; December to 20-Dec; October from Internet Archive captures' }
  al = cpr.select { |r| r['family'] == 'ALL priced' }
  b = al.first
  blocks << { n: 9, type: 'line', header: ['Month', 'Price per 1M tokens', 'Cost per request', 'Cost per 1K output tokens'],
              rows: al.map { |r| [Date.parse(r['month'] + '-01').strftime('%b-%y'), r1.(r['cost_per_mtok'] / b['cost_per_mtok'] * 100, 0), r1.(r['cost_per_req_cents'] / b['cost_per_req_cents'] * 100, 0), r1.(r['cost_per_1k_output_tokens'] / b['cost_per_1k_output_tokens'] * 100, 0)] },
              title: 'OpenRouter list-price cost, indexed (May-26 = 100)',
              caption: 'Price per token fell 83% since May, but the cost per 1,000 output tokens is down only ~10% and frontier cost per request rose through September',
              source: 'OpenRouter, Bernstein analysis', note: 'October estimated' }
end

# ---- Exhibits 6 and 8: State of AI decomposition and model age ----
soai = JSON.parse(File.read(File.join(TU::ROOT, 'inputs', 'openrouter_state_of_ai_2026.json')))
wf = soai['chart_data'].find { |c| c['id'] == 'III.2' }
blocks << { n: 6, type: 'bar', header: ['Driver', 'Change (pts of Jan price)'], rows: wf['steps'].map { |s, v, _| [s, r1.(v * 100, 1)] },
            title: "Change in blended price per 1M paid tokens, #{wf['start'][0]} ($#{wf['start'][1].round(2)}) to #{wf['end'][0]} ($#{wf['end'][1].round(2)}), percentage points of January price",
            caption: "Of the 81% fall in price per token, 41% was caching, 35% the shift to open-weight and 20% input-heavy agent traffic; same-model list prices didn't fall",
            source: 'OpenRouter State of AI 2026, Bernstein analysis' }
ag = soai['chart_data'].find { |c| c['id'] == 'II.8' }
blocks << { n: 8, type: 'stacked', header: ['Month'] + ag['series'].map { |s| s['name'] },
            rows: ag['x'].map { |x| [Date.parse(x + '-01').strftime('%b-%y')] + ag['series'].map { |s| (p = s['pts'].find { |q| q[0] == x }) ? r1.(p[1] * 100, 1) : nil } },
            title: 'Share of OpenRouter tokens by model age (%)',
            caption: '85% of November tokens went to models less than three months old, vs 52% a year earlier',
            source: 'OpenRouter State of AI 2026' }

# ---- Exhibit 7: lab tokens 4 weeks after a launch vs 2 weeks before, vs the market ----
ev = [['Claude Opus 5.5', 'anthropic', '2026-09-21'], ['DeepSeek V4.1 Flash', 'deepseek', '2026-09-10'], ['GPT-5.6', 'openai', '2026-07-09'],
      ['GPT-6', 'openai', '2026-09-22'], ['Claude Sonnet 5', 'anthropic', '2026-06-30']]
er = ev.map do |name, lab, d|
  d = Date.parse(d); w0 = d - (d.cwday - 1)
  pre = ->(a) { ([w0 - 14, w0 - 7].sum { |x| lw[x.iso8601][a] }) / 2 }
  [name, r1.((lw[(w0 + 28).iso8601][lab] / pre.(lab) - 1) * 100, 0), r1.((lw[(w0 + 28).iso8601]['TOTAL'] / pre.('TOTAL') - 1) * 100, 0)]
end
blocks << { n: 7, type: 'clustered', header: ['Release', "Lab's tokens", 'Whole market'], rows: er,
            title: 'Change in weekly tokens 4 weeks after launch vs 2 weeks before (%)',
            caption: 'Major releases, not price cuts, drive step-ups: Opus 5.5 +241% four weeks after launch vs +47% for the market, while GPT-6 and Sonnet 5 lost ground',
            source: 'OpenRouter, Bernstein analysis' }

# ---- Exhibit 10: Anthropic revenue vs tokens vs web visits, QoQ ----

rev = CSV.read(File.join(TU::ROOT, 'inputs', 'anthropic_quarterly_revenue_sec.csv'), headers: true).map { |r| [r['quarter_end'], r['revenue_usd_m'].to_f] }.to_h
qn = ->(d) { d = Date.parse(d); "Q#{(d.month - 1) / 3 + 1}'#{d.year % 100}" }
tq = Hash.new { |h, k| h[k] = [] }; lw.each { |w, v| tq[qn.(w)] << v['anthropic'] }
wq = Hash.new { |h, k| h[k] = [] }; csv.('similarweb_monthly').select { |r| r['country'] == 'Worldwide' && r['domain'] == 'claude.ai' }.each { |r| wq[qn.(r['date'])] << r['visits'].to_f }
rq = rev.map { |d, v| [qn.(d), v] }.to_h
qs = ["Q1'25", "Q2'25", "Q3'25", "Q4'25", "Q1'26", "Q2'26", "Q3'26", "Q4'26"]
avg = ->(a) { a.empty? ? nil : a.sum / a.size }
ar = qs.each_cons(2).map { |a, b| [b + (b == "Q4'26" ? ' QTD' : ''), rq[a] && rq[b] ? r1.((rq[b] / rq[a] - 1) * 100, 0) : nil, r1.((avg.(tq[b]) / avg.(tq[a]) - 1) * 100, 0), avg.(wq[a]) && avg.(wq[b]) ? r1.((avg.(wq[b]) / avg.(wq[a]) - 1) * 100, 0) : nil] }
blocks << { n: 10, type: 'clustered', header: ['Quarter', 'Revenue QoQ', 'OpenRouter tokens QoQ', 'claude.ai visits QoQ'], rows: ar,
            title: 'Anthropic: quarterly growth in revenue, OpenRouter tokens and web visits (%)',
            caption: 'Anthropic quarterly revenue growth tracks OpenRouter tokens (0.87 correlation) and claude.ai visits (0.84)',
            source: 'Anthropic S-1/A, OpenRouter, Similarweb, Bernstein analysis' }

# ---- Exhibit 11: OpenAI API tokens vs consumer, QoQ ----
seg = csv.('ddog_segments_quarterly')
sq = ->(q, s) { (x = seg.find { |r| r['quarter'] == q && r['segment'] == s }) ? r1.(x['qoq_pct'].to_f, 0) : nil }
cq = Hash.new { |h, k| h[k] = Hash.new { |hh, kk| hh[kk] = [] } }
qk = ->(m) { y, mo2 = m[0, 7].split('-').map(&:to_i); "Q#{(mo2 - 1) / 3 + 1}-#{y % 100}" }
csv.('similarweb_monthly').select { |r| r['country'] == 'Worldwide' && r['domain'] == 'chatgpt.com' }.each { |r| cq[qk.(r['date'])][:web] << r['visits'].to_f }
csv.('st_dau_daily').select { |r| r['app'] == 'ChatGPT' }.each { |r| cq[qk.(r['date'])][:dau] << r['dau'].to_f }
csv.('st_monthly').select { |r| r['app'] == 'ChatGPT' }.each { |r| cq[qk.(r['month'])][:rev] << r['revenue_usd'].to_f }
oq = %w[Q1-26 Q2-26 Q3-26 Q4-26]
g = ->(a, b, f) { x = cq[a][f]; y = cq[b][f]; x.empty? || y.empty? ? nil : r1.(((y.sum / y.size) / (x.sum / x.size) - 1) * 100, 0) }
blocks << { n: 11, type: 'clustered', header: ['Quarter', 'API tokens (OpenRouter)', 'ChatGPT app daily users', 'ChatGPT web visits', 'ChatGPT in-app revenue'],
            rows: oq.each_cons(2).map { |a, b| [b.sub('-', "'") + (b == 'Q4-26' ? ' QTD' : ''), sq.(b, 'OpenAI'), g.(a, b, :dau), g.(a, b, :web), g.(a, b, :rev)] },
            title: 'OpenAI: QoQ growth in API tokens vs consumer usage (%)',
            caption: "OpenAI's growth has moved to consumers: ChatGPT app daily users +13% QoQ and in-app revenue +20%, while API tokens have been flat since September",
            source: 'Sensor Tower, Similarweb, OpenRouter, Bernstein analysis' }

# ---- Exhibit 12: Datadog AI-native segments, QoQ ----
blocks << { n: 12, type: 'clustered', header: ['Quarter', 'OpenAI', 'Anthropic', 'Rest ex-China'],
            rows: %w[Q1-26 Q2-26 Q3-26 Q4-26].map { |q| [q.sub('-', "'") + (q == 'Q4-26' ? ' QTD' : ''), sq.(q, 'OpenAI'), sq.(q, 'Anthropic'), sq.(q, 'Rest ex-China')] },
            title: 'Datadog AI-native segments: QoQ growth in OpenRouter tokens per day (%)',
            caption: 'Datadog AI-native segments: Q4-to-date token growth of +54% (OpenAI), +164% (Anthropic) and +122% (rest ex-China)',
            source: 'OpenRouter, Bernstein analysis' }

blocks.sort_by! { |b| b[:n] }
blocks[0][:data_through] = (TU::TODAY - 1).iso8601 # cut-off date for the linked month-to-date figures (Note Exhibits F2)
File.write(File.join(TU::ROOT, 'clean', 'note_exhibits.json'), JSON.pretty_generate(blocks))
TU.qa(SRC, 'exhibit blocks', blocks.size == 12, "#{blocks.size} exhibits: #{blocks.map { |b| "#{b[:n]}(#{b[:rows].size})" }.join(' ')}")
puts 'note_exhibits done'
