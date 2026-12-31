# "Model Launches" tab (Peter, 30-Dec-2026). Data: model_launches.rb. Runs in --build: refreshes the three tables and redraws only our own charts there (Peter's launches chart is kept).
#   Launch pace       A:G    launches a month by the 16 leading labs, with growth in average daily tokens
#   Time to peak      I:O    models whose best week reached 1.5T tokens; Q:S counts them by the week they peaked in
#   Closed "others"   U:AD   weekly tokens of closed-weight models outside OpenAI, Anthropic and Google
require_relative 'build_workbook'
require_relative 'chart_tools'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nset calculation to calculation manual\nend tell), 'open_ml')
ML = 'Model Launches'; H = 45; R1 = H + 1
rd = ->(f) { CSV.read(File.join(TU::ROOT, 'clean', "#{f}.csv"), headers: true) }
pace = rd.('or_launch_pace_monthly'); ramp = rd.('or_model_ramps'); oth = rd.('or_closed_others_weekly')
osa(tell("try\nset s to worksheet #{q(ML)} of wb\non error\nset s to make new worksheet at end of wb\nset name of s to #{q(ML)}\nend try\nclear contents (range \"A#{H}:AD400\" of s)"), 'ml_tab')
write_block(ML, 1, 'A', [['Model launches: pace, time to peak usage, and who the other closed-weight labs are'],
  ["Source: OpenRouter, Bernstein analysis. Launch = one lab releasing on one day (sizes and variants released together count once); 16 leading labs, text models. Models OpenRouter has since removed may be missing, mostly from early 2026."]])
