# "Share by use case" tab, rows 57 onward: OpenRouter tasks regrouped into the same eight groups before and after OpenRouter changed its categories.
# Peter, 31-Dec-2026: old "agent steps" (workflow execution, planning, tool dispatch...) say HOW a request ran, not what it was for, and have no
# match in the new categories. They are taken out and the other old tasks rescaled to 100%.
# Peter, 31-Dec (midday): bars up to 5-Oct and from Oct-Nov on still use different OpenRouter categories, so the chart shows a gap between them. Only the coding total roughly compares.
#   17-Jul, 17-Aug  old categories, every task (rows 5 and 7)
#   4-Sep, 5-Oct    old categories, broad level only (rows 9 and 10); split into tasks with the 19-Aug mix (row 16), so partly estimated
#   Oct-Nov         State of AI 2026 report, new categories (clean/or_soai_task_share.csv; classifier runs from 24-Sep, exact window not stated)
#   December        daily snapshots (Data_OR_UseCase_v2); the last column moves to the newest day by itself
# Also compares all coding tasks with tokens through coding agents over the same weeks. Run by hand to add snapshot dates; it rewrites rows 57 onward.
require_relative 'build_workbook'
require_relative 'chart_tools'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nset calculation to calculation manual\nend tell), 'open_uc')
UC = 'Share by use case'; D = 'Data_OR_UseCase_v2'; CA = 'Weekly Token_Coding Agents'; T = 57; G0 = 82
GRP = ['Coding (incl. DevOps)', 'Data processing', 'Research & writing', 'Business agents & support', 'Single-prompt Q&A, chat', 'Creative & roleplay', 'Images, audio, search', 'Vertical (finance, math)'].freeze
AGT = 'Agent steps (taken out)'
OLDM = { 0 => ['Code Generation', 'Debugging', 'File I/O', 'Shell Execution', 'Frontend UI', 'Code Review', 'Repo Scan', 'DevOps & Config', 'Devops', 'SQL & Database', 'Security audit'], 1 => ['Extraction', 'Transformation', 'Classification tagging'],
         2 => ['Content writing', 'Summarization', 'Research & reports', 'Translation'], 3 => ['Customer support'],
         4 => ['Conversational reply', 'Q&A & knowledge'], 5 => ['Roleplay & fiction'], 7 => ['Finance & trading', 'Math'], 8 => ['Workflow execution', 'Multi step planning', 'Memory extraction', 'Web search', 'Tool dispatch'] }.freeze
BROAD = Hash.new('General').merge(%w[Extraction Transformation].map { |t| [t, 'Data'] }.to_h, OLDM[8].map { |t| [t, 'Agent'] }.to_h, (OLDM[0] - ['Devops', 'Security audit']).map { |t| [t, 'Code'] }.to_h).freeze
NEWM = [[0, /\Asoftware\./], [1, /\Adata\./], [2, /research_synthesis|planning_decision|context_grounded|\Awriting\./], [3, /service_issue|transactional|workflow_control/], [4, /factual_qa|explanation|casual|advice/], [5, /\Acreative/], [6, /\A(media|retrieval)/], [7, /math_logic/]].freeze
snap = CSV.read(File.join(TU::ROOT, 'clean', 'or_task_share_snapshots.csv'), headers: true)
rep = CSV.read(File.join(TU::ROOT, 'clean', 'or_soai_task_share.csv'), headers: true).map { |r| [r['task'], r['share_tokens'].to_f] }.to_h
tasks = snap.select { |r| r['level'] == 'task' }.map { |r| r['task'] }.uniq.sort
map = tasks.map { |t| g = NEWM.find { |_, rx| t =~ rx } or abort("stopped: no group for #{t}"); [t, GRP[g[0]]] }.sort_by { |t, g| [GRP.index(g), t] }
lost = rep.keys - tasks.map { |t| t.split('.', 2)[1] }
abort "stopped: report tasks with no match: #{lost.join(', ')}" if lost.any?
days = snap.map { |r| r['snapshot_date'] }.uniq.sort
pick = days.each_with_object([]) { |d, a| a << d if a.empty? || Date.parse(d) - Date.parse(a.last) >= 6 }
pick[-1] = days.last if Date.parse(days.last) - Date.parse(pick.last) < 6
used = osa(tell("set n to 0\nrepeat with r in (get value of range \"A#{T}:AF180\" of worksheet #{q(UC)} of wb)\nrepeat with x in r\nif (x as string) is not \"\" then set n to n + 1\nend repeat\nend repeat\nreturn n & \"|\" & (value of range \"A#{T}\" of worksheet #{q(UC)} of wb)"), 'uc_free')
abort "stopped: rows #{T}+ hold something else: #{used}" unless used =~ /\A0\D/ || used.include?('Use cases regrouped')
osa(tell("clear contents (range \"A#{T}:AF180\" of worksheet #{q(UC)} of wb)\nclear range formats (range \"A#{T}:AF180\" of worksheet #{q(UC)} of wb)"), 'uc_clr')

