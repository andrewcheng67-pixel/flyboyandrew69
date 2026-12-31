# "Tokens vs Revenue" tab (Peter, 31-Dec-2026: "mind working on that correlation to revenue analysis?"). Does usage track what OpenAI and Anthropic report?
# Runs in --build. Everything is a formula to Data_Lab_Revenue, Monthly Total Token_Lab, Data_OR_Lab_Weekly_Long, Data_Similarweb and Data_SensorTower_Apps,
# Data_Anthropic_Daily (written here). Dated run-rates: inputs/anthropic_run_rate_dated.csv -> Data_Lab_Revenue A31 on. Rows with a new date add themselves (keep to 11 or fewer).
# The two charts are created once; later runs only move their ranges, so hand edits to them are kept.
require_relative 'build_workbook'
require_relative 'chart_tools'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nend tell), 'open_rs')
T = 'Tokens vs Revenue'
QR = 29; SR = 42; OR0 = 51; RR = 61; MR = 76                                   # first data rows: quarters (12 reserved), statistics, OpenAI, run-rate points, months
LW = "'Data_OR_Lab_Weekly_Long'"; SW = "'Data_Similarweb'"; ST = "'Data_SensorTower_Apps'"; MT = "'Monthly Total Token_Lab'"; RV = "'Data_Lab_Revenue'"; DD = "'Data_Anthropic_Daily'"
nq = (TU::TODAY.year - 2025) * 4 + (TU::TODAY.month + 2) / 3; nq = [nq, 12].min; nm = nq * 3
qlast = QR + nq - 1; mlast = MR + nm - 1
osa(tell("set was to name of active sheet\ntry\nset s to worksheet #{q(T)} of wb\non error\nset s to make new worksheet at end of wb\nset name of s to #{q(T)}\nend try\nset s to worksheet #{q(T)} of wb\nclear range (range \"A26:Z140\" of s)\nactivate object s\nselect range \"A1\" of s"), 'rs_tab')
write_block(T, 1, 'A', [['Does token usage track the labs\' reported revenue?'],
  ['Source: OpenRouter, Ramp AI Index, Similarweb, Sensor Tower, Anthropic S-1/A (quarterly revenue, unaudited), press reports (run-rates), Bernstein analysis.'],
  ['Tokens x price = Anthropic tokens on OpenRouter x the price Ramp customers pay per 1M Anthropic tokens, each day weighted by tokens. The latest quarter is to date. Few data points: read direction, not precision.']])
f = [] ; put = ->(c, x) { f << "set formula of range #{q(c)} of s to #{q(x)}" }
mcol = ->(c) { "$#{c}$#{MR}:$#{c}$#{mlast}" }
wk = ->(lab, m) { "AVERAGEIFS(INDEX(#{LW}!$D$4:$Z$400,0,MATCH(\"#{lab}\",#{LW}!$D$3:$Z$3,0)),#{LW}!$A$4:$A$400,\">=\"&(#{m}-3),#{LW}!$A$4:$A$400,\"<\"&(EDATE(#{m},1)-3))/10^12" }
sw = ->(site) { "=IFERROR(1/(1/INDEX(#{SW}!$B$4:$M$60,MATCH($A#{MR},#{SW}!$A$4:$A$60,0),MATCH(\"#{site}\",#{SW}!$B$3:$M$3,0))),\"\")" }
st = ->(app) { "=IFERROR(1/(1/INDEX(#{ST}!$B$4:$Y$100,MATCH(TEXT($A#{MR},\"yyyy-mm\"),#{ST}!$A$4:$A$100,0),MATCH(\"In-app revenue US$: #{app}\",#{ST}!$B$3:$Y$3,0)))/10^6,\"\")" }
# ---- daily Anthropic tokens and price (Data_Anthropic_Daily) and dated run-rates (Data_Lab_Revenue A31 on)
tok = Hash.new(0.0); TU.read_csv('or_rankings_daily_all').each { |r| tok[r['date']] += r['total_tokens'].to_f / 1e12 if r['author'] == 'anthropic' }
# The daily file holds only each day's top 50 models, so it misses Anthropic's smaller ones (2-3% to mid-2026, up to 17% in Sep-2026). Each week's days are scaled to the complete weekly total.
wt = TU.read_csv('lab_weekly_spliced').select { |r| r['author'] == 'anthropic' }.map { |r| [r['week_start'], r['tokens'].to_f / 1e12] }.to_h
ratio = wt.map { |w, t| s = (0..6).map { |i| tok.fetch((Date.parse(w) + i).iso8601, nil) }; s.compact.size >= 6 ? [w, t / s.compact.sum] : nil }.compact.sort.to_h
tok = tok.map { |d, t| x = Date.parse(d); w = (x - (x.cwday - 1)).iso8601; [d, t * (ratio[w] || (ratio.select { |k, _| k < w }.values.last || ratio.values.first))] }.to_h
rpd = TU.read_csv('ramp_token_prices_daily').select { |r| r['token_type'] == 'all_tokens' && r['series_key'] == 'anthropic' }.map { |r| [r['usage_date'], r['price_per_million'].to_f] }.to_h
orp = TU.read_csv('or_anthropic_price_daily').map { |r| [r['date'], r['price_per_million'].to_f] }.to_h # anthropic_or_price.rb, from Q4'25
add_data_tab('Data_Anthropic_Daily', ['Date', 'Anthropic tokens on OpenRouter (T)', 'Ramp price per 1M Anthropic tokens ($)', 'OpenRouter price per 1M Anthropic tokens ($, estimate)'], tok.keys.sort.map { |d| [serial(d), tok[d].round(6), rpd[d]&.round(5), orp[d]] },
             'Anthropic daily tokens (OpenRouter rankings dataset) and the average price Ramp customers paid. Feeds Tokens vs Revenue. The daily dataset covers the top 50 models, so each week is scaled to the complete weekly total. No data for 15-Jun-25 and 15-Jul-25. OpenRouter price: tokens by model x list price, with cached share, tied to the two paid prices OpenRouter publishes (weeks of 5-Jan and 9-Nov-2026).')
