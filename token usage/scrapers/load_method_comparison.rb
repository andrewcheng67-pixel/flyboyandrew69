# NOT IN USE since 30-Dec-2026 (left out until Peter confirms; kept in raw/backups/...BEFORE-peter-base_with-23-Dec-charts...). Cell positions below are for
# the layout before Peter inserted a column, so check them before running again.
# Weekly Total Token, Q64:Y94 and the chart at H64: MoM growth under the old and the new counting method (Peter, 23-Dec-2026).
# One-off and fixed-period (weeks of 24-Aug to 14-Dec-2026). Stops if any target cell is in use, so it never overwrites anything.
#   Old method = OpenRouter's top-models rankings chart, which caps bring-your-own-key traffic; typed in as a frozen snapshot of
#   what the workbook held through 21-Dec-2026 (OpenRouter has since restated that chart). Everything else is a formula.
require_relative 'build_workbook'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nend tell), 'open_mc')
SH = 'Weekly Total Token'
OLD = [[46258, 112.997], [46265, 110.978], [46272, 101.693], [46279, 105.732], [46286, 127.51], [46293, 151.489], [46300, 149.575], [46307, 136.154], [46314, 171.38], [46321, 177.621], [46328, 185.073], [46335, 183.449], [46342, 212.826], [46349, 252.184], [46356, 234.736], [46363, 250.019], [46370, 307.81]].freeze # [Excel date, old-method total in T]
T0 = 67; TN = T0 + OLD.size - 1
free = osa(tell("set s to worksheet #{q(SH)} of wb\nset n to 0\nrepeat with a in {\"Q64:Y94\", \"H64:P83\"}\nset v to formula of range (a as string) of s\nrepeat with r in v\nrepeat with x in r\nif (x as string) is not \"\" then set n to n + 1\nend repeat\nend repeat\nend repeat\nreturn n"), 'mc_free').to_i
abort "stopped: #{free} target cells are already in use" unless free.zero?

ws = "worksheet #{q(SH)} of wb"
put = ->(c, v) { osa(tell("set value of range #{q(c)} of #{ws} to #{num(v)}"), "mc_#{c}") }
put.('Q64', 'MoM growth in weekly tokens: old vs. new counting method')
write_block(SH, 65, 'R', [['Tokens (T)', nil, nil, nil, 'MoM growth vs. 4 weeks earlier (ex-both = without Tencent and DeepSeek)']])
write_block(SH, 66, 'Q', [['Week starting', 'Old method', 'New method', 'Tencent', 'DeepSeek', 'Old method', 'New method', 'Ex-Tencent', 'Ex-both']])
write_block(SH, T0, 'Q', OLD)
ref = ->(col, d) { "SUMIFS('Weekly Summary'!$#{col}$66:$#{col}$400,'Weekly Summary'!$A$66:$A$400,#{d})" }
tot = ->(d) { "SUMIFS($B$2:$B$600,$A$2:$A$600,#{d})/1000" }
OLD.each_index do |i|
  r = T0 + i; b = "Q#{r}-28"
  prev = i >= 4 ? "R#{r - 4}" : tot.(b) # before 31-Aug the two methods match
  { 'S' => "=#{tot.("Q#{r}")}", 'T' => "=#{ref.('K', "Q#{r}")}", 'U' => "=#{ref.('J', "Q#{r}")}",
    'V' => i >= 4 ? "=R#{r}/#{prev}-1" : "=R#{r}/(#{prev})-1", 'W' => "=S#{r}/(#{tot.(b)})-1",
    'X' => "=(S#{r}-T#{r})/(#{tot.(b)}-#{ref.('K', b)})-1",
    'Y' => "=(S#{r}-T#{r}-U#{r})/(#{tot.(b)}-#{ref.('K', b)}-#{ref.('J', b)})-1" }.each { |c, f| set_formula(SH, "#{c}#{r}", f) }
