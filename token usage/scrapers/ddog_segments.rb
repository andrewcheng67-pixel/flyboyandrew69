# Longer lab / open-weight history + Datadog segment views, from data already collected.
#
# 1) lab_weekly_spliced.csv  - weekly tokens by lab since Jan-2025. OpenRouter's author-share chart (exact, but only
#    52 weeks) from 8-Dec-2025; before that the official rankings-daily dataset (top-50 models/day + "other"),
#    scaled per lab by its page/dataset ratio over the first 8 overlapping weeks (the dataset misses each lab's
#    long tail of small models, e.g. OpenAI ~10-15%).
# 2) open_closed_weekly_spliced.csv - same idea for open- vs closed-weight tokens (dataset models classified with the
#    model catalog; the unattributed "other" bucket is allocated pro rata).
# 3) ddog_segments_quarterly.csv / ddog_segments_weekly.csv - tokens for the three Datadog AI-native segments the
#    note uses: OpenAI, Anthropic, and the rest excluding Chinese labs (and excluding unattributed / anonymous
#    "stealth" models). Quarterly = average tokens per day (so a partial quarter compares fairly); weekly = vs the
#    same week 13 weeks earlier, as in the DDOG note.
# 4) ddog_hosting_mix_monthly.csv - who serves the tokens (from provider pages, Sep-2026 onward): share of
#    Chinese-lab model tokens served by non-Chinese hosts, i.e. volume that sits with potential Datadog customers.
require_relative 'common'

SRC = 'ddog-segments'
SPLICE = '2025-12-08'
wk = ->(d) { TU.week_start(Date.parse(d)).iso8601 }
last_full_day = Date.parse(TU.read_csv('or_rankings_daily_all_totals').map { |r| r['date'] }.max)

# ---------- dataset (keyed) daily rows -> weekly by author / weight class ----------
cat = TU.read_csv('or_model_catalog')
ow_ps = cat.map { |r| [r['permaslug'], r['open_weight']] }.to_h
ow_mc = cat.map { |r| [r['model_clean'], r['open_weight']] }.to_h
CLOSED_LABS = %w[openai anthropic google x-ai amazon cohere inflection perplexity].freeze
open_weight = lambda do |r|
  v = ow_ps[r['model_permaslug']] || ow_mc[r['model_clean']]
  return v == 'true' unless v.nil?
  !CLOSED_LABS.include?(r['author']) # unlisted older previews (mostly Gemini) fall back to the lab's norm
end
rd = TU.read_csv('or_rankings_daily_all')
days_in_week = Hash.new { |h, k| h[k] = {} }
kw = Hash.new(0.0)     # [week, author] -> tokens (dataset)
kt = Hash.new(0.0)     # week -> total tokens (dataset, incl. other)
koc = Hash.new(0.0)    # [week, open|closed] -> attributed tokens
rd.each do |r|
  w = wk.(r['date']); v = r['total_tokens'].to_f
  days_in_week[w][r['date']] = 1
  kt[w] += v
  next if r['model_permaslug'] == 'other'
  kw[[w, r['author']]] += v
  koc[[w, open_weight.(r) ? 'open' : 'closed']] += v
end
kweeks = days_in_week.select { |w, ds| ds.size == 7 }.keys.sort

# ---------- page (author-share chart) ----------
pg = TU.read_csv('or_weekly_author_tokens').select { |r| r['complete_week'] == 'true' && r['week_start'] >= SPLICE }
pw = Hash.new(0.0); pg.each { |r| pw[[r['week_start'], r['series']]] += r['value'].to_f }
pweeks = pg.map { |r| r['week_start'] }.uniq.sort
overlap = (pweeks & kweeks).first(8)
authors = (pg.map { |r| r['series'] } + kw.keys.map(&:last)).uniq - ['Others']
scale = authors.map do |a|
  k = overlap.sum { |w| kw[[w, a]] }; p = overlap.sum { |w| pw[[w, a]] }
  [a, k > 0 && p > 0 ? p / k : 1.0]
