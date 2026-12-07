# Coding-agent adoption signals:
#   Amplifying (amplifying.ai/coding-agents/trends): daily + weekly PRs attributed to each coding agent on GitHub
#   npm registry (api.npmjs.org): daily downloads of each agent's CLI package -> weekly (Mon-Sun)
#   Hugging Face huggingface/agent-usage: daily/monthly share of requests & users by agent (datasets-server API)
require_relative 'common'

SRC = 'coding-agents'

# ---------- Amplifying ----------
def grab_array(txt, key)
  i = txt.index("\"#{key}\":[") or return nil
  j = txt.index('[', i)
  depth = 0
  txt[j..-1].each_char.with_index do |c, n|
    depth += 1 if c == '['
    depth -= 1 if c == ']'
    return JSON.parse(txt[j..j + n]) if depth.zero?
  end
  nil
end

# Periods are "MM-DD" without a year; walk forward from a known start year, rolling the year when the month wraps.
def date_periods(arr, start_year)
  y = start_year
  prev_m = nil
  arr.map do |r|
    m, d = r['period'].split('-').map(&:to_i)
    y += 1 if prev_m && m < prev_m
    prev_m = m
    [Date.new(y, m, d), r]
  end
end

begin
  html = TU.get('https://amplifying.ai/coding-agents/trends')
  TU.save_raw('amplifying/trends.html', html)
  txt = html.gsub('\\"', '"')
  series = grab_array(txt, 'series') || []
  labels = series.map { |s| [s['key'], s['label']] }.to_h
  { 'daily' => [2026, 'amplifying_pr_daily', 'date'], 'weekly' => [2025, 'amplifying_pr_weekly', 'week_ending'] }.each do |key, (yr, name, dcol)|
    arr = grab_array(txt, key)
    next TU.qa(SRC, "amplifying #{key}", false, 'array not found') unless arr
    rows = []
    date_periods(arr, yr).each do |d, r|
      next if d >= TU::TODAY
      r.each do |agent, v|
        next if agent == 'period'
        rows << { dcol => d.iso8601, 'agent' => labels[agent] || agent, 'prs' => v, 'value_status' => v.nil? ? 'source_null' : 'reported' }
      end
    end
    # drop a trailing period where the largest agent (Claude Code) is not yet reported
    last = rows.map { |r| r[dcol] }.max
    rows.reject! { |r| r[dcol] == last } if rows.any? { |r| r[dcol] == last && r['agent'] == 'Claude Code' && r['prs'].nil? }
    TU.qa(SRC, "amplifying #{key} duplicates", !TU.dupes?(rows, [dcol, 'agent']))
    TU.upsert_csv(name, rows, [dcol, 'agent'])
    ds = rows.map { |r| r[dcol] }.sort
    TU.qa(SRC, "amplifying #{key} coverage", ds.any?, "#{ds.first}..#{ds.last}")
  end
rescue => e
  TU.qa(SRC, 'amplifying fetch', false, e.message)
end

# ---------- Amplifying: every agent's page (weekly agent-marked PRs + commits, ~40 agents) ----------
# Trends chart covers only 6 agents; each /coding-agents/<slug> page carries the full weekly series for that agent.
# Periods are "YY-MM-DD" (week ending Sunday). Bot/workflow output is exact; declared-attribution output is an estimate.
begin
  idx = TU.get('https://amplifying.ai/coding-agents')
  TU.save_raw('amplifying/index.html', idx)
  skip = %w[trends languages frameworks industries map public-companies autonomy npm compare methodology]
  slugs = idx.scan(%r{href="/coding-agents/([a-z0-9\-]+)(?:#[^"]*)?"}).flatten.uniq - skip
  rows = []
  bad = []
  slugs.each do |slug|
    begin
      page = TU.get("https://amplifying.ai/coding-agents/#{slug}", sleep_s: 0.5)
      txt = page.gsub('\\"', '"')
      name = txt[/<title>([^<|]+?)(?:\s*[|–-][^<]*)?<\/title>/, 1].to_s.strip
      name = name.sub(/\s*Coding Agent Profile.*\z/, '')
      name = slug if name.empty?
      arr = grab_array(txt, 'rows')
      next bad << slug unless arr && arr.first && arr.first.key?('prs')
      TU.save_raw("amplifying/agents/#{slug}.json", JSON.generate(arr))
      arr.each do |r|
        d = Date.strptime(r['period'], '%y-%m-%d') rescue next
        next unless d.sunday? # ZCode has extra Monday-labelled duplicates of some weeks (Jun-Jul 2026); keep the Sunday series used by all agents
        next if d >= TU::TODAY
        rows << { 'week_ending' => d.iso8601, 'agent_slug' => slug, 'agent' => name, 'prs' => r['prs'], 'commits' => r['commits'],
                  'commits_early_estimate' => r['commitsEarly'], 'value_status' => r['prs'].nil? ? 'source_null' : 'reported' }
      end
    rescue ArgumentError
      bad << slug
    end
  end
  TU.qa(SRC, 'amplifying agent pages', rows.any?, "#{rows.map { |r| r['agent_slug'] }.uniq.size} agents with weekly PR series; #{bad.size} pages without one (#{bad.first(5).join(', ')})")
  TU.qa(SRC, 'amplifying agent weekly duplicates', !TU.dupes?(rows, %w[week_ending agent_slug]))
  TU.upsert_csv('amplifying_agent_prs_weekly', rows, %w[week_ending agent_slug])
  # cross-check: Claude Code weekly PRs must equal the trends-chart series
  tr = TU.read_csv('amplifying_pr_weekly').select { |r| r['agent'] == 'Claude Code' }.map { |r| [r['week_ending'], r['prs']] }.to_h
  cc = rows.select { |r| r['agent_slug'] == 'claude-code' }
  mism = cc.count { |r| tr[r['week_ending']] && tr[r['week_ending']].to_s != r['prs'].to_s }
  TU.qa(SRC, 'agent pages vs trends chart (Claude Code)', mism.zero?, "#{mism} mismatched weeks of #{cc.size}")
