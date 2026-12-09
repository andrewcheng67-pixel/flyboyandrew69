# Users x usage-per-user split of token growth (added 9-Dec-2026). Runs with the daily refresh; uses only clean/ data.
# Question: is token growth coming from more people using AI, or from each user consuming more tokens?
#   tokens = reach x tokens per reached user, so growth(tokens) = growth(reach) x growth(intensity).
# Two lenses:
#  1. OpenRouter (monthly, dense): each lab's OpenRouter tokens per day vs. (a) consumer reach = app monthly users
#     (Sensor Tower) + web monthly unique visitors (Similarweb) for its assistant, and (b) business reach = share of
#     US businesses paying the vendor (Ramp). OpenRouter tokens are API/developer traffic, not the consumer apps,
#     so reach here is a proxy for how widely the lab is used, not the exact people generating these tokens.
#  2. Company-wide (sparse, like-for-like): tokens per day the companies themselves announced (tokensperday.com
#     collection) vs. the same consumer reach. Google's figure covers all Google surfaces (Search AI Overviews etc.).
# App and web audiences overlap (one person can use both), so reach is overstated in level; growth rates are what count.
# Monthly OpenRouter tokens = average tokens/day over the weeks starting in that month (weekly data is never split into days).
# Outputs: clean/users_intensity_monthly.csv, clean/users_intensity_company.csv, clean/users_intensity_split.csv
require_relative 'common'

SRC = 'users_intensity'
LABS = { 'OpenAI' => { or: 'openai', app: 'ChatGPT', web: 'chatgpt.com', ramp: 'OpenAI', co: 'OpenAI' },
         'Anthropic' => { or: 'anthropic', app: 'Claude', web: 'claude.ai', ramp: 'Anthropic', co: 'Anthropic (est.)' },
         'Google' => { or: 'google', app: 'Gemini', web: 'gemini.google.com', ramp: nil, co: 'Google' } }.freeze

lw = TU.read_csv('lab_weekly_spliced')
st = TU.read_csv('st_monthly')
sw = TU.read_csv('similarweb_monthly').select { |r| r['country'] == 'Worldwide' }
rp = TU.read_csv('ramp_adoption_vendor')
tpd = TU.read_csv('tokensperday_series').select { |r| r['group'] == 'company' }
if lw.empty? || st.empty? || sw.empty?
  puts 'users_intensity: inputs missing - skipped'
  exit 0
end

per_day = Hash.new { |h, k| h[k] = [] }
lw.each { |r| per_day[[r['author'], r['week_start'][0, 7]]] << r['tokens'].to_f / 7 }
app = st.map { |r| [[r['app'], r['month']], r['mau'].to_f] }.to_h
web = sw.map { |r| [[r['domain'], r['date'][0, 7]], r['unique_visitors'].to_f] }.to_h
ramp = rp.map { |r| [[r['vendor'], r['date_month'][0, 7]], r['adoption_rate_pct'].to_f] }.to_h
months = per_day.keys.map(&:last).uniq.sort

rows = []
LABS.each do |lab, c|
  months.each do |m|
    v = per_day[[c[:or], m]]
    next if v.empty?
    tok = v.sum / v.size
    a = app[[c[:app], m]]; w = web[[c[:web], m]]
    reach = a && w ? a + w : nil
    rb = c[:ramp] && ramp[[c[:ramp], m]]
    rows << { 'month' => m, 'lab' => lab, 'or_tokens_per_day' => tok.round, 'app_mau' => a&.round, 'web_unique_visitors' => w&.round,
              'consumer_reach' => reach&.round, 'or_tokens_per_reached_user_day' => reach ? (tok / reach).round(1) : nil,
              'ramp_business_adoption_pct' => rb&.round(2), 'or_tokens_per_day_per_ramp_pt' => rb && rb > 0 ? (tok / rb).round : nil }
  end
end
TU.qa(SRC, 'monthly rows', rows.any? { |r| r['consumer_reach'] }, "#{rows.size} rows, #{months.first}..#{months.last}")
TU.write_csv('users_intensity_monthly', rows)

