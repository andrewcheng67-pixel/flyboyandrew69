# Weekly series behind the "Weekly Summary", "Open vs Closed Drivers" and "Coding Split" tabs that no other data tab holds.
#   tokens    OpenRouter official per-model dataset (or_rankings_daily_all, top 50 models a day): the open-weight models of the closed labs
#             (gpt-oss, Gemma), labs in weeks when they drop off the lab chart, and OpenAI / Anthropic by model family
#   requests  per-model feed: TypeSafe's classifier models and text models by weight. Before 3-Nov-2026 from the senior associate's
#             per-model file (local only), so those rows are kept from the existing CSV when that file is missing.
#             Weeks with any missing day are left blank, except TypeSafe requests, which the Internet Archive captures also cover (6-Oct to 2-Nov).
#   like-for-like  text models only, without TypeSafe and without stealth (unnamed test) models: the same basket in every week.
#             Blank for the weeks of 5-Oct to 26-Oct: the archive misses small models, which overstates tokens per request by about 2K.
#   test models  tokens and requests of stealth (unnamed test) models by type, taken out of the closed-weight breakdown on Open vs Closed Drivers (Peter, 30-Dec);
#             'October split' = that breakdown for 5 to 26-Oct, estimated (october_split.rb)
#   one-offs  three bursts Peter asked to adjust for (30-Dec), taken out with the test models ('Taken out, closed / open'): Tencent Hy4-Flash (launch, 99% on customers' own Tencent keys),
#             Meta Muse Ember 1.1 (free launch; the per-model feed misses its first week, so the share of tokens uses the official dataset) and GPT-5.6 Luna 6 to 12-Sep (only the excess over a normal day)
#   tiers     open-weight tokens by heavy / mid / light model (rules in model_tiers.rb), same per-model dataset
#   BYO keys  tokens sent with the customer's own provider key (per-model feed, from 3-Nov-2026), all labs and Tencent; complete weeks only
#   MODEL ...  tokens of the main models of six labs (Model Replacement tab): models that reached 15%+ of their lab's tokens in some week of 2026, at most 12 a lab by peak share
# Output: clean/or_weekly_drivers.csv (complete Mon-Sun weeks from 1-Dec-2025)
require_relative 'common'
require 'csv'
require_relative 'model_tiers'
require_relative 'output_fix'
OUT = File.join(TU::ROOT, 'clean', 'or_weekly_drivers.csv')
CODEX = File.join(TU::ROOT, 'inputs', 'codex', 'openrouter_model_daily_activity_extended_clean.csv')
mon = Hash.new { |h, d| x = Date.parse(d); h[d] = (x - x.cwday + 1).iso8601 }
last = (TU::TODAY - TU::TODAY.cwday - 6).iso8601
LABS = { 'tencent' => 'Tencent', 'z-ai' => 'Z.ai', 'meta' => 'Meta (Muse)', 'xiaomi' => 'Xiaomi', 'minimax' => 'MiniMax', 'moonshotai' => 'Moonshot', 'qwen' => 'Qwen',
         'nvidia' => 'NVIDIA', 'x-ai' => 'xAI', 'stepfun' => 'StepFun', 'typesafe' => 'TypeSafe' }.freeze
FAM = { 'openai' => [['GPT Luna', /luna/], ['GPT Sol', /sol/], ['GPT Terra', /terra/], ['GPT Astra', /astra/], ['gpt-oss (open-weight)', /gpt-oss/]],
        'anthropic' => [['Claude Opus', /opus/], ['Claude Sonnet', /sonnet/], ['Claude Haiku', /haiku/], ['Claude Fable', /fable/]] }.freeze