rescue => e
  TU.qa(SRC, 'amplifying agent pages', false, e.message[0, 120])
end

# ---------- npm downloads ----------
NPM = {
  'Claude Code' => ['@anthropic-ai/claude-code'], 'OpenAI Codex' => ['@openai/codex'], 'GitHub Copilot' => ['@github/copilot'],
  'Gemini CLI / Antigravity CLI' => ['@google/gemini-cli'], 'Qwen Code' => ['@qwen-code/qwen-code'], 'Codebuff' => ['codebuff'],
  'Crush' => ['@charmland/crush'], 'Pi' => ['@earendil-works/pi-coding-agent', '@mariozechner/pi-coding-agent'],
  'Amp' => ['@sourcegraph/amp', '@ampcode/cli'], 'Cline' => ['cline'], 'Kilo Code' => ['@kilocode/cli'],
  'opencode' => ['opencode-ai', '@opencode/cli'], 'DeepSeek dsh' => ['@deepseek-ai/dsh']
}.freeze
npm_rows = []
held = TU.read_csv('npm_daily').group_by { |r| r['package'] }.map { |p, rs| [p, rs.map { |r| r['date'] }.max] }.to_h
NPM.each do |agent, pkgs|
  pkgs.each do |pkg|
    # incremental: refetch from 7 days before the last date already held; first run starts 2025-02-03 (Monday)
    s = held[pkg] ? Date.parse(held[pkg]) - 7 : Date.new(2025, 2, 3)
    while s < TU::TODAY
      e = [s + 364, TU::TODAY - 1].min # API allows up to 18 months per call
      begin
        j = TU.get_json("https://api.npmjs.org/downloads/range/#{s.iso8601}:#{e.iso8601}/#{pkg}", sleep_s: 2.0, tries: 6)
        (j['downloads'] || []).each { |r| npm_rows << { 'date' => r['day'], 'agent' => agent, 'package' => pkg, 'downloads' => r['downloads'] } }
      rescue ArgumentError
        # 404 = package did not exist in this window
      end
      s = e + 1
    end
  end
end
TU.upsert_csv('npm_daily', npm_rows, %w[date package])
weekly = Hash.new(0)
TU.read_csv('npm_daily').each do |r|
  ws = TU.week_start(Date.parse(r['date']))
  weekly[[ws.iso8601, r['agent']]] += r['downloads'].to_i if ws + 6 < TU::TODAY
end
TU.write_csv('npm_weekly', weekly.map { |(w, a), v| { 'week_start' => w, 'agent' => a, 'downloads' => v } }.sort_by { |r| [r['week_start'], r['agent']] })
TU.qa(SRC, 'npm weekly', weekly.any?, "#{weekly.keys.map(&:first).min}..#{weekly.keys.map(&:first).max}, #{NPM.size} agents")

# ---------- Hugging Face agent-usage ----------
%w[daily monthly].each do |cfg|
  rows = []
  off = 0
  loop do
    j = TU.get_json("https://datasets-server.huggingface.co/rows?dataset=huggingface/agent-usage&config=#{cfg}&split=train&offset=#{off}&length=100", sleep_s: 0.2)
    j['rows'].each { |r| rows << r['row'] }
    off += 100
    break if off >= j['num_rows_total'].to_i || j['rows'].empty?
  end
  TU.save_raw("huggingface/agent_usage_#{cfg}.json", JSON.generate(rows))
  TU.write_csv("hf_agent_usage_#{cfg}", rows)
  ds = rows.map { |r| r['day'] || r['month'] || r.values.first }.compact.sort
  TU.qa(SRC, "huggingface #{cfg}", rows.any?, "#{rows.size} rows #{ds.first}..#{ds.last}")
end
puts 'coding_agents done'
