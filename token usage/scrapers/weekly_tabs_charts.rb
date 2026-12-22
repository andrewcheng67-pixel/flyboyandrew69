# Layout, side tables and charts of the four weekly tabs. Loaded by load_weekly_tabs.rb --rebuild only.
PAL = [[30, 155, 215], [31, 73, 125], [28, 216, 192], [14, 108, 96], [140, 140, 140], [67, 55, 125], [165, 215, 239], [160, 176, 203], [201, 201, 201]].freeze
CTY = { col: 'column clustered', stack: 'column stacked', line: 'line chart', bar: 'bar clustered' }.freeze
TITLES = {
  SUM => ['Weekly summary: total tokens, top labs open and closed, requests, price', 'Source: OpenRouter; State of AI 2026 (price). Complete Mon-Sun weeks. Stealth = unnamed test models whose weights are unknown. n/l = not listed by OpenRouter that week. Price series ends 23-Nov.'],
  DRV => ['Open vs. closed-weight drivers: requests, tokens per request, caching, tool calls', 'Source: OpenRouter per-model feed, all models, from 18-May-2026. Summer = Jun-Aug 2026. TypeSafe = classifier models with many tiny requests; excluded line blank 14-Sep to 2-Nov (feed incomplete). This feed counts stealth models as closed and misses most of Meta Muse Ember 1.1 (December); share of tokens is from Weekly Summary.'],
  COD => ['Coding split: Claude Code vs. Codex, what else grew at OpenAI and Anthropic, other coding tools', 'Source: OpenRouter app rankings and per-model data; State of AI 2026. Coding vs. other is an estimate: each lab\'s share of programming tokens x all coding-tool tokens (4-week average), to 23-Nov.'],
  PRI => ['Price and spend: does cheaper usage raise or lower total spend, and what does a request cost?', 'Source: OpenRouter State of AI 2026 (paid tokens only, to 23-Nov-2026), Bernstein analysis. Dollars per request = average paid price x average tokens per request; an estimate, because free models have no price.']
}.freeze
TSC = (i = csv.headers.index('TypeSafe tokens') + 1; "$#{cn(i)}$4:$#{cn(i)}$400") # column on the drivers data tab
SIDE = {} # sheet => first side-table column number
[SUM, DRV, COD, PRI].each { |s| SIDE[s] = COLS[s].size + 2 }

# ---------- sheets, headers, data ----------
[SUM, DRV, COD, PRI].each do |s|
  osa(tell("set display alerts to false\ntry\ndelete worksheet #{q(s)} of wb\nend try\nset ws to make new worksheet at end of wb\nset name of ws to #{q(s)}"), "wt_new_#{s}")
end
[SUM, DRV, COD, PRI].each do |s| # all four must exist before formulas refer to each other
  w = COLS[s].size; h = R0[s] - 1
  write_block(s, 1, 'A', [[TITLES[s][0]], [TITLES[s][1]]])
  groups = COLS[s].each_with_index.map { |c, i| i.zero? || COLS[s][i - 1][0] != c[0] ? c[0] : nil }
  write_block(s, h - 1, 'A', [groups]); write_block(s, h, 'A', [COLS[s].map { |c| c[1] }])
  fill.(s, R0[s], LASTROW[s])
end

# ---------- side tables ----------
cellf = {} # [sheet, cell] => formula or value
put = ->(s, r, c, v) { cellf[[s, "#{cn(c)}#{r}"]] = v }
col = ->(s, h, g = nil) { cn(COLS[s].index { |x| x[1] == h && (g.nil? || x[0].start_with?(g)) } + 1) }
rngc = ->(s, c) { "'#{s}'!$#{c}$#{R0[s]}:$#{c}$400" }
nfmt = []
# periods: weeks starting in the window
avgp = ->(s, c, a, b) { "SUMIFS(#{rngc.(s, c)},#{rngc.(s, 'A')},\">=\"&#{a},#{rngc.(s, 'A')},\"<=\"&#{b})/COUNTIFS(#{rngc.(s, 'A')},\">=\"&#{a},#{rngc.(s, 'A')},\"<=\"&#{b})" }
r = R0[SUM]; k = SIDE[SUM]; pr = r + 12
pabs = (0..3).map { |i| "'#{SUM}'!$#{cn(k + 1)}$#{pr + i}" }
['Text requests per week', 'Jun-Aug avg (M)', 'Nov avg (M)', 'Change (M)', 'Growth', 'Share of increase'].each_with_index { |h, i| put.(SUM, r - 1, k + i, h) }
labs = ['OpenAI', 'Anthropic', 'Google', 'DeepSeek', 'Z.ai', 'Tencent', 'Others', 'Total']
labs.each_with_index do |l, i|
  c = col.(SUM, l, 'Text requests'); y = r + i + (l == 'Total' ? 1 : 0) # blank row above totals: the daily chart catch-up stops there
  put.(SUM, y, k, l); put.(SUM, y, k + 1, "=#{avgp.(SUM, c, pabs[0], pabs[1])}"); put.(SUM, y, k + 2, "=#{avgp.(SUM, c, pabs[2], pabs[3])}")
  put.(SUM, y, k + 3, "=#{cn(k + 2)}#{y}-#{cn(k + 1)}#{y}"); put.(SUM, y, k + 4, "=IFERROR(#{cn(k + 2)}#{y}/#{cn(k + 1)}#{y}-1,\"n/a\")"); put.(SUM, y, k + 5, "=#{cn(k + 3)}#{y}/#{cn(k + 3)}$#{r + 8}")
