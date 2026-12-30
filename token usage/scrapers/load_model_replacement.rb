# "Model Replacement" tab (Peter, 30-Dec-2026: each top lab's tokens = 100%, split by its main models, to show aging and replacement by the next model).
# Data: weekly_drivers.rb ("MODEL ..." columns). Runs in --build after load_weekly_tabs.rb: rewrites the tables and redraws only this tab's own six charts. Every number is a formula.
require_relative 'build_workbook'
require_relative 'chart_tools'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nset calculation to calculation manual\nend tell), 'open_mr')
MR = 'Model Replacement'; HR = 71; RS = HR + 1; R1 = HR + 5 # header; peak share, week of peak, latest share, blank; weekly rows
DT = 'Data_OR_Weekly_Drivers'; LT = 'Data_OR_Lab_Weekly_Long'
csv = CSV.read(File.join(TU::ROOT, 'clean', 'or_weekly_drivers.csv'), headers: true)
weeks = csv.map { |r| r['week_start'] }.select { |w| w >= '2026-01-05' }; last = R1 + weeks.size - 1
labs = csv.headers.grep(/\AMODEL /).group_by { |h| h[/\AMODEL (.+?):/, 1] }
nice = ->(m) { m.sub(/\A(claude|deepseek|gemini|gemma|glm|gpt|hy)-?/) { { 'claude' => 'Claude ', 'deepseek' => 'DeepSeek ', 'gemini' => 'Gemini ', 'gemma' => 'Gemma ', 'glm' => 'GLM-', 'gpt' => 'GPT-', 'hy' => 'Hy' }[$1] }.sub(/\AClaude ([\d.]+)-(\w+)/) { "Claude #{$2} #{$1}" }.sub('GPT-oss', 'gpt-oss').tr('-', ' ').sub(/\A(GPT|GLM) /, '\1-').split(' ').map { |x| x =~ /\A[a-z]/ && x !~ /\A(gpt|b)|\Av\d/ ? x.capitalize : x }.join(' ').sub(/\bv(\d)/, 'V\1').sub(/\Agpt oss (\w+)/i) { "gpt-oss-#{$1}" } }
osa(tell("try\nset s to worksheet #{q(MR)} of wb\non error\nset s to make new worksheet at end of wb\nset name of s to #{q(MR)}\nend try\nclear contents (range \"A#{HR - 1}:DZ400\" of s)"), 'mr_tab')
write_block(MR, 1, 'A', [['How each lab\'s tokens move from one model to the next'],
  ['Source: OpenRouter, Bernstein analysis. Each lab\'s weekly tokens = 100%. Named models reached about 15%+ of their lab\'s tokens in at least one week of 2026 (up to 12 a lab), oldest at the bottom. "All other" is every other model of that lab.'],
  ['Tables start in row 71. Tokens on OpenRouter only; not the labs\' own apps or direct API.']])
