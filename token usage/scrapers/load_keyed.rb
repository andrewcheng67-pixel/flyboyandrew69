# Loads the OpenRouter keyed datasets (or_keyed.rb output) into Token-Tracker_Dec-2026.xlsx:
#   - Daily Total Token_Lab: Grand Total (CA) for rows after the Nov model -> official rankings-daily totals
#   - Weekly Token_Coding Agents: replace manual chart reads + append weeks with exact app tokens (billions)
#   - Data_OR_Daily_Official, Data_OR_ContextLen_Weekly, Data_OR_CodingApps_Weekly tabs
require_relative 'build_workbook'

osa('tell application "Microsoft Excel" to set calculation to calculation manual', 'cm')
official = TU.read_csv('or_rankings_daily_all_totals').map { |r| [r['date'], r['total_tokens'].to_f] }.to_h

# 1) Daily Total Token_Lab grand totals from row 321 (2026-11-04) onward
sh = 'Daily Total Token_Lab'
last = sheet_info(sh, 'A', 4, 600)
d0 = Date.new(2025, 12, 22)
rows = (321..last).map { |r| [official[(d0 + (r - 4)).iso8601]] }
write_block(sh, 321, 'CA', rows)
LOG << [sh, "CA321:CA#{last}", 'Grand Total replaced with the official OpenRouter rankings-daily total (API key). Matches the Nov model on 3-Nov within 0.2%; per-lab columns stay per-model sums, so Others absorbs the ~5% gap (as in earlier rows).']

# 2) Weekly Token_Coding Agents
sh = 'Weekly Token_Coding Agents'
hdr = header_map(sh, 3, 'E', 'AE') # C = coding share of total (Peter), D blank
norm = hdr.map { |h, c| [h.downcase.gsub(/[^a-z0-9]/, ''), c] }.to_h
apps = TU.read_csv('or_coding_apps_weekly').group_by { |r| r['week_start'] }
first_row = 58 # 2026-08-31 (was a manual chart read)
prev_last = sheet_info(sh, 'A', 4, 300)
weeks = apps.keys.select { |w| w >= '2026-08-31' && Date.parse(w) + 7 <= TU::TODAY }.sort
matrix = weeks.map do |w|
  row = [serial(w), nil] + [nil] * 29 # A, B, C, D, E..AE
  apps[w].each do |a|
    c = norm[a['app_name'].to_s.downcase.gsub(/[^a-z0-9]/, '')] || 'V'
    row[ci(c) - 1] = row[ci(c) - 1].to_f + a['total_tokens'].to_f / 1e9
  end
  row
end
fcols = formula_cols(sh, 57, 'B', 'BR')
write_block(sh, first_row, 'A', matrix.map { |r| r[0, 1] })
write_block(sh, first_row, 'E', matrix.map { |r| r[4..30] })
fill_down(sh, fcols, 57, first_row + weeks.size - 1)
copy_format(sh, 57, "A#{first_row}:BR#{first_row + weeks.size - 1}")
LOG << [sh, "A58:BR#{first_row + weeks.size - 1}", "Rows 58-63 (rounded manual chart reads) replaced with exact OpenRouter app-rankings tokens (API key) and weeks appended through #{weeks.last}. Per-agent values match the earlier chart data exactly on overlap. Apps without a column (top-100 by tokens) summed into Others (col V)."]
CHART_EXT << [sh, prev_last, first_row + weeks.size - 1] if first_row + weeks.size - 1 > prev_last
# ratio denominators (typed per week in the original model): OpenAI+Anthropic tokens and official weekly total, in billions
oa = Hash.new(0); TU.read_csv('or_weekly_author_tokens').each { |r| oa[r['week_start']] += r['value'].to_f if %w[openai anthropic].include?(r['series']) }
off = Hash.new(0); TU.read_csv('or_rankings_daily_all').each { |r| off[TU.week_start(Date.parse(r['date'])).iso8601] += r['total_tokens'].to_f }
late = weeks.each_with_index.select { |w, _| w >= '2026-10-12' } # rows 58-63 keep the original typed values
unless late.empty?
  r1 = first_row + late.first[1]
  write_block(sh, r1, 'BK', late.map { |w, _| [oa[w] / 1e9] })
  write_block(sh, r1, 'BO', late.map { |w, _| [off[w] / 1e9] })
