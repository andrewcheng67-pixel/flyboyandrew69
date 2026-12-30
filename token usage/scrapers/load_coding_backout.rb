# NOT IN USE since 30-Dec-2026: Peter kept actual totals (no cuts in the weeks of 23 and 30-Mar), so the coding share reads 39% and 37%. Kept for reference.
abort 'not in use: see the first line' unless ENV['CODING_BACKOUT'] == '1'
# One-off, 30-Dec-2026 (Peter: "I think we can back them out using the SoAI coding lab data"). "Weekly Token_Coding Agents" C and BQ, coding share of total tokens, weeks of 16-Mar to 6-Apr:
# Xiaomi (MiMo-V2-Pro) and Qwen (Qwen3.6-Plus) launch bursts are taken out of BOTH coding and total tokens. Before, Peter's outlier cuts (Weekly Total Token T) came off total tokens only, so the share read 53%.
# State of AI gives each lab's share of programming tokens as a trailing 4-week average; the week's own share = 4 x (this average - last week's) + the share four weeks earlier. Working: BS:BZ, rows 19-37.
# link_workbook.rb (daily) leaves C34:C37 alone. An estimate: State of AI measures programming tokens, our column B measures tokens through coding agents.
require_relative 'build_workbook'
CA = 'Weekly Token_Coding Agents'; SCL = 'Data_SoAI_Coding_Labs'; LWL = 'Data_OR_Weekly_Drivers' # has both labs every week; the lab chart drops labs outside the top ten
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nset calculation to calculation manual\nend tell), 'open_cb')
at = ->(r) { osa(tell("return (string value of range \"A#{r}\" of worksheet #{q(CA)} of wb)"), 'cb_find').strip }
abort 'stopped: rows moved' unless [19, 34, 37].map(&at) == %w[12/1/25 3/16/26 4/6/26]
free = osa(tell("set n to 0\nrepeat with r in (get formula of range \"BS1:BZ80\" of worksheet #{q(CA)} of wb)\nrepeat with x in r\nif (x as string) is not \"\" then set n to n + 1\nend repeat\nend repeat\nreturn n"), 'cb_free').to_i
abort "stopped: #{free} cells in BS:BZ are in use" unless free.zero? || osa(tell("return (string value of range \"BS1\" of worksheet #{q(CA)} of wb)"), 'cb_own').include?('Xiaomi and Qwen')
write_block(CA, 1, 'BS', [['Xiaomi and Qwen launch bursts, taken out of coding AND total tokens in C and BQ, weeks of 16-Mar to 6-Apr (shaded)'],
  ['Estimate. Source: OpenRouter State of AI 2026, coding tokens by lab (4-week average, unwound to single weeks); OpenRouter weekly tokens by lab.'],
  ['Xiaomi, 4-week avg share of coding', 'Qwen, 4-week avg share of coding', 'Xiaomi, share in the week', 'Qwen, share in the week', 'Coding tokens, Xiaomi + Qwen (B)', 'All tokens, Xiaomi + Qwen (B)', 'Coding share, actual totals', 'Coding share excl. Xiaomi + Qwen']])
so = ->(l) { "=SUMIFS(#{SCL}!$D$4:$D$2000,#{SCL}!$A$4:$A$2000,$A19,#{SCL}!$B$4:$B$2000,\"tokens\",#{SCL}!$C$4:$C$2000,\"#{l}\")" }
lt = ->(l) { "INDEX(#{LWL}!$B$4:$DZ$400,MATCH($A34,#{LWL}!$A$4:$A$400,0),MATCH(\"#{l} tokens\",#{LWL}!$B$3:$DZ$3,0))" }
f = [['BS19:BS37', so.('Xiaomi')], ['BT19:BT37', so.('Qwen')], ['BU19:BV22', '=BS19'], ['BU23:BV37', '=4*(BS23-BS22)+BU19'], ['BW34:BW37', '=B34*(BU34+BV34)'], ['BX34:BX37', "=(#{lt.('Xiaomi')}+#{lt.('Qwen')})/10^9"],
     ['BY34:BY37', "=B34/'Weekly Total Token'!B151"], ['BZ34:BZ37', "=(B34-BW34)/('Weekly Total Token'!B151-BX34)"], ['C34:C37', '=BZ34'], ['BQ34:BQ37', '=BZ34']]
b = ["set s to worksheet #{q(CA)} of wb"] + f.map { |a, x| "set formula of range \"#{a}\" of s to #{q(x)}" }
b += ['set number format of range "BS19:BV37" of s to "0%"', 'set number format of range "BY34:BZ37" of s to "0%"', 'set number format of range "BW34:BX37" of s to "#,##0"',
      'set color of interior object of range "C34:C37" of s to {255, 242, 204}', 'set color of interior object of range "BQ34:BQ37" of s to {255, 242, 204}', 'set color of interior object of range "BZ34:BZ37" of s to {255, 242, 204}',
      'set name of font object of range "BS1:BZ37" of s to "Arial"', 'set font size of font object of range "BS1:BZ37" of s to 9', 'set bold of font object of range "BS1:BZ1" of s to true', 'set bold of font object of range "BS3:BZ3" of s to true',
      'set wrap text of range "BS1:BZ2" of s to false', 'set wrap text of range "BS3:BZ3" of s to true', 'set column width of range "BS:BZ" of s to 13', 'set calculation to calculation automatic', 'calculate', 'save wb']
osa(tell(b.join("\n")), 'cb_fill')
LOG << [CA, 'C34:C37, BQ34:BQ37; BS1:BZ37', 'Coding share, weeks of 16-Mar to 6-Apr: Xiaomi and Qwen taken out of coding and total tokens (Peter, 30-Dec-2026)']
puts 'coding share: done'
