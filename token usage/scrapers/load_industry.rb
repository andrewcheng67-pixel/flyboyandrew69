# Loads Gartner / IDC reference data (clean/gartner_ai_spending.csv, idc_vendor_share.csv, idc_forecast.csv from
# scrapers/industry_sources.rb) into the Data_Gartner_IDC tab of Token-Tracker_Dec-2026.xlsx.
# Run after new editions are downloaded: ruby scrapers/industry_sources.rb && ruby scrapers/load_industry.rb
# (not part of the daily refresh - these sources change quarterly/annually).
require_relative 'build_workbook'

osa(<<~AS, 'open')
  tell application "Microsoft Excel"
    set display alerts to false
    try
      set wb to workbook "#{WB}"
    on error
      open (POSIX file "#{OUT_XLSX}")
    end try
    set calculation to calculation manual
  end tell
AS

name = 'Data_Gartner_IDC'
g = TU.read_csv('gartner_ai_spending')
ed = g.map { |r| r['edition'] }.max
g = g.select { |r| r['edition'] == ed }
years = g.map { |r| r['year'].to_i }.uniq.sort
bn = ->(rs, y) { (rs.select { |r| r['year'].to_i == y }.sum { |r| r['spending_usd_m'].to_f } / 1000).round(1) }
markets = g.group_by { |r| r['market'] }.sort_by { |_, rs| -bn.(rs, years.last) }
m1 = markets.map { |m, rs| [m] + years.map { |y| bn.(rs, y) } } + [['Grand Total'] + years.map { |y| bn.(g, y) }]
add_data_tab(name, ['AI spending by market ($B)'] + years, m1,
             "Licensed reference data - INTERNAL USE ONLY; quoting in a published note needs Gartner/IDC citation approval. Block 1-2: Gartner 'Forecast: AI Spending, Worldwide, 2025-2030, #{ed}' (doc G00862061, Oct-2026), $B, business + consumer. Blocks 3-5: IDC (see each block). Source files in inputs/gartner and inputs/idc.")
r = 3 + m1.size + 3
segs = ['Foundation GenAI models', 'DSLMs and Specialized GenAI Models', 'Consumer Chatbots/Assistants', 'Consumer Agentic AI',
        'Cross-Functional Chatbots/Assistants', 'Cross-Functional Agentic AI', 'Embedded Agentic AI', 'AI Observability and Governance', 'AI-Optimized IaaS']
m2 = segs.map { |s| rs = g.select { |x| x['segment'] == s }; [s] + years.map { |y| bn.(rs, y) } }
write_block(name, r, 'A', [["Gartner #{ed} - selected AI segments ($B). Foundation GenAI models = spend on frontier/foundation model APIs and subscriptions (cross-check for lab revenue)."]])
write_block(name, r + 1, 'A', [['Segment ($B)'] + years] + m2)
r += m2.size + 4

s = TU.read_csv('idc_vendor_share')
s.group_by { |x| [x['doc'], x['market']] }.each do |(doc, mkt), rs|
  yr = rs.first['year'].to_i
  write_block(name, r, 'A', [["IDC Worldwide #{mkt} market shares, #{yr} (doc #{doc}; IDC Semiannual Software Tracker). Revenue $M."]])
  body = rs.map { |x| [x['vendor'], x['rev_prev_usd_m'] && x['rev_prev_usd_m'].to_f.round(1), x['rev_usd_m'].to_f.round(1), x['share_pct'] && x['share_pct'].to_f.round(1), x['growth_pct'] && x['growth_pct'].to_f.round(1)] }
  write_block(name, r + 1, 'A', [['Vendor', "#{yr - 1} revenue ($M)", "#{yr} revenue ($M)", "#{yr} share (%)", 'Growth (%)']] + body)
  r += body.size + 4
end

f = TU.read_csv('idc_forecast')
f.group_by { |x| [x['doc'], x['market']] }.each do |(doc, mkt), rs|
  yrs = rs.map { |x| x['year'].to_i }.uniq.sort
  series = rs.map { |x| x['series'] }.uniq
  write_block(name, r, 'A', [["IDC Worldwide #{mkt} forecast (doc #{doc}), revenue $M by deployment"]])
  body = series.map { |sr| [sr] + yrs.map { |y| (x = rs.find { |z| z['series'] == sr && z['year'].to_i == y }) && x['revenue_usd_m'].to_f.round(1) } }
  write_block(name, r + 1, 'A', [['Series'] + yrs] + body)
  r += body.size + 4
end

# ---------- Gartner Market Databook (IT spending) ----------
it = TU.read_csv('gartner_it_spending')
unless it.empty?
  ed2 = it.first['edition']
  yrs = it.map { |x| x['year'].to_i }.uniq.sort
  sumb = ->(rs, y) { (rs.select { |x| x['year'].to_i == y }.sum { |x| x['ww_usd_m'].to_f } / 1000).round(1) }
  segs2 = it.group_by { |x| x['segment'] }.sort_by { |_, rs| -sumb.(rs, yrs.last) }
  body = segs2.map { |sg, rs| [sg] + yrs.map { |y| sumb.(rs, y) } } + [['Total IT spending'] + yrs.map { |y| sumb.(it, y) }]
  body += it.select { |x| x['segment'] == 'Software' }.group_by { |x| x['subsegment'] }.map { |ss, rs| ["  Software: #{ss}"] + yrs.map { |y| sumb.(rs, y) } }
  write_block(name, r, 'A', [["Gartner Market Databook #{ed2} (doc G00862058, Sep-2026) - IT spending, worldwide, $B (ties to the document's Table 1: 2026 = $6,391B)"]])
  write_block(name, r + 1, 'A', [['Segment ($B)'] + yrs] + body)
  r += body.size + 4
