# OpenRouter per-model daily activity (rolling ~30-day window, every model in the catalog).
# Outputs:
#   clean/or_model_daily.csv      date x model variant: input/output/reasoning/cached tokens, requests, tool calls
#   clean/or_lab_daily.csv        date x author (lab) totals
#   clean/or_daily_totals.csv     date x open/closed/all totals (text models flag kept separately)
#   clean/or_model_catalog.csv    model metadata (author, open-weight flag, text output, reasoning support)
# Token definitions (same as the model's "Daily Input vs. Output" tab):
#   input = prompt tokens (includes cached), cached = native cached prompt tokens,
#   reasoning = native reasoning tokens, output_visible = completion - reasoning (floored at 0),
#   total = prompt + completion. Fields the source does not report are left blank, never inferred.
require_relative 'common'

SRC = 'openrouter'
CAT_URL = 'https://openrouter.ai/api/frontend/v1/catalog/models'
ACT_URL = 'https://openrouter.ai/api/frontend/v1/stats/model-activity?permaslug='

catalog_body = TU.get(CAT_URL)
TU.save_raw('openrouter/catalog_models.json', catalog_body)
cat = JSON.parse(catalog_body)['data']
cat = cat['models'] if cat.is_a?(Hash)
meta = {}
cat.each do |m|
  ps = m['permaslug'] || m['slug']
  next unless ps
  meta[ps] = { 'permaslug' => ps, 'slug' => m['slug'], 'author' => m['author'] || TU.author(ps), 'name' => m['name'],
               'open_weight' => m['hf_slug'].to_s.strip != '', 'hf_slug' => m['hf_slug'],
               'text_output' => m['has_text_output'] != false && Array(m['output_modalities']).include?('text') || m['has_text_output'] == true,
               'supports_reasoning' => m['supports_reasoning'], 'created_at' => m['created_at'], 'model_clean' => TU.model_clean(ps) }
end
# Also include models active yesterday that may have dropped out of the catalog
begin
  latest = TU.get_json('https://openrouter.ai/api/frontend/v1/public/stats/rankings/models')['data']
  latest.each { |r| meta[r['model_permaslug']] ||= { 'permaslug' => r['model_permaslug'], 'author' => TU.author(r['model_permaslug']), 'open_weight' => nil, 'model_clean' => TU.model_clean(r['model_permaslug']) } }
rescue => e
  TU.qa(SRC, 'latest-day list', false, e.message)
end
TU.write_csv('or_model_catalog', meta.values.sort_by { |m| m['permaslug'] })
puts "catalog: #{meta.size} models"

# Fetch activity with a small thread pool
queue = Queue.new
meta.keys.each { |k| queue << k }
results = {}
errors = []
lock = Mutex.new
threads = Array.new(6) do
  Thread.new do
    until queue.empty?
      ps = begin; queue.pop(true); rescue ThreadError; break; end
      begin
        body = TU.get(ACT_URL + URI.encode_www_form_component(ps).gsub('%2F', '/'), sleep_s: 0.1)
        a = JSON.parse(body).dig('data', 'analytics') || []
        lock.synchronize { results[ps] = a }
      rescue => e
        lock.synchronize { errors << "#{ps}: #{e.message[0, 80]}" }
      end
    end
  end
end
threads.each(&:join)
TU.save_raw('openrouter/model_activity_all.json', JSON.generate(results))
TU.qa(SRC, 'model-activity fetch errors', errors.size < meta.size * 0.02, "#{errors.size} errors / #{meta.size} models")

int = ->(v) { v.nil? ? nil : v.to_i }
rows = []
results.each do |ps, arr|
  arr.each do |r|
    d = r['date'].to_s[0, 10]
    next if d.empty? || Date.parse(d) >= TU::TODAY # drop today's partial day
    m = meta[ps] || {}
    prompt = int.(r['total_prompt_tokens']); comp = int.(r['total_completion_tokens']); reas = int.(r['total_native_tokens_reasoning'])
    rows << {
      'date' => d, 'permaslug' => r['model_permaslug'] || ps, 'variant' => r['variant'], 'model_clean' => m['model_clean'] || TU.model_clean(ps),
      'author' => m['author'] || TU.author(ps), 'open_weight' => m['open_weight'], 'text_output' => m['text_output'],
      'input_tokens' => prompt, 'cached_input_tokens' => int.(r['total_native_tokens_cached']),
      'completion_tokens' => comp, 'reasoning_tokens' => reas,
      'output_visible_tokens' => (comp && reas ? [comp - reas, 0].max : nil),
      'total_tokens' => (prompt && comp ? prompt + comp : nil),
      'requests' => int.(r['count']), 'tool_calls' => int.(r['total_tool_calls']), 'tool_call_errors' => int.(r['requests_with_tool_call_errors']),
      'media_prompts' => int.(r['num_media_prompt']), 'byok_prompt_tokens' => int.(r['total_byok_prompt_tokens']),
      'byok_completion_tokens' => int.(r['total_byok_completion_tokens'])
    }
  end
end
TU.qa(SRC, 'model daily duplicates', !TU.dupes?(rows, %w[date permaslug variant]))
dates = rows.map { |r| r['date'] }.uniq.sort
TU.qa(SRC, 'model daily coverage', dates.any?, "#{dates.first}..#{dates.last}, #{rows.size} rows")
all = TU.upsert_csv('or_model_daily', rows, %w[date permaslug variant])

# Aggregates are rebuilt from the full accumulated model-daily file
sumf = %w[input_tokens cached_input_tokens completion_tokens reasoning_tokens output_visible_tokens total_tokens requests tool_calls]
agg = lambda do |grp_rows, extra|
  h = extra.dup
  sumf.each { |f| h[f] = grp_rows.sum { |r| r[f].to_f }.round }
  h['models'] = grp_rows.map { |r| r['permaslug'] }.uniq.size
  h
end
lab = all.group_by { |r| [r['date'], r['author']] }.map { |(d, a), rs| agg.(rs, 'date' => d, 'author' => a, 'chinese' => TU.chinese?(a)) }
TU.write_csv('or_lab_daily', lab.sort_by { |r| [r['date'], -r['total_tokens']] })
tot = []
all.group_by { |r| r['date'] }.each do |d, rs|
  tot << agg.(rs, 'date' => d, 'segment' => 'all')
  tot << agg.(rs.select { |r| r['text_output'].to_s == 'true' }, 'date' => d, 'segment' => 'text_models')
  tot << agg.(rs.select { |r| r['open_weight'].to_s == 'true' }, 'date' => d, 'segment' => 'open_weight')
  tot << agg.(rs.select { |r| r['open_weight'].to_s == 'false' }, 'date' => d, 'segment' => 'closed_weight')
  tot << agg.(rs.select { |r| r['open_weight'].to_s == '' }, 'date' => d, 'segment' => 'unclassified')
end
TU.write_csv('or_daily_totals', tot.sort_by { |r| [r['date'], r['segment']] })
puts 'or_model_activity done'
