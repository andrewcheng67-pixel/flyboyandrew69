# Average price paid per 1M Anthropic tokens on OpenRouter, by day -> clean/or_anthropic_price_daily.csv
# (Peter, 31-Dec: use OpenRouter's own price, not Ramp's.) Estimate, for each model and day:
#   uncached input x list input price x 1.25 (Anthropic's cache-write rate) + cached input x cached price + output x output price.
# Tokens by model: rankings dataset. Cached and output shares by model: per-model daily feeds (complete from Jun-2026, partial before).
# Tied to the two paid prices OpenRouter publishes for Anthropic (State of AI 2026, III.7: weeks of 5-Jan and 9-Nov-2026):
#   the level is scaled to the November one, and the cached share before June, mostly not recorded, runs from the value that gives the January one to June's.
# Paid prices exclude bring-your-own-key traffic. Not reliable before Q4'25, when no cached share is known.
require_relative 'common'
OUT = 'or_anthropic_price_daily'
an = ->(f) { TU.read_csv(f).select { |r| (r['author'] || r['provider']) == 'anthropic' } }
nm = ->(k) { k.sub('anthropic/', '').sub(/:.*/, '').sub(/-20\d{6}$/, '').sub('-fast', '').tr('.', '-').split('-').reject { |x| x == 'claude' }.sort.join('-') }
list = { '3-5-sonnet' => [3, 0.3, 15], '3-7-sonnet' => [3, 0.3, 15], '4-sonnet' => [3, 0.3, 15], '4-opus' => [15, 1.5, 75], '3-opus' => [15, 1.5, 75], '3-haiku' => [0.25, 0.03, 1.25], '3-5-haiku' => [0.8, 0.08, 4] }
JSON.parse(File.read(File.join(__dir__, '..', 'inputs', 'openrouter_list_prices_2026-12-10.json'))).each { |k, v| next unless k.start_with?('anthropic/'); f = v['id'].include?(':batch') ? 2.0 : 1.0; list[nm.(k)] = [v['in'] * f, v['cache_read'] * f, v['out'] * f] }
Dir[File.join(TU::RAW, 'openrouter', 'catalog_models.json')].each do |f| # models newer than the snapshot: today's catalog (the lower of two entries is the batch price)
  j = JSON.parse(File.read(f)); (j.is_a?(Hash) ? j['data'] : j).each do |m|
    p = (m['endpoint'] || {})['pricing']; k = nm.(m['permaslug'].to_s)
    next unless p && m['permaslug'].to_s.start_with?('anthropic/') && p['input_cache_read'] && (list[k].nil? || (@new ||= {})[k])
    x = [p['prompt'], p['input_cache_read'], p['completion']].map { |v| v.to_f * 1e6 }; (@new ||= {})[k] = true; list[k] = x if list[k].nil? || x[0] > list[k][0]
  end
end
dated = Hash.new { |h, k| h[k] = [] }
TU.read_csv('../inputs/model_list_prices').each { |r| dated[nm.(r['openrouter_slug'])] << [r['effective_date'], [r['input'], r['cached_input'], r['output']].map(&:to_f)] if r['lab'] == 'Anthropic' }
price = ->(m, d) { e = dated.key?(m) ? dated[m].sort : nil; e ? (e.select { |x| x[0] <= d }.last || e[0])[1] : list[m] }
tok = Hash.new { |h, k| h[k] = Hash.new(0.0) }; an.('or_rankings_daily_all').each { |r| tok[r['date']][nm.(r['model_permaslug'])] += r['total_tokens'].to_f }
mix = Hash.new { |h, k| h[k] = Hash.new { |a, b| a[b] = [0.0, 0.0, 0.0] } }; from = {}
cx = File.join(__dir__, '..', 'inputs', 'codex', 'openrouter_model_daily_activity_extended_clean.csv')
srcs = [['or_model_daily', 'permaslug', 'completion_tokens'], ['or_model_daily_wayback', 'permaslug', 'completion_tokens']]
srcs << ['../inputs/codex/openrouter_model_daily_activity_extended_clean', 'model_clean', 'output_tokens_including_reasoning'] if File.exist?(cx)
srcs.each { |f, k, o| an.(f).each { |r| d = r['date']; next if (from[d] ||= f) != f; x = mix[d][nm.(r[k])]; [r['input_tokens'], r['cached_input_tokens'], r[o]].each_with_index { |v, i| x[i] += v.to_f } } }
june = Hash.new(0.0); mix.each { |d, h| next unless d[0, 7] == '2026-06'; h.each_value { |x| june[:i] += x[0]; june[:c] += x[1]; june[:o] += x[2] } }
unless File.exist?(cx) && june[:i] > 0 # on a machine without the history file: keep the stored history, add days from 3-Nov-2026 on
  old = TU.read_csv(OUT).select { |r| r['date'] < '2026-11-03' }
