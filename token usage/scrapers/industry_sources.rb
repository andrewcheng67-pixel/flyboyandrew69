# Parses licensed Gartner / IDC downloads in inputs/gartner and inputs/idc into clean CSVs (no web access).
# Files are pulled by hand / Claude in Chrome on new editions (quarterly-annual) - see REFRESH.md "Gartner / IDC".
#   clean/gartner_ai_spending.csv : edition, year, market, segment, customer_type, spending_usd_m
#   clean/idc_vendor_share.csv    : doc, market, vendor, rev_prev_usd_m, rev_usd_m, share_pct, growth_pct, year
#   clean/idc_forecast.csv        : doc, market, series, year, revenue_usd_m
# Licensed data: internal use only; quoting in a published note needs Gartner/IDC citation approval.
require_relative 'common'
require_relative 'xlsx_reader'

IN = File.join(TU::ROOT, 'inputs')
num = ->(s) { s.nil? || s.to_s.strip =~ /\A(–|-|NA|n\/a)?\z/i ? nil : s.to_s.delete(',').to_f }

# ---------- Gartner: forecast CSVs inside each unzipped attachment folder ----------
g = []
Dir[File.join(IN, 'gartner', '*', '*.csv')].sort.each do |f|
  edition = File.basename(f)[/(\dQ\d\d)/, 1]
  next unless File.basename(f) =~ /AI_Spending/i # other Gartner CSV layouts get their own parser when added
  CSV.read(f, headers: true, encoding: 'bom|utf-8').each do |r|
    g << { 'edition' => edition, 'year' => r['Year'], 'market' => r['Market'], 'segment' => r['Segment'],
           'customer_type' => r['Customer Type'], 'spending_usd_m' => num.(r['Spending ($M)']) }
  end
end
unless g.empty?
  TU.write_csv('gartner_ai_spending', g)
  tot = g.select { |r| r['year'] == '2026' && r['edition'] == g.map { |x| x['edition'] }.max }.sum { |r| r['spending_usd_m'].to_f }
  # Ties to Table 1 of the document (Grand Total 2026 = $2,746B in 3Q26)
  TU.qa('industry', 'Gartner AI spending rows parsed', g.size > 100, "#{g.size} rows, 2026 total $#{(tot / 1000).round}B")
end

