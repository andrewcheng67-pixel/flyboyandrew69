# Cost per request by model family (note Exhibits 5 and 9). One-off list-price analysis from 10-Dec-2026.
# Prices: inputs/openrouter_list_prices_2026-12-10.json (snapshot of https://openrouter.ai/api/v1/models pricing).
# Output: clean/note_cost_per_request.json, then run scrapers/note_exhibits.rb. Usage: ruby scrapers/note_cost_per_request.rb
require 'csv'; require 'json'; require 'date'
require_relative 'output_fix' # visible output before 25-Jul was overstated in the per-model file (30-Dec-2026)
pr = JSON.parse(File.read(File.join(__dir__, '..', 'inputs', 'openrouter_list_prices_2026-12-10.json')))
base = ->(s) { s.to_s.sub(/-20\d{6}$/, '').sub(/-20\d\d-\d\d-\d\d$/, '') }
pb = {}; pr.each { |k, v| pb[base.(k)] = v if v['in'] > 0 || v['out'] > 0 }
fam = lambda do |m|
  return 'Claude Opus' if m =~ /anthropic\/claude.*opus/
  return 'OpenAI Codex' if m =~ /openai\/.*codex/
  return 'Claude Sonnet' if m =~ /anthropic\/claude.*sonnet/
  return 'OpenAI GPT-6/5.x flagship' if m =~ /openai\/gpt-(6|5\.\d)-(sol|astra)/ || m =~ /openai\/gpt-5\.[0-9]$/ || m =~ /openai\/gpt-6(\.\d)?-(sol|astra)/
  nil
end
DATA_TO = '2026-12-20' # the note's data cutoff
agg = Hash.new { |h, k| h[k] = Hash.new(0.0) }; dset = Hash.new { |h, k| h[k] = {} }
add = lambda do |date, model, inp, cached, out, reas, req, extra = nil|
  next if date > DATA_TO
  mo = date[0, 7]; p = pb[base.(model)]
  [fam.(model), 'ALL priced', extra].compact.each do |f|
    next if f != fam.(model) && p.nil?
    a = agg[[f, mo]]; dset[[f, mo]][date] = 1 if req > 0
    a[:req] += req; a[:in] += inp; a[:cached] += cached; a[:out] += out; a[:reas] += reas
    if p
      fresh = [inp - cached, 0].max
      a[:cost] += fresh * p['in'] / 1e6 + cached * (p['cache_read'] > 0 ? p['cache_read'] : p['in']) / 1e6 + out * p['out'] / 1e6
      a[:req_priced] += req; a[:tok_priced] += inp + out
    end
  end
end
seen = {}
fix = OutputFix.new('inputs/codex/openrouter_model_daily_activity_extended_clean.csv')
CSV.foreach('inputs/codex/openrouter_model_daily_activity_extended_clean.csv', headers: true) do |r|
  next if r['date'] < '2026-05-01' || r['date'] >= '2026-10-06' # 6-Oct is only partly in this file; the archive has the whole day
  k = [r['date'], r['model_clean']]; next if seen[k]; seen[k] = 1
  add.(r['date'], r['model_clean'], r['input_tokens'].to_f, r['cached_input_tokens'].to_f, fix.visible(r) + r['reasoning_tokens'].to_f, r['reasoning_tokens'].to_f, r['requests'].to_f)
end
CSV.foreach('clean/or_model_daily.csv', headers: true) do |r|
  next if r['date'] < '2026-11-03'
  m = r['permaslug'] || r['model_clean']
  add.(r['date'], m, r['input_tokens'].to_f, r['cached_input_tokens'].to_f, r['completion_tokens'].to_f, r['reasoning_tokens'].to_f, r['requests'].to_f)
