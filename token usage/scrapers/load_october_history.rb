# One-off, 30-Dec-2026: writes the corrected 6-Oct to 2-Nov days (import_sra_history.rb) into "Open Closed" and "Daily Input vs. Output", fills the blank "excl. TypeSafe" weeks on
# Price and Spend, labels what is still partial, and updates the text and charts of note Exhibits 5 and 9 in place (chart objects are kept for the BlueMatrix plug-in). Run link_workbook.rb first.
require_relative 'build_workbook'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nset calculation to calculation manual\nend tell), 'open_octh')
by = TU.read_csv('or_daily_totals_sra').map { |r| [[r['date'], r['segment']], r] }.to_h
dates = (Date.parse('2026-10-06')..Date.parse('2026-11-02')).map(&:iso8601)
C = %w[input_tokens output_visible_tokens reasoning_tokens cached_input_tokens total_tokens requests tool_calls].freeze
rowof = lambda do |sh, d0| # row of 6-Oct; every date in the block is checked
  r = d0 + (Date.parse('2026-10-06') - Date.parse('2026-05-17')).to_i
  v = osa(tell("set o to \"\"\nrepeat with x in (get value of range \"A#{r}:A#{r + 27}\" of worksheet #{q(sh)} of wb)\nset y to item 1 of x\nset o to o & (year of y) & \"-\" & ((month of y) as integer) & \"-\" & (day of y) & \"|\"\nend repeat\nreturn o"), 'octh_rows').split('|')
  abort "stopped: #{sh} dates are not where expected: #{v.first}" unless v.map { |x| Date.strptime(x, '%Y-%m-%d').iso8601 } == dates
  r
end
mark = ->(sh, rng) { osa(tell("set s to worksheet #{q(sh)} of wb\nset color of interior object of range \"#{rng}\" of s to {242, 242, 242}\nset italic of font object of range \"#{rng}\" of s to true"), 'octh_mark') }
NOTE = 'Shaded days (6-Oct to 2-Nov) are estimates: partial archive data scaled to OpenRouter\'s complete weekly totals. The mix inside a day (cached share, tool calls per request) is still partial.'.freeze
sh = 'Open Closed'; r = rowof.(sh, 5)
write_block(sh, r, 'B', dates.map { |d| C.map { |c| by[[d, 'closed_weight']][c].to_f } }); write_block(sh, r, 'J', dates.map { |d| C.map { |c| by[[d, 'open_weight']][c].to_f } })
mark.(sh, "B#{r}:H#{r + 27}"); mark.(sh, "J#{r}:P#{r + 27}"); write_block(sh, 1, 'J', [[NOTE]])
LOG << [sh, "B#{r}:P#{r + 27}", 'October days corrected (estimates); closed-weight requests were 30-40% too low']
sh = 'Daily Input vs. Output'; r = rowof.(sh, 4)
write_block(sh, r, 'B', dates.map { |d| x = by[[d, 'text_models']]; C.each_with_index.map { |c, i| x[c].to_f / (i < 5 ? 1e9 : 1e6) } })
mark.(sh, "B#{r}:H#{r + 27}"); write_block(sh, 1, 'J', [[NOTE]])
LOG << [sh, "B#{r}:H#{r + 27}", 'October days corrected (estimates); text requests were about 20-25% too low']
sh = 'Price and Spend' # 14-Sep to 2-Nov were blank because TypeSafe requests were missing then
b = ["set s to worksheet #{q(sh)} of wb"]
{ 'O' => "=IFERROR(F102*INDEX('Open vs Closed Drivers'!$Y$86:$Y$401,MATCH($A102,'Open vs Closed Drivers'!$A$86:$A$401,0)),\"n/a\")", 'P' => '=IFERROR(O102/K102,"n/a")' }.each { |c, f| b << "set formula of range \"#{c}102:#{c}109\" of s to #{q(f)}" }
osa(tell(b.join("\n")), 'octh_ps')
LOG << [sh, 'O102:P109', 'Closed-weight excl. TypeSafe filled for 14-Sep to 2-Nov']
title = lambda do |sheet, o, n|
  k = osa(tell("set n to 0\nrepeat with co in (get chart objects of worksheet #{q(sheet)} of wb)\ntry\nset ch to chart of co\nif caption of chart title of ch is #{q(o)} then\nset caption of chart title of ch to #{q(n)}\nset n to n + 1\nend if\nend try\nend repeat\nreturn n"), 'octh_title').strip
  puts "title on #{k} chart: #{n}"
end
title.('Open vs Closed Drivers', 'Cached share of input tokens', 'Cached share of input tokens (October partial)')
title.('Open vs Closed Drivers', 'Tool calls per request', 'Tool calls per request (October partial)')
ne = JSON.parse(File.read(File.join(TU::ROOT, 'clean', 'note_exhibits.json'))); pos = 3
ne.each do |x|
  if [5, 9].include?(x['n'])
    osa(tell("set value of range \"A#{pos + 1}\" of worksheet \"Note Exhibits\" of wb to #{q("Source: #{x['source']} (#{x['note']})")}\nset value of range \"B#{pos + 3}\" of worksheet \"Note Exhibits\" of wb to #{q(x['header'][1])}"), 'octh_ne')
    title.('Note Exhibits', 'Claude Opus on OpenRouter: monthly requests and tokens per request', x['title']) if x['n'] == 5
  end
  pos += [24, x['rows'].size + 8].max
end
LOG << ['Note Exhibits', 'Exhibits 5 and 9', 'October now covers the whole month (was 1-5 Oct); Exhibit 5 shows requests per day, because May starts on 17-May and December is month to date']
osa(tell("set calculation to calculation automatic\ncalculate\nsave wb"), 'octh_save')
puts 'October history loaded'