lp = R1 + pace.size - 1; lr = R1 + ramp.size - 1; lo = R1 + oth.size - 1
write_block(ML, H - 1, 'A', [['Launch pace by month (latest month to date)', nil, nil, nil, nil, nil, nil, nil, 'Time to peak usage: models launched in 2026 with a best week of 1.5T+ tokens', nil, nil, nil, nil, nil, nil, nil, 'Models by week of peak (13+ weeks old)', nil, nil, nil, "Closed-weight tokens outside OpenAI, Anthropic and Google (T per week)"]])
write_block(ML, H, 'A', [['Month', 'Launches: OpenAI, Anthropic, Google, Meta, xAI, Amazon', 'Launches: other labs (mostly open-weight)', 'All launches', 'Models listed (incl. variants)', 'Average daily tokens (T)', 'MoM growth in daily tokens']])
write_block(ML, R1, 'A', pace.map { |r| [r['month'], r[1].to_i, r[2].to_i] })
write_block(ML, R1, 'E', pace.map { |r| [r['Models listed'].to_i] })
O = 'Data_OR_Daily_Official'
avg = ->(m) { "AVERAGEIFS('#{O}'!$C$4:$C$2000,'#{O}'!$A$4:$A$2000,\">=\"&#{m},'#{O}'!$A$4:$A$2000,\"<\"&EDATE(#{m},1))" }
write_block(ML, H, 'I', [['Model', 'Lab', 'Weights', 'Launch date', 'Weeks since launch', 'Week of peak usage', 'Tokens in best week (T)']])
write_block(ML, R1, 'I', ramp.map { |r| [r['model'].split('/').last, r['lab'].sub('upstage', 'Upstage').sub('typesafe', 'TypeSafe').sub('poolside', 'Poolside'), r['weights'], r['launch'], r['weeks_since_launch'].to_i, r['peak_week'].to_i, r['peak_week_tokens_t'].to_f] })
write_block(ML, H, 'Q', [['Peak reached in', 'Closed-weight models', 'Open-weight models']])
BUC = [['Weeks 1-2', 1, 2], ['Weeks 3-4', 3, 4], ['Weeks 5-8', 5, 8], ['Weeks 9-13', 9, 13], ['After week 13', 14, 999]].freeze
write_block(ML, R1, 'Q', BUC.map { |b| [b[0]] } + [['Median week of peak']])
hd = oth.headers[1..]
write_block(ML, H, 'U', [['Week starting'] + hd + ['Total']])
write_block(ML, R1, 'U', oth.map { |r| [r[0]] + hd.map { |h| (r[h].to_f / 1e12).round(4) } })
f = ["set s to worksheet #{q(ML)} of wb"]
f << "set formula of range \"D#{R1}:D#{lp}\" of s to \"=B#{R1}+C#{R1}\"" << "set formula of range \"F#{R1}:F#{lp}\" of s to #{q("=#{avg.("$A#{R1}")}/10^12")}"
f << "set formula of range \"G#{R1}:G#{lp}\" of s to #{q("=F#{R1}/(#{avg.("EDATE($A#{R1},-1)")}/10^12)-1")}"
BUC.each_with_index { |(_, a, z), i| [['R', 'Closed-weight'], ['S', 'Open-weight']].each { |c, w| f << "set formula of range \"#{c}#{R1 + i}\" of s to #{q("=COUNTIFS($K$#{R1}:$K$#{lr},\"#{w}\",$M$#{R1}:$M$#{lr},\">=13\",$N$#{R1}:$N$#{lr},\">=#{a}\",$N$#{R1}:$N$#{lr},\"<=#{z}\")")}" } }
[['R', 'Closed-weight'], ['S', 'Open-weight']].each { |c, w| f << "set formula of range \"#{c}#{R1 + 5}\" of s to #{q("=AGGREGATE(16,6,$N$#{R1}:$N$#{lr}/(($K$#{R1}:$K$#{lr}=\"#{w}\")*($M$#{R1}:$M$#{lr}>=13)),0.5)")}" }
lc = cn(ci('U') + hd.size + 1); pl = cn(ci('U') + hd.size)
f << "set formula of range \"#{lc}#{R1}:#{lc}#{lo}\" of s to \"=SUM(V#{R1}:#{pl}#{R1})\""
{ "A#{R1}:A#{lp}" => 'mmm-yy', "F#{R1}:F#{lp}" => '#,##0.0', "G#{R1}:G#{lp}" => '0%', "L#{R1}:L#{lr}" => 'd-mmm-yy', "O#{R1}:O#{lr}" => '#,##0.0', "R#{R1 + 5}:S#{R1 + 5}" => '0.0', "U#{R1}:U#{lo}" => 'd-mmm-yy', "V#{R1}:#{lc}#{lo}" => '#,##0.0' }.each { |r, n| f << "set number format of range \"#{r}\" of s to \"#{n}\"" }
f << "set column width of range \"A:AD\" of s to 12" << "set column width of range \"I:I\" of s to 26" << "set column width of range \"Q:Q\" of s to 18" << "set column width of range \"H:H\" of s to 3" << "set column width of range \"P:P\" of s to 3" << "set column width of range \"T:T\" of s to 3"
f << "set name of font object of range \"A1:A2\" of s to \"Arial\"" << "set font size of font object of range \"A1\" of s to 12" << "set bold of font object of range \"A1\" of s to true" << "set font size of font object of range \"A2\" of s to 9" << "calculate s"
osa(tell(f.join("\n")), 'ml_fill')
style_table(ML, 'A', 'G', H, lp); style_table(ML, 'I', 'O', H, lr); style_table(ML, 'Q', 'S', H, R1 + 5); style_table(ML, 'U', lc, H, lo)
n = ->(c) { "='#{ML}'!$#{c}$#{H}" }; v = ->(c, z, a = R1) { "$#{c}$#{a}:$#{c}$#{z}" }
# Peter's own version of the launches chart (31-Dec-2026: title, arrows, notes, no growth line) is kept; only its ranges grow with new months.
has = osa(tell("try\nreturn caption of chart title of (chart of chart object \"ML_pace\" of worksheet #{q(ML)} of wb)\nend try\nreturn \"none\""), 'ml_has').strip
if has.start_with?('Top 16 Labs')
  osa(tell("set ch to chart of chart object \"ML_pace\" of worksheet #{q(ML)} of wb\n" + %w[B C].each_with_index.map { |c, i| "set series values of series #{i + 1} of ch to \"='#{ML}'!#{v.(c, lp)}\"\nset xvalues of series #{i + 1} of ch to \"='#{ML}'!#{v.('A', lp)}\"" }.join("\n")), 'ml_pace_ranges')
else
  mk_chart(ML, 'ML_pace', 'A4', 'G23', 'Model launches per month vs. MoM growth in daily tokens (right axis; Dec to date)', v.('A', lp),
           [['Closed-weight labs', v.('B', lp), CPAL[1]], ['Other labs (mostly open-weight)', v.('C', lp), CPAL[0]], [n.('G'), v.('G', lp), CPAL[4], :line, :secondary]], fmt: '0', catfmt: 'mmm-yy')
end
mk_chart(ML, 'ML_peak', 'G4', 'M23', 'How fast models hit peak usage: models by week of peak (13+ weeks old, best week 1.5T+)', "$Q$#{R1}:$Q$#{R1 + 4}",
         [[n.('R'), "$R$#{R1}:$R$#{R1 + 4}", CPAL[1]], [n.('S'), "$S$#{R1}:$S$#{R1 + 4}", CPAL[0]]], fmt: '0')
mk_chart(ML, 'ML_others', 'A24', 'M43', 'Who the other closed-weight labs are: weekly tokens (T)', v.('U', lo),
         hd.each_with_index.map { |_, i| c = cn(ci('V') + i); [n.(c), v.(c, lo), CPAL[i]] }, fmt: '#,##0', catfmt: 'd-mmm', spacing: 4, gap: 25)
osa(tell("set calculation to calculation automatic\ncalculate\nsave wb"), 'ml_save')
LOG << [ML, "A#{H}:#{lc}#{lr}", 'Refreshed launches, time to peak and other closed-weight labs']
puts "Model Launches: #{pace.size} months, #{ramp.size} models, #{oth.size} weeks"