end.to_h
TU.qa(SRC, 'splice scale factors (page/dataset, 8 overlap weeks)', scale.slice('openai', 'anthropic', 'google', 'deepseek').values.all? { |s| s.between?(0.8, 1.4) },
      scale.slice('openai', 'anthropic', 'google', 'deepseek', 'tencent').map { |a, s| "#{a} #{s.round(2)}" }.join(', '))

lab_rows = []
kweeks.select { |w| w < SPLICE }.each do |w|
  authors.each { |a| v = kw[[w, a]] * scale[a]; lab_rows << { 'week_start' => w, 'author' => a, 'tokens' => v.round, 'source' => 'dataset_scaled' } if v > 0 }
  lab_rows << { 'week_start' => w, 'author' => 'TOTAL', 'tokens' => kt[w].round, 'source' => 'dataset_total' }
end
pweeks.each do |w|
  pg.select { |r| r['week_start'] == w && r['series'] != 'Others' }.group_by { |r| r['series'] }.each do |a, rs|
    lab_rows << { 'week_start' => w, 'author' => a, 'tokens' => rs.sum { |r| r['value'].to_f }.round, 'source' => 'page' }
  end
  lab_rows << { 'week_start' => w, 'author' => 'TOTAL', 'tokens' => pg.select { |r| r['week_start'] == w }.sum { |r| r['value'].to_f }.round, 'source' => 'page_total' }
end
TU.qa(SRC, 'lab_weekly_spliced duplicates', !TU.dupes?(lab_rows, %w[week_start author]))
TU.write_csv('lab_weekly_spliced', lab_rows)

# ---------- open vs closed ----------
poc = TU.read_csv('or_weekly_open_closed').select { |r| r['complete_week'] == 'true' && r['week_start'] >= SPLICE }
oc_rows = []
kweeks.select { |w| w < SPLICE }.each do |w|
  att = koc[[w, 'open']] + koc[[w, 'closed']]
  next if att <= 0
  sh = koc[[w, 'open']] / att
  oc_rows << { 'week_start' => w, 'open' => (kt[w] * sh).round, 'closed' => (kt[w] * (1 - sh)).round, 'source' => 'dataset' }
end
poc.group_by { |r| r['week_start'] }.sort.each do |w, rs|
  oc_rows << { 'week_start' => w, 'open' => rs.find { |r| r['series'] == 'open' }['value'].to_f.round, 'closed' => rs.find { |r| r['series'] == 'closed' }['value'].to_f.round, 'source' => 'page' }
end
# overlap check: dataset open share vs page open share
diffs = poc.map { |r| r['week_start'] }.uniq.first(12).map do |w|
  att = koc[[w, 'open']] + koc[[w, 'closed']]
  pr = poc.select { |r| r['week_start'] == w }; po = pr.find { |r| r['series'] == 'open' }['value'].to_f; pc = pr.find { |r| r['series'] == 'closed' }['value'].to_f
  att > 0 ? ((koc[[w, 'open']] / att - po / (po + pc)) * 100).abs : nil
end.compact
TU.qa(SRC, 'open share: dataset vs page, 12 overlap weeks (pts)', diffs.max.to_f < 6, "mean #{(diffs.sum / diffs.size).round(1)} max #{diffs.max.round(1)}")
TU.write_csv('open_closed_weekly_spliced', oc_rows.sort_by { |r| r['week_start'] })

# ---------- Datadog segments ----------
EXCL = %w[other stealth].freeze
segment = lambda do |a|
  return nil if EXCL.include?(a)
  return 'OpenAI' if a == 'openai'
  return 'Anthropic' if a == 'anthropic'
  TU.chinese?(a) ? 'Chinese labs' : 'Rest ex-China'