nc = pick.size; c1 = 7; last = cn(c1 + nc - 1); spO = cn(c1 + nc + 1); spN = cn(c1 + nc + 2) # B:E old, F report, G.. December, blank, spend
gz = G0 + GRP.size; tot = gz + 1; memo = gz + 2
M0 = memo + 4; mz = M0 + map.size - 1; OC0 = mz + 4
old = OLDM.flat_map { |g, ts| ts.map { |t| [t, BROAD[t], g == 8 ? AGT : GRP[g]] } }; oz = OC0 + old.size - 1
write_block(UC, T, 'A', [['Use cases regrouped (Bernstein grouping of OpenRouter tasks): share of tokens over the prior 30 days. OpenRouter changed its categories after 5-Oct'],
  ['Source: OpenRouter (0.25% sample, so an estimate), Bernstein analysis. Old "agent steps" (about a third of tokens) are taken out before Oct-Nov and the rest rescaled to 100%, because the new categories have no such group. 4-Sep and 5-Oct are part estimated: only broad categories were published. Oct-Nov is from the State of AI report (new categories from 24-Sep; exact dates not given). Only the coding total (about half) roughly compares across the change; read the other groups within 17-Jul to 5-Oct, or from Oct-Nov on.']])
write_block(UC, G0 - 1, 'A', [['Share of tokens, 30 days to', 'Old categories, agent steps taken out', nil, nil, nil, 'New categories'] + [nil] * (nc + 1) + ['Share of spend', nil]])
write_block(UC, G0 + 1, 'A', GRP.map { |g| [g] } + [['Total'], [AGT + ', share of all tokens']])
write_block(UC, G0, 'G', [pick[0..-2]]) if nc > 1
write_block(UC, M0 - 2, 'A', [['New OpenRouter tasks and their group (share of tokens; last column share of spend)']])
write_block(UC, M0 - 1, 'A', [['OpenRouter task', nil, 'Group', nil, nil, 'Oct-Nov']])
write_block(UC, M0, 'A', map.map { |t, g| [t, nil, g, nil, nil, rep[t.split('.', 2)[1]] || 0] })
write_block(UC, OC0 - 2, 'A', [['Old OpenRouter tasks and their group (share of all tokens; last column share of spend). 4-Sep and 5-Oct = broad category that day x the 19-Aug task mix']])
write_block(UC, OC0 - 1, 'A', [['OpenRouter task', 'Broad category', 'Group', nil, nil, nil, nil, 'Spend']])
write_block(UC, OC0, 'A', old)

b = ["set s to worksheet #{q(UC)} of wb"]
fm = ->(rng, f) { b << "set formula of range #{q(rng)} of s to #{q(f)}" }
olds = [['B', 5, 'D'], ['C', 7, 'E'], ['D', 9, 'F'], ['E', 10, 'G']] # table column, source row on this tab, task-table column
fm.("A#{G0}", 'Group'); fm.("F#{G0}", 'Oct-Nov')
fm.("#{last}#{G0}", "=MAX('#{D}'!$A$4:$A$20000)"); fm.("#{spO}#{G0}", '=$A$7'); fm.("#{spN}#{G0}", "=#{last}#{G0}")
olds.each do |c, r, t|
  fm.("#{c}#{G0}", "=$A$#{r}"); fm.("#{t}#{OC0 - 1}", "=#{c}$#{G0}")
  fm.("#{t}#{OC0}:#{t}#{oz}", r < 9 ? "=INDEX($L$#{r}:$AN$#{r},MATCH($A#{OC0},$L$4:$AN$4,0))" : "=INDEX($B$#{r}:$E$#{r},MATCH($B#{OC0},$B$4:$E$4,0))*INDEX($L$16:$AN$16,MATCH($A#{OC0},$L$14:$AN$14,0))")
