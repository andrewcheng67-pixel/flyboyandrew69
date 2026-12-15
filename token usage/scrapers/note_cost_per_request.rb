# Cost per request by model family (note Exhibits 5 and 9). One-off list-price analysis from 10-Dec-2026.
# Prices: inputs/openrouter_list_prices_2026-12-10.json (snapshot of https://openrouter.ai/api/v1/models pricing).
# Output: clean/note_cost_per_request.json, then run scrapers/note_exhibits.rb. Usage: ruby scrapers/note_cost_per_request.rb
require 'csv'; require 'json'; require 'date'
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
agg = Hash.new { |h, k| h[k] = Hash.new(0.0) }
add = lambda do |date, model, inp, cached, out, reas, req|
  mo = date[0, 7]; p = pb[base.(model)]
  [fam.(model), 'ALL priced'].compact.each do |f|
    next if f == 'ALL priced' && p.nil?
    a = agg[[f, mo]]
    a[:req] += req; a[:in] += inp; a[:cached] += cached; a[:out] += out; a[:reas] += reas
    if p
      fresh = [inp - cached, 0].max
      a[:cost] += fresh * p['in'] / 1e6 + cached * (p['cache_read'] > 0 ? p['cache_read'] : p['in']) / 1e6 + out * p['out'] / 1e6
      a[:req_priced] += req; a[:tok_priced] += inp + out
    end
  end
end
seen = {}
CSV.foreach('inputs/codex/openrouter_model_daily_activity_extended_clean.csv', headers: true) do |r|
  next if r['date'] < '2026-05-01' || r['date'] >= '2026-11-03'
  k = [r['date'], r['model_clean']]; next if seen[k]; seen[k] = 1
  add.(r['date'], r['model_clean'], r['input_tokens'].to_f, r['cached_input_tokens'].to_f, r['output_tokens_including_reasoning'].to_f, r['reasoning_tokens'].to_f, r['requests'].to_f)
end
CSV.foreach('clean/or_model_daily.csv', headers: true) do |r|
  next if r['date'] < '2026-11-03'
  m = r['permaslug'] || r['model_clean']
  add.(r['date'], m, r['input_tokens'].to_f, r['cached_input_tokens'].to_f, r['completion_tokens'].to_f, r['reasoning_tokens'].to_f, r['requests'].to_f)
end
rows = []
agg.keys.map(&:first).uniq.each do |f|
  agg.keys.select { |x| x[0] == f }.map(&:last).sort.each do |mo|
    a = agg[[f, mo]]; next if a[:req] < 1e5
    tok = a[:in] + a[:out]
    rows << { 'family' => f, 'month' => mo, 'requests_m' => (a[:req] / 1e6).round(1), 'tokens_per_req_k' => (tok / a[:req] / 1e3).round(1),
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
