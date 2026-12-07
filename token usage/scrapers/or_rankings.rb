# OpenRouter public rankings feeds -> raw archive + clean weekly/snapshot CSVs.
# Covers: weekly top models, author (lab) share, open vs closed, routers, context length,
# text request share by lab, coding apps, task/use-case share (30-day snapshot), language charts.
require_relative 'common'

BASE = 'https://openrouter.ai/api/frontend/v1/public/stats/rankings'
OLD  = 'https://openrouter.ai/api/frontend/v1/rankings'
SRC  = 'openrouter'

def fetch(name, url)
  body = TU.get(url)
  TU.save_raw("openrouter/rankings_#{name}.json", body)
  JSON.parse(body)['data']
rescue => e
  TU.qa(SRC, "fetch #{name}", false, e.message)
  nil
end

# Week rows are labelled by week start (Monday). A week is complete once 7 days have passed.
def complete_week?(x)
  Date.parse(x) + 7 <= TU::TODAY
end

def weekly_long(series, metric)
  # the oldest point of a rolling window is a partial week -> drop it
  series.drop(1).flat_map do |pt|
    wk = pt['x'][0, 10]
    pt['ys'].map do |k, v|
      { 'week_start' => wk, 'series' => k, 'metric' => metric, 'value' => v,
        'complete_week' => complete_week?(wk) }
    end
  end
end

def check_weekly(name, rows)
  TU.qa(SRC, "#{name} duplicates", !TU.dupes?(rows, %w[week_start series metric]))
  wks = rows.map { |r| r['week_start'] }.uniq.sort
  TU.qa(SRC, "#{name} coverage", wks.any?, "#{wks.first}..#{wks.last} (#{wks.size} weeks)")
end

# 1) Weekly top models (top 9 + Others; sum = weekly total tokens on OpenRouter)
if (d = fetch('model-rankings-chart', "#{BASE}/model-rankings-chart"))
  rows = weekly_long(d['data'], 'tokens')
  rows.each { |r| r['model_clean'] = r['series'] == 'Others' ? 'Others' : TU.model_clean(r['series']); r['author'] = r['series'] == 'Others' ? 'Others' : TU.author(r['series']) }
  check_weekly('weekly top models', rows)
  TU.replace_periods_csv('or_weekly_top_models', rows, 'week_start', %w[week_start series metric])
  totals = rows.group_by { |r| r['week_start'] }.map { |wk, rs| { 'week_start' => wk, 'total_tokens' => rs.sum { |r| r['value'].to_f }, 'complete_week' => rs.first['complete_week'] } }
  TU.upsert_csv('or_weekly_total_tokens', totals, %w[week_start])
end

# 2) Weekly tokens by author (lab) - top authors + Others
if (d = fetch('author-market-share', "#{BASE}/author-market-share"))
  rows = weekly_long(d['data'], 'tokens')
  check_weekly('weekly author share', rows)
  TU.replace_periods_csv('or_weekly_author_tokens', rows, 'week_start', %w[week_start series metric])
end

# 3) Weekly open vs closed weight tokens
if (d = fetch('open-closed', "#{BASE}/open-closed"))
  rows = weekly_long(d, 'tokens')
  check_weekly('weekly open/closed', rows)
  TU.replace_periods_csv('or_weekly_open_closed', rows, 'week_start', %w[week_start series metric])
end

# 4) Routers (e.g. Auto router) weekly
if (d = fetch('routers', "#{BASE}/routers"))
  rows = weekly_long(d['weekly'], 'tokens')
  TU.replace_periods_csv('or_weekly_routers', rows, 'week_start', %w[week_start series metric])
end

# 5) Context length: weekly requests by context bucket and by model
if (d = fetch('context-length', "#{BASE}/context-length"))
  rows = weekly_long(d, 'requests')
  TU.replace_periods_csv('or_weekly_context_length_models', rows, 'week_start', %w[week_start series metric])
end

# 6) Text request market share by author (old route; marketShareData = absolute requests)
if (d = fetch('modality-chart-text', "#{OLD}/modality-chart?routeSegment=text"))
  rows = weekly_long(d['marketShareData'], 'text_requests')
  check_weekly('weekly text requests by lab', rows)
  TU.replace_periods_csv('or_weekly_text_requests_author', rows, 'week_start', %w[week_start series metric])
end

# 7) Language charts (programming / natural language) weekly by model
%w[programming-language natural-language].each do |n|
  next unless (d = fetch(n, "#{BASE}/#{n}"))
  TU.replace_periods_csv("or_#{n.tr('-', '_')}", weekly_long(d, 'tokens'), 'week_start', %w[week_start series metric])
end

# 8) Top apps (day/week/month snapshot) - archived each run to build history
if (d = fetch('apps', "#{BASE}/apps"))
  rows = %w[day week month].flat_map do |win|
    (d[win] || []).map { |a| { 'snapshot_date' => TU::TODAY.iso8601, 'window' => win, 'rank' => a['rank'], 'app_id' => a['app_id'],
                               'app_name' => (a['app'] || {})['title'], 'app_slug' => (a['app'] || {})['slug'], 'categories' => Array((a['app'] || {})['categories']).join('|'), 'total_tokens' => a['total_tokens'], 'total_requests' => a['total_requests'] } }
  end
  TU.upsert_csv('or_top_apps_snapshots', rows, %w[snapshot_date window app_id])
end

# 9) Task / use-case share (rolling 30-day window) - one snapshot per run
if (d = fetch('task-spend', "#{OLD}/task-spend"))
  rows = []
  %w[tokens spend].each do |metric|
    blk = d[metric]
    # NB: the API names the share field "spendShare" in both blocks; in the tokens block it is the token share.
    (blk['macroCategories'] || []).each do |m|
      rows << { 'snapshot_date' => TU::TODAY.iso8601, 'metric' => metric, 'level' => 'macro', 'category' => m['label'] || m['key'],
                'task' => nil, 'share' => m['spendShare'] || m['share'], 'window_days' => blk['windowDays'] }
    end
    (blk['tasks'] || []).each do |t|
      rows << { 'snapshot_date' => TU::TODAY.iso8601, 'metric' => metric, 'level' => 'task', 'category' => t['macroCategory'],
                'task' => t['tag'], 'share' => t['spendShareOfTotal'] || t['share'], 'window_days' => blk['windowDays'] }
      (t['models'] || []).each_with_index do |m, i|
        (@task_models ||= []) << { 'snapshot_date' => TU::TODAY.iso8601, 'metric' => metric, 'task' => t['tag'], 'rank' => i + 1,
                                   'model' => m['model'], 'share_within_task' => m['share'], 'delta_pp' => m['deltaPp'] }
      end
    end
  end
  TU.upsert_csv('or_task_top_models_snapshots', @task_models || [], %w[snapshot_date metric task rank])
  macro = rows.select { |r| r['level'] == 'macro' && r['metric'] == 'tokens' }.sum { |r| r['share'].to_f }
  TU.qa(SRC, 'task-spend macro token shares sum', (macro - 1).abs < 0.02 || (macro - 100).abs < 2, format('%.4f', macro))
  TU.upsert_csv('or_task_share_snapshots', rows, %w[snapshot_date metric level category task])
end

# 10) Latest-day activity for every active model (one day; archived daily = daily history)
if (d = fetch('models-latest-day', "#{BASE}/models"))
  TU.qa(SRC, 'latest-day model activity rows', d.size > 100, "#{d.size} models, date #{d.first && d.first['date']}")
end

puts 'or_rankings done'
