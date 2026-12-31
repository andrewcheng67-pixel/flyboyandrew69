# "Tokens vs Revenue" tab (Peter, 31-Dec-2026: "mind working on that correlation to revenue analysis?"). Does usage track what OpenAI and Anthropic report?
# Runs in --build. Everything is a formula to Data_Lab_Revenue, Monthly Total Token_Lab, Data_OR_Lab_Weekly_Long, Data_Similarweb and Data_SensorTower_Apps,
# except column C of the monthly block (Ramp price per 1M Anthropic tokens), which is loaded from clean/ramp_token_prices_daily.csv: no main tab holds it.
# The two charts are created once; later runs only move their ranges, so hand edits to them are kept.
require_relative 'build_workbook'
require_relative 'chart_tools'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nend tell), 'open_rs')
T = 'Tokens vs Revenue'
QR = 29; SR = 42; OR0 = 51; RR = 61; MR = 76                                   # first data rows: quarters (12 reserved), statistics, OpenAI, run-rate points, months
LW = "'Data_OR_Lab_Weekly_Long'"; SW = "'Data_Similarweb'"; ST = "'Data_SensorTower_Apps'"; MT = "'Monthly Total Token_Lab'"; RV = "'Data_Lab_Revenue'"
nq = (TU::TODAY.year - 2025) * 4 + (TU::TODAY.month + 2) / 3; nq = [nq, 12].min; nm = nq * 3
qlast = QR + nq - 1; mlast = MR + nm - 1
osa(tell("set was to name of active sheet\ntry\nset s to worksheet #{q(T)} of wb\non error\nset s to make new worksheet at end of wb\nset name of s to #{q(T)}\nend try\nset s to worksheet #{q(T)} of wb\nclear range (range \"A26:Z140\" of s)\nactivate object s\nselect range \"A1\" of s"), 'rs_tab')
write_block(T, 1, 'A', [['Does token usage track the labs\' reported revenue?'],
  ['Source: OpenRouter, Ramp AI Index, Similarweb, Sensor Tower, Anthropic S-1/A (quarterly revenue, unaudited), press reports (run-rates), Bernstein analysis.'],
  ['Tokens x price = Anthropic tokens on OpenRouter x the average price Ramp customers pay per 1M Anthropic tokens. The latest quarter is to date. Few data points: read direction, not precision.']])