ix = ->(t, h, r) { "INDEX(#{t}!$B$4:$DZ$400,MATCH($A#{r},#{t}!$A$4:$A$400,0),MATCH(\"#{h}\",#{t}!$B$3:$DZ$3,0))" }
f = ["set s to worksheet #{q(MR)} of wb", "set value of range \"A#{R1}\" of s to #{serial(weeks[0])}", "set formula of range \"A#{R1 + 1}:A#{last}\" of s to \"=A#{R1}+7\"", "set number format of range \"A#{R1}:A#{last}\" of s to \"d-mmm-yy\""]
write_block(MR, HR, 'A', [['Week starting'], ['Peak share'], ['Week of peak'], ['Latest week']])
c = 2; blocks = []
labs.each do |l, hs|
  a = cn(c); z = cn(c + hs.size - 1); o = cn(c + hs.size); t = cn(c + hs.size + 1)
  write_block(MR, HR - 1, a, [["#{l}: share of its weekly tokens"]])
  write_block(MR, HR, a, [hs.map { |h| nice.(h.split(': ', 2)[1]) } + ['All other', "All #{l} tokens (T)"]])
  lt = "IFERROR(#{ix.(LT, l, R1)},0)"; own = %w[Tencent Z.ai].include?(l) ? ix.(DT, "#{l} tokens", R1) : '0' # off the lab chart that week: per-model dataset
  f << "set formula of range \"#{t}#{R1}:#{t}#{last}\" of s to #{q("=IF(#{lt}>0,#{lt},#{own})/10^12")}"
  hs.each_with_index { |h, i| f << "set formula of range \"#{cn(c + i)}#{R1}:#{cn(c + i)}#{last}\" of s to #{q("=IF($#{t}#{R1}=0,0,#{ix.(DT, h, R1)}/10^12/$#{t}#{R1})")}" }
  f << "set formula of range \"#{o}#{R1}:#{o}#{last}\" of s to #{q("=IF($#{t}#{R1}=0,0,1-SUM(#{a}#{R1}:#{z}#{R1}))")}"
  f << "set formula of range \"#{a}#{RS}:#{z}#{RS}\" of s to \"=MAX(#{a}#{R1}:#{a}#{last})\"" << "set formula of range \"#{a}#{RS + 1}:#{z}#{RS + 1}\" of s to \"=INDEX($A#{R1}:$A#{last},MATCH(#{a}#{RS},#{a}#{R1}:#{a}#{last},0))\"" << "set formula of range \"#{a}#{RS + 2}:#{t}#{RS + 2}\" of s to \"=#{a}#{last}\""
  f << "set number format of range \"#{a}#{RS}:#{o}#{last}\" of s to \"0%\"" << "set number format of range \"#{a}#{RS + 1}:#{z}#{RS + 1}\" of s to \"d-mmm\"" << "set number format of range \"#{t}#{RS}:#{t}#{last}\" of s to \"#,##0.0\""
  f << "set column width of range \"#{a}:#{t}\" of s to 11" << "set column width of range \"#{cn(c + hs.size + 2)}:#{cn(c + hs.size + 2)}\" of s to 3"
  first = l == 'Tencent' ? weeks.index { |w| csv.find { |r| r['week_start'] == w }['Tencent tokens'].to_f > 0 } : 0
  blocks << [l, hs.size, c, R1 + first]; c += hs.size + 3
end
f << 'set column width of range "A:A" of s to 13' << 'set name of font object of range "A1:A3" of s to "Arial"' << 'set font size of font object of range "A2:A3" of s to 9' << 'set font size of font object of range "A1" of s to 12' << 'set bold of font object of range "A1" of s to true' << 'set wrap text of range "A1:A3" of s to false'
f.each_slice(40).with_index { |x, i| osa(tell((i.zero? ? [] : ["set s to worksheet #{q(MR)} of wb"]).concat(x).join("\n")), "mr_f#{i}") }
style_table(MR, 'A', 'A', HR, last)
blocks.each { |_, n, k, _| style_table(MR, cn(k), cn(k + n + 1), HR, last) }
MPAL = [[70, 70, 70], [115, 115, 115], [160, 160, 160], [31, 73, 125], [30, 155, 215], [165, 215, 239], [14, 108, 96], [28, 216, 192], [190, 236, 228], [67, 55, 125], [140, 124, 200], [214, 206, 238]].freeze
osa(tell("calculate"), 'mr_calc')
blocks.each_with_index do |(l, n, k, fr), i|
  y = 5 + 22 * (i / 2); tl, br = i.even? ? ["A#{y}", "I#{y + 21}"] : ["I#{y}", "R#{y + 21}"]
  ser = (0...n).map { |j| ["='#{MR}'!$#{cn(k + j)}$#{HR}", "$#{cn(k + j)}$#{fr}:$#{cn(k + j)}$#{last}", MPAL.last(n)[j]] } + [["='#{MR}'!$#{cn(k + n)}$#{HR}", "$#{cn(k + n)}$#{fr}:$#{cn(k + n)}$#{last}", [217, 217, 217]]]
  mk_chart(MR, "MR_#{l.tr('.', '')}", tl, br, "#{l}: share of its weekly tokens by model", "$A$#{fr}:$A$#{last}", ser, fmt: '0%', catfmt: 'd-mmm', spacing: 4, gap: 8)
  osa(tell("set vx to (get axis (chart of chart object #{q("MR_#{l.tr('.', '')}")} of worksheet #{q(MR)} of wb) axis type value axis which axis primary axis)\nset maximum scale of vx to 1\nset minimum scale of vx to 0"), 'mr_max')
end
osa(tell("set calculation to calculation automatic\ncalculate\nsave wb"), 'mr_save')
LOG << [MR, "A#{HR}:#{cn(c)}#{last}", 'Refreshed each lab\'s token split by model']
puts "Model Replacement: #{blocks.size} labs, #{weeks.size} weeks to #{weeks.last}"
