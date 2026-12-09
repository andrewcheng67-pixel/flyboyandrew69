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
fields = %w[total bedrock claude_on_aws vertex azure bedrock_anthropic bedrock_openai bedrock_amazon bedrock_open_weight bedrock_other]
rows = weeks.map { |w| { 'week_start' => w }.merge(fields.map { |f| [f, agg[w][f].round] }.to_h) }
TU.write_csv('or_hyperscaler_weekly', rows)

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
TU.qa(SRC, 'hyperscaler weekly built', rows.size >= 4, "#{rows.size} weeks #{weeks.first}..#{weeks.last}; Bedrock #{(l['bedrock'].to_f / l['total'] * 100).round(2)}% of tokens in the latest week")
puts "or_hyperscalers: #{rows.size} weeks, Anthropic serving #{serve.size} rows, BYOK #{byok.size} rows"