CAT = TU.read_csv('or_model_catalog').each_with_object({}) { |r, h| h[r['permaslug']] = h[r['model_clean']] = r['open_weight'] == 'true' }
TIER = %w[heavy mid light].map { |x| [x, "Open-weight #{x} model tokens"] }.to_h.freeze
t = Hash.new { |h, k| h[k] = Hash.new(0.0) }; seen = Hash.new(0)
MLAB = { 'openai' => 'OpenAI', 'anthropic' => 'Anthropic', 'google' => 'Google', 'deepseek' => 'DeepSeek', 'tencent' => 'Tencent', 'z-ai' => 'Z.ai' }.freeze
mt = Hash.new { |h, k| h[k] = Hash.new(0.0) } # [lab, model] => week => tokens
CSV.foreach(File.join(TU::ROOT, 'clean', 'or_rankings_daily_all.csv'), headers: true) do |r|
  next if r['date'] < '2025-12-01'
  w = mon[r['date']]; v = r['total_tokens'].to_f; m = r['model_clean']; a = r['author']
  seen[a] += v
  mt[[a, m.split('/').last.sub(/-20\d\d\z/, '')]][w] += v if MLAB[a]
  t[w][TIER[Tiers.open(m)]] += v if CAT[m]
  t[w]['Google open models (Gemma) tokens'] += v if a == 'google' && m =~ /gemma/
  t[w]["#{LABS[a]} tokens"] += v if LABS[a]
  if FAM[a]
    f = FAM[a].find { |_, rx| m =~ rx }
    t[w]["#{f ? f[0] : (a == 'openai' ? 'Other OpenAI' : 'Other Claude')} tokens"] += v
  end
end
q = Hash.new { |h, k| h[k] = Hash.new(0.0) }; days = Hash.new { |h, k| h[k] = {} }
OFF = TU.read_csv('or_rankings_daily_all_totals').map { |r| [r['date'], r['total_tokens'].to_f] }.to_h
LFL = ['Closed-weight tokens, like-for-like', 'Open-weight tokens, like-for-like', 'Closed-weight requests, like-for-like', 'Open-weight requests, like-for-like'].freeze
STE = ['Stealth tokens', 'Stealth requests'].freeze
TST = ['Test models: fresh input', 'Test models: cached input', 'Test models: reasoning', 'Test models: visible output', 'Test models: requests'].freeze
tst = lambda do |d, m, open, r, vis| # closed only, the same rows as in Open Closed
  next if open != false || m !~ /\Astealth|\Aopenrouter\/|alpha\z/
  [r['input_tokens'].to_f - r['cached_input_tokens'].to_f, r['cached_input_tokens'].to_f, r['reasoning_tokens'].to_f, vis, r['requests'].to_f].each_with_index { |v, i| q[mon[d]][TST[i]] += v }
end
OFL = 'openai/gpt-5.6-luna'; OFD = ('2026-09-06'..'2026-09-12').freeze; OFB = (('2026-08-31'..'2026-09-05').to_a + ('2026-09-14'..'2026-09-20').to_a).freeze
PARTS = ['fresh input', 'cached input', 'reasoning', 'visible output', 'requests'].freeze
OFF1 = { 'Tencent Hy4-Flash' => 'open', 'Meta Muse Ember 1.1' => 'closed', 'GPT-5.6 Luna excess' => 'closed' }.freeze
oo = Hash.new { |h, k| h[k] = Hash.new { |a, b| a[b] = [0.0] * 5 } }; luna = Hash.new { |h, k| h[k] = [0.0] * 5 } # one-off => week => parts
one = lambda do |d, m, r, vis|
  b = m.sub(/-20\d{6}\z/, '')
  x = b == 'tencent/hy4-flash' ? oo['Tencent Hy4-Flash'][mon[d]] : b == 'meta/muse-ember-1.1' ? oo['Meta Muse Ember 1.1'][mon[d]] : (b == OFL && (OFD.cover?(d) || OFB.include?(d)) ? luna[d] : nil)
  x && [r['input_tokens'].to_f - r['cached_input_tokens'].to_f, r['cached_input_tokens'].to_f, r['reasoning_tokens'].to_f, vis, r['requests'].to_f].each_with_index { |v, i| x[i] += v }
end
lfl = lambda do |d, m, text, open, tk, n|
  w = mon[d]
  if m =~ /\Astealth|\Aopenrouter\/|alpha\z/ then q[w][STE[0]] += tk; q[w][STE[1]] += n
  elsif text && !open.nil? && !(m =~ /typesafe/) then q[w][LFL[open ? 1 : 0]] += tk; q[w][LFL[open ? 3 : 2]] += n
  end
