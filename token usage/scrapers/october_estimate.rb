# October 2026 estimate for "Open vs Closed Drivers" (weeks of 5 to 26-Oct). One-off, 30-Dec-2026; output clean/or_october_estimate.csv is static and read by weekly_drivers.rb.
# Why: no per-model feed was saved for October. The Internet Archive copies miss many models (w/c 5-Oct: half of OpenAI's requests, four fifths of Google's), so closed-weight
#      requests were too low, tokens per request too high and TypeSafe's share too large (Peter, 30-Dec).
# How: requests = OpenRouter's complete weekly text requests by lab x each lab's closed/open split in the two full weeks before and after.
#      tokens   = OpenRouter's official per-model tokens (top 50 a day) by weight. Both are then scaled by actual / estimate in those same full weeks.
#      All-model rows add TypeSafe and other non-text models (actual weekly requests from OpenRouter's rankings, or_request_categories.rb; non-text tokens = average of the full weeks around October) and stealth models.
require_relative 'common'
require 'date'
CODEX_F = File.join(TU::ROOT, 'inputs', 'codex', 'openrouter_model_daily_activity_extended_clean.csv')
mon = ->(d) { x = Date.parse(d); (x - (x.cwday - 1)).to_s }
OCT = %w[2026-10-05 2026-10-12 2026-10-19 2026-10-26].freeze
CAT_O = {}; TU.read_csv('or_model_catalog').each { |r| [r['permaslug'], r['model_clean']].each { |k| CAT_O[k] = r['open_weight'] == 'true' if k } }
STL = /\Astealth|\Aopenrouter\/|alpha\z/.freeze
req = Hash.new { |h, k| h[k] = Hash.new(0.0) }
TU.read_csv('or_weekly_text_requests_author').each { |r| req[r['week_start']][r['series']] += r['value'].to_f if r['week_start'] >= '2026-08-31' }
lab = Hash.new { |h, k| h[k] = Hash.new { |a, b| a[b] = [0.0, 0.0] } }; act = Hash.new { |h, k| h[k] = [0.0] * 4 }; non = Hash.new { |h, k| h[k] = [0.0] * 4 }
add = lambda do |d, m, au, text, op, tk, n|
  w = mon.(d); next if m =~ STL || m =~ /typesafe/ || op.nil?
  i = op ? 1 : 0
  if text then act[w][i] += tk; act[w][2 + i] += n; lab[w][req[w].key?(au) ? au : 'Others'][i] += n else non[w][i] += tk; non[w][2 + i] += n end
end
CSV.foreach(CODEX_F, headers: true) do |r|
  next unless r['source_kind'].to_s.start_with?('live') && r['date'].between?('2026-09-07', '2026-10-04')
  m = r['model_clean']; op = { 'Open-weight' => true, 'Closed-weight' => false }[r['weight_availability']]; op = CAT_O[m] if op.nil?
  add.(r['date'], m, m.split('/')[0], r['output_modalities'].to_s =~ /text/ && r['model_type'] != 'embedding', op, r['total_tokens_prompt_plus_completion'].to_f, r['requests'].to_f)
end
TU.read_csv('or_model_daily').each { |r| add.(r['date'], r['model_clean'], r['author'], r['text_output'] == 'true', r['open_weight'] == 'true', r['total_tokens'].to_f, r['requests'].to_f) if r['date'].between?('2026-11-09', '2026-12-06') }
tok = Hash.new { |h, k| h[k] = [0.0, 0.0] }; ste = Hash.new(0.0)
TU.read_csv('or_rankings_daily_all').each do |r|
  next if r['date'] < '2026-08-31'; m = r['model_clean'].to_s; w = mon.(r['date']); v = r['total_tokens'].to_f
  if m =~ STL then ste[w] += v elsif m =~ /typesafe/ then next
  elsif !CAT_O[m].nil? then tok[w][CAT_O[m] ? 1 : 0] += v end
end
tst2 = Hash.new(0.0); TU.read_csv('or_rankings_daily_all').each { |r| tst2[r['date']] += r['total_tokens'].to_f if r['model_clean'].to_s =~ /typesafe/ }
FULL = %w[2026-09-07 2026-09-14 2026-09-21 2026-09-28 2026-11-09 2026-11-16 2026-11-23 2026-11-30].freeze
raw_est = lambda do |w, near|
  c = 0.0; t = 0.0
  req[w].each { |a, n| next if a =~ /stealth|typesafe/i; v = near.map { |x| q = lab[x][a]; q.sum > 0 ? q[0] / q.sum : nil }.compact; c += n * (v.empty? ? 0.5 : v.sum / v.size); t += n }
  [tok[w][0], tok[w][1], c, t - c]
