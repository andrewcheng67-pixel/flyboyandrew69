# Parses the Similarweb "Traffic & engagement" Excel exports in inputs/similarweb/ into clean CSVs.
# No web access - the exports are downloaded by hand (Peter's Similarweb Pro login) each cycle.
#   clean/similarweb_monthly.csv : month, country, domain, visits, unique_visitors, avg_visit_sec, pages_per_visit, bounce_rate, page_views, source_file
#   clean/similarweb_daily.csv   : same columns, one row per day
# File naming convention (see REFRESH.md): sw_monthly_<ww|us>_<group>.xlsx, sw_daily_<ww|us>.xlsx, sw_consoles_monthly_ww.xlsx
require_relative 'common'
require_relative 'xlsx_reader'

DIR = File.join(TU::ROOT, 'inputs', 'similarweb')

def secs(hms)
  return nil if hms.nil? || hms == ''
  return (hms.to_f * 86_400).round if hms =~ /\A[\d.]+\z/ # stored as a day fraction
  h, m, s = hms.split(':').map(&:to_i)
  h * 3600 + m * 60 + s
end

METRICS = { 'Visits' => 'visits', 'Unique Visitors' => 'unique_visitors', 'Avg. Visit Duration' => 'avg_visit_sec',
            'Pages / Visit' => 'pages_per_visit', 'Bounce Rate' => 'bounce_rate', 'Total Page Views' => 'page_views' }.freeze
# Engaged visits = visits that viewed more than one page (Similarweb "Engaged visits only" toggle). They are derived
# exactly from the total-visits export: engaged = visits x (1 - bounce); bounced visits count 1 page and ~0 time.
# The OpenAI / Anthropic tabs of the model use engaged figures (verified to match the earlier exports to 3 decimals).
ENGAGED = %w[engaged_visits engaged_avg_visit_sec engaged_pages_per_visit engaged_page_views].freeze
COLS = %w[date country domain] + METRICS.values + ENGAGED + %w[source_file]

files = Dir[File.join(DIR, 'sw_*.xlsx')].sort
if files.empty?
  puts 'similarweb: no exports in inputs/similarweb - skipped'
  exit 0
end
out = { 'monthly' => [], 'daily' => [] }
files.each do |f|
  base = File.basename(f)
  gran = base.include?('_daily') ? 'daily' : 'monthly'
  sh = read_xlsx(f)
  det = (sh['Report Details'] || []).map { |r| [r[0].to_s.strip, r[1].to_s.strip] }.to_h
  country = det['Country:'].to_s
  country = base =~ /_us[_.]/ ? 'United States' : 'Worldwide' if country.empty?
  agg = sh['Aggregated_Data_for_Site'] or (warn "#{base}: no Aggregated_Data_for_Site sheet"; next)
  head = agg[0]
  domains = head.compact.map { |h| h[/\A(.+?) - /, 1] }.compact.uniq
  agg[1..-1].each do |r|
    next if r[0].nil?
    d = r[0] =~ /\A\d+(\.\d+)?\z/ ? (Date.new(1899, 12, 30) + r[0].to_f.floor) : Date.parse(r[0].to_s)
    d = Date.new(d.year, d.month, 1) if gran == 'monthly'
    domains.each do |dom|
      row = { 'date' => d.iso8601, 'country' => country, 'domain' => dom, 'source_file' => base }
      METRICS.each do |label, key|
        i = head.index("#{dom} - #{label}") or next
        v = r[i]
        row[key] = key == 'avg_visit_sec' ? secs(v) : (v.nil? || v == '' ? nil : v.to_f)
      end
if row['visits'] && row['bounce_rate']
  v = row['visits']; b = row['bounce_rate']; e = v * (1 - b)
  row['engaged_visits'] = e
  if e > 0
    row['engaged_avg_visit_sec'] = row['avg_visit_sec'] && (v * row['avg_visit_sec'] / e).round(1)
    row['engaged_page_views'] = row['page_views'] && row['page_views'] - v * b
    row['engaged_pages_per_visit'] = row['engaged_page_views'] && row['engaged_page_views'] / e
  end
end
out[gran] << row
    end
  end
  puts "  #{base}: #{country}, #{gran}, #{domains.join(', ')}"
end

out.each do |gran, rows|
  next if rows.empty?
  name = "similarweb_#{gran}"
  merged = TU.upsert_csv(name, rows, %w[date country domain])
  TU.write_csv(name, merged, COLS)
  TU.qa('similarweb', "#{gran} no duplicate date/country/domain", !TU.dupes?(merged, %w[date country domain]))
  dates = merged.map { |r| r['date'] }.sort
  neg = merged.count { |r| r['visits'].to_f.negative? || r['visits'].to_s == '' }
  TU.qa('similarweb', "#{gran} visits present and non-negative", neg.zero?, "#{merged.size} rows, #{dates.first}..#{dates.last}")
end

# Tie-out: worldwide visits >= US visits for every domain/month present in both
m = TU.read_csv('similarweb_monthly')
ww = m.select { |r| r['country'] == 'Worldwide' }.map { |r| [[r['date'], r['domain']], r['visits'].to_f] }.to_h
bad = m.select { |r| r['country'] == 'United States' && ww[[r['date'], r['domain']]] && r['visits'].to_f > ww[[r['date'], r['domain']]] * 1.001 }
TU.qa('similarweb', 'US visits <= worldwide visits', bad.empty?, bad.first(3).map { |r| "#{r['domain']} #{r['date']}" }.join(' '))
