# "Share by use case" tab, rows 57 onward (Peter, 30-Dec-2026): use cases regrouped into eight plain groups, July to December, tokens and spend.
# DevOps is counted once (inside Coding); finance and math are one vertical-specific group. Run once; formulas follow the data tab, so the last snapshot
# column moves to the newest day by itself. Re-run to add snapshot dates (it redraws only its own two charts and rewrites rows 57 onward).
# OpenRouter changed its categories between 5-Oct and 3-Dec: old "Agent" steps have no equivalent, so they keep their own group.
require_relative 'build_workbook'
require_relative 'chart_tools'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nset calculation to calculation manual\nend tell), 'open_uc')
UC = 'Share by use case'; D = 'Data_OR_UseCase_v2'; T = 57
GRP = ['Coding (incl. DevOps)', 'Data processing', 'Research & writing', 'Business agents & support', 'Single-prompt Q&A, chat', 'Creative & roleplay', 'Images, audio, search', 'Vertical (finance, math)', 'Agent steps (old categories only)'].freeze
OLDM = { 0 => ['Code Generation', 'Debugging', 'File I/O', 'Shell Execution', 'Frontend UI', 'Code Review', 'Repo Scan', 'DevOps & Config', 'Devops', 'SQL & Database', 'Security audit'], 1 => ['Extraction', 'Transformation', 'Classification tagging'],
         2 => ['Content writing', 'Summarization', 'Research & reports', 'Translation'], 3 => ['Customer support'], 8 => ['Workflow execution', 'Multi step planning', 'Memory extraction', 'Web search', 'Tool dispatch'],
         4 => ['Conversational reply', 'Q&A & knowledge'], 5 => ['Roleplay & fiction'], 7 => ['Finance & trading', 'Math'] }.freeze
NEWM = [[0, /\Asoftware\./], [1, /\Adata\./], [2, /research_synthesis|planning_decision|context_grounded|\Awriting\./], [3, /service_issue|transactional|workflow_control/], [4, /factual_qa|explanation|casual|advice/], [5, /\Acreative/], [6, /\A(media|retrieval)/], [7, /math_logic/]].freeze
snap = CSV.read(File.join(TU::ROOT, 'clean', 'or_task_share_snapshots.csv'), headers: true)
tasks = snap.select { |r| r['level'] == 'task' }.map { |r| r['task'] }.uniq.sort
map = tasks.map { |t| g = NEWM.find { |_, rx| t =~ rx } or abort("stopped: no group for #{t}"); [t, GRP[g[0]]] }.sort_by { |t, g| [GRP.index(g), t] }
days = snap.map { |r| r['snapshot_date'] }.uniq.sort
pick = days.each_with_object([]) { |d, a| a << d if a.empty? || Date.parse(d) - Date.parse(a.last) >= 6 }
pick[-1] = days.last if Date.parse(days.last) - Date.parse(pick.last) < 6
used = osa(tell("set n to 0\nrepeat with r in (get value of range \"A#{T}:V140\" of worksheet #{q(UC)} of wb)\nrepeat with x in r\nif (x as string) is not \"\" then set n to n + 1\nend repeat\nend repeat\nreturn n & \"|\" & (value of range \"A#{T}\" of worksheet #{q(UC)} of wb)"), 'uc_free')
abort "stopped: rows #{T}+ hold something else: #{used}" unless used =~ /\A0\D/ || used.include?('Use cases regrouped')
osa(tell("clear contents (range \"A#{T}:V140\" of worksheet #{q(UC)} of wb)"), 'uc_clr')
write_block(UC, T, 'A', [['Use cases regrouped (Bernstein grouping of OpenRouter tasks), share of tokens and spend over the prior 30 days'],
  ["Source: OpenRouter (0.25% sample, so an estimate), Bernstein analysis. OpenRouter replaced its categories between 5-Oct and 3-Dec-2026: compare levels within Jul-Aug or within December, not across. December windows overlap (rolling 30 days)."]])