# ---------- IDC: "data.xlsx" companions of market share / forecast decks ----------
share = []
fc = []
Dir[File.join(IN, 'idc', '*_data.xlsx')].sort.each do |f|
  rows = read_xlsx(f)['DATA'] || next
  doc = rows.flatten.compact.find { |c| c.to_s =~ /IDC #/ }.to_s[/US\d+/]
  title = rows.map { |x| x.compact.first }.compact.first.to_s
  market = title.sub(/\A(Worldwide|Market Share: Worldwide)\s+/, '').sub(/\s+(Market Shares|Forecast).*/, '')
  rows.each_with_index do |r, i|
    c = r.compact.map(&:to_s)
    # vendor table: header row "Vendor | 2024 | 2025 | ... Share ... | ... Growth ..."
    if c.first == 'Vendor' || c[0] =~ /\AVendor\z/
      y0, y1 = c[1].to_i, c[2].to_i
      rows[(i + 1)..-1].each do |v|
        vc = v.compact.map(&:to_s)
        break if vc.empty? || vc.first =~ /\ASource/
        vc.shift if vc.first =~ /\A\d+\z/ && vc.size >= 6 # rank column
        share << { 'doc' => doc, 'market' => market, 'vendor' => vc[0].strip, 'year' => y1, 'rev_prev_usd_m' => num.(vc[1]), 'rev_usd_m' => num.(vc[2]),
                   'share_pct' => num.(vc[3]), 'growth_pct' => num.(vc[4]) }
        break if vc[0] =~ /\ATotal/
      end
    end
    # forecast table: header row of years followed by series rows (IDC forecast decks)
    if c.size >= 6 && c.first(6).all? { |x| x =~ /\A20\d\d\z/ } && title =~ /Forecast/i && fc.none? { |x| x['doc'] == doc }
      years = c.select { |x| x =~ /\A20\d\d\z/ }.map(&:to_i)
      rows[(i + 1)..-1].each do |v|
        vc = v.compact.map(&:to_s)
        break if vc.empty? || vc.first =~ /\A(Source|Growth)/
        years.each_with_index { |y, k| fc << { 'doc' => doc, 'market' => market, 'series' => vc[0], 'year' => y, 'revenue_usd_m' => num.(vc[k + 1]) } }
      end
    end
  end
end
unless share.empty?
  TU.write_csv('idc_vendor_share', share)
  share.group_by { |r| r['market'] }.each do |m, rs|
    t = rs.find { |r| r['vendor'] =~ /\ATotal/ }
    sum = rs.reject { |r| r['vendor'] =~ /\ATotal/ }.sum { |r| r['rev_usd_m'].to_f }
    TU.qa('industry', "IDC #{m}: vendors + rest = total", t && (sum / t['rev_usd_m'].to_f - 1).abs < 0.002, "sum #{sum.round} vs total #{t && t['rev_usd_m'].round}")
  end
end

# ---------- Gartner: Market Databook, Infrastructure Software forecast, vendor market shares ----------
# Aggregated to Worldwide (sum of regions) and North America; $M.
gcsv = ->(pat) { Dir[File.join(IN, 'gartner', '*', pat)].max_by { |p| File.basename(p)[/(\dQ\d\d|20\d\d)/, 1].to_s } }
if (p = gcsv.('*Market Databook*.csv'))
  ed = File.basename(p)[/(\dQ\d\d)/, 1]
  agg = Hash.new { |h, k| h[k] = [0.0, 0.0] }
  CSV.foreach(p, headers: true, encoding: 'bom|utf-8') do |r|
    k = [r['Year'], r['Segment'], r['Subsegment'], r['CustomerType']]
    v = num.(r['End User Spending ($M)']).to_f
    agg[k][0] += v
    agg[k][1] += v if r['Region'] == 'North America'
  end
  rows = agg.map { |(y, sg, ss, ct), (w, na)| { 'edition' => ed, 'year' => y, 'segment' => sg, 'subsegment' => ss, 'customer_type' => ct, 'ww_usd_m' => w.round(1), 'na_usd_m' => na.round(1) } }
  TU.write_csv('gartner_it_spending', rows.sort_by { |r| [r['year'], r['segment'], r['subsegment'], r['customer_type']] })
  t26 = rows.select { |r| r['year'] == '2026' }.sum { |r| r['ww_usd_m'] }
  TU.qa('industry', 'Gartner Market Databook parsed', rows.size > 50, "#{ed}: 2026 worldwide IT spending $#{(t26 / 1e6).round(2)}T")
end
if (p = gcsv.('*Infrastructure*Forecast*.csv'))
  ed = File.basename(p)[/(\dQ\d\d)/, 1]
  agg = Hash.new { |h, k| h[k] = [0.0, 0.0] }
  CSV.foreach(p, headers: true, encoding: 'bom|utf-8') do |r|
    k = [r['Year'].to_s[/\d{4}/], r['Market'], r['Subsegment']]
    v = num.(r['End-User Spending ($M)']).to_f
    agg[k][0] += v
    agg[k][1] += v if r['Region'] == 'North America'
  end
  rows = agg.map { |(y, m, ss), (w, na)| { 'edition' => ed, 'year' => y, 'market' => m, 'subsegment' => ss, 'ww_usd_m' => w.round(1), 'na_usd_m' => na.round(1) } }
  TU.write_csv('gartner_infra_software', rows.sort_by { |r| [r['year'], r['market'], r['subsegment']] })
  TU.qa('industry', 'Gartner infrastructure software forecast parsed', rows.size > 50, "#{ed}: #{rows.map { |r| r['market'] }.uniq.size} markets")
end
vs = []
{ 'ITOM' => ['*Market_Share_ITOM*.csv', 'Category'], 'Security Software' => ['*Security_Software_MarketShare*.csv', 'SubSegment'] }.each do |mkt, (pat, catcol)|
  p = gcsv.(pat) or next
  agg = Hash.new(0.0)
  CSV.foreach(p, headers: true, encoding: 'bom|utf-8') { |r| agg[[r['Year'], r['Vendor'], r[catcol]]] += num.(r['Vendor Revenue ($M)']).to_f }
  agg.each { |(y, v, c), x| vs << { 'source' => File.basename(p), 'market' => mkt, 'year' => y, 'vendor' => v, 'category' => c, 'ww_usd_m' => x.round(2) } }
end
unless vs.empty?
  TU.write_csv('gartner_vendor_share', vs.sort_by { |r| [r['market'], r['year'], r['vendor'], r['category']] })
  vs.group_by { |r| r['market'] }.each { |m, rs| TU.qa('industry', "Gartner #{m} vendor revenue parsed", rs.size > 100, "2025 total $#{(rs.select { |r| r['year'] == '2025' }.sum { |r| r['ww_usd_m'] } / 1000).round(1)}B") }
end

TU.write_csv('idc_forecast', fc) unless fc.empty?
puts "gartner rows #{g.size}; idc share rows #{share.size}; idc forecast rows #{fc.size}"
