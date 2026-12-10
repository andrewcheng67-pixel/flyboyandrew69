# Builds dashboard/index.html - the AI token-usage monitor - from clean/*.csv and inputs/.
# Self-contained page (data embedded; Chart.js from cdnjs). Rebuilt by every refresh (run_all.rb).
require_relative 'common'

OUTDIR = File.join(TU::ROOT, 'dashboard')
FileUtils.mkdir_p(OUTDIR)
D = {}
def csv(n) TU.read_csv(n) end
def wk(d) TU.week_start(Date.parse(d)).iso8601 end
def r1(x, n = 1) x.nil? ? nil : x.round(n) end
today = TU::TODAY

# ---------- OpenRouter official totals (daily -> weekly/monthly) ----------
daily = csv('or_rankings_daily_all_totals').map { |r| [r['date'], r['total_tokens'].to_f] }.sort
last_day = Date.parse(daily.last[0])
weekly = daily.group_by { |d, _| wk(d) }.select { |w, ds| ds.size == 7 }.map { |w, ds| [w, ds.sum { |_, v| v }] }.sort
monthly = daily.group_by { |d, _| d[0, 7] }.map { |m, ds| [m, ds.sum { |_, v| v }, ds.size] }.sort
complete_months = monthly.select { |m, _, n| n == Date.new(m[0, 4].to_i, m[5, 2].to_i, -1).day }
# Charts show the full history we hold (the official dataset starts 1-Jan-2025), not a trailing window.
HIST_FROM = '2025-01-01'
# OpenRouter's dataset has no rows for 15-Jun-2025 and 15-Jul-2025; months missing one day are scaled to a full month
mdays = ->(m) { Date.new(m[0, 4].to_i, m[5, 2].to_i, -1).day }
cm = monthly.select { |m, _, n| m >= HIST_FROM[0, 7] && n >= mdays.(m) - 1 && m < monthly.last[0] || (m == monthly.last[0] && n == mdays.(m)) }
            .map { |m, v, n| [m, v * mdays.(m) / n, n] }
D[:monthly] = { labels: cm.map(&:first), tokens_t: cm.map { |_, v, _| r1(v / 1e12) },
                mom: cm.each_cons(2).map { |a, b| r1((b[1] / a[1] - 1) * 100) }.unshift(nil) }
w52 = weekly.select { |w, _| w >= HIST_FROM }
D[:weekly] = { labels: w52.map(&:first), tokens_t: w52.map { |_, v| r1(v / 1e12) } }
lw = weekly.last
k_week = { value: r1(lw[1] / 1e12), label: "week of #{lw[0]}", wow: r1((lw[1] / weekly[-2][1] - 1) * 100),
           vs4: r1((weekly.last(4).sum { |_, v| v } / weekly[-8..-5].sum { |_, v| v } - 1) * 100) }
lm = complete_months.last
k_month = { value: r1(lm[1] / 1e12, 0), label: Date.parse(lm[0] + '-01').strftime('%b %Y'), mom: r1((lm[1] / complete_months[-2][1] - 1) * 100) }
mtd = monthly.last
k_mtd = mtd[2] < Date.new(mtd[0][0, 4].to_i, mtd[0][5, 2].to_i, -1).day ? { month: mtd[0], days: mtd[2], per_day_t: r1(mtd[1] / mtd[2] / 1e12) } : nil

# ---------- DDOG signal: OpenAI + Anthropic weekly tokens vs same week -1Q ----------
# Weekly by lab: OpenRouter's author chart from 8-Dec-2025, scaled official dataset before (ddog_segments.rb)
ls_rows = csv('lab_weekly_spliced')
by_w = ls_rows.group_by { |r| r['week_start'] }
lab_wk = ->(w, a) { (x = by_w[w].find { |r| r['author'] == a }) ? x['tokens'].to_f : 0.0 }
SPLICE_WK = ls_rows.select { |r| r['source'] == 'page' }.map { |r| r['week_start'] }.min
oa = by_w.keys.sort.map { |w| [w, lab_wk.(w, 'openai') + lab_wk.(w, 'anthropic')] }.to_h
sig = oa.keys.sort.map { |w| p = (Date.parse(w) - 91).iso8601; [w, oa[w], oa[p] && oa[p] > 0 ? (oa[w] / oa[p] - 1) * 100 : nil] }
D[:ddog] = { labels: sig.map(&:first), tokens_t: sig.map { |_, v, _| r1(v / 1e12, 2) }, vs_q: sig.map { |_, _, g| r1(g, 0) }, splice: SPLICE_WK }
k_ddog = { value: sig.last[2].round, label: "week of #{sig.last[0]}" }

# ---------- Lab share (weekly author share) ----------
weeks_a = by_w.keys.sort
tot_a = weeks_a.map { |w| [w, lab_wk.(w, 'TOTAL')] }.to_h
labs = ls_rows.select { |r| weeks_a.last(26).include?(r['week_start']) && r['author'] != 'TOTAL' }.group_by { |r| r['author'] }
              .map { |s, rs| [s, rs.sum { |r| r['tokens'].to_f }] }.sort_by { |_, v| -v }.first(8).map(&:first)
NICE = { 'deepseek' => 'DeepSeek', 'tencent' => 'Tencent', 'openai' => 'OpenAI', 'z-ai' => 'Z.ai', 'anthropic' => 'Anthropic', 'google' => 'Google', 'xiaomi' => 'Xiaomi', 'nvidia' => 'NVIDIA', 'moonshotai' => 'Moonshot', 'minimax' => 'MiniMax', 'stepfun' => 'StepFun', 'qwen' => 'Qwen', 'x-ai' => 'xAI', 'stealth' => 'Stealth', 'typesafe' => 'Typesafe', 'meta-llama' => 'Meta', 'xai' => 'xAI', 'cursor' => 'Cursor' }.freeze
lshare = ->(w, s) { tot_a[w] > 0 ? [lab_wk.(w, s) / tot_a[w] * 100, 100].min : 0 }
D[:labshare] = { labels: weeks_a, series: labs.map { |s| { name: NICE[s] || s, data: weeks_a.map { |w| r1(lshare.(w, s)) } } } +
                 [{ name: 'Others', data: weeks_a.map { |w| r1([100 - labs.sum { |s| lshare.(w, s) }, 0].max) } }] }

# ---------- Open vs closed ----------
ocs = csv('open_closed_weekly_spliced')
ocw = ocs.map { |r| r['week_start'] }
ocv = ocs.map { |r| [r['open'].to_f, r['closed'].to_f] }
D[:openclosed] = { labels: ocw, open_t: ocv.map { |o, _| r1(o / 1e12) }, closed_t: ocv.map { |_, c| r1(c / 1e12) }, open_share: ocv.map { |o, c| r1(o / (o + c) * 100) } }
k_open = { value: D[:openclosed][:open_share].last.round, label: "week of #{ocw.last}", chg: (D[:openclosed][:open_share].last - D[:openclosed][:open_share][-14]).round }
vo = csv('vercel_open_closed_daily')
vdays = vo.map { |r| r['date'] }.uniq.sort
vmap = vo.group_by { |r| [r['date'], r['metric']] }
roll = lambda do |metric|
  vals = vdays.map { |d| (x = vmap[[d, metric]]) ? x.first['open_weight_share'].to_f * 100 : nil }
  vals.each_index.map { |i| w = vals[[0, i - 6].max..i].compact; w.empty? ? nil : r1(w.sum / w.size) }
end
D[:vercel] = { labels: vdays, tokens: roll.('tokens'), requests: roll.('requests'), spend: roll.('cost') }
# Per-request and token-type history: senior associate's scrape (16-May to 2-Sep-2026, import_sra_history.rb)
# + our per-model collection (3-Nov onward). 3-Sep..2-Nov is a known gap, shown as a break in the lines.
dt = csv('or_daily_totals_sra') + csv('or_daily_totals')
dseg = ->(s) { dt.select { |r| r['segment'] == s }.map { |r| [r['date'], r] }.to_h }
op = dseg.('open_weight'); cl = dseg.('closed_weight'); tx = dseg.('text_models')
span = ->(keys) { k = keys.sort; k.empty? ? [] : (Date.parse(k.first)..Date.parse(k.last)).map(&:iso8601) }
ddays = span.((op.keys & cl.keys))
tpr = ->(m, d) { m[d] && m[d]['requests'].to_f > 0 ? r1(m[d]['total_tokens'].to_f / m[d]['requests'].to_f / 1000) : nil }
D[:tpr] = { labels: ddays, open_k: ddays.map { |d| tpr.(op, d) }, closed_k: ddays.map { |d| tpr.(cl, d) } }

# ---------- Input / caching / tool calls (text models) ----------
tdays = tx.keys.sort                 # days with data (for KPIs)
cdays = span.(tdays)                 # continuous axis (gap = nulls)
txv = ->(d, &f) { tx[d] ? f.(tx[d]) : nil }
tshare = ->(d, &f) { txv.(d) { |r| r1(f.(r) / r['total_tokens'].to_f * 100, 2) } }
D[:cache] = { labels: cdays,
              cached_pct: cdays.map { |d| txv.(d) { |r| r1(r['cached_input_tokens'].to_f / r['input_tokens'].to_f * 100) } },
              tools: cdays.map { |d| txv.(d) { |r| r1(r['tool_calls'].to_f / r['requests'].to_f, 3) } },
              # composition of all tokens (% of total): cached input, non-cached input, reasoning, visible output
              cached_s: cdays.map { |d| tshare.(d) { |r| r['cached_input_tokens'].to_f } },
              noncached_s: cdays.map { |d| tshare.(d) { |r| r['input_tokens'].to_f - r['cached_input_tokens'].to_f } },
              reasoning_s: cdays.map { |d| tshare.(d) { |r| r['reasoning_tokens'].to_f } },
              output_s: cdays.map { |d| tshare.(d) { |r| r['output_visible_tokens'].to_f } },
              tpr_k: cdays.map { |d| txv.(d) { |r| r1(r['total_tokens'].to_f / r['requests'].to_f / 1000, 1) } } }
l7 = tdays.last(7)
k_cache = { value: (l7.sum { |d| tx[d]['cached_input_tokens'].to_f } / l7.sum { |d| tx[d]['input_tokens'].to_f } * 100).round, label: "last 7 days to #{tdays.last}" }

