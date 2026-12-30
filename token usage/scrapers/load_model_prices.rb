# List price per model over time, on the "Model Replacement" tab (Peter, 30-Dec-2026: "can we also get a chart of the token pricing per model over time?").
# Prices: inputs/model_list_prices.csv, one row per launch or price change; add a row when a price changes. The check below fails when OpenRouter's catalog disagrees.
# Runs in --build after load_model_replacement.rb (which clears A70:DZ400). Price changes at CP, weekly prices at DA, three charts at S5. Closed-weight models only: open-weight prices differ by host.
require_relative 'build_workbook'
require_relative 'chart_tools'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nset calculation to calculation manual\nend tell), 'open_mp')
MP = 'Model Replacement'; HP = 71; P1 = HP + 1; W1 = 76 # weekly rows line up with the tab's own week column
ev = CSV.read(File.join(TU::ROOT, 'inputs', 'model_list_prices.csv'), headers: true).map(&:to_h)
weeks = CSV.read(File.join(TU::ROOT, 'clean', 'or_weekly_drivers.csv'), headers: true).map { |r| r['week_start'] }.select { |w| w >= '2026-01-05' }
last = W1 + weeks.size - 1; pl = P1 + ev.size - 1

# today's price vs. the catalog archived by the scrape
cat = Dir[File.join(TU::ROOT, 'raw', '2*', 'openrouter', 'catalog_models.json')].max
if cat
  j = JSON.parse(File.read(cat)); j = j['data'] || j
  now = j.each_with_object({}) { |m, h| e = m['endpoint'] or next; h[m['slug']] = %w[prompt completion].map { |k| (e['pricing'][k].to_f * 1e6).round(4) } if e['variant'] == 'standard' }
  slugs = ev.group_by { |r| r['openrouter_slug'] }
  off = slugs.map { |s, r| x = r.max_by { |z| z['effective_date'] }; [s, now[s], [x['input'].to_f, x['output'].to_f]] }.select { |_, a, b| a && a != b }
  TU.qa('model-prices', 'latest list price in inputs/model_list_prices.csv = OpenRouter catalog', off.empty?, off.empty? ? "#{slugs.keys.count { |s| now[s] }} of #{slugs.size} models checked" : off.map { |s, a, b| "#{s} catalog #{a.join('/')} vs file #{b.join('/')}" }.join('; '))
end

osa(tell("clear contents (range \"CP70:EJ400\" of worksheet #{q(MP)} of wb)"), 'mp_clear')
write_block(MP, HP - 1, 'CP', [['List price changes ($ per million tokens). Typed from the labs\' pricing pages and changelogs; "press" where the lab gives no figure']])
write_block(MP, HP, 'CP', [['Lab', 'Model', 'Effective from', 'Input', 'Cached input', 'Output', 'Event', 'Source']] + ev.map { |r| [r['lab'], r['model'], serial(r['effective_date']), r['input'].to_f, r['cached_input'].to_f, r['output'].to_f, r['event'], r['source']] })
hist = ->(m) { weeks.map { |w| e = (Date.parse(w) + 6).to_s; x = ev.select { |r| r['model'] == m && r['effective_date'] <= e }.max_by { |r| r['effective_date'] }; x && x['input'].to_f } }
f = ["set s to worksheet #{q(MP)} of wb", "set number format of range \"CR#{P1}:CR#{pl}\" of s to \"d-mmm-yy\"", "set number format of range \"CS#{P1}:CU#{pl}\" of s to \"$0.00#\"",
     'set column width of range "CP:CP" of s to 10', 'set column width of range "CQ:CQ" of s to 22', 'set column width of range "CR:CU" of s to 9', 'set column width of range "CV:CW" of s to 34', 'set column width of range "DA:EJ" of s to 11']