pts = TU.read_csv('../inputs/anthropic_run_rate_dated'); link = { '2026-05-15' => "=#{MT}!CW21", '2026-07-31' => "=#{MT}!CW23", '2026-09-30' => '=C10', '2026-10-31' => '=C11' }
write_block('Data_Lab_Revenue', 31, 'A', [['Anthropic run-rate by date (S-1 definition: last 28 days of usage fees x 13 + monthly subscription fees x 12)'], ['Date', 'Run-rate ($B)', 'What the date is', 'Source']] + pts.map { |r| [serial(r['date']), r['run_rate_usd_bn'].to_f, r['date_basis'], r['source']] })
osa(tell("set s to worksheet \"Data_Lab_Revenue\" of wb\n" + pts.each_with_index.map { |r, i| link[r['date']] && "set formula of range \"B#{33 + i}\" of s to #{q(link[r['date']])}" }.compact.join("\n") +
  "\nset number format of range \"A33:A#{32 + pts.size}\" of s to \"d-mmm-yy\"\nset number format of range \"A4:A3000\" of worksheet \"Data_Anthropic_Daily\" of wb to \"d-mmm-yy\"\nset number format of range \"B4:D3000\" of worksheet \"Data_Anthropic_Daily\" of wb to \"0.000\"\nset column width of range \"A:D\" of worksheet \"Data_Anthropic_Daily\" of wb to 20"), 'rs_dates')
