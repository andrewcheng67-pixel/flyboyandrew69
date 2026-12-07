# Loads Similarweb web-traffic data (clean/similarweb_*.csv, from scrapers/similarweb.rb) into Token-Tracker_Dec-2026.xlsx:
#  1) OpenAI and Anthropic tabs (the senior associate's layout): appends new months of worldwide ENGAGED visits,
#     duration, pages/visit and page views for openai.com + chatgpt.com and claude.ai; copies the formula columns
#     down; adds a quarterly row once a quarter is complete; widens the Anthropic SUMIFS ranges.
#  2) Data_Similarweb tab: total visits for every tracked domain (worldwide + US, monthly) and daily visits.
# Charts on these tabs are extended by extend_charts.rb (reads raw/<date>/build_log_similarweb.json).
require_relative 'build_workbook'

osa(<<~AS, 'open')
  tell application "Microsoft Excel"
    set display alerts to false
    try
      set wb to workbook "#{WB}"
    on error
      open (POSIX file "#{OUT_XLSX}")
    end try
    set calculation to calculation manual
  end tell
AS

m = TU.read_csv('similarweb_monthly')
abort 'no clean/similarweb_monthly.csv - run scrapers/similarweb.rb first' if m.empty?
ww = m.select { |r| r['country'] == 'Worldwide' }.map { |r| [[r['date'], r['domain']], r] }.to_h
frac = ->(sec) { sec.to_f / 86_400 } # Excel time value for the duration columns
eng = ->(d, dom) { (x = ww[[d, dom]]) && x['engaged_visits'].to_s != '' ? [x['engaged_visits'].to_f, frac.(x['engaged_avg_visit_sec']), x['engaged_pages_per_visit'].to_f, x['engaged_page_views'].to_f] : nil }
qlabel = ->(d, style) { q = (d.month - 1) / 3 + 1; style == :short ? "Q#{q}'#{d.strftime('%y')}" : "Q#{q} #{d.year}" }
complete_q = ->(d) { d.month % 3 == 0 } # month d is the last month of its quarter

