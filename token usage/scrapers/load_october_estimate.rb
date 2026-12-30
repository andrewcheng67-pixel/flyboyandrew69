# One-off, 30-Dec-2026: points the four October weeks of "Open vs Closed Drivers" to october_estimate.rb's figures and marks them (shaded, italic). Run after load_weekly_tabs.rb.
# The daily tab "Open Closed" keeps the partial archive data for October. Cached share and tool calls per request still come from it.
require_relative 'build_workbook'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nset calculation to calculation manual\nend tell), 'open_oct')
DS = 'Open vs Closed Drivers'; DT = 'Data_OR_Weekly_Drivers'
rows = (86..140).select { |r| osa(tell("return (string value of range \"A#{r}\" of worksheet #{q(DS)} of wb)"), 'oct_find') =~ /\A(5|12|19|26)-Oct/ }
abort "stopped: found rows #{rows}" unless rows.size == 4 && rows.last - rows.first == 3
a, z = rows.first, rows.last
dr = ->(h) { "INDEX(#{DT}!$B$4:$DZ$400,MATCH($A#{a},#{DT}!$A$4:$A$400,0),MATCH(\"October estimate: #{h}\",#{DT}!$B$3:$DZ$3,0))" }
wk = ->(c) { "SUMIFS('Open Closed'!$#{c}$5:$#{c}$1500,'Open Closed'!$A$5:$A$1500,\">=\"&$A#{a},'Open Closed'!$A$5:$A$1500,\"<\"&$A#{a}+7)" }
f = { 'B' => "=#{dr.('closed-weight tokens')}/10^12", 'C' => "=#{dr.('open-weight tokens')}/10^12", 'D' => "=#{dr.('closed-weight requests')}/10^6", 'E' => "=#{dr.('open-weight requests')}/10^6" }
# inside one request: the archive's mix, scaled to the estimated tokens per request
{ 'Q' => ["#{wk.('B')}-#{wk.('E')}", 'F', 'Y'], 'R' => [wk.('E'), 'F', 'Y'], 'S' => [wk.('D'), 'F', 'Y'], 'T' => [wk.('C'), 'F', 'Y'],
  'U' => ["#{wk.('J')}-#{wk.('M')}", 'N', 'L'], 'V' => [wk.('M'), 'N', 'L'], 'W' => [wk.('L'), 'N', 'L'], 'X' => [wk.('K'), 'N', 'L'] }.each { |c, (n, t, k)| f[c] = "=(#{n})/#{wk.(t)}*#{k}#{a}" }
lk = ->(h) { "INDEX(#{DT}!$B$4:$DZ$400,MATCH($A#{a},#{DT}!$A$4:$A$400,0),MATCH(\"#{h}, like-for-like\",#{DT}!$B$3:$DZ$3,0))" }
ct, ot, cr, orq = ['Closed-weight tokens', 'Open-weight tokens', 'Closed-weight requests', 'Open-weight requests'].map { |h| lk.(h) }
f.merge!('AN' => "=#{ct}/#{cr}/1000", 'AO' => "=#{ot}/#{orq}/1000", 'AP' => "=#{ot}/(#{ot}+#{ct})", 'AQ' => "=#{orq}/(#{orq}+#{cr})")
b = ["set s to worksheet #{q(DS)} of wb"]
f.each { |c, v| b << "set formula of range \"#{c}#{a}:#{c}#{z}\" of s to #{q(v)}" }
["B#{a}:F#{z}", "H#{a}:I#{z}", "K#{a}:L#{z}", "Q#{a}:Y#{z}", "AN#{a}:AQ#{z}"].each { |x| b << "set color of interior object of range \"#{x}\" of s to {242, 242, 242}" << "set italic of font object of range \"#{x}\" of s to true" }
b << "set number format of range \"AN#{a}:AO#{z}\" of s to \"0.0\"" << "set number format of range \"AP#{a}:AQ#{z}\" of s to \"0%\""
osa(tell(b.join("\n")), 'oct_fill')
write_block(DS, 83, 'AM', [['Like-for-like: text models only, without TypeSafe and stealth (unnamed test) models. Shaded weeks (5 to 26-Oct) are estimates.']])
write_block(DS, 83, 'A', [["Shaded weeks (5 to 26-Oct) are estimates: OpenRouter's complete weekly requests by lab and official tokens, scaled to match the full weeks around October. Test on 8 known weeks: within 9% for closed, 4% for open."]])
osa(tell("set s to worksheet #{q(DS)} of wb\nset wrap text of range \"A83\" of s to false\nset name of font object of range \"A83\" of s to \"Arial\"\nset font size of font object of range \"A83\" of s to 9\nset t to value of range \"A2\" of s\nset AppleScript's text item delimiters to \"excluded line blank 14-Sep to 2-Nov (feed incomplete)\"\nset p to text items of t\nset AppleScript's text item delimiters to \"5 to 26-Oct are estimates (no per-model feed saved)\"\nset value of range \"A2\" of s to (p as string)\nset AppleScript's text item delimiters to \"\""), 'oct_note')
{ 'Weekly requests, closed vs. open-weight (M; undercounted 14-Sep to 2-Nov, feed incomplete)' => 'Weekly requests, closed vs. open-weight (M; October estimated)',
  'Tokens per request (K), like-for-like: excl. TypeSafe, stealth and non-text models' => 'Tokens per request (K), like-for-like: excl. TypeSafe, stealth and non-text models (October estimated)',
  'Open-weight share of tokens and requests, like-for-like' => 'Open-weight share of tokens and requests, like-for-like (October estimated)' }.each do |o, n|
  r = osa(tell("set n to 0\nrepeat with co in (get chart objects of worksheet #{q(DS)} of wb)\ntry\nset ch to chart of co\nif caption of chart title of ch is #{q(o)} then\nset caption of chart title of ch to #{q(n)}\nset n to n + 1\nend if\nend try\nend repeat\nreturn n"), 'oct_title')
  puts "title set on #{r.strip} chart: #{n}"
end
LOG << [DS, "B#{a}:Y#{z}; AN#{a}:AQ#{z}", 'October weeks replaced with estimates: the archive data missed many closed models, which overstated tokens per request and TypeSafe\'s share (Peter, 30-Dec-2026)']
osa(tell("set calculation to calculation automatic\ncalculate\nsave wb"), 'oct_save')
puts "October estimate: rows #{a}-#{z}"
