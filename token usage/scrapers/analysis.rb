# Computes the numbers behind each section of the token-usage note from clean/*.csv.
# Writes clean/_findings_numbers.json and prints a readable summary.
require_relative 'common'

R = {}
f = ->(x, d = 1) { x.nil? ? 'n/a' : format("%.#{d}f", x) }
pct = ->(x, d = 0) { x.nil? ? 'n/a' : format("%.#{d}f%%", x * 100) }
def wk(d) TU.week_start(Date.parse(d)) end

# ---------- 1. Overall OpenRouter token trend ----------
wt = TU.read_csv('or_weekly_total_tokens').select { |r| r['complete_week'] == 'true' }.map { |r| [r['week_start'], r['total_tokens'].to_f] }.to_h
weeks = wt.keys.sort
last4 = weeks.last(4).sum { |w| wt[w] } / 4
prev4 = weeks[-8..-5].sum { |w| wt[w] } / 4
R['or_weekly_last'] = { 'week' => weeks.last, 'tokens_T' => wt[weeks.last] / 1e12 }
R['or_4wk_avg_growth_vs_prior_4wk'] = last4 / prev4 - 1
# monthly: average weekly tokens by week-start month (normalised to 4.33 weeks)
mon = weeks.group_by { |w| w[0, 7] }.map { |m, ws| [m, ws.sum { |w| wt[w] } / ws.size * 30.4 / 7] }.to_h
ms = mon.keys.sort
R['or_monthly_T'] = ms.last(6).map { |m| [m, (mon[m] / 1e12).round(1)] }.to_h
R['or_mom'] = ms.each_cons(2).to_a.last(5).map { |a, b| [b, (mon[b] / mon[a] - 1).round(3)] }.to_h

# daily lab totals for Nov (complete month, per-model sum)
lab = TU.read_csv('or_lab_daily')
nov = lab.select { |r| r['date'].start_with?('2026-11') }
R['or_nov_total_T'] = nov.sum { |r| r['total_tokens'].to_f } / 1e12

# ---------- 2. Lab shares (author weekly) ----------
aw = TU.read_csv('or_weekly_author_tokens').select { |r| r['complete_week'] == 'true' }
share_in = lambda do |wks|
  t = Hash.new(0)
  aw.select { |r| wks.include?(r['week_start']) }.each { |r| t[r['series']] += r['value'].to_f }
  s = t.values.sum
  t.map { |k, v| [k, v / s] }.sort_by { |_, v| -v }.to_h
end
aug = weeks.select { |w| w.start_with?('2026-08') }
novw = weeks.select { |w| w.start_with?('2026-11') }
R['lab_share_aug'] = share_in.(aug).first(10).map { |k, v| [k, v.round(3)] }.to_h
R['lab_share_nov'] = share_in.(novw).first(10).map { |k, v| [k, v.round(3)] }.to_h

# ---------- 3. Datadog signal: OpenAI + Anthropic weekly tokens vs same week prior quarter ----------
oa = Hash.new(0)
aw.each { |r| oa[r['week_start']] += r['value'].to_f if %w[openai anthropic].include?(r['series']) }
sig = weeks.map { |w| p = (Date.parse(w) - 91).iso8601; oa[p].positive? && oa[w].positive? ? [w, (oa[w] / oa[p] - 1).round(3)] : nil }.compact
R['ddog_oai_anth_vs_minus1q'] = sig.last(10).to_h
R['oai_anth_weekly_T'] = weeks.last(8).map { |w| [w, (oa[w] / 1e12).round(1)] }.to_h

# ---------- 4. Open vs closed ----------
oc = TU.read_csv('or_weekly_open_closed').select { |r| r['complete_week'] == 'true' }.group_by { |r| r['week_start'] }
osh = oc.map { |w, rs| o = rs.find { |r| r['series'] == 'open' }['value'].to_f; c = rs.find { |r| r['series'] == 'closed' }['value'].to_f; [w, o / (o + c), o, c] }.sort
R['or_open_share_weekly'] = osh.last(14).map { |w, s, _, _| [w, s.round(3)] }.to_h
R['or_closed_weekly_T'] = osh.last(14).map { |w, _, _, c| [w, (c / 1e12).round(1)] }.to_h
R['or_open_weekly_T'] = osh.last(14).map { |w, _, o, _| [w, (o / 1e12).round(1)] }.to_h
# incremental tokens Aug -> Nov: how much came from open-weight
avg = ->(wks, i) { wks.sum { |w| (x = osh.find { |a| a[0] == w }) ? x[i] : 0 } / wks.size }
d_open = avg.(novw, 2) - avg.(aug, 2)
d_closed = avg.(novw, 3) - avg.(aug, 3)
R['incremental_weekly_tokens_aug_to_nov'] = { 'open_T' => (d_open / 1e12).round(1), 'closed_T' => (d_closed / 1e12).round(1), 'open_share_of_increment' => (d_open / (d_open + d_closed)).round(3) }

