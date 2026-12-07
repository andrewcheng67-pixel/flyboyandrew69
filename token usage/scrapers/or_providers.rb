# OpenRouter tokens by hosting provider (feeds the "Daily Token_Routing" tab).
# Each /provider/<slug> page embeds ~90 days of daily tokens by model ("chartData": top models + Others).
# Direct = provider is the model author's own first-party endpoint; Indirect = third-party host
# (e.g. DeepInfra serving DeepSeek, Bedrock serving Claude).
require_relative 'common'

SRC = 'openrouter-providers'
# provider slug -> model author(s) it is first-party for
FIRST_PARTY = {
  'openai' => %w[openai], 'azure' => [], 'anthropic' => %w[anthropic], 'google-ai-studio' => %w[google], 'google-vertex' => %w[google],
  'deepseek' => %w[deepseek], 'mistral' => %w[mistralai], 'xai' => %w[x-ai], 'minimax' => %w[minimax], 'moonshotai' => %w[moonshotai],
  'z-ai' => %w[z-ai], 'zai' => %w[z-ai], 'alibaba' => %w[qwen alibaba], 'stepfun' => %w[stepfun], 'xiaomi' => %w[xiaomi],
  'tencent' => %w[tencent], 'cohere' => %w[cohere], 'perplexity' => %w[perplexity], 'inception' => %w[inception],
  'meta' => %w[meta meta-llama], 'nvidia' => %w[nvidia], 'amazon-nova' => %w[amazon], 'baidu' => %w[baidu],
  'bytedance' => %w[bytedance bytedance-seed], 'seed' => %w[bytedance-seed], 'inceptron' => [], 'poolside' => %w[poolside],
  'morph' => %w[morph], 'relace' => %w[relace], 'liquid' => %w[liquid], 'arcee-ai' => %w[arcee-ai], 'ai21' => %w[ai21],
  'meituan' => %w[meituan], 'kwaipilot' => %w[kwaipilot], 'inclusionai' => %w[inclusionai], 'writer' => %w[writer],
  'reka' => %w[rekaai], 'voyage' => %w[voyageai], 'black-forest-labs' => %w[black-forest-labs], 'typesafe' => %w[typesafe]
}.freeze

list = TU.get_json('https://openrouter.ai/api/frontend/v1/public/catalog/all-providers')['data']
TU.save_raw('openrouter/all_providers.json', JSON.generate(list))
rows = []
errs = []
list.each do |p|
  slug = p['slug']
  begin
    html = TU.get("https://openrouter.ai/provider/#{slug}", sleep_s: 0.3)
    txt = html.gsub('\\"', '"')
    i = txt.index('"chartData":[')
    next unless i
    # walk brackets to extract the JSON array
    j = i + '"chartData":'.size
    depth = 0
    k = j
    txt[j..-1].each_char.with_index do |ch, n|
      depth += 1 if ch == '['
      depth -= 1 if ch == ']'
      if depth.zero?
        k = j + n
        break
      end
    end
    arr = JSON.parse(txt[j..k])
    TU.save_raw("openrouter/providers/#{slug}.json", JSON.generate(arr))
    fp = FIRST_PARTY[slug] || []
    arr.each do |pt|
      d = pt['x'][0, 10]
      next if Date.parse(d) >= TU::TODAY
      pt['ys'].each do |model, v|
        a = model == 'Others' ? nil : TU.author(model)
        rows << { 'date' => d, 'provider' => p['displayName'] || p['name'], 'provider_slug' => slug, 'model' => model, 'author' => a,
                  'tokens' => v.to_i, 'route' => a.nil? ? 'unknown' : (fp.include?(a) ? 'direct' : 'indirect') }
      end
    end
  rescue => e
    errs << "#{slug}: #{e.message[0, 60]}"
  end
end
TU.qa(SRC, 'provider pages parsed', errs.size < list.size * 0.1, "#{list.size - errs.size}/#{list.size} ok; #{errs.first(3).join('; ')}")
TU.qa(SRC, 'duplicates', !TU.dupes?(rows, %w[date provider_slug model]))
TU.upsert_csv('or_provider_model_daily', rows, %w[date provider_slug model])

# Daily provider totals; 'Others' rows split direct/indirect by the provider's known-model mix that day
all = TU.read_csv('or_provider_model_daily')
out = []
all.group_by { |r| [r['date'], r['provider_slug']] }.each do |(d, slug), rs|
  known = rs.reject { |r| r['route'] == 'unknown' }
  kt = known.sum { |r| r['tokens'].to_f }
  ind_share = kt.zero? ? 0 : known.select { |r| r['route'] == 'indirect' }.sum { |r| r['tokens'].to_f } / kt
  tot = rs.sum { |r| r['tokens'].to_f }
  out << { 'date' => d, 'provider_slug' => slug, 'provider' => rs.first['provider'], 'total_tokens' => tot.round,
           'indirect_tokens_est' => (tot * ind_share).round, 'direct_tokens_est' => (tot * (1 - ind_share)).round }
end
TU.write_csv('or_provider_daily', out.sort_by { |r| [r['date'], -r['total_tokens']] })
puts 'or_providers done'
