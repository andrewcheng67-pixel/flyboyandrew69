# History for the per-request / caching / token-mix charts before our own collection (3-Nov-2026 onward).
# Sources, in order of preference:
#   1. Senior associate's Codex per-model scrape (inputs/codex/openrouter_model_daily_activity_extended_clean.csv),
#      live model-activity endpoint rows only (17-May to 5-Oct-2026). Its 'date' column is the endpoint date, which
#      matches OpenRouter's official daily totals; the old model's tabs use the website chart date (one day earlier).
#      Pre-May rows are sparse Wayback snapshots of a few models and are not used.
#   2. Internet Archive captures of the same endpoint (clean/or_model_daily_wayback.csv, backfill_wayback_activity.rb)
#      for the days nobody scraped: 3-4 Sep and 6-Oct..2-Nov-2026. Archived models only, but 83-95% of official daily tokens.
# Fixed 30-Dec-2026: (a) models the scrape tags "Unverified" (mainly TypeSafe, launched 18-Sep) take their open/closed flag from OpenRouter's
#      catalogue, so TypeSafe counts as closed-weight in every week, not only from 7-Oct; (b) on 3-Sep and 6-Oct the partial scrape was
#      added to the archive capture (counted twice); now only the archive capture is used.
# Days whose captured tokens are below 70% of OpenRouter's official daily total are dropped (partial scrape days).
# Output: clean/or_daily_totals_sra.csv (or_daily_totals.csv columns + source, coverage_pct).
# Visible output (and so total tokens) up to 24-Jul-2026 is corrected to OpenRouter's official totals: output_fix.rb.
require_relative 'common'
require_relative 'output_fix'

SRC = 'history-import'
CODEX = File.join(TU::ROOT, 'inputs', 'codex', 'openrouter_model_daily_activity_extended_clean.csv')
MIN_COV = 0.70
off = TU.read_csv('or_rankings_daily_all_totals').map { |r| [r['date'], r['total_tokens'].to_f] }.to_h
F = %w[input_tokens cached_input_tokens completion_tokens reasoning_tokens output_visible_tokens total_tokens requests tool_calls].freeze
agg = Hash.new { |h, k| h[k] = Hash.new(0.0) }
all = Hash.new(0.0)
src = {}
CAT = TU.read_csv('or_model_catalog').each_with_object({}) { |r, h| h[r['permaslug']] = h[r['model_clean']] = r['open_weight'] == 'true' ? 'open_weight' : 'closed_weight' }
add = lambda do |d, segs, vals, source|
  segs.each { |s| F.each { |f| agg[[d, s]][f] += vals[f].to_f } }
  all[d] += vals['total_tokens'].to_f
  src[d] = source
end

if File.exist?(CODEX)
  fix = OutputFix.new(CODEX)
  TU.qa(SRC, 'visible output before 25-Jul corrected', fix.covered > 0.5, "#{(fix.covered * 100).round}% of tokens matched to official totals; other models x#{fix.ratio['Open-weight'].round(2)} open, x#{fix.ratio['Closed-weight'].round(2)} closed")
  CSV.foreach(CODEX, headers: true) do |r|
    next unless r['source_kind'].to_s.start_with?('live')
    d = r['date']
    text = r['output_modalities'].to_s.split(/[|,;+ ]/).include?('text') && r['model_type'] != 'embedding'
    w = { 'Open-weight' => 'open_weight', 'Closed-weight' => 'closed_weight' }[r['weight_availability']] || CAT[r['model_clean']] || CAT[r['model_clean'].to_s.sub(/-20\d{6}\z/, '')]
    segs = [w, (text ? 'text_models' : nil)].compact
    vis = fix.visible(r); rea = r['reasoning_tokens'].to_f
    add.(d, segs, { 'input_tokens' => r['input_tokens'], 'cached_input_tokens' => r['cached_input_tokens'], 'completion_tokens' => vis + rea,
                    'reasoning_tokens' => rea, 'output_visible_tokens' => vis, 'total_tokens' => fix.total(r),
                    'requests' => r['requests'], 'tool_calls' => r['tool_calls'] }, 'senior associate scrape')
  end
else
  TU.qa(SRC, 'Codex per-model file present', false, CODEX)
end

codex_days = all.keys.select { |d| off[d] && all[d] / off[d] >= MIN_COV }
wb = TU.read_csv('or_model_daily_wayback')
(wb.map { |r| r['date'] }.uniq - codex_days).each { |d| %w[text_models open_weight closed_weight].each { |s| agg.delete([d, s]) }; all.delete(d) } # drop partial scrape days
wb.each do |r|
  d = r['date']
  next if codex_days.include?(d) # live scrape wins where it is complete
  segs = [{ 'true' => 'open_weight', 'false' => 'closed_weight' }[r['open_weight'].to_s], (r['text_output'].to_s == 'true' ? 'text_models' : nil)].compact
  add.(d, segs, r, 'Internet Archive captures')
end

