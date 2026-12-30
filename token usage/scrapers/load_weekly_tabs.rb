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
# Growth without outliers (BD:BJ) and BYO key volume (BL:BQ) on Weekly Summary are off until Peter confirms them (Andrew, 30-Dec-2026).
# To add them back: WEEKLY_TABS_EXTRAS=1 ruby scrapers/load_weekly_tabs.rb (once; the daily refresh then keeps them up to date).
EXTRAS = ENV['WEEKLY_TABS_EXTRAS'] == '1'
has_block = ->(c) { osa(tell("try\nreturn (value of range \"#{c}65\" of worksheet \"Weekly Summary\" of wb) as string\non error\nreturn \"\"\nend try"), "wt_has_#{c}").strip == 'Week starting' }
SHOW_BYO = EXTRAS || has_block.('BL')
byo_h = csv.headers.grep(/BYO key/)
csv.each { |r| byo_h.each { |h| r.delete(h) } } unless SHOW_BYO
add_data_tab(DR, ['Week starting'] + csv.headers[1..], csv.map { |r| [r[0]] + csv.headers[1..].map { |h| v = r[h]; v.to_s =~ /\A\d+\z/ ? v.to_f : v } },
             "Weekly series not held on other data tabs. Tokens: OpenRouter's official per-model dataset (top 50 models a day). Requests: per-model feed; blank where days are missing; TypeSafe in October comes from Internet Archive captures. Like-for-like = text models only, without TypeSafe and stealth (unnamed test) models; 5-Oct to 26-Oct are estimates (october_estimate.rb: no per-model feed was saved).#{SHOW_BYO ? " BYO key = sent with the customer's own provider key (per-model feed, complete weeks from 9-Nov-2026)." : ""} Built by scrapers/weekly_drivers.rb.")
osa(tell("set s to worksheet #{q(DR)} of wb\nset number format of range \"A4:A400\" of s to \"d-mmm-yy\"\nset number format of range \"B4:AK400\" of s to \"#,##0\"\nset wrap text of range \"A3:AK3\" of s to true\nset bold of font object of range \"A3:AK3\" of s to true\nset wrap text of range \"A1\" of s to false\nset column width of range \"A:AK\" of s to 14"), 'dr_fmt')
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
tko = ->(k, p, r) { dr.("Taken out, #{k}: #{p}", "$A#{r}") } # unnamed test models and the three one-offs (weekly_drivers.rb), listed on the tab at AS84
tst = ->(r) { "#{dr.('TypeSafe tokens', "$A#{r}")}/10^12" }; tsi = ->(r) { dr.('TypeSafe input share of tokens', "$A#{r}") }
COLS[DRV] = [
  ['Tokens and requests', 'Week starting', nil, 'd-mmm-yy'],
  ['Tokens and requests', 'Closed-weight tokens (T)', ->(r) { "=#{wk.('F', r)}/10^12" }, d1],
  ['Tokens and requests', 'Open-weight tokens (T)', ->(r) { "=#{wk.('N', r)}/10^12" }, d1],
  ['Tokens and requests', 'Closed-weight requests (M)', ->(r) { "=#{wk.('G', r)}/10^6" }, '#,##0'],
  ['Tokens and requests', 'Open-weight requests (M)', ->(r) { "=#{wk.('O', r)}/10^6" }, '#,##0'],
  ['Tokens and requests', 'of which TypeSafe (closed, M)', ->(r) { "=#{dr.('TypeSafe requests', "$A#{r}")}/10^6" }, '#,##0'],
  ['Open-weight share', 'Share of tokens excl. one-offs', ->(r) { o = dr.('One-offs, share of tokens: open', "$A#{r}"); "=(#{other.(SUM, 'P', r)}-#{o}/10^12)/(#{other.(SUM, 'O', r)}+#{other.(SUM, 'P', r)}-(#{o}+#{dr.('One-offs, share of tokens: closed', "$A#{r}")})/10^12)" }, pc],
  # Main columns H and K leave TypeSafe out (Peter, 30-Dec); I and Y show the version with it. G, H, K, L, Q:X also leave out unnamed test models and three one-offs (Peter, 30-Dec): Hy4-Flash, Muse Ember 1.1, the September burst in GPT-5.6 Luna.
  ['Open-weight share', 'Share of requests excl. TypeSafe and one-offs', ->(r) { "=(E#{r}-#{tko.('open', 'requests', r)}/10^6)/(D#{r}+E#{r}-F#{r}-(#{tko.('open', 'requests', r)}+#{tko.('closed', 'requests', r)})/10^6)" }, pc],
  ['Open-weight share', 'Share of requests incl. TypeSafe', ->(r) { "=E#{r}/(D#{r}+E#{r})" }, pc],
  ['Open-weight share', 'Share of text requests', ->(r) { "=IF(#{dr.('Open-weight text requests', "$A#{r}")}=0,\"n/a\",#{dr.('Open-weight text requests', "$A#{r}")}/(#{dr.('Open-weight text requests', "$A#{r}")}+#{dr.('Closed-weight text requests', "$A#{r}")}))" }, pc],
  ['Tokens per request (K)', 'Closed-weight excl. TypeSafe and one-offs', ->(r) { "=(B#{r}-(#{dr.('TypeSafe tokens', "$A#{r}")}+#{tko.('closed', 'tokens', r)})/10^12)*1000/(D#{r}-F#{r}-#{tko.('closed', 'requests', r)}/10^6)" }, d1],
  ['Tokens per request (K)', 'Open-weight excl. one-offs', ->(r) { "=(C#{r}-#{tko.('open', 'tokens', r)}/10^12)*1000/(E#{r}-#{tko.('open', 'requests', r)}/10^6)" }, d1],
  ['Cached share of input', 'Closed-weight', ->(r) { "=#{wk.('E', r)}/#{wk.('B', r)}" }, pc],
  ['Cached share of input', 'Open-weight', ->(r) { "=#{wk.('M', r)}/#{wk.('J', r)}" }, pc],
  ['Tool calls per request', 'Closed-weight', ->(r) { "=#{wk.('H', r)}/#{wk.('G', r)}" }, '0.00'],
  ['Tool calls per request', 'Open-weight', ->(r) { "=#{wk.('P', r)}/#{wk.('O', r)}" }, '0.00'],
  # closed-weight breakdown without TypeSafe and unnamed test models (Peter's charts, 30-Dec): the week's token mix x closed tokens, less TypeSafe's own tokens (input and
  # visible output only) and the test models'. The four pieces add up to K. 5 to 26-Oct: load_october_split.rb
  *[['Fresh input', ->(r) { "#{wk.('B', r)}-#{wk.('E', r)}" }, ->(r) { "-#{tst.(r)}*#{tsi.(r)}" }], ['Cached input', ->(r) { wk.('E', r) }, ->(_) { '' }],
    ['Reasoning', ->(r) { wk.('D', r) }, ->(_) { '' }], ['Visible output', ->(r) { wk.('C', r) }, ->(r) { "-#{tst.(r)}*(1-#{tsi.(r)})" }]].map { |h, n, ts|
    ['Inside one closed-weight request (K), excl. TypeSafe and one-offs', h, ->(r) { "=((#{n.(r)})/#{wk.('F', r)}*B#{r}#{ts.(r)}-#{tko.('closed', h.downcase, r)}/10^12)*1000/(D#{r}-F#{r}-#{tko.('closed', 'requests', r)}/10^6)" }, d1] },
  *[['Fresh input', ->(r) { "#{wk.('J', r)}-#{wk.('M', r)}" }], ['Cached input', ->(r) { wk.('M', r) }], ['Reasoning', ->(r) { wk.('L', r) }], ['Visible output', ->(r) { wk.('K', r) }]].map { |h, n|
    ['Inside one open-weight request (K), excl. one-offs', h, ->(r) { "=((#{n.(r)})-#{tko.('open', h.downcase, r)})/(#{wk.('O', r)}-#{tko.('open', 'requests', r)})/1000" }, d1] },
  ['Tokens per request (K), incl. TypeSafe', 'Closed-weight incl. TypeSafe', ->(r) { "=B#{r}*1000/D#{r}" }, d1]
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
  ['Dollars per 1,000 requests (estimate)', 'Closed-weight excl. TypeSafe and one-offs', ->(r) { "=IFERROR(F#{r}*#{other.(DRV, 'K', r)},\"n/a\")" }, '0.00'],
  ['Dollars per 1,000 requests (estimate)', 'Open-weight excl. one-offs', ->(r) { "=IFERROR(G#{r}*#{other.(DRV, 'L', r)},\"n/a\")" }, '0.00'],
  ['Dollars per 1,000 requests (estimate)', 'Cost per request, closed excl. TypeSafe and one-offs / open (x)', ->(r) { "=IFERROR(J#{r}/K#{r},\"n/a\")" }, '0.0'],
  ['Why closed costs more', 'Price per token, closed / open (x)', ->(r) { "=F#{r}/G#{r}" }, '0.0'],
  ['Why closed costs more', 'Tokens per request, closed excl. TypeSafe and one-offs / open (x)', ->(r) { "=IFERROR(#{other.(DRV, 'K', r)}/#{other.(DRV, 'L', r)},\"n/a\")" }, '0.00'],
  ['Incl. TypeSafe', 'Closed-weight incl. TypeSafe', ->(r) { "=IFERROR(F#{r}*#{other.(DRV, 'Y', r)},\"n/a\")" }, '0.00'],
  ['Incl. TypeSafe', 'Cost per request, closed incl. TypeSafe / open (x)', ->(r) { "=IFERROR(O#{r}/K#{r},\"n/a\")" }, '0.0']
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
# Like-for-like series (30-Dec-2026, TypeSafe break): the same basket every week. Drivers tab, AM:AQ; its two charts sit under Peter's charts.
lk = ->(h, r) { dr.("#{h}, like-for-like", "$A#{r}") }
LFLC = [
  ['Week starting', ->(r) { "=$A#{r}" }, 'd-mmm-yy'],
  ['Closed-weight tokens per request (K)', ->(r) { "=#{lk.('Closed-weight tokens', r)}/#{lk.('Closed-weight requests', r)}/1000" }, d1],
  ['Open-weight tokens per request (K)', ->(r) { "=#{lk.('Open-weight tokens', r)}/#{lk.('Open-weight requests', r)}/1000" }, d1],
  ['Open-weight share of tokens', ->(r) { "=#{lk.('Open-weight tokens', r)}/(#{lk.('Open-weight tokens', r)}+#{lk.('Closed-weight tokens', r)})" }, pc],
  ['Open-weight share of requests', ->(r) { "=#{lk.('Open-weight requests', r)}/(#{lk.('Open-weight requests', r)}+#{lk.('Closed-weight requests', r)})" }, pc]
].freeze
lfl_fill = lambda do |a, z|
  b = ["set s to worksheet #{q(DRV)} of wb"]
  LFLC.each_with_index { |(_, f, nf), i| c = cn(39 + i); b << "set formula of range \"#{c}#{a}:#{c}#{z}\" of s to #{q(f.(a))}" << "set number format of range \"#{c}#{a}:#{c}#{z}\" of s to \"#{nf}\"" }
  b << "set name of font object of range \"AM#{a}:AQ#{z}\" of s to \"Arial\"" << "set font size of font object of range \"AM#{a}:AQ#{z}\" of s to 9"
  osa(tell(b.join("\n")), 'wt_lfl')
end
# Growth with and without the outlier labs (Peter, 23-Dec-2026: adjust for outliers but show them). Weekly Summary, columns BD:BJ, chart at L4.
OUTC = 56 # column BD, right of the side tables
g28 = ->(c, r) { "=IFERROR(#{c}#{r}/SUMIFS(#{c}$#{R0[SUM]}:#{c}$400,$A$#{R0[SUM]}:$A$400,$A#{r}-28)-1,\"n/a\")" } # first four weeks have no base
OUTL = [
  ['Week', 'Week starting', ->(r) { "=$A#{r}" }, 'd-mmm-yy'],
  ['Tokens (T)', 'All tokens', ->(r) { "=B#{r}" }, d1],
  ['Tokens (T)', 'Excl. Tencent', ->(r) { "=B#{r}-K#{r}" }, d1],
  ['Tokens (T)', 'Excl. Tencent and DeepSeek', ->(r) { "=B#{r}-K#{r}-J#{r}" }, d1],
  ['MoM growth (vs. 4 weeks earlier)', 'All tokens', ->(r) { "=D#{r}" }, pc],
  ['MoM growth (vs. 4 weeks earlier)', 'Excl. Tencent', ->(r) { g28.('BF', r) }, pc],
  ['MoM growth (vs. 4 weeks earlier)', 'Excl. Tencent and DeepSeek', ->(r) { g28.('BG', r) }, pc]
].freeze
outl_fill = lambda do |a, z|
  l = ->(i) { cn(OUTC + i) }
  b = ["set s to worksheet #{q(SUM)} of wb"]
  OUTL.each_with_index { |(_, _, f, nf), i| b << "set formula of range \"#{l.(i)}#{a}:#{l.(i)}#{z}\" of s to #{q(f.(a))}" << "set number format of range \"#{l.(i)}#{a}:#{l.(i)}#{z}\" of s to \"#{nf}\"" }
  b << "set name of font object of range \"#{l.(0)}#{a}:#{l.(6)}#{z}\" of s to \"Arial\"" << "set font size of font object of range \"#{l.(0)}#{a}:#{l.(6)}#{z}\" of s to 9"
  b << "set horizontal alignment of range \"#{l.(1)}#{a}:#{l.(6)}#{z}\" of s to horizontal align right"
  osa(tell(b.join("\n")), 'wt_outl_fill')
end
outl_build = lambda do # headers, formulas and the chart; only when the block is not there yet
  h = R0[SUM] - 1; z = LASTROW[SUM]; w = cn(OUTC + 6)
  free = osa(tell("set n to 0\nrepeat with r in (get formula of range \"BD1:#{w}400\" of worksheet #{q(SUM)} of wb)\nrepeat with x in r\nif (x as string) is not \"\" then set n to n + 1\nend repeat\nend repeat\nreturn n"), 'wt_outl_free').to_i
  abort "stopped: #{free} cells in Weekly Summary BD:#{w} are already in use" unless free.zero?
  write_block(SUM, h - 2, 'BD', [['Outliers stay in the totals; these columns show growth without them. Tencent spiked to 116T in the week of 16-Nov-2026 (Hy4 Flash launch). Source: OpenRouter, Bernstein analysis.']])
  write_block(SUM, h - 1, 'BD', [OUTL.each_with_index.map { |c, i| i.zero? || OUTL[i - 1][0] != c[0] ? c[0] : nil }])
  write_block(SUM, h, 'BD', [OUTL.map { |c| c[1] }])
  outl_fill.(R0[SUM], z)
  f = R0[SUM] + 4 # first week with a base four weeks earlier
  ser = [['BH', 'All tokens', PAL3[0]], ['BI', 'Excl. Tencent', PAL3[1]], ['BJ', 'Excl. Tencent and DeepSeek', PAL3[2]]]
  osa(tell(<<~AS), 'wt_outl_chart')
    set ws to worksheet #{q(SUM)} of wb
    set name of font object of range "BD#{h - 2}:#{w}#{h}" of ws to "Arial"
    set font size of font object of range "BD#{h - 2}:#{w}#{h}" of ws to 9
    set bold of font object of range "BD#{h - 1}:#{w}#{h}" of ws to true
    set wrap text of range "BD#{h - 2}:#{w}#{h - 1}" of ws to false
    set wrap text of range "BD#{h}:#{w}#{h}" of ws to true
    set color of interior object of range "BD#{h}:#{w}#{h}" of ws to {231, 236, 245}
    set vertical alignment of range "BD#{h}:#{w}#{h}" of ws to vertical alignment bottom
    set horizontal alignment of range "BE#{h}:#{w}#{h}" of ws to horizontal align right
    set column width of range "BD:#{w}" of ws to 12
    calculate ws
    set co to make new chart object at end of ws with properties {left position:1030, top:(top of range "A4" of ws), width:500, height:285}
    set ch to chart of co
    #{ser.map { |c, n, _| "make new series at end of ch with properties {name:\"#{n}\", series values:\"='#{SUM}'!$#{c}$#{f}:$#{c}$#{z}\", xvalues:\"='#{SUM}'!$BD$#{f}:$BD$#{z}\"}" }.join("\n    ")}
    set chart type of ch to line chart
    #{ser.each_with_index.map { |(_, _, c), i| "set color of border of series #{i + 1} of ch to {#{c.join(', ')}}\n    set weight of border of series #{i + 1} of ch to border weight medium" }.join("\n    ")}
    set cx to (get axis ch axis type category axis which axis primary axis)
    set vx to (get axis ch axis type value axis which axis primary axis)
    set has major gridlines of vx to false
    set number format of tick labels of vx to "0%"
    try
      set category type of cx to category scale
    end try
    try
      set number format of tick labels of cx to "d-mmm"
      set tick label spacing of cx to 4
      set tick label position of cx to tick label position low
    end try
    set has title of ch to true
    set caption of chart title of ch to "MoM growth in weekly tokens, with and without outliers (vs. 4 weeks earlier)"
    set has legend of ch to true
    set position of legend object of ch to legend position bottom
    set name of font object of chart area object of ch to "Arial"
    set font size of font object of chart area object of ch to 8
    set font size of font object of chart title of ch to 9.6
    set bold of font object of chart title of ch to false
    try
      set line style of border of chart area object of ch to line style none
    end try
  AS
end
PAL3 = [[31, 73, 125], [30, 155, 215], [28, 216, 192]].freeze

# Bring-your-own-key (BYO key) tokens as separate volume (Peter, 23-Dec-2026). Weekly Summary, columns BL:BQ, chart to the right of the growth chart.
byd = ->(h, r) { dr.(h, "$A#{r}") }
BYO = [
  ['Week', 'Week starting', ->(r) { "=$A#{r}" }, 'd-mmm-yy'],
  ['BYO key tokens (T)', 'All BYO keys', ->(r) { "=IF(#{byd.('BYO key tokens', r)}=0,\"n/a\",#{byd.('BYO key tokens', r)}/10^12)" }, d1],
  ['BYO key tokens (T)', 'BYO keys: Tencent', ->(r) { "=IF(BM#{r}=\"n/a\",\"n/a\",#{byd.('Tencent BYO key tokens', r)}/10^12)" }, d1],
  ['BYO key tokens (T)', 'BYO keys: all other labs', ->(r) { "=IF(BM#{r}=\"n/a\",\"n/a\",BM#{r}-BN#{r})" }, d1],
  ['Rest of total', 'All other tokens (T)', ->(r) { "=IF(BM#{r}=\"n/a\",\"n/a\",B#{r}-BM#{r})" }, d1],
  ['Rest of total', 'BYO keys, share of total', ->(r) { "=IF(BM#{r}=\"n/a\",\"n/a\",BM#{r}/B#{r})" }, pc]
].freeze
BYOC = 64 # column BL
byo_fill = lambda do |a, z|
  l = ->(i) { cn(BYOC + i) }
  b = ["set s to worksheet #{q(SUM)} of wb"]
  BYO.each_with_index { |(_, _, f, nf), i| b << "set formula of range \"#{l.(i)}#{a}:#{l.(i)}#{z}\" of s to #{q(f.(a))}" << "set number format of range \"#{l.(i)}#{a}:#{l.(i)}#{z}\" of s to \"#{nf}\"" }
  b << "set name of font object of range \"BL#{a}:BQ#{z}\" of s to \"Arial\"" << "set font size of font object of range \"BL#{a}:BQ#{z}\" of s to 9" << "set horizontal alignment of range \"BM#{a}:BQ#{z}\" of s to horizontal align right"
  osa(tell(b.join("\n")), 'wt_byo_fill')
end
byo_build = lambda do
  h = R0[SUM] - 1; z = LASTROW[SUM]
  free = osa(tell("set n to 0\nrepeat with r in (get formula of range \"BL1:BQ400\" of worksheet #{q(SUM)} of wb)\nrepeat with x in r\nif (x as string) is not \"\" then set n to n + 1\nend repeat\nend repeat\nreturn n"), 'wt_byo_free').to_i
  abort "stopped: #{free} cells in Weekly Summary BL:BQ are already in use" unless free.zero?
  write_block(SUM, h - 3, 'BL', [["BYO key = the customer pays the model provider directly with their own account. Real usage, so it stays in the total. Complete weeks from 9-Nov-2026 only (OpenRouter's per-model feed). Source: OpenRouter, Bernstein analysis."]])
  write_block(SUM, h - 1, 'BL', [BYO.each_with_index.map { |c, i| i.zero? || BYO[i - 1][0] != c[0] ? c[0] : nil }])
  write_block(SUM, h, 'BL', [BYO.map { |c| c[1] }])
  byo_fill.(R0[SUM], z)
  f = R0[SUM] + (Date.parse('2026-11-09') - Date.parse(FIRST[SUM])).to_i / 7
  ser = [['BO', [31, 73, 125]], ['BN', [28, 216, 192]], ['BP', [165, 215, 239]], ['BQ', [140, 140, 140]]]
  osa(tell(<<~AS), 'wt_byo_chart')
    set ws to worksheet #{q(SUM)} of wb
    set name of font object of range "BL#{h - 3}:BQ#{h}" of ws to "Arial"
    set font size of font object of range "BL#{h - 3}:BQ#{h}" of ws to 9
    set bold of font object of range "BL#{h - 1}:BQ#{h}" of ws to true
    set wrap text of range "BL#{h - 3}:BQ#{h - 1}" of ws to false
    set wrap text of range "BL#{h}:BQ#{h}" of ws to true
    set color of interior object of range "BL#{h}:BQ#{h}" of ws to {231, 236, 245}
    set vertical alignment of range "BL#{h}:BQ#{h}" of ws to vertical alignment bottom
    set horizontal alignment of range "BM#{h}:BQ#{h}" of ws to horizontal align right
    set column width of range "BL:BQ" of ws to 12
    calculate ws
    set co to make new chart object at end of ws with properties {left position:1542, top:(top of range "A4" of ws), width:500, height:285}
    set ch to chart of co
    #{ser.map { |c, _| "make new series at end of ch with properties {name:\"='#{SUM}'!$#{c}$#{h}\", series values:\"='#{SUM}'!$#{c}$#{f}:$#{c}$#{z}\", xvalues:\"='#{SUM}'!$BL$#{f}:$BL$#{z}\"}" }.join("\n    ")}
    set chart type of ch to column stacked
    set axis group of series 4 of ch to secondary axis
    set chart type of series 4 of ch to line chart
    #{ser.first(3).each_with_index.map { |(_, c), i| "set color of interior object of series #{i + 1} of ch to {#{c.join(', ')}}" }.join("\n    ")}
    set color of border of series 4 of ch to {140, 140, 140}
    set weight of border of series 4 of ch to border weight medium
    set cx to (get axis ch axis type category axis which axis primary axis)
    set vx to (get axis ch axis type value axis which axis primary axis)
    set v2 to (get axis ch axis type value axis which axis secondary axis)
    set has major gridlines of vx to false
    set number format of tick labels of vx to "#,##0"
    set number format of tick labels of v2 to "0%"
    set minimum scale of v2 to 0
    try
      set category type of cx to category scale
    end try
    try
      set number format of tick labels of cx to "d-mmm"
    end try
    try
      set gap width of chart group 1 of ch to 40
    end try
    set has title of ch to true
    set caption of chart title of ch to "Weekly tokens (T): BYO keys vs. all other, and BYO key share of total (right axis)"
    set has legend of ch to true
    set position of legend object of ch to legend position bottom
    set name of font object of chart area object of ch to "Arial"
    set font size of font object of chart area object of ch to 8
    set font size of font object of chart title of ch to 9.6
    set bold of font object of chart title of ch to false
    try
      set line style of border of chart area object of ch to line style none
    end try
  AS
end

# Agent share vs. model share (Peter, 30-Dec-2026): each tool's share of coding-tool tokens next to its lab's share of programming tokens (State of AI 2026, 4-week average, to 23-Nov).
# Coding Split, AJ:AN, two charts right of the others.
capa = ->(h, r) { "AVERAGEIFS(INDEX('#{CAP}'!$B$4:$DZ$400,0,MATCH(\"#{h}\",'#{CAP}'!$B$3:$DZ$3,0)),'#{CAP}'!$A$4:$A$400,\">\"&$A#{r}-28,'#{CAP}'!$A$4:$A$400,\"<=\"&$A#{r})" }
AGM = [
  ['Week starting', ->(r) { "=$A#{r}" }, 'd-mmm-yy'],
  *[['Claude Code', 'Anthropic'], ['Codex', 'OpenAI']].flat_map { |a, l|
    [["#{a} (tool): share of coding-tool tokens", ->(r) { "=#{capa.("#{a} tokens (B)", r)}/#{capa.('Total tokens, all ranked apps (B)', r)}" }, '0.0%'],
     ["#{l} models: share of coding tokens", ->(r) { "=IF(#{prog.(l, r)}=0,\"n/a\",#{prog.(l, r)})" }, '0.0%']] }
].freeze
agm_fill = lambda do |a, z|
  b = ["set s to worksheet #{q(COD)} of wb"]
  AGM.each_with_index { |(_, f, nf), i| c = cn(36 + i); b << "set formula of range \"#{c}#{a}:#{c}#{z}\" of s to #{q(f.(a))}" << "set number format of range \"#{c}#{a}:#{c}#{z}\" of s to \"#{nf}\"" }
  b << "set name of font object of range \"AJ#{a}:AN#{z}\" of s to \"Arial\"" << "set font size of font object of range \"AJ#{a}:AN#{z}\" of s to 9" << "set horizontal alignment of range \"AK#{a}:AN#{z}\" of s to horizontal align right"
  osa(tell(b.join("\n")), 'wt_agm')
end
agm_build = lambda do
  require_relative 'chart_tools'
  h = R0[COD] - 1; z = LASTROW[COD]; e = R0[COD] + (Date.parse('2026-11-23') - Date.parse(FIRST[COD])).to_i / 7
  write_block(COD, h - 1, 'AJ', [['Agent share vs. model share of coding tokens (4-week average). Tool = share of all coding-tool tokens; models = share of requests OpenRouter classifies as programming (State of AI 2026, to 23-Nov).']])
  write_block(COD, h, 'AJ', [AGM.map(&:first)])
  agm_fill.(R0[COD], z); style_table(COD, 'AJ', 'AN', h, z)
  osa(tell("set s to worksheet #{q(COD)} of wb\nset wrap text of range \"AJ#{h - 1}\" of s to false\nset column width of range \"AJ:AN\" of s to 13\ncalculate s"), 'wt_agm2')
  [['Claude Code', 'Anthropic', 'AK', 'AL', 'O4', 'W23'], ['Codex', 'OpenAI', 'AM', 'AN', 'O23', 'W42']].each do |a, l, x, y, tl, br|
    mk_chart(COD, "agm_#{a.delete(' ')}", tl, br, "#{a} share of coding-tool tokens vs. #{l} models' share of coding tokens", "$AJ$#{R0[COD]}:$AJ$#{e}",
             [["='#{COD}'!$#{x}$#{h}", "$#{x}$#{R0[COD]}:$#{x}$#{e}", CPAL[1]], ["='#{COD}'!$#{y}$#{h}", "$#{y}$#{R0[COD]}:$#{y}$#{e}", CPAL[0]]], type: 'line chart', fmt: '0%', catfmt: 'd-mmm', spacing: 4)
  end
end

return_early = ENV['WEEKLY_TABS_DEFS_ONLY'] == '1'
unless return_early
names = osa(tell("set r to \"\"\nrepeat with s in (get worksheets of wb)\nset r to r & (name of s) & \"|\"\nend repeat\nreturn r"), 'wt_names').split('|')
if !ARGV.include?('--rebuild') && ([SUM, DRV, COD, PRI] - names).empty?
  ext = []
  has_outl = osa(tell("return (value of range \"BD#{R0[SUM] - 1}\" of worksheet #{q(SUM)} of wb) as string"), 'wt_outl_has').strip == 'Week starting'
  has_agm = osa(tell("return (value of range \"AJ#{R0[COD] - 1}\" of worksheet #{q(COD)} of wb) as string"), 'wt_agm_has').strip == 'Week starting'
  agm_build.call unless has_agm
  has_byo = osa(tell("return (value of range \"BL#{R0[SUM] - 1}\" of worksheet #{q(SUM)} of wb) as string"), 'wt_byo_has').strip == 'Week starting'
  [SUM, DRV, COD].each do |s|
    l = sheet_info(s, 'A', R0[s], 400); next unless LASTROW[s] > l
    if s == DRV # Peter's charts and notes sit directly under this table: insert rows so they move down, then fill Peter's gap columns too
      osa(tell("insert into range (range \"#{l + 1}:#{LASTROW[s]}\" of worksheet #{q(s)} of wb) shift shift down"), 'wt_drv_ins')
      fill_down(s, %w[AH AI AJ AK], l, LASTROW[s])
    end
    fill.(s, l + 1, LASTROW[s]); lfl_fill.(l + 1, LASTROW[s]) if s == DRV; agm_fill.(l + 1, LASTROW[s]) if s == COD && has_agm; outl_fill.(l + 1, LASTROW[s]) if s == SUM && has_outl; byo_fill.(l + 1, LASTROW[s]) if s == SUM && has_byo; ext << [s, l, LASTROW[s]]; puts "#{s}: +#{LASTROW[s] - l} weeks"
  end
  File.write(File.join(TU::RAW, 'build_log_weekly_tabs.json'), JSON.generate('charts' => ext)) if ext.any? # extend_charts.rb moves the charts
  outl_build.call if EXTRAS && !has_outl
  byo_build.call if EXTRAS && !has_byo
  osa(tell("set calculation to calculation automatic\ncalculate\nsave wb"), 'wt_save')
  exit
end
abort 'stopped: --rebuild would delete Peter\'s columns, notes and charts (29-Dec-2026)' unless ENV['REBUILD_OK'] == '1'
_f = File.join(__dir__, 'weekly_tabs_charts.rb'); eval(File.read(_f), binding, _f) # shares the lambdas above
outl_build.call if EXTRAS
byo_build.call if EXTRAS
osa(tell("calculate\nsave wb"), 'wt_outl_save')

end
