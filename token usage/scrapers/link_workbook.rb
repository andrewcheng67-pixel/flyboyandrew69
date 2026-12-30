# Replaces typed-in numbers with formulas that point at the data tabs (Peter, 22-Dec-2026: "always reference previous sheets'
# data if possible and not just hardcode a number"). Safe to re-run; run_all.rb --build calls it after the loaders, which
# still write plain values first. Also run by load_note_exhibits.rb and the two weekly chart loaders.
#   Weekly Total Token          B (total), I:S (top 3 closed, top 3 open, the rest), W/X (OpenAI, Anthropic); G, H, T, AX:BF are Peter's and stay as they are
#   Weekly Token_Coding Agents  every app column, Others, OpenAI + Anthropic tokens (BK), total tokens (BO), coding share (C)
#   Daily Total Token_Lab       CA from 4-Nov-2026 (row 321); earlier rows are the original pull and stay as they are
#   Weekly OpenAI vs Anthropic, Weekly Coding vs Agent PRs, Note Exhibits (all 12), Monthly Total Token_Lab revenue inputs, Data_Lab_Revenue growth
# Builds Data_Note_Inputs (inputs of Exhibits 3, 5, 6, 8 and 9 that had no data tab).
# Lookups find columns by header name, because the data tabs re-order their columns as labs and apps change rank.
require_relative 'build_workbook'
osa(<<~AS, 'open_link')
  tell application "Microsoft Excel"
    set display alerts to false
    try
      set wb to workbook "#{WB}"
    on error
      open (POSIX file "#{OUT_XLSX}")
    end try
    set calculation to calculation manual
  end tell
AS

