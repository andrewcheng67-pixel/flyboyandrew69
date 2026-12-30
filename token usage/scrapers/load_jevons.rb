# Jevons multiplier on "Price and Spend", columns AC onward (Peter, 28-Dec-2026: add Robin Zhu's method to our master file).
#   Method (Robin): compare the latest four weeks with the four weeks that ended 13 or 26 weeks earlier.
#   Multiplier = LN(token growth factor) / LN(token growth factor / spend growth factor). Above 1x, total spend rose as the price per token fell. #N/A when the price rose or data is missing.
#   Ramp        Data_Ramp_Weekly_Total (this script, from clean/ramp_token_volume_spend_weekly.csv: all model rows added up)
#   OpenRouter  Data_SoAI_Weekly (paid tokens, published to 23-Nov-2026); the four weeks after that are Robin's estimates, the only typed inputs (inputs/jevons/, blue in the tab)
# Runs in --build after load_weekly_tabs.rb. Refreshes its own table and four charts only.
require_relative 'build_workbook'
require_relative 'chart_tools'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nset calculation to calculation manual\nend tell), 'open_jv')
PS = 'Price and Spend'; RT = 'Data_Ramp_Weekly_Total'; J0 = 66
sums = Hash.new { |h, k| h[k] = Hash.new(0.0) }
TU.read_csv('ramp_token_volume_spend_weekly').each { |r| sums[r['period_end']][r['metric_key']] += r['metric_value'].to_f if r['dimension_type'] == 'model' }
add_data_tab(RT, ['Week ending (Fri)', 'Token volume (index)', 'Token spend (index)'], sums.keys.sort.map { |d| [d, sums[d]['token_volume'], sums[d]['token_spend']] },
             'Ramp AI Index: weekly tokens and spend of Ramp business customers, all models added up (index values, not dollars). Ramp weeks run Saturday to Friday and Ramp revises the history.')
osa(tell("set s to worksheet #{q(RT)} of wb\nset number format of range \"A4:A400\" of s to \"d-mmm-yy\"\nset number format of range \"B4:C400\" of s to \"#,##0.0\"\nset column width of range \"A:C\" of s to 18"), 'jv_rt')
est = CSV.read(File.join(TU::ROOT, 'inputs', 'jevons', 'or_december_estimates.csv'), headers: true)
fri0 = Date.parse('2026-01-02'); lastf = [Date.parse(sums.keys.max), Date.parse(est.map { |r| r['week_start'] }.max) + 4].max
z = J0 + (lastf - fri0).to_i / 7
osa(tell("clear contents (range \"AC62:BP400\" of worksheet #{q(PS)} of wb)"), 'jv_clr')
write_block(PS, 62, 'AC', [["Jevons multiplier (Robin Zhu's method): token growth vs. the fall in price per token. Above 1x, total spend rose as price fell. #N/A = price rose, or not enough data. Blue = typed inputs (Robin's December estimates; OpenRouter's published ratios)."]])
write_block(PS, 64, 'AC', [['OpenRouter weekly index', nil, nil, nil, 'Ramp: latest 4 weeks vs. 13 weeks earlier', nil, nil, nil, 'OpenRouter: latest 4 weeks vs. 13 weeks earlier', nil, nil, nil, 'Ramp: latest 4 weeks vs. 26 weeks earlier', nil, nil, nil, 'OpenRouter: latest 4 weeks vs. 26 weeks earlier', nil, nil, nil, 'Chart lines']])
grp = ['Token growth', 'Spend growth', 'Price change', 'Multiplier (x)']
write_block(PS, 65, 'AC', [['Week ending (Fri)', 'Paid tokens', 'Spend', 'Basis'] + grp * 4 + ['OpenRouter', 'OpenRouter, December estimate', 'OpenRouter', 'OpenRouter, December estimate', '1x = spend unchanged']])
r = J0; dt = "$AC$#{J0}:$AC$400"
rsum = ->(c, lag) { "SUMIFS(#{RT}!$#{c}$4:$#{c}$400,#{RT}!$A$4:$A$400,\">\"&$AC#{r}-#{lag + 28},#{RT}!$A$4:$A$400,\"<=\"&$AC#{r}-#{lag})" }
rcnt = ->(lag) { "COUNTIFS(#{RT}!$A$4:$A$400,\">\"&$AC#{r}-#{lag + 28},#{RT}!$A$4:$A$400,\"<=\"&$AC#{r}-#{lag})" }
osum = ->(c, lag) { "SUMIFS($#{c}$#{J0}:$#{c}$400,#{dt},\">\"&$AC#{r}-#{lag + 28},#{dt},\"<=\"&$AC#{r}-#{lag})" }
ocnt = ->(lag) { "COUNTIFS($AD$#{J0}:$AD$400,\">0\",#{dt},\">\"&$AC#{r}-#{lag + 28},#{dt},\"<=\"&$AC#{r}-#{lag})" }
fm = { 'AC' => nil }
block = lambda do |c0, sum, cnt, tc, sc, lag|
  a, b, c, d = (0..3).map { |i| cn(ci(c0) + i) }
  fm[a] = "=IF(AND(#{cnt.(0)}=4,#{cnt.(lag)}=4),#{sum.(tc, 0)}/#{sum.(tc, lag)}-1,NA())"
  fm[b] = "=IF(ISNUMBER(#{a}#{r}),#{sum.(sc, 0)}/#{sum.(sc, lag)}-1,NA())"
  fm[c] = "=(1+#{b}#{r})/(1+#{a}#{r})-1"
  fm[d] = "=IF(#{c}#{r}<0,LN(1+#{a}#{r})/-LN(1+#{c}#{r}),NA())"
