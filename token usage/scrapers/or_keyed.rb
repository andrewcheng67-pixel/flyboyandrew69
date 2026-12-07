# OpenRouter official datasets (need OPENROUTER_API_KEY in the environment; never written to disk).
#   /api/v1/datasets/rankings-daily  -> daily top-50 models + "other" since 2025-01-01 (exact totals)
#       also: modality=text (text models only) and context_bucket=1K..10M (weekly)
#   /api/v1/datasets/app-rankings    -> weekly coding-agent tokens AND requests (category=coding)
# Limits: 30 requests/min, 500/day per account -> we sleep 2.2s between calls and only refetch recent windows.
# Citation required when republishing: "Source: OpenRouter (openrouter.ai/rankings), as of <date>."
require_relative 'common'

SRC = 'openrouter-datasets'
KEY = ENV['OPENROUTER_API_KEY'].to_s
if KEY.empty?
  TU.qa(SRC, 'api key present', false, 'OPENROUTER_API_KEY not set - skipped')
  exit 0
end
HDR = { 'Authorization' => "Bearer #{KEY}" }
API = 'https://openrouter.ai/api/v1/datasets'
YDAY = TU::TODAY - 1

def call(path, params, raw_name)
  url = "#{API}/#{path}?" + URI.encode_www_form(params)
  body = TU.get(url, headers: HDR, sleep_s: 2.2)
  TU.save_raw("openrouter/datasets/#{raw_name}.json", body)
  JSON.parse(body)
end

def windows(from, to, days)
  out = []
  s = from
  while s <= to
    e = [s + days - 1, to].min
    out << [s, e]
    s = e + 1
  end
  out
end

# Refetch from (last date already held - 7 days) so late restatements are picked up
def resume_from(name, date_field, floor)
  have = TU.read_csv(name).map { |r| r[date_field] }.compact.max
  have ? [Date.parse(have) - 7, floor].max : floor
end

# 1) Daily top-50 + other, all models and text-only
{ 'all' => {}, 'text' => { modality: 'text' } }.each do |seg, extra|
  name = "or_rankings_daily_#{seg}"
  rows = []
  windows(resume_from(name, 'date', Date.new(2025, 1, 1)), YDAY, 30).each do |s, e|
    j = call('rankings-daily', { start_date: s.iso8601, end_date: e.iso8601, period: 'day' }.merge(extra), "rankings_daily_#{seg}_#{s}")
    j['data'].each do |r|
      ps = r['model_permaslug']
      rows << { 'date' => r['date'], 'model_permaslug' => ps, 'model_clean' => ps == 'other' ? 'other' : TU.model_clean(ps),
                'author' => ps == 'other' ? 'other' : TU.author(ps), 'total_tokens' => r['total_tokens'].to_i }
    end
  end
  TU.qa(SRC, "#{name} duplicates", !TU.dupes?(rows, %w[date model_permaslug]))
  all = TU.upsert_csv(name, rows, %w[date model_permaslug])
  # Daily totals and lab totals (top-50 by author + other)
  tot = all.group_by { |r| r['date'] }.map do |d, rs|
    { 'date' => d, 'total_tokens' => rs.sum { |r| r['total_tokens'].to_f }, 'top50_tokens' => rs.reject { |r| r['model_permaslug'] == 'other' }.sum { |r| r['total_tokens'].to_f } }
  end
  TU.write_csv("#{name}_totals", tot.sort_by { |r| r['date'] })
  dates = tot.map { |r| r['date'] }.sort
  TU.qa(SRC, "#{name} coverage", dates.any?, "#{dates.first}..#{dates.last}")
end

# 2) Context-length buckets (weekly, exact dataset)
ctx_rows = []
%w[1K 10K 100K 1M 10M].each do |b|
  windows(resume_from('or_context_bucket_weekly', 'date', Date.new(2025, 1, 6)), YDAY, 180).each do |s, e|
    j = call('rankings-daily', { start_date: s.iso8601, end_date: e.iso8601, period: 'week', context_bucket: b }, "context_#{b}_#{s}")
    j['data'].group_by { |r| r['date'] }.each do |d, rs|
      ctx_rows << { 'date' => d, 'context_bucket' => b, 'total_tokens' => rs.sum { |r| r['total_tokens'].to_f } }
    end
  end
end
TU.upsert_csv('or_context_bucket_weekly', ctx_rows, %w[date context_bucket]) if ctx_rows.any?

# 3) Coding apps: weekly (Mon-Sun) tokens + requests, top 100
app_rows = []
start = TU.week_start(resume_from('or_coding_apps_weekly', 'week_start', Date.new(2025, 9, 1)))
wk = start
while wk + 6 <= YDAY
  [0, 50].each do |off|
    j = call('app-rankings', { category: 'coding', start_date: wk.iso8601, end_date: (wk + 6).iso8601, limit: 50, offset: off }, "apps_coding_#{wk}_#{off}")
    j['data'].each do |a|
      app_rows << { 'week_start' => wk.iso8601, 'rank' => a['rank'], 'app_id' => a['app_id'], 'app_name' => a['app_name'],
                    'total_tokens' => a['total_tokens'].to_i, 'total_requests' => a['total_requests'] }
    end
    break if j['data'].size < 50
  end
  wk += 7
end
TU.upsert_csv('or_coding_apps_weekly', app_rows, %w[week_start app_id]) if app_rows.any?
TU.qa(SRC, 'coding apps weekly', app_rows.any?, "#{app_rows.size} rows from #{start}")
puts 'or_keyed done'
