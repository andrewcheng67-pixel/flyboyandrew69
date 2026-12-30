# Data behind the "Model Launches" tab (Peter, 30-Dec-2026: show the pace of model releases, how fast models hit peak usage, who the closed-weight "others" are).
#   or_launch_pace_monthly.csv    text models of the leading labs by the month OpenRouter first listed them; a launch = one lab on one day (variants count once)
#   or_model_ramps.csv            tokens in each 7-day window after launch (weeks 1-13) for models whose best week reached 1.5T tokens
#   or_closed_others_weekly.csv   weekly tokens of closed-weight models outside OpenAI, Anthropic and Google
# Sources: OpenRouter model catalogue (clean/or_model_catalog.csv) and official per-model dataset, top 50 models a day (clean/or_rankings_daily_all.csv).
require_relative 'common'
require 'csv'
CL = File.join(TU::ROOT, 'clean')
LEAD = { 'openai' => 'OpenAI', 'anthropic' => 'Anthropic', 'google' => 'Google', 'meta' => 'Meta', 'x-ai' => 'xAI', 'amazon' => 'Amazon', 'mistralai' => 'Mistral', 'nvidia' => 'NVIDIA',
         'deepseek' => 'DeepSeek', 'qwen' => 'Qwen', 'z-ai' => 'Z.ai', 'moonshotai' => 'Moonshot', 'minimax' => 'MiniMax', 'tencent' => 'Tencent', 'xiaomi' => 'Xiaomi', 'stepfun' => 'StepFun' }.freeze
last_day = (TU::TODAY - 1).iso8601
cat = CSV.read(File.join(CL, 'or_model_catalog.csv'), headers: true).reject { |r| r['permaslug'].start_with?('~') || r['created_at'].to_s.empty? }
open_w = {}; born = {}; text = {}
cat.each do |r|
  k = r['model_clean']; d = r['created_at'][0, 10]
  open_w[k] = r['open_weight'] == 'true' unless open_w.key?(k)
  text[k] ||= r['text_output'] == 'true'
  born[k] = d if born[k].nil? || d < born[k]
end
tok = Hash.new { |h, k| h[k] = Hash.new(0.0) }
CSV.foreach(File.join(CL, 'or_rankings_daily_all.csv'), headers: true) { |r| tok[r['model_clean']][r['date']] += r['total_tokens'].to_f if r['date'] >= '2025-12-01' && r['date'] <= last_day }

# --- launches: catalogue plus ranked models that have since been delisted (first day in the rankings) ---
ev = Hash.new { |h, k| h[k] = { models: 0, days: {} } }
all = born.map { |k, d| [k, d, text[k]] }
all += tok.keys.reject { |k| born[k] || k == 'other' }.map { |k| [k, tok[k].keys.min, true] }.reject { |_, d, _| d <= '2025-12-02' }
all.each do |k, d, tx|
  lab = LEAD[k.split('/')[0]] or next
  next if !tx || d < '2026-01-01' || d > last_day
  ev[d[0, 7]][:models] += 1; ev[d[0, 7]][:days][[lab, d]] = 1
end
months = ev.keys.sort
CSV.open(File.join(CL, 'or_launch_pace_monthly.csv'), 'w') do |c|
  c << ['month', 'Launches, closed-lab', 'Launches, open-lab', 'Launches', 'Models listed']
  west = %w[OpenAI Anthropic Google Meta xAI Amazon] # labs whose main models are closed-weight
  months.each { |m| ks = ev[m][:days].keys; w = ks.count { |l, _| west.include?(l) }; c << ["#{m}-01", w, ks.size - w, ks.size, ev[m][:models]] }
end

# --- ramps ---
rows = []
tok.each do |k, h|
  a = k.split('/')[0]
  next if k == 'other' || a == 'stealth' || a == 'openrouter' || k =~ /preview|contributor/
  d0 = [born[k], h.select { |_, v| v > 5e9 }.keys.min].compact.max or next
  next if d0 < '2026-01-01'
  s = Date.parse(d0); full = ((Date.parse(last_day) - s).to_i + 1) / 7
  wk = (0...[full, 13].min).map { |i| (0..6).sum { |j| h[(s + i * 7 + j).iso8601] || 0.0 } }
  best = (0...full).map { |i| (0..6).sum { |j| h[(s + i * 7 + j).iso8601] || 0.0 } }
  next if full < 6 || best.max.to_f < 1.5e12
  rows << [k, LEAD[a] || a, open_w[k] ? 'Open-weight' : 'Closed-weight', d0, full, best.index(best.max) + 1, (best.max / 1e12).round(3)] + (0..12).map { |i| wk[i] && (wk[i] / 1e12).round(4) }
end
rows.sort_by! { |r| r[3] }
CSV.open(File.join(CL, 'or_model_ramps.csv'), 'w') { |c| c << ['model', 'lab', 'weights', 'launch', 'weeks_since_launch', 'peak_week', 'peak_week_tokens_t'] + (1..13).map { |i| "week #{i}" }; rows.each { |r| c << r } }

# --- closed-weight others ---
GRP = [['Meta (Muse)', /^meta\//], ['TypeSafe', /^typesafe\//], ['Upstage', /^upstage\//], ['Perplexity', /^perplexity\//], ['Qwen (closed)', /^qwen\//], ['Xiaomi (closed)', /^xiaomi\//], ['MiniMax (closed)', /^minimax\//], ['xAI', /^x-ai\//]].freeze
o = Hash.new { |h, k| h[k] = Hash.new(0.0) }; lastw = (TU::TODAY - TU::TODAY.cwday - 6).iso8601
tok.each do |k, h|
  g = GRP.find { |_, rx| k =~ rx } or next
  next if open_w[k]
  h.each { |d, v| x = Date.parse(d); w = (x - x.cwday + 1).iso8601; o[w][g[0]] += v if w >= '2026-01-05' && w <= lastw }
end
CSV.open(File.join(CL, 'or_closed_others_weekly.csv'), 'w') { |c| c << ['week_start'] + GRP.map(&:first); o.keys.sort.each { |w| c << [w] + GRP.map { |g, _| o[w][g].round } } }
TU.qa('model_launches', 'closed-weight others run to the last complete week', o.keys.max == lastw, "#{o.size} weeks; #{rows.size} model ramps; #{months.size} months")
puts "model_launches: #{months.size} months, #{rows.size} ramps, #{o.size} weeks"