end
OS = june[:i] > 0 ? june[:o] / (june[:i] + june[:o]) : 0.017
c6 = june[:i] > 0 ? june[:c] / june[:i] : 0.747
day = lambda do |d, c0|
  n = v = own = 0.0; g = Hash.new(0.0)
  c = d <= '2026-01-05' ? c0 : (d >= '2026-06-01' ? c6 : c0 + (c6 - c0) * (Date.parse(d) - Date.new(2026, 1, 5)).to_f / (Date.new(2026, 6, 1) - Date.new(2026, 1, 5)).to_f)
  tot = (mix.key?(d) ? mix[d].values : []).inject([0.0, 0.0, 0.0]) { |a, x| a.zip(x).map(&:sum) } # that day's average, for a model without its own figures
  tok[d].each do |m, t|
    p = price.(m, d) or next
    x = mix.key?(d) && d >= '2026-06-01' ? mix[d][m] : nil
    a, b = if x && x[0] > 0 then own += t; [x[1] / x[0], x[2] / (x[0] + x[2])] elsif d >= '2026-06-01' && tot[0] > 0 then [tot[1] / tot[0], tot[2] / (tot[0] + tot[2])] else [c, OS] end
    v += t * ((1 - b) * ((1 - a) * p[0] * 1.25 + a * p[1]) + b * p[2]); n += t; g[m] += t
  end
  n.zero? ? nil : [v / n, own / n]
end
week = ->(w, c0) { a = (0..6).map { |i| d = (Date.parse(w) + i).iso8601; [day.(d, c0), tok[d].values.sum] }; a.sum { |p, t| p[0] * t } / a.sum { |_, t| t } }
pub = JSON.parse(File.read(File.join(__dir__, '..', 'inputs', 'openrouter_state_of_ai_2026.json')))['chart_data'].flat_map { |c| c['panels'] || [] }.find { |p| p['title'] == 'Anthropic' && p['start'] }
p0, p1 = pub['start'][1], pub['end'][1]
k = p1 / week.('2026-11-09', 0.6)
lo, hi = 0.0, 0.95; 40.times { m = (lo + hi) / 2; week.('2026-01-05', m) * k > p0 ? lo = m : hi = m }; c0 = lo
rows = tok.keys.sort.select { |d| d >= '2025-10-01' && (old.nil? || d >= '2026-11-03') }.map { |d| x = day.(d, c0); x && [d, (x[0] * k).round(5), x[1].round(3), (x[0]).round(5)] }.compact
rows = old.map { |r| [r['date'], r['price_per_million'].to_f, r['own_mix_share'].to_f, r['price_unscaled'].to_f] } + rows if old
HD = %w[date price_per_million own_mix_share price_unscaled]
TU.write_csv(OUT, rows.map { |r| HD.zip(r).to_h }, HD)
puts "level factor #{k.round(3)}, cached share January #{c0.round(3)}, June #{c6.round(3)}; #{rows.size} days, last #{rows.last.inspect}"