end
add = lambda do |d, ts, text, open, n|
  w = mon[d]; days[w][d] = 1
  q[w]['TypeSafe requests'] += n if ts
  q[w][open ? 'Open-weight text requests' : 'Closed-weight text requests'] += n if text && !ts && !open.nil?
end
if File.exist?(CODEX)
  rows_c = CSV.read(CODEX, headers: true).select { |r| r['source_kind'].to_s.start_with?('live') && r['date'] >= '2026-05-17' && r['date'] <= '2026-11-02' }
  got = Hash.new(0.0); rows_c.each { |r| got[r['date']] += r['total_tokens_prompt_plus_completion'].to_f }
  fix = OutputFix.new(CODEX) # visible output before 25-Jul
  rows_c.each do |r|
    next if got[r['date']] < 0.7 * OFF[r['date']].to_f # partial scrape day
    m = r['model_clean']; op = { 'Open-weight' => true, 'Closed-weight' => false }[r['weight_availability']]
    op = CAT[m] if op.nil?; op = CAT[m.sub(/-20\d{6}\z/, '')] if op.nil?
    lfl.(r['date'], m, r['output_modalities'].to_s =~ /text/ && r['model_type'] != 'embedding', op, fix.total(r), r['requests'].to_f)
    tst.(r['date'], m, op, r, fix.visible(r)); one.(r['date'], m, r, fix.visible(r))
    add.(r['date'], r['model_clean'] =~ /typesafe/i || r['provider'] =~ /typesafe/i, r['output_modalities'].to_s =~ /text/, { 'Open-weight' => true, 'Closed-weight' => false }[r['weight_availability']], r['requests'].to_f)
  end
end
tsr = Hash.new(0.0); TU.read_csv('or_weekly_requests_by_category').each { |r| tsr[r['week_start']] += r['requests'].to_f if r['series'].start_with?('typesafe/') } # actual weekly count, OpenRouter's Decisions rankings
TU.read_csv('or_model_daily').each { |r| lfl.(r['date'], r['model_clean'], r['text_output'] == 'true', r['open_weight'] == 'true', r['total_tokens'].to_f, r['requests'].to_f) if r['date'] >= '2026-11-03' }
TU.read_csv('or_model_daily').each { |r| add.(r['date'], r['author'] == 'typesafe', r['text_output'] == 'true', r['open_weight'] == 'true', r['requests'].to_f) if r['date'] >= '2026-11-03' }
TU.read_csv('or_model_daily').each { |r| one.(r['date'], r['model_clean'], r, r['output_visible_tokens'].to_f) if r['date'] >= '2026-11-03' }
base = luna.select { |d, _| OFB.include?(d) }.values
luna.each { |d, a| 5.times { |i| oo['GPT-5.6 Luna excess'][mon[d]][i] += a[i] - base.sum { |x| x[i] } / base.size } if OFD.cover?(d) } unless base.empty?
TU.read_csv('or_model_daily').each { |r| tst.(r['date'], r['model_clean'], r['open_weight'] == 'true', r, r['output_visible_tokens'].to_f) if r['date'] >= '2026-11-03' }
TU.read_csv('or_model_daily_wayback').each { |r| tst.(r['date'], r['model_clean'], r['open_weight'] == 'true', r, r['output_visible_tokens'].to_f) if r['date'] == '2026-11-02' } # last archive day
OCSF = File.join(TU::CLEAN, 'or_october_split.csv')
OCS = File.exist?(OCSF) ? CSV.read(OCSF, headers: true).map { |r| [r['week_start'], r.to_h] }.to_h : {}
OUTC = %w[closed open].flat_map { |k| (PARTS + ['tokens']).map { |p| "Taken out, #{k}: #{p}" } }.freeze
ONEC = OFF1.keys.flat_map { |n| ["One-off, #{n}: tokens", "One-off, #{n}: requests"] }.freeze
SHRC = ['One-offs, share of tokens: closed', 'One-offs, share of tokens: open'].freeze # official dataset, as in the lab chart; Luna's excess from the per-model feed
or1 = Hash.new { |h, k| h[k] = Hash.new(0.0) }
TU.read_csv('or_rankings_daily_all').each { |r| or1[mon[r['date']]][r['model_clean']] += r['total_tokens'].to_f if ['tencent/hy4-flash', 'meta/muse-ember-1.1'].include?(r['model_clean']) }
outv = lambda do |w|
  h = {}
  %w[closed open].each do |k|
    v = (0..4).map { |i| OFF1.select { |_, x| x == k }.keys.sum { |n| oo[n][w][i] } + (k == 'closed' && !OCTE[w] ? q[w][TST[i]] : 0) }
    (PARTS + ['tokens']).zip(v + [v[0, 4].sum]).each { |p, x| h["Taken out, #{k}: #{p}"] = x }
  end
  OFF1.each_key { |n| x = oo[n][w]; t0 = { 'Tencent Hy4-Flash' => 'tencent/hy4-flash', 'Meta Muse Ember 1.1' => 'meta/muse-ember-1.1' }[n]; h["One-off, #{n}: tokens"] = t0 ? or1[w][t0] : x[0, 4].sum; h["One-off, #{n}: requests"] = x[4] }
  h[SHRC[0]] = h['One-off, Meta Muse Ember 1.1: tokens'] + h['One-off, GPT-5.6 Luna excess: tokens']; h[SHRC[1]] = h['One-off, Tencent Hy4-Flash: tokens']; h