# Ramp's price, each day weighted by Anthropic's tokens that day (Peter, 31-Dec); days without a price are left out
wp = ->(w) { "SUMPRODUCT(#{w},#{DD}!$B$4:$B$3000,#{DD}!$C$4:$C$3000)/SUMPRODUCT(#{w}*ISNUMBER(#{DD}!$C$4:$C$3000),#{DD}!$B$4:$B$3000)" }
# ---- months
write_block(T, MR - 2, 'A', [['Monthly inputs (weekly tokens are averaged over the weeks that mostly fall in the month)']])
write_block(T, MR - 1, 'A', [['Month', 'Anthropic tokens (T a week)', 'Ramp price per 1M Anthropic tokens ($)', 'claude.ai visits (M)', 'Claude in-app revenue ($M)', 'OpenAI tokens (T a week)', 'chatgpt.com visits (M)', 'ChatGPT in-app revenue ($M)']])
put.("A#{MR}", '=DATE(2025,1,1)'); put.("A#{MR + 1}:A#{mlast}", "=EDATE(A#{MR},1)")
{ 'B' => "=IFERROR(#{wk.('Anthropic', "$A#{MR}")},\"\")", 'C' => "=IFERROR(#{wp.("(#{DD}!$A$4:$A$3000>=$A#{MR})*(#{DD}!$A$4:$A$3000<EDATE($A#{MR},1))")},\"\")", 'D' => sw.('claude.ai'), 'E' => st.('Claude'), 'F' => "=IFERROR(#{wk.('OpenAI', "$A#{MR}")},\"\")", 'G' => sw.('chatgpt.com'), 'H' => st.('ChatGPT') }.each { |c, x| put.("#{c}#{MR}:#{c}#{mlast}", x) }
# ---- quarters
aq = ->(c, r) { "IFERROR(AVERAGEIFS(#{mcol.(c)},#{mcol.('A')},\">=\"&EDATE($B#{r}+1,-3),#{mcol.('A')},\"<\"&($B#{r}+1)),\"\")" }
put.("E#{QR}:E#{qlast}", "=IFERROR(#{wp.("(#{DD}!$A$4:$A$3000>=EDATE($B#{QR}+1,-3))*(#{DD}!$A$4:$A$3000<=$B#{QR})")},\"\")")
write_block(T, QR - 2, 'A', [['Anthropic by quarter', *[nil] * 8, 'Growth on the prior quarter']])
write_block(T, QR - 1, 'A', [['Quarter', 'Quarter ends', 'Reported revenue ($M)', 'Tokens (T a week)', 'Ramp price per 1M ($)', 'Tokens x price ($M a week)', 'claude.ai visits (M a month)', 'Claude in-app revenue ($M a month)', nil, 'Quarter', 'Reported revenue', 'Tokens', 'Tokens x price', 'claude.ai visits', 'Claude in-app revenue', 'Blend: half tokens x price, half claude.ai visits']])
put.("B#{QR}", '=DATE(2025,3,31)'); put.("B#{QR + 1}:B#{qlast}", "=EOMONTH(B#{QR},3)")
put.("A#{QR}:A#{qlast}", "=\"Q\"&ROUNDUP(MONTH(B#{QR})/3,0)&\"'\"&TEXT(B#{QR},\"yy\")&IF(C#{QR}=\"\",\" to date\",\"\")")
put.("C#{QR}:C#{qlast}", "=IFERROR(INDEX(#{RV}!$B$15:$B$23,MATCH(B#{QR},#{RV}!$A$15:$A$23,0)),\"\")")
{ 'D' => 'B', 'G' => 'D', 'H' => 'E' }.each { |c, m| put.("#{c}#{QR}:#{c}#{qlast}", "=#{aq.(m, QR)}") }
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
write_block(T, OR0 - 1, 'A', [['Quarter', 'Quarter ends', 'Run-rate at quarter end ($B)', 'Tokens (T a week)', nil, nil, 'chatgpt.com visits (M a month)', 'ChatGPT in-app revenue ($M a month)', nil, 'Quarter', 'Run-rate', 'Tokens', nil, 'chatgpt.com visits', 'ChatGPT in-app revenue']])
oq = [nq - 4, 6].min; ol = OR0 + oq - 1
put.("B#{OR0}", '=DATE(2026,3,31)'); put.("B#{OR0 + 1}:B#{ol}", "=EOMONTH(B#{OR0},3)")
put.("A#{OR0}:A#{ol}", "=\"Q\"&ROUNDUP(MONTH(B#{OR0})/3,0)&\"'\"&TEXT(B#{OR0},\"yy\")&IF(C#{OR0}=\"\",\" to date\",\"\")")
put.("C#{OR0}:C#{ol}", "=IFERROR(1/(1/SUMIFS(#{RV}!$F$4:$F$11,#{RV}!$A$4:$A$11,\"OpenAI\",#{RV}!$B$4:$B$11,B#{OR0},#{RV}!$D$4:$D$11,\"<>net (target)\")),\"\")")
{ 'D' => 'F', 'G' => 'G', 'H' => 'H' }.each { |c, m| put.("#{c}#{OR0}:#{c}#{ol}", "=#{aq.(m, OR0)}") }
put.("J#{OR0 + 1}:J#{ol}", "=A#{OR0 + 1}")
{ 'K' => 'C', 'L' => 'D', 'N' => 'G', 'O' => 'H' }.each { |c, m| put.("#{c}#{OR0 + 1}:#{c}#{ol}", "=IFERROR(#{m}#{OR0 + 1}/#{m}#{OR0}-1,\"\")") }
# ---- run-rate vs. the 28 days before it (Peter, 31-Dec: Anthropic's S-1 defines run-rate as the last 28 days of usage fees x 13 + monthly subscriptions x 12)
n = pts.size; pl = RR + n - 1
write_block(T, RR - 2, 'A', [['Anthropic run-rate vs. usage in the 28 days up to that date (dates and sources: Data_Lab_Revenue, row 31 on)', *[nil] * 8, 'Growth per month since the previous figure', nil, nil, nil, '31-Dec-25 = 1.0']])
write_block(T, RR - 1, 'A', [['Run-rate date', 'Reported run-rate ($B)', 'Tokens, prior 28 days (T)', 'Ramp price, prior 28 days ($ per 1M)', 'Tokens x price, prior 28 days ($M)', 'Run-rate per 1T tokens ($B)', nil, nil, nil, 'Run-rate date', 'Reported run-rate', 'Tokens, prior 28 days', 'Tokens x price', 'Reported run-rate', 'Tokens, prior 28 days', 'Tokens x price']])
put.("A#{RR}:A#{pl}", "=#{RV}!A33"); put.("B#{RR}:B#{pl}", "=#{RV}!B33")
put.("C#{RR}:C#{pl}", "=SUMIFS(#{DD}!$B$4:$B$3000,#{DD}!$A$4:$A$3000,\">\"&($A#{RR}-28),#{DD}!$A$4:$A$3000,\"<=\"&$A#{RR})")
put.("D#{RR}:D#{pl}", "=#{wp.("(#{DD}!$A$4:$A$3000>$A#{RR}-28)*(#{DD}!$A$4:$A$3000<=$A#{RR})")}")
put.("E#{RR}:E#{pl}", "=C#{RR}*D#{RR}"); put.("F#{RR}:F#{pl}", "=B#{RR}/C#{RR}"); put.("J#{RR}:J#{pl}", "=A#{RR}")
{ 'K' => 'B', 'L' => 'C', 'M' => 'E' }.each { |c, m| put.("#{c}#{RR + 1}:#{c}#{pl}", "=(#{m}#{RR + 1}/#{m}#{RR})^(30.4/($A#{RR + 1}-$A#{RR}))-1") }
{ 'N' => 'B', 'O' => 'C', 'P' => 'E' }.each { |c, m| put.("#{c}#{RR}:#{c}#{pl}", "=#{m}#{RR}/#{m}$#{RR}") }
j = RR + pts.count { |r| r['date'] <= '2026-07-31' } - 1 # last figure before the fall price drop
write_block(T, pl + 2, 'A', [['R-squared, through July'], ['R-squared, all dates']]); write_block(T, pl + 2, 'J', [['Correlation, through July'], ['Correlation, all dates']])
[[pl + 2, j], [pl + 3, pl]].each do |r, e|
  %w[C E].each { |c| put.("#{c}#{r}", "=RSQ($B#{RR}:$B#{e},#{c}#{RR}:#{c}#{e})") }
  %w[L M].each { |c| put.("#{c}#{r}", "=CORREL($K#{RR + 1}:$K#{e},#{c}#{RR + 1}:#{c}#{e})") }
end
nf = { "B#{QR}:B#{qlast}" => 'd-mmm-yy', "B#{OR0}:B#{ol}" => 'd-mmm-yy', "C#{QR}:C#{qlast}" => '#,##0', "D#{QR}:F#{qlast}" => '0.00', "G#{QR}:H#{qlast}" => '#,##0', "K#{QR}:P#{qlast}" => '0%',
       "L#{SR}:P#{SR + 2}" => '0.00', "L#{SR + 3}:P#{SR + 4}" => '0', "C#{OR0}:D#{ol}" => '0.0', "G#{OR0}:H#{ol}" => '#,##0', "K#{OR0}:O#{ol}" => '0%',
       "A#{RR}:A#{pl}" => 'd-mmm-yy', "J#{RR}:J#{pl}" => 'd-mmm-yy', "B#{RR}:C#{pl}" => '0.0', "D#{RR}:D#{pl}" => '0.00', "E#{RR}:F#{pl}" => '0.0', "K#{RR}:M#{pl}" => '0%', "N#{RR}:P#{pl}" => '0.0', "C#{pl + 2}:E#{pl + 3}" => '0.00', "L#{pl + 2}:M#{pl + 3}" => '0.00',
       "A#{MR}:A#{mlast}" => 'mmm-yy', "B#{MR}:C#{mlast}" => '0.00', "D#{MR}:E#{mlast}" => '#,##0', "F#{MR}:F#{mlast}" => '0.00', "G#{MR}:H#{mlast}" => '#,##0' }
nf.each { |r, x| f << "set number format of range #{q(r)} of s to #{q(x)}" }
f << 'set column width of range "A:A" of s to 18' << 'set column width of range "B:H" of s to 13' << 'set column width of range "I:I" of s to 3' << 'set column width of range "J:J" of s to 28' << 'set column width of range "K:P" of s to 13'
osa(tell("set s to worksheet #{q(T)} of wb\n" + f.join("\n") + "\ncalculate"), 'rs_fill')
[['A', 'H', QR - 1, qlast], ['J', 'P', QR - 1, SR + 4], ['A', 'H', OR0 - 1, ol], ['J', 'O', OR0 - 1, ol], ['A', 'F', RR - 1, pl + 3], ['J', 'P', RR - 1, pl + 3], ['A', 'H', MR - 1, mlast]].each { |a, z, h, l| style_table(T, a, z, h, l) }
osa(tell("set s to worksheet #{q(T)} of wb\nset name of font object of range \"A1:A3\" of s to \"Arial\"\nset font size of font object of range \"A2:A3\" of s to 9\nset font size of font object of range \"A1\" of s to 14\nset bold of font object of range \"A1\" of s to true"), 'rs_top')
osa(tell("try\ndelete chart object \"TR_runrate\" of worksheet #{q(T)} of wb\nend try\nactivate object worksheet #{q(T)} of wb\nselect range \"A1\" of worksheet #{q(T)} of wb"), 'rs_old') # replaced by the 28-day version
charts = [['TR_quarterly', 'A5', 'I25', "Anthropic: reported revenue vs. usage signals, growth on the prior quarter", "$J$#{QR + 1}:$J$#{qlast}", %w[K L M N], QR - 1, QR + 1, qlast, 'column clustered', '0%', nil],
          ['TR_runrate28', 'J5', 'P25', 'Anthropic: reported run-rate vs. usage in the prior 28 days (31-Dec-25 = 1.0)', "$J$#{RR}:$J$#{pl}", %w[N O P], RR - 1, RR, pl, 'line chart', '0', 'd-mmm-yy']]
charts.each do |name, tl, br, title, cats, cols, h, a, z, type, fmt, cf|
  has = osa(tell("try\nif (count of series of chart of chart object #{q(name)} of worksheet #{q(T)} of wb) is #{cols.size} then return \"yes\"\nend try\nreturn \"no\""), 'rs_has').strip
  if has == 'yes'
    osa(tell("set ch to chart of chart object #{q(name)} of worksheet #{q(T)} of wb\n" + cols.each_with_index.map { |c, i| "set series values of series #{i + 1} of ch to \"='#{T}'!$#{c}$#{a}:$#{c}$#{z}\"\nset xvalues of series #{i + 1} of ch to \"='#{T}'!#{cats}\"" }.join("\n")), 'rs_ext')
  else
    mk_chart(T, name, tl, br, title, cats, cols.each_with_index.map { |c, i| ["='#{T}'!$#{c}$#{h}", "$#{c}$#{a}:$#{c}$#{z}", [CPAL[1], CPAL[0], CPAL[2], CPAL[4]][i]] }, type: type, fmt: fmt, catfmt: cf, gap: 80)
  end
end
# ---- revenue vs. usage, level on level (Peter's scatter, 31-Dec, and the same with tokens x price); only quarters with reported revenue
nr = [TU.read_csv(%q(../inputs/anthropic_quarterly_revenue_sec)).size, nq].min
rl = QR + nr - 1
write_block(T, QR - 2, 'R', [['Level on level: quarterly revenue vs. usage in the same quarter']])
write_block(T, QR - 1, 'R', [['Quarter', 'Reported revenue ($M)', 'Tokens (T a week)', 'Total tokens in the quarter (T)', 'Tokens x price ($M a week)']])
write_block(T, SR, 'R', [['R-squared with revenue']]); write_block(T, SR + 2, 'R', [["Growth on the prior quarter, Q4'25 on (Peter: OpenRouter was too small before Q3'25)"], ['Correlation with revenue growth, tokens'], ['Correlation with revenue growth, tokens x price']])
osa(tell("set s to worksheet #{q(T)} of wb\nset formula of range \"V#{SR + 3}\" of s to \"=CORREL(K#{QR + 3}:K#{rl},L#{QR + 3}:L#{rl})\"\nset formula of range \"V#{SR + 4}\" of s to \"=CORREL(K#{QR + 3}:K#{rl},M#{QR + 3}:M#{rl})\"\nset number format of range \"V#{SR + 3}:V#{SR + 4}\" of s to \"0.00\"\nset name of font object of range \"R#{SR + 2}:V#{SR + 4}\" of s to \"Arial\"\nset font size of font object of range \"R#{SR + 2}:V#{SR + 4}\" of s to 9"), 'rs_corr4')
g = ["set formula of range \"R#{QR}:R#{rl}\" of s to \"=A#{QR}\"", "set formula of range \"S#{QR}:S#{rl}\" of s to \"=C#{QR}\"", "set formula of range \"T#{QR}:T#{rl}\" of s to \"=D#{QR}\"",
     "set formula of range \"U#{QR}:U#{rl}\" of s to #{q("=SUMIFS(#{DD}!$B$4:$B$3000,#{DD}!$A$4:$A$3000,\">=\"&EDATE($B#{QR}+1,-3),#{DD}!$A$4:$A$3000,\"<=\"&$B#{QR})")}", "set formula of range \"V#{QR}:V#{rl}\" of s to \"=F#{QR}\""]
%w[T U V].each { |c| g << "set formula of range \"#{c}#{SR}\" of s to \"=RSQ($S#{QR}:$S#{rl},#{c}#{QR}:#{c}#{rl})\"" }
g << "set number format of range \"S#{QR}:S#{rl}\" of s to \"#,##0\"" << "set number format of range \"T#{QR}:V#{rl}\" of s to \"0.00\"" << "set number format of range \"T#{SR}:V#{SR}\" of s to \"0.00\"" << 'set column width of range "R:R" of s to 22' << 'set column width of range "S:AB" of s to 13'
osa(tell("set s to worksheet #{q(T)} of wb\n" + g.join("\n") + "\ncalculate"), 'rs_lvl')
style_table(T, 'R', 'V', QR - 1, SR)
[['TR_scatter_tokens', 'R5', 'W25', 'Anthropic: quarterly revenue vs. tokens a week', 'T', 'Tokens (T a week)'],
 ['TR_scatter_pxq', 'W5', 'AC25', 'Anthropic: quarterly revenue vs. tokens x price a week', 'V', 'Tokens x price ($M a week)'],
 ['TR_scatter_growth', 'X27', 'AD47', "Anthropic: growth on the prior quarter, revenue vs. tokens (Q4'25 on)", 'L', 'Tokens a week, growth', 'K', QR + 3, 'Reported revenue, growth']].each do |name, tl, br, title, c, yt, xc = 'S', r0 = QR, xt = 'Reported quarterly revenue ($M)'|
  has = osa(tell("try\nif (count of series of chart of chart object #{q(name)} of worksheet #{q(T)} of wb) is 1 then return \"yes\"\nend try\nreturn \"no\""), 'rs_has2').strip
  if has == 'yes'
    osa(tell("set ch to chart of chart object #{q(name)} of worksheet #{q(T)} of wb\nset xvalues of series 1 of ch to \"='#{T}'!$#{xc}$#{r0}:$#{xc}$#{rl}\"\nset series values of series 1 of ch to \"='#{T}'!$#{c}$#{r0}:$#{c}$#{rl}\""), 'rs_ext2')
  else
    osa(%(tell application "Microsoft Excel"\nactivate object worksheet "#{T}" of workbook "#{WB}"\nselect range "A1" of worksheet "#{T}" of workbook "#{WB}"\nend tell), 'rs_act') # Excel refuses new series unless the tab is active
    osa(tell(<<~AS), "chart_#{name}")
      set ws to worksheet #{q(T)} of wb
      try
        delete chart object #{q(name)} of ws
      end try
      set l to left position of range "#{tl}" of ws
      set t to top of range "#{tl}" of ws
      set co to make new chart object at end of ws with properties {left position:l, top:t, width:((left position of range "#{br}" of ws) - l - 6), height:((top of range "#{br}" of ws) - t - 6)}
      set name of co to #{q(name)}
      set ch to chart of co
      repeat while (count of series of ch) > 0
        delete series 1 of ch
      end repeat
      set chart type of ch to xyscatter
      make new series at end of ch with properties {name:"='#{T}'!$#{c}$#{QR - 1}", series values:"='#{T}'!$#{c}$#{r0}:$#{c}$#{rl}", xvalues:"='#{T}'!$#{xc}$#{r0}:$#{xc}$#{rl}"}
      set chart type of ch to xyscatter
      set marker style of series 1 of ch to marker style circle
      set marker size of series 1 of ch to 7
      set marker background color of series 1 of ch to {30, 155, 215}
      set marker foreground color of series 1 of ch to {30, 155, 215}
      set tr to make new trendline at end of series 1 of ch with properties {trendline type:linear}
      set cx to (get axis ch axis type category axis which axis primary axis)
      set vx to (get axis ch axis type value axis which axis primary axis)
      set has major gridlines of vx to false
      set has major gridlines of cx to false
      set number format of tick labels of cx to #{q(xc == "K" ? "0%" : "#,##0")}
      set number format of tick labels of vx to #{q(xc == "K" ? "0%" : "0")}
      set has title of cx to true
      set caption of axis title of cx to #{q(xt)}
      set has title of vx to true
      set caption of axis title of vx to #{q(yt)}
      set has title of ch to true
      set caption of chart title of ch to #{q(title)}
      set has legend of ch to false
      set name of font object of chart area object of ch to "Arial"
      set font size of font object of chart area object of ch to 8
      set font size of font object of chart title of ch to 9.6
      set bold of font object of chart title of ch to false
      try
        set line style of border of chart area object of ch to line style none
      end try
    AS
  end
end
osa(tell("set ch to chart of chart object \"TR_scatter_growth\" of worksheet #{q(T)} of wb\nset number format of tick labels of (get axis ch axis type category axis which axis primary axis) to \"0%\"\nset number format of tick labels of (get axis ch axis type value axis which axis primary axis) to \"0%\""), 'rs_pct')
# ---- the same with OpenRouter's own price (Peter, 31-Dec), from Q4'25: no cached share is known before
q0 = QR + 3; p0 = 52; pz = p0 + qlast - q0; dd = ->(c) { "#{DD}!$#{c}$4:$#{c}$3000" }
write_block(T, p0 - 2, 'R', [["Anthropic priced with OpenRouter's own price (estimate, tied to OpenRouter's published $2.72 in January and $0.82 in November). Totals are summed by day; the latest quarter is scaled up to its full length", *[nil] * 4, 'Growth on the prior quarter']])
write_block(T, p0 - 1, 'R', [['Quarter', 'Quarter ends', 'Total tokens in the quarter (T)', 'OpenRouter price per 1M ($)', 'Total tokens x OpenRouter price ($M)', 'Reported revenue', 'Total tokens', 'Total tokens x OpenRouter price', 'Tokens x Ramp price']])
g = []; pf = ->(c, x) { g << "set formula of range #{q(c)} of s to #{q(x)}" }
pf.("R#{p0}:R#{pz}", "=A#{q0}"); pf.("S#{p0}:S#{pz}", "=B#{q0}"); inq = "(#{dd.('A')}>=EDATE($S#{p0}+1,-3))*(#{dd.('A')}<=$S#{p0})"
pf.("T#{p0}:T#{pz}", "=SUMIFS(#{dd.('B')},#{dd.('A')},\">=\"&EDATE($S#{p0}+1,-3),#{dd.('A')},\"<=\"&$S#{p0})*($S#{p0}+1-EDATE($S#{p0}+1,-3))/COUNTIFS(#{dd.('A')},\">=\"&EDATE($S#{p0}+1,-3),#{dd.('A')},\"<=\"&$S#{p0},#{dd.('B')},\">0\")")
pf.("U#{p0}:U#{pz}", "=SUMPRODUCT(#{inq},#{dd.('B')},#{dd.('D')})/SUMPRODUCT(#{inq}*(#{dd.('D')}>0),#{dd.('B')})")
pf.("V#{p0}:V#{pz}", "=T#{p0}*U#{p0}")
pf.("W#{p0 + 1}:W#{pz}", "=K#{q0 + 1}"); pf.("X#{p0 + 1}:X#{pz}", "=T#{p0 + 1}/T#{p0}-1"); pf.("Y#{p0 + 1}:Y#{pz}", "=V#{p0 + 1}/V#{p0}-1"); pf.("Z#{p0 + 1}:Z#{pz}", "=M#{q0 + 1}")
lr = p0 + (rl - q0) # last quarter with reported revenue; the line through the quarters from Q1'26 gives the next one
write_block(T, pz + 2, 'R', [['Revenue the line through the reported quarters implies for the next quarter ($B; three points, not a forecast)']])
%w[X Y Z].each { |c| pf.("#{c}#{pz + 2}", "=C#{rl}*(1+FORECAST(#{c}#{lr + 1},$W#{p0 + 1}:$W#{lr},#{c}#{p0 + 1}:#{c}#{lr}))/1000") } if pz > lr
{ "S#{p0}:S#{pz}" => 'd-mmm-yy', "T#{p0}:T#{pz}" => '0.0', "U#{p0}:U#{pz}" => '0.00', "V#{p0}:V#{pz}" => '0.0', "W#{p0}:Z#{pz}" => '0%', "X#{pz + 2}:Z#{pz + 2}" => '0.0' }.each { |a, x| g << "set number format of range #{q(a)} of s to #{q(x)}" }
osa(tell("set s to worksheet #{q(T)} of wb\n" + g.join("\n") + "\ncalculate"), 'rs_orprice')
style_table(T, 'R', 'Z', p0 - 1, pz)
osa(tell("set s to worksheet #{q(T)} of wb\nset name of font object of range \"R#{pz + 2}:Z#{pz + 2}\" of s to \"Arial\"\nset font size of font object of range \"R#{pz + 2}:Z#{pz + 2}\" of s to 9\nset bold of font object of range \"R#{p0 - 2}:Z#{p0 - 2}\" of s to true\nset name of font object of range \"R#{p0 - 2}:Z#{p0 - 2}\" of s to \"Arial\"\nset font size of font object of range \"R#{p0 - 2}:Z#{p0 - 2}\" of s to 9\nset column width of range \"W:Z\" of s to 13"), 'rs_orfmt')
# ---- Peter's smoothed Ramp price, regression and Q4 estimate (v16 copy, 31-Dec-2026): 13 monthly prices typed by Peter, kept beside Ramp's own (column C stays as published)
smooth = { '2025-02' => 1.25, '2025-04' => 1.5, '2025-05' => 1.68, '2025-06' => 1.85, '2025-08' => 1.5, '2025-09' => 1.35, '2025-12' => 1.05, '2026-01' => 1.05, '2026-02' => 1.1, '2026-03' => 1.1, '2026-04' => 1.09, '2026-05' => 1.06, '2026-06' => 1.02 }
err = { "Q4'26" => 0.02 } # Peter's error for a quarter not reported yet; without one, no estimate is shown
S0 = 67; sz = S0 + nq - 1; g = []; pf = ->(c, x) { g << "set formula of range #{q(c)} of s to #{q(x)}" }
write_block(T, MR - 1, 'J', [["Ramp price smoothed by Peter ($; blue = Peter's figure)", 'Tokens x smoothed price ($M a week)']])
pf.("J#{MR}:J#{mlast}", "=C#{MR}"); pf.("K#{MR}:K#{mlast}", "=IFERROR(B#{MR}*J#{MR},\"\")")
smooth.each { |m, v| r = MR + (m[0, 4].to_i - 2025) * 12 + m[5, 2].to_i - 1; g << "set value of range \"J#{r}\" of s to #{v}" }
write_block(T, S0 - 2, 'R', [["Peter's regression: reported revenue growth vs. growth in total tokens x the smoothed Ramp price (monthly prices in column J, row #{MR} on). The quarter in blue italics is Peter's estimate, not reported"]])
write_block(T, S0 - 1, 'R', [['Quarter', 'Reported revenue ($M)', 'Reported revenue, growth', 'Total tokens in the quarter (T)', 'Smoothed Ramp price per 1M ($)', 'Total tokens x smoothed price ($M)', 'Total tokens, growth', 'Total tokens x smoothed price, growth', 'Error']])
pf.("R#{S0}:R#{sz}", "=A#{QR}"); pf.("S#{S0}:S#{sz}", "=C#{QR}")
pf.("U#{S0}:U#{sz}", "=SUMIFS(#{dd.('B')},#{dd.('A')},\">=\"&EDATE($B#{QR}+1,-3),#{dd.('A')},\"<=\"&$B#{QR})")
mq = "(#{mcol.('A')}>=EDATE($B#{QR}+1,-3))*(#{mcol.('A')}<=$B#{QR})"
pf.("V#{S0}:V#{sz}", "=IFERROR(SUMPRODUCT(#{mq},#{mcol.('B')},#{mcol.('J')})/SUMPRODUCT(#{mq},#{mcol.('B')}),\"\")")
pf.("W#{S0}:W#{sz}", "=IFERROR(U#{S0}*V#{S0},\"\")")
{ 'T' => 'S', 'X' => 'U', 'Y' => 'W' }.each { |c, m| pf.("#{c}#{S0 + 1}:#{c}#{sz}", "=IFERROR(#{m}#{S0 + 1}/#{m}#{S0}-1,\"\")") }
# Peter's line (fitted on Q4'25 to Q3'26), the error by quarter (Peter's formula, with its 0.1) and the estimate for the first quarter not reported yet
write_block(T, 79, 'R', [['Slope'], ['Intercept']]); pf.("S79", "=SLOPE($T$#{S0 + 3}:$T$#{S0 + 6},$Y$#{S0 + 3}:$Y$#{S0 + 6})"); pf.("S80", "=INTERCEPT($T$#{S0 + 3}:$T$#{S0 + 6},$Y$#{S0 + 3}:$Y$#{S0 + 6})")
lp = rl - QR + S0; pf.("Z#{S0 + 1}:Z#{lp}", "=T#{S0 + 1}-($S$79*Y#{S0 + 1}+$S$80-0.1)")
ny = 2025 + (rl + 1 - QR) / 4; e = err["Q#{(rl + 1 - QR) % 4 + 1}'#{ny - 2000}"]; le = e && lp < sz ? lp + 1 : lp
if le > lp
  g << "set value of range \"Z#{le}\" of s to #{e}"; pf.("T#{le}", "=$S$79*Y#{le}+$S$80+Z#{le}"); pf.("S#{le}", "=S#{lp}*(1+T#{le})")
end
{ "Z#{S0}:Z#{sz}" => '0%', 'S79:S80' => '0.00', "J#{MR}:K#{mlast}" => '0.00', "S#{S0}:S#{sz}" => '#,##0', "U#{S0}:U#{sz}" => '0.0', "V#{S0}:V#{sz}" => '0.00', "W#{S0}:W#{sz}" => '0.0', "T#{S0}:T#{sz}" => '0%', "X#{S0}:Y#{sz}" => '0%' }.each { |a, x| g << "set number format of range #{q(a)} of s to #{q(x)}" }
osa(tell("set s to worksheet #{q(T)} of wb\n" + g.join("\n") + "\ncalculate"), 'rs_peter')
style_table(T, 'J', 'K', MR - 1, mlast); style_table(T, 'R', 'Z', S0 - 1, sz)
osa(tell("set s to worksheet #{q(T)} of wb\n" + smooth.keys.map { |m| "set color of font object of range \"J#{MR + (m[0, 4].to_i - 2025) * 12 + m[5, 2].to_i - 1}\" of s to {0, 0, 255}" }.join("\n") +
  "\nset name of font object of range \"R79:S80\" of s to \"Arial\"\nset font size of font object of range \"R79:S80\" of s to 9" +
  (le > lp ? "\nset color of font object of range \"S#{le}:T#{le}\" of s to {0, 0, 255}\nset italic of font object of range \"S#{le}:T#{le}\" of s to true\nset color of font object of range \"Z#{le}\" of s to {0, 0, 255}" : '') +
  "\nset bold of font object of range \"R#{S0 - 2}\" of s to true\nset name of font object of range \"R#{S0 - 2}\" of s to \"Arial\"\nset font size of font object of range \"R#{S0 - 2}\" of s to 9"), 'rs_peterfmt')
# Peter's working beside the daily data (E:F tokens x Ramp and x OpenRouter price from Q4'25, G:K quarter sums), as Peter typed it; the tab is cleared on every run
dl = tok.size + 3; h = ["set s to worksheet \"Data_Anthropic_Daily\" of wb", "set formula of range \"E275:F#{dl}\" of s to \"=C275*$B275\""]
[[723, 4, 93], [724, 94, 183], [725, 184, 274], [726, 275, 366], [727, 367, 456], [728, 457, 547], [729, 548, 639], [730, 640, 731]].each { |r, a, z| h << "set formula of range \"G#{r}:#{r < 726 ? 'G' : 'K'}#{r}\" of s to \"=SUM(B#{a}:B#{z})\"" }
osa(tell(h.join("\n")), 'rs_peterdaily')
# Peter's five charts (v16): named and moved clear of the tables once (two rows of two; prices beside the monthly table), then only their ranges follow the table (hand edits stay)
[['Chart 9', 'PW_growth_pxq', 81, nil, 'Y', 'T', S0 + 1, lp], ['Chart 8', 'PW_growth_tokens', 81, 'PW_growth_pxq', 'X', 'T', S0 + 2, lp], ['Chart 11', 'PW_level_pxq', 99, nil, 'S', 'W', S0 + 1, le],
 ['Chart 13', 'PW_error', 99, 'PW_level_pxq', 'R', 'Z', S0 + 1, le], ['Chart 12', 'PW_ramp_price', MR, :side, 'A', 'J', MR, mlast]].each do |old, name, row, beside, xc, c, a, z|
  left = beside.is_a?(String) ? "(left position of chart object #{q(beside)} of s) + (width of chart object #{q(beside)} of s) + 12" : "left position of range \"#{beside ? 'M' : 'R'}#{row}\" of s"
  osa(tell(<<~AS), "peter_#{name}")
    set s to worksheet #{q(T)} of wb
    try
      set co to chart object #{q(old)} of s
      set name of co to #{q(name)}
      set left position of co to #{left}
      set top of co to (top of range "A#{row}" of s)
    end try
    try
      set ch to chart of chart object #{q(name)} of s
      set series values of series 1 of ch to "='#{T}'!$#{c}$#{a}:$#{c}$#{z}"
      set xvalues of series 1 of ch to "='#{T}'!$#{xc}$#{a}:$#{xc}$#{z}"
    end try
  AS
end
LOG << [T, 'whole tab', 'Lab revenue vs. tokens, tokens x price, web visits and app revenue']
osa(tell("calculate\nactivate object worksheet \"Weekly Summary\" of wb\nsave wb"), 'rs_save')
puts osa(tell("set s to worksheet #{q(T)} of wb\nset o to \"\"\nrepeat with r from #{QR - 1} to #{mlast}\nset l to \"\"\nrepeat with c from 1 to 16\nset l to l & (string value of cell r of column c of s) & \"|\"\nend repeat\nset o to o & r & \": \" & l & linefeed\nend repeat\nreturn o"), 'rs_show') if ENV['SHOW']