# ---------- OpenAI tab: B:H openai.com, K:Q chatgpt.com, S:T totals; quarterly X:AA ----------
sh = 'OpenAI'
last = sheet_info(sh, 'C', 3, 400)
last_d = last_date_in(sh, 'C', last)
months = ww.keys.map(&:first).uniq.sort.map { |d| Date.parse(d) }.select { |d| d > last_d && eng.(d.iso8601, 'openai.com') && eng.(d.iso8601, 'chatgpt.com') }
unless months.empty?
  n = months.size
  write_block(sh, last + 1, 'B', months.map { |d| ['OpenAI.com', serial(d)] + eng.(d.iso8601, 'openai.com') })
  write_block(sh, last + 1, 'K', months.map { |d| ['chatgpt.com', serial(d)] + eng.(d.iso8601, 'chatgpt.com') })
  copy_format(sh, last, "A#{last + 1}:AB#{last + n}")
  fill_down(sh, %w[H Q S T], last, last + n)
  CHART_EXT << [sh, last, last + n]
  # quarterly block: one row per newly completed quarter (Y = sum of the quarter's three S cells)
  qlast = sheet_info(sh, 'Y', 3, 60)
  qrows = months.each_with_index.select { |d, _| complete_q.(d) }.map { |d, i| r = last + 1 + i; [qlabel.(d, :short), "=SUM(S#{r - 2}:S#{r})"] }
  qrows.each_with_index do |(lab, f), i|
    r = qlast + 1 + i
    write_block(sh, r, 'X', [[lab]])
    set_formula(sh, "Y#{r}", f)
    set_formula(sh, "Z#{r}", "=+Y#{r}/Y#{r - 1}-1")
    set_formula(sh, "AA#{r}", "=+Y#{r}/1000000")
  end
  CHART_EXT << [sh, qlast, qlast + qrows.size] unless qrows.empty?
  LOG << [sh, "B#{last + 1}:T#{last + n}", "Appended #{months.first.strftime('%b-%y')}..#{months.last.strftime('%b-%y')} Similarweb worldwide ENGAGED visits (visits x (1 - bounce); duration and pages per engaged visit) for openai.com and chatgpt.com - same definition as the earlier rows (overlap months match exactly). #{qrows.empty? ? 'No complete new quarter yet.' : "Added quarter rows #{qrows.map(&:first).join(', ')}."} Source: inputs/similarweb exports (scrapers/similarweb.rb)."]
end

# ---------- Anthropic tab: C:H claude.ai; quarterly J:N (SUMIFS over C:D) ----------
sh = 'Anthropic'
last = sheet_info(sh, 'C', 3, 400)
last_d = last_date_in(sh, 'C', last)
months = ww.keys.map(&:first).uniq.sort.map { |d| Date.parse(d) }.select { |d| d > last_d && eng.(d.iso8601, 'claude.ai') }
unless months.empty?
  n = months.size
  write_block(sh, last + 1, 'C', months.map { |d| [serial(d)] + eng.(d.iso8601, 'claude.ai') })
  copy_format(sh, last, "C#{last + 1}:H#{last + n}")
  fill_down(sh, %w[H], last, last + n)
  qlast = sheet_info(sh, 'J', 4, 60)
  extend_refs(sh, "K4:K#{qlast}", last, last + n) # SUMIFS($D$3:$D$<last>, ...) -> new last row
  newq = months.select { |d| complete_q.(d) }
  unless newq.empty?
    fill_down(sh, %w[J K L M N], qlast, qlast + newq.size)
    extend_refs(sh, "K4:K#{qlast + newq.size}", last, last + n)
    CHART_EXT << [sh, qlast, qlast + newq.size]
  end
  LOG << [sh, "C#{last + 1}:H#{last + n}", "Appended #{months.first.strftime('%b-%y')}..#{months.last.strftime('%b-%y')} Similarweb worldwide ENGAGED visits for claude.ai (same definition as earlier rows). Quarterly SUMIFS ranges extended to row #{last + n}. #{newq.empty? ? 'No complete new quarter yet (quarter table shows complete quarters only).' : "Added quarter rows for #{newq.map { |d| qlabel.(d, :long) }.join(', ')}."}"]
end

# ---------- Data_Similarweb: total visits, all domains ----------
order = %w[chatgpt.com gemini.google.com claude.ai chat.deepseek.com grok.com perplexity.ai meta.ai openai.com anthropic.com openrouter.ai platform.openai.com console.anthropic.com]
block = lambda do |country, field, scale|
  rows = m.select { |r| r['country'] == country }
  doms = order & rows.map { |r| r['domain'] }.uniq
  by = rows.map { |r| [[r['date'], r['domain']], r] }.to_h
  dates = rows.map { |r| r['date'] }.uniq.sort
  [doms, dates.map { |d| [serial(d)] + doms.map { |dm| (x = by[[d, dm]]) && x[field].to_s != '' ? (x[field].to_f / scale).round(3) : nil } }]
end
name = 'Data_Similarweb'
d1, ww_v = block.('Worldwide', 'visits', 1e6)
add_data_tab(name, ['Month'] + d1, ww_v,
             "Similarweb monthly TOTAL visits (millions), worldwide, desktop + mobile web. Source: Similarweb Pro Traffic & engagement exports in inputs/similarweb/ (refresh by re-exporting; see REFRESH.md). " \
             'Note: the OpenAI / Anthropic tabs use ENGAGED visits (multi-page visits), which are lower. console.anthropic.com is small because Anthropic moved its console to another domain - do not read it as falling usage.')
r = 3 + ww_v.size + 3
d2, us_v = block.('United States', 'visits', 1e6)
write_block(name, r, 'A', [['United States - monthly total visits (millions)']])
write_block(name, r + 1, 'A', [['Month'] + d2] + us_v)
r += us_v.size + 4
d3, ww_u = block.('Worldwide', 'unique_visitors', 1e6)
write_block(name, r, 'A', [['Worldwide - monthly unique visitors (millions, deduplicated within each domain)']])
write_block(name, r + 1, 'A', [['Month'] + d3] + ww_u)
r += ww_u.size + 4
dd = TU.read_csv('similarweb_daily')
unless dd.empty?
  doms = order & dd.map { |x| x['domain'] }.uniq
  by = dd.map { |x| [[x['date'], x['domain']], x] }.to_h
  dates = dd.map { |x| x['date'] }.uniq.sort
  write_block(name, r, 'A', [["Daily total visits (millions), #{dd.first['country']}"]])
  write_block(name, r + 1, 'A', [['Date'] + doms] + dates.map { |d| [serial(d)] + doms.map { |dm| (x = by[[d, dm]]) ? (x['visits'].to_f / 1e6).round(3) : nil } })
  r += dates.size + 2
end
osa(tell(<<~AS), 'sw_fmt')
  set ws to worksheet "#{name}" of wb
  set number format of range "A4:A#{r}" of ws to "mmm-yy"
  set number format of range "B4:M#{r}" of ws to "#,##0.0"
  set column width of range "A:A" of ws to 11
  set column width of range "B:M" of ws to 14
  set bold of font object of range "A3:M3" of ws to true
AS
osa(tell("set number format of range \"A#{r - (dd.empty? ? 0 : dd.map { |x| x['date'] }.uniq.size)}:A#{r}\" of worksheet \"#{name}\" of wb to \"dd-mmm-yy\""), 'sw_fmt_daily') unless dd.empty?

# ---------- Data_AWS_SSO: weekly AWS SSO web metric (clean/aws_sso_weekly.csv from aws_sso.rb) ----------
aw = TU.read_csv('aws_sso_weekly')
unless aw.empty?
  qs = aw.map { |x| [x['year'].to_i, x['quarter'].to_i] }.uniq.sort
  lab = qs.map { |y, q| "Q#{q}-#{y.to_s[2, 2]}" }
  nmax = aw.map { |x| x['week_no'].to_i }.max
  cell = ->(y, q, i, f) { (x = aw.find { |r| r['year'].to_i == y && r['quarter'].to_i == q && r['week_no'].to_i == i }) ? x[f] : nil }
  pct = (1..nmax).map { |i| ["Week #{i}"] + qs.map { |y, q| (v = cell.(y, q, i, 'pct_vs_prior_q')) && (v.to_f / 100).round(4) } }
  add_data_tab('Data_AWS_SSO', ['% vs prior-quarter avg'] + lab, pct,
               "AWS SSO web metric (Datadog traditional-customer signal; DDOG notes 19-Oct and 4-Nov-2026, Exhibits 1-3). Similarweb daily visits to awsapps.com, worldwide; Sun-Sat weeks, week 1 = week containing the quarter's first day; each week's average daily visits vs the previous quarter's average. Method matched to the published charts (week-to-week correlation 0.97-0.99). CAUTION: awsapps.com visits stepped down ~19% from 9-Nov-2026 with no matching move in other AWS domains (possible measurement change).")
  r2 = 3 + pct.size + 3
  write_block('Data_AWS_SSO', r2, 'A', [['Week start (Sunday)']])
  write_block('Data_AWS_SSO', r2 + 1, 'A', [['Week'] + lab] + (1..nmax).map { |i| ["Week #{i}"] + qs.map { |y, q| (d = cell.(y, q, i, 'week_start')) && serial(d) } })
  osa(tell(<<~AS), 'aws_fmt')
    set ws to worksheet "Data_AWS_SSO" of wb
    set number format of range "B4:#{cn(qs.size + 1)}#{3 + pct.size}" of ws to "0.0%;[Red]-0.0%"
    set number format of range "B#{r2 + 2}:#{cn(qs.size + 1)}#{r2 + 1 + nmax}" of ws to "dd-mmm-yy"
    set column width of range "A:A" of ws to 24
    set column width of range "B:#{cn(qs.size + 1)}" of ws to 11
  AS
end

# Change Log only when new months were appended (the daily refresh otherwise re-runs this with nothing new)
LOG.reject! { |x| [name, 'Data_AWS_SSO'].include?(x[0]) }
unless LOG.empty?
  cl = sheet_info('Change Log', 'A', 24, 600)
  LOG.each_with_index do |(s, rng, what), i|
    write_block('Change Log', cl + 1 + i, 'A', [["#{TU::TODAY.strftime('%m%d')}-SW#{i + 1}", s, rng, 'Similarweb refresh', what, '']])
  end
  write_block('Change Log', cl + 1 + LOG.size, 'A', [["#{TU::TODAY.strftime('%m%d')}-SW#{LOG.size + 1}", name, 'A1', 'Data refresh', "Data_Similarweb rebuilt: monthly total visits worldwide + US (#{d1.size} domains), unique visitors, daily visits for chatgpt.com / claude.ai.", '']])
end
File.write(File.join(TU::RAW, 'build_log_similarweb.json'), JSON.pretty_generate(log: LOG, charts: CHART_EXT))
osa(tell("set calculation to calculation automatic\ncalculate full\nsave wb"), 'save')
puts "Similarweb loaded: #{LOG.size} tab updates; chart extensions #{CHART_EXT.inspect}"