end
notes = ['How to read this',
  "Old method: OpenRouter's public rankings chart. For models used mostly by customers who bring their own provider account, it counts only part of that traffic.",
  "New method: OpenRouter's official daily totals, which count all of it. Used from the week of 31-Aug-2026; before that the two are essentially the same.",
  'Tencent, week of 16-Nov: Hy4 Flash launched very cheaply and Tencent reached 116T tokens. Traffic from customers using their own accounts fell more than 80% overnight on 21-Nov, which',
  'suggests one or a few very large users. It is real usage, so it stays in the total; the "excl. Tencent" line shows growth without it.',
  'Week of 14-Dec: growth is about flat only because it is compared with the Tencent spike week. DeepSeek doubled over the same four weeks, so most of the ex-Tencent jump is one lab.',
  "Stealth models are unnamed tests ahead of a launch. OpenRouter later named the big ones: Z.ai GLM-5.3 Flash (weeks of 17 and 24-Aug), MiniMax M3.1 Flash (weeks of 21-Sep to 5-Oct),",
  'and an early Meta Muse Ember (weeks of 2 and 9-Nov).',
  'Old-method tokens (blue) are a fixed snapshot of what this workbook held through 21-Dec-2026. Everything else is a formula.',
  'Source: OpenRouter (openrouter.ai/rankings), Bernstein analysis. Counting rule: openrouter.ai/docs/guides/features/rankings-methodology']
notes.each_with_index { |t, i| put.("Q#{85 + i}", t) }

osa(tell(<<~AS), 'mc_fmt')
  set s to #{ws}
  set name of font object of range "Q64:Y94" of s to "Arial"
  set font size of font object of range "Q64:Y94" of s to 9
  set wrap text of range "Q64:Y94" of s to false
  repeat with a in {"Q64", "R65", "V65", "Q66:Y66", "Q85"}
    set bold of font object of range (a as string) of s to true
  end repeat
  set number format of range "Q#{T0}:Q#{TN}" of s to "d-mmm"
  set number format of range "R#{T0}:U#{TN}" of s to "#,##0.0"
  set number format of range "V#{T0}:Y#{TN}" of s to "0%"
  set horizontal alignment of range "Q66:Y#{TN}" of s to horizontal align right
  set color of font object of range "R#{T0}:R#{TN}" of s to {0, 0, 255}
  calculate s
  set lp to left position of range "H64" of s
  set tp to top of range "H64" of s
  set wd to (left position of range "P64" of s) - lp
  set ht to (top of range "H84" of s) - tp
  set co to make new chart object at end of s with properties {left position:lp, top:tp, width:wd, height:ht}
  set ch to chart of co
  set chart type of ch to line chart
  set source data ch source (range "V66:Y#{TN}" of s) plot by by columns
  repeat with i from 1 to 4
    set xvalues of series i of ch to range "Q#{T0}:Q#{TN}" of s
  end repeat
  set name of series 3 of ch to "New, excl. Tencent"
  set name of series 4 of ch to "New, excl. Tencent and DeepSeek"
  set pt to series point 13 of series 2 of ch
  set has data label of pt to true
  set has title of ch to true
  set caption of chart title of ch to "MoM growth in weekly tokens: old vs. new counting method (16-Nov peak = Tencent spike)"
  set has legend of ch to true
  set position of legend object of ch to legend position bottom
  repeat with p in {{1, {140, 140, 140}}, {2, {31, 73, 125}}, {3, {30, 155, 215}}, {4, {28, 216, 192}}}
    set color of border of series (item 1 of p) of ch to (item 2 of p)
    set weight of border of series (item 1 of p) of ch to border weight medium
  end repeat
  set va to (get axis ch axis type value axis which axis primary axis)
  set has major gridlines of va to false
  set number format of tick labels of va to "0%"
  set ca to (get axis ch axis type category axis which axis primary axis)
  set number format of tick labels of ca to "d-mmm"
  set tick label position of ca to tick label position low
  try
    set category type of ca to category scale
  end try
  set name of font object of chart area object of ch to "Arial"
  set font size of font object of chart area object of ch to 8
  set font size of font object of chart title of ch to 10
  set bold of font object of chart title of ch to false
  return name of co
AS
cl = sheet_info('Change Log', 'A', 24, 600)
write_block('Change Log', cl + 1, 'A', [['T15', SH, 'H64:Y94', 'Old vs. new counting method', 'Added a chart, table and note comparing MoM growth under the old (rankings chart, caps bring-your-own-key traffic) and new (official totals) methods, with growth excluding Tencent and DeepSeek. No existing cell or chart changed.', 'None']])
osa(tell("activate object #{ws}\nsave wb"), 'mc_save')
puts 'load_method_comparison done'