# ---------- Context length ----------
cx = csv('or_context_bucket_weekly').select { |r| Date.parse(r['date']) + 7 <= today }.group_by { |r| r['date'] }
cxw = cx.keys.sort.select { |w| w >= HIST_FROM }
buckets = [%w[1K <1K], %w[10K 1K–10K], %w[100K 10K–100K], %w[1M 100K–1M], %w[10M 1M+]]
D[:context] = { labels: cxw, series: buckets.map { |b, name| { name: name, data: cxw.map { |w| t = cx[w].sum { |r| r['total_tokens'].to_f }; x = cx[w].find { |r| r['context_bucket'] == b }; x ? r1(x['total_tokens'].to_f / t * 100) : 0 } } } }

# ---------- Routing ----------
pd = csv('or_provider_daily').group_by { |r| r['date'] }
pdd = pd.keys.sort
D[:routing] = { labels: pdd, indirect: pdd.map { |d| t = pd[d].sum { |r| r['total_tokens'].to_f }; r1(pd[d].sum { |r| r['indirect_tokens_est'].to_f } / t * 100) } }

# ---------- Ramp (corporate) ----------
ao = csv('ramp_adoption_overall').sort_by { |r| r['date_month'] }
av = csv('ramp_adoption_vendor').group_by { |r| r['vendor'] }
D[:ramp_adopt] = { labels: ao.map { |r| r['date_month'][0, 7] }, overall: ao.map { |r| r1(r['adoption_rate_pct'].to_f) },
                   vendors: %w[OpenAI Anthropic xAI].map { |v| { name: v, data: ao.map { |r| (x = (av[v] || []).find { |y| y['date_month'] == r['date_month'] }) ? r1(x['adoption_rate_pct'].to_f) : nil } } } }
k_adopt = { value: r1(ao.last['adoption_rate_pct'].to_f), label: Date.parse(ao.last['date_month']).strftime('%b %Y'), yoy: r1(ao.last['adoption_rate_pct'].to_f - ao[-13]['adoption_rate_pct'].to_f) }
sp = csv('ramp_spend_per_employee').sort_by { |r| r['date_month'] }
D[:ramp_spend] = { labels: sp.map { |r| r['date_month'][0, 7] }, median: sp.map { |r| r1(r['median_pepm'].to_f) },
                   top10: sp.map { |r| r1(r['top_10_percent_median_pepm'].to_f, 0) }, top1: sp.map { |r| r1(r['top_1_percent_median_pepm'].to_f, 0) } }
tv = csv('ramp_token_volume_spend_weekly').select { |r| r['dimension_type'] == 'maker' && r['metric_key'] == 'token_spend' }.group_by { |r| r['period_start'] }
tvw = tv.keys.sort.select { |w| w >= HIST_FROM }
D[:ramp_share] = { labels: tvw, series: %w[anthropic openai google xai].map { |m| { name: NICE[m] || m, data: tvw.map { |w| t = tv[w].sum { |r| r['metric_value'].to_f }; x = tv[w].find { |r| r['series_key'] == m }; x ? r1(x['metric_value'].to_f / t * 100) : 0 } } } }
tp = csv('ramp_token_prices_daily').select { |r| r['token_type'] == 'all_tokens' }.group_by { |r| r['series_key'] }
pdays = tp['blend'].map { |r| r['usage_date'] }.sort.select { |d| d >= HIST_FROM }
D[:ramp_price] = { labels: pdays, series: %w[blend openai anthropic].map { |k| m = (tp[k] || []).map { |r| [r['usage_date'], r['price_per_million'].to_f] }.to_h; { name: { 'blend' => 'All makers (blend)', 'openai' => 'OpenAI', 'anthropic' => 'Anthropic' }[k], data: pdays.map { |d| r1(m[d], 2) } } } }

# Ramp adoption by industry (latest month vs a year earlier) - tests "some industries much deeper"
ai = csv('ramp_adoption_industry')
unless ai.empty?
  lm_i = ai.map { |r| r['date_month'] }.max; ly_i = (Date.parse(lm_i) << 12).strftime('%Y-%m-%d')
  cur_i = ai.select { |r| r['date_month'] == lm_i }.map { |r| [r['naics_sector'], r['adoption_rate_pct'].to_f] }.sort_by { |_, v| -v }
  prev_i = ai.select { |r| r['date_month'] == ly_i }.map { |r| [r['naics_sector'], r['adoption_rate_pct'].to_f] }.to_h
  D[:ramp_ind] = { month: Date.parse(lm_i).strftime('%b %Y'), year_ago: Date.parse(ly_i).strftime('%b %Y'),
                   labels: cur_i.map(&:first), cur: cur_i.map { |_, v| r1(v) }, prev: cur_i.map { |n, _| prev_i[n] && r1(prev_i[n]) } }
end

# Ramp weekly business token spend and volume (sum of makers, Ramp's index units) + within-quarter profile
# Tests "spend steps up when budgets are released at the start of each quarter"
rw = csv('ramp_token_volume_spend_weekly').select { |r| r['dimension_type'] == 'maker' }
unless rw.empty?
  agg = Hash.new(0.0)
  rw.each { |r| agg[[r['metric_key'], r['period_start']]] += r['metric_value'].to_f }
  wks = agg.keys.map(&:last).uniq.sort
  D[:ramp_weekly] = { labels: wks, spend: wks.map { |w| r1(agg[['token_spend', w]], 1) }, volume: wks.map { |w| r1(agg[['token_volume', w]], 1) } }
  # week-of-quarter profile: each week as % of its quarter's average spend (quarter = month of the week's end date), complete quarters only
  qtr = wks.group_by { |w| d = Date.parse(w) + 6; "#{d.year}Q#{(d.month - 1) / 3 + 1}" }.select { |_, ws| ws.size >= 12 }
  prof = Hash.new { |h, k| h[k] = [] }
  qtr.each_value { |ws| avg = ws.sum { |w| agg[['token_spend', w]] } / ws.size; ws.each_with_index { |w, i| prof[i + 1] << agg[['token_spend', w]] / avg * 100 if i < 13 } }
  D[:ramp_qprof] = { labels: (1..13).map { |i| "Wk #{i}" }, avg: (1..13).map { |i| prof[i].empty? ? nil : r1(prof[i].sum / prof[i].size, 0) }, quarters: qtr.size }
  qs = wks.each_cons(2).map { |a, b| [b, agg[['token_spend', b]] / agg[['token_spend', a]] - 1] }
  qst = qs.select { |b, _| d = Date.parse(b) + 6; [1, 4, 7, 10].include?(d.month) && d.day <= 7 }.map(&:last).sort
  oth = (qs.map(&:last) - qst).sort
  RAMPQ = { qstart_med: qst.empty? ? nil : r1(qst[qst.size / 2] * 100, 1), other_med: r1(oth[oth.size / 2] * 100, 1) }
end

# Token use by country/region (tokensperday.com; US/Europe/Asia/RoW are the site's estimates, China is measured)
cty = csv('tokensperday_series').select { |r| r['group'] == 'country' }
unless cty.empty?
  POP_B = { 'United States (est.)' => 0.34, 'China (measured)' => 1.41, 'Europe (est.)' => 0.745, 'Asia ex-China (est.)' => 3.4 }.freeze
  cnames = ['United States (est.)', 'China (measured)', 'Europe (est.)', 'Asia ex-China (est.)', 'Rest of world (est.)']
  cdates = cty.select { |r| r['date'] <= '2026-07-16' }.map { |r| r['date'][0, 7] }.uniq.sort
  cm = cty.map { |r| [[r['series'], r['date'][0, 7]], r['tokens_per_day_trillions'].to_f] }.to_h
  latest = POP_B.keys.map { |n| d = cty.select { |r| r['series'] == n && r['date'] <= '2026-07-16' }.max_by { |r| r['date'] }; [n, d] }.select { |_, d| d }
  D[:countries] = { labels: cdates, series: cnames.map { |n| { name: n, data: cdates.map { |m| cm[[n, m]] } } },
                    pc_labels: latest.map { |n, d| "#{n.sub(/ \((est\.|measured)\)/, '')} (#{Date.parse(d['date']).strftime('%b-%y')})" },
                    pc: latest.map { |n, d| (d['tokens_per_day_trillions'].to_f * 1e12 / (POP_B[n] * 1e9) / 1000).round } }
end

# ---------- Coding agents ----------
ap = csv('amplifying_agent_prs_weekly')
apw = ap.map { |r| r['week_ending'] }.uniq.sort.select { |w| w >= HIST_FROM }
apb = ap.group_by { |r| [r['week_ending'], r['agent']] }
top_agents = ap.select { |r| apw.last(26).include?(r['week_ending']) }.group_by { |r| r['agent'] }.map { |a, rs| [a, rs.sum { |r| r['prs'].to_f }] }.sort_by { |_, v| -v }.first(5).map(&:first)
D[:prs] = { labels: apw, series: top_agents.map { |a| { name: a, data: apw.map { |w| (x = (apb[[w, a]] || []).first) && x['prs'].to_s != '' ? x['prs'].to_i : nil } } } }
lwp = apw.last
tot_p = ap.select { |r| r['week_ending'] == lwp }.sum { |r| r['prs'].to_f }
k_cc = { value: ((apb[[lwp, 'Claude Code']] || []).first.to_h['prs'].to_f / tot_p * 100).round, label: "week ending #{lwp}" }
ca = csv('or_coding_apps_weekly')
caw = ca.map { |r| r['week_start'] }.uniq.sort.select { |w| Date.parse(w) + 7 <= today && w >= HIST_FROM }
cab = ca.group_by { |r| [r['week_start'], r['app_name']] }
caw_tot = ca.group_by { |r| r['week_start'] }.transform_values { |rs| rs.sum { |r| r['total_tokens'].to_f } }
top_apps = ca.select { |r| caw.last(4).include?(r['week_start']) }.group_by { |r| r['app_name'] }.map { |a, rs| [a, rs.sum { |r| r['total_tokens'].to_f }] }.sort_by { |_, v| -v }.first(6).map(&:first)
app_t = ->(w, a) { (x = (cab[[w, a]] || []).first) ? x['total_tokens'].to_f : 0.0 }
D[:apps] = { labels: caw, series: top_apps.map { |a| { name: a, data: caw.map { |w| (x = (cab[[w, a]] || []).first) ? r1(x['total_tokens'].to_f / 1e12, 2) : 0 } } } +
                                  [{ name: 'All other coding apps', data: caw.map { |w| r1((caw_tot[w] - top_apps.sum { |a| app_t.(w, a) }) / 1e12, 2) } }],
             total_t: caw.map { |w| r1(caw_tot[w] / 1e12, 2) } }
