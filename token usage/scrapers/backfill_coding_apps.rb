# One-off backfill: OpenRouter coding-app weekly tokens before the daily scraper's Sep-2025 start.
# Usage: ruby scrapers/backfill_coding_apps.rb [from=2025-01-06] [to=2025-08-25]  (needs OPENROUTER_API_KEY)
require_relative 'common'
KEY = ENV['OPENROUTER_API_KEY'].to_s
abort 'OPENROUTER_API_KEY not set' if KEY.empty?
from = TU.week_start(Date.parse(ARGV[0] || '2025-01-06'))
to = TU.week_start(Date.parse(ARGV[1] || '2025-08-25'))
rows = []
wk = from
while wk <= to
  [0, 50].each do |off|
    url = 'https://openrouter.ai/api/v1/datasets/app-rankings?' + URI.encode_www_form(category: 'coding', start_date: wk.iso8601, end_date: (wk + 6).iso8601, limit: 50, offset: off)
    body = TU.get(url, headers: { 'Authorization' => "Bearer #{KEY}" }, sleep_s: 2.2)
    TU.save_raw("openrouter/datasets/apps_coding_#{wk}_#{off}.json", body)
    d = JSON.parse(body)['data']
    d.each { |a| rows << { 'week_start' => wk.iso8601, 'rank' => a['rank'], 'app_id' => a['app_id'], 'app_name' => a['app_name'], 'total_tokens' => a['total_tokens'].to_i, 'total_requests' => a['total_requests'] } }
    break if d.size < 50
  end
  wk += 7
end
TU.qa('openrouter-datasets', 'coding apps backfill duplicates', !TU.dupes?(rows, %w[week_start app_id]))
TU.upsert_csv('or_coding_apps_weekly', rows, %w[week_start app_id])
puts "backfilled #{rows.size} rows, #{from}..#{to}"
