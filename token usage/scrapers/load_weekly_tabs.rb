# Peter's build list (22-Dec-2026): four weekly analysis tabs, every number a formula to a data tab.
#   Weekly Summary           total tokens + what drove each peak, top labs open / closed / rest, requests, tokens per request, price
#   Open vs Closed Drivers   tokens, requests, tokens per request, caching, tool calls; what is inside one request; what drives the gap
#   Coding Split             Claude Code and Codex separately; what else grew at OpenAI and Anthropic; other coding tools
#   Price and Spend          price, tokens, spend (Jevons), dollars per 1,000 requests
# Also builds Data_OR_Weekly_Drivers from clean/or_weekly_drivers.csv (weekly_drivers.rb).
# Usage: load_weekly_tabs.rb             (in --build) refreshes the data tab and adds rows for new weeks; charts and any notes drawn on them stay
#        load_weekly_tabs.rb --rebuild   recreates the four tabs and charts (anything drawn on them is lost; back up first)
require_relative 'build_workbook'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nset calculation to calculation manual\nend tell), 'open_wt')
DR = 'Data_OR_Weekly_Drivers'; LW = 'Data_OR_Lab_Weekly_Long'; OCL = 'Data_OR_OpenClosed_Long'; RQ = 'Weekly Requests_Lab'; OC = 'Open Closed'
CAP = 'Data_OR_CodingApps_Weekly'; SO = 'Data_SoAI_Weekly'; SCL = 'Data_SoAI_Coding_Labs'; OFFD = 'Data_OR_Daily_Official'
SUM = 'Weekly Summary'; DRV = 'Open vs Closed Drivers'; COD = 'Coding Split'; PRI = 'Price and Spend'

csv = CSV.read(File.join(TU::ROOT, 'clean', 'or_weekly_drivers.csv'), headers: true)
add_data_tab(DR, ['Week starting'] + csv.headers[1..], csv.map { |r| [r[0]] + csv.headers[1..].map { |h| v = r[h]; v.to_s =~ /\A\d+\z/ ? v.to_f : v } },
             "Weekly series not held on other data tabs. Tokens: OpenRouter's official per-model dataset (top 50 models a day). Requests: per-model feed; blank where days are missing; TypeSafe in October is estimated from its tokens at 3.2K per request. Built by scrapers/weekly_drivers.rb.")
osa(tell("set s to worksheet #{q(DR)} of wb\nset number format of range \"A4:A400\" of s to \"d-mmm-yy\"\nset number format of range \"B4:AB400\" of s to \"#,##0\"\nset wrap text of range \"A3:AB3\" of s to true\nset bold of font object of range \"A3:AB3\" of s to true\nset wrap text of range \"A1\" of s to false\nset column width of range \"A:AB\" of s to 14"), 'dr_fmt')
LASTW = ENV['WEEKLY_TABS_LAST'] || csv.map { |r| r[0] }.max # override only to test adding a week