# Company-announced tokens/day vs consumer reach in the same month
co = tpd.map do |r|
  lab, c = LABS.find { |_, x| x[:co] == r['series'] }
  next unless lab
  m = r['date'][0, 7]; a = app[[c[:app], m]]; w = web[[c[:web], m]]
  next unless a && w
  t = r['tokens_per_day_trillions'].to_f * 1e12
  { 'date' => r['date'], 'lab' => lab, 'company_tokens_per_day' => t.round, 'consumer_reach' => (a + w).round,
    'tokens_per_reached_user_day' => (t / (a + w)).round, 'is_estimate' => r['series_is_estimate'] }
end
co.compact!
TU.write_csv('users_intensity_company', co)

# Split for standard windows: growth multiple of tokens = reach multiple x intensity multiple
split = []
idx = rows.group_by { |r| [r['lab'], r['month']] }.transform_values(&:first)
last = rows.select { |r| r['consumer_reach'] }.map { |r| r['month'] }.max
{ '12m' => 12, '6m' => 6 }.each do |label, n|
  first = (Date.parse(last + '-01') << n).strftime('%Y-%m')
  LABS.each_key do |lab|
    a = idx[[lab, first]]; b = idx[[lab, last]]
    next unless a && b && a['consumer_reach'] && b['consumer_reach']
    tx = b['or_tokens_per_day'].to_f / a['or_tokens_per_day']
    rx = b['consumer_reach'].to_f / a['consumer_reach']
    ix = tx / rx
    # business lens uses the latest month Ramp has (it lags ~1 month)
    rm = rows.select { |r| r['lab'] == lab && r['ramp_business_adoption_pct'] }.map { |r| r['month'] }.max
    bx = nil
    if rm
      rf = (Date.parse(rm + '-01') << n).strftime('%Y-%m')
      ra = idx[[lab, rf]]; rb = idx[[lab, rm]]
      bx = rb['ramp_business_adoption_pct'].to_f / ra['ramp_business_adoption_pct'] if ra && rb && ra['ramp_business_adoption_pct'].to_f > 0
    end
    ot = per_day[['TOTAL', last]]; of = per_day[['TOTAL', first]]
    otx = ot.empty? || of.empty? ? nil : (ot.sum / ot.size) / (of.sum / of.size)
    split << { 'lens' => 'OpenRouter', 'window' => label, 'from' => first, 'to' => last, 'lab' => lab, 'tokens_x' => tx.round(2), 'consumer_reach_x' => rx.round(2),
               'tokens_per_user_x' => ix.round(2), 'share_of_growth_from_reach_pct' => tx > 1 ? (Math.log(rx) / Math.log(tx) * 100).round : nil,
               'or_total_market_x' => otx&.round(2), 'lab_or_share_x' => otx ? (tx / otx).round(2) : nil,
               'ramp_adoption_x' => bx&.round(2), 'ramp_window' => rm ? "#{(Date.parse(rm + '-01') << n).strftime('%Y-%m')}..#{rm}" : nil }
  end
end
# Company-announced lens: first vs last announced point per lab inside the reach data
co.group_by { |r| r['lab'] }.each do |lab, pts|
  a = pts.min_by { |r| r['date'] }; b = pts.max_by { |r| r['date'] }
  next if a.equal?(b)
  tx = b['company_tokens_per_day'].to_f / a['company_tokens_per_day']
  rx = b['consumer_reach'].to_f / a['consumer_reach']
  split << { 'lens' => a['is_estimate'] == 'true' ? 'Company (tokensperday estimate)' : 'Company-announced', 'window' => 'announced points',
             'from' => a['date'][0, 7], 'to' => b['date'][0, 7], 'lab' => lab, 'tokens_x' => tx.round(2), 'consumer_reach_x' => rx.round(2),
             'tokens_per_user_x' => (tx / rx).round(2), 'share_of_growth_from_reach_pct' => tx > 1 ? (Math.log(rx) / Math.log(tx) * 100).round : nil }
end
TU.qa(SRC, 'split computed', split.size >= 4, split.map { |s| "#{s['window']} #{s['lab']} tok #{s['tokens_x']}x reach #{s['consumer_reach_x']}x" }.join('; '))
TU.write_csv('users_intensity_split', split)
puts 'users_intensity done'