end
SEGS = ['OpenAI', 'Anthropic', 'Rest ex-China', 'Chinese labs'].freeze
qkey = ->(d) { "Q#{(d[5, 2].to_i - 1) / 3 + 1}-#{d[2, 2]}" }
qd = Hash.new { |h, k| h[k] = {} }; qs = Hash.new(0.0); qoss = Hash.new(0.0)
ws = Hash.new(0.0)
rd.each do |r|
  s = segment.(r['author']); next unless s
  q = qkey.(r['date']); qd[q][r['date']] = 1; v = r['total_tokens'].to_f
  qs[[q, s]] += v
  qoss[q] += v if s == 'OpenAI' && open_weight.(r)
  ws[[wk.(r['date']), s]] += v
end
qlist = qd.keys.sort_by { |q| [q[3, 2], q[1]] }
qrows = []
qlist.each_with_index do |q, i|
  n = qd[q].size
  SEGS.each do |s|
    pdv = qs[[q, s]] / n
    prev = i > 0 ? qs[[qlist[i - 1], s]] / qd[qlist[i - 1]].size : nil
    qrows << { 'quarter' => q, 'days' => n, 'segment' => s, 'tokens_per_day' => pdv.round,
               'qoq_pct' => prev && prev > 0 ? ((pdv / prev - 1) * 100).round(1) : nil,
               'openai_open_weight_share' => s == 'OpenAI' && qs[[q, s]] > 0 ? (qoss[q] / qs[[q, s]] * 100).round(1) : nil }
  end
end
TU.write_csv('ddog_segments_quarterly', qrows)
wrows = []
kweeks.each do |w|
  p = (Date.parse(w) - 91).iso8601
  SEGS.each do |s|
    v = ws[[w, s]]; pv = ws[[p, s]]
    wrows << { 'week_start' => w, 'segment' => s, 'tokens' => v.round, 'vs_q_pct' => pv > 0 ? ((v / pv - 1) * 100).round(1) : nil }
  end
end
TU.write_csv('ddog_segments_weekly', wrows)
TU.qa(SRC, 'segments coverage', qrows.any? && wrows.any?, "#{qlist.first}..#{qlist.last} (#{qlist.last} = #{qd[qlist.last].size} days); weeks #{kweeks.first}..#{kweeks.last}")

# ---------- hosting mix (who serves the tokens) ----------
CN_HOSTS = %w[tencent deepseek stepfun minimax alibaba baidu xiaomi streamlake z-ai moonshotai siliconflow volcengine bytedance meituan kwaipilot zhipuai baichuan iflytek sensenova].freeze
pm = TU.read_csv('or_provider_model_daily')
hm = Hash.new(0.0)
pm.each do |r|
  next unless r['date'] < (last_full_day + 1).iso8601
  m = r['date'][0, 7]; v = r['tokens'].to_f
  cn_model = TU.chinese?(r['author']); cn_host = CN_HOSTS.any? { |h| r['provider_slug'].to_s.start_with?(h) }
  hm[[m, 'chinese_models']] += v if cn_model
  hm[[m, 'chinese_models_on_non_chinese_hosts']] += v if cn_model && !cn_host
  hm[[m, 'all']] += v
  hm[[m, 'non_chinese_hosts']] += v unless cn_host
end
mrows = hm.keys.map(&:first).uniq.sort.map do |m|
  { 'month' => m, 'all_tokens' => hm[[m, 'all']].round, 'chinese_model_tokens' => hm[[m, 'chinese_models']].round,
    'pct_chinese_models_served_outside_china' => hm[[m, 'chinese_models']] > 0 ? (hm[[m, 'chinese_models_on_non_chinese_hosts']] / hm[[m, 'chinese_models']] * 100).round(1) : nil,
    'pct_all_tokens_on_non_chinese_hosts' => hm[[m, 'all']] > 0 ? (hm[[m, 'non_chinese_hosts']] / hm[[m, 'all']] * 100).round(1) : nil }
end
TU.write_csv('ddog_hosting_mix_monthly', mrows)
puts "ddog_segments done: #{lab_rows.size} lab-week rows, #{oc_rows.size} open/closed weeks, #{qrows.size} quarter rows, hosting months #{mrows.map { |r| r['month'] }.join(',')}"