end
# 3-4 Sep and 6-Oct to 2-Nov: Internet Archive captures. They hold Claude Opus in full (its tokens match OpenRouter's official daily figures), but not every other model,
# so the "ALL priced" October row is rebuilt below from the October estimate.
seg = ->(ow) { ow.to_s == 'true' ? 'open priced' : 'closed priced' }
arch = Hash.new { |h, k| h[k] = 0.0 }
CSV.foreach('clean/or_model_daily_wayback.csv', headers: true) do |r|
  m = r['permaslug']; v = [r['input_tokens'], r['cached_input_tokens'], r['completion_tokens'], r['reasoning_tokens'], r['requests']].map(&:to_f)
  if fam.(m) == 'Claude Opus' && !seen[[r['date'], r['model_clean']]]
    a = agg[['Claude Opus', r['date'][0, 7]]]; dset[['Claude Opus', r['date'][0, 7]]][r['date']] = 1; p = pb[base.(m)]
    a[:req] += v[4]; a[:in] += v[0]; a[:cached] += v[1]; a[:out] += v[2]; a[:reas] += v[3]; arch[r['date']] += v[0] + v[2]
    if p then a[:cost] += [v[0] - v[1], 0].max * p['in'] / 1e6 + v[1] * (p['cache_read'] > 0 ? p['cache_read'] : p['in']) / 1e6 + v[2] * p['out'] / 1e6; a[:req_priced] += v[4]; a[:tok_priced] += v[0] + v[2] end
  end
  next unless r['date'].start_with?('2026-10') && r['author'] != 'typesafe' && (p = pb[base.(m)])
  a = agg[[seg.(r['open_weight']), 'arch']]
  a[:in] += v[0]; a[:cached] += v[1]; a[:out] += v[2]; a[:reas] += v[3]; a[:tok_priced] += v[0] + v[2]
  a[:cost] += [v[0] - v[1], 0].max * p['in'] / 1e6 + v[1] * (p['cache_read'] > 0 ? p['cache_read'] : p['in']) / 1e6 + v[2] * p['out'] / 1e6
end
off = Hash.new(0.0); CSV.foreach('clean/or_rankings_daily_all.csv', headers: true) { |r| off[r['date']] += r['total_tokens'].to_f if fam.(r['model_clean'].to_s) == 'Claude Opus' && arch.key?(r['date']) }
puts "Opus archive tokens / official: #{(arch.values.sum / off.values.sum).round(2)} (#{arch.size} days)"
# ALL priced, October = 1-5 Oct as recorded + 26 days from the estimate (tokens and requests by weight; price, output and cache mix by weight from the archive)
oe = CSV.read('clean/or_october_estimate.csv', headers: true)
a = agg[['ALL priced', '2026-10']]; dset[['ALL priced', '2026-10']] = (1..31).map { |d| [d, 1] }.to_h
{ 'closed priced' => 'Closed-weight', 'open priced' => 'Open-weight' }.each do |sg, w|
  z = agg.delete([sg, 'arch']); t = oe.map { |r| r["#{w} tokens, like-for-like"].to_f }.sum * 26 / 28; n = oe.map { |r| r["#{w} requests, like-for-like"].to_f }.sum * 26 / 28
  k = t / z[:tok_priced]
  %i[in cached out reas cost tok_priced].each { |c| a[c] += z[c] * k }; a[:req] += n; a[:req_priced] += n
end
rows = []
agg.keys.map(&:first).uniq.each do |f|
  agg.keys.select { |x| x[0] == f }.map(&:last).sort.each do |mo|
    a = agg[[f, mo]]; next if a[:req] < 1e5
    tok = a[:in] + a[:out]
    nd = dset[[f, mo]].size
    rows << { 'family' => f, 'month' => mo, 'days' => nd, 'requests_per_day_m' => (a[:req] / nd / 1e6).round(1), 'requests_m' => (a[:req] / 1e6).round(1), 'tokens_per_req_k' => (tok / a[:req] / 1e3).round(1),
              'cached_share_pct' => (a[:cached] / tok * 100).round(1), 'fresh_input_pct' => ((a[:in] - a[:cached]) / tok * 100).round(1),
              'output_pct' => ((a[:out] - a[:reas]) / tok * 100).round(1), 'reasoning_pct' => (a[:reas] / tok * 100).round(1),
              'fresh_per_req_k' => ((a[:in] - a[:cached] + a[:out]) / a[:req] / 1e3).round(2), 'output_per_req' => (a[:out] / a[:req]).round(0),
              'cost_per_req_cents' => a[:req_priced] > 0 ? (a[:cost] / a[:req_priced] * 100).round(2) : nil,
              'cost_per_mtok' => a[:tok_priced] > 0 ? (a[:cost] / a[:tok_priced] * 1e6).round(3) : nil,
              'cost_per_1k_output_tokens' => a[:out] > 0 && a[:req_priced] > 0 ? (a[:cost] / a[:out] * 1000 * (a[:req] / a[:req_priced])).round(4) : nil }
  end
end
File.write(File.join(__dir__, '..', 'clean', 'note_cost_per_request.json'), JSON.generate(rows))
rows.each { |r| puts r.values.join(' | ') }