c = 105; charts = [] # DA
ev.group_by { |r| r['lab'] }.each do |lab, rows|
  ms = rows.map { |r| r['model'] }.uniq
  write_block(MP, HP - 1, cn(c), [["#{lab}: input list price, $ per million tokens"]])
  write_block(MP, HP, cn(c), [ms])
  a = cn(c); z = cn(c + ms.size - 1)
  # price in force at the end of the week; #N/A until launch, so the line starts at launch
  f << "set formula of range \"#{a}#{W1}:#{z}#{last}\" of s to #{q("=IFERROR(LOOKUP(2,1/(($CQ$#{P1}:$CQ$#{pl}=#{a}$#{HP})*($CR$#{P1}:$CR$#{pl}<=$A#{W1}+6)),$CS$#{P1}:$CS$#{pl}),NA())")}"
  f << "set number format of range \"#{a}#{W1}:#{z}#{last}\" of s to \"$0.00\""
  charts << [lab, ms, c]; c += ms.size + 1
end
raise "price tables run past EJ (#{cn(c - 2)})" if c - 2 > 140
f.each_slice(30).with_index { |x, i| osa(tell((i.zero? ? [] : ["set s to worksheet #{q(MP)} of wb"]).concat(x).join("\n")), "mp_f#{i}") }
style_table(MP, 'CP', 'CW', HP, pl)
charts.each { |_, ms, k| style_table(MP, cn(k), cn(k + ms.size - 1), HP, last) }
write_block(MP, 4, 'S', [['List price of input tokens by model ($ per million, standard rate). Models that share a price share a line. Source: company data, OpenRouter, Bernstein analysis. Table: CP70']])
osa(tell("set s to worksheet #{q(MP)} of wb\nset name of font object of range \"S4\" of s to \"Arial\"\nset font size of font object of range \"S4\" of s to 9\ncalculate"), 'mp_note')
PPAL = [[31, 73, 125], [30, 155, 215], [28, 216, 192], [14, 108, 96], [140, 140, 140], [67, 55, 125], [230, 126, 34], [165, 215, 239]].freeze
charts.each_with_index do |(lab, ms, k), i|
  y = 5 + 22 * i; ser = []
  # models with one unchanged, equal price share a colour and a legend entry; a model whose price changed keeps its own
  ms.group_by { |m| h = hist.(m).compact.uniq; h.size == 1 ? h[0] : m }.values.each_with_index { |g, pi| g.each_with_index { |m, n| j = cn(k + ms.index(m)); ser << [n.zero? ? g.join(', ').gsub(/, (Claude |GPT-|Gemini )/, ', ') : m, "$#{j}$#{W1}:$#{j}$#{last}", PPAL[pi % PPAL.size], n] } }
  ser = ser.each_with_index.sort_by { |x, n| [x[3].zero? ? 0 : 1, n] }.map(&:first); named = ser.count { |x| x[3].zero? }
  name = "MP_#{lab}"
  mk_chart(MP, name, "S#{y}", "AB#{y + 21}", "#{lab}: list price per million input tokens, by model", "$A$#{W1}:$A$#{last}", ser.map { |x| x[0, 3] }, type: 'line chart', fmt: '$0.00', catfmt: 'd-mmm', spacing: 4)
  osa(tell("set ch to chart of chart object #{q(name)} of worksheet #{q(MP)} of wb\nset vx to (get axis ch axis type value axis which axis primary axis)\nset minimum scale of vx to 0\n" + (ser.size > named ? "repeat with i from #{ser.size} to #{named + 1} by -1\ndelete legend entry i of legend object of ch\nend repeat" : '')), "mp_leg#{i}")
end
osa(tell("set calculation to calculation automatic\ncalculate\nsave wb"), 'mp_save')
LOG << [MP, "CP#{HP}:#{cn(c - 2)}#{last}", 'List price per model over time']
puts "Model prices: #{ev.map { |r| r['model'] }.uniq.size} models, #{ev.size} price rows, weeks to #{weeks.last}, last column #{cn(c - 2)}"