end
fm.("H#{OC0}:H#{oz}", "=INDEX($AP$7:$BR$7,MATCH($A#{OC0},$AP$4:$BR$4,0))")
(olds.map { |c, _, t| [c, t] } + [[spO, 'H']]).each do |c, t|
  fm.("#{c}#{memo}", "=SUMIFS($#{t}$#{OC0}:$#{t}$#{oz},$C$#{OC0}:$C$#{oz},\"#{AGT}\")")
  fm.("#{c}#{G0 + 1}:#{c}#{gz}", "=SUMIFS($#{t}$#{OC0}:$#{t}$#{oz},$C$#{OC0}:$C$#{oz},$A#{G0 + 1})/(1-#{c}$#{memo})")
end
sif = ->(hdr, m) { "=SUMIFS('#{D}'!$F$4:$F$20000,'#{D}'!$A$4:$A$20000,#{hdr},'#{D}'!$B$4:$B$20000,\"#{m}\",'#{D}'!$C$4:$C$20000,\"task\",'#{D}'!$E$4:$E$20000,$A#{M0})" }
grp = ->(c) { fm.("#{c}#{G0 + 1}:#{c}#{gz}", "=SUMIFS(#{c}$#{M0}:#{c}$#{mz},$C$#{M0}:$C$#{mz},$A#{G0 + 1})") }
grp.('F')
(0...nc).each { |i| c = cn(c1 + i); fm.("#{c}#{M0 - 1}", "=#{c}$#{G0}"); fm.("#{c}#{M0}:#{c}#{mz}", sif.("#{c}$#{G0}", 'tokens')); grp.(c) }
fm.("#{spN}#{M0 - 1}", 'Spend'); fm.("#{spN}#{M0}:#{spN}#{mz}", sif.("#{spN}$#{G0}", 'spend')); grp.(spN)
fm.("B#{tot}:#{last}#{tot}", "=SUM(B#{G0 + 1}:B#{gz})"); fm.("#{spO}#{tot}:#{spN}#{tot}", "=SUM(#{spO}#{G0 + 1}:#{spO}#{gz})")
["B#{G0}:#{spN}#{G0}", "D#{M0 - 1}:#{spN}#{M0 - 1}", "D#{OC0 - 1}:H#{OC0 - 1}"].each { |r| b << "set number format of range \"#{r}\" of s to \"d-mmm-yy\"" << "set horizontal alignment of range \"#{r}\" of s to horizontal align right" }
["B#{G0 + 1}:#{spN}#{memo}", "D#{M0}:#{spN}#{mz}", "D#{OC0}:H#{oz}"].each { |r| b << "set number format of range \"#{r}\" of s to \"0.0%\"" }
b << "set color of font object of range \"F#{M0}:F#{mz}\" of s to {0, 0, 255}" # typed from the report
b << 'calculate s'
osa(tell(b.join("\n")), 'uc_fill')

# chart data: the table turned on its side (Excel's scripting needs chart series in columns), then all coding vs. coding agents over the same weeks
X0 = c1 + nc + 4; sc = ->(i) { cn(X0 + i) }; cols = (2..(c1 + nc - 1)).map { |i| cn(i) }; xz = G0 + cols.size
ur = ->(k) { G0 + 1 + k + (k >= olds.size ? 1 : 0) }; uz = xz + 1 # one empty row after the old categories = the gap in the use-case chart
K0 = X0 + GRP.size + 2; kc = ->(i) { cn(K0 + i) }
write_block(UC, G0 - 1, sc.(0), [['Chart data: the table on the left, turned on its side']])
write_block(UC, G0 - 1, kc.(0), [['All coding vs. coding agents (e.g. Claude Code, Codex, pi, Hermes), share of all tokens, same four weeks']])
write_block(UC, G0, kc.(0), [['30 days to', 'All coding tasks', 'Coding agents', 'Difference (pts)', 'Coding outside agents, at least']])
g = ["set s to worksheet #{q(UC)} of wb"]; fg = ->(a, f) { g << "set formula of range #{q(a)} of s to #{q(f)}" }
fg.("#{sc.(0)}#{G0}", 'Snapshot'); GRP.each_index { |i| fg.("#{sc.(i + 1)}#{G0}", "=$A#{G0 + 1 + i}") }
cols.each_with_index do |c, k|
  r = G0 + 1 + k
  u = ur.(k)
  fg.("#{sc.(0)}#{u}", c == 'F' ? "=F$#{G0}" : "=TEXT(#{c}$#{G0},\"d-mmm\")")
  GRP.each_index { |i| fg.("#{sc.(i + 1)}#{u}", "=#{c}#{G0 + 1 + i}") }
  w = c == 'F' ? ['">="&DATE(2026,9,28)', '"<="&DATE(2026,11,23)'] : ["\">\"&#{c}$#{G0}-34", "\"<=\"&#{c}$#{G0}-6"]
  sum = ->(col) { "SUMIFS('#{CA}'!$#{col}$24:$#{col}$400,'#{CA}'!$A$24:$A$400,#{w[0]},'#{CA}'!$A$24:$A$400,#{w[1]})" }
  fg.("#{kc.(0)}#{r}", "=#{sc.(0)}#{u}"); fg.("#{kc.(1)}#{r}", "=#{sc.(1)}#{u}"); fg.("#{kc.(2)}#{r}", "=#{sum.('B')}/#{sum.('BO')}")
  fg.("#{kc.(3)}#{r}", "=#{kc.(1)}#{r}-#{kc.(2)}#{r}"); fg.("#{kc.(4)}#{r}", "=#{kc.(3)}#{r}/#{kc.(1)}#{r}")