nw = csv('npm_weekly').group_by { |r| r['agent'] }
npw = csv('npm_weekly').map { |r| r['week_start'] }.uniq.sort.select { |w| w >= HIST_FROM }
D[:npm] = { labels: npw, series: ['OpenAI Codex', 'Claude Code', 'Pi', 'opencode', 'GitHub Copilot', 'DeepSeek dsh'].map { |a| m = (nw[a] || []).map { |r| [r['week_start'], r['downloads'].to_f] }.to_h; { name: a, data: npw.map { |w| m[w] ? r1(m[w] / 1e6, 2) : nil } } } }

# ---------- Revenue vs tokens ----------
rd = csv('or_rankings_daily_all')
qsum = lambda do |author, qstart, qend|
  rd.select { |r| r['author'] == author && r['date'] >= qstart && r['date'] <= qend }.sum { |r| r['total_tokens'].to_f }
end
quarters = [['Q1-26', '2026-01-01', '2026-03-31'], ['Q2-26', '2026-04-01', '2026-06-30'], ['Q3-26', '2026-07-01', '2026-09-30'], ['Q4-26 QTD', '2026-10-01', last_day.iso8601]]
tokq = %w[openai anthropic].map do |a|
  v = quarters.map { |_, s, e| days = (Date.parse(e) - Date.parse(s)).to_i + 1; qsum.(a, s, e) / days } # per-day to compare partial quarter
  [a, v.each_cons(2).map { |x, y| r1((y / x - 1) * 100, 0) }]
end.to_h
sec = csv('../inputs/anthropic_quarterly_revenue_sec').map { |r| [r['quarter_end'], r['revenue_usd_m'].to_f] }.to_h
harm = csv('../inputs/lab_revenue_harmonized')
D[:revenue] = {
  rows: [
    ['Q2-26', tokq['anthropic'][0], sec['2026-06-30'] && r1((sec['2026-06-30'] / sec['2026-03-31'] - 1) * 100, 0), tokq['openai'][0], 13],
    ['Q3-26', tokq['anthropic'][1], sec['2026-09-30'] && r1((sec['2026-09-30'] / sec['2026-06-30'] - 1) * 100, 0), tokq['openai'][1], 77],
    ['Q4-26 QTD*', tokq['anthropic'][2], nil, tokq['openai'][2], nil]
  ],
  runrate: harm.map { |r| [r['lab'], r['period_end'], r['reported_usd_bn'], r['net_of_channel_usd_bn'], r['verification']] }
}
k_rev = harm.select { |r| r['lab'] == 'Anthropic' }.max_by { |r| r['period_end'] }

# ---------- Datadog AI-native segments (ddog_segments.rb) ----------
sq = csv('ddog_segments_quarterly')
SEG3 = ['OpenAI', 'Anthropic', 'Rest ex-China'].freeze
D[:segs] = nil
unless sq.empty?
  sqq = sq.map { |r| r['quarter'] }.uniq
  sqd = sq.map { |r| [r['quarter'], r['days']] }.to_h
  qlab = lambda do |q|
    qs0 = Date.new(2000 + q[3, 2].to_i, 3 * (q[1].to_i - 1) + 1, 1)
    q == sqd.keys.last && last_day < (qs0 >> 3) - 1 ? "#{q} QTD" : q
  end
  sget = ->(q, s, f) { (x = sq.find { |r| r['quarter'] == q && r['segment'] == s }) && x[f].to_s != '' ? x[f].to_f : nil }
  sw = csv('ddog_segments_weekly')
  sww = sw.map { |r| r['week_start'] }.uniq.sort.select { |w| sw.any? { |r| r['week_start'] == w && r['vs_q_pct'].to_s != '' } }
  swg = sw.map { |r| [[r['week_start'], r['segment']], r] }.to_h
  hmx = csv('ddog_hosting_mix_monthly')
  D[:segs] = {
    quarters: sqq.map { |q| qlab.(q) },
    rows: (SEG3 + ['Chinese labs']).map { |s| { name: s, tpd: sqq.map { |q| (v = sget.(q, s, 'tokens_per_day')) ? r1(v / 1e12, 2) : nil }, qoq: sqq.map { |q| (v = sget.(q, s, 'qoq_pct')) ? v.round : nil } } },
    oss: sqq.map { |q| sget.(q, 'OpenAI', 'openai_open_weight_share') },
    w_labels: sww, w_series: SEG3.map { |s| { name: s, data: sww.map { |w| (x = swg[[w, s]]) && x['vs_q_pct'].to_s != '' ? x['vs_q_pct'].to_f.round : nil } } },
    hosting: hmx.map { |r| [r['month'], r['pct_chinese_models_served_outside_china'], r['pct_all_tokens_on_non_chinese_hosts']] }
  }
  lq = sqq.last; pq = sqq[-2]
  g = ->(s, q) { sget.(q, s, 'qoq_pct')&.round }
  SEGT = "Datadog AI-native read-through: on OpenRouter, #{qlab.(lq)} tokens per day vs #{pq} are #{format('%+d', g.('OpenAI', lq))}% for OpenAI, #{format('%+d', g.('Anthropic', lq))}% for Anthropic and #{format('%+d', g.('Rest ex-China', lq))}% for all other non-Chinese labs (#{pq}: #{format('%+d', g.('OpenAI', pq))}%, #{format('%+d', g.('Anthropic', pq))}%, #{format('%+d', g.('Rest ex-China', pq))}%)."
end

# ---------- OpenRouter State of AI 2026 (annual report; or_state_of_ai.rb) ----------
sw_ = csv('or_soai_weekly')
D[:soai] = nil
unless sw_.empty?
  f = ->(r, k, m = 1, n = 1) { r[k].to_s == '' ? nil : r1(r[k].to_f * m, n) }
  p26 = sw_.select { |r| r['idx_spend'].to_s != '' }
  ag = sw_.select { |r| r['agentic_tokens'].to_s != '' }
  mo = csv('or_soai_monthly')
  labs_ag = %w[Anthropic OpenAI Google DeepSeek Z.ai]
  ag_months = mo.select { |r| r['metric'] == 'agentic_share_tokens' }.map { |r| r['month'] }.uniq.sort
  ccl = csv('or_soai_coding_labs')
  cw_ = ccl.map { |r| r['week_start'] }.max
  last4 = ccl.map { |r| r['week_start'] }.uniq.sort.last(1)
  share = ->(metric, lab) { x = ccl.select { |r| last4.include?(r['week_start']) && r['metric'] == metric && r['lab'] == lab }; x.empty? ? 0 : r1(x.sum { |r| r['share'].to_f } / x.size * 100) }
  code_labs = ccl.select { |r| r['week_start'] == cw_ && r['lab'] != 'Other' }.group_by { |r| r['lab'] }.map { |l, rs| [l, rs.sum { |r| r['share'].to_f }] }.sort_by { |_, v| -v }.first(8).map(&:first)
  # quarterly paid spend vs paid tokens growth (2026 index; average of weekly index values per quarter)
  qq = ->(d) { "Q#{(d[5, 2].to_i - 1) / 3 + 1}-#{d[2, 2]}" }
  qa_ = p26.group_by { |r| qq.(r['week_start']) }.map { |k, rs| [k, rs.sum { |r| r['idx_spend'].to_f } / rs.size, rs.sum { |r| r['idx_tokens'].to_f } / rs.size, rs.size] }
  sq_rows = qa_.each_cons(2).map { |a, b| s = b[1] / a[1] - 1; t = b[2] / a[2] - 1; [b[0] + (b[3] < 13 ? ' QTD' : ''), r1(s * 100, 0), r1(t * 100, 0), r1(s / t, 2)] }
  D[:soai] = {
    p_labels: p26.map { |r| r['week_start'] },
    idx_tokens: p26.map { |r| f.(r, 'idx_tokens', 1, 2) }, idx_spend: p26.map { |r| f.(r, 'idx_spend', 1, 2) }, idx_price: p26.map { |r| f.(r, 'idx_price_per_token', 1, 3) },
    price_open: p26.map { |r| f.(r, 'price_per_m_open_weight', 1, 3) }, price_closed: p26.map { |r| f.(r, 'price_per_m_closed_weight', 1, 3) }, price_all: p26.map { |r| f.(r, 'price_per_m_blended_price', 1, 3) },
    spend_vs_tokens: sq_rows,
    a_labels: ag.map { |r| r['week_start'] },
    agentic_t: ag.map { |r| f.(r, 'agentic_tokens', 1e-12, 1) }, mixed_t: ag.map { |r| f.(r, 'mixed_tokens', 1e-12, 1) }, human_t: ag.map { |r| f.(r, 'human_tokens', 1e-12, 1) },
    cache_agentic: ag.map { |r| f.(r, 'cached_share_agentic', 100) }, cache_human: ag.map { |r| f.(r, 'cached_share_human', 100) },
    lab_months: ag_months,
    lab_agentic: labs_ag.map { |l| { name: l, data: ag_months.map { |m| (x = mo.find { |r| r['metric'] == 'agentic_share_tokens' && r['series'] == l && r['month'] == m }) ? r1(x['value'].to_f * 100) : nil } } },
    oc_labels: sw_.select { |r| r['open_share_tokens'].to_s != '' }.map { |r| r['week_start'] },
    open_tok: sw_.select { |r| r['open_share_tokens'].to_s != '' }.map { |r| f.(r, 'open_share_tokens', 100) },
    open_spend: sw_.select { |r| r['open_share_tokens'].to_s != '' }.map { |r| f.(r, 'open_share_spend', 100) },
    code_week: cw_, code_labs: code_labs, code_tok: code_labs.map { |l| share.('tokens', l) }, code_spend: code_labs.map { |l| share.('spend', l) }
  }
  lsv = sq_rows.last; pq_ = sq_rows[-2]
  an_ag = D[:soai][:lab_agentic].find { |s| s[:name] == 'Anthropic' }[:data].compact.last
  oa_ag = D[:soai][:lab_agentic].find { |s| s[:name] == 'OpenAI' }[:data].compact.last
  SOAIT = "Spend grows far slower than tokens (OpenRouter State of AI 2026): paid spend was #{format('%+d', lsv[1])}% QoQ in #{lsv[0]} vs #{format('%+d', lsv[2])}% for paid tokens (#{pq_[0]}: #{format('%+d', pq_[1])}% vs #{format('%+d', pq_[2])}%), i.e. spend growth ~#{lsv[3]}x token growth, which supports a cautious token-to-revenue conversion. Agents now send #{an_ag.round}% of Anthropic's and #{oa_ag.round}% of OpenAI's tokens; in coding, Anthropic takes #{share.('spend', 'Anthropic').round}% of spend on #{share.('tokens', 'Anthropic').round}% of tokens."
end

