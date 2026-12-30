# What is inside one closed-weight request, weeks of 5 to 26-Oct-2026 (Peter, 30-Dec-2026). One-off; output clean/or_october_split.csv is static and read by weekly_drivers.rb.
# Why: Peter saw a dip in closed-weight fresh input in October. No per-model feed was saved; the Internet Archive copies miss many closed models.
# How: text models only, without TypeSafe and stealth (unnamed test) models. Two estimates of fresh input, reasoning and visible output per request, averaged:
#        A  the archive's token mix x the week's estimated tokens per request (october_estimate.rb)
#        B  the archive's tokens per request lab by lab x each lab's complete weekly requests (OpenRouter rankings)
#      Both are first scaled by actual / estimate in the two full weeks either side, with the same models hidden as in the archive.
#      Cached input = the remainder, so the pieces add up to the week's tokens. Non-text closed models are then added (average of the full weeks around October), as in the other weeks.
require_relative 'common'
require 'date'
MON = Hash.new { |h, d| x = Date.parse(d); h[d] = (x - (x.cwday - 1)).to_s }
CAT = {}; TU.read_csv('or_model_catalog').each { |r| [r['permaslug'], r['model_clean']].each { |k| CAT[k] = r['open_weight'] == 'true' if k } }
STL = /\Astealth|\Aopenrouter\/|alpha\z/.freeze
nm = ->(m) { m.sub(/-20\d{6}\z/, '') }
W = Hash.new { |h, k| h[k] = {} }; NT = Hash.new { |h, k| h[k] = [0.0] * 5 } # requests, fresh, cached, reasoning, visible
add = lambda do |d, m, text, op, r, vis|
  next if op != false || m =~ /typesafe/ || m =~ STL
  a = [r['requests'].to_f, r['input_tokens'].to_f - r['cached_input_tokens'].to_f, r['cached_input_tokens'].to_f, r['reasoning_tokens'].to_f, vis]
  x = text ? (W[MON[d]][nm.(m)] ||= [0.0] * 5) : NT[MON[d]]; 5.times { |i| x[i] += a[i] }
end
CSV.foreach(File.join(TU::ROOT, 'inputs', 'codex', 'openrouter_model_daily_activity_extended_clean.csv'), headers: true) do |r|
  next unless r['source_kind'].to_s.start_with?('live') && r['date'].between?('2026-09-07', '2026-10-05')
  op = { 'Open-weight' => true, 'Closed-weight' => false }[r['weight_availability']]; op = CAT[r['model_clean']] if op.nil?; op = CAT[nm.(r['model_clean'])] if op.nil?
  add.(r['date'], r['model_clean'], r['output_modalities'].to_s =~ /text/ && r['model_type'] != 'embedding', op, r, r['total_tokens_prompt_plus_completion'].to_f - r['input_tokens'].to_f - r['reasoning_tokens'].to_f)
end
cap = Hash.new { |h, k| h[k] = {} }
TU.read_csv('or_model_daily_wayback').each { |r| next unless r['date'].between?('2026-10-06', '2026-11-01'); cap[MON[r['date']]][nm.(r['model_clean'])] = 1; add.(r['date'], r['model_clean'], r['text_output'] == 'true', r['open_weight'] == 'true', r, r['output_visible_tokens'].to_f) }
TU.read_csv('or_model_daily').each { |r| add.(r['date'], r['model_clean'], r['text_output'] == 'true', r['open_weight'] == 'true', r, r['output_visible_tokens'].to_f) if r['date'].between?('2026-11-09', '2026-12-06') }
FULL = %w[2026-09-07 2026-09-14 2026-09-21 2026-09-28 2026-11-09 2026-11-16 2026-11-23 2026-11-30].freeze
BIG = %w[openai anthropic google].freeze
bylab = ->(h) { z = Hash.new { |a, b| a[b] = [0.0] * 5 }; h.each { |m, x| l = m.split('/')[0]; 5.times { |i| z[BIG.include?(l) ? l : 'other'][i] += x[i] } }; z }
# [A, B]: fresh, cached, reasoning, visible per request (K), from a week's captured models, its tokens per request and its true requests by lab
two = lambda do |h, tpr, lr|
  z = bylab.(h); t = (0..4).map { |i| z.values.sum { |a| a[i] } }; s = t[1..4].sum; n = lr.values.sum
  [(1..4).map { |i| t[i] / s * tpr }, (1..4).map { |i| lr.sum { |l, v| z[l][0] > 0 ? v * z[l][i] / z[l][0] : 0.0 } / n / 1e3 }]
