# Peter's own working on Data_SoAI_Coding_Labs (E18:F26, E486:E494; v10 copy, 30-Dec-2026): Xiaomi's and Qwen's coding share x coding-agent tokens.
# load_history_tabs.rb clears and rewrites that tab, so this puts Peter's formulas back, exactly as typed, and resets Peter's Qwen chart. Runs in --build after load_history_tabs.rb.
require_relative 'build_workbook'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nend tell), 'open_ps')
SL = 'Data_SoAI_Coding_Labs'
at = osa(tell("set s to worksheet #{q(SL)} of wb\nreturn (value2 of range \"A18\" of s as integer) & \"|\" & (value of range \"C18\" of s) & \"|\" & (value2 of range \"A486\" of s as integer) & \"|\" & (value of range \"C486\" of s) & \"|\" & (value of range \"C472\" of s) & \"|\" & (value of range \"C523\" of s) & \"|\" & (value2 of range \"A33\" of worksheet \"Weekly Token_Coding Agents\" of wb as integer)"), 'ps_at').gsub(', ', '').strip
ok = at == '46090|Xiaomi|46090|Qwen|Qwen|Qwen|46090' # same rows as in Peter's copy (week of 9-Mar-2026)
TU.qa('keep_peter_soai', "Peter's Xiaomi and Qwen working sits on the right rows", ok, at)
abort 'stopped: rows moved, nothing written' unless ok
f = (0..8).flat_map { |i| [["E#{18 + i}", "=D#{18 + i}*'Weekly Token_Coding Agents'!B#{33 + i}"], ["F#{18 + i}", "=E#{486 + i}"], ["E#{486 + i}", "=D#{486 + i}*'Weekly Token_Coding Agents'!B#{33 + i}"]] }
osa(tell("set s to worksheet #{q(SL)} of wb\n" + f.map { |c, x| "set formula of range \"#{c}\" of s to #{q(x)}" }.join("\n") + "\nset ch to chart of chart object \"Chart 1\" of s\nset series values of series 1 of ch to \"='#{SL}'!$D$472:$D$523\"\nset xvalues of series 1 of ch to \"='#{SL}'!$C$472:$C$523\"\ncalculate\nsave wb"), 'ps_put')
puts "Peter's SoAI working: #{f.size} formulas and the Qwen chart in place"
