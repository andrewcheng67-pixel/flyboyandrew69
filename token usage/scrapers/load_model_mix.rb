# "Heavy-Mid-Light Mix" tab (Peter, 28-Dec-2026: "Andrew will show how the token usage mixes between them"). Tier rules: model_tiers.rb. Data: weekly_drivers.rb.
# Runs in --build after load_weekly_tabs.rb: refreshes the table and redraws only this tab's own four charts. Every number is a formula to Data_OR_Weekly_Drivers.
require_relative 'build_workbook'
require_relative 'chart_tools'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nset calculation to calculation manual\nend tell), 'open_mm')
MM = 'Heavy-Mid-Light Mix'; HM = 47; RM = HM + 1; DRV_T = 'Data_OR_Weekly_Drivers'
weeks = CSV.read(File.join(TU::ROOT, 'clean', 'or_weekly_drivers.csv'), headers: true).map { |r| r['week_start'] }.select { |w| w >= '2026-01-05' }
last = RM + weeks.size - 1
osa(tell("try\nset s to worksheet #{q(MM)} of wb\non error\nset s to make new worksheet at end of wb\nset name of s to #{q(MM)}\nend try\nclear contents (range \"A#{HM - 1}:Q400\" of s)"), 'mm_tab')
write_block(MM, 1, 'A', [['How token usage splits between heavy, mid and light models'],
  ['Source: OpenRouter, Bernstein analysis. Weekly tokens, top 50 models a day. OpenAI and Anthropic groups are from Robin Zhu (29-Dec-2026). The open-weight groups are our proposal, for Robin to check.'],
  ['"Light" describes the model, not the task: light open-weight models now handle long requests too.']])
write_block(MM, HM - 1, 'A', [['OpenAI + Anthropic', nil, nil, nil, nil, nil, nil, nil, nil, 'Open-weight models']])
write_block(MM, HM, 'A', [['Week starting', 'Heavy (T)', 'Mid (T)', 'Light (T)', 'Heavy share', 'Mid share', 'Light share', 'Older models with no tier (T)', nil, 'Week starting', 'Heavy (T)', 'Mid (T)', 'Light (T)', 'Heavy share', 'Mid share', 'Light share']])
write_block(MM, RM, 'A', [[weeks[0]]])
x = ->(h, r) { "INDEX(#{DRV_T}!$B$4:$DZ$400,MATCH($A#{r},#{DRV_T}!$A$4:$A$400,0),MATCH(\"#{h} tokens\",#{DRV_T}!$B$3:$DZ$3,0))" }
sum = ->(hs) { "=(#{hs.map { |h| x.(h, RM) }.join('+')})/10^12" }
fm = { 'B' => sum.(['GPT Astra', 'GPT Sol', 'Claude Fable', 'Claude Opus']), 'C' => sum.(['GPT Terra', 'Claude Sonnet']), 'D' => sum.(['GPT Luna', 'Claude Haiku']), 'H' => sum.(['Other OpenAI', 'Other Claude']),
       'J' => "=$A#{RM}", 'K' => sum.(['Open-weight heavy model']), 'L' => sum.(['Open-weight mid model']), 'M' => sum.(['Open-weight light model']) }
