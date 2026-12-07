# Vercel AI Gateway leaderboard (public API behind vercel.com/ai-gateway/leaderboards).
#   Daily share by lab ("chef") of tokens / requests / spend, from 2025-10-01 (API floor).
#   Open- vs closed-weight share per day, derived exactly:
#     the API's weights=open|closed filter re-normalises to 100% within the subset, so
#     open share = DeepSeek share of all / DeepSeek share of open-only  (DeepSeek is all open-weight)
#     closed share = Anthropic share of all / Anthropic share of closed-only (Anthropic is all closed)
#   The two are computed independently and must sum to ~100% (QA check).
require_relative 'common'

SRC = 'vercel'
API = 'https://vercel.com/api/ai/v5/gateway-model-leaderboard'
FROM = '2025-10-01'
TO = (TU::TODAY - 1).iso8601
METRICS = %w[tokens requests cost].freeze

def pull(extra, name)
  body = TU.get("#{API}?view=models&metric=tokens&from=#{FROM}&to=#{TO}#{extra}")
  TU.save_raw("vercel/#{name}.json", body)
  h = {}
  JSON.parse(body).each { |r| h[[r['day'][0, 10], r['metric']]] = r['chef_values'].to_h if METRICS.include?(r['metric']) }
  h
end

all = pull('', 'labs_all')
open = pull('&weights=open', 'labs_open_only')
closed = pull('&weights=closed', 'labs_closed_only')

lab_rows = []
all.each do |(d, m), vals|
  vals.each { |lab, pct| lab_rows << { 'date' => d, 'metric' => m, 'lab' => lab, 'share' => pct.to_f / 100 } }
end
sums = all.map { |_, v| v.values.sum }
TU.qa(SRC, 'lab shares sum to 100%', sums.all? { |s| (s - 100).abs < 0.5 }, "min #{sums.min&.round(2)} max #{sums.max&.round(2)}")
TU.qa(SRC, 'lab share duplicates', !TU.dupes?(lab_rows, %w[date metric lab]))
TU.upsert_csv('vercel_lab_daily_share', lab_rows, %w[date metric lab])

oc_rows = []
bad = 0
all.each do |(d, m), vals|
  o = open[[d, m]] || {}
  c = closed[[d, m]] || {}
  ds = o['deepseek'].to_f > 0 ? vals['deepseek'].to_f / o['deepseek'].to_f : nil
  an = c['anthropic'].to_f > 0 ? vals['anthropic'].to_f / c['anthropic'].to_f : nil
  open_sh = if ds && an then (ds + (1 - an)) / 2 elsif ds then ds elsif an then 1 - an end
  next unless open_sh
  bad += 1 if ds && an && (ds + an - 1).abs > 0.01
  oc_rows << { 'date' => d, 'metric' => m, 'open_weight_share' => open_sh.round(6), 'closed_weight_share' => (1 - open_sh).round(6),
               'check_sum' => ds && an ? (ds + an).round(4) : nil }
end
TU.qa(SRC, 'open+closed derivations agree (within 1pt)', bad.zero?, "#{bad} day-metrics off")
TU.upsert_csv('vercel_open_closed_daily', oc_rows, %w[date metric])
dates = oc_rows.map { |r| r['date'] }.sort
TU.qa(SRC, 'open/closed coverage', dates.any?, "#{dates.first}..#{dates.last}")
puts 'vercel done'