# ---------- Hyperscalers on OpenRouter: Bedrock, AWS, Vertex, Azure; BYOK (or_hyperscalers.rb) ----------
hy = csv('or_hyperscaler_weekly')
D[:cloud] = nil
unless hy.empty?
  # shares use OpenRouter's official weekly total; blank where a provider was not yet covered (Codex history)
  pctf = ->(r, k) { r[k].to_s == '' || r['official_total'].to_f <= 0 ? nil : r1(r[k].to_f / r['official_total'].to_f * 100, 2) }
  hy = hy.drop_while { |r| r['bedrock'].to_s == '' } # start at the first week with Bedrock coverage
  asv = csv('or_anthropic_serving_weekly')
  aw_ = asv.map { |r| r['week_start'] }.uniq.sort
  provs = ['Anthropic (own API)', 'Claude Platform on AWS', 'Amazon Bedrock', 'Google Vertex', 'Azure', 'Other']
  bk = csv('or_byok_weekly')
  bkw = bk.map { |r| r['week_start'] }.uniq.sort
  D[:cloud] = {
    labels: hy.map { |r| r['week_start'] },
    bedrock: hy.map { |r| pctf.(r, 'bedrock') },
    aws_all: hy.map { |r| r['claude_on_aws'].to_s == '' ? nil : r1((r['bedrock'].to_f + r['claude_on_aws'].to_f) / r['official_total'].to_f * 100, 2) },
    vertex: hy.map { |r| pctf.(r, 'vertex') }, azure: hy.map { |r| pctf.(r, 'azure') },
    bedrock_t: hy.map { |r| r['bedrock'].to_s == '' ? nil : r1(r['bedrock'].to_f / 1e12, 2) },
    split_labels: hy.select { |r| r['bedrock_anthropic'].to_s != '' }.map { |r| r['week_start'] },
    bed_series: [%w[bedrock_anthropic Anthropic], %w[bedrock_openai OpenAI], %w[bedrock_open_weight Open-weight\ (incl.\ Amazon\ ergo)], %w[bedrock_amazon Amazon\ (closed)], %w[bedrock_other Other]]
                  .map { |k, n| { name: n, data: hy.select { |r| r['bedrock_anthropic'].to_s != '' }.map { |r| r1(r[k].to_f / 1e12, 2) } } },
    an_labels: aw_, an_series: provs.map { |p| { name: p, data: aw_.map { |w| (x = asv.find { |r| r['week_start'] == w && r['provider'] == p }) ? r1(x['share'].to_f * 100) : 0 } } },
    byok_labels: bkw, byok: %w[anthropic openai google all].map { |l| { name: { 'anthropic' => 'Anthropic', 'openai' => 'OpenAI', 'google' => 'Google', 'all' => 'All models' }[l], data: bkw.map { |w| (x = bk.find { |r| r['week_start'] == w && r['lab'] == l }) && x['byok_share'].to_s != '' ? r1(x['byok_share'].to_f * 100) : nil } } }
  }
  f0 = hy.first; l0 = hy.last
  bsh = ->(r) { r['bedrock'].to_f / r['official_total'].to_f * 100 }
  pk = hy.max_by { |r| bsh.(r) }; lo = hy.select { |r| r['week_start'] > pk['week_start'] }.min_by { |r| bsh.(r) }
  aws_an = asv.select { |r| r['week_start'] == aw_.last && ['Claude Platform on AWS', 'Amazon Bedrock'].include?(r['provider']) }.sum { |r| r['share'].to_f } * 100
  CLOUDT = "Amazon Bedrock on OpenRouter: Bedrock served #{(l0['bedrock'].to_f / 1e12).round(1)}T tokens in the week of #{l0['week_start']} vs #{(f0['bedrock'].to_f / 1e12).round(2)}T in the week of #{f0['week_start']}, but its share of OpenRouter tokens went #{bsh.(f0).round(1)}% -> #{bsh.(pk).round(1)}% (peak, week of #{pk['week_start']}) -> #{bsh.(lo).round(1)}% (#{lo['week_start']}) -> #{bsh.(l0).round(1)}% now, diluted by the surge in cheap open-weight models. AWS (Bedrock + Claude Platform on AWS) serves #{aws_an.round}% of Anthropic-model tokens. Enterprise AI mostly runs on these clouds directly, outside OpenRouter, so OpenRouter-based signals will under-read enterprise adoption."
end

# ---------- tokensperday.com: company-disclosed tokens per day vs OpenRouter ----------
tpd = csv('tokensperday_series')
D[:tpd] = nil
unless tpd.empty?
  meas = tpd.select { |r| r['measured_point'] == 'true' }
  comp = %w[Google Doubao Anthropic\ (est.) OpenAI Fireworks\ AI Microsoft]
  tmonths = (meas.map { |r| r['date'][0, 7] } + complete_months.map(&:first)).select { |m| m >= '2024-12' }.uniq.sort
  last_in = ->(rows, m) { (x = rows.select { |r| r['date'][0, 7] == m }.max_by { |r| r['date'] }) ? x['tokens_per_day_trillions'].to_f : nil }
  est = meas.select { |r| r['series'] == 'Estimated total' }.map { |r| [Date.parse(r['date']), r['tokens_per_day_trillions'].to_f] }.sort
  interp = lambda do |d|
    a = est.select { |x, _| x <= d }.last; b = est.find { |x, _| x >= d }
    return nil unless a && b
    a[0] == b[0] ? a[1] : a[1] + (b[1] - a[1]) * (d - a[0]).to_f / (b[0] - a[0])
  end
  or_pd = complete_months.map { |m, v, n| [m, v / n / 1e12] }.to_h
  D[:tpd] = {
    labels: tmonths,
    series: comp.map { |c| rows = meas.select { |r| r['series'] == c }; { name: c, data: tmonths.map { |m| (v = last_in.(rows, m)) ? r1(v, 1) : nil } } } +
            [{ name: 'Global estimate (tokensperday)', data: tmonths.map { |m| (v = last_in.(meas.select { |r| r['series'] == 'Estimated total' }, m)) ? r1(v, 0) : nil } },
             { name: 'OpenRouter (official dataset)', data: tmonths.map { |m| or_pd[m] && r1(or_pd[m], 1) } }],
    share_labels: or_pd.keys.select { |m| (d = Date.parse(m + '-15')) && interp.(d) },
    or_share: or_pd.keys.select { |m| interp.(Date.parse(m + '-15')) }.map { |m| r1(or_pd[m] / interp.(Date.parse(m + '-15')) * 100, 1) },
    last_measured: meas.map { |r| r['date'] }.max
  }
end

# ---------- Use case snapshot ----------
ts = csv('or_task_share_snapshots').select { |r| r['level'] == 'macro' }
ls = ts.map { |r| r['snapshot_date'] }.max
cats = ts.select { |r| r['snapshot_date'] == ls && r['metric'] == 'tokens' }.sort_by { |r| -r['share'].to_f }.map { |r| r['category'] }
D[:usecase] = { date: ls, labels: cats, tokens: cats.map { |c| r1(ts.find { |r| r['snapshot_date'] == ls && r['metric'] == 'tokens' && r['category'] == c }['share'].to_f * 100) },
                spend: cats.map { |c| (x = ts.find { |r| r['snapshot_date'] == ls && r['metric'] == 'spend' && r['category'] == c }) ? r1(x['share'].to_f * 100) : nil } }

# ---------- Consumer web usage (Similarweb exports) ----------
swm = csv("similarweb_monthly")
D[:web] = nil
unless swm.empty?
  ASST = { "chatgpt.com" => "ChatGPT", "gemini.google.com" => "Gemini", "claude.ai" => "Claude", "chat.deepseek.com" => "DeepSeek",
           "grok.com" => "Grok", "perplexity.ai" => "Perplexity", "meta.ai" => "Meta AI" }.freeze
  sww = swm.select { |r| r["country"] == "Worldwide" }
  swb = sww.map { |r| [[r["date"], r["domain"]], r["visits"].to_f] }.to_h
  smonths = sww.map { |r| r["date"] }.uniq.sort
  atot = smonths.map { |d| ASST.keys.sum { |dm| swb[[d, dm]].to_f } }
  # index: assistant web visits vs OpenRouter monthly tokens, both = 100 in the first month both exist
  tokm = complete_months.map { |mo, v, _| [mo + "-01", v] }.to_h
  common = smonths.select { |d| tokm[d] }
  base = common.first
  # US share of each assistant (latest month)
  swus = swm.select { |r| r["country"] == "United States" }.map { |r| [[r["date"], r["domain"]], r["visits"].to_f] }.to_h
  lm_sw = smonths.last
  sdaily = csv("similarweb_daily")
  sdd = sdaily.map { |r| r["date"] }.uniq.sort
  sdb = sdaily.map { |r| [[r["date"], r["domain"]], r["visits"].to_f] }.to_h
  roll7 = ->(dm) { v = sdd.map { |d| sdb[[d, dm]] }; v.each_index.map { |i| w = v[[0, i - 6].max..i].compact; i < 6 || w.empty? ? nil : r1(w.sum / w.size / 1e6, 1) } }
  D[:web] = {
    labels: smonths.map { |d| d[0, 7] },
    series: ASST.map { |dm, nm| { name: nm, data: smonths.map { |d| swb[[d, dm]] ? r1(swb[[d, dm]] / 1e9, 2) : nil } } },
    idx_labels: common.map { |d| d[0, 7] },
    idx_visits: common.map { |d| r1(atot[smonths.index(d)] / atot[smonths.index(base)] * 100, 0) },
    idx_tokens: common.map { |d| r1(tokm[d] / tokm[base] * 100, 0) },
    us_share: ASST.map { |dm, nm| [nm, swb[[lm_sw, dm]].to_f > 0 && swus[[lm_sw, dm]] ? r1(swus[[lm_sw, dm]] / swb[[lm_sw, dm]] * 100, 0) : nil] },
    latest: lm_sw[0, 7],
    daily_labels: sdd, daily: sdaily.map { |r| r["domain"] }.uniq.select { |dm| ASST.key?(dm) }.map { |dm| { name: ASST[dm] || dm, data: roll7.(dm) } }
  }
  ai = ->(back) { atot[-1] / atot[-1 - back] - 1 }
  tk = ->(d0) { tokm[lm_sw] && tokm[d0] ? tokm[lm_sw] / tokm[d0] : nil }
  d6 = smonths[-7]
  WEBT = { visits_b: r1(atot[-1] / 1e9, 1), m6: r1(ai.(6) * 100, 0), yoy: r1(ai.(12) * 100, 0), tok_x6: tk.(d6) && r1(tk.(d6), 1),
           month: Date.parse(lm_sw).strftime("%b %Y"), since: Date.parse(d6).strftime("%b"),
           gpt_yoy: r1((swb[[lm_sw, "chatgpt.com"]] / swb[[smonths[-13], "chatgpt.com"]] - 1) * 100, 0),
           claude_x: r1(swb[[lm_sw, "claude.ai"]] / swb[[smonths[-13], "claude.ai"]], 1) }
