# Hyperscaler cut of OpenRouter traffic (team request 9-Dec-2026: "cut OR by Bedrock"), from data already collected.
#   Who serves the tokens: OpenRouter provider pages (clean/or_provider_model_daily.csv, from Sep-2026).
#   Bring-your-own-key (BYOK) share: per-model daily activity (clean/or_model_daily.csv, from 3-Nov-2026).
# Outputs (complete Mon-Sun weeks only):
#   or_hyperscaler_weekly.csv : week, total tokens, tokens served by Amazon Bedrock / Claude Platform on AWS /
#                               Google Vertex / Azure, Bedrock split (Anthropic, OpenAI, Amazon, open-weight, other)
#   or_anthropic_serving_weekly.csv : week x provider: share of Anthropic-model tokens served by each provider
#   or_byok_weekly.csv : week x lab: share of prompt tokens sent with the customer's own provider key
# Note: OpenRouter does not say which cloud a BYOK key belongs to, so Bedrock-keyed traffic cannot be isolated.
require_relative 'common'

SRC = 'openrouter-hyperscalers'
pm = TU.read_csv('or_provider_model_daily')
if pm.empty?
  TU.qa(SRC, 'provider-model data present', false, 'clean/or_provider_model_daily.csv empty')
  exit 0
end
cat = TU.read_csv('or_model_catalog')
ow_ps = cat.map { |r| [r['permaslug'], r['open_weight']] }.to_h
ow_mc = cat.map { |r| [r['model_clean'], r['open_weight']] }.to_h
open_w = ->(m) { (ow_ps[m] || ow_mc[TU.model_clean(m)]) == 'true' }
wk = ->(d) { TU.week_start(Date.parse(d)).iso8601 }
complete = ->(rows) { days = rows.map { |r| r['date'] }.uniq.group_by { |d| wk.(d) }; days.select { |_, ds| ds.size == 7 }.keys.sort }

HYPER = { 'amazon-bedrock' => 'bedrock', 'claude-on-aws' => 'claude_on_aws', 'google-vertex' => 'vertex', 'azure' => 'azure' }.freeze
weeks = complete.(pm)
agg = Hash.new { |h, k| h[k] = Hash.new(0.0) }
an = Hash.new { |h, k| h[k] = Hash.new(0.0) }
pm.each do |r|
  w = wk.(r['date']); next unless weeks.include?(w)
  v = r['tokens'].to_f; slug = r['provider_slug']
  a = agg[w]; a['total'] += v
  if (k = HYPER[slug])
    a[k] += v
    if k == 'bedrock'
      if open_w.(r['model']) then a['bedrock_open_weight'] += v
      elsif r['author'] == 'anthropic' then a['bedrock_anthropic'] += v
      elsif r['author'] == 'openai' then a['bedrock_openai'] += v
      elsif r['author'] == 'amazon' then a['bedrock_amazon'] += v
      else a['bedrock_other'] += v end
    end
  end
  an[w][slug] += v if r['author'] == 'anthropic'
end
# Earlier history (9-Dec-2026): the senior associate's Codex scrape of the same provider pages
# (inputs/codex/openrouter_provider_chart_daily_totals_extended.csv, 9-Nov-2025..3-Nov-2026; matches ours exactly
# where they overlap). Used for complete weeks before our own provider collection starts. Provider totals only,
# so the Bedrock-by-model split is blank for those weeks.
CODEX_PROV = File.join(TU::ROOT, 'inputs', 'codex', 'openrouter_provider_chart_daily_totals_extended.csv')
if File.exist?(CODEX_PROV)
  cx = CSV.read(CODEX_PROV, headers: true).map(&:to_h)
  cweeks = cx.map { |r| r['date'] }.uniq.group_by { |d| wk.(d) }.select { |_, ds| ds.size == 7 }.keys.sort - weeks
  cweeks = cweeks.select { |w| w < weeks.first.to_s }
  # a provider counts only from the first complete week the Codex scrape covered it (earlier zeros are coverage gaps)
  first_seen = cx.group_by { |r| r['provider_slug'] }.transform_values { |rs| rs.map { |r| r['date'] }.min }
  covered = ->(slug, w) { (d = first_seen[slug]) && Date.parse(w) >= Date.parse(d) }
  cx.each do |r|
    w = wk.(r['date']); next unless cweeks.include?(w)
    v = r['tokens_processed'].to_f
    agg[w]['total'] += v
    (k = HYPER[r['provider_slug']]) && agg[w][k] += v
  end
  uncovered = cweeks.flat_map { |w| HYPER.reject { |slug, _| covered.(slug, w) }.values.map { |k| [w, k] } }
  src = weeks.map { |w| [w, 'our provider pages'] }.to_h.merge(cweeks.map { |w| [w, 'senior associate Codex scrape'] }.to_h)
  weeks_all = (cweeks + weeks).sort