dt = TU.read_csv('or_daily_totals')
seg = ->(s) { dt.select { |r| r['segment'] == s } }
tpr = lambda do |s, sel|
  rs = seg.(s).select(&sel)
  rs.sum { |r| r['total_tokens'].to_f } / rs.sum { |r| r['requests'].to_f }
end
novsel = ->(r) { r['date'].start_with?('2026-11') }
R['tokens_per_request_nov'] = { 'open' => tpr.('open_weight', novsel).round(0), 'closed' => tpr.('closed_weight', novsel).round(0) }
req_open = seg.('open_weight').select(&novsel).sum { |r| r['requests'].to_f }
req_closed = seg.('closed_weight').select(&novsel).sum { |r| r['requests'].to_f }
R['or_open_share_requests_nov'] = (req_open / (req_open + req_closed)).round(3)
# weekend effect (OpenRouter daily, open share of tokens)
we = Hash.new { |h, k| h[k] = [0, 0] }
seg.('open_weight').each { |r| d = Date.parse(r['date']); k = (d.saturday? || d.sunday?) ? 'weekend' : 'weekday'; we[k][0] += r['total_tokens'].to_f }
seg.('closed_weight').each { |r| d = Date.parse(r['date']); k = (d.saturday? || d.sunday?) ? 'weekend' : 'weekday'; we[k][1] += r['total_tokens'].to_f }
R['or_open_share_weekday_vs_weekend'] = we.map { |k, (o, c)| [k, (o / (o + c)).round(3)] }.to_h
# Vercel open share + implied cost ratio
vo = TU.read_csv('vercel_open_closed_daily').group_by { |r| r['date'][0, 7] }
vm = vo.map do |m, rs|
  g = ->(met) { x = rs.select { |r| r['metric'] == met }; x.sum { |r| r['open_weight_share'].to_f } / [x.size, 1].max }
  t = g.('tokens'); q = g.('requests'); c = g.('cost')
  cost_ratio = (t > 0 && c > 0) ? ((1 - c) / (1 - t)) / (c / t) : nil
  [m, { 'open_tokens' => t.round(3), 'open_requests' => q.round(3), 'open_spend' => c.round(3), 'closed_vs_open_cost_per_token_x' => cost_ratio && cost_ratio.round(1) }]
end.sort.to_h
R['vercel_open_monthly'] = vm.select { |m, _| m >= '2026-01' }

# ---------- 5. Input / output / cache (text models) ----------
tm = seg.('text_models').select(&novsel)
s = ->(k) { tm.sum { |r| r[k].to_f } }
R['nov_text_mix'] = { 'input_share_of_total' => (s.('input_tokens') / s.('total_tokens')).round(3),
                      'output_visible_share' => (s.('output_visible_tokens') / s.('total_tokens')).round(4),
                      'reasoning_share' => (s.('reasoning_tokens') / s.('total_tokens')).round(4),
                      'cached_pct_of_input' => (s.('cached_input_tokens') / s.('input_tokens')).round(3),
                      'noncached_input_to_output' => ((s.('input_tokens') - s.('cached_input_tokens')) / s.('output_visible_tokens')).round(1),
                      'tokens_per_request_k' => (s.('total_tokens') / s.('requests') / 1000).round(1),
                      'cached_input_per_request_k' => (s.('cached_input_tokens') / s.('requests') / 1000).round(1),
                      'noncached_input_per_request_k' => ((s.('input_tokens') - s.('cached_input_tokens')) / s.('requests') / 1000).round(2),
                      'output_per_request_k' => (s.('output_visible_tokens') / s.('requests') / 1000).round(2),
                      'reasoning_per_request_k' => (s.('reasoning_tokens') / s.('requests') / 1000).round(2),
                      'tool_calls_per_request' => (s.('tool_calls') / s.('requests')).round(3) }

# ---------- 6. Routing ----------
pd = TU.read_csv('or_provider_daily').group_by { |r| r['date'][0, 7] }
R['indirect_share_monthly'] = pd.map { |m, rs| [m, (rs.sum { |r| r['indirect_tokens_est'].to_f } / rs.sum { |r| r['total_tokens'].to_f }).round(3)] }.sort.to_h
pm = TU.read_csv('or_provider_model_daily').select { |r| r['date'].start_with?('2026-11') }
anth = pm.select { |r| r['author'] == 'anthropic' }.group_by { |r| r['provider'] }.map { |p, rs| [p, rs.sum { |r| r['tokens'].to_f }] }.sort_by { |_, v| -v }
at = anth.sum { |_, v| v }
R['anthropic_tokens_by_host_nov'] = anth.first(6).map { |p, v| [p, (v / at).round(3)] }.to_h