end

# ---------- Consumer usage: AI assistant mobile apps (Sensor Tower exports; sensortower.rb) ----------
stm = csv('st_monthly')
D[:apps_st] = nil
unless stm.empty?
  APP_ORDER = ['ChatGPT', 'Gemini', 'Claude', 'Microsoft Copilot (incl. M365 app)', 'DeepSeek', 'Meta AI', 'Grok', 'Perplexity'].freeze
  stmo = stm.map { |r| r['month'] }.uniq.sort
  sget2 = stm.map { |r| [[r['app'], r['month']], r] }.to_h
  ser = ->(field, div, nd) { APP_ORDER.map { |a| { name: a, data: stmo.map { |m| (x = sget2[[a, m]]) && x[field].to_s != '' ? r1(x[field].to_f / div, nd) : nil } } } }
  dd = csv('st_dau_daily')
  ddates = dd.map { |r| r['date'] }.uniq.sort
  dmap = dd.map { |r| [[r['app'], r['date']], r['dau'].to_f] }.to_h
  roll7d = ->(a) { v = ddates.map { |d| dmap[[a, d]] }; v.each_index.map { |i| w = v[[0, i - 6].max..i].compact; i < 6 || w.empty? ? nil : r1(w.sum / w.size / 1e6, 1) } }
  D[:apps_st] = { labels: stmo, mau: ser.('mau', 1e6, 0), downloads: ser.('downloads', 1e6, 1), revenue: ser.('revenue_usd', 1e6, 1),
                  dau_labels: ddates, dau: %w[ChatGPT Gemini Claude].map { |a| { name: a, data: roll7d.(a) } } }
  lm = stmo.last; ly = (Date.parse(lm + '-01') << 12).strftime('%Y-%m')
  g = ->(a, f) { x = sget2[[a, lm]]; y = sget2[[a, ly]]; x && y && y[f].to_f > 0 ? x[f].to_f / y[f].to_f : nil }
  APPT = { month: Date.parse(lm + '-01').strftime('%b %Y'), gpt_mau_b: r1(sget2[['ChatGPT', lm]]['mau'].to_f / 1e9, 2), gpt_mau_yoy: ((g.('ChatGPT', 'mau') - 1) * 100).round,
           gpt_rev_m: sget2[['ChatGPT', lm]]['revenue_usd'].to_f / 1e6, gpt_rev_yoy: ((g.('ChatGPT', 'revenue_usd') - 1) * 100).round,
           claude_mau_m: (sget2[['Claude', lm]]['mau'].to_f / 1e6).round, claude_x: g.('Claude', 'mau') && g.('Claude', 'mau').round(1),
           claude_rev_m: (sget2[['Claude', lm]]['revenue_usd'].to_f / 1e6).round }
end

# ---------- Users x usage per user (users_intensity.rb) ----------
uis = csv('users_intensity_split')
D[:usplit] = nil
unless uis.empty?
  mlab = ->(m) { Date.parse(m + '-01').strftime('%b-%y') }
  pick = uis.select { |r| r['lens'] != 'OpenRouter' } + uis.select { |r| r['lens'] == 'OpenRouter' && r['window'] == '6m' }
  D[:usplit] = {
    labels: pick.map { |r| "#{r['lab']} #{r['lens'] == 'OpenRouter' ? '(OpenRouter)' : (r['lens'].include?('estimate') ? '(est.)' : '(company)')} #{mlab.(r['from'])}→#{mlab.(r['to'])}" },
    tokens: pick.map { |r| r['tokens_x'].to_f }, reach: pick.map { |r| r['consumer_reach_x'].to_f }, per_user: pick.map { |r| r['tokens_per_user_x'].to_f },
    rows: uis.map { |r| [r['lens'], "#{mlab.(r['from'])}→#{mlab.(r['to'])}", r['lab'], "#{r['tokens_x']}x", "#{r['consumer_reach_x']}x", "#{r['tokens_per_user_x']}x",
                         r['share_of_growth_from_reach_pct'] && "#{r['share_of_growth_from_reach_pct']}%", r['ramp_adoption_x'].to_s == '' ? nil : "#{r['ramp_adoption_x']}x"] }
  }
  cg = ->(lab) { uis.find { |r| r['lens'].start_with?('Company') && r['lab'] == lab } }
  UIT = { g: cg.('Google'), o: cg.('OpenAI'), a: cg.('Anthropic') }
end

# ---------- Deeper trends behind the note (added 10-Dec-2026) ----------
D[:deep] = {}
begin
  soai = JSON.parse(File.read(File.join(TU::ROOT, 'inputs', 'openrouter_state_of_ai_2026.json')))
  wf = soai['chart_data'].find { |c| c['id'] == 'III.2' }
  if wf
    D[:deep][:price_wf] = { start: [wf['start'][0], r1(wf['start'][1], 3)], end: [wf['end'][0], r1(wf['end'][1], 3)],
                            steps: wf['steps'].map { |n, v, note| [n, r1(v, 3), note] } }
  end
  age = soai['chart_data'].find { |c| c['id'] == 'II.8' }
  if age
    D[:deep][:model_age] = { labels: age['x'], series: age['series'].map { |s| { name: s['name'], data: age['x'].map { |m| (p = s['pts'].find { |x| x[0] == m }) ? r1(p[1] * 100, 1) : nil } } } }
  end
rescue => e
  warn "deep trends (State of AI): #{e.message[0, 80]}"
end
# Ramp: monthly business token volume vs spend vs implied price (index, Nov-2025 = 100)
rwm = csv('ramp_token_volume_spend_weekly').select { |r| r['dimension_type'] == 'maker' }
unless rwm.empty?
  wk = Hash.new(0.0); rwm.each { |r| wk[[r['metric_key'], r['period_start']]] += r['metric_value'].to_f }
  mo = Hash.new { |h, k| h[k] = [] }
  wk.each { |(m, w), v| mo[[m, w[0, 7]]] << v }
  mths = mo.keys.map(&:last).uniq.sort
  mths.pop if mths.last && mo[['token_spend', mths.last]].size < 3 # drop a month with <3 weeks
  avg = ->(m, k) { a = mo[[m, k]]; a.empty? ? nil : a.sum / a.size }
  base = '2025-11'
  if avg.('token_volume', base) && avg.('token_spend', base)
    vol = mths.map { |k| avg.('token_volume', k) / avg.('token_volume', base) * 100 }
    spd = mths.map { |k| avg.('token_spend', k) / avg.('token_spend', base) * 100 }
    D[:deep][:ramp_elastic] = { labels: mths, volume: vol.map { |v| r1(v, 0) }, spend: spd.map { |v| r1(v, 0) }, price: vol.each_index.map { |i| r1(spd[i] / vol[i] * 100, 0) } }
  end
end
# Personal agents (Hermes family, OpenClaw) vs coding agents, OpenRouter coding-app ranking, weekly
ocw = csv('or_coding_apps_weekly')
unless ocw.empty?
  pw = Hash.new(0.0); cw2 = Hash.new(0.0)
  ocw.each { |r| (r['app_name'] =~ /Hermes|OpenClaw/i ? pw : cw2)[r['week_start']] += r['total_tokens'].to_f }
  ws = (pw.keys + cw2.keys).uniq.sort.select { |w| w >= '2025-06-01' }
  D[:deep][:agents2] = { labels: ws, personal: ws.map { |w| r1(pw[w] / 1e12, 2) }, coding: ws.map { |w| r1(cw2[w] / 1e12, 2) } }
end
# Weekend / weekday token ratio by month (official daily totals) + agentic share of tokens (State of AI)
odt = csv('or_rankings_daily_all_totals')
unless odt.empty?
  bym = Hash.new { |h, k| h[k] = { we: [], wd: [] } }
  odt.each { |r| d = Date.parse(r['date']); bym[d.strftime('%Y-%m')][(d.saturday? || d.sunday?) ? :we : :wd] << r['total_tokens'].to_f }
  ms = bym.keys.sort.select { |m| !bym[m][:we].empty? && !bym[m][:wd].empty? }
  ag = csv('or_soai_monthly').select { |r| r['metric'] == 'agentic_share_tokens' && r['series'] == 'all' }.map { |r| [r['month'], r['value'].to_f] }.to_h
  D[:deep][:weekend] = { labels: ms, ratio: ms.map { |m| r1(bym[m][:we].sum / bym[m][:we].size / (bym[m][:wd].sum / bym[m][:wd].size) * 100, 0) },
                         agentic: ms.map { |m| ag[m] && r1(ag[m] * 100, 0) }, partial: ms.last == TU::TODAY.strftime('%Y-%m') }
end
# OpenAI: API tokens (OpenRouter) vs consumer usage (Sensor Tower app DAU, Similarweb web visits, in-app revenue), QoQ
qn = ->(m) { y, mm = m.split('-').map(&:to_i); "Q#{(mm - 1) / 3 + 1}-#{y % 100}" }
seg = csv('ddog_segments_quarterly').select { |r| r['segment'] == 'OpenAI' }.map { |r| [r['quarter'], r['qoq_pct'].to_f] }.to_h
qa = Hash.new { |h, k| h[k] = Hash.new { |hh, kk| hh[kk] = [] } }
csv('similarweb_monthly').select { |r| r['country'] == 'Worldwide' && r['domain'] == 'chatgpt.com' }.each { |r| qa[qn.(r['date'][0, 7])][:web] << r['visits'].to_f }
csv('st_dau_daily').select { |r| r['app'] == 'ChatGPT' }.each { |r| qa[qn.(r['date'][0, 7])][:dau] << r['dau'].to_f }
csv('st_monthly').select { |r| r['app'] == 'ChatGPT' }.each { |r| qa[qn.(r['month'])][:rev] << r['revenue_usd'].to_f }
oq = %w[Q1-26 Q2-26 Q3-26 Q4-26]
qg = ->(f) { oq.each_cons(2).map { |a, b| x = qa[a][f]; y = qa[b][f]; x.empty? || y.empty? ? nil : r1(((y.sum / y.size) / (x.sum / x.size) - 1) * 100, 0) } }
D[:deep][:oai_split] = { labels: oq[1..], api: oq[1..].map { |q| seg[q] && r1(seg[q], 0) }, dau: qg.(:dau), web: qg.(:web), rev: qg.(:rev) }