else
  src = weeks.map { |w| [w, 'our provider pages'] }.to_h
  weeks_all = weeks
  uncovered = []
end
# Denominator: OpenRouter's official daily total (complete, independent of how many provider pages were scraped)
off = TU.read_csv('or_rankings_daily_all_totals').map { |r| [r['date'], r['total_tokens'].to_f] }.to_h
offw = Hash.new(0.0); off.each { |d, v| offw[wk.(d)] += v }
fields = %w[total bedrock claude_on_aws vertex azure bedrock_anthropic bedrock_openai bedrock_amazon bedrock_open_weight bedrock_other]
rows = weeks_all.map do |w|
  split = weeks.include?(w)
  { 'week_start' => w, 'official_total' => offw[w].round }
    .merge(fields.map { |f| [f, (f.start_with?('bedrock_') && !split) || uncovered.include?([w, f]) ? nil : agg[w][f].round] }.to_h)
    .merge('source' => src[w])
end
TU.write_csv('or_hyperscaler_weekly', rows)
TU.qa(SRC, 'Bedrock history (Codex + ours) contiguous', (weeks_all.each_cons(2).all? { |a, b| (Date.parse(b) - Date.parse(a)).to_i == 7 }),
      "#{weeks_all.first}..#{weeks_all.last}, #{weeks_all.size} weeks")

serve = []
weeks.each do |w|
  t = an[w].values.sum; next if t <= 0
  groups = { 'Anthropic (own API)' => %w[anthropic], 'Claude Platform on AWS' => %w[claude-on-aws], 'Amazon Bedrock' => %w[amazon-bedrock],
             'Google Vertex' => %w[google-vertex], 'Azure' => %w[azure] }
  known = groups.values.flatten
  groups.each { |name, slugs| serve << { 'week_start' => w, 'provider' => name, 'share' => (slugs.sum { |s| an[w][s] } / t).round(4) } }
  serve << { 'week_start' => w, 'provider' => 'Other', 'share' => (an[w].reject { |s, _| known.include?(s) }.values.sum / t).round(4) }
end
TU.write_csv('or_anthropic_serving_weekly', serve)

md = TU.read_csv('or_model_daily')
bw = complete.(md)
b = Hash.new { |h, k| h[k] = Hash.new(0.0) }
md.each do |r|
  w = wk.(r['date']); next unless bw.include?(w)
  lab = %w[anthropic openai google].include?(r['author']) ? r['author'] : 'other'
  [lab, 'all'].each { |k| b[[w, k]]['in'] += r['input_tokens'].to_f; b[[w, k]]['byok'] += r['byok_prompt_tokens'].to_f }
end
byok = b.keys.sort.map { |(w, k)| x = b[[w, k]]; { 'week_start' => w, 'lab' => k, 'byok_share' => x['in'] > 0 ? (x['byok'] / x['in']).round(4) : nil } }
TU.write_csv('or_byok_weekly', byok)

l = rows.last
TU.qa(SRC, 'hyperscaler weekly built', rows.size >= 4, "#{rows.size} weeks #{weeks_all.first}..#{weeks_all.last}; Bedrock #{(l['bedrock'].to_f / l['official_total'].to_f * 100).round(2)}% of official tokens in the latest week")
puts "or_hyperscalers: #{rows.size} weeks, Anthropic serving #{serve.size} rows, BYOK #{byok.size} rows"
