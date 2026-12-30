# One-off, 30-Dec-2026 (Peter: "we should know what makes those weird spikes ... or we should do a one-off adjustment"). "Open vs Closed Drivers" G, H, K, L and Q:X leave out unnamed test models
# and three bursts (weekly_drivers.rb); Price and Spend J:L and N follow. Runs load_weekly_tabs.rb first (data tab, new weeks) and rewrites the older rows with the same formulas.
# October (rows 106-109) keeps its estimates in K, L and Q:X: no one-offs there. The raw totals stay in B:E, and the list of what was taken out is at AS84.
begin
  require_relative 'load_weekly_tabs'
rescue SystemExit => e # its normal run ends with exit
  raise unless e.success?
end
osa(tell('set calculation to calculation manual'), 'oneoff_calc')
lab1 = ->(r) { osa(tell("return (string value of range \"A#{r}\" of worksheet #{q(DRV)} of wb)"), 'oneoff_find').strip }
abort 'stopped: October rows moved' unless [106, 109].map(&lab1).map { |v| v[/\A\d+-[A-Za-z]+/] } == %w[5-Oct 26-Oct]
last1 = (110..140).take_while { |r| lab1.(r) =~ /\A\d+-[A-Z]/ }.last
b = ["set s to worksheet #{q(DRV)} of wb"]
%w[G H K L Q R S T U V W X].each do |c|
  _, h, f, = COLS[DRV][c.ord - 65]
  (%w[G H].include?(c) ? [[86, last1]] : [[86, 105], [110, last1]]).each { |a, z| b << "set formula of range \"#{c}#{a}:#{c}#{z}\" of s to #{q(f.(a))}" }
  b << "set value of range \"#{c}85\" of s to #{q(h)}"
end
{ 'Q' => 16, 'U' => 20 }.each { |c, i| b << "set value of range \"#{c}84\" of s to #{q(COLS[DRV][i][0])}" }
osa(tell(b.join("\n")), 'oneoff_fill')
{ 'J' => 9, 'K' => 10, 'L' => 11, 'N' => 13 }.each { |c, i| write_block(PRI, 65, c, [[COLS[PRI][i][1]]]) }
col = ->(h) { "INDEX(#{DR}!$B$4:$DZ$400,0,MATCH(\"#{h}\",#{DR}!$B$3:$DZ$3,0))" }; per = "(#{DR}!$A$4:$A$400>=$A$86)*(#{DR}!$A$4:$A$400<>\"\")"
tot = ->(h, d) { "=SUMPRODUCT(#{per}*#{col.(h)})/10^#{d}" }
write_block(DRV, 83, 'AS', [['One-offs taken out of columns G, H, K, L and Q:X (raw totals stay in B:E)'], ['What', 'Weeks starting', 'Tokens (T)', 'Requests (M)', 'Why'],
  ['Unnamed test (stealth) models', '18-May to 7-Dec, on and off', nil, nil, 'OpenRouter counts them as closed-weight. Largest: Space Bunny, 677M requests in the week of 28-Sep (since named as MiniMax M3.1 Flash, an open model).'],
  ['Tencent Hy4-Flash', 'From 16-Nov', nil, nil, 'Launch burst: 903M requests at 121K tokens each in week one, 99% on customers\' own Tencent keys for the first days, then down 71% in a week.'],
  ['Meta Muse Ember 1.1', 'From 7-Dec', nil, nil, 'Free launch (closed-weight). Tokens are OpenRouter\'s official totals; the per-model feed misses its first week, so requests are partial.'],
  ['GPT-5.6 Luna, 6 to 12-Sep', '31-Aug and 7-Sep', nil, nil, 'Six-day burst: requests more than doubled and output per request doubled. Only the excess over a normal day is taken out (estimate).']])
o = ["set s to worksheet #{q(DRV)} of wb"]
[['Stealth tokens', 'Test models: requests'], *['Tencent Hy4-Flash', 'Meta Muse Ember 1.1', 'GPT-5.6 Luna excess'].map { |n| ["One-off, #{n}: tokens", "One-off, #{n}: requests"] }].each_with_index { |(a, z), i| o << "set formula of range \"AU#{85 + i}\" of s to #{q(tot.(a, 12))}" << "set formula of range \"AV#{85 + i}\" of s to #{q(tot.(z, 6))}" }
o << 'set number format of range "AU85:AU88" of s to "#,##0.0"' << 'set number format of range "AV85:AV88" of s to "#,##0"' << 'set name of font object of range "AS83:AW88" of s to "Arial"' << 'set font size of font object of range "AS83:AW88" of s to 9' << 'set bold of font object of range "AS83:AW84" of s to true' << 'set color of interior object of range "AS84:AW84" of s to {231, 236, 245}' << 'set wrap text of range "AS83:AW88" of s to false' << 'set column width of range "AS:AS" of s to 27' << 'set column width of range "AT:AT" of s to 25' << 'set column width of range "AR:AR" of s to 3'
osa(tell(o.join("\n")), 'oneoff_list')
write_block(DRV, 82, 'A', [["\"One-offs\" = unnamed test models, Tencent Hy4-Flash, Meta Muse Ember 1.1 and a September burst in GPT-5.6 Luna; listed with reasons at AS83. October split = average of two estimates from partial archive data (known weeks: within 6% for fresh input)."]])
{ 'Closed Weight: tokens per request (K), excl. TypeSafe and test models' => 'Closed Weight: tokens per request (K), excl. TypeSafe and one-offs', 'Open Weight: tokens per request (K)' => 'Open Weight: tokens per request (K), excl. one-offs',
  'Open vs. closed-weight (excl. TypeSafe and test models): % difference in tokens per request, by type' => 'Open vs. closed-weight (excl. TypeSafe and one-offs): % difference in tokens per request, by type' }.each do |a, z|
  puts "title set on #{osa(tell("set n to 0\nrepeat with co in (get chart objects of worksheet #{q(DRV)} of wb)\ntry\nset ch to chart of co\nif caption of chart title of ch is #{q(a)} then\nset caption of chart title of ch to #{q(z)}\nset n to n + 1\nend if\nend try\nend repeat\nreturn n"), 'oneoff_title').strip}: #{z}"
end
LOG << [DRV, "G86:X#{last1}; AS83:AW88", 'One-offs taken out of the share and per-request columns (Peter, 30-Dec-2026); list and reasons at AS83']
# "Open Weight % of tokens, requests" (Chart 11) drew its token line from Weekly Total Token S; it now reads column G, which its legend names.
osa(tell("set series values of series 1 of (chart of chart object \"Chart 11\" of worksheet #{q(DRV)} of wb) to #{q("='#{DRV}'!$G$86:$G$#{last1}")}"), "oneoff_ch11")
osa(tell("set calculation to calculation automatic\ncalculate\nsave wb"), 'oneoff_save')
puts "one-offs: Drivers rows 86-#{last1}"
