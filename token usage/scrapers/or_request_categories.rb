# Weekly OpenRouter requests by model for the non-text rankings pages: decisions (TypeSafe Jev, Perplexity Decider...), embeddings, image, video, speech -> clean/or_weekly_requests_by_category.csv
# Same feed as the text page in or_rankings.rb. Complete history, including October 2026, when no per-model feed was saved. Added 30-Dec-2026 after Peter compared TypeSafe with the website.
# NB: openrouter.ai/rankings/routers shows "Jev Router" (~1-3M requests a week), a different TypeSafe product: it forwards requests to other models. The Jev models are on /rankings/decisions.
require_relative 'common'
SEGS = %w[decisions embeddings image video speech].freeze
URL = 'https://openrouter.ai/api/frontend/v1/public/stats/rankings/modality-chart?routeSegment='
got = SEGS.map { |s| b = TU.get(URL + s); TU.save_raw("openrouter/rankings_modality-chart-#{s}.json", b); [s, JSON.parse(b)['data']['data']] }.to_h
rows = got.flat_map do |s, pts|
  pts = pts.drop(1) unless s == 'decisions' # the oldest point of a rolling window is a partial week; decisions starts with its launch week
  pts.flat_map { |pt| w = pt['x'][0, 10]; pt['ys'].map { |k, v| { 'week_start' => w, 'category' => s, 'series' => k, 'requests' => v, 'complete_week' => Date.parse(w) + 7 <= TU::TODAY } } }
end
TU.qa('or_request_categories', 'all categories fetched', got.values.all? { |v| v.size > 5 }, got.map { |s, v| "#{s} #{v.size} weeks" }.join(', '))
abort 'or_request_categories: a category came back empty, file not changed' unless got.values.all? { |v| v.size > 5 }
TU.replace_periods_csv('or_weekly_requests_by_category', rows, 'week_start', %w[week_start category series])
ts = Hash.new(0.0); rows.each { |r| ts[r['week_start']] += r['requests'].to_f if r['category'] == 'decisions' && r['series'].start_with?('typesafe/') }
feed = Hash.new(0.0); days = Hash.new { |h, k| h[k] = {} }
TU.read_csv('or_model_daily').each { |r| d = Date.parse(r['date']); w = (d - (d.cwday - 1)).to_s; days[w][r['date']] = 1; feed[w] += r['requests'].to_f if r['author'] == 'typesafe' }
gap = ts.keys.select { |w| days[w].size == 7 && feed[w] > 0 && Date.parse(w) + 7 <= TU::TODAY }.map { |w| (feed[w] / ts[w] - 1).abs }
TU.qa('or_request_categories', 'TypeSafe requests match the per-model feed within 1%', gap.max.to_f < 0.01, "#{gap.size} weeks, largest gap #{(gap.max.to_f * 100).round(2)}%")