end

# 3) Data tabs
tot_text = TU.read_csv('or_rankings_daily_text_totals').map { |r| [r['date'], r['total_tokens'].to_f] }.to_h
m = official.keys.sort.map { |d| [d, official[d], tot_text[d]] }
add_data_tab('Data_OR_Daily_Official', ['Date', 'Total tokens (all models)', 'Total tokens (text-output models)'], m,
             'OpenRouter official daily token totals since 2025-01-01 (rankings-daily dataset, API key; prompt+completion). Source: OpenRouter (openrouter.ai/rankings), as of 2026-12-03.')
ctx = TU.read_csv('or_context_bucket_weekly').select { |r| Date.parse(r['date']) + 7 <= TU::TODAY }
cols, mm = pivot(ctx, 'date', 'context_bucket', 'total_tokens')
order = %w[1K 10K 100K 1M 10M].select { |b| cols.include?(b) }
mm = mm.map { |r| [r[0]] + order.map { |b| r[cols.index(b) + 1] } }
add_data_tab('Data_OR_ContextLen_Weekly', ['Week starting'] + order.map { |b| "Tokens in requests up to #{b} context" }, mm,
             'OpenRouter weekly tokens by request context-length bucket (rankings-daily, context_bucket filter; bucket = upper bound, e.g. 1M = 100K-1M). Complete weeks only.')
ca = TU.read_csv('or_coding_apps_weekly')
top = ca.select { |r| r['week_start'] >= '2026-09-01' }.group_by { |r| r['app_name'] }.map { |n, rs| [n, rs.sum { |r| r['total_tokens'].to_f }] }.sort_by { |_, v| -v }.first(15).map(&:first)
wks = ca.map { |r| r['week_start'] }.uniq.sort
# one tokens + requests pair for every app column of the analysis tab (its formulas look the app up by name), then the other
# top apps, then the total over all ranked apps
nz = ->(x) { x.to_s.downcase.gsub(/[^a-z0-9]/, '') }
names = hdr.keys.reject { |h| h == 'Others' }.sort_by { |h| -ca.select { |r| nz.(r['app_name']) == nz.(h) && r['week_start'] >= '2026-09-01' }.sum { |r| r['total_tokens'].to_f } }
names += top.reject { |t| names.any? { |h| nz.(h) == nz.(t) } }
by = ca.group_by { |r| [r['week_start'], nz.(r['app_name'])] }
wkall = ca.group_by { |r| r['week_start'] }
mt = wks.map { |w| [w] + names.flat_map { |n| x = by[[w, nz.(n)]]; [x && x.sum { |r| r['total_tokens'].to_f } / 1e9, x && x.sum { |r| r['total_requests'].to_f } / 1e6] } + [wkall[w].sum { |r| r['total_tokens'].to_f } / 1e9, wkall[w].sum { |r| r['total_requests'].to_f } / 1e6] }
add_data_tab('Data_OR_CodingApps_Weekly', ['Week starting'] + names.flat_map { |n| ["#{n} tokens (B)", "#{n} requests (M)"] } + ['Total tokens, all ranked apps (B)', 'Total requests, all ranked apps (M)'], mt,
             'OpenRouter weekly tokens AND requests by coding app; the last two columns total every ranked app (app-rankings dataset, category=coding, API key). Requests were not available before the key.')

# (no Change Log rows here: build_workbook.rb writes one summary row a day)
osa(tell("set calculation to calculation automatic\ncalculate full\nsave wb"), 'save')
File.write(File.join(TU::RAW, 'build_log_keyed.json'), JSON.generate(log: LOG, charts: CHART_EXT))
puts "done: coding weeks #{weeks.first}..#{weeks.last}; log #{LOG.size}"