f = [] ; put = ->(c, x) { f << "set formula of range #{q(c)} of s to #{q(x)}" }
mcol = ->(c) { "$#{c}$#{MR}:$#{c}$#{mlast}" }
wk = ->(lab, m) { "AVERAGEIFS(INDEX(#{LW}!$D$4:$Z$400,0,MATCH(\"#{lab}\",#{LW}!$D$3:$Z$3,0)),#{LW}!$A$4:$A$400,\">=\"&(#{m}-3),#{LW}!$A$4:$A$400,\"<\"&(EDATE(#{m},1)-3))/10^12" }
sw = ->(site) { "=IFERROR(1/(1/INDEX(#{SW}!$B$4:$M$60,MATCH($A#{MR},#{SW}!$A$4:$A$60,0),MATCH(\"#{site}\",#{SW}!$B$3:$M$3,0))),\"\")" }
st = ->(app) { "=IFERROR(1/(1/INDEX(#{ST}!$B$4:$Y$100,MATCH(TEXT($A#{MR},\"yyyy-mm\"),#{ST}!$A$4:$A$100,0),MATCH(\"In-app revenue US$: #{app}\",#{ST}!$B$3:$Y$3,0)))/10^6,\"\")" }
# ---- months
rp = Hash.new { |h, k| h[k] = [] }
TU.read_csv('ramp_token_prices_daily').each { |r| rp[r['usage_date'][0, 7]] << r['price_per_million'].to_f if r['token_type'] == 'all_tokens' && r['series_key'] == 'anthropic' }
months = (0...nm).map { |i| Date.new(2025, 1, 1) >> i }
write_block(T, MR - 2, 'A', [['Monthly inputs (weekly tokens are averaged over the weeks that mostly fall in the month)']])
write_block(T, MR - 1, 'A', [['Month', 'Anthropic tokens (T a week)', 'Ramp price per 1M Anthropic tokens ($)', 'claude.ai visits (M)', 'Claude in-app revenue ($M)', 'OpenAI tokens (T a week)', 'chatgpt.com visits (M)', 'ChatGPT in-app revenue ($M)']])
write_block(T, MR, 'C', months.map { |m| a = rp.fetch(m.strftime('%Y-%m'), nil); [a && !a.empty? ? (a.sum / a.size).round(5) : nil] })
put.("A#{MR}", '=DATE(2025,1,1)'); put.("A#{MR + 1}:A#{mlast}", "=EDATE(A#{MR},1)")
{ 'B' => "=IFERROR(#{wk.('Anthropic', "$A#{MR}")},\"\")", 'D' => sw.('claude.ai'), 'E' => st.('Claude'), 'F' => "=IFERROR(#{wk.('OpenAI', "$A#{MR}")},\"\")", 'G' => sw.('chatgpt.com'), 'H' => st.('ChatGPT') }.each { |c, x| put.("#{c}#{MR}:#{c}#{mlast}", x) }
# ---- quarters
aq = ->(c, r) { "IFERROR(AVERAGEIFS(#{mcol.(c)},#{mcol.('A')},\">=\"&$B#{r},#{mcol.('A')},\"<\"&EDATE($B#{r},3)),\"\")" }
write_block(T, QR - 2, 'A', [['Anthropic by quarter', *[nil] * 8, 'Growth on the prior quarter']])
write_block(T, QR - 1, 'A', [['Quarter', 'Quarter starts', 'Reported revenue ($M)', 'Tokens (T a week)', 'Ramp price per 1M ($)', 'Tokens x price ($M a week)', 'claude.ai visits (M a month)', 'Claude in-app revenue ($M a month)', nil, 'Quarter', 'Reported revenue', 'Tokens', 'Tokens x price', 'claude.ai visits', 'Claude in-app revenue', 'Blend: half tokens x price, half claude.ai visits']])
put.("B#{QR}", '=DATE(2025,1,1)'); put.("B#{QR + 1}:B#{qlast}", "=EDATE(B#{QR},3)")
put.("A#{QR}:A#{qlast}", "=\"Q\"&ROUNDUP(MONTH(B#{QR})/3,0)&\"'\"&TEXT(B#{QR},\"yy\")&IF(C#{QR}=\"\",\" to date\",\"\")")
put.("C#{QR}:C#{qlast}", "=IFERROR(INDEX(#{RV}!$B$15:$B$23,MATCH(EDATE(B#{QR},3)-1,#{RV}!$A$15:$A$23,0)),\"\")")
{ 'D' => 'B', 'E' => 'C', 'G' => 'D', 'H' => 'E' }.each { |c, m| put.("#{c}#{QR}:#{c}#{qlast}", "=#{aq.(m, QR)}") }
put.("F#{QR}:F#{qlast}", "=IFERROR(D#{QR}*E#{QR},\"\")")
put.("J#{QR + 1}:J#{qlast}", "=A#{QR + 1}")
{ 'K' => 'C', 'L' => 'D', 'M' => 'F', 'N' => 'G', 'O' => 'H' }.each { |c, m| put.("#{c}#{QR + 1}:#{c}#{qlast}", "=IFERROR(#{m}#{QR + 1}/#{m}#{QR}-1,\"\")") }
write_block(T, SR, 'J', [['Correlation with revenue growth'], ['95% range, low'], ['95% range, high'], ['Average miss (points)'], ['Quarters compared']])
put.("P#{QR + 1}:P#{qlast}", "=IFERROR(AVERAGE(M#{QR + 1},N#{QR + 1}),\"\")") # quarters without reported revenue are left out of the statistics
ok = "ISNUMBER($K$#{QR + 1}:$K$#{qlast})"
%w[L M N O P].each do |c|
  put.("#{c}#{SR + 4}", "=SUMPRODUCT(--#{ok},--ISNUMBER(#{c}#{QR + 1}:#{c}#{qlast}))")
  put.("#{c}#{SR}", "=CORREL(INDEX($K$#{QR + 1}:$K$#{qlast},1):INDEX($K$#{QR + 1}:$K$#{qlast},#{c}#{SR + 4}),INDEX(#{c}$#{QR + 1}:#{c}$#{qlast},1):INDEX(#{c}$#{QR + 1}:#{c}$#{qlast},#{c}#{SR + 4}))")
  put.("#{c}#{SR + 1}", "=TANH(ATANH(#{c}#{SR})-1.96/SQRT(#{c}#{SR + 4}-3))"); put.("#{c}#{SR + 2}", "=TANH(ATANH(#{c}#{SR})+1.96/SQRT(#{c}#{SR + 4}-3))")
  put.("#{c}#{SR + 3}", "=SUMPRODUCT(ABS(INDEX($K$#{QR + 1}:$K$#{qlast},1):INDEX($K$#{QR + 1}:$K$#{qlast},#{c}#{SR + 4})-INDEX(#{c}$#{QR + 1}:#{c}$#{qlast},1):INDEX(#{c}$#{QR + 1}:#{c}$#{qlast},#{c}#{SR + 4})))/#{c}#{SR + 4}*100")
end
# ---- OpenAI (three run-rate points only)
write_block(T, OR0 - 2, 'A', [['OpenAI by quarter: run-rate at quarter end, net basis (press reports; private company, so not enough points for a correlation)', *[nil] * 8, 'Growth on the prior quarter']])
write_block(T, OR0 - 1, 'A', [['Quarter', 'Quarter starts', 'Run-rate at quarter end ($B)', 'Tokens (T a week)', nil, nil, 'chatgpt.com visits (M a month)', 'ChatGPT in-app revenue ($M a month)', nil, 'Quarter', 'Run-rate', 'Tokens', nil, 'chatgpt.com visits', 'ChatGPT in-app revenue']])
oq = [nq - 4, 6].min; ol = OR0 + oq - 1
put.("B#{OR0}", '=DATE(2026,1,1)'); put.("B#{OR0 + 1}:B#{ol}", "=EDATE(B#{OR0},3)")
put.("A#{OR0}:A#{ol}", "=\"Q\"&ROUNDUP(MONTH(B#{OR0})/3,0)&\"'\"&TEXT(B#{OR0},\"yy\")&IF(C#{OR0}=\"\",\" to date\",\"\")")
put.("C#{OR0}:C#{ol}", "=IFERROR(1/(1/SUMIFS(#{RV}!$F$4:$F$11,#{RV}!$A$4:$A$11,\"OpenAI\",#{RV}!$B$4:$B$11,EDATE(B#{OR0},3)-1,#{RV}!$D$4:$D$11,\"<>net (target)\")),\"\")")
{ 'D' => 'F', 'G' => 'G', 'H' => 'H' }.each { |c, m| put.("#{c}#{OR0}:#{c}#{ol}", "=#{aq.(m, OR0)}") }
put.("J#{OR0 + 1}:J#{ol}", "=A#{OR0 + 1}")
{ 'K' => 'C', 'L' => 'D', 'N' => 'G', 'O' => 'H' }.each { |c, m| put.("#{c}#{OR0 + 1}:#{c}#{ol}", "=IFERROR(#{m}#{OR0 + 1}/#{m}#{OR0}-1,\"\")") }
# ---- run-rate points: the months in which Anthropic's run-rate was reported
pts = [1, 3, 4, 5, 7, 9, 10].map { |m| Date.new(2026, m, 1) }; pl = RR + pts.size - 1
write_block(T, RR - 2, 'A', [['Anthropic run-rate, months with a reported figure (January 2026 = 1.0)', *[nil] * 8, 'Growth per month since the previous reported figure']])
write_block(T, RR - 1, 'A', [['Month', 'Reported run-rate ($B)', 'Reported run-rate', 'Tokens', 'Tokens x price', 'claude.ai visits', 'Claude in-app revenue', nil, nil, 'Month', 'Reported run-rate', 'Tokens', 'Tokens x price', 'claude.ai visits', 'Claude in-app revenue', 'Blend: half tokens x price, half claude.ai visits']])
mv = ->(c, r) { "INDEX(#{mcol.(c)},MATCH(#{r},#{mcol.('A')},0))" }
pts.each_with_index { |d, i| put.("A#{RR + i}", "=DATE(#{d.year},#{d.month},1)") }
put.("B#{RR}:B#{pl}", "=INDEX(#{MT}!$CW$17:$CW$40,MATCH(A#{RR},#{MT}!$C$17:$C$40,0))")
put.("C#{RR}:C#{pl}", "=B#{RR}/B$#{RR}")
{ 'D' => 'B', 'F' => 'D', 'G' => 'E' }.each { |c, m| put.("#{c}#{RR}:#{c}#{pl}", "=#{mv.(m, "$A#{RR}")}/#{mv.(m, "$A$#{RR}")}") }
put.("E#{RR}:E#{pl}", "=D#{RR}*#{mv.('C', "$A#{RR}")}/#{mv.('C', "$A$#{RR}")}")
put.("J#{RR + 1}:J#{pl}", "=A#{RR + 1}")
%w[K L M N O].zip(%w[C D E F G]).each { |c, m| put.("#{c}#{RR + 1}:#{c}#{pl}", "=(#{m}#{RR + 1}/#{m}#{RR})^(1/DATEDIF($A#{RR},$A#{RR + 1},\"m\"))-1") }
put.("P#{RR + 1}:P#{pl}", "=AVERAGE(M#{RR + 1},N#{RR + 1})")
write_block(T, pl + 2, 'A', [['Correlation, level']]); write_block(T, pl + 2, 'J', [['Correlation, monthly growth']])
%w[D E F G].each { |c| put.("#{c}#{pl + 2}", "=CORREL($C#{RR}:$C#{pl},#{c}#{RR}:#{c}#{pl})") }
%w[L M N O P].each { |c| put.("#{c}#{pl + 2}", "=CORREL($K#{RR + 1}:$K#{pl},#{c}#{RR + 1}:#{c}#{pl})") }
nf = { "B#{QR}:B#{qlast}" => 'd-mmm-yy', "B#{OR0}:B#{ol}" => 'd-mmm-yy', "C#{QR}:C#{qlast}" => '#,##0', "D#{QR}:F#{qlast}" => '0.00', "G#{QR}:H#{qlast}" => '#,##0', "K#{QR}:P#{qlast}" => '0%',
       "L#{SR}:P#{SR + 2}" => '0.00', "L#{SR + 3}:P#{SR + 4}" => '0', "C#{OR0}:D#{ol}" => '0.0', "G#{OR0}:H#{ol}" => '#,##0', "K#{OR0}:O#{ol}" => '0%',
       "A#{RR}:A#{pl}" => 'mmm-yy', "J#{RR}:J#{pl}" => 'mmm-yy', "B#{RR}:G#{pl}" => '0.0', "K#{RR}:P#{pl}" => '0%', "D#{pl + 2}:G#{pl + 2}" => '0.00', "L#{pl + 2}:P#{pl + 2}" => '0.00',
       "A#{MR}:A#{mlast}" => 'mmm-yy', "B#{MR}:C#{mlast}" => '0.00', "D#{MR}:E#{mlast}" => '#,##0', "F#{MR}:F#{mlast}" => '0.00', "G#{MR}:H#{mlast}" => '#,##0' }
nf.each { |r, x| f << "set number format of range #{q(r)} of s to #{q(x)}" }
f << 'set column width of range "A:A" of s to 18' << 'set column width of range "B:H" of s to 13' << 'set column width of range "I:I" of s to 3' << 'set column width of range "J:J" of s to 28' << 'set column width of range "K:P" of s to 13'
osa(tell("set s to worksheet #{q(T)} of wb\n" + f.join("\n") + "\ncalculate"), 'rs_fill')
[['A', 'H', QR - 1, qlast], ['J', 'P', QR - 1, SR + 4], ['A', 'H', OR0 - 1, ol], ['J', 'O', OR0 - 1, ol], ['A', 'G', RR - 1, pl + 2], ['J', 'P', RR - 1, pl + 2], ['A', 'H', MR - 1, mlast]].each { |a, z, h, l| style_table(T, a, z, h, l) }
osa(tell("set s to worksheet #{q(T)} of wb\nset name of font object of range \"A1:A3\" of s to \"Arial\"\nset font size of font object of range \"A2:A3\" of s to 9\nset font size of font object of range \"A1\" of s to 14\nset bold of font object of range \"A1\" of s to true\nset color of font object of range \"C#{MR}:C#{mlast}\" of s to {0, 0, 255}"), 'rs_top')
charts = [['TR_quarterly', 'A5', 'I25', "Anthropic: reported revenue vs. usage signals, growth on the prior quarter", "$J$#{QR + 1}:$J$#{qlast}", %w[K L M N], QR - 1, QR + 1, qlast, 'column clustered', '0%', nil],
          ['TR_runrate', 'J5', 'P25', 'Anthropic: reported run-rate vs. usage signals (January 2026 = 1.0)', "$A$#{RR}:$A$#{pl}", %w[C D E F], RR - 1, RR, pl, 'line chart', '0.0', 'mmm-yy']]
charts.each do |name, tl, br, title, cats, cols, h, a, z, type, fmt, cf|
  has = osa(tell("try\nif (count of series of chart of chart object #{q(name)} of worksheet #{q(T)} of wb) is #{cols.size} then return \"yes\"\nend try\nreturn \"no\""), 'rs_has').strip
  if has == 'yes'
    osa(tell("set ch to chart of chart object #{q(name)} of worksheet #{q(T)} of wb\n" + cols.each_with_index.map { |c, i| "set series values of series #{i + 1} of ch to \"='#{T}'!$#{c}$#{a}:$#{c}$#{z}\"\nset xvalues of series #{i + 1} of ch to \"='#{T}'!#{cats}\"" }.join("\n")), 'rs_ext')
  else
    mk_chart(T, name, tl, br, title, cats, cols.each_with_index.map { |c, i| ["='#{T}'!$#{c}$#{h}", "$#{c}$#{a}:$#{c}$#{z}", [CPAL[1], CPAL[0], CPAL[2], CPAL[4]][i]] }, type: type, fmt: fmt, catfmt: cf, gap: 80)
  end
end
LOG << [T, 'whole tab', 'Lab revenue vs. tokens, tokens x price, web visits and app revenue']
osa(tell("calculate\nactivate object worksheet \"Weekly Summary\" of wb\nsave wb"), 'rs_save')
puts osa(tell("set s to worksheet #{q(T)} of wb\nset o to \"\"\nrepeat with r from #{QR - 1} to #{mlast}\nset l to \"\"\nrepeat with c from 1 to 16\nset l to l & (string value of cell r of column c of s) & \"|\"\nend repeat\nset o to o & r & \": \" & l & linefeed\nend repeat\nreturn o"), 'rs_show') if ENV['SHOW']
