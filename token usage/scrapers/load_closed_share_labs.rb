# "Weekly Total Token" BH:BM and chart "WTT_closed_share_labs" (Peter, 31-Dec-2026): closed-weight token share with Meta (Muse) and TypeSafe taken out of "Other closed-weight".
# All formulas: OpenAI, Anthropic and Google link to Peter's own share columns (AX:AZ, never written here); Meta and TypeSafe come from Model Launches (U:AD).
# Runs in --build after load_model_launches.rb. Once the chart exists only its ranges grow, so edits made to it by hand are kept.
require_relative 'build_workbook'
require_relative 'chart_tools'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nend tell), 'open_csl')
W = 'Weekly Total Token'; HR = 140; A1 = HR + 1
head = osa(tell("return (string value of range \"AX#{HR}\" of worksheet #{q(W)} of wb) & \"|\" & (string value of range \"BA#{HR}\" of worksheet #{q(W)} of wb) & \"|\" & (string value of range \"BH#{HR}\" of worksheet #{q(W)} of wb) & \"|\" & (string value of range \"I#{HR}\" of worksheet #{q(W)} of wb)"), 'csl_head').split('|', -1)
abort "stopped: Weekly Total Token columns have moved (#{head.inspect})" unless head[0] == 'OpenAI' && head[1] == 'Other closed-weight' && ['', 'OpenAI'].include?(head[2]) && head[3] =~ /OpenAI/
last = osa(tell("return first row index of (get end (range \"AX#{HR}\" of worksheet #{q(W)} of wb) direction toward the bottom)"), 'csl_last').to_i
abort "stopped: no weeks found (#{last})" unless last > A1 && last < 1000
write_block(W, HR - 1, 'BH', [['% of closed weight, Meta and TypeSafe shown separately']])
write_block(W, HR, 'BH', [['OpenAI', 'Anthropic', 'Google', 'Meta (Muse)', 'TypeSafe', 'Other closed-weight']])
ml = ->(c) { "=INDEX('Model Launches'!$V$46:$AD$400,MATCH($A#{A1},'Model Launches'!$U$46:$U$400,0),MATCH(#{c}$#{HR},'Model Launches'!$V$45:$AD$45,0))*1000/SUM($I#{A1}:$K#{A1},$O#{A1})" }
b = ["set s to worksheet #{q(W)} of wb"]
{ 'BH' => "=AX#{A1}", 'BI' => "=AY#{A1}", 'BJ' => "=AZ#{A1}", 'BK' => ml.('BK'), 'BL' => ml.('BL'), 'BM' => "=1-SUM(BH#{A1}:BL#{A1})" }.each { |c, f| b << "set formula of range \"#{c}#{A1}:#{c}#{last}\" of s to #{q(f)}" }
b << "set number format of range \"BH#{A1}:BM#{last}\" of s to \"0%\"" << 'set column width of range "BH:BM" of s to 12' << 'calculate s'
osa(tell(b.join("\n")), 'csl_fill')
style_table(W, 'BH', 'BM', HR, last)
cols = %w[BH BI BJ BK BL BM]; name = 'WTT_closed_share_labs'
has = osa(tell("try\nif (count of series of chart of chart object #{q(name)} of worksheet #{q(W)} of wb) is 6 then return name of chart object #{q(name)} of worksheet #{q(W)} of wb\nend try\nreturn \"none\""), 'csl_has').strip
if has == name
  osa(tell("set ch to chart of chart object #{q(name)} of worksheet #{q(W)} of wb\n" + cols.each_with_index.map { |c, i| "set series values of series #{i + 1} of ch to \"='#{W}'!$#{c}$#{A1}:$#{c}$#{last}\"\nset xvalues of series #{i + 1} of ch to \"='#{W}'!$A$#{A1}:$A$#{last}\"" }.join("\n")), 'csl_ext')
else
  was = osa(%(tell application "Microsoft Excel"\nset n to name of active sheet of workbook "#{WB}"\nactivate object worksheet "#{W}" of workbook "#{WB}"\nselect range "AQ193" of worksheet "#{W}" of workbook "#{WB}"\nreturn n\nend tell), 'csl_act') # Excel refuses new series here (error -50) unless the tab is active
  co = [CPAL[0], CPAL[1], CPAL[2], CPAL[5], CPAL[6], CPAL[3]]
  mk_chart(W, name, 'AQ193', 'AW211', 'Closed-weight token share, Meta and TypeSafe shown separately', "$A$#{A1}:$A$#{last}",
           cols.each_with_index.map { |c, i| ["='#{W}'!$#{c}$#{HR}", "$#{c}$#{A1}:$#{c}$#{last}", co[i]] }, type: 'area stacked 100', fmt: '0%', catfmt: 'd-mmm', spacing: 4)
  osa(tell("select range \"A1\" of worksheet #{q(W)} of wb\nactivate object worksheet #{q(was)} of wb"), 'csl_back')
end
LOG << [W, "BH#{A1}:BM#{last}", 'Closed-weight share with Meta and TypeSafe shown separately']
osa(tell("calculate\nsave wb"), 'csl_save')
puts "closed-weight share by lab: rows #{A1}-#{last}; latest " + osa(tell("set o to \"\"\nrepeat with c in {\"BH\",\"BI\",\"BJ\",\"BK\",\"BL\",\"BM\"}\nset o to o & (string value of range (c & \"#{last}\") of worksheet #{q(W)} of wb) & \" \"\nend repeat\nreturn o"), 'csl_show')