rows = []
agg.keys.map(&:first).uniq.sort.each do |d|
  cov = off[d] ? all[d] / off[d] : nil
  next unless cov && cov >= MIN_COV
  %w[text_models open_weight closed_weight].each do |s|
    a = agg[[d, s]]
    next if a['requests'] <= 0
    rows << { 'date' => d, 'segment' => s }.merge(F.map { |f| [f, a[f].round] }.to_h).merge('models' => nil, 'source' => src[d], 'coverage_pct' => (cov * 100).round(1))
  end
end
# October correction (30-Dec-2026): the archive copies miss many models, mostly closed-weight. Scale 6-Oct to 2-Nov so each week matches october_estimate.rb (open, closed)
# and OpenRouter's complete weekly text requests (text models). The mix inside a day (input, cached, output, reasoning; tool calls per request) stays the archive's.
EST = File.join(TU::CLEAN, 'or_october_estimate.csv')
if File.exist?(EST)
  monday = ->(d) { x = Date.parse(d); (x - (x.cwday - 1)).to_s }
  oe = CSV.read(EST, headers: true).map { |r| [r['week_start'], r] }.to_h
  live = TU.read_csv('or_daily_totals').select { |r| r['date'] >= '2026-11-09' && r['date'] <= '2026-11-22' }
  off_t = Hash.new(0.0); TU.read_csv('or_weekly_text_requests_author').each { |r| off_t[r['week_start']] += r['value'].to_f }
  sum = ->(set, w, sg, c) { set.select { |r| r['segment'] == sg && monday.(r['date']) == w }.map { |r| r[c].to_f }.sum }
  nb = %w[2026-09-21 2026-09-28].map { |w| [rows, w] } + %w[2026-11-09 2026-11-16].map { |w| [live, w] }
  kr = nb.map { |z, w| sum.(z, w, 'text_models', 'requests') / off_t[w] }.sum / nb.size # this feed's normal share of official text requests
  kt = nb.map { |z, w| sum.(z, w, 'text_models', 'total_tokens') / (sum.(z, w, 'open_weight', 'total_tokens') + sum.(z, w, 'closed_weight', 'total_tokens')) }.sum / nb.size
  fac = {}
  oe.each do |w, r|
    tg = { 'closed_weight' => [r['October estimate: closed-weight tokens'].to_f, r['October estimate: closed-weight requests'].to_f],
           'open_weight' => [r['October estimate: open-weight tokens'].to_f, r['October estimate: open-weight requests'].to_f] }
    tg['text_models'] = [(tg['closed_weight'][0] + tg['open_weight'][0]) * kt, off_t[w] * kr]
    tg.each do |sg, (tk, rq)|
      ar = rows.select { |x| x['segment'] == sg && monday.(x['date']) == w }; ok, ax = ar.partition { |x| x['source'] !~ /Internet Archive/ }
      fac[[w, sg]] = [[tk, 'total_tokens'], [rq, 'requests']].map { |t, c| (t - ok.map { |x| x[c].to_f }.sum) / ax.map { |x| x[c].to_f }.sum }
    end
  end
  %w[closed_weight open_weight text_models].each { |sg| fac[['2026-11-02', sg]] = fac[['2026-10-26', sg]] } # Monday 2-Nov is the last archive day
  rows.each do |x|
    k = fac[[monday.(x['date']), x['segment']]]; next unless k && x['source'] =~ /Internet Archive/
    (F - %w[requests tool_calls]).each { |c| x[c] = (x[c] * k[0]).round }
    %w[requests tool_calls].each { |c| x[c] = (x[c] * k[1]).round }
    x['source'] = 'estimate: Internet Archive captures scaled to weekly totals'
  end
  fac.sort.each { |k, v| puts "  scale #{k.join(' ')}: tokens x#{v[0].round(2)}, requests x#{v[1].round(2)}" }
  bad = fac.values.flatten.reject { |v| v.between?(0.85, 2.0) }
  TU.qa(SRC, 'October scaling factors plausible', bad.empty?, "tokens #{fac.values.map(&:first).minmax.map { |v| v.round(2) }.join('-')}, requests #{fac.values.map(&:last).minmax.map { |v| v.round(2) }.join('-')}")
end
dropped = agg.keys.map(&:first).uniq.select { |d| d >= '2026-05-01' && !(off[d] && all[d] / off[d] >= MIN_COV) }.sort
TU.qa(SRC, 'duplicates', !TU.dupes?(rows, %w[date segment]))
days = rows.map { |r| r['date'] }.uniq.sort
TU.qa(SRC, 'coverage', days.any?, "#{days.first}..#{days.last}, #{days.size} days; dropped as partial (<#{(MIN_COV * 100).round}% of official tokens): #{dropped.select { |d| d >= '2026-05-14' }.join(', ')}")
TU.write_csv('or_daily_totals_sra', rows)
puts "or_daily_totals_sra: #{rows.size} rows (#{rows.map { |r| r['source'] }.uniq.join(', ')})"