# ---------- 7. Use cases (new taxonomy) ----------
ts = TU.read_csv('or_task_share_snapshots').select { |r| r['level'] == 'macro' }
last_snap = ts.map { |r| r['snapshot_date'] }.max
R['usecase_macro'] = %w[tokens spend].map { |m| [m, ts.select { |r| r['snapshot_date'] == last_snap && r['metric'] == m }.map { |r| [r['category'], r['share'].to_f.round(3)] }.to_h] }.to_h

# ---------- 8. Ramp ----------
ao = TU.read_csv('ramp_adoption_overall').map { |r| [r['date_month'], r['adoption_rate_pct'].to_f] }.to_h
k = ao.keys.sort
R['ramp_adoption'] = k.last(13).values_at(0, -4, -1).map { |m| [m, ao[m].round(1)] }.to_h
av = TU.read_csv('ramp_adoption_vendor').select { |r| r['date_month'] == k.last }.map { |r| [r['vendor'], r['adoption_rate_pct'].to_f.round(1)] }.to_h
R['ramp_vendor_adoption_latest'] = av
sp = TU.read_csv('ramp_spend_per_employee').sort_by { |r| r['date_month'] }
R['ramp_spend_per_employee'] = sp.last(13).values_at(0, -1).map { |r| [r['date_month'], { 'median' => r['median_pepm'].to_f.round(1), 'top10' => r['top_10_percent_median_pepm'].to_f.round(0), 'top1' => r['top_1_percent_median_pepm'].to_f.round(0) }] }.to_h
tt = TU.read_csv('ramp_token_types_weekly')
lw = tt.map { |r| r['period_start'] }.max
R['ramp_token_types_latest'] = tt.select { |r| r['period_start'] == lw }.map { |r| [r['token_type'], { 'volume_share' => r['token_volume_share'] && r['token_volume_share'].to_f.round(3), 'spend_share' => r['token_spend_share'] && r['token_spend_share'].to_f.round(3) }] }.to_h
tp = TU.read_csv('ramp_token_prices_daily').select { |r| r['token_type'] == 'all_tokens' }
R['ramp_blend_price'] = tp.group_by { |r| r['series_key'] }.map { |k2, rs| s2 = rs.sort_by { |r| r['usage_date'] }; [k2, { s2[-91]['usage_date'] => s2[-91]['price_per_million'].to_f.round(2), s2[-1]['usage_date'] => s2[-1]['price_per_million'].to_f.round(2) }] }.to_h rescue nil
tv = TU.read_csv('ramp_token_volume_spend_weekly').select { |r| r['dimension_type'] == 'maker' }
lwv = tv.map { |r| r['period_start'] }.max
%w[token_volume token_spend].each do |mk|
  x = tv.select { |r| r['period_start'] == lwv && r['metric_key'] == mk }
  t = x.sum { |r| r['metric_value'].to_f }
  R["ramp_#{mk}_share_latest"] = x.map { |r| [r['series_key'], (r['metric_value'].to_f / t).round(3)] }.sort_by { |_, v| -v }.first(6).to_h
end
td = TU.read_csv('ramp_token_discounts_daily').select { |r| r['model_maker'] == 'all' }.sort_by { |r| r['usage_date'] }
R['ramp_discount'] = { td.first['usage_date'] => td.first['average_discount_7d'].to_f.round(3), td.last['usage_date'] => td.last['average_discount_7d'].to_f.round(3) } if td.any?

# ---------- 9. Coding agents ----------
npm = TU.read_csv('npm_weekly').group_by { |r| r['week_start'] }
nw = npm.keys.sort
R['npm_weekly_latest_vs_13wk'] = %w[Claude\ Code OpenAI\ Codex Gemini\ CLI\ /\ Antigravity\ CLI GitHub\ Copilot opencode Pi DeepSeek\ dsh].map do |a|
  g = ->(w) { (npm[w] || []).find { |r| r['agent'] == a }.to_h['downloads'].to_f }
  [a, { 'latest' => g.(nw.last).round, 'vs_13wk_ago' => g.(nw[-14]).positive? ? (g.(nw.last) / g.(nw[-14]) - 1).round(2) : nil }]
end.to_h
pr = TU.read_csv('amplifying_pr_weekly').group_by { |r| r['week_ending'] }
pw = pr.keys.sort
pshare = ->(w) { rs = pr[w]; t = rs.sum { |r| r['prs'].to_f }; rs.map { |r| [r['agent'], (r['prs'].to_f / t).round(3)] }.to_h }
R['amplifying_pr_share'] = { pw[-14] => pshare.(pw[-14]), pw.last => pshare.(pw.last) }
R['amplifying_claude_code_weekly_prs'] = pw.last(6).map { |w| [w, pr[w].find { |r| r['agent'] == 'Claude Code' }.to_h['prs']] }.to_h

File.write(File.join(TU::CLEAN, '_findings_numbers.json'), JSON.pretty_generate(R))
puts JSON.pretty_generate(R)