LINKED = [] # every range that must hold formulas (checked at the end)
def fcol(sheet, col, r0, r1, f)
  LINKED << [sheet, col, r0, r1]
  osa(tell("set formula of range #{q("#{col}#{r0}:#{col}#{r1}")} of worksheet #{q(sheet)} of wb to #{q(f)}"), "lk_#{sheet}_#{col}#{r0}")
end
def col_by(sheet, name, last = 400) "INDEX('#{sheet}'!$B$4:$DZ$#{last},0,MATCH(#{name},'#{sheet}'!$B$3:$DZ$3,0))" end
LW = 'Data_OR_Lab_Weekly_Long'
CA = 'Data_OR_CodingApps_Weekly'
PRS = 'Data_Amplifying_AgentPRs'
NI = 'Data_Note_Inputs'
OFF = 'Data_OR_Daily_Official'
LWD = "'#{LW}'!$A$4:$A$400"
CAD = "'#{CA}'!$A$4:$A$400"
at = ->(sheet, name, date, last = 400) { "INDEX(#{col_by(sheet, name, last)},MATCH(#{date},'#{sheet}'!$A$4:$A$#{last},0))" }

# ---------- Data_Note_Inputs ----------
cpr = JSON.parse(File.read(File.join(TU::ROOT, 'clean', 'note_cost_per_request.json')))
soai = JSON.parse(File.read(File.join(TU::ROOT, 'inputs', 'openrouter_state_of_ai_2026.json')))
west = %w[anthropic openai google x-ai meta-llama mistralai amazon nvidia]
day = Hash.new { |h, k| h[k] = Hash.new(0.0) }
TU.read_csv('or_lab_daily').each { |r| day[r['date']][r['author']] += r['total_tokens'].to_f if r['date'] >= '2026-12-01' && Date.parse(r['date']) < TU::TODAY }
t1 = day.keys.sort.map { |d| v = day[d]; [serial(d), v.values.sum, v['deepseek'], v['tencent'], west.sum { |a| v[a] }] }
t2 = cpr.map { |r| [r['family'], serial(r['month'] + '-01'), r['requests_m'], r['tokens_per_req_k'], r['cost_per_mtok'], r['cost_per_req_cents'], r['cost_per_1k_output_tokens'], r['requests_per_day_m']] }
wf = soai['chart_data'].find { |c| c['id'] == 'III.2' }
t3 = wf['steps'].map { |s, v, _| [s, v * 100] }
ag = soai['chart_data'].find { |c| c['id'] == 'II.8' }
t4 = ag['x'].map { |x| [serial(x + '-01')] + ag['series'].map { |s| (p = s['pts'].find { |z| z[0] == x }) && p[1] * 100 } }
hd = ['Date', 'All labs (tokens)', 'DeepSeek', 'Tencent', 'Western labs', nil, 'Model family', 'Month', 'Requests (M)', 'Tokens per request (K)', 'Price per 1M tokens ($)',
      'Cost per request (cents)', 'Cost per 1K output tokens ($)', 'Requests per day (M)', 'Price driver', 'Points of January price', nil, 'Month'] + ag['series'].map { |s| s['name'] }
pad = ->(t, i, w) { t[i] || [nil] * w }
n = [t1, t2, t3, t4].map(&:size).max
rows = (0...n).map { |i| pad.(t1, i, 5) + [nil] + pad.(t2, i, 8) + pad.(t3, i, 2) + [nil] + pad.(t4, i, 1 + ag['series'].size) }
add_data_tab(NI, hd, rows, 'Inputs for the note exhibits that have no other data tab. A-E: daily tokens (Exhibit 3, month to date; Western labs = Anthropic, OpenAI, Google, xAI, Meta Llama, Mistral, Amazon, NVIDIA). ' \
  'G-N: requests and cost per request at list prices, to 20-Dec-2026 (Exhibits 5, 9; October estimated). O-P: what drove the price fall (Exhibit 6). R-W: model age (Exhibit 8). Sources: OpenRouter; OpenRouter State of AI 2026.')
osa(tell("set s to worksheet #{q(NI)} of wb\nset number format of range \"A4:A400\" of s to \"d-mmm-yy\"\nset number format of range \"B4:E400\" of s to \"#,##0\"\nset number format of range \"H4:H400\" of s to \"mmm-yy\"\n" \
  "set number format of range \"R4:R400\" of s to \"mmm-yy\"\nset number format of range \"P4:P400\" of s to \"0.0\"\nset number format of range \"S4:W400\" of s to \"0.0\"\nset column width of range \"A:W\" of s to 14\n" \
  "set bold of font object of range \"A3:W3\" of s to true\nset wrap text of range \"A3:W3\" of s to true\nset bold of font object of range \"A1\" of s to true\nset wrap text of range \"A1\" of s to false"), 'ni_fmt')

# ---------- Weekly Total Token ----------
sh = 'Weekly Total Token'; last = sheet_info(sh, 'A', 2, 600)
fcol(sh, 'B', 2, 88, "=INDEX('Weekly Total Token_Model'!$FD$4:$FD$173,MATCH($A2,'Weekly Total Token_Model'!$A$4:$A$173,0))")
fcol(sh, 'B', 89, last, "=IFERROR(INDEX('#{LW}'!$C$4:$C$400,MATCH($A89,#{LWD},0))/10^9,INDEX('Weekly Total Token_Model'!$FD$4:$FD$173,MATCH($A89,'Weekly Total Token_Model'!$A$4:$A$173,0)))") # two 2025 weeks (9-Jun, 14-Jul) are incomplete from the official series
fcol(sh, 'W', 141, last, "=#{at.(LW, '"OpenAI"', '$A141')}/10^9")
fcol(sh, 'X', 141, last, "=#{at.(LW, '"Anthropic"', '$A141')}/10^9")
# Peter's "Top 3 AI Labs each open and closed" and "the rest" (row 141 = w/c 5-Jan-2026), from Weekly Summary, in billions
ws = ->(c) { "INDEX('Weekly Summary'!$#{c}$66:$#{c}$400,MATCH($A141,'Weekly Summary'!$A$66:$A$400,0))*1000" }
{ 'I' => 'F', 'J' => 'G', 'K' => 'H', 'L' => 'J', 'M' => 'K', 'N' => 'L', 'O' => 'I', 'P' => 'M', 'Q' => 'N' }.each { |to, from| fcol(sh, to, 141, last, "=#{ws.(from)}") }
fcol(sh, 'R', 141, last, '=SUM(I141:Q141)')
# Peter, 29-Dec-2026: open share is net of the outlier adjustment (T). Two weeks (rows 152-153) have Peter's own version, so only recent rows are ever written.
fcol(sh, 'S', 188, last, '=(L188+M188+N188+P188+T188)/(G188-Q188)')
osa(tell("set number format of range \"I141:R#{last}\" of worksheet #{q(sh)} of wb to \"#,##0\"\nset number format of range \"S141:S#{last}\" of worksheet #{q(sh)} of wb to \"0%\""), 'lk_wtt_fmt')

# ---------- Weekly Token_Coding Agents ----------
sh = 'Weekly Token_Coding Agents'; last = sheet_info(sh, 'A', 4, 600)
osa(tell("set formula of range \"E4:AE#{last}\" of worksheet #{q(sh)} of wb to #{q("=INDEX('#{CA}'!$B$4:$DZ$400,MATCH($A4,#{CAD},0),MATCH(E$3&\" tokens (B)\",'#{CA}'!$B$3:$DZ$3,0))")}"), 'lk_apps')
fcol(sh, 'V', 4, last, "=#{at.(CA, '"Total tokens, all ranked apps (B)"', '$A4')}-SUM(E4:U4)-SUM(W4:AE4)")
fcol(sh, 'BK', 4, last, "=(#{at.(LW, '"OpenAI"', '$A4')}+#{at.(LW, '"Anthropic"', '$A4')})/10^9")
fcol(sh, 'BO', 4, 23, "=INDEX('Weekly Total Token'!$B$2:$B$600,MATCH($A4,'Weekly Total Token'!$A$2:$A$600,0))")
fcol(sh, 'BO', 24, last, "='Weekly Total Token'!G141") # Peter, 29-Dec-2026: 2026 coding share is over the outlier-adjusted total
[[24, 33], [38, last]].each { |a, z| fcol(sh, 'C', a, z, "=B#{a}/$BO#{a}") } # Peter's coding share: each week over the SAME week's total; rows 34-37 (16-Mar to 6-Apr) leave out Xiaomi and Qwen (load_coding_backout.rb)

# ---------- Daily Total Token_Lab ----------
sh = 'Daily Total Token_Lab'; last = sheet_info(sh, 'A', 4, 1000)
fcol(sh, 'CA', 321, last, "=SUMIFS('#{OFF}'!$B$4:$B$2000,'#{OFF}'!$A$4:$A$2000,$A321)")

# ---------- revenue inputs ----------
rv = 'Data_Lab_Revenue'; mt = 'Monthly Total Token_Lab'
{ 'CS22' => 'C5', 'CS25' => 'C6', 'CW25' => 'C10', 'CW26' => 'C11' }.each { |c, s| set_formula(mt, c, "='#{rv}'!#{s}") }
{ 'C4' => "='#{mt}'!CS19", 'C8' => "='#{mt}'!CW19", 'G5' => '=F5/F4-1', 'G6' => '=F6/F5-1', 'G9' => '=F9/F8-1', 'G10' => '=F10/F9-1',
  'C26' => '=C20', 'C27' => '=C21', 'E26' => '=G5', 'E27' => '=G6' }.each { |c, f| set_formula(rv, c, f) }
fcol(rv, 'C', 16, 21, '=B16/B15-1')

# ---------- weekly chart tabs ----------
sh = 'Weekly OpenAI vs Anthropic'; last = sheet_info(sh, 'A', 5, 400)
%w[B C].each { |c| fcol(sh, c, 5, last, "=#{at.(LW, "#{c}$4", 'DATEVALUE($A5)')}/10^9") }
sh = 'Weekly Coding vs Agent PRs'; last = sheet_info(sh, 'A', 5, 400)
fcol(sh, 'B', 5, last, "=#{at.(CA, '"Total tokens, all ranked apps (B)"', 'DATEVALUE($A5)')}")
fcol(sh, 'C', 5, last, "=IFERROR(#{at.(PRS, '"Total"', 'DATEVALUE($A5)+6')}/1000,NA())")

# ---------- Note Exhibits (positions follow load_note_exhibits.rb: header at r0+3, rows from r0+4) ----------
NE = 'Note Exhibits'
blocks = JSON.parse(File.read(File.join(TU::ROOT, 'clean', 'note_exhibits.json')))
pos = {}; nxt = 3
blocks.each { |b| pos[b['n']] = [nxt + 4, nxt + 3 + b['rows'].size]; nxt += [24, b['rows'].size + 8].max }
put = ->(cell, v) { osa(tell("set value of range #{q(cell)} of worksheet #{q(NE)} of wb to #{v.is_a?(Numeric) ? v : q(v)}"), 'ne_put') }
put.('A2', 'Month- and quarter-to-date figures run through (change this date to roll the exhibits forward):')
cur = osa(tell("return formula of range \"F2\" of worksheet #{q(NE)} of wb"), 'ne_cut')
asof = blocks.map { |b| b['data_through'] }.compact.first || '2026-12-20'
put.('F2', serial(asof)) if cur.strip.empty? || ARGV.include?('--reset-cutoff')
mon = ->(r) { "DATEVALUE(\"1-\"&LEFT($A#{r},6))" }
wk_range = ->(name) { col_by(LW, name) }

a, z = pos[1]
osa(tell("set formula of range \"B#{a}:B#{z}\" of worksheet #{q(NE)} of wb to " + q("=AVERAGEIFS('#{OFF}'!$B$4:$B$2000,'#{OFF}'!$A$4:$A$2000,\">=\"&#{mon.(a)},'#{OFF}'!$A$4:$A$2000,\"<=\"&MIN(EOMONTH(#{mon.(a)},0),$F$2))/10^12")), 'ne1')
fcol(NE, 'C', a + 1, z, "=(B#{a + 1}/B#{a}-1)*100")

a, z = pos[2]
put.("E#{a - 1}", 'Weeks: early Aug'); put.("F#{a - 1}", 'Weeks: late Nov')
%w[2026-08-03 2026-08-10 2026-08-17].each_with_index { |d, i| put.("E#{a + i}", serial(d)) }
%w[2026-11-09 2026-11-23 2026-11-30].each_with_index { |d, i| put.("F#{a + i}", serial(d)) }
avg3 = ->(rng, c) { "SUMPRODUCT(SUMIFS(#{rng},#{LWD},$#{c}$#{a}:$#{c}$#{a + 2}))/3" }
tot = "'#{LW}'!$C$4:$C$400"
put.("E#{a + 4}", 'Total increase (T)'); set_formula(NE, "F#{a + 4}", "=(#{avg3.(tot, 'F')}-#{avg3.(tot, 'E')})/10^12")
fcol(NE, 'B', a, z - 1, "=(#{avg3.(wk_range.("$A#{a}"), 'F')}-#{avg3.(wk_range.("$A#{a}"), 'E')})/10^12")
set_formula(NE, "B#{z}", "=F#{a + 4}-SUM(B#{a}:B#{z - 1})")
fcol(NE, 'C', a, z, "=B#{a}/$F$#{a + 4}*100")

a, z = pos[3]
crit = "#{LWD},\">=\"&#{mon.(a)},#{LWD},\"<=\"&EOMONTH(#{mon.(a)},0)"
s = ->(name) { "SUMIFS(#{wk_range.(name)},#{crit})" }
cnt = "COUNTIFS(#{crit})*10^12"
fcol(NE, 'B', a, z - 1, "=SUMIFS(#{tot},#{crit})/(#{cnt})")
fcol(NE, 'C', a, z - 1, "=(SUMIFS(#{tot},#{crit})-#{s.('"DeepSeek"')}-#{s.('"Tencent"')})/(#{cnt})")
fcol(NE, 'D', a, z - 1, '=(' + ['Anthropic', 'OpenAI', 'Google', 'xAI', 'Meta (Llama)', 'Mistral', 'Amazon', 'NVIDIA'].map { |l| s.(q(l)) }.join('+') + ")/(#{cnt})")
md = ->(c) { "AVERAGEIFS('#{NI}'!$#{c}$4:$#{c}$400,'#{NI}'!$A$4:$A$400,\">=\"&#{mon.(z)},'#{NI}'!$A$4:$A$400,\"<=\"&$F$2)" }
set_formula(NE, "B#{z}", "=#{md.('B')}*7/10^12")
set_formula(NE, "C#{z}", "=(#{md.('B')}-#{md.('C')}-#{md.('D')})*7/10^12")
set_formula(NE, "D#{z}", "=#{md.('E')}*7/10^12")

a, z = pos[4]
fcol(NE, 'B', a, z, "=#{at.(CA, '"Total tokens, all ranked apps (B)"', "DATEVALUE($A#{a})-6")}/1000")
nopr = blocks.find { |b| b['n'] == 4 }['rows'].reverse.take_while { |r| r[2].nil? }.size # weeks the note shows without a PR point stay blank
fcol(NE, 'C', a, z - nopr, "=#{at.(PRS, '"Total"', "DATEVALUE($A#{a})")}/10^6")

ni = ->(c, fam, r) { "SUMIFS('#{NI}'!$#{c}$4:$#{c}$400,'#{NI}'!$G$4:$G$400,\"#{fam}\",'#{NI}'!$H$4:$H$400,#{r})" }
a, z = pos[5]
fcol(NE, 'B', a, z, "=#{ni.('N', 'Claude Opus', mon.(a))}")
fcol(NE, 'C', a, z, "=#{ni.('J', 'Claude Opus', mon.(a))}")
a, z = pos[9]
{ 'B' => 'K', 'C' => 'L', 'D' => 'M' }.each { |c, src| fcol(NE, c, a, z, "=#{ni.(src, 'ALL priced', mon.(a))}/#{ni.(src, 'ALL priced', mon.("$#{a}"))}*100") }
a, z = pos[6]
fcol(NE, 'B', a, z, "=INDEX('#{NI}'!$P$4:$P$400,MATCH($A#{a},'#{NI}'!$O$4:$O$400,0))")
a, z = pos[8]
%w[B C D E F].each_with_index { |c, i| src = %w[S T U V W][i]; fcol(NE, c, a, z, "=INDEX('#{NI}'!$#{src}$4:$#{src}$400,MATCH(#{mon.(a)},'#{NI}'!$R$4:$R$400,0))") }

a, z = pos[7]
put.("E#{a - 1}", 'Launch date'); put.("F#{a - 1}", 'Lab')
[%w[2026-09-21 Anthropic], %w[2026-09-10 DeepSeek], %w[2026-07-09 OpenAI], %w[2026-09-22 OpenAI], %w[2026-06-30 Anthropic]].each_with_index { |(d, l), i| put.("E#{a + i}", serial(d)); put.("F#{a + i}", l) }
w0 = "($E#{a}-WEEKDAY($E#{a},2)+1)"
grow = ->(rng) { "=(SUMIFS(#{rng},#{LWD},#{w0}+28)/((SUMIFS(#{rng},#{LWD},#{w0}-14)+SUMIFS(#{rng},#{LWD},#{w0}-7))/2)-1)*100" }
fcol(NE, 'B', a, z, grow.(wk_range.("$F#{a}")))
fcol(NE, 'C', a, z, grow.(tot))
osa(tell("set s to worksheet #{q(NE)} of wb\nset number format of range \"F2\" of s to \"d-mmm-yy\"\nset number format of range \"E#{pos[2][0]}:F#{pos[2][0] + 2}\" of s to \"d-mmm-yy\"\nset number format of range \"F#{pos[2][0] + 4}\" of s to \"0.0\"\nset number format of range \"E#{a}:E#{z}\" of s to \"d-mmm-yy\""), 'ne_fmt')

# quarterly exhibits: labels such as "Q3'26" or "Q4'26 QTD"
sw = "'Data_Similarweb'!"
swd = "#{sw}$A$4:INDEX(#{sw}$A$4:$A$300,MATCH(\"United States*\",#{sw}$A$4:$A$300,0)-1)" # the worldwide block ends above the US block
swc = ->(dom) { c = "MATCH(\"#{dom}\",#{sw}$A$3:$M$3,0)"; "INDEX(#{sw}$A$4:$M$4,1,#{c}):INDEX(#{sw}$A$4:$M$300,MATCH(\"United States*\",#{sw}$A$4:$A$300,0)-1,#{c})" }
qs = ->(r, back = 0) { "DATE(2000+MID($A#{r},4,2),MID($A#{r},2,1)*3-2-#{3 * back},1)" }
qavg = ->(rng, dates, r, back = 0) { "AVERAGEIFS(#{rng},#{dates},\">=\"&#{qs.(r, back)},#{dates},\"<=\"&EOMONTH(#{qs.(r, back)},2))" }
qoq = ->(rng, dates, r) { "=(#{qavg.(rng, dates, r)}/#{qavg.(rng, dates, r, 1)}-1)*100" }
a, z = pos[10]
rq = ->(r, b) { "SUMIFS('#{rv}'!$B$15:$B$22,'#{rv}'!$A$15:$A$22,EOMONTH(#{qs.(r, b)},2))" }
fcol(NE, 'B', a, z - 1, "=(#{rq.(a, 0)}/#{rq.(a, 1)}-1)*100")
fcol(NE, 'C', a, z, qoq.(wk_range.('"Anthropic"'), LWD, a))
fcol(NE, 'D', a, z, qoq.(swc.('claude.ai'), swd, a))
seg = ->(r, name) { "=SUMIFS('Data_DDOG_Segments'!$E$4:$E$200,'Data_DDOG_Segments'!$A$4:$A$200,SUBSTITUTE(LEFT($A#{r},5),\"'\",\"-\"),'Data_DDOG_Segments'!$C$4:$C$200,#{name})" }
a, z = pos[11]
fcol(NE, 'B', a, z, seg.(a, '"OpenAI"'))
dau = "'Data_SensorTower_DAU'!$A$4:$A$1500"
fcol(NE, 'C', a, z, qoq.(col_by('Data_SensorTower_DAU', '"DAU: ChatGPT"', 1500), dau, a))
fcol(NE, 'D', a, z, qoq.(swc.('chatgpt.com'), swd, a))
app = "'Data_SensorTower_Apps'!"
mrev = ->(r, b) { "SUMPRODUCT(($R)*(LEFT(#{app}$A$4:$A$100,4)=TEXT(#{qs.(r, b)},\"yyyy\"))*(ROUNDUP(VALUE(\"0\"&MID(#{app}$A$4:$A$100,6,2))/3,0)=MONTH(EOMONTH(#{qs.(r, b)},2))/3))".sub('($R)', "(#{app}$R$4:$R$100)") }
mcnt = ->(r, b) { mrev.(r, b).sub("(#{app}$R$4:$R$100)", "(#{app}$R$4:$R$100<>\"\")") }
fcol(NE, 'E', a, z, "=((#{mrev.(a, 0)}/#{mcnt.(a, 0)})/(#{mrev.(a, 1)}/#{mcnt.(a, 1)})-1)*100")
a, z = pos[12]
%w[B C D].each { |c| fcol(NE, c, a, z, seg.(a, "#{c}$#{a - 1}")) }
osa(tell("set s to worksheet #{q(NE)} of wb\n" + blocks.flat_map { |b|
  r0, r1 = pos[b['n']]
  (1...b['header'].size).map { |i| c = cn(i + 1); vals = b['rows'].map { |r| r[i] }.compact; dec = vals.map { |v| (v % 1).abs < 1e-9 ? 0 : ((v * 10 % 1).abs < 1e-6 ? 1 : 2) }.max; "set number format of range \"#{c}#{r0}:#{c}#{r1}\" of s to \"#,##0#{dec.zero? ? '' : '.' + '0' * dec}\"" }
}.join("\n")), 'ne_nf')

osa(tell("set calculation to calculation automatic\ncalculate full\nsave wb"), 'lk_save')

# ---------- check: no typed number left in a range that should be linked ----------
typed = LINKED.map do |sheet, c, r0, r1|
  fs = osa(tell("set v to formula of range \"#{c}#{r0}:#{c}#{r1}\" of worksheet #{q(sheet)} of wb\nif class of v is not list then return v as string\nset r to \"\"\nrepeat with x in v\nset r to r & (character 1 of ((item 1 of x as string) & \" \")) & \"|\"\nend repeat\nreturn r"), 'lk_typed')
  k = r0 == r1 ? (fs.start_with?('=') ? 0 : 1) : fs.split('|').count { |x| x !~ /\A=/ }
  k.zero? ? nil : "#{sheet} #{c}#{r0}:#{c}#{r1} (#{k})"
end.compact
puts "linked ranges: #{LINKED.size}, with typed cells left: #{typed.size}"; typed.first(10).each { |x| puts "  #{x}" }
TU.qa('link_workbook', 'no typed numbers left in linked ranges', typed.empty?, "#{LINKED.size} ranges#{typed.empty? ? '' : '; ' + typed.first(3).join(', ')}")

# ---------- check: every linked exhibit cell against the values note_exhibits.rb computed (quarter-to-date rows move daily, so not checked) ----------
bad = []; n = 0
blocks.each do |b|
  r0, r1 = pos[b['n']]
  w = b['header'].size
  out = osa(tell("set v to value of range \"B#{r0}:#{cn(w)}#{r1}\" of worksheet #{q(NE)} of wb\nset res to \"\"\nrepeat with rw in v\nrepeat with x in rw\nset res to res & (x as string) & \"|\"\nend repeat\nend repeat\nreturn res"), 'ne_chk').split('|', -1)
  b['rows'].each_with_index { |r, i| next if r[0].to_s.include?('QTD'); r[1..].each_with_index { |e, j| g = out[i * (w - 1) + j]; next if e.nil? && g.to_s == ''; n += 1; gv = (Float(g) rescue nil); tol = [e.to_f.abs * 0.012, 0.6 * (e.to_f % 1 == 0 ? 1 : 0.1)].max; bad << "Ex #{b['n']} #{r[0]} #{b['header'][j + 1]}: #{g} vs #{e}" if gv.nil? || e.nil? || (gv - e).abs > tol } }
end
puts "Note Exhibits: #{n} linked cells checked, #{bad.size} differ"
bad.first(20).each { |x| puts "  #{x}" }
TU.qa('link_workbook', 'note exhibit links match computed values', bad.empty?, "#{n} cells, #{bad.size} differ#{bad.empty? ? '' : ': ' + bad.first(3).join('; ')}")