end
block.('AG', rsum, rcnt, 'B', 'C', 91); block.('AK', osum, ocnt, 'AD', 'AE', 91); block.('AO', rsum, rcnt, 'B', 'C', 182); block.('AS', osum, ocnt, 'AD', 'AE', 182)
so = ->(c) { "INDEX(Data_SoAI_Weekly!$#{c}$4:$#{c}$400,MATCH($AC#{r}-4,Data_SoAI_Weekly!$A$4:$A$400,0))" }
fm['AD'] = "=IFERROR(IF(#{so.('L')}=\"\",\"\",#{so.('L')}),\"\")"; fm['AE'] = "=IFERROR(IF(#{so.('M')}=\"\",\"\",#{so.('M')}),\"\")"
fm['AF'] = "=IF(AD#{r}=\"\",\"\",IF(ISNUMBER(MATCH($AC#{r}-4,Data_SoAI_Weekly!$A$4:$A$400,0)),\"Published\",\"Estimate\"))"
[['AW', 'AX', 'AN'], ['AY', 'AZ', 'AV']].each { |p, e, m| fm[p] = "=IF($AF#{r}=\"Published\",#{m}#{r},NA())"; fm[e] = "=IF(OR($AF#{r}=\"Estimate\",$AF#{r + 1}=\"Estimate\"),#{m}#{r},NA())" }
fm['BA'] = '=1'; fm.delete('AC')
f = ["set s to worksheet #{q(PS)} of wb", "set formula of range \"AC#{J0}\" of s to \"=$A$66-3\"", "set formula of range \"AC#{J0 + 1}:AC#{z}\" of s to \"=AC#{J0}+7\""]
fm.each { |c, v| f << "set formula of range \"#{c}#{J0}:#{c}#{z}\" of s to #{q(v)}" }
osa(tell(f.join("\n")), 'jv_fill')
e0 = J0 + (Date.parse(est[0]['week_start']) + 4 - fri0).to_i / 7; e1 = e0 + est.size - 1
write_block(PS, e0, 'AD', est.map { |x| [x['paid_tokens_index'].to_f, x['spend_index'].to_f] })
# --- quarters: last four complete weeks of the quarter vs. the last four of the quarter before ---
write_block(PS, 64, 'BC', [['By quarter: last 4 complete weeks vs. last 4 of the quarter before', nil, nil, nil, 'Ramp', nil, nil, 'OpenRouter, published data', nil, nil, 'OpenRouter incl. December estimate', nil, nil, "OpenRouter's own ratio"]])
write_block(PS, 65, 'BC', [['Quarter', 'Quarter end', 'Ramp: last week', 'OpenRouter: last published week', 'Token growth', 'Spend growth', 'Ramp', 'Token growth', 'Spend growth', 'OpenRouter, published data', 'Token growth', 'Spend growth', 'OpenRouter, incl. December estimate', 'As published (typed)']])
write_block(PS, 66, 'BC', [['Q4 2025'], ['Q1 2026'], ['Q2 2026'], ['Q3 2026'], ['Q4 2026 to date']])
g = ["set s to worksheet #{q(PS)} of wb", 'set formula of range "BD66" of s to "=EOMONTH($A$66,-1)"', 'set formula of range "BD67:BD70" of s to "=EOMONTH(BD66,3)"']
g << "set formula of range \"BE66:BE70\" of s to #{q("=MAXIFS(#{RT}!$A$4:$A$400,#{RT}!$A$4:$A$400,\"<=\"&BD66)")}"
g << "set formula of range \"BF67:BF70\" of s to #{q("=MAXIFS(#{dt},$AF$#{J0}:$AF$400,\"Published\",#{dt},\"<=\"&BD67-2)")}" # OpenRouter weeks end on Sunday, two days after the Friday shown
qr = ->(c, d) { "SUMIFS(#{RT}!$#{c}$4:$#{c}$400,#{RT}!$A$4:$A$400,\">\"&#{d}-28,#{RT}!$A$4:$A$400,\"<=\"&#{d})" }
qo = ->(c, d) { "SUMIFS($#{c}$#{J0}:$#{c}$400,#{dt},\">\"&#{d}-28,#{dt},\"<=\"&#{d})" }
mult = ->(a, b) { "=IF(#{b}<#{a},LN(1+#{a})/(LN(1+#{a})-LN(1+#{b})),NA())" }
g << "set formula of range \"BG67:BG70\" of s to #{q("=#{qr.('B', 'BE67')}/#{qr.('B', 'BE66')}-1")}" << "set formula of range \"BH67:BH70\" of s to #{q("=#{qr.('C', 'BE67')}/#{qr.('C', 'BE66')}-1")}" << "set formula of range \"BI67:BI70\" of s to #{q(mult.('BG67', 'BH67'))}"
g << "set formula of range \"BJ68:BJ70\" of s to #{q("=#{qo.('AD', 'BF68')}/#{qo.('AD', 'BF67')}-1")}" << "set formula of range \"BK68:BK70\" of s to #{q("=#{qo.('AE', 'BF68')}/#{qo.('AE', 'BF67')}-1")}" << "set formula of range \"BL68:BL70\" of s to #{q(mult.('BJ68', 'BK68'))}"
ed = "MAXIFS(#{dt},$AF$#{J0}:$AF$400,\"Estimate\")"
g << "set formula of range \"BM70\" of s to #{q("=#{qo.('AD', ed)}/#{qo.('AD', 'BF69')}-1")}" << "set formula of range \"BN70\" of s to #{q("=#{qo.('AE', ed)}/#{qo.('AE', 'BF69')}-1")}" << "set formula of range \"BO70\" of s to #{q(mult.('BM70', 'BN70'))}"
osa(tell(g.join("\n")), 'jv_q')
write_block(PS, 67, 'BP', [[5.4], [5.5], [1.6], [1.2]])
write_block(PS, 72, 'BC', [["OpenRouter's own ratios are from its Jevons blog post (openrouter.ai/blog/insights/is-jevons-paradox-holding) and use its own method, so they differ from ours; its Q4 figure covers part of the quarter. Q1 can't be recalculated because the weekly index starts on 5-Jan."]])
style_table(PS, 'AC', 'BA', 65, z); style_table(PS, 'BC', 'BP', 65, 70)
h = ["set s to worksheet #{q(PS)} of wb", 'set column width of range "AB:AB" of s to 3', 'set column width of range "BB:BB" of s to 3', 'set column width of range "AC:BA" of s to 12', 'set column width of range "BC:BP" of s to 13']
{ "AC#{J0}:AC#{z}" => 'd-mmm-yy', "AD#{J0}:AE#{z}" => '#,##0.0', 'BD66:BF70' => 'd-mmm-yy', 'BG67:BH70' => '0%', 'BJ67:BK70' => '0%', 'BM67:BN70' => '0%', 'BI67:BI70' => '0.00', 'BL67:BL70' => '0.00', 'BO67:BO70' => '0.00', 'BP67:BP70' => '0.0', "AW#{J0}:BA#{z}" => '0.00' }.each { |a, n| h << "set number format of range \"#{a}\" of s to #{q(n)}" }
%w[AG AK AO AS].each { |c| h << "set number format of range \"#{c}#{J0}:#{cn(ci(c) + 2)}#{z}\" of s to \"0%\"" << "set number format of range \"#{cn(ci(c) + 3)}#{J0}:#{cn(ci(c) + 3)}#{z}\" of s to \"0.00\"" }
h << "set color of font object of range \"AD#{J0}:BA#{z}\" of s to {0, 0, 0}" << "set color of font object of range \"AD#{e0}:AE#{e1}\" of s to {0, 0, 255}" << 'set color of font object of range "BP67:BP70" of s to {0, 0, 255}'
h << 'set name of font object of range "AC62" of s to "Arial"' << 'set font size of font object of range "AC62" of s to 9' << 'set name of font object of range "BC72" of s to "Arial"' << 'set font size of font object of range "BC72" of s to 9' << 'set wrap text of range "AC62" of s to false' << 'set wrap text of range "BC72" of s to false' << 'calculate'
osa(tell(h.join("\n")), 'jv_fmt')
["AG#{J0}:BA#{z}", 'BG67:BO70'].each do |a| # grey out #N/A
  osa(tell("set rg to range #{q(a)} of worksheet #{q(PS)} of wb\nselect worksheet #{q(PS)} of wb\nselect (range #{q(a.split(':')[0])} of worksheet #{q(PS)} of wb)\ntry\ndelete (every format condition of rg)\nend try\nset fc to make new format condition at rg with properties {format condition type:expression, formula1:#{q("=ISNA(#{a.split(':')[0]})")}}\nset color of font object of fc to {200, 200, 200}"), 'jv_na')
end
v = ->(c, a = J0, b = z) { "$#{c}$#{a}:$#{c}$#{b}" }
s28 = J0 + (Date.parse('2026-08-28') - fri0).to_i / 7
line = ->(a, ramp, pub, es) { [['Ramp', v.(ramp, a), CPAL[0]], ['OpenRouter', v.(pub, a), CPAL[1]], ['OpenRouter, December estimate', v.(es, a), CPAL[1]], ['1x = total spend unchanged', v.('BA', a), CPAL[4]]] }
[['JV_13w_recent', 'N4', 'U23', 'Jevons multiplier since Aug-26: latest 4 weeks vs. 13 weeks earlier (x)', s28, 'AJ', 'AW', 'AX', '0.0', 2, 0.8, false],
 ['JV_quarter', 'N23', 'U42', nil], ['JV_13w', 'U4', 'AB23', 'Jevons multiplier, 2026: latest 4 weeks vs. 13 weeks earlier (x, log scale)', J0, 'AJ', 'AW', 'AX', '0.0', 6, 0.5, true],
 ['JV_26w', 'U23', 'AB42', 'Jevons multiplier, 2026: latest 4 weeks vs. 26 weeks earlier (x, log scale)', J0, 'AR', 'AY', 'AZ', '0.0', 6, 0.5, true]].each do |n, tl, br, ti, a, rc, pc_, es, fmt, sp, min, log|
  if n == 'JV_quarter'
    mk_chart(PS, n, tl, br, 'Jevons multiplier by quarter (x; above 1 = total spend rose as price fell)', '$BC$68:$BC$70', [['Ramp', '$BI$68:$BI$70', CPAL[0]], ['OpenRouter, published data', '$BL$68:$BL$70', CPAL[1]], ['OpenRouter, incl. December estimate', '$BO$68:$BO$70', CPAL[6]]], type: 'column clustered', fmt: '0.0')
    next
  end
  mk_chart(PS, n, tl, br, ti, v.('AC', a), line.(a, rc, pc_, es), type: 'line chart', fmt: fmt, catfmt: 'd-mmm', spacing: sp)
  osa(tell("set ch to chart of chart object #{q(n)} of worksheet #{q(PS)} of wb\nset vx to (get axis ch axis type value axis which axis primary axis)\n#{log ? 'set scale type of vx to scale logarithmic' : ''}\nset minimum scale of vx to #{min}\ntry\nset crosses at of vx to #{min}\nend try\nset line style of border of series 3 of ch to dash\nset line style of border of series 4 of ch to dash\nset weight of border of series 4 of ch to border weight thin"), 'jv_ax')
end
osa(tell("set calculation to calculation automatic\ncalculate\nsave wb"), 'jv_save')
LOG << [PS, "AC62:BP#{z}", 'Refreshed the Jevons multiplier table and charts']
puts "Jevons: weeks to #{lastf}, estimates in rows #{e0}-#{e1}"