%w[E F G].zip(%w[B C D]).each { |c, s| fm[c] = "=#{s}#{RM}/SUM($B#{RM}:$D#{RM})" }
%w[N O P].zip(%w[K L M]).each { |c, s| fm[c] = "=#{s}#{RM}/SUM($K#{RM}:$M#{RM})" }
f = ["set s to worksheet #{q(MM)} of wb", "set formula of range \"A#{RM + 1}:A#{last}\" of s to \"=A#{RM}+7\""]
fm.each { |c, v| f << "set formula of range \"#{c}#{RM}:#{c}#{last}\" of s to #{q(v)}" }
{ "A#{RM}:A#{last}" => 'd-mmm-yy', "J#{RM}:J#{last}" => 'd-mmm-yy', "B#{RM}:D#{last}" => '#,##0.0', "H#{RM}:H#{last}" => '#,##0.0', "K#{RM}:M#{last}" => '#,##0.0', "E#{RM}:G#{last}" => '0%', "N#{RM}:P#{last}" => '0%' }.each { |r, n| f << "set number format of range \"#{r}\" of s to #{q(n)}" }
f << 'set column width of range "A:P" of s to 12' << 'set column width of range "I:I" of s to 3' << 'set name of font object of range "A1:A3" of s to "Arial"' << 'set font size of font object of range "A2:A3" of s to 9' << 'set font size of font object of range "A1" of s to 12' << 'set bold of font object of range "A1" of s to true' << 'calculate'
osa(tell(f.join("\n")), 'mm_fill')
style_table(MM, 'A', 'H', HM, last); style_table(MM, 'J', 'P', HM, last)
write_block(MM, HM - 1, 'R', [['Which models are in each group'], ['Group', 'OpenAI + Anthropic (Robin)', 'Open-weight (our proposal)', 'Rule for open-weight'],
  ['Heavy', 'Astra, Sol, Fable, Opus', 'GLM-5.x, Kimi K2/K3, Tencent Hy3/Hy4, DeepSeek V3.2 and V4 Pro, Nemotron Ultra, MiniMax M2/M3, Step 5, MiMo Pro', "The lab's top model: Pro or Ultra, or the full-size model if it has no Pro"],
  ['Mid', 'Terra, Sonnet', 'MiMo V2.5, Nemotron Super, gpt-oss-120b, Laguna M', 'Standard or mid-size model below a Pro or Ultra from the same lab'],
  ['Light', 'Luna, Haiku', 'DeepSeek V4/V4.1 Flash, GLM-5.3 Flash, Hy4 Flash, MiMo Flash, MiniMax M3.1 Flash, Step Flash, Gemma, Qwen 27B/35B', 'Flash, Lite, Mini, Nano, Air or Small, or about 40B parameters or less']])
osa(tell("set s to worksheet #{q(MM)} of wb\nset column width of range \"Q:Q\" of s to 3\nset column width of range \"R:R\" of s to 9\nset column width of range \"S:S\" of s to 24\nset column width of range \"T:U\" of s to 60\nset name of font object of range \"R#{HM - 1}:U#{HM + 3}\" of s to \"Arial\"\nset font size of font object of range \"R#{HM - 1}:U#{HM + 3}\" of s to 9\nset bold of font object of range \"R#{HM - 1}:U#{HM}\" of s to true\nset color of interior object of range \"R#{HM}:U#{HM}\" of s to {231, 236, 245}"), 'mm_list')
v = ->(c) { "$#{c}$#{RM}:$#{c}$#{last}" }; ser = ->(cs) { %w[Heavy Mid Light].zip(cs, [CPAL[1], CPAL[2], CPAL[0]]).map { |n, c, col| [n, v.(c), col] } }
[['MM_ca_share', 'A5', 'G25', 'OpenAI + Anthropic: share of tokens by model tier', 'A', %w[E F G], '0%'], ['MM_ow_share', 'G5', 'N25', 'Open-weight: share of tokens by model tier', 'J', %w[N O P], '0%'],
 ['MM_ca_tok', 'A25', 'G45', 'OpenAI + Anthropic: weekly tokens by model tier (T)', 'A', %w[B C D], '#,##0'], ['MM_ow_tok', 'G25', 'N45', 'Open-weight: weekly tokens by model tier (T)', 'J', %w[K L M], '#,##0']].each do |n, tl, br, ti, cat, cs, fmt|
  mk_chart(MM, n, tl, br, ti, v.(cat), ser.(cs), fmt: fmt, catfmt: 'd-mmm', spacing: 4, gap: 20)
  osa(tell("set maximum scale of (get axis (chart of chart object #{q(n)} of worksheet #{q(MM)} of wb) axis type value axis which axis primary axis) to 1"), 'mm_max') if fmt == '0%'
end
osa(tell("set calculation to calculation automatic\ncalculate\nsave wb"), 'mm_save')
LOG << [MM, "A#{HM}:P#{last}", 'Refreshed token split by heavy, mid and light models']
puts "Heavy-Mid-Light Mix: #{weeks.size} weeks to #{weeks.last}"