end
act = {}; sim = {}
FULL.each do |w|
  z = bylab.(W[w]); lr = z.map { |l, a| [l, a[0]] }.to_h; act[w] = (1..4).map { |i| z.values.sum { |a| a[i] } / lr.values.sum / 1e3 }
  es = cap.values.map { |c| two.(W[w].select { |m, _| c[m] }, act[w].sum, lr) }
  sim[w] = [0, 1].map { |k| (0..3).map { |i| es.sum { |e| e[k][i] } / es.size } }
end
fin = lambda do |raw, near, mode|
  e = [0, 1].map { |k| (0..3).map { |i| raw[k][i] * near.sum { |x| act[x][i] / sim[x][k][i] } / near.size } }
  { a: e[0], b: e[1], avg: (0..3).map { |i| (e[0][i] + e[1][i]) / 2 } }[mode]
end
near = ->(w) { f = FULL.reject { |x| x == w }; f.select { |x| x < w }.last(2) + f.select { |x| x > w }.first(2) }
err = %i[a b avg].map { |m| [m, FULL.map { |w| e = fin.(sim[w], near.(w), m); [0, 2, 3].map { |i| e[i] / act[w][i] - 1 } }] }.to_h
puts 'Test on 8 known weeks (hidden), error in fresh input / reasoning / visible output:'
err.each { |m, v| puts "  #{m.to_s.ljust(4)} worst #{(0..2).map { |i| "#{(v.map { |x| x[i].abs }.max * 100).round}%" }.join(' / ')}   average #{(0..2).map { |i| "#{(v.sum { |x| x[i].abs } / v.size * 100).round(1)}%" }.join(' / ')}   fresh by week #{v.map { |x| format('%+.0f', x[0] * 100) }.join(' ')}" }
q = Hash.new { |h, z| h[z] = {} }; TU.read_csv('or_weekly_text_requests_author').each { |r| q[r['week_start']][r['series'].downcase] = r['value'].to_f }
oe = CSV.read(File.join(TU::CLEAN, 'or_october_estimate.csv'), headers: true).map { |r| [r['week_start'], r] }.to_h
nt4 = FULL[2, 4].map { |w| NT[w] }
HDR = ['October split: closed fresh input', 'October split: closed cached input', 'October split: closed reasoning', 'October split: closed visible output'].freeze
rows = oe.keys.map do |w|
  t = oe[w]['Closed-weight tokens, like-for-like'].to_f; n = oe[w]['Closed-weight requests, like-for-like'].to_f; nb = near.(w)
  lr = BIG.map { |l| sh = nb.sum { |x| bylab.(W[x])[l][0] / q[x][l] } / nb.size; [l, q[w][l] * [sh, 1.0].min] }.to_h; lr['other'] = n - lr.values.sum
  raw = two.(W[w], t / n / 1e3, lr); e = fin.(raw, nb, :avg)
  tok = [e[0], nil, e[2], e[3]].map { |v| v && v * n * 1e3 }; tok[1] = t - tok.compact.sum
  # non-text models: their usual share of fresh / cached / reasoning / visible tokens
  tok = tok.each_with_index.map { |v, i| v + nt4.sum { |x| x[i + 1] } / nt4.size }
  puts "#{w}  text models, fresh input per request: archive mix #{fin.(raw, nb, :a)[0].round(2)}K, lab by lab #{fin.(raw, nb, :b)[0].round(2)}K, used #{e[0].round(2)}K; cached #{((t - (e[0] + e[2] + e[3]) * n * 1e3) / n / 1e3).round(2)}K; other labs #{(lr['other'] / 1e6).round}M requests"
  [w] + tok.map(&:round)
end
CSV.open(File.join(TU::CLEAN, 'or_october_split.csv'), 'w') { |c| c << ['week_start'] + HDR; rows.each { |r| c << r } }
TU.qa('october_split', 'known weeks: fresh input within 10%', err[:avg].all? { |x| x[0].abs < 0.1 }, "worst #{(err[:avg].map { |x| x[0].abs }.max * 100).round}%")