ix = ->(sheet, h, d) { "INDEX('#{sheet}'!$B$4:$DZ$400,MATCH(#{d},'#{sheet}'!$A$4:$A$400,0),MATCH(\"#{h}\",'#{sheet}'!$B$3:$DZ$3,0))" }
dr = ->(h, d) { ix.(DR, h, d) }
lab = ->(h, d) { "IFERROR(#{ix.(LW, h, d)},0)" }
# a lab's tokens: the lab chart; when the lab is off the chart that week, the official per-model dataset
labf = ->(h, d, h2 = h) { "IF(#{lab.(h, d)}>0,#{lab.(h, d)},#{dr.("#{h2} tokens", d)})" }
nl = ->(f) { "IF(#{f}=0,\"n/l\",#{f})" }
wk = ->(col, r) { "SUMIFS('#{OC}'!$#{col}$5:$#{col}$1500,'#{OC}'!$A$5:$A$1500,\">=\"&$A#{r},'#{OC}'!$A$5:$A$1500,\"<\"&$A#{r}+7)" }
so = ->(col, r) { "INDEX('#{SO}'!$#{col}$4:$#{col}$400,MATCH($A#{r},'#{SO}'!$A$4:$A$400,0))" }
sone = ->(col, r) { "IFERROR(#{so.(col, r)},\"n/a\")" }
other = ->(sheet, col, r) { "INDEX('#{sheet}'!$#{col}$#{R0[sheet]}:$#{col}$400,MATCH($A#{r},'#{sheet}'!$A$#{R0[sheet]}:$A$400,0))" }
R0 = { SUM => 66, DRV => 86, COD => 66, PRI => 66 }.freeze # first data row; group names two rows up, headers one row up

d1 = '#,##0.0'; pc = '0%'
# --- columns: [group, header, formula for row r, number format] ---
COLS = {}
COLS[SUM] = [
  ['Total', 'Week starting', nil, 'd-mmm-yy'],
  ['Total', 'Total tokens (T)', ->(r) { "=#{ix.(LW, 'Total', "$A#{r}")}/10^12" }, d1],
  ['Total', 'Growth vs. prior week', ->(r) { "=B#{r}/(#{ix.(LW, 'Total', "$A#{r}-7")}/10^12)-1" }, pc],
  ['Total', 'MoM growth (vs. 4 weeks earlier)', ->(r) { "=B#{r}/(#{ix.(LW, 'Total', "$A#{r}-28")}/10^12)-1" }, pc],
  ['Total', 'What drove it (largest model moves vs. 4 weeks earlier)', nil, '@'],
  ['Closed-weight tokens (T)', 'OpenAI', ->(r) { "=(#{lab.('OpenAI', "$A#{r}")}-#{dr.('gpt-oss (open-weight) tokens', "$A#{r}")})/10^12" }, d1],
  ['Closed-weight tokens (T)', 'Anthropic', ->(r) { "=#{lab.('Anthropic', "$A#{r}")}/10^12" }, d1],
  ['Closed-weight tokens (T)', 'Google', ->(r) { "=(#{lab.('Google', "$A#{r}")}-#{dr.('Google open models (Gemma) tokens', "$A#{r}")})/10^12" }, d1],
  ['Closed-weight tokens (T)', 'Other closed', ->(r) { "=#{ix.(OCL, 'Closed-weight tokens', "$A#{r}")}/10^12-SUM(F#{r}:H#{r})" }, d1],
  ['Open-weight tokens (T)', 'DeepSeek', ->(r) { "=#{lab.('DeepSeek', "$A#{r}")}/10^12" }, d1],
  ['Open-weight tokens (T)', 'Tencent', ->(r) { "=#{labf.('Tencent', "$A#{r}")}/10^12" }, d1],
  ['Open-weight tokens (T)', 'Z.ai', ->(r) { "=#{labf.('Z.ai', "$A#{r}")}/10^12" }, d1],
  ['Open-weight tokens (T)', 'Other open', ->(r) { "=#{ix.(OCL, 'Open-weight tokens', "$A#{r}")}/10^12-SUM(J#{r}:L#{r})" }, d1],
  ['Open-weight tokens (T)', 'Stealth (weights unknown)', ->(r) { "=B#{r}-SUM(F#{r}:M#{r})" }, d1],
  ['Open vs. closed', 'Closed-weight total (T)', ->(r) { "=SUM(F#{r}:I#{r})" }, d1],
  ['Open vs. closed', 'Open-weight total (T)', ->(r) { "=SUM(J#{r}:M#{r})" }, d1],
  ['Open vs. closed', 'Open-weight share', ->(r) { "=P#{r}/(O#{r}+P#{r})" }, pc],
  ['Text requests (M)', 'Total', ->(r) { "=#{ix.(RQ, 'Grand Total', "$A#{r}")}/10^6" }, '#,##0'],
  *['OpenAI', 'Anthropic', 'Google', 'DeepSeek', 'Z.AI', 'Tencent'].map { |l| ['Text requests (M)', l == 'Z.AI' ? 'Z.ai' : l, ->(r) { "=#{nl.("#{ix.(RQ, l, "$A#{r}")}/10^6")}" }, '#,##0'] },
  ['Text requests (M)', 'Others', ->(r) { "=R#{r}-SUM(S#{r}:X#{r})" }, '#,##0'],
  ['Tokens per request (K)', 'All text models', ->(r) { "=SUMIFS('#{OFFD}'!$C$4:$C$2000,'#{OFFD}'!$A$4:$A$2000,\">=\"&$A#{r},'#{OFFD}'!$A$4:$A$2000,\"<\"&$A#{r}+7)/(R#{r}*10^6)/1000" }, d1],
  *[['OpenAI', 'S'], ['Anthropic', 'T'], ['Google', 'U'], ['DeepSeek', 'V']].map { |l, c| ['Tokens per request (K)', l, ->(r) { "=IFERROR(#{lab.(l, "$A#{r}")}/(#{c}#{r}*10^6)/1000,\"n/a\")" }, d1] },
  ['Price paid per 1M tokens ($)', 'All models', ->(r) { "=#{sone.('O', r)}" }, '0.00'],
  ['Price paid per 1M tokens ($)', 'Closed-weight', ->(r) { "=#{sone.('Q', r)}" }, '0.00'],
  ['Price paid per 1M tokens ($)', 'Open-weight', ->(r) { "=#{sone.('P', r)}" }, '0.00'],
  *[['Meta (Muse)'], ['Xiaomi'], ['MiniMax'], ['Moonshot'], ['Qwen'], ['NVIDIA'], ['xAI'], ['StepFun'], %w[Typesafe TypeSafe]].map { |l, l2| ['Other labs, tokens (T)', l2 || l, ->(r) { "=#{nl.("(#{labf.(l, "$A#{r}", l2 || l)}/10^12)")}" }, d1] }
]
comp = ->(den, cols) { cols.map { |g, h, f| [g, h, ->(r) { "=(#{f.(r)})/(#{wk.(den, r)})/1000" }, d1] } }
COLS[DRV] = [
  ['Tokens and requests', 'Week starting', nil, 'd-mmm-yy'],
  ['Tokens and requests', 'Closed-weight tokens (T)', ->(r) { "=#{wk.('F', r)}/10^12" }, d1],
  ['Tokens and requests', 'Open-weight tokens (T)', ->(r) { "=#{wk.('N', r)}/10^12" }, d1],
  ['Tokens and requests', 'Closed-weight requests (M)', ->(r) { "=#{wk.('G', r)}/10^6" }, '#,##0'],
  ['Tokens and requests', 'Open-weight requests (M)', ->(r) { "=#{wk.('O', r)}/10^6" }, '#,##0'],
  ['Tokens and requests', 'of which TypeSafe (closed, M)', ->(r) { "=#{dr.('TypeSafe requests', "$A#{r}")}/10^6" }, '#,##0'],
  ['Open-weight share', 'Share of tokens', ->(r) { "=#{other.(SUM, 'Q', r)}" }, pc],
  ['Open-weight share', 'Share of requests', ->(r) { "=E#{r}/(D#{r}+E#{r})" }, pc],
  ['Open-weight share', 'Share of requests excl. TypeSafe', ->(r) { "=E#{r}/(D#{r}+E#{r}-F#{r})" }, pc],
  ['Open-weight share', 'Share of text requests', ->(r) { "=IF(#{dr.('Open-weight text requests', "$A#{r}")}=0,\"n/a\",#{dr.('Open-weight text requests', "$A#{r}")}/(#{dr.('Open-weight text requests', "$A#{r}")}+#{dr.('Closed-weight text requests', "$A#{r}")}))" }, pc],
  ['Tokens per request (K)', 'Closed-weight', ->(r) { "=B#{r}*1000/D#{r}" }, d1],
  ['Tokens per request (K)', 'Open-weight', ->(r) { "=C#{r}*1000/E#{r}" }, d1],
  ['Cached share of input', 'Closed-weight', ->(r) { "=#{wk.('E', r)}/#{wk.('B', r)}" }, pc],
  ['Cached share of input', 'Open-weight', ->(r) { "=#{wk.('M', r)}/#{wk.('J', r)}" }, pc],
  ['Tool calls per request', 'Closed-weight', ->(r) { "=#{wk.('H', r)}/#{wk.('G', r)}" }, '0.00'],
  ['Tool calls per request', 'Open-weight', ->(r) { "=#{wk.('P', r)}/#{wk.('O', r)}" }, '0.00'],
  *comp.('G', [['Inside one closed-weight request (K)', 'Fresh input', ->(r) { "#{wk.('B', r)}-#{wk.('E', r)}" }], ['Inside one closed-weight request (K)', 'Cached input', ->(r) { wk.('E', r) }],
               ['Inside one closed-weight request (K)', 'Reasoning', ->(r) { wk.('D', r) }], ['Inside one closed-weight request (K)', 'Visible output', ->(r) { wk.('C', r) }]]),
  *comp.('O', [['Inside one open-weight request (K)', 'Fresh input', ->(r) { "#{wk.('J', r)}-#{wk.('M', r)}" }], ['Inside one open-weight request (K)', 'Cached input', ->(r) { wk.('M', r) }],
               ['Inside one open-weight request (K)', 'Reasoning', ->(r) { wk.('L', r) }], ['Inside one open-weight request (K)', 'Visible output', ->(r) { wk.('K', r) }]]),
  ['Tokens per request (K), excl. TypeSafe', 'Closed-weight excl. TypeSafe', ->(r) { "=(B#{r}-#{dr.('TypeSafe tokens', "$A#{r}")}/10^12)*1000/(D#{r}-F#{r})" }, d1]
]
app = ->(a, r) { "IFERROR(#{ix.(CAP, "#{a} tokens (B)", "$A#{r}")},0)/1000" }
fam = ->(f, r) { "#{dr.("#{f} tokens", "$A#{r}")}/10^12" }
prog = ->(l, r) { "SUMIFS('#{SCL}'!$D$4:$D$5000,'#{SCL}'!$A$4:$A$5000,$A#{r},'#{SCL}'!$B$4:$B$5000,\"tokens\",'#{SCL}'!$C$4:$C$5000,\"#{l}\")" }
cod4 = ->(r) { "AVERAGEIFS('#{CAP}'!$BH$4:$BH$400,'#{CAP}'!$A$4:$A$400,\">\"&$A#{r}-28,'#{CAP}'!$A$4:$A$400,\"<=\"&$A#{r})/1000".gsub("'#{CAP}'!$BH$4:$BH$400", "INDEX('#{CAP}'!$B$4:$DZ$400,0,MATCH(\"Total tokens, all ranked apps (B)\",'#{CAP}'!$B$3:$DZ$3,0))") }
COLS[COD] = [
  ['Claude Code and Codex', 'Week starting', nil, 'd-mmm-yy'],
  ['Claude Code and Codex', 'Claude Code tokens (T)', ->(r) { "=#{app.('Claude Code', r)}" }, d1],
  ['Claude Code and Codex', 'Codex tokens (T)', ->(r) { "=#{app.('Codex', r)}" }, d1],
  ['Claude Code and Codex', 'All coding tools (T)', ->(r) { "=#{ix.(CAP, 'Total tokens, all ranked apps (B)', "$A#{r}")}/1000" }, d1],
  ['Claude Code and Codex', 'Claude Code share of coding tokens', ->(r) { "=B#{r}/D#{r}" }, pc],
  ['Claude Code and Codex', 'Codex share of coding tokens', ->(r) { "=C#{r}/D#{r}" }, pc],
  ['Tool vs. its lab (a ratio, not a share: tools also run other labs\' models)', 'Claude Code / Anthropic tokens', ->(r) { "=B#{r}/(#{lab.('Anthropic', "$A#{r}")}/10^12)" }, pc],
  ['Tool vs. its lab (a ratio, not a share: tools also run other labs\' models)', 'Codex / OpenAI tokens', ->(r) { "=C#{r}/(#{lab.('OpenAI', "$A#{r}")}/10^12)" }, pc],
  ['OpenAI + Anthropic tokens: coding vs. other (T, estimate)', 'OpenAI coding', ->(r) { "=IF(#{prog.('OpenAI', r)}=0,\"n/a\",#{prog.('OpenAI', r)}*#{cod4.(r)})" }, d1],
  ['OpenAI + Anthropic tokens: coding vs. other (T, estimate)', 'OpenAI other', ->(r) { "=IF(I#{r}=\"n/a\",\"n/a\",#{lab.('OpenAI', "$A#{r}")}/10^12-I#{r})" }, d1],
  ['OpenAI + Anthropic tokens: coding vs. other (T, estimate)', 'Anthropic coding', ->(r) { "=IF(#{prog.('Anthropic', r)}=0,\"n/a\",#{prog.('Anthropic', r)}*#{cod4.(r)})" }, d1],
  ['OpenAI + Anthropic tokens: coding vs. other (T, estimate)', 'Anthropic other', ->(r) { "=IF(K#{r}=\"n/a\",\"n/a\",#{lab.('Anthropic', "$A#{r}")}/10^12-K#{r})" }, d1],
  *[['OpenAI Luna (small)', 'GPT Luna'], ['OpenAI Sol', 'GPT Sol']].map { |h, f| ['OpenAI + Anthropic tokens by model family (T)', h, ->(r) { "=#{fam.(f, r)}" }, d1] },
  ['OpenAI + Anthropic tokens by model family (T)', 'Other OpenAI', ->(r) { "=#{lab.('OpenAI', "$A#{r}")}/10^12-M#{r}-N#{r}" }, d1],
  *[['Claude Opus', 'Claude Opus'], ['Claude Sonnet', 'Claude Sonnet'], ['Claude Haiku', 'Claude Haiku']].map { |h, f| ['OpenAI + Anthropic tokens by model family (T)', h, ->(r) { "=#{fam.(f, r)}" }, d1] },
  ['OpenAI + Anthropic tokens by model family (T)', 'Other Claude', ->(r) { "=#{lab.('Anthropic', "$A#{r}")}/10^12-SUM(P#{r}:R#{r})" }, d1],
  *['Hermes Agent', 'OpenClaw'].map { |a| ['Personal assistants (T)', a, ->(r) { "=#{app.(a, r)}" }, d1] },
  *['pi', 'Kilo Code', 'Strix', 'DeepSeek Harness', 'omp'].map { |a| ['Other coding tools (T)', a, ->(r) { "=#{app.(a, r)}" }, d1] },
  ['Other coding tools (T)', 'All others', ->(r) { "=D#{r}-B#{r}-C#{r}-SUM(T#{r}:Z#{r})" }, d1]
]
COLS[PRI] = [
  ['Index (week of 5-Jan = 1)', 'Week starting', nil, 'd-mmm-yy'],
  ['Index (week of 5-Jan = 1)', 'Paid tokens', ->(r) { "=#{so.('L', r)}" }, d1],
  ['Index (week of 5-Jan = 1)', 'Spend', ->(r) { "=#{so.('M', r)}" }, d1],
  ['Index (week of 5-Jan = 1)', 'Price per token', ->(r) { "=#{so.('N', r)}" }, '0.00'],
  ['Price paid per 1M tokens ($)', 'All models', ->(r) { "=#{so.('O', r)}" }, '0.00'],
  ['Price paid per 1M tokens ($)', 'Closed-weight', ->(r) { "=#{so.('Q', r)}" }, '0.00'],
  ['Price paid per 1M tokens ($)', 'Open-weight', ->(r) { "=#{so.('P', r)}" }, '0.00'],
  ['Tokens per request (K)', 'All models', ->(r) { "=#{so.('B', r)}/#{so.('C', r)}/1000" }, d1],
  ['Dollars per 1,000 requests (estimate)', 'All models', ->(r) { "=E#{r}*H#{r}" }, '0.00'],
  ['Dollars per 1,000 requests (estimate)', 'Closed-weight', ->(r) { "=IFERROR(F#{r}*#{other.(DRV, 'K', r)},\"n/a\")" }, '0.00'],
  ['Dollars per 1,000 requests (estimate)', 'Open-weight', ->(r) { "=IFERROR(G#{r}*#{other.(DRV, 'L', r)},\"n/a\")" }, '0.00'],
  ['Dollars per 1,000 requests (estimate)', 'Cost per request, closed / open (x)', ->(r) { "=IFERROR(J#{r}/K#{r},\"n/a\")" }, '0.0'],
  ['Why closed costs more', 'Price per token, closed / open (x)', ->(r) { "=F#{r}/G#{r}" }, '0.0'],
  ['Why closed costs more', 'Tokens per request, closed / open (x)', ->(r) { "=IFERROR(#{other.(DRV, 'K', r)}/#{other.(DRV, 'L', r)},\"n/a\")" }, '0.00'],
  ['Excl. TypeSafe', 'Closed-weight excl. TypeSafe ($)', ->(r) { "=IFERROR(F#{r}*#{other.(DRV, 'Y', r)},\"n/a\")" }, '0.00'],
  ['Excl. TypeSafe', 'Cost per request, closed excl. TypeSafe / open (x)', ->(r) { "=IFERROR(O#{r}/K#{r},\"n/a\")" }, '0.0']
]
FIRST = { SUM => '2026-01-05', DRV => '2026-05-18', COD => '2026-01-05', PRI => '2026-01-05' }.freeze
LASTROW = COLS.keys.map { |s| e = s == PRI ? '2026-11-23' : LASTW; [s, R0[s] + (Date.parse(e) - Date.parse(FIRST[s])).to_i / 7] }.to_h

fill = lambda do |s, a, z| # formulas for rows a..z
  osa(tell("set value of range \"A#{R0[s]}\" of worksheet #{q(s)} of wb to #{serial(FIRST[s])}"), 'wt_a') if a == R0[s]
  af = [a, R0[s] + 1].max
  osa(tell("set formula of range \"A#{af}:A#{z}\" of worksheet #{q(s)} of wb to \"=A#{af - 1}+7\""), 'wt_a2') if z >= af
  b = ["set s to worksheet #{q(s)} of wb"]
  COLS[s].each_with_index { |(_, _, f, nf), i| c = cn(i + 1); b << "set formula of range \"#{c}#{a}:#{c}#{z}\" of s to #{q(f.(a))}" if f; b << "set number format of range \"#{c}#{a}:#{c}#{z}\" of s to \"#{nf}\"" }
  b << "set horizontal alignment of range \"B#{a}:#{cn(COLS[s].size)}#{z}\" of s to horizontal align right"
  b << "set horizontal alignment of range \"E#{a}:E#{z}\" of s to horizontal align left" if s == SUM
  osa(tell(b.join("\n")), "wt_fill_#{s}")
end
names = osa(tell("set r to \"\"\nrepeat with s in (get worksheets of wb)\nset r to r & (name of s) & \"|\"\nend repeat\nreturn r"), 'wt_names').split('|')
if !ARGV.include?('--rebuild') && ([SUM, DRV, COD, PRI] - names).empty?
  ext = []
  [SUM, DRV, COD].each do |s|
    l = sheet_info(s, 'A', R0[s], 400); next unless LASTROW[s] > l
    fill.(s, l + 1, LASTROW[s]); ext << [s, l, LASTROW[s]]; puts "#{s}: +#{LASTROW[s] - l} weeks"
  end
  File.write(File.join(TU::RAW, 'build_log_weekly_tabs.json'), JSON.generate('charts' => ext)) if ext.any? # extend_charts.rb moves the charts
  osa(tell("set calculation to calculation automatic\ncalculate\nsave wb"), 'wt_save')
  exit
end
_f = File.join(__dir__, 'weekly_tabs_charts.rb'); eval(File.read(_f), binding, _f) # shares the lambdas above