# ---------- Deeper trends, part 2: what drives incremental tokens (added 10-Dec-2026) ----------
lwk = csv('lab_weekly_spliced')
unless lwk.empty?
  lw2 = Hash.new { |h, k| h[k] = Hash.new(0.0) }
  lwk.each { |r| lw2[r['week_start']][r['author']] += r['tokens'].to_f }
  west = %w[anthropic openai google x-ai meta-llama mistralai amazon nvidia]
  # contribution by lab to the weekly increase, 3 weeks of early Aug vs 3 complete weeks of late Nov (w/c 16-Nov Tencent spike excluded)
  aug = %w[2026-08-03 2026-08-10 2026-08-17]; nov = %w[2026-11-09 2026-11-23 2026-11-30]
  if (aug + nov).all? { |w| lw2.key?(w) }
    av2 = ->(a, ws) { ws.sum { |w| lw2[w][a] } / ws.size }
    dt = av2.('TOTAL', nov) - av2.('TOTAL', aug)
    labs = (lw2.values.flat_map(&:keys).uniq - ['TOTAL'])
    con = labs.map { |a| [NICE[a] || a, av2.(a, nov) - av2.(a, aug)] }.sort_by { |_, v| -v }
    top = con.first(8); rest = con.drop(8).sum { |_, v| v }
    D[:deep][:contrib] = { labels: top.map(&:first) + ['All others'], tw: (top.map(&:last) + [rest]).map { |v| r1(v / 1e12, 1) },
                           pct: (top.map(&:last) + [rest]).map { |v| r1(v / dt * 100, 0) }, from: r1(av2.('TOTAL', aug) / 1e12, 0), to: r1(av2.('TOTAL', nov) / 1e12, 0) }
  end
  # headline vs core, monthly average weekly tokens from Mar-2026
  mo2 = Hash.new { |h, k| h[k] = { tot: [], core: [], west: [] } }
  lw2.keys.sort.each do |w|
    next if w < '2026-01-01'
    v = lw2[w]; mo2[w[0, 7]][:tot] << v['TOTAL']; mo2[w[0, 7]][:core] << v['TOTAL'] - v['deepseek'] - v['tencent']; mo2[w[0, 7]][:west] << west.sum { |a| v[a] }
  end
  mk2 = mo2.keys.sort
  D[:deep][:core] = { labels: mk2, total: mk2.map { |m| r1(mo2[m][:tot].sum / mo2[m][:tot].size / 1e12, 1) },
                      core: mk2.map { |m| r1(mo2[m][:core].sum / mo2[m][:core].size / 1e12, 1) }, west: mk2.map { |m| r1(mo2[m][:west].sum / mo2[m][:west].size / 1e12, 1) } }
end
# December: daily tokens for DeepSeek V4.1 Flash, the rest of DeepSeek, Tencent, Western labs, everyone else (from 3-Nov)
old = csv('or_lab_daily')
omd = csv('or_model_daily')
unless old.empty?
  westd = %w[anthropic openai google x-ai meta-llama mistralai amazon nvidia]
  dd2 = old.map { |r| r['date'] }.uniq.sort
  by = Hash.new { |h, k| h[k] = Hash.new(0.0) }
  old.each { |r| g = r['author'] == 'deepseek' ? 'ds' : (r['author'] == 'tencent' ? 'tc' : (westd.include?(r['author']) ? 'west' : 'other')); by[g][r['date']] += r['total_tokens'].to_f }
  flash = Hash.new(0.0); omd.each { |r| flash[r['date']] += r['total_tokens'].to_f if r['model_clean'].to_s.include?('deepseek-v4.1-flash') }
  D[:deep][:dec] = { labels: dd2, flash: dd2.map { |d| r1(flash[d] / 1e12, 2) }, ds_other: dd2.map { |d| r1((by['ds'][d] - flash[d]) / 1e12, 2) },
                     tc: dd2.map { |d| r1(by['tc'][d] / 1e12, 2) }, west: dd2.map { |d| r1(by['west'][d] / 1e12, 2) }, other: dd2.map { |d| r1(by['other'][d] / 1e12, 2) } }
end
# Requests vs size of request vs fresh (non-cached) tokens per request, State of AI weekly
sw2 = csv('or_soai_weekly').select { |r| r['tokens'].to_s != '' && r['requests'].to_s != '' && r['cached_share_agentic'].to_s != '' }
unless sw2.empty?
  rows2 = sw2.map do |r|
    t = r['tokens'].to_f; q = r['requests'].to_f
    parts = [%w[agentic_tokens cached_share_agentic], %w[mixed_tokens cached_share_mixed], %w[human_tokens cached_share_human]].map { |a, c| [r[a].to_f, r[c].to_f] }
    tt = parts.sum(&:first); cs = tt > 0 ? parts.sum { |x, c| x * c } / tt : nil
    [r['week_start'], q, t / q, cs && t / q * (1 - cs * 0.98)]
  end
  b0 = rows2.first
  D[:deep][:reqsplit] = { labels: rows2.map(&:first), requests: rows2.map { |x| r1(x[1] / b0[1] * 100, 0) }, per_req: rows2.map { |x| r1(x[2] / b0[2] * 100, 0) },
                          fresh: rows2.map { |x| x[3] && b0[3] ? r1(x[3] / b0[3] * 100, 0) : nil }, base: b0[0],
                          per_req_k: [r1(b0[2] / 1e3, 1), r1(rows2.last[2] / 1e3, 1)], fresh_k: [b0[3] && r1(b0[3] / 1e3, 1), rows2.last[3] && r1(rows2.last[3] / 1e3, 1)] }
end
# Agent-marked PRs (Amplifying, all agents) vs coding-app tokens on OpenRouter; tokens per PR
apr = csv('amplifying_agent_prs_weekly'); ocw2 = csv('or_coding_apps_weekly')
unless apr.empty? || ocw2.empty?
  prw = Hash.new(0.0); apr.each { |r| prw[r['week_ending']] += r['prs'].to_f }
  ctw = Hash.new(0.0); ocw2.each { |r| ctw[r['week_start']] += r['total_tokens'].to_f }
  wke = prw.keys.sort.select { |we| we >= '2026-01-04' && ctw[(Date.parse(we) - 6).iso8601] > 0 && prw[we] > 0 }
  D[:deep][:prs] = { labels: wke, prs: wke.map { |we| r1(prw[we] / 1e6, 2) }, tokens: wke.map { |we| r1(ctw[(Date.parse(we) - 6).iso8601] / 1e12, 1) },
                     per_pr: wke.map { |we| r1(ctw[(Date.parse(we) - 6).iso8601] / prw[we] / 1e6, 1) } }
end

# ---------- Industry context (Gartner / IDC, licensed - internal use) ----------
D[:industry] = nil
gv = csv('gartner_vendor_share')
iv = csv('idc_vendor_share')
ga = csv('gartner_ai_spending')
unless gv.empty? && iv.empty? && ga.empty?
  gsum = ->(rs, y, v = nil) { rs.select { |x| x['year'] == y && (v.nil? || x['vendor'] == v) }.sum { |x| x['ww_usd_m'].to_f } }
  ggr = ->(rs, v) { a = gsum.(rs, '2024', v); b = gsum.(rs, '2025', v); a > 0 ? r1((b / a - 1) * 100) : nil }
  gob = gv.select { |x| x['market'] == 'ITOM' && x['category'] == 'Observability Platforms' }
  iitom = iv.select { |x| x['market'] =~ /Operations/ }
  ivr = ->(v) { (x = iitom.find { |y| y['vendor'] == v }) && x['growth_pct'] && r1(x['growth_pct'].to_f) }
  ish = ->(v) { (x = iitom.find { |y| y['vendor'] == v }) && r1(x['share_pct'].to_f) }
  obs = ['Datadog', 'Dynatrace', 'Cisco', 'New Relic', 'Elastic', 'Grafana Labs', 'Broadcom']
  obs_rows = obs.map { |v| { name: v == 'Cisco' ? 'Cisco (incl. Splunk)' : v, idc_g: ivr.(v), gartner_g: ggr.(gob, v), idc_share: ish.(v),
                             gartner_share: gob.empty? ? nil : r1(gsum.(gob, '2025', v) / gsum.(gob, '2025') * 100) } }
  obs_rows << { name: 'Market', idc_g: ivr.('Total'), gartner_g: ggr.(gob, nil), idc_share: 100, gartner_share: 100 }
  gsec = gv.select { |x| x['market'] == 'Security Software' }
  sec = [['CrowdStrike', 'CRWD'], ['Okta', 'OKTA'], ['Palo Alto Networks', 'PANW'], ['Zscaler', 'ZS'], ['SentinelOne', 'S'], ['Microsoft', 'MSFT']]
  sec_rows = sec.map { |v, t| { name: "#{v} (#{t})", rev_b: r1(gsum.(gsec, '2025', v) / 1000, 2), g: ggr.(gsec, v) } } +
             [{ name: 'Market', rev_b: r1(gsum.(gsec, '2025') / 1000, 1), g: ggr.(gsec, nil) }]
  ed = ga.map { |x| x['edition'] }.max
  gae = ga.select { |x| x['edition'] == ed }
  ayrs = gae.map { |x| x['year'] }.uniq.sort
  mk = gae.group_by { |x| x['market'] }.map { |m, rs| [m, rs] }.sort_by { |_, rs| -rs.select { |x| x['year'] == ayrs.last }.sum { |x| x['spending_usd_m'].to_f } }
  top = mk.first(4)
  rest = mk.drop(4).flat_map(&:last)
  ai_series = top.map { |m, rs| { name: m, data: ayrs.map { |y| r1(rs.select { |x| x['year'] == y }.sum { |x| x['spending_usd_m'].to_f } / 1000, 0) } } } +
              [{ name: 'Other AI software & models', data: ayrs.map { |y| r1(rest.select { |x| x['year'] == y }.sum { |x| x['spending_usd_m'].to_f } / 1000, 0) } }]
  fm26 = gae.select { |x| x['year'] == '2026' && x['segment'] == 'Foundation GenAI models' }.sum { |x| x['spending_usd_m'].to_f } / 1000
  an_ytd = %w[2026-03-31 2026-06-30 2026-09-30].sum { |q| sec_q = csv('../inputs/anthropic_quarterly_revenue_sec').find { |x| x['quarter_end'] == q }; sec_q ? sec_q['revenue_usd_m'].to_f / 1000 : 0 }
  D[:industry] = { obs: obs_rows, sec: sec_rows, ai_labels: ayrs, ai_series: ai_series, ai_edition: ed, fm26: r1(fm26, 1), an_ytd: r1(an_ytd, 1) }
  dd = obs_rows.find { |x| x[:name] == 'Datadog' }
  mkt = obs_rows.last
  INDT = "Datadog is taking observability share: 2025 revenue grew #{format('%+.0f', dd[:idc_g].to_f)}% per IDC (market #{format('%+.0f', mkt[:idc_g].to_f)}%) and #{format('%+.0f', dd[:gartner_g].to_f)}% in Gartner's observability-platforms category (market #{format('%+.0f', mkt[:gartner_g].to_f)}%). Gartner's 2026 foundation-model spend ($#{fm26.round}B) is below Anthropic's Q1-Q3 revenue alone ($#{an_ytd.round(1)}B), so analyst forecasts lag the token data."