end
est = lambda do |w|
  near = FULL.reject { |x| x == w }; near = near.select { |x| x < w }.last(2) + near.select { |x| x > w }.first(2)
  k = near.map { |x| e = raw_est.(x, near - [x]); (0..3).map { |i| act[x][i] / e[i] } }
  raw_est.(w, near).each_with_index.map { |v, i| v * k.map { |z| z[i] }.sum / k.size }
end
puts 'Test on known weeks (hidden from the estimate): closed / open tokens per request, open share of requests'
errs = FULL.map do |w|
  e = est.(w); a = act[w]; r = [e[0] / e[2] / (a[0] / a[2]) - 1, e[1] / e[3] / (a[1] / a[3]) - 1, e[3] / (e[2] + e[3]) - a[3] / (a[2] + a[3])]
  puts format('  %s  est %.1f / %.1f / %.0f%%  actual %.1f / %.1f / %.0f%%  error %+.0f%% / %+.0f%% / %+.1f pts', w, e[0] / e[2] / 1e3, e[1] / e[3] / 1e3, 100 * e[3] / (e[2] + e[3]), a[0] / a[2] / 1e3, a[1] / a[3] / 1e3, 100 * a[3] / (a[2] + a[3]), r[0] * 100, r[1] * 100, r[2] * 100); r
end
# actual weekly requests of the non-text models (or_request_categories.rb): TypeSafe on its own, the rest by weight ("Others" and unknown split like the rest)
cat = Hash.new { |h, k| h[k] = { ts: 0.0, 0 => 0.0, 1 => 0.0, u: 0.0 } }
TU.read_csv('or_weekly_requests_by_category').each { |r| m = r['series'].sub(/:.*\z/, ''); n = r['requests'].to_f; z = cat[r['week_start']]; z[m.start_with?('typesafe/') ? :ts : (CAT_O[m].nil? ? :u : (CAT_O[m] ? 1 : 0))] += n }
cat.each_value { |z| t = z[0] + z[1]; [0, 1].each { |k| z[k] += z[:u] * z[k] / t if t > 0 } }
FULL[2, 4].each { |w| puts format('  non-text check %s: rankings closed %.0fM open %.0fM, per-model feed closed %.0fM open %.0fM', w, cat[w][0] / 1e6, cat[w][1] / 1e6, non[w][2] / 1e6, non[w][3] / 1e6) }
nr = FULL[2, 4].map { |w| non[w] } # two full weeks each side
hdr = ['week_start'] + ['Closed-weight tokens, like-for-like', 'Open-weight tokens, like-for-like', 'Closed-weight requests, like-for-like', 'Open-weight requests, like-for-like', 'TypeSafe requests',
                        'October estimate: closed-weight tokens', 'October estimate: open-weight tokens', 'October estimate: closed-weight requests', 'October estimate: open-weight requests']
rows = OCT.map do |w|
  e = est.(w); ts = cat[w][:ts]; tk = 0.0
  7.times { |i| d = (Date.parse(w) + i).to_s; tk += tst2[d] }
  sr = req[w].select { |k, _| k =~ /stealth/i }.values.sum; n = (0..3).map { |i| nr.map { |x| x[i] }.sum / nr.size }; n[2] = cat[w][0]; n[3] = cat[w][1]
  all = [e[0] + tk + ste[w] + n[0], e[1] + n[1], e[2] + ts + sr + n[2], e[3] + n[3]]
  puts format('%s  like-for-like %.1fK closed, %.1fK open, open share %.0f%% | all models %.1fK closed, %.1fK open | TypeSafe %.0fM = %.0f%% of closed requests | tokens %.1fT', w, e[0] / e[2] / 1e3, e[1] / e[3] / 1e3, 100 * e[3] / (e[2] + e[3]), all[0] / all[2] / 1e3, all[1] / all[3] / 1e3, ts / 1e6, 100 * ts / all[2], (all[0] + all[1]) / 1e12)
  ([w] + e + [ts] + all).map { |v| v.is_a?(String) ? v : v.round }
end
CSV.open(File.join(TU::CLEAN, 'or_october_estimate.csv'), 'w') { |c| c << hdr; rows.each { |r| c << r } }
TU.qa('october_estimate', 'known weeks reproduced within 10%', errs.all? { |r| r[0].abs < 0.1 && r[1].abs < 0.1 }, "worst closed #{(errs.map { |r| r[0].abs }.max * 100).round}%, open #{(errs.map { |r| r[1].abs }.max * 100).round}%")
puts "non-text average: #{nr.map { |x| x.map { |v| (v / 1e6).round } }.inspect}"