end
g << "set number format of range \"#{sc.(1)}#{G0 + 1}:#{sc.(GRP.size)}#{uz}\" of s to \"0.0%\"" << "set number format of range \"#{kc.(1)}#{G0 + 1}:#{kc.(4)}#{xz}\" of s to \"0.0%\"" << 'calculate s'
osa(tell(g.join("\n")), 'uc_side')
write_block(UC, xz + 1, kc.(0), [['"At least" assumes every coding-agent token is coding work. Some is not, so the true share outside agents is higher. Agent tokens are actual counts; coding tasks are a 0.25% sample.']])

[['A', spN, G0, memo], ['A', spN, M0 - 1, mz], ['A', 'H', OC0 - 1, oz], [sc.(0), sc.(GRP.size), G0, uz], [kc.(0), kc.(4), G0, xz + 1]].each { |a, z, h, e| style_table(UC, a, z, h, e) }
osa(tell("set s to worksheet #{q(UC)} of wb\nset wrap text of range \"A#{T}:#{kc.(4)}#{oz}\" of s to false\nset wrap text of range \"#{kc.(0)}#{G0}:#{kc.(4)}#{G0}\" of s to true\nset name of font object of range \"A#{T}:A#{T + 1}\" of s to \"Arial\"\nset font size of font object of range \"A#{T}:A#{T + 1}\" of s to 9\nset bold of font object of range \"A#{T}\" of s to true"), 'uc_wrap')
ucats = "$#{sc.(0)}$#{G0 + 1}:$#{sc.(0)}$#{uz}"; cats = "$#{kc.(0)}$#{G0 + 1}:$#{kc.(0)}$#{xz}"
mk_chart(UC, 'UC_groups_time', 'B60', 'I80', 'Share of tokens by use case (OpenRouter changed its categories after 5-Oct)', ucats,
         GRP.each_index.map { |i| c = sc.(i + 1); ["='#{UC}'!$#{c}$#{G0}", "$#{c}$#{G0 + 1}:$#{c}$#{uz}", CPAL[i]] }, fmt: '0%')
mk_chart(UC, 'UC_coding_gap', 'I60', 'N80', 'All coding vs. coding agents, share of tokens', cats,
         [1, 2].map { |i| c = kc.(i); ["='#{UC}'!$#{c}$#{G0}", "$#{c}$#{G0 + 1}:$#{c}$#{xz}", CPAL[i - 1]] }, type: 'column clustered', fmt: '0%')
mk_chart(UC, 'UC_groups_spend', 'N60', 'T80', 'Share of tokens vs. spend by use case (latest 30 days)', "$A$#{G0 + 1}:$A$#{gz}",
         [['Share of tokens', "$#{last}$#{G0 + 1}:$#{last}$#{gz}", CPAL[0]], ['Share of spend', "$#{spN}$#{G0 + 1}:$#{spN}$#{gz}", CPAL[1]]], type: 'column clustered', fmt: '0%')
osa(tell("set ch to chart of chart object \"UC_groups_time\" of worksheet #{q(UC)} of wb\nset maximum scale of (get axis ch axis type value axis which axis primary axis) to 1"), "uc_axis")
osa(tell("set calculation to calculation automatic\ncalculate\nsave wb"), 'uc_save')
puts "use-case groups: #{map.size} tasks, snapshots #{pick.join(', ')}; table A#{G0}:#{spN}#{memo}; coding vs. agents #{kc.(0)}#{G0}:#{kc.(4)}#{xz}"