end
nfmt << [SUM, "#{cn(k + 1)}#{r}:#{cn(k + 3)}#{r + 8}", '#,##0'] << [SUM, "#{cn(k + 4)}#{r}:#{cn(k + 5)}#{r + 8}", '0%']
put.(SUM, pr - 1, k, 'Periods used for all summer vs. November tables (weeks starting)')
[['Summer, first week', '2026-06-01'], ['Summer, last week', '2026-08-24'], ['November, first week', '2026-11-02'], ['November, last week', '2026-11-23']].each_with_index { |(l, d), i| put.(SUM, pr + i, k, l); put.(SUM, pr + i, k + 1, serial(d)) }
nfmt << [SUM, "#{cn(k + 1)}#{pr}:#{cn(k + 1)}#{pr + 3}", 'd-mmm-yy']
EVENTS = [ # week, label on the chart, largest moves vs. 4 weeks earlier (OpenRouter official per-model dataset, T per week)
  ['2026-02-16', 'MiniMax M2.5, Kimi K2.5', 'MiniMax M2.5 +2.6T, Kimi K2.5 +1.0T, GLM-5 +0.8T, Claude Opus 4.6 +0.6T'],
  ['2026-03-30', 'Qwen 3.6 Plus, MiMo V2 Pro', 'Qwen 3.6 Plus +6.2T incl. preview, MiMo V2 Pro +3.1T, MiniMax M2.7 +1.2T'],
  ['2026-04-27', 'Qwen and MiMo fade', 'Qwen 3.6 Plus -4.4T, MiMo V2 Pro -3.0T; Tencent HY3 preview +3.0T'],
  ['2026-06-08', 'MiniMax M3, MiMo V2.5, DeepSeek V4', 'MiniMax M3 +4.3T, MiMo V2.5 +3.6T, DeepSeek V4 Flash +2.3T'],
  ['2026-08-24', 'Stealth model, DeepSeek V4, GLM-5.3, GPT-5.6 Luna', 'Ox Alpha (stealth) +15.7T, DeepSeek V4 Flash +9.0T, GLM-5.3 Flash +6.2T, GPT-5.6 Luna +5.8T'],
  ['2026-10-26', 'Stealth model ends', 'Space Bunny Alpha (stealth) -38.7T; DeepSeek V4.1 Flash +37.3T'],
  ['2026-11-16', 'Tencent HY4 Flash launch', 'Tencent HY4 Flash +109.5T, DeepSeek V4.1 Flash +28.8T'],
  ['2026-12-14', 'Laps HY4 spike; DeepSeek +92T', 'Tencent HY4 Flash -103.2T; DeepSeek V4.1 Flash +92.0T, Muse Ember 1.1 +13.2T']
].freeze
e0 = pr + 7
['Peaks and dips: week starting', 'MoM growth', 'Largest model moves vs. 4 weeks earlier'].each_with_index { |h, i| put.(SUM, e0 - 1, k + i, h) }
EVENTS.each_with_index do |(d, l, m), i|
  y = e0 + i; put.(SUM, y, k, serial(d)); put.(SUM, y, k + 1, "=INDEX(#{rngc.(SUM, 'D')},MATCH(#{cn(k)}#{y},#{rngc.(SUM, 'A')},0))"); put.(SUM, y, k + 2, m)
  put.(SUM, R0[SUM] + (Date.parse(d) - Date.parse(FIRST[SUM])).to_i / 7, 5, l)
end
nfmt << [SUM, "#{cn(k)}#{e0}:#{cn(k)}#{e0 + 7}", 'd-mmm-yy'] << [SUM, "#{cn(k + 1)}#{e0}:#{cn(k + 1)}#{e0 + 7}", '0%']