end
OCSC = ['October split: closed fresh input', 'October split: closed cached input', 'October split: closed reasoning', 'October split: closed visible output'].freeze
byo = Hash.new { |h, k| h[k] = [0.0, 0.0] }; bdays = Hash.new { |h, k| h[k] = {} }
TU.read_csv('or_model_daily').each do |r|
  next if r['date'] < '2026-11-03'
  w = mon[r['date']]; v = r['byok_prompt_tokens'].to_f + r['byok_completion_tokens'].to_f; bdays[w][r['date']] = 1
  byo[w][0] += v; byo[w][1] += v if r['author'] == 'tencent'
end
bcols = ['BYO key tokens', 'Tencent BYO key tokens']
old = File.exist?(OUT) ? CSV.read(OUT, headers: true).map { |r| [r['week_start'], r.to_h] }.to_h : {}
tcols = ['Google open models (Gemma) tokens'] + LABS.values.map { |l| "#{l} tokens" } + FAM['openai'].map { |f| "#{f[0]} tokens" } + ['Other OpenAI tokens'] + FAM['anthropic'].map { |f| "#{f[0]} tokens" } + ['Other Claude tokens']
qcols = ['TypeSafe requests', 'Closed-weight text requests', 'Open-weight text requests'] # closed first, as in the like-for-like columns (Peter, 30-Dec)
OCTF = File.join(TU::CLEAN, 'or_october_estimate.csv') # october_estimate.rb: weeks of 5 to 26-Oct, no per-model feed
OCTE = File.exist?(OCTF) ? CSV.read(OCTF, headers: true).map { |r| [r['week_start'], r.to_h] }.to_h : {}
OCTC = ['October estimate: closed-weight tokens', 'October estimate: open-weight tokens', 'October estimate: closed-weight requests', 'October estimate: open-weight requests'].freeze
TSIN = 'TypeSafe input share of tokens' # TypeSafe reports no cached input or reasoning; the rest is visible output. Ratio from whatever days each week has
tsi = Hash.new { |h, k| h[k] = [0.0, 0.0] }
tsa = ->(d, i, tk) { x = tsi[mon[d]]; x[0] += i; x[1] += tk }
rows_c.each { |r| tsa.(r['date'], r['input_tokens'].to_f, r['total_tokens_prompt_plus_completion'].to_f) if r['date'] < '2026-10-06' && (r['model_clean'] =~ /typesafe/i || r['provider'] =~ /typesafe/i) } if File.exist?(CODEX)
TU.read_csv('or_model_daily_wayback').each { |r| tsa.(r['date'], r['input_tokens'].to_f, r['total_tokens'].to_f) if r['author'] == 'typesafe' && r['date'] >= '2026-10-06' && r['date'] < '2026-11-03' }
TU.read_csv('or_model_daily').each { |r| tsa.(r['date'], r['input_tokens'].to_f, r['total_tokens'].to_f) if r['author'] == 'typesafe' && r['date'] >= '2026-11-03' }
MODELS = MLAB.keys.flat_map do |a|
  ms = mt.keys.select { |k| k[0] == a }; ws = t.keys.select { |w| w >= '2026-01-05' && w <= last }
  tot = ws.map { |w| [w, ms.sum { |k| mt[k][w] }] }.to_h; ws = ws.select { |w| tot[w] > 0 }
  sh = ms.map { |k| [k, ws.map { |w| mt[k][w] / tot[w] }] }.to_h
  top = ms.select { |k| sh[k].max.to_f >= 0.15 }.max_by(12) { |k| sh[k].max }
  top.sort_by { |k| x = sh[k]; x.each_index.sum { |i| i * x[i] } / x.sum } # oldest first (average week, weighted by share)
