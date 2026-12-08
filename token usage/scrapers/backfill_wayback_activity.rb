# One-off: rebuild OpenRouter per-model daily activity for days nobody scraped live, from Internet Archive
# (Wayback Machine) captures of the model-activity endpoint. Each capture holds ~30 days for one model.
# Gap days: 3-4 Sep-2026 (partial/missing in the senior associate's scrape) and 6-Oct..2-Nov-2026 (between the
# senior associate's last refresh and our first). Coverage is partial (only models someone archived), so use it
# for ratios (cached share, tool calls/request, tokens/request, token mix), not totals.
# Usage: ruby scrapers/backfill_wayback_activity.rb   -> clean/or_model_daily_wayback.csv
require_relative 'common'
require 'cgi'

SRC = 'wayback-activity'
GAP = (%w[2026-09-03 2026-09-04] + (Date.new(2026, 10, 6)..Date.new(2026, 11, 2)).map(&:iso8601)).freeze
CDX = 'https://web.archive.org/cdx/search/cdx?url=openrouter.ai/api/frontend/v1/stats/model-activity*' \
      '&from=20260905&to=20261201&output=json&fl=timestamp,original&filter=statuscode:200&limit=10000'

caps = JSON.parse(TU.get(CDX, sleep_s: 1))[1..] || []
TU.save_raw('wayback/cdx_model_activity.json', JSON.generate(caps))
by = caps.group_by { |_, url| q = CGI.parse(url.split('?', 2)[1].to_s); [q['permaslug']&.first, q['variant']&.first || 'standard'] }
by.delete_if { |(ps, _), _| ps.nil? }

# A capture taken on day C holds complete days C-30..C-1 (day C itself is partial).
covers = ->(ts) { c = Date.strptime(ts[0, 8], '%Y%m%d'); ((c - 30)..(c - 1)).map(&:iso8601) & GAP }
plan = []
by.each do |key, list|
  need = GAP.dup
  options = list.map { |ts, url| [ts, url, covers.(ts)] }
  while need.any?
    best = options.max_by { |_, _, cv| (cv & need).size }
    break if best.nil? || (best[2] & need).empty?
    plan << [key, best[0], best[1]]
    need -= best[2]
  end
end
puts "captures listed: #{caps.size}; models: #{by.size}; fetches planned: #{plan.size}"

int = ->(v) { v.nil? ? nil : v.to_i }
cat = TU.read_csv('or_model_catalog').map { |r| [r['permaslug'], r] }.to_h
best = {} # [date, permaslug, variant] -> [capture ts, row]
errors = []
plan.each_with_index do |((ps, variant), ts, url), i|
  begin
    body = TU.get("https://web.archive.org/web/#{ts}id_/#{url}", sleep_s: 1.2)
    TU.save_raw("wayback/model_activity_#{ps.tr('/:', '__')}_#{variant}_#{ts}.json", body)
    arr = JSON.parse(body).dig('data', 'analytics') || []
    cday = Date.strptime(ts[0, 8], '%Y%m%d')
    arr.each do |r|
      d = r['date'].to_s[0, 10]
      next unless GAP.include?(d) && Date.parse(d) < cday
      k = [d, r['model_permaslug'] || ps, r['variant'] || variant]
      best[k] = [ts, r] if best[k].nil? || ts > best[k][0] # latest capture wins (most settled numbers)
    end
  rescue => e
    errors << "#{ps} #{ts}: #{e.message[0, 60]}"
  end
  puts "  #{i + 1}/#{plan.size}" if ((i + 1) % 50).zero?
end
TU.qa(SRC, 'wayback fetch errors', errors.size <= plan.size * 0.05, "#{errors.size} errors / #{plan.size} fetches")

rows = best.map do |(d, ps, variant), (ts, r)|
  m = cat[ps] || {}
  prompt = int.(r['total_prompt_tokens']); comp = int.(r['total_completion_tokens']); reas = int.(r['total_native_tokens_reasoning'])
  { 'date' => d, 'permaslug' => ps, 'variant' => variant, 'model_clean' => m['model_clean'] || TU.model_clean(ps),
    'author' => m['author'] || TU.author(ps), 'open_weight' => m['open_weight'], 'text_output' => m['text_output'],
    'input_tokens' => prompt, 'cached_input_tokens' => int.(r['total_native_tokens_cached']),
    'completion_tokens' => comp, 'reasoning_tokens' => reas,
    'output_visible_tokens' => (comp && reas ? [comp - reas, 0].max : nil),
    'total_tokens' => (prompt && comp ? prompt + comp : nil),
    'requests' => int.(r['count']), 'tool_calls' => int.(r['total_tool_calls']), 'capture' => ts }
end
TU.qa(SRC, 'duplicates', !TU.dupes?(rows, %w[date permaslug variant]))
TU.write_csv('or_model_daily_wayback', rows.sort_by { |r| [r['date'], r['permaslug'], r['variant'].to_s] })
off = TU.read_csv('or_rankings_daily_all_totals').map { |r| [r['date'], r['total_tokens'].to_f] }.to_h
cov = rows.group_by { |r| r['date'] }.map { |d, rs| [d, off[d] ? rs.sum { |r| r['total_tokens'].to_f } / off[d] : nil] }.sort
TU.qa(SRC, 'coverage vs official daily totals', cov.all? { |_, c| c && c > 0.5 }, cov.map { |d, c| "#{d[5, 5]} #{c && (c * 100).round}%" }.join(', '))
puts "or_model_daily_wayback: #{rows.size} rows"