end

# ---------- AWS SSO web metric (DDOG traditional-customer signal; scrapers/aws_sso.rb) ----------
aw = csv('aws_sso_weekly')
D[:aws] = nil
unless aw.empty?
  qk = aw.map { |r| [r['year'].to_i, r['quarter'].to_i] }.uniq.sort
  cur = qk.last
  prev = cur[1] == 1 ? [cur[0] - 1, 4] : [cur[0], cur[1] - 1]
  chart = lambda do |(y, q)|
    yrs = qk.select { |_, qq| qq == q }.map(&:first).last(3)
    cur_rows = aw.select { |r| r['year'].to_i == y && r['quarter'].to_i == q }
    n = yrs.map { |yy| aw.count { |r| r['year'].to_i == yy && r['quarter'].to_i == q } }.max
    n = [n, 13].min if q == 4 # like the note: stop before the Christmas weeks
    labels = (1..n).map { |i| (x = cur_rows.find { |r| r['week_no'].to_i == i }) ? "Wk #{i} (#{Date.parse(x['week_start']).strftime('%b %-d')})" : "Wk #{i}" }
    { q: q, title: "Q#{q}: % vs Q#{q == 1 ? 4 : q - 1} average", labels: labels,
      series: yrs.map { |yy| { name: yy.to_s, data: (1..n).map { |i| (x = aw.find { |r| r['year'].to_i == yy && r['quarter'].to_i == q && r['week_no'].to_i == i }) ? r1(x['pct_vs_prior_q'].to_f) : nil } } } }
  end
  # one chart per calendar quarter (each overlays every year we have), current quarter first
  qorder = (0..3).map { |k| ((cur[1] - 1 - k) % 4) + 1 }
  by_q = qorder.map { |q| chart.(qk.select { |_, qq| qq == q }.last) }
  est = aw.select { |r| r['baseline_note'].to_s != '' }.map { |r| "#{r['year']}-Q#{r['quarter']}" }.uniq
  tl = aw.sort_by { |r| r['week_start'] }.reject { |r| r['week_no'].to_i > 13 } # weeks 14-15 overlap the next quarter
  D[:aws] = { cur: chart.(cur), prev: chart.(prev), by_q: by_q, est: est,
              tl_labels: tl.map { |r| r['week_start'] }, tl_q: tl.map { |r| "Q#{r['quarter']}-#{r['year'].to_s[2, 2]}" },
              tl_data: tl.map { |r| r1(r['pct_vs_prior_q'].to_f) } }
  cw = aw.select { |r| r['year'].to_i == cur[0] && r['quarter'].to_i == cur[1] }.sort_by { |r| r['week_no'].to_i }
  ly = aw.select { |r| r['year'].to_i == cur[0] - 1 && r['quarter'].to_i == cur[1] }.map { |r| [r['week_no'].to_i, r['pct_vs_prior_q'].to_f] }.to_h
  l3 = cw.last(3)
  a_now = l3.sum { |r| r['pct_vs_prior_q'].to_f } / l3.size
  a_ly = l3.map { |r| ly[r['week_no'].to_i] }.compact
  a_ly = a_ly.empty? ? nil : a_ly.sum / a_ly.size
  drop = cw.each_cons(2).map { |a, b| [b['pct_vs_prior_q'].to_f - a['pct_vs_prior_q'].to_f, b['week_start']] }.min_by(&:first)
  AWST = "AWS SSO web metric (Datadog's traditional-customer signal): the last 3 complete weeks of Q#{cur[1]} average #{format('%+.0f', a_now)}% vs the Q#{prev[1]} average" +
         (a_ly ? ", vs #{format('%+.0f', a_ly)}% in the same weeks a year ago" : '') + '.' +
         (drop && drop[0] < -10 ? " Caution: awsapps.com visits stepped down abruptly from the week of #{Date.parse(drop[1]).strftime('%b %-d')} (#{drop[0].round}pt) with no matching move in other AWS domains - possibly a measurement change; check before relying on it." : '')
end

# ---------- Status ----------
lastv = ->(n, f) { csv(n).map { |r| r[f] }.compact.max }
D[:status] = [
  ['OpenRouter official daily totals', lastv.('or_rankings_daily_all_totals', 'date')],
  ['OpenRouter weekly authors / open-closed', lastv.('or_weekly_author_tokens', 'week_start')],
  ['OpenRouter per-model daily activity', lastv.('or_model_daily', 'date')],
  ['OpenRouter provider routing', lastv.('or_provider_daily', 'date')],
  ['OpenRouter coding apps', lastv.('or_coding_apps_weekly', 'week_start')],
  ['Vercel AI Gateway', lastv.('vercel_open_closed_daily', 'date')],
  ['Ramp adoption / spend (monthly)', lastv.('ramp_adoption_overall', 'date_month')],
  ['Ramp token data (weekly)', lastv.('ramp_token_types_weekly', 'period_start')],
  ['Amplifying agent PRs', lastv.('amplifying_agent_prs_weekly', 'week_ending')],
  ['npm downloads', lastv.('npm_weekly', 'week_start')],
  ['AWS SSO web metric (Similarweb awsapps.com)', lastv.('aws_sso_weekly', 'week_start') ? "week of #{lastv.('aws_sso_weekly', 'week_start')}" : 'not loaded'],
  ['Gartner / IDC (manual download)', (x = lastv.('gartner_ai_spending', 'edition')) ? "Gartner #{x} forecasts; 2025 vendor shares" : 'not loaded'],
  ['Similarweb web traffic (manual export)', (x = lastv.('similarweb_monthly', 'date')) ? "#{x[0, 7]} monthly; #{lastv.('similarweb_daily', 'date')} daily" : 'not loaded']
]
qa = csv('_qa_log').select { |r| r['run_date'] == today.iso8601 }.group_by { |r| [r['source'], r['check']] }.map { |_, rs| rs.last } # latest result per check (a rerun that passes clears an earlier failure)
D[:qa] = { pass: qa.count { |r| r['result'] == 'PASS' }, fail: qa.count { |r| r['result'] == 'FAIL' }, fails: qa.select { |r| r['result'] == 'FAIL' }.map { |r| "#{r['source']}: #{r['check']}" }.first(5) }

# ---------- Week-to-date estimate ("This week (est.)") ----------
# Estimate for the current, incomplete week = last complete week x (this week so far / same weekdays last week).
# Comparing like-for-like weekdays avoids the weekend dip distorting a simple run-rate. Shown only when at
# least one day of the new week has data; never used in growth calculations.
# WTD_TEST_THROUGH=YYYY-MM-DD pretends the data ends on that date (to preview mid-week behaviour).
wtd_through = ENV['WTD_TEST_THROUGH'] ? Date.parse(ENV['WTD_TEST_THROUGH']) : last_day
cw = TU.week_start(wtd_through)
if ENV['WTD_TEST_THROUGH']
  { weekly: %i[tokens_t], ddog: %i[tokens_t vs_q], openclosed: %i[open_t closed_t open_share] }.each do |k, fields|
    keep = D[k][:labels].each_index.select { |i| D[k][:labels][i] < cw.iso8601 }
    D[k][:labels] = keep.map { |i| D[k][:labels][i] }
    fields.each { |f| D[k][f] = keep.map { |i| D[k][f][i] } }
  end
end
ndays = (wtd_through - cw).to_i + 1
D[:wtd] = nil
if ndays.between?(1, 6)
  dmap = daily.to_h
  rng = ->(start, n) { (0...n).map { |i| (start + i).iso8601 } }
  this_days = rng.(cw, ndays)
  prev_days = rng.(cw - 7, ndays)
  prev_week = rng.(cw - 7, 7)
  sum = ->(m, ds) { ds.sum { |d| m[d].to_f } }
  ratio = sum.(dmap, prev_days) > 0 ? sum.(dmap, this_days) / sum.(dmap, prev_days) : nil
  est_total = ratio && sum.(dmap, prev_week) * ratio
  # OpenAI + Anthropic (official daily top-50 models by author)
  oad = Hash.new(0.0)
  rd.each { |r| oad[r['date']] += r['total_tokens'].to_f if %w[openai anthropic].include?(r['author']) && r['date'] >= (cw - 7).iso8601 }
  oa_ratio = sum.(oad, prev_days) > 0 ? sum.(oad, this_days) / sum.(oad, prev_days) : nil
  prev_wk_label = (cw - 7).iso8601
  oa_prev_week = oa[prev_wk_label] # author-chart weekly value for last complete week (same series as the chart)
  oa_est = oa_ratio && oa_prev_week && oa_prev_week * oa_ratio
  q_ago = oa[(cw - 91).iso8601]
  # open vs closed (per-model daily activity)
  opd = op.transform_values { |r| r['total_tokens'].to_f }
  cld = cl.transform_values { |r| r['total_tokens'].to_f }
  o_ratio = sum.(opd, prev_days) > 0 ? sum.(opd, this_days) / sum.(opd, prev_days) : nil
  c_ratio = sum.(cld, prev_days) > 0 ? sum.(cld, this_days) / sum.(cld, prev_days) : nil
  ocl = D[:openclosed][:labels]
  oi = ocl.index(prev_wk_label)
  o_est = o_ratio && oi && D[:openclosed][:open_t][oi] * o_ratio
  c_est = c_ratio && oi && D[:openclosed][:closed_t][oi] * c_ratio
  names = this_days.map { |d| Date.parse(d).strftime('%a') }
  D[:wtd] = {
    week: cw.iso8601, days: ndays, through: wtd_through.iso8601, basis: "#{names.first}–#{names.last}",
    tokens_t: est_total && r1(est_total / 1e12), tokens_vs_prev: ratio && r1((ratio - 1) * 100),
    oa_t: oa_est && r1(oa_est / 1e12), oa_vs_q: oa_est && q_ago && q_ago > 0 ? r1((oa_est / q_ago - 1) * 100, 0) : nil,
    oa_vs_prev: oa_ratio && r1((oa_ratio - 1) * 100),
    open_t: o_est && r1(o_est, 1), closed_t: c_est && r1(c_est, 1),
    open_share: o_est && c_est && (o_est + c_est) > 0 ? r1(o_est / (o_est + c_est) * 100) : nil
  }
