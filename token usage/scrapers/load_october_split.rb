# One-off, 30-Dec-2026 (Peter): "Open vs Closed Drivers" Q:T, what is inside one closed-weight request. Takes the unnamed test models out of every week and links 5 to 26-Oct to
# october_split.rb's estimate. Run after load_weekly_tabs.rb (it loads the data columns). New weeks get the same formula from load_weekly_tabs.rb. Peter's columns AH:AK recalculate.
require_relative 'build_workbook'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nset calculation to calculation manual\nend tell), 'open_octs')
DS = 'Open vs Closed Drivers'; DT = 'Data_OR_Weekly_Drivers'
rows = (86..140).map { |r| [r, osa(tell("return (string value of range \"A#{r}\" of worksheet #{q(DS)} of wb)"), 'octs_find').strip] }.take_while { |_, v| v =~ /\A\d+-[A-Z]/ }
oct = rows.select { |_, v| v =~ /\A(5|12|19|26)-Oct/ }.map(&:first); last = rows.last[0]
abort "stopped: October rows #{oct}" unless oct == [106, 107, 108, 109]
dr = ->(h, r) { "INDEX(#{DT}!$B$4:$DZ$400,MATCH($A#{r},#{DT}!$A$4:$A$400,0),MATCH(\"#{h}\",#{DT}!$B$3:$DZ$3,0))" }
wk = ->(c, r) { "SUMIFS('Open Closed'!$#{c}$5:$#{c}$1500,'Open Closed'!$A$5:$A$1500,\">=\"&$A#{r},'Open Closed'!$A$5:$A$1500,\"<\"&$A#{r}+7)" }
ts = ->(r) { "#{dr.('TypeSafe tokens', r)}/10^12*" }; ti = ->(r) { dr.('TypeSafe input share of tokens', r) }
P = { 'Q' => ['fresh input', ->(r) { "#{wk.('B', r)}-#{wk.('E', r)}" }, ->(r) { "-#{ts.(r)}#{ti.(r)}" }], 'R' => ['cached input', ->(r) { wk.('E', r) }, ->(_) { '' }],
      'S' => ['reasoning', ->(r) { wk.('D', r) }, ->(_) { '' }], 'T' => ['visible output', ->(r) { wk.('C', r) }, ->(r) { "-#{ts.(r)}(1-#{ti.(r)})" }] }.freeze
b = ["set s to worksheet #{q(DS)} of wb"]
P.each do |c, (h, n, t)|
  [[86, 105], [110, last]].each { |a, z| b << "set formula of range \"#{c}#{a}:#{c}#{z}\" of s to #{q("=((#{n.(a)})/#{wk.('F', a)}*B#{a}#{t.(a)}-#{dr.("Test models: #{h}", a)}/10^12)*1000/(D#{a}-F#{a}-#{dr.('Test models: requests', a)}/10^6)")}" }
  b << "set formula of range \"#{c}106:#{c}109\" of s to #{q("=#{dr.("October split: closed #{h}", 106)}/10^9/(D106-F106)")}"
end
osa(tell(b.join("\n")), 'octs_fill')
LBL = 'Closed-weight excl. TypeSafe and test models'
write_block(DS, 84, 'Q', [['Inside one closed-weight request (K), excl. TypeSafe and unnamed test models']])
write_block(DS, 82, 'A', [["Columns Q:T also leave out OpenRouter's unnamed test (stealth) models; column K includes them. October split = average of two estimates from partial archive data (known weeks: within 6% for fresh input)."]])
osa(tell("set s to worksheet #{q(DS)} of wb\nset wrap text of range \"A82\" of s to false\nset name of font object of range \"A82\" of s to \"Arial\"\nset font size of font object of range \"A82\" of s to 9\nset number format of range \"AL4:DC400\" of worksheet #{q(DT)} of wb to \"#,##0\"\nset number format of range \"AW4:AW400\" of worksheet #{q(DT)} of wb to \"0.0%\""), 'octs_note')
[['Input tokens (K)', 1], ['Reasoning tokens (K)', 1], ['Visible output tokens (K)', 1], ['Cached input tokens (K)', 1]].each do |t, i|
  puts osa(tell("repeat with co in (get chart objects of worksheet #{q(DS)} of wb)\ntry\nset ch to chart of co\nif caption of chart title of ch is #{q(t)} then\nset name of series #{i} of ch to #{q(LBL)}\nreturn \"series named: \" & (name of series #{i} of ch)\nend if\nend try\nend repeat"), 'octs_ser').strip
end
{ 'Closed Weight: tokens per request (K), excl. TypeSafe' => 'Closed Weight: tokens per request (K), excl. TypeSafe and test models',
  'Open vs. closed-weight (excl. TypeSafe): % difference in tokens per request, by type' => 'Open vs. closed-weight (excl. TypeSafe and test models): % difference in tokens per request, by type' }.each do |o, n|
  puts "title set on #{osa(tell("set n to 0\nrepeat with co in (get chart objects of worksheet #{q(DS)} of wb)\ntry\nset ch to chart of co\nif caption of chart title of ch is #{q(o)} then\nset caption of chart title of ch to #{q(n)}\nset n to n + 1\nend if\nend try\nend repeat\nreturn n"), 'octs_title').strip} chart: #{n}"
end
LOG << [DS, "Q86:T#{last}", 'Closed-weight breakdown: unnamed test models taken out of every week; 5 to 26-Oct re-estimated lab by lab (Peter, 30-Dec-2026)']
osa(tell("set calculation to calculation automatic\ncalculate\nsave wb"), 'octs_save')
puts "Drivers Q86:T#{last} updated"