r = R0[DRV]; k = SIDE[DRV]
sumd = ->(c, a, b) { "SUMIFS('#{OC}'!$#{c}$5:$#{c}$1500,'#{OC}'!$A$5:$A$1500,\">=\"&DATE(2026,#{a},1),'#{OC}'!$A$5:$A$1500,\"<=\"&DATE(2026,#{b + 1},0))" }
['Average request (K tokens)', 'Fresh input', 'Cached input', 'Reasoning', 'Visible output', 'Total', 'Cached share of input'].each_with_index { |h, i| put.(DRV, r - 1, k + i, h) }
[['Closed, Jun-Aug', %w[B E D C G], 6, 8], ['Closed, Nov', %w[B E D C G], 11, 11], ['Open, Jun-Aug', %w[J M L K O], 6, 8], ['Open, Nov', %w[J M L K O], 11, 11]].each_with_index do |(l, (inp, cac, rea, out, req), a, b), i|
  y = r + i; den = "#{sumd.(req, a, b)}/1000"
  put.(DRV, y, k, l); put.(DRV, y, k + 1, "=(#{sumd.(inp, a, b)}-#{sumd.(cac, a, b)})/#{den}")
  [cac, rea, out].each_with_index { |c, j| put.(DRV, y, k + 2 + j, "=#{sumd.(c, a, b)}/#{den}") }
  put.(DRV, y, k + 5, "=SUM(#{cn(k + 1)}#{y}:#{cn(k + 4)}#{y})"); put.(DRV, y, k + 6, "=#{cn(k + 2)}#{y}/(#{cn(k + 1)}#{y}+#{cn(k + 2)}#{y})")
end
nfmt << [DRV, "#{cn(k + 1)}#{r}:#{cn(k + 5)}#{r + 3}", '#,##0.0'] << [DRV, "#{cn(k + 6)}#{r}:#{cn(k + 6)}#{r + 3}", '0%']
g0 = r + 7
['Change in weekly tokens, summer to November', 'Jun-Aug avg (T)', 'Nov avg (T)', 'Change (T)'].each_with_index { |h, i| put.(DRV, g0 - 1, k + i, h) }
gl = [['DeepSeek', 'Open'], ['Tencent', 'Open'], ['Z.ai', 'Open'], ['Other open', 'Open'], ['OpenAI', 'Closed'], ['Anthropic', 'Closed'], ['Google', 'Closed'], ['Other closed', 'Closed']]
gl.each_with_index { |(l, g), i| c = col.(SUM, l, g); y = g0 + i; put.(DRV, y, k, l =~ /open|closed/ ? l : "#{l} (#{g.downcase})"); put.(DRV, y, k + 1, "=#{avgp.(SUM, c, pabs[0], pabs[1])}"); put.(DRV, y, k + 2, "=#{avgp.(SUM, c, pabs[2], pabs[3])}"); put.(DRV, y, k + 3, "=#{cn(k + 2)}#{y}-#{cn(k + 1)}#{y}") }
[['Open-weight total', 0, 3], ['Closed-weight total', 4, 7]].each_with_index { |(l, a, b), i| y = g0 + 9 + i; put.(DRV, y, k, l); (1..3).each { |j| put.(DRV, y, k + j, "=SUM(#{cn(k + j)}#{g0 + a}:#{cn(k + j)}#{g0 + b})") } }
put.(DRV, g0 + 11, k, 'Open minus closed'); (1..3).each { |j| put.(DRV, g0 + 11, k + j, "=#{cn(k + j)}#{g0 + 9}-#{cn(k + j)}#{g0 + 10}") }
nfmt << [DRV, "#{cn(k + 1)}#{g0}:#{cn(k + 3)}#{g0 + 11}", '#,##0.0']
q0 = g0 + 15
['Growth, summer to November', 'Requests', 'Tokens per request', 'Total tokens'].each_with_index { |h, i| put.(DRV, q0 - 1, k + i, h) }
tst = ->(a, b) { "SUMIFS('#{DR}'!#{TSC},'#{DR}'!$A$4:$A$400,\">=\"&#{a},'#{DR}'!$A$4:$A$400,\"<=\"&#{b})/COUNTIFS('#{DR}'!$A$4:$A$400,\">=\"&#{a},'#{DR}'!$A$4:$A$400,\"<=\"&#{b})/10^12" }
y = q0 + 1; put.(DRV, y, k, 'Closed excl. TypeSafe')
put.(DRV, y, k + 1, "=(#{avgp.(DRV, 'D', pabs[2], pabs[3])}-#{avgp.(DRV, 'F', pabs[2], pabs[3])})/(#{avgp.(DRV, 'D', pabs[0], pabs[1])}-#{avgp.(DRV, 'F', pabs[0], pabs[1])})-1")
put.(DRV, y, k + 3, "=(#{avgp.(DRV, 'B', pabs[2], pabs[3])}-#{tst.(pabs[2], pabs[3])})/(#{avgp.(DRV, 'B', pabs[0], pabs[1])}-#{tst.(pabs[0], pabs[1])})-1")
put.(DRV, y, k + 2, "=(1+#{cn(k + 3)}#{y})/(1+#{cn(k + 1)}#{y})-1")
[['Closed-weight', 'D', 'B'], ['Open-weight', 'E', 'C']].each_with_index do |(l, rc, tc), i|
  y = q0 + (i * 2); g = ->(c) { "(#{avgp.(DRV, c, pabs[2], pabs[3])})/(#{avgp.(DRV, c, pabs[0], pabs[1])})" }
  put.(DRV, y, k, l); put.(DRV, y, k + 1, "=#{g.(rc)}-1"); put.(DRV, y, k + 3, "=#{g.(tc)}-1"); put.(DRV, y, k + 2, "=(1+#{cn(k + 3)}#{y})/(1+#{cn(k + 1)}#{y})-1")
