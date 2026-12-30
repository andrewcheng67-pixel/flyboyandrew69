# One-off, 30-Dec-2026 (Andrew's OK): "Open vs Closed Drivers" K, closed-weight tokens per request, leaves out unnamed test (stealth) models as Q:T already do, so the four pieces add up to K.
# Price and Spend J, L and N follow through their links. October (5 to 26-Oct) = the sum of the re-estimated pieces. Run after load_october_split.rb; new weeks: load_weekly_tabs.rb.
require_relative 'build_workbook'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nset calculation to calculation manual\nend tell), 'open_kpr')
DS = 'Open vs Closed Drivers'; DT = 'Data_OR_Weekly_Drivers'; PS = 'Price and Spend'
lab = ->(r) { osa(tell("return (string value of range \"A#{r}\" of worksheet #{q(DS)} of wb)"), 'kpr_find').strip }
abort 'stopped: October rows moved' unless [106, 109].map(&lab).map { |v| v[/\A\d+-[A-Za-z]+/] } == %w[5-Oct 26-Oct]
last = (110..140).take_while { |r| lab.(r) =~ /\A\d+-[A-Z]/ }.last
dr = ->(h, r) { "INDEX(#{DT}!$B$4:$DZ$400,MATCH($A#{r},#{DT}!$A$4:$A$400,0),MATCH(\"#{h}\",#{DT}!$B$3:$DZ$3,0))" }
f = ->(r) { "=(B#{r}-(#{dr.('TypeSafe tokens', r)}+#{['fresh input', 'cached input', 'reasoning', 'visible output'].map { |h| dr.("Test models: #{h}", r) }.join('+')})/10^12)*1000/(D#{r}-F#{r}-#{dr.('Test models: requests', r)}/10^6)" }
osa(tell(["set s to worksheet #{q(DS)} of wb", "set formula of range \"K86:K105\" of s to #{q(f.(86))}", "set formula of range \"K110:K#{last}\" of s to #{q(f.(110))}", 'set formula of range "K106:K109" of s to "=SUM(Q106:T106)"'].join("\n")), 'kpr_fill')
write_block(DS, 85, 'K', [['Closed-weight excl. TypeSafe and test models']])
write_block(PS, 65, 'J', [['Closed-weight excl. TypeSafe and test models']])
write_block(PS, 65, 'L', [['Cost per request, closed excl. TypeSafe and test models / open (x)']])
write_block(PS, 65, 'N', [['Tokens per request, closed excl. TypeSafe and test models / open (x)']])
write_block(DS, 82, 'A', [["Columns K and Q:T also leave out OpenRouter's unnamed test (stealth) models. October split = average of two estimates from partial archive data (known weeks: within 6% for fresh input)."]])
['Input tokens (K)', 'Reasoning tokens (K)', 'Visible output tokens (K)', 'Cached input tokens (K)'].each do |t| # legend linked to the header again
  puts osa(tell("repeat with co in (get chart objects of worksheet #{q(DS)} of wb)\ntry\nset ch to chart of co\nif caption of chart title of ch is #{q(t)} then\nset name of series 1 of ch to \"='#{DS}'!$K$85\"\nreturn name of series 1 of ch\nend if\nend try\nend repeat"), 'kpr_ser').strip
end
LOG << [DS, "K86:K#{last}", 'Closed-weight tokens per request: unnamed test models taken out; Price and Spend J, L and N follow (30-Dec-2026)']
osa(tell("set calculation to calculation automatic\ncalculate\nsave wb"), 'kpr_save')
puts "K86:K#{last} updated"
