# Weekly series behind the "Weekly Summary", "Open vs Closed Drivers" and "Coding Split" tabs that no other data tab holds.
#   tokens    OpenRouter official per-model dataset (or_rankings_daily_all, top 50 models a day): the open-weight models of the closed labs
#             (gpt-oss, Gemma), labs in weeks when they drop off the lab chart, and OpenAI / Anthropic by model family
#   requests  per-model feed: TypeSafe's classifier models and text models by weight. Before 3-Nov-2026 from the senior associate's
#             per-model file (local only), so those rows are kept from the existing CSV when that file is missing.
#             Weeks with any missing day are left blank, except TypeSafe in October (tokens / 3.2K per request), flagged as an estimate.
#   BYO keys  tokens sent with the customer's own provider key (per-model feed, from 3-Nov-2026), all labs and Tencent; complete weeks only
# Output: clean/or_weekly_drivers.csv (complete Mon-Sun weeks from 1-Dec-2025)
require_relative 'common'
require 'csv'
OUT = File.join(TU::ROOT, 'clean', 'or_weekly_drivers.csv')
CODEX = File.join(TU::ROOT, 'inputs', 'codex', 'openrouter_model_daily_activity_extended_clean.csv')
mon = Hash.new { |h, d| x = Date.parse(d); h[d] = (x - x.cwday + 1).iso8601 }
last = (TU::TODAY - TU::TODAY.cwday - 6).iso8601
LABS = { 'tencent' => 'Tencent', 'z-ai' => 'Z.ai', 'meta' => 'Meta (Muse)', 'xiaomi' => 'Xiaomi', 'minimax' => 'MiniMax', 'moonshotai' => 'Moonshot', 'qwen' => 'Qwen',
         'nvidia' => 'NVIDIA', 'x-ai' => 'xAI', 'stepfun' => 'StepFun', 'typesafe' => 'TypeSafe' }.freeze
FAM = { 'openai' => [['GPT Luna', /luna/], ['GPT Sol', /sol/], ['GPT Terra', /terra/], ['GPT Astra', /astra/], ['gpt-oss (open-weight)', /gpt-oss/]],
        'anthropic' => [['Claude Opus', /opus/], ['Claude Sonnet', /sonnet/], ['Claude Haiku', /haiku/], ['Claude Fable', /fable/]] }.freeze
t = Hash.new { |h, k| h[k] = Hash.new(0.0) }; seen = Hash.new(0)
CSV.foreach(File.join(TU::ROOT, 'clean', 'or_rankings_daily_all.csv'), headers: true) do |r|
  next if r['date'] < '2025-12-01'
  w = mon[r['date']]; v = r['total_tokens'].to_f; m = r['model_clean']; a = r['author']
  seen[a] += v
  t[w]['Google open models (Gemma) tokens'] += v if a == 'google' && m =~ /gemma/
  t[w]["#{LABS[a]} tokens"] += v if LABS[a]
  if FAM[a]
    f = FAM[a].find { |_, rx| m =~ rx }
    t[w]["#{f ? f[0] : (a == 'openai' ? 'Other OpenAI' : 'Other Claude')} tokens"] += v
  end
end
q = Hash.new { |h, k| h[k] = Hash.new(0.0) }; days = Hash.new { |h, k| h[k] = {} }
add = lambda do |d, ts, text, open, n|
  w = mon[d]; days[w][d] = 1
  q[w]['TypeSafe requests'] += n if ts
  q[w][open ? 'Open-weight text requests' : 'Closed-weight text requests'] += n if text && !ts && !open.nil?
end
if File.exist?(CODEX)
  CSV.foreach(CODEX, headers: true) do |r|
    next if r['date'] < '2026-05-17' || r['date'] > '2026-11-02'
    add.(r['date'], r['model_clean'] =~ /typesafe/i || r['provider'] =~ /typesafe/i, r['output_modalities'].to_s =~ /text/, { 'Open-weight' => true, 'Closed-weight' => false }[r['weight_availability']], r['requests'].to_f)
  end
end
TU.read_csv('or_model_daily').each { |r| add.(r['date'], r['author'] == 'typesafe', r['text_output'] == 'true', r['open_weight'] == 'true', r['requests'].to_f) if r['date'] >= '2026-11-03' }
byo = Hash.new { |h, k| h[k] = [0.0, 0.0] }; bdays = Hash.new { |h, k| h[k] = {} }
TU.read_csv('or_model_daily').each do |r|
  next if r['date'] < '2026-11-03'
  w = mon[r['date']]; v = r['byok_prompt_tokens'].to_f + r['byok_completion_tokens'].to_f; bdays[w][r['date']] = 1
  byo[w][0] += v; byo[w][1] += v if r['author'] == 'tencent'
end
bcols = ['BYO key tokens', 'Tencent BYO key tokens']
old = File.exist?(OUT) ? CSV.read(OUT, headers: true).map { |r| [r['week_start'], r.to_h] }.to_h : {}
tcols = ['Google open models (Gemma) tokens'] + LABS.values.map { |l| "#{l} tokens" } + FAM['openai'].map { |f| "#{f[0]} tokens" } + ['Other OpenAI tokens'] + FAM['anthropic'].map { |f| "#{f[0]} tokens" } + ['Other Claude tokens']
qcols = ['TypeSafe requests', 'Open-weight text requests', 'Closed-weight text requests']
rows = t.keys.sort.select { |w| w <= last }.map do |w|
  full = days[w].size == 7
  qs = qcols.map { |c| full ? q[w][c].round : (old[w] && old[w][c].to_s != '' ? old[w][c].to_i : nil) }
  est = nil
  if qs[0].nil? && w >= '2026-05-18' then qs[0] = (t[w]['TypeSafe tokens'] / 3200.0).round; est = t[w]['TypeSafe tokens'] > 0 ? 'estimate' : nil end
  [w] + tcols.map { |c| t[w][c].round } + qs + [est || (old[w] && !full ? old[w]['TypeSafe basis'] : nil)] +
    bcols.each_with_index.map { |c, i| bdays[w].size == 7 ? byo[w][i].round : (old[w] && old[w][c].to_s != '' ? old[w][c].to_i : nil) }
end
CSV.open(OUT, 'w') { |c| c << ['week_start'] + tcols + qcols + ['TypeSafe basis'] + bcols; rows.each { |r| c << r } }
TU.qa('weekly_drivers', 'last week is the last complete week', rows.last[0] == last, "#{rows.first[0]}..#{rows.last[0]}, #{rows.size} weeks")
puts "or_weekly_drivers: #{rows.size} weeks to #{rows.last[0]}"