end
nfmt << [DRV, "#{cn(k + 1)}#{q0}:#{cn(k + 3)}#{q0 + 2}", '0%']

r = R0[COD]; k = SIDE[COD]
['Average tokens per week (T)', 'Jun-Aug', 'Nov', 'Last 4 weeks', 'Change, summer to Nov', 'Change, Nov to last 4 weeks'].each_with_index { |h, i| put.(COD, r - 1, k + i, h) }
lw = "MAX(#{rngc.(COD, 'A')})"
(COLS[COD][12..18] + [COLS[COD][1], COLS[COD][2]] + COLS[COD][19..26]).each_with_index do |c, i|
  l = cn(COLS[COD].index(c) + 1); y = r + i
  put.(COD, y, k, c[1].sub(' tokens (T)', '')); put.(COD, y, k + 1, "=#{avgp.(COD, l, pabs[0], pabs[1])}"); put.(COD, y, k + 2, "=#{avgp.(COD, l, pabs[2], pabs[3])}"); put.(COD, y, k + 3, "=#{avgp.(COD, l, "(#{lw}-21)", lw)}")
  put.(COD, y, k + 4, "=#{cn(k + 2)}#{y}-#{cn(k + 1)}#{y}"); put.(COD, y, k + 5, "=#{cn(k + 3)}#{y}-#{cn(k + 2)}#{y}")
end
nfmt << [COD, "#{cn(k + 1)}#{r}:#{cn(k + 5)}#{r + 16}", '#,##0.0']

r = R0[PRI]; k = SIDE[PRI]
['Does cheaper usage raise spend?', 'From', 'To', 'Paid tokens (index)', 'Spend (index)', 'Price (spend / tokens)', 'Price change', 'Token growth needed to break even', 'Actual token growth', 'Spend change'].each_with_index { |h, i| put.(PRI, r - 1, k + i, h) }
per = [%w[Q1 2026-01-05 2026-03-31], %w[Q2 2026-04-01 2026-06-30], %w[Q3 2026-07-01 2026-09-30], ['Q4 to 23-Nov', '2026-10-01', '2026-11-23']]
mon = (1..11).map { |m| [Date.new(2026, m, 1).strftime('%b'), "2026-#{m}-1", m == 11 ? '2026-11-23' : Date.new(2026, m, -1).iso8601] }
jev = lambda do |list, y0|
  list.each_with_index do |(l, a, b), i|
    y = y0 + i; c = ->(j) { "#{cn(k + j)}#{y}" }; p = ->(j) { "#{cn(k + j)}#{y - 1}" }
    put.(PRI, y, k, l); put.(PRI, y, k + 1, serial(a)); put.(PRI, y, k + 2, serial(b))
    { 3 => 'B', 4 => 'C' }.each { |j, cc| put.(PRI, y, k + j, "=AVERAGEIFS(#{rngc.(PRI, cc)},#{rngc.(PRI, 'A')},\">=\"&#{c.(1)},#{rngc.(PRI, 'A')},\"<=\"&#{c.(2)})") }
    put.(PRI, y, k + 5, "=#{c.(4)}/#{c.(3)}")
    next if i.zero?
    put.(PRI, y, k + 6, "=#{c.(5)}/#{p.(5)}-1"); put.(PRI, y, k + 7, "=IF(#{c.(6)}<0,1/(1+#{c.(6)})-1,0)"); put.(PRI, y, k + 8, "=#{c.(3)}/#{p.(3)}-1"); put.(PRI, y, k + 9, "=#{c.(4)}/#{p.(4)}-1")
  end
  z = y0 + list.size - 1
  nfmt << [PRI, "#{cn(k + 1)}#{y0}:#{cn(k + 2)}#{z}", 'd-mmm-yy'] << [PRI, "#{cn(k + 3)}#{y0}:#{cn(k + 4)}#{z}", '#,##0.0'] << [PRI, "#{cn(k + 5)}#{y0}:#{cn(k + 5)}#{z}", '0.00'] << [PRI, "#{cn(k + 6)}#{y0}:#{cn(k + 9)}#{z}", '0%']
end
jev.(per, r); jev.(mon, r + 6)
put.(PRI, r + 5, k, 'By month')

# TypeSafe requests are estimates or partial while the per-model feed had gaps (3-Sep to 2-Nov): leave those weeks blank
osa(tell("clear contents range \"O#{R0[PRI] + 36}:P#{R0[PRI] + 43}\" of worksheet #{q(PRI)} of wb\nclear contents range \"Y#{R0[DRV] + 17}:Y#{R0[DRV] + 24}\" of worksheet #{q(DRV)} of wb\nclear contents range \"I#{R0[DRV] + 17}:I#{R0[DRV] + 24}\" of worksheet #{q(DRV)} of wb"), 'wt_gap')

cellf.group_by { |(s, _), _| s }.each do |s, cs|
  cs.each_slice(60).with_index do |sl, i|
    osa(tell("set s to worksheet #{q(s)} of wb\n" + sl.map { |(_, c), v| v.is_a?(String) && v.start_with?('=') ? "set formula of range \"#{c}\" of s to #{q(v)}" : "set value of range \"#{c}\" of s to #{num(v)}" }.join("\n")), "wt_side_#{s}_#{i}")
  end
end

# ---------- formatting ----------
[SUM, DRV, COD, PRI].each do |s|
  h = R0[s] - 1; w = COLS[s].size; k = SIDE[s]
  b = ["set s to worksheet #{q(s)} of wb", "set name of font object of (range \"A1:#{cn(k + 10)}#{LASTROW[s] + 60}\" of s) to \"Arial\"", "set font size of font object of (range \"A1:#{cn(k + 10)}#{LASTROW[s] + 60}\" of s) to 9",
       'set bold of font object of range "A1" of s to true', 'set font size of font object of range "A1" of s to 13',
       "set column width of range \"A:#{cn(w)}\" of s to 12", "set column width of range \"#{cn(k)}:#{cn(k)}\" of s to 34", "set column width of range \"#{cn(k + 1)}:#{cn(k + 9)}\" of s to 13",
       "set bold of font object of range \"A#{h - 1}:#{cn(k + 10)}#{h}\" of s to true", "set wrap text of range \"A#{h}:#{cn(k + 10)}#{h}\" of s to true", "set wrap text of range \"A#{h - 1}:#{cn(w)}#{h - 1}\" of s to false",
       "set color of interior object of range \"A#{h}:#{cn(w)}#{h}\" of s to {231, 236, 245}", "set vertical alignment of range \"A#{h}:#{cn(k + 10)}#{h}\" of s to vertical alignment bottom",
       "set horizontal alignment of range \"B#{h}:#{cn(w)}#{h}\" of s to horizontal align right", "set row height of range \"3:#{h - 2}\" of s to 15"]
  b << 'set column width of range "E:E" of s to 42' << "set horizontal alignment of range \"E#{h}\" of s to horizontal align left" if s == SUM
  nfmt.select { |x| x[0] == s }.each { |_, rng, f| b << "set number format of range \"#{rng}\" of s to \"#{f}\"" }
  osa(tell(b.join("\n")), "wt_fmt_#{s}")
end
bold = { SUM => [pr - 1, e0 - 1], DRV => [g0 - 1, q0 - 1], PRI => [R0[PRI] + 5] }
bold.each { |s, rs| rs.each { |y| osa(tell("set bold of font object of range \"#{cn(SIDE[s])}#{y}:#{cn(SIDE[s] + 9)}#{y}\" of worksheet #{q(s)} of wb to true\nset wrap text of range \"#{cn(SIDE[s] + 1)}#{y}:#{cn(SIDE[s] + 9)}#{y}\" of worksheet #{q(s)} of wb to #{s == SUM ? 'false' : 'true'}"), 'wt_bold') } }
osa(tell("set calculation to calculation automatic\ncalculate full"), 'wt_calc')

# ---------- charts ----------
CW = 500; CH = 285
chart = lambda do |s, slot, type, title, series, o = {}|
  x = 6 + (slot[1] * (CW + 12)); y = "(top of range \"A4\" of ws) + #{slot[0] * (CH + 8)}"
  b = ["set ws to worksheet #{q(s)} of wb", "set co to make new chart object at end of ws with properties {left position:#{x}, top:#{y}, width:#{o[:w] || CW}, height:#{CH}}", 'set ch to chart of co']
  series.each { |z| b << "make new series at end of ch with properties {name:\"=#{z[:n]}\", series values:\"=#{z[:v]}\", xvalues:\"=#{z[:x]}\"}" }
  b << "set chart type of ch to #{CTY[type]}"
  series.each_with_index do |z, i|
    n = i + 1; c = z[:c] || PAL[i % PAL.size]
    if z[:y2] then b << "set axis group of series #{n} of ch to secondary axis" << "set chart type of series #{n} of ch to line chart" end
    if z[:y2] || type == :line
      b << "set weight of border of series #{n} of ch to border weight medium" << "set color of border of series #{n} of ch to {#{c.join(', ')}}"
      b << "try\nset marker style of series #{n} of ch to marker style none\nend try"
    else
      b << "set color of interior object of series #{n} of ch to {#{c.join(', ')}}"
    end
    (z[:lab] || []).each { |pt| b << "apply data labels (series point #{pt} of series #{n} of ch) with show category name without show value" }
    b << "apply data labels (series #{n} of ch) with show value" << "try\nset number format of data labels of series #{n} of ch to \"#{z[:dl]}\"\nend try" if z[:dl]
  end
  b << 'set cx to (get axis ch axis type category axis which axis primary axis)' << 'set vx to (get axis ch axis type value axis which axis primary axis)'
  b << 'set has major gridlines of vx to false' << "try\nset number format of tick labels of vx to \"#{o[:f] || '#,##0'}\"\nend try"
  b << "try\nset category type of cx to category scale\nend try" << "try\nset number format of tick labels of cx to \"d-mmm\"\nset tick label spacing of cx to #{o[:sp] || 4}\nend try" unless o[:cat]
  b << "try\nset tick label position of cx to tick label position low\nend try"
  b << "try\nset reverse plot order of cx to true\nend try" if type == :bar
  b << "try\nset scale type of vx to scale logarithmic\nend try" if o[:log]
  b << "set minimum scale of vx to #{o[:min]}" if o[:min]
  b << "set maximum scale of vx to #{o[:max]}" if o[:max]
  b << "try\nset number format of tick labels of (get axis ch axis type value axis which axis secondary axis) to \"#{o[:f2] || '0%'}\"\nset has major gridlines of (get axis ch axis type value axis which axis secondary axis) to false\nend try" if series.any? { |z| z[:y2] }
  b << "try\nset gap width of chart group 1 of ch to #{o[:gap] || 40}\nend try" unless type == :line
  b << 'set has title of ch to true' << "set caption of chart title of ch to #{q(title)}" << "set has legend of ch to #{series.size > 1}"
  b << 'set position of legend object of ch to legend position bottom' if series.size > 1
  b << 'set name of font object of chart area object of ch to "Arial"' << 'set font size of font object of chart area object of ch to 8' << 'set font size of font object of chart title of ch to 9.6' << 'set bold of font object of chart title of ch to false'
  b << "try\nset line style of border of chart area object of ch to line style none\nend try"
  osa(tell(b.join("\n")), "wt_ch_#{s}_#{slot.join}")
end
ser = lambda do |s, c, o = {}| # weekly series: column c of sheet s
  a = o[:from] ? R0[s] + (Date.parse(o[:from]) - Date.parse(FIRST[s])).to_i / 7 : R0[s]; z = o[:to] ? R0[s] + (Date.parse(o[:to]) - Date.parse(FIRST[s])).to_i / 7 : LASTROW[s]
  { n: "'#{s}'!$#{c}$#{R0[s] - 1}", v: "'#{s}'!$#{c}$#{a}:$#{c}$#{z}", x: "'#{s}'!$#{o[:xc] || 'A'}$#{a}:$#{o[:xc] || 'A'}$#{z}" }.merge(o)
end
tab = ->(s, hr, a, z, xc, c, o = {}) { { n: "'#{s}'!$#{cn(c)}$#{hr}", v: "'#{s}'!$#{cn(c)}$#{a}:$#{cn(c)}$#{z}", x: "'#{s}'!$#{cn(xc)}$#{a}:$#{cn(xc)}$#{z}" }.merge(o) }

pts = EVENTS.select { |d, _, _| d <= LASTW }.map { |d, _, _| (Date.parse(d) - Date.parse(FIRST[SUM])).to_i / 7 + 1 }
chart.(SUM, [0, 0], :col, 'Weekly tokens on OpenRouter (T) and month-over-month growth, with the models behind each peak and dip', [ser.(SUM, 'B', c: PAL[6]), ser.(SUM, 'D', c: PAL[1], y2: true, xc: 'E', lab: pts)], w: 2 * CW + 12, sp: 2)
chart.(SUM, [1, 0], :stack, 'Weekly tokens by lab: top 3 closed, top 3 open and the rest (T)', ('F'..'N').map.with_index { |c, i| ser.(SUM, c, c: [PAL[1], PAL[5], PAL[7], PAL[8], PAL[0], PAL[2], PAL[3], PAL[6], PAL[4]][i]) })
chart.(SUM, [1, 1], :stack, 'Open vs. closed-weight tokens (T) and open-weight share', [ser.(SUM, 'O', c: PAL[1]), ser.(SUM, 'P', c: PAL[0]), ser.(SUM, 'Q', c: PAL[3], y2: true)])
chart.(SUM, [2, 0], :stack, 'Weekly text requests by lab (M)', ('S'..'Y').map.with_index { |c, i| ser.(SUM, c, c: [PAL[1], PAL[5], PAL[7], PAL[0], PAL[3], PAL[2], PAL[8]][i]) })
k = SIDE[SUM]; r = R0[SUM]
chart.(SUM, [2, 1], :bar, 'Who added the requests: change in weekly text requests, summer to November (M)', [tab.(SUM, r - 1, r, r + 6, k, k + 3, dl: '#,##0')], cat: true)

k = SIDE[DRV]; r = R0[DRV]
chart.(DRV, [0, 0], :line, 'Open-weight share: tokens vs. requests', [ser.(DRV, 'G'), ser.(DRV, 'H'), ser.(DRV, 'I', c: PAL[2])], f: '0%', min: 0.4, max: 0.9)
chart.(DRV, [0, 1], :bar, 'What drives the open vs. closed gap: change in weekly tokens, summer to November (T)', [tab.(DRV, g0 - 1, g0, g0 + 7, k, k + 3, dl: '#,##0.0')], cat: true)
chart.(DRV, [1, 0], :line, 'Tokens per request (K)', [ser.(DRV, 'K', c: PAL[1]), ser.(DRV, 'L', c: PAL[0]), ser.(DRV, 'Y', c: PAL[2])])
chart.(DRV, [1, 1], :col, 'Why tokens grew, summer to November: more requests vs. bigger requests', [1, 2, 3].map { |j| tab.(DRV, q0 - 1, q0, q0 + 2, k, k + j, dl: '0%') }, cat: true, f: '0%', gap: 80)
chart.(DRV, [2, 0], :stack, 'What is inside one request (K tokens)', [1, 2, 3, 4].map { |j| tab.(DRV, r - 1, r, r + 3, k, k + j, c: [PAL[1], PAL[0], PAL[2], PAL[3]][j - 1]) }, cat: true, gap: 60)
chart.(DRV, [2, 1], :line, 'Cached share of input tokens', [ser.(DRV, 'M', c: PAL[1]), ser.(DRV, 'N', c: PAL[0])], f: '0%', min: 0.4, max: 1)
chart.(DRV, [3, 0], :line, 'Tool calls per request', [ser.(DRV, 'O', c: PAL[1]), ser.(DRV, 'P', c: PAL[0])], f: '0.00', min: 0)

# Added 22-Dec: cuts that had data but no chart (Andrew: every new data cut gets a chart). Third column of chart slots; DRV [3, 1].
chart.(SUM, [1, 2], :line, 'Tokens per request by lab (K)', ('AA'..'AD').map.with_index { |c, i| ser.(SUM, c, c: [PAL[1], PAL[2], PAL[4], PAL[0]][i]) } + [ser.(SUM, 'Z', c: PAL[8])], min: 0)
chart.(SUM, [2, 2], :stack, 'Inside "the rest": smaller labs, weekly tokens (T; zero when OpenRouter does not list the lab)', ('AH'..'AP').map.with_index { |c, i| ser.(SUM, c, c: [PAL[0], PAL[1], PAL[2], PAL[3], PAL[4], PAL[5], PAL[6], PAL[7], PAL[8]][i]) })
chart.(DRV, [3, 1], :line, 'Weekly requests, closed vs. open-weight (M; undercounted 14-Sep to 2-Nov, feed incomplete)', [ser.(DRV, 'D', c: PAL[1]), ser.(DRV, 'E', c: PAL[0]), ser.(DRV, 'F', c: PAL[2])], min: 0)
{ 2 => ['closed', 'Q'..'T'], 3 => ['open', 'U'..'X'] }.each do |row, (w, cs)| # same fixed scale on both, so they compare; raise max if a week passes it
  chart.(DRV, [row, 2], :stack, "What is inside one #{w}-weight request, by week (K tokens)", cs.map.with_index { |c, i| ser.(DRV, c, c: [PAL[1], PAL[0], PAL[2], PAL[3]][i]) }, min: 0, max: 60)
end
# end of 22-Dec additions

chart.(COD, [0, 0], :col, 'Claude Code: weekly tokens (T) and share of all coding-tool tokens', [ser.(COD, 'B', c: PAL[1]), ser.(COD, 'E', c: PAL[0], y2: true)])
chart.(COD, [0, 1], :col, 'Codex: weekly tokens (T) and share of all coding-tool tokens', [ser.(COD, 'C', c: PAL[1]), ser.(COD, 'F', c: PAL[0], y2: true)], f: '0.0')
chart.(COD, [1, 0], :stack, 'What grew at OpenAI and Anthropic: weekly tokens by model family (T)', ('M'..'S').map.with_index { |c, i| ser.(COD, c, c: [PAL[0], PAL[6], PAL[8], PAL[1], PAL[2], PAL[3], PAL[4]][i]) })
chart.(COD, [1, 1], :stack, 'OpenAI and Anthropic tokens: coding vs. everything else (T, estimate)', %w[I J K L].map.with_index { |c, i| ser.(COD, c, c: [PAL[0], PAL[6], PAL[1], PAL[7]][i], to: '2026-11-23') })
chart.(COD, [2, 0], :stack, 'Other coding tools and assistants: weekly tokens (T)', (20..27).map { |i| ser.(COD, cn(i), c: PAL[i - 20]) })
chart.(COD, [2, 1], :line, 'Tool tokens relative to its own lab\'s tokens (can exceed 100%: tools also run other labs\' models)', [ser.(COD, 'G', c: PAL[1]), ser.(COD, 'H', c: PAL[0])], f: '0%', min: 0)

k = SIDE[PRI]; r = R0[PRI]
chart.(PRI, [0, 0], :line, 'Paid tokens, spend and price per token (5-Jan = 1, log scale)', %w[B C D].map { |c| ser.(PRI, c) }, f: '0.0', log: true)
chart.(PRI, [0, 1], :line, 'Price paid per 1M tokens ($)', [ser.(PRI, 'E', c: PAL[4]), ser.(PRI, 'F', c: PAL[1]), ser.(PRI, 'G', c: PAL[0])], f: '0.00', min: 0)
chart.(PRI, [1, 0], :col, 'Jevons test by quarter: did token growth beat the price cut?', [6, 7, 8, 9].map { |j| tab.(PRI, r - 1, r + 1, r + 3, k, k + j, dl: '0%', c: [PAL[4], PAL[6], PAL[0], PAL[1]][j - 6]) }, cat: true, f: '0%', gap: 60)
chart.(PRI, [1, 1], :line, 'Dollars per 1,000 requests, all models (estimate)', [ser.(PRI, 'I', c: PAL[1])], f: '0.00', min: 0)
chart.(PRI, [2, 0], :line, 'Dollars per 1,000 requests: closed vs. open-weight (estimate)', [ser.(PRI, 'J', c: PAL[1], from: '2026-05-18'), ser.(PRI, 'K', c: PAL[0], from: '2026-05-18'), ser.(PRI, 'O', c: PAL[2], from: '2026-05-18')], f: '0.00', min: 0)
chart.(PRI, [2, 1], :line, 'The closed premium: price per token vs. price per request (x open-weight)', [ser.(PRI, 'M', c: PAL[0], from: '2026-05-18'), ser.(PRI, 'L', c: PAL[1], from: '2026-05-18'), ser.(PRI, 'P', c: PAL[2], from: '2026-05-18')], f: '0.0', min: 0)
osa(tell('save wb'), 'wt_save')
puts 'weekly tabs rebuilt'