end
# ---------- Gartner Enterprise Infrastructure Software forecast ----------
inf = TU.read_csv('gartner_infra_software')
unless inf.empty?
  yrs = inf.map { |x| x['year'].to_i }.uniq.sort
  sumb = ->(rs, y) { (rs.select { |x| x['year'].to_i == y }.sum { |x| x['ww_usd_m'].to_f } / 1000).round(1) }
  mk = inf.group_by { |x| x['market'] }.sort_by { |_, rs| -sumb.(rs, yrs.last) }
  body = mk.map { |m, rs| [m] + yrs.map { |y| sumb.(rs, y) } } + [['Total infrastructure software'] + yrs.map { |y| sumb.(inf, y) }]
  body += inf.select { |x| x['market'] == 'IT Operations' }.group_by { |x| x['subsegment'] }.map { |ss, rs| ["  IT Operations: #{ss}"] + yrs.map { |y| sumb.(rs, y) } }
  write_block(name, r, 'A', [["Gartner Forecast: Enterprise Infrastructure Software, Worldwide, #{inf.first['edition']} (doc G00862056, Sep-2026) - end-user spending, $B"]])
  write_block(name, r + 1, 'A', [['Market ($B)'] + yrs] + body)
  r += body.size + 4
end
# ---------- Gartner vendor market shares (ITOM, Security) ----------
vsh = TU.read_csv('gartner_vendor_share')
covered = ['Datadog', 'Dynatrace', 'New Relic', 'ServiceNow', 'Atlassian', 'GitLab', 'Palo Alto Networks', 'Fortinet', 'Zscaler', 'CrowdStrike', 'SentinelOne', 'Okta', 'Cloudflare']
share_block = lambda do |title, rs|
  t = ->(y) { rs.select { |x| x['year'] == y }.sum { |x| x['ww_usd_m'].to_f } }
  vv = rs.group_by { |x| x['vendor'] }.map { |v, xs| [v, xs.select { |x| x['year'] == '2024' }.sum { |x| x['ww_usd_m'].to_f }, xs.select { |x| x['year'] == '2025' }.sum { |x| x['ww_usd_m'].to_f }] }.sort_by { |_, _, b| -b }
  top = vv.reject { |v, _, _| v =~ /\AOther/ }.first(15)
  extra = vv.select { |v, _, _| covered.include?(v) } - top
  row = ->((v, a, b)) { [v, a.round(1), b.round(1), (b / t.('2025') * 100).round(1), a > 0 ? ((b / a - 1) * 100).round(1) : nil] }
  body = top.map(&row) + extra.map { |x| y = row.(x); y[0] = "#{y[0]} (covered)"; y } + [['Total', t.('2024').round(1), t.('2025').round(1), 100.0, ((t.('2025') / t.('2024') - 1) * 100).round(1)]]
  write_block(name, r, 'A', [[title]])
  write_block(name, r + 1, 'A', [['Vendor', '2024 revenue ($M)', '2025 revenue ($M)', '2025 share (%)', 'Growth (%)']] + body)
  r += body.size + 4
end
unless vsh.empty?
  itom = vsh.select { |x| x['market'] == 'ITOM' }
  share_block.("Gartner Market Share: IT Operations Management Software, Worldwide, 2025 (doc G00851902, May-2026) - all ITOM categories, top 15 vendors + covered names", itom)
  share_block.("Gartner ITOM - 'Observability Platforms' category only (Gartner splits vendors such as Datadog across Infrastructure Monitoring, DEM and other categories)", itom.select { |x| x['category'] == 'Observability Platforms' })
  share_block.("Gartner Market Share: Security Software, Worldwide, 2025 (doc G00846509, May-2026, revised Jul-2026) - top 15 vendors + covered names (Cloudflare is not tracked in this market)", vsh.select { |x| x['market'] == 'Security Software' })
end

osa(tell(<<~AS), 'gi_fmt')
  set ws to worksheet "#{name}" of wb
  set number format of range "B4:H#{r}" of ws to "#,##0.0"
  set column width of range "A:A" of ws to 46
  set column width of range "B:H" of ws to 14
AS
cl = sheet_info('Change Log', 'A', 24, 600)
write_block('Change Log', cl + 1, 'A', [["#{TU::TODAY.strftime('%m%d')}-GI", name, "A1:G#{r}", 'New data',
                                         "Gartner AI Spending (#{ed}), Market Databook IT spending, Enterprise Infrastructure Software forecast, ITOM and Security Software vendor shares 2025; IDC 2025 market shares (#{s.map { |x| x['market'] }.uniq.join(', ')}); IDC forecasts (#{f.map { |x| x['market'] }.uniq.join(', ')}). Licensed - internal use.", '']])
osa(tell("set calculation to calculation automatic\ncalculate full\nsave wb"), 'save')
puts "#{name} written (#{r} rows)"