end
mcol = ->(k) { "MODEL #{MLAB[k[0]]}: #{k[1]}" }
rows = t.keys.sort.select { |w| w <= last }.map do |w|
  full = days[w].size == 7
  qs = qcols.map { |c| full ? q[w][c].round : (old[w] && old[w][c].to_s != '' ? old[w][c].to_i : nil) }
  est = nil
  if !full && tsr[w] > 0 then qs[0] = tsr[w].round; est = 'OpenRouter Decisions rankings' end
  near = days[w].size >= 5 # w/c 31-Aug and 2-Nov miss one or two days; the ratios still hold
  lq = (LFL + STE).map { |c| near ? q[w][c].round : (old[w] && old[w][c].to_s != '' ? old[w][c].to_i : nil) }
  if qs[0].nil? && w >= '2026-05-18' then qs[0] = (t[w]['TypeSafe tokens'] / 3200.0).round; est = t[w]['TypeSafe tokens'] > 0 ? 'estimate' : nil end
  oe = OCTE[w]
  if oe then qs[0] = oe['TypeSafe requests'].to_i; est = 'OpenRouter Decisions rankings'; lq = LFL.map { |c| oe[c].to_i } + lq[LFL.size..-1] end
  [w] + tcols.map { |c| t[w][c].round } + qs + [est || (old[w] && !full ? old[w]['TypeSafe basis'] : nil)] +
    bcols.each_with_index.map { |c, i| bdays[w].size == 7 ? byo[w][i].round : (old[w] && old[w][c].to_s != '' ? old[w][c].to_i : nil) } + lq + TIER.values.map { |c| t[w][c].round } + OCTC.map { |c| oe ? oe[c].to_i : nil } + [tsi[w][1] > 0 ? (tsi[w][0] / tsi[w][1]).round(5) : (old[w] && old[w][TSIN])]  +
    [TST.last].map { |c| near || !old[w] ? q[w][c].round : old[w][c].to_i } + OCSC.map { |c| OCS[w] ? OCS[w][c].to_i : nil } +
    (File.exist?(CODEX) || w >= '2026-11-09' || !old[w] ? outv.(w).values_at(*(OUTC + ONEC + SHRC)).map(&:round) : (OUTC + ONEC + SHRC).map { |c| old[w][c].to_i }) + MODELS.map { |k| mt[k][w].round }
end
CSV.open(OUT, 'w') { |c| c << ['week_start'] + tcols + qcols + ['TypeSafe basis'] + bcols + LFL + STE + TIER.values + OCTC + [TSIN, TST.last] + OCSC + OUTC + ONEC + SHRC + MODELS.map(&mcol); rows.each { |r| c << r } }
TU.qa('weekly_drivers', 'last week is the last complete week', rows.last[0] == last, "#{rows.first[0]}..#{rows.last[0]}, #{rows.size} weeks")
puts "or_weekly_drivers: #{rows.size} weeks to #{rows.last[0]}"
wid = CSV.open(OUT, &:first).size # workbook formulas read columns B:DZ
TU.qa('weekly_drivers', 'columns fit the range the workbook reads', wid <= 130, "#{wid} of 130")