end

# ---------- sparklines for KPI cards (last ~12 points) ----------
spark_week = weekly.last(12).map { |_, v| r1(v / 1e12) }
spark_month = complete_months.last(12).map { |_, v, _| r1(v / 1e12) }
spark_ddog = D[:ddog][:vs_q].last(12)
spark_open = D[:openclosed][:open_share].last(12)
spark_cache = D[:cache][:cached_pct].last(14)
spark_adopt = D[:ramp_adopt][:overall].last(12)
rr_an = harm.select { |r| r['lab'] == 'Anthropic' }.sort_by { |r| r['period_end'] }.map { |r| r['reported_usd_bn'].to_f }
cc_share = apw.last(12).map { |w| t = ap.select { |r| r['week_ending'] == w }.sum { |r| r['prs'].to_f }; x = (apb[[w, 'Claude Code']] || []).first; x && t > 0 ? r1(x['prs'].to_f / t * 100) : nil }
fmt_int = ->(v) { v.round.to_s.reverse.scan(/\d{1,3}/).join(',').reverse }

K = [
  { t: 'OpenRouter tokens / week', v: "#{k_week[:value].round}T", s: k_week[:label], d: "#{format('%+.0f', k_week[:vs4])}% vs prior 4 wks", up: k_week[:vs4] >= 0, sp: spark_week },
  { t: "Monthly tokens (#{k_month[:label]})", v: "#{fmt_int.(k_month[:value])}T", s: 'OpenRouter official totals', d: "#{format('%+.0f', k_month[:mom])}% MoM", up: k_month[:mom] >= 0, sp: spark_month },
  { t: 'OpenAI + Anthropic vs. last quarter', v: "#{format('%+d', k_ddog[:value])}%", s: "same week, 13 wks earlier (#{k_ddog[:label]})", d: 'DDOG "Born in AI" signal', up: k_ddog[:value] >= 0, sp: spark_ddog },
  { t: 'Open-weight share of tokens', v: "#{k_open[:value]}%", s: "OpenRouter, #{k_open[:label]}", d: "#{format('%+d', k_open[:chg])} pts vs 13 wks ago", up: nil, sp: spark_open },
  { t: 'Input tokens served from cache', v: "#{k_cache[:value]}%", s: k_cache[:label], d: 'text models, OpenRouter', up: nil, sp: spark_cache },
  { t: 'US businesses paying for AI', v: "#{k_adopt[:value]}%", s: "Ramp, #{k_adopt[:label]}", d: "#{format('%+.1f', k_adopt[:yoy])} pts YoY", up: k_adopt[:yoy] >= 0, sp: spark_adopt },
  { t: 'Anthropic run-rate revenue', v: "$#{k_rev['reported_usd_bn'].to_f.round}B", s: "as of #{k_rev['period_end']}",
    d: k_rev['verification'].to_s =~ /EDGAR/i ? 'SEC filing (verified)' : k_rev['verification'].to_s[0, 30], up: nil, sp: rr_an },
  { t: 'Claude Code share of agent PRs', v: "#{k_cc[:value]}%", s: "Amplifying, #{k_cc[:label]}", d: 'public GitHub PRs', up: nil, sp: cc_share }
]

# ---------- auto-generated key takeaways (plain English, refreshed each run) ----------
moms = complete_months.last(4).each_cons(2).map { |x, y| ((y[1] / x[1] - 1) * 100).round }
mnames = complete_months.last(3).map { |m, _, _| Date.parse(m + '-01').strftime('%b') }
ddog_peak = D[:ddog][:vs_q].last(13).compact.max
ddog_peak_w = D[:ddog][:labels][D[:ddog][:vs_q].rindex(ddog_peak)]
aug = D[:openclosed][:labels].each_index.select { |i| D[:openclosed][:labels][i].start_with?('2026-08') }
rec = D[:openclosed][:labels].each_index.to_a.last(4)
avg = ->(arr, idx) { idx.sum { |i| arr[i].to_f } / [idx.size, 1].max }
d_open = avg.(D[:openclosed][:open_t], rec) - avg.(D[:openclosed][:open_t], aug)
d_closed = avg.(D[:openclosed][:closed_t], rec) - avg.(D[:openclosed][:closed_t], aug)
open_inc = d_open + d_closed > 0 ? (d_open / (d_open + d_closed) * 100).round : nil
bp = D[:ramp_price][:series].find { |x| x[:name].start_with?('All') }[:data].compact
price_chg = bp.size > 90 ? ((bp.last / bp[-91] - 1) * 100).round : nil
tops = D[:labshare][:series].reject { |x| x[:name] == 'Others' }.map { |x| [x[:name], x[:data].last.to_f] }.sort_by { |_, v| -v }.first(3)
TAKE = [
  "Token growth has not plateaued: OpenRouter processed #{fmt_int.(k_month[:value])}T tokens in #{k_month[:label]}, with month-over-month growth of #{mnames.zip(moms).map { |m, g| "#{format('%+d', g)}% (#{m})" }.join(', ')}.",
  "The DDOG signal is still strong but cooling: OpenAI + Anthropic tokens are #{format('%+d', k_ddog[:value])}% vs. the same week last quarter, down from a #{format('%+d', ddog_peak)}% peak (week of #{ddog_peak_w}).",
  "Open-weight models drive the growth: #{k_open[:value]}% of OpenRouter tokens#{open_inc ? ", and about #{open_inc}% of the increase since August" : ''}. Top labs by share: #{tops.map { |n, v| "#{n} #{v.round}%" }.join(', ')}.",
  "Usage is getting heavier, not just broader: #{k_cache[:value]}% of input tokens are cached context re-sent each turn, and most tokens now come from requests with 100K+ context.",
  "Corporate demand keeps broadening slowly: #{k_adopt[:value]}% of US businesses pay for AI (#{format('%+.1f', k_adopt[:yoy])} pts YoY)#{price_chg ? ", while the realized blended token price moved #{format('%+d', price_chg)}% over the last ~90 days (Ramp)" : ''}.",
  (D[:usplit] && UIT[:g] && UIT[:o] ? "Tokens per user are rising at every lab, and the more saturated a lab's reach, the more of its growth comes from heavier use per person. On the companies' own token counts, OpenAI's tokens grew #{UIT[:o]['tokens_x']}x (#{Date.parse(UIT[:o]['from'] + '-01').strftime('%b-%y')}→#{Date.parse(UIT[:o]['to'] + '-01').strftime('%b-%y')}) while ChatGPT's app + web reach grew #{UIT[:o]['consumer_reach_x']}x, so tokens per user rose #{UIT[:o]['tokens_per_user_x']}x. Google: tokens #{UIT[:g]['tokens_x']}x, Gemini reach #{UIT[:g]['consumer_reach_x']}x, per user #{UIT[:g]['tokens_per_user_x']}x. Anthropic still gets most of its growth from new users#{UIT[:a] ? " (Claude reach #{UIT[:a]['consumer_reach_x']}x vs. tokens #{UIT[:a]['tokens_x']}x, estimated)" : ''}." : nil),
  (D[:apps_st] ? "Mobile apps are still growing where web is flat: ChatGPT's app reached #{APPT[:gpt_mau_b]}B monthly users in #{APPT[:month]} (#{format('%+d', APPT[:gpt_mau_yoy])}% YoY) and $#{APPT[:gpt_rev_m].round}M of in-app revenue (#{format('%+d', APPT[:gpt_rev_yoy])}% YoY). Claude's app has #{APPT[:claude_mau_m]}M monthly users#{APPT[:claude_x] ? " (#{APPT[:claude_x]}x a year ago)" : ''} and $#{APPT[:claude_rev_m]}M of in-app revenue (Sensor Tower)." : nil),
  (D[:web] ? "#{WEBT[:m6] < 10 ? 'Consumer chat usage is flattening while tokens compound': 'Consumer chat usage is growing far more slowly than tokens'}: AI-assistant websites drew #{WEBT[:visits_b]}B visits in #{WEBT[:month]} (#{format('%+d', WEBT[:m6])}% since #{WEBT[:since]}, #{format('%+d', WEBT[:yoy])}% YoY) while OpenRouter tokens grew #{WEBT[:tok_x6]}x over the same months. ChatGPT web visits are #{format('%+d', WEBT[:gpt_yoy])}% YoY; claude.ai is up #{WEBT[:claude_x]}x." : nil),
  "Coding agents are concentrated: Claude Code accounts for #{k_cc[:value]}% of agent-marked GitHub PRs (#{k_cc[:label]}).",
  (D[:industry] ? INDT : nil),
  (D[:aws] ? AWST : nil),
  (D[:segs] ? SEGT : nil),
  (D[:soai] ? SOAIT : nil),
  (D[:cloud] ? CLOUDT : nil)
].compact
meta = { built: Time.now.strftime('%Y-%m-%d %H:%M'), through: last_day.iso8601, mtd: k_mtd }
html = File.read(File.join(__dir__, 'dashboard_template.html'))
html = html.sub('/*__CHARTJS__*/') { File.read(File.join(__dir__, 'vendor', 'chart.umd.min.js')) } # bundled so the page works offline / behind proxies
html = html.sub('/*__DATA__*/') { "const D = #{JSON.generate(D)};\nconst K = #{JSON.generate(K)};\nconst TAKE = #{JSON.generate(TAKE)};\nconst META = #{JSON.generate(meta)};" }
if ENV['WTD_TEST_THROUGH']
  banner = "<div style=\"background:#fff4d6;color:#5c4400;border:1px solid #e8c86a;border-radius:8px;padding:8px 12px;margin:0 0 14px;font-size:13px\"><b>PREVIEW</b> - simulates the dashboard as if data ended on #{ENV['WTD_TEST_THROUGH']} (mid-week), to show the week-to-date estimate. Only the three weekly charts are simulated; everything else is today's data. The real dashboard is index.html.</div>"
  html = html.sub('<div class="kpis" id="kpis"></div>') { banner + '<div class="kpis" id="kpis"></div>' }
end
File.write(File.join(OUTDIR, ENV['DASH_OUT'] || 'index.html'), html)
TU.qa('dashboard', 'dashboard built', true, "data through #{last_day}")
puts "dashboard/#{ENV['DASH_OUT'] || 'index.html'} written (data through #{last_day})"