G0 = 82; OD = [[5, 'B'], [7, 'C']].freeze # old snapshots with task detail: 17-Jul (row 5), 17-Aug (row 7)
nc = pick.size; last = cn(3 + nc); spO = cn(5 + nc); spN = cn(6 + nc)
write_block(UC, G0 - 1, 'A', [['Share of tokens, snapshot of', 'Old categories', nil, 'New categories'] + [nil] * nc + ['Share of spend', nil]])
osa(tell("set s to worksheet #{q(UC)} of wb\n" + [["A#{G0}", '"Group"'], ["B#{G0}", '"=$A$5"'], ["C#{G0}", '"=$A$7"'], ["#{spO}#{G0}", '"=$A$7"'], ["#{spN}#{G0}", "\"=#{last}#{G0}\""], ["#{last}#{G0}", "\"=MAX('#{D}'!$A$4:$A$20000)\""]].map { |a, v| "set formula of range \"#{a}\" of s to #{v}" }.join("\n")), 'uc_hdr')
write_block(UC, G0, 'D', [pick[0..-2]])
write_block(UC, G0 + 1, 'A', GRP.map { |g| [g] } + [['Total']])
M0 = G0 + GRP.size + 5 # task tables
old = OLDM.flat_map { |g, ts| ts.map { |t| [t, GRP[g]] } }
write_block(UC, M0 - 2, 'A', [['December tasks and their group (share of tokens; last column share of spend)']])
write_block(UC, M0 - 1, 'A', [['OpenRouter task', nil, 'Group']]); write_block(UC, M0, 'A', map.map { |t, g| [t, nil, g] })
OC0 = M0 + map.size + 3
write_block(UC, OC0 - 2, 'A', [['July and August tasks and their group (share of tokens; last column share of spend)']])
write_block(UC, OC0 - 1, 'A', [['OpenRouter task', nil, 'Group', 'Tokens', 'Tokens', 'Spend']]); write_block(UC, OC0, 'A', old.map { |t, g| [t, nil, g] })
mz = M0 + map.size - 1; oz = OC0 + old.size - 1; gz = G0 + GRP.size
b = ["set s to worksheet #{q(UC)} of wb"]
fm = ->(rng, f) { b << "set formula of range #{q(rng)} of s to #{q(f)}" }
sif = ->(hdr, m) { "=SUMIFS('#{D}'!$F$4:$F$20000,'#{D}'!$A$4:$A$20000,#{hdr},'#{D}'!$B$4:$B$20000,\"#{m}\",'#{D}'!$C$4:$C$20000,\"task\",'#{D}'!$E$4:$E$20000,$A#{M0})" }
(0...nc).each { |i| c = cn(4 + i); fm.("#{c}#{M0 - 1}", "=#{c}$#{G0}"); fm.("#{c}#{M0}:#{c}#{mz}", sif.("#{c}$#{G0}", 'tokens')); fm.("#{c}#{G0 + 1}:#{c}#{gz}", "=SUMIFS(#{c}$#{M0}:#{c}$#{mz},$C$#{M0}:$C$#{mz},$A#{G0 + 1})") }
fm.("#{spN}#{M0 - 1}", '="Spend"'); fm.("#{spN}#{M0}:#{spN}#{mz}", sif.("#{spN}$#{G0}", 'spend')); fm.("#{spN}#{G0 + 1}:#{spN}#{gz}", "=SUMIFS(#{spN}$#{M0}:#{spN}$#{mz},$C$#{M0}:$C$#{mz},$A#{G0 + 1})")
[['D', '$L$5:$AN$5', '$L$4:$AN$4'], ['E', '$L$7:$AN$7', '$L$4:$AN$4'], ['F', '$AP$7:$BR$7', '$AP$4:$BR$4']].each { |c, r, h| fm.("#{c}#{OC0}:#{c}#{oz}", "=INDEX(#{r},MATCH($A#{OC0},#{h},0))") }
[['B', 'D'], ['C', 'E'], [spO, 'F']].each { |c, s| fm.("#{c}#{G0 + 1}:#{c}#{gz}", "=SUMIFS($#{s}$#{OC0}:$#{s}$#{oz},$C$#{OC0}:$C$#{oz},$A#{G0 + 1})") }
fm.("B#{gz + 1}:#{last}#{gz + 1}", "=SUM(B#{G0 + 1}:B#{gz})"); fm.("#{spO}#{gz + 1}:#{spN}#{gz + 1}", "=SUM(#{spO}#{G0 + 1}:#{spO}#{gz})")
["B#{G0}:#{spN}#{G0}", "D#{M0 - 1}:#{last}#{M0 - 1}"].each { |r| b << "set number format of range \"#{r}\" of s to \"d-mmm-yy\"" << "set horizontal alignment of range \"#{r}\" of s to horizontal align right" }
["B#{G0 + 1}:#{spN}#{gz + 1}", "D#{M0}:#{spN}#{mz}", "D#{OC0}:F#{oz}"].each { |r| b << "set number format of range \"#{r}\" of s to \"0.0%\"" }
b << "set name of font object of range \"A#{T}:#{spN}#{oz}\" of s to \"Arial\"" << "set font size of font object of range \"A#{T}:#{spN}#{oz}\" of s to 9" << "set bold of font object of range \"A#{T}\" of s to true"
b << "calculate s"
osa(tell(b.join("\n")), 'uc_fill')
[[G0, gz + 1], [M0 - 1, mz], [OC0 - 1, oz]].each { |h, z| style_table(UC, 'A', spN, h, z) }
osa(tell("set wrap text of range \"A#{T}:#{spN}#{oz}\" of worksheet #{q(UC)} of wb to false"), 'uc_wrap')
uc = ->(c, r) { "$#{c}$#{r}" }
cp = CPAL + [[230, 160, 60]]
# the same table with snapshots down the rows (Excel's scripting needs chart series in columns)
X0 = 13; sc = ->(i) { cn(X0 + i) }; cols = ['B', 'C'] + (0...nc).map { |i| cn(4 + i) }; xz = G0 + cols.size
write_block(UC, G0 - 1, sc.(0), [['Chart data: the table on the left, turned on its side']])
g = ["set s to worksheet #{q(UC)} of wb"]
cols.each_with_index { |c, k| g << "set formula of range \"#{sc.(0)}#{G0 + 1 + k}\" of s to \"=#{c}$#{G0}\""; GRP.each_index { |i| g << "set formula of range \"#{sc.(i + 1)}#{G0 + 1 + k}\" of s to \"=#{c}#{G0 + 1 + i}\"" } }
GRP.each_index { |i| g << "set formula of range \"#{sc.(i + 1)}#{G0}\" of s to \"=$A#{G0 + 1 + i}\"" }
g << "set value of range \"#{sc.(0)}#{G0}\" of s to \"Snapshot\"" << "set number format of range \"#{sc.(0)}#{G0 + 1}:#{sc.(0)}#{xz}\" of s to \"d-mmm-yy\"" << "set number format of range \"#{sc.(1)}#{G0 + 1}:#{sc.(GRP.size)}#{xz}\" of s to \"0.0%\"" << 'calculate s'
osa(tell(g.join("\n")), 'uc_side')
style_table(UC, sc.(0), sc.(GRP.size), G0, xz)
osa(tell("set wrap text of range \"#{sc.(0)}#{G0 - 1}:#{sc.(GRP.size)}#{xz}\" of worksheet #{q(UC)} of wb to false"), 'uc_wrap2')
mk_chart(UC, 'UC_groups_time', 'B60', 'H80', 'Share of tokens by use case (rolling 30 days; categories changed between Oct and Dec)', "$#{sc.(0)}$#{G0 + 1}:$#{sc.(0)}$#{xz}",
         GRP.each_index.map { |i| c = sc.(i + 1); ["='#{UC}'!$#{c}$#{G0}", "$#{c}$#{G0 + 1}:$#{c}$#{xz}", cp[i]] }, fmt: '0%', catfmt: 'd-mmm')
mk_chart(UC, 'UC_groups_spend', 'H60', 'O80', 'Share of tokens vs. spend by use case (latest 30 days)', "$A$#{G0 + 1}:$A$#{gz - 1}",
         [['Share of tokens', "$#{last}$#{G0 + 1}:$#{last}$#{gz - 1}", CPAL[0]], ['Share of spend', "$#{spN}$#{G0 + 1}:$#{spN}$#{gz - 1}", CPAL[1]]], type: 'column clustered', fmt: '0%')
osa(tell("set calculation to calculation automatic\ncalculate\nsave wb"), 'uc_save')
puts "use-case groups: #{map.size} tasks, snapshots #{pick.join(', ')}; table A#{G0}:#{spN}#{gz + 1}"
