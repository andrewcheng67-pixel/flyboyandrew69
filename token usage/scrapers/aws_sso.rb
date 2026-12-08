# AWS SSO web metric (Datadog "traditional customer" signal, Peter's DDOG notes 19-Oct and 4-Nov-2026, Exhibits 1-3).
# Method (reverse-engineered 7-Dec-2026 against the published charts; week-to-week moves correlate 0.97-0.99):
#   - Similarweb daily visits to awsapps.com (AWS IAM Identity Center / SSO login portals), worldwide, desktop + mobile web
#   - Sunday-Saturday weeks; week 1 = the week containing the first day of the quarter; up to 15 weeks (the notes run
#     2 weeks into the next quarter)
#   - each week's average daily visits as % change vs. the previous quarter's average daily visits
#   - only complete weeks (7 days of data)
# The notes' Q3 chart also drops the week of 16-Aug-2026 to align holidays across years ("adj."); we keep every week.
# Input: clean/similarweb_daily.csv (from similarweb.rb; files sw_aws_daily_ww.xlsx + sw_aws_daily_recent_ww.xlsx)
# Output: clean/aws_sso_weekly.csv : year, quarter, week_no, week_start, avg_daily_visits, baseline_avg, pct_vs_prior_q
require_relative 'common'

DOMAIN = 'awsapps.com'
v = TU.read_csv('similarweb_daily').select { |r| r['domain'] == DOMAIN && r['country'] == 'Worldwide' }
                                    .map { |r| [Date.parse(r['date']), r['visits'].to_f] }.to_h
if v.empty?
  puts 'aws_sso: no awsapps.com daily data - skipped'
  exit 0
end
first, last = v.keys.min, v.keys.max
rows = []
qs = Date.new(first.year, ((first.month - 1) / 3) * 3 + 1, 1) >> 3 # first quarter whose prior quarter is (at least partly) in the data
while qs <= last
  ps = qs << 3
  base_days = (ps...qs).select { |d| v[d] }
  base = base_days.map { |d| v[d] }
  full = base.size >= ((qs - ps).to_i - 2)
  # Partial baseline (Q1-25: Similarweb on our plan starts 1-Nov-2024, so Q4-24 has Nov-Dec only). Scale the
  # partial average to a full-quarter equivalent using the same quarter a year later:
  # full-quarter avg / avg over the same calendar days.
  if !full && base.size >= 55
    ny = base_days.map { |d| d >> 12 }
    ny_full = ((ps >> 12)...(qs >> 12)).map { |d| v[d] }.compact
    ny_part = ny.map { |d| v[d] }.compact
    scale = ny_full.size >= 88 && ny_part.size == ny.size ? (ny_full.sum / ny_full.size) / (ny_part.sum / ny_part.size) : nil
  end
  if full || scale
    avg = base.sum / base.size * (full ? 1 : scale)
    w = qs - qs.wday # Sunday on/before quarter start
    15.times do |i|
      days = (w..w + 6).map { |d| v[d] }
      break if days.any?(&:nil?)
      a = days.sum / 7
      rows << { 'year' => qs.year, 'quarter' => (qs.month - 1) / 3 + 1, 'week_no' => i + 1, 'week_start' => w.iso8601,
                'avg_daily_visits' => a.round, 'baseline_avg' => avg.round, 'pct_vs_prior_q' => ((a / avg - 1) * 100).round(2),
                'baseline_days' => base.size, 'baseline_note' => full ? '' : "estimated: #{base.size}-day prior-quarter baseline scaled by the next year's full/partial ratio (#{scale.round(3)})" }
      w += 7
    end
  end
  qs >>= 3
end
TU.write_csv('aws_sso_weekly', rows)
TU.qa('aws_sso', 'weekly AWS SSO metric built', !rows.empty?, "#{rows.size} weeks, latest week starting #{rows.map { |r| r['week_start'] }.max}")
# Check against the 4-Nov note: Q3-2026 published points (read off Exhibit 2, +/-1pt), first 6 weeks
pub = [-5.5, -1.5, 2, 5, 7.5, 4]
ours = rows.select { |r| r['year'] == 2026 && r['quarter'] == 3 }.first(6).map { |r| r['pct_vs_prior_q'] }
if ours.size == 6
  gap = ours.zip(pub).map { |a, b| (a - b).abs }.max
  TU.qa('aws_sso', 'matches DDOG note Exhibit 2 (Q3-26, first 6 weeks, within 2pt)', gap <= 2, "max gap #{gap.round(1)}pt")
end
puts "aws_sso: #{rows.size} weekly points"
